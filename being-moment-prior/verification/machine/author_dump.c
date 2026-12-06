/* author_dump.c -- referee's driver around the AUTHOR'S run() function.
 * It includes code/bfworld.c unchanged (its main is renamed) and prints, for
 * every tape of L commands, the outcome of the world run and, for N = 1..NMAX,
 * the outcome of the completed-history fork: G halted after an advance past
 * the end, L looped, M undecided (needs more commands), . no such advance.
 * The line format is the one of `refbf flatdump`, so the two can be diffed.
 * usage: author_dump L NMAX
 */
#define main bfworld_main
#include "../../code/bfworld.c"
#undef main
int main(int argc, char **argv) {
    int L = atoi(argv[1]), nmax = atoi(argv[2]);
    static const char sym[] = "+-><[]!H";
    static const char *cls[] = {"Halt", "Silent", "Infinite", "Cap", "NeedMore", "Over"};
    Tally *T = calloc(1, sizeof(Tally));
    Prog *P = malloc(sizeof(Prog));
    uint64_t n = 1; for (int i = 0; i < L; i++) n *= 8;
    for (uint64_t idx = 0; idx < n; idx++) {
        P->nread = 0; P->limit = L;
        /* most significant digit first, as in refbf flatdump */
        for (int d = 0; d < L; d++) P->cmd[d] = (uint8_t)((idx >> (3 * (L - 1 - d))) & 7);
        memset(T->g, 0, sizeof T->g); memset(T->g_loop, 0, sizeof T->g_loop); memset(T->g_und, 0, sizeof T->g_und);
        Mach m; memset(&m, 0, sizeof m);
        Out o = run(P, m, 0, 0, T, L, CAP_MAIN);
        for (int d = 0; d < L; d++) putchar(sym[P->cmd[d]]);
        printf(" %s ", cls[o.status]);
        if (o.status == ST_HALT || o.status == ST_SILENT) printf("%ld need %d |", o.count, o.used);
        else printf("- need - |");
        for (int k = 1; k <= nmax; k++) putchar(T->g[k] ? 'G' : T->g_loop[k] ? 'L' : T->g_und[k] ? 'M' : '.');
        putchar('\n');
    }
    return 0;
}
