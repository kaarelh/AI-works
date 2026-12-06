/* bfworld.c -- worlds and pointers on a small machine.
 *
 * The machine ("BF!H").  Eight commands, three bits each, read lazily from a
 * uniformly random command tape:
 *     0 '+'  cell := cell + 1 (mod CELLMOD)  4 '['  a mark; does nothing when executed
 *     1 '-'  cell := cell - 1 (mod CELLMOD)  5 ']'  if cell != 0 jump back to just after the matching '['
 *     2 '>'  head right                             (no matching '[': jump to command 0)
 *     3 '<'  head left                       6 '!'  event
 *                                            7 'H'  halt
 * Loops are do-while loops: the body between '[' and ']' is run once before the
 * test.  (With the usual "skip the body if the cell is zero" a random tape must
 * be scanned for the closing bracket, and the number of commands read then has
 * a tail of order t^(-1/2); with do-while loops a new command is read only when
 * it is executed, each new command halts with probability 1/8, and the tail is
 * geometric.)
 * The work tape has TS cells arranged in a ring, all zero at the start.  TS and
 * CELLMOD are compile-time constants, 4 and 16 by default.  A run that reads no
 * new command must repeat a state within TS * CELLMOD^TS * (commands read)
 * steps.  With the defaults that bound is far below the step cap for a world
 * run (in the saved run of 2*10^9 tapes every world run was classified) but not
 * for every pointer run on a completed history: about 10^-8 of the tapes reach
 * the cap there for each N and are reported as undecided.  With larger values a
 * small fraction of the world runs reaches the cap as well.
 * A new command is read only when the instruction pointer reaches the end of
 * what has been read.  Every executed command is one step.
 *
 * As a WORLD the machine's event is "a being-moment occurs".  A run
 *     halts after N events,                       (class halt)
 *     or loops forever with no further event,     (class silent, N events)
 *     or loops forever with events in the loop,   (class infinite)
 * and with probability zero does none of these.  A loop is detected exactly, by
 * a repeat of the complete machine state while no new command is read.
 *
 * As a POINTER the machine's event is "advance to the next being-moment".  A
 * stopping pointer that halts after n >= 1 advances points at being-moment n;
 * on a history with fewer than n being-moments the advance never returns.  So
 * the stopping-pointer weight of rank n is exactly the probability a(n) that
 * the world machine halts after n events.
 *
 * A pointer that sees a COMPLETED history of N being-moments differs in one
 * respect: an advance past the last being-moment returns at once, sets the
 * current cell to 0 and leaves the pointer at being-moment N.  g(N) is the
 * probability that the pointer attempts such an advance and later halts.  It is
 * computed by forking the run at every event.
 *
 * Modes:
 *   bfworld mc    NSAMPLES SEED LCHK OUT   Monte Carlo over random tapes
 *   bfworld exact L OUT                    all 8^L tapes, each with weight 8^-L
 * LCHK: in mc mode, outcomes that were reached without reading more than LCHK
 * commands are also tallied separately, to be compared with `exact LCHK`.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <omp.h>

#ifndef TS
#define TS 4
#endif
#ifndef CELLMOD
#define CELLMOD 16
#endif
#define CMASK (CELLMOD - 1)
#define NCACHE 4             /* fork outcomes remembered per run */
#define MAXP 1024
#define NG 300               /* forks (completed histories) for N = 1..NG */
#define NA 70000             /* tallies by event count up to NA */
#define NL 301               /* tallies restricted to <= LCHK commands, counts < NL */
#ifndef CAP_MAIN
#define CAP_MAIN (1L << 26)
#endif
#ifndef CAP_FORK
#define CAP_FORK (1L << 22)
#endif

enum { ST_HALT = 0, ST_SILENT = 1, ST_INF = 2, ST_CAP = 3, ST_MORE = 4, ST_OVER = 5 };

typedef struct { int ip, ptr; uint8_t tape[TS]; } Mach;

typedef struct {
    uint8_t cmd[MAXP];
    int match[MAXP];          /* for ']': index of matching '[' or -1 */
    int nread;
    int limit;                /* exact mode: number of commands available; mc: -1 */
    uint64_t s[4];            /* xoshiro256** state */
    uint64_t bits; int nbits;
} Prog;

static inline uint64_t rotl(uint64_t x, int k) { return (x << k) | (x >> (64 - k)); }
static inline uint64_t rng_next(uint64_t *s) {
    uint64_t r = rotl(s[1] * 5, 7) * 9, t = s[1] << 17;
    s[2] ^= s[0]; s[3] ^= s[1]; s[1] ^= s[2]; s[0] ^= s[3]; s[2] ^= t; s[3] = rotl(s[3], 45);
    return r;
}
static uint64_t splitmix(uint64_t *x) {
    uint64_t z = (*x += 0x9E3779B97F4A7C15ULL);
    z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL; z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
    return z ^ (z >> 31);
}

/* Make command i available.  Returns 0, or ST_MORE / ST_OVER. */
static inline int need(Prog *P, int i) {
    while (P->nread <= i) {
        int d = P->nread;
        if (d >= MAXP) return ST_OVER;
        if (P->limit >= 0) {
            if (d >= P->limit) return ST_MORE;
            /* exact mode: commands were filled in by the driver */
        } else {
            if (P->nbits < 3) { P->bits = rng_next(P->s); P->nbits = 63; }
            P->cmd[d] = (uint8_t)(P->bits & 7); P->bits >>= 3; P->nbits -= 3;
        }
        P->match[d] = -1;
        if (P->cmd[d] == 5) {
            int depth = 1;
            for (int j = d - 1; j >= 0; j--) {
                if (P->cmd[j] == 5) depth++;
                else if (P->cmd[j] == 4 && --depth == 0) { P->match[d] = j; break; }
            }
        }
        P->nread = d + 1;
    }
    return 0;
}

typedef struct { int status; long count; int used; } Out;

/* Tallies of one thread. */
typedef struct {
    uint64_t a[NA], b[NA];                /* halt / silent, by event count */
    uint64_t a_over, b_over, inf, cap, more, over;
    uint64_t cap_count_lo;                /* undecided runs with fewer than NA events so far */
    uint64_t g[NG + 1], g_loop[NG + 1], g_und[NG + 1];
    uint64_t aL[NL], bL[NL], infL, gL[NG + 1];
    long double steps;
} Tally;

static inline int same(const Mach *x, const Mach *y) {
    return x->ip == y->ip && x->ptr == y->ptr && memcmp(x->tape, y->tape, TS) == 0;
}

/* Run from machine state m with `count` events so far.
 * ended = 1: the history is complete and exhausted; every event sets the cell to 0.
 * ended = 0: infinite history; if T != NULL, fork a completed-history run at each event.
 */
static Out run(Prog *P, Mach m, long count, int ended, Tally *T, int lchk, long cap) {
    Out o; o.used = 0;
    Mach tort = m; long tort_count = count; long lam = 0, power = 1; int tort_nread = P->nread;
    int inf_seen = 0;
    Mach cm[NCACHE]; Out co[NCACHE]; int ncache = 0;
    for (long steps = 0; ; steps++) {
        if (steps >= cap) {
            /* a world known to be infinite that reaches the cap before its (NG+1)-th event:
             * the pointer runs not yet made are counted as undecided, so that none is lost */
            if (inf_seen && T) for (long i = count < 1 ? 1 : count; i <= NG; i++) T->g_und[i]++;
            o.status = inf_seen ? ST_INF : ST_CAP; o.count = count; if (T) T->steps += steps; return o;
        }
        int r = need(P, m.ip);
        if (r) { o.status = inf_seen ? ST_INF : r; o.count = count; if (T) T->steps += steps; return o; }
        if (m.ip + 1 > o.used) o.used = m.ip + 1;
        uint8_t c = P->cmd[m.ip];
        uint8_t *cell = &m.tape[m.ptr];
        switch (c) {
        case 0: *cell = (uint8_t)((*cell + 1) & CMASK); m.ip++; break;
        case 1: *cell = (uint8_t)((*cell + CELLMOD - 1) & CMASK); m.ip++; break;
        case 2: m.ptr = (m.ptr + 1) % TS; m.ip++; break;
        case 3: m.ptr = (m.ptr + TS - 1) % TS; m.ip++; break;
        case 4: m.ip++; break;
        case 5:
            if (*cell != 0) m.ip = P->match[m.ip] + 1;   /* -1 + 1 = 0 when unmatched */
            else m.ip++;
            break;
        case 6:
            if (ended) { *cell = 0; m.ip++; }
            else {
                if (T && count >= 1 && count <= NG) {
                    Mach f = m; f.tape[f.ptr] = 0; f.ip++;
                    Out fo; int hit = -1;
                    /* the fork's outcome depends only on its starting state */
                    for (int q = 0; q < ncache; q++) if (same(&f, &cm[q])) { hit = q; break; }
                    if (hit >= 0) fo = co[hit];
                    else {
                        fo = run(P, f, count, 1, NULL, lchk, CAP_FORK);
                        int q = ncache < NCACHE ? ncache++ : (int)(count % NCACHE);
                        cm[q] = f; co[q] = fo;
                    }
                    if (fo.status == ST_HALT) {
                        T->g[count]++;
                        int u = fo.used > o.used ? fo.used : o.used;
                        if (u <= lchk) T->gL[count]++;
                    } else if (fo.status == ST_SILENT) T->g_loop[count]++;
                    else T->g_und[count]++;
                }
                count++; m.ip++;
                if (inf_seen && count > NG) { o.status = ST_INF; o.count = count; if (T) T->steps += steps; return o; }
            }
            break;
        default:
            o.status = ST_HALT; o.count = count; if (T) T->steps += steps; return o;
        }
        /* Brent cycle detection, valid only while no new command is read */
        if (P->nread != tort_nread) { tort = m; tort_count = count; tort_nread = P->nread; lam = 0; power = 1; }
        else if (!inf_seen) {
            lam++;
            if (same(&m, &tort)) {
                if (count == tort_count) { o.status = ST_SILENT; o.count = count; if (T) T->steps += steps; return o; }
                inf_seen = 1;
                if (!T || count > NG) { o.status = ST_INF; o.count = count; if (T) T->steps += steps; return o; }
            } else if (lam == power) { tort = m; tort_count = count; power *= 2; lam = 0; }
        }
    }
}

static void tally(Tally *T, Out o, int lchk) {
    switch (o.status) {
    case ST_HALT:
        if (o.count < NA) T->a[o.count]++; else T->a_over++;
        if (o.used <= lchk && o.count < NL) T->aL[o.count]++;
        break;
    case ST_SILENT:
        if (o.count < NA) T->b[o.count]++; else T->b_over++;
        if (o.used <= lchk && o.count < NL) T->bL[o.count]++;
        break;
    case ST_INF: T->inf++; if (o.used <= lchk) T->infL++; break;
    case ST_CAP: T->cap++; if (o.count < NA) T->cap_count_lo++; break;
    case ST_MORE: T->more++; break;
    default: T->over++;
    }
}

static void merge(Tally *A, const Tally *B) {
    for (int i = 0; i < NA; i++) { A->a[i] += B->a[i]; A->b[i] += B->b[i]; }
    A->a_over += B->a_over; A->b_over += B->b_over; A->inf += B->inf; A->cap += B->cap;
    A->more += B->more; A->over += B->over; A->cap_count_lo += B->cap_count_lo;
    for (int i = 0; i <= NG; i++) { A->g[i] += B->g[i]; A->g_loop[i] += B->g_loop[i]; A->g_und[i] += B->g_und[i]; A->gL[i] += B->gL[i]; }
    for (int i = 0; i < NL; i++) { A->aL[i] += B->aL[i]; A->bL[i] += B->bL[i]; }
    A->infL += B->infL; A->steps += B->steps;
}

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "usage: bfworld mc NSAMPLES SEED LCHK OUT | bfworld exact L OUT\n"); return 1; }
    int exact = strcmp(argv[1], "exact") == 0;
    uint64_t nsamp; uint64_t seed = 0; int lchk; const char *outp;
    if (exact) { lchk = atoi(argv[2]); outp = argv[3]; nsamp = 1; for (int i = 0; i < lchk; i++) nsamp *= 8; }
    else { nsamp = strtoull(argv[2], 0, 10); seed = strtoull(argv[3], 0, 10); lchk = atoi(argv[4]); outp = argv[5]; }
    Tally *G = calloc(1, sizeof(Tally));
    int nth = omp_get_max_threads();
    #pragma omp parallel
    {
        Tally *T = calloc(1, sizeof(Tally));
        Prog *P = malloc(sizeof(Prog));
        int id = omp_get_thread_num();
        uint64_t sm = seed * 0x9E3779B97F4A7C15ULL + 0x1234567ULL * (uint64_t)(id + 1);
        for (int i = 0; i < 4; i++) P->s[i] = splitmix(&sm);
        P->bits = 0; P->nbits = 0;
        #pragma omp for schedule(dynamic, 4096)
        for (uint64_t i = 0; i < nsamp; i++) {
            P->nread = 0;
            if (exact) {
                P->limit = lchk; uint64_t x = i;
                for (int d = 0; d < lchk; d++) { P->cmd[d] = (uint8_t)(x & 7); x >>= 3; }
            } else P->limit = -1;
            Mach m; memset(&m, 0, sizeof m);
            Out o = run(P, m, 0, 0, T, lchk, CAP_MAIN);
            tally(T, o, lchk);
        }
        #pragma omp critical
        merge(G, T);
        free(T); free(P);
    }
    FILE *f = fopen(outp, "w");
    if (!f) { perror(outp); return 1; }
    fprintf(f, "mode %s\nsamples %llu\nseed %llu\nlchk %d\nthreads %d\nTS %d\ncellmod %d\nNG %d\nNL %d\ncap_main %ld\ncap_fork %ld\n",
            exact ? "exact" : "mc", (unsigned long long)nsamp, (unsigned long long)seed, lchk, nth, TS, CELLMOD, NG, NL, CAP_MAIN, CAP_FORK);
    fprintf(f, "steps %.0Lf\n", G->steps);
    fprintf(f, "inf %llu\ncap %llu\ncap_count_lo %llu\nmore %llu\nover %llu\na_over %llu\nb_over %llu\ninfL %llu\n",
            (unsigned long long)G->inf, (unsigned long long)G->cap, (unsigned long long)G->cap_count_lo,
            (unsigned long long)G->more, (unsigned long long)G->over,
            (unsigned long long)G->a_over, (unsigned long long)G->b_over, (unsigned long long)G->infL);
    for (int i = 0; i < NA; i++) if (G->a[i]) fprintf(f, "a %d %llu\n", i, (unsigned long long)G->a[i]);
    for (int i = 0; i < NA; i++) if (G->b[i]) fprintf(f, "b %d %llu\n", i, (unsigned long long)G->b[i]);
    for (int i = 1; i <= NG; i++) if (G->g[i] || G->g_loop[i] || G->g_und[i])
        fprintf(f, "g %d %llu %llu %llu\n", i, (unsigned long long)G->g[i], (unsigned long long)G->g_loop[i], (unsigned long long)G->g_und[i]);
    for (int i = 0; i < NL; i++) if (G->aL[i]) fprintf(f, "aL %d %llu\n", i, (unsigned long long)G->aL[i]);
    for (int i = 0; i < NL; i++) if (G->bL[i]) fprintf(f, "bL %d %llu\n", i, (unsigned long long)G->bL[i]);
    for (int i = 1; i <= NG; i++) if (G->gL[i]) fprintf(f, "gL %d %llu\n", i, (unsigned long long)G->gL[i]);
    fclose(f);
    return 0;
}
