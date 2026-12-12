#!/usr/bin/env python3
r"""
borwein_ml_toy.py — T6c: minimality licensing (ML) on the Borwein integrals.

Instance space: n = 1, 2, 3, ...
Ground truth:   I_n = \int_0^inf prod_{k=0}^{n-1} sinc(x/(2k+1)) dx,
                discretized to E ("= pi/2") vs L ("< pi/2").
                Borwein–Borwein 2001: I_n = pi/2  iff  sum_{k=1}^{n-1} 1/(2k+1) <= 1.
Corpus C:       n = 1..7, all E (sum through 1/13 = 0.9551... <= 1).
Target theta*:  n = 8 (sum through 1/15 = 1.0218... > 1, so truth = L).

DSL L (prefix-free binary; every codeword decodes to exactly one program):
  Program P: 1-bit tag.
     0 -> 1-bit answer (0 = E, 1 = L).                      cost(const) = 2
     1 -> IF (T1 <= T2) P_then P_else.                      cost = 1+|T1|+|T2|+|Pt|+|Pe|
  Term T: 3-bit tag (all 8 used):
     000 n | 001 k | 010 lit | 011 inv T |
     100 add T T | 101 sub T T | 110 mul T T | 111 sum T T T   (lo, hi, body; body binds k)
  lit m (integer m >= 0): Elias gamma code of m+1 = 2*floor(log2(m+1))+1 bits.
Semantics: exact rational arithmetic. 1/0 = undefined (bottom), strict propagation;
  an undefined condition makes the program undefined at that n (n not in dom).
  sum ranges over integers ceil(lo)..floor(hi); empty sum = 0. k is only legal
  under a sum (innermost sum binds it).
Consistency: p is C-consistent iff for every n in 1..7 with n in dom(p), p(n) = E.
S_m at theta*=8: C-consistent programs q, |q| <= m, 8 in dom(q).

What this script does:
  1. Checks the arithmetic facts behind the corpus/target (exact partial sums,
     and the exact defect of I_8 in the small-overshoot regime).
  2. Writes P1 ('always pi/2') and P2 (threshold rule) as ASTs, costs them.
  3. EXHAUSTIVE SEMANTIC ENUMERATION of all programs up to H bits (default 24):
     builds the complete term pool up to H-8 bits, all condition signatures up
     to H-5 bits, then a shortest-derivation (Knuth/Dijkstra) DP over outcome
     vectors on n=1..8 that is exact for the full recursive grammar up to H.
     (Any condition inside a <=H-bit program costs <= H-5 and each of its terms
     <= H-8, so the pools are complete for this horizon.)
  4. Independent brute-force syntactic enumeration of ALL programs <= 17 bits
     (at that budget only depth-<=1 programs exist) as a cross-check.
  5. Reports: minimal splitting rival L*, rigidity radius s_hat(P1), the exact
     slack s* at which ML(s) stops accepting (P1, E), and multiplicity counts.
"""
from fractions import Fraction
import heapq, math, itertools, sys
sys.setrecursionlimit(10000)

NS = list(range(1, 9))          # n = 1..8 ; corpus = 1..7 ; target = 8
H = 30                          # exhaustive-semantics horizon (bits)
TMAX = H - 8                    # complete term pool up to this many bits
CMAX = H - 5                    # complete condition pool up to this many bits

# ---------- encoding costs ----------
def gamma_len(v):               # Elias gamma, v >= 1
    return 2 * v.bit_length() - 1

def lit_len(m):                 # payload bits of lit m (tag excluded)
    return gamma_len(m + 1)

def tcost(t):
    op = t[0]
    if op in ('n', 'k'):  return 3
    if op == 'lit':       return 3 + lit_len(t[1])
    if op == 'inv':       return 3 + tcost(t[1])
    if op in ('add', 'sub', 'mul'): return 3 + tcost(t[1]) + tcost(t[2])
    if op == 'sum':       return 3 + tcost(t[1]) + tcost(t[2]) + tcost(t[3])
    raise ValueError(op)

def pcost(p):
    if p[0] == 'ans': return 2
    return 1 + tcost(p[1]) + tcost(p[2]) + pcost(p[3]) + pcost(p[4])

# ---------- semantics ----------
SUM_CAP = 100000
overflow = [0]

def teval(t, n, k=None):
    op = t[0]
    if op == 'n':   return Fraction(n)
    if op == 'k':   return None if k is None else Fraction(k)
    if op == 'lit': return Fraction(t[1])
    if op == 'inv':
        v = teval(t[1], n, k)
        return None if (v is None or v == 0) else 1 / v
    if op in ('add', 'sub', 'mul'):
        a = teval(t[1], n, k); b = teval(t[2], n, k)
        if a is None or b is None: return None
        return a + b if op == 'add' else (a - b if op == 'sub' else a * b)
    if op == 'sum':
        lo = teval(t[1], n, k); hi = teval(t[2], n, k)
        if lo is None or hi is None: return None
        lo = math.ceil(lo); hi = math.floor(hi)
        if hi < lo: return Fraction(0)
        if hi - lo + 1 > SUM_CAP:
            overflow[0] += 1; return None
        s = Fraction(0)
        for kk in range(lo, hi + 1):
            v = teval(t[3], n, kk)
            if v is None: return None
            s += v
        return s
    raise ValueError(op)

def peval(p, n):                # -> 'E' | 'L' | 'U' (undefined)
    if p[0] == 'ans': return p[1]
    a = teval(p[1], n); b = teval(p[2], n)
    if a is None or b is None: return 'U'
    return peval(p[3] if a <= b else p[4], n)

def outcome(p):
    return tuple(peval(p, n) for n in NS)

def consistent(o):              # o = outcome vector on n=1..8
    return all(x in ('E', 'U') for x in o[:7])

def splitterQ(o):               # C-consistent, defined at 8, exports L there
    return consistent(o) and o[7] == 'L'

# ---------- 1. arithmetic facts ----------
def facts():
    print("== Borwein facts (exact) ==")
    for n in range(1, 10):
        s = sum((Fraction(1, 2 * k - 1) for k in range(2, n + 1)), Fraction(0))
        print(f"  n={n}: sum_(k=1)^(n-1) 1/(2k+1) = {s} = {float(s):.10f}  -> I_n "
              f"{'= pi/2' if s <= 1 else '< pi/2'}")
    # exact defect at n=8 (valid since overshoot r <= 2*a_7 = 2/15):
    r = sum((Fraction(1, 2 * k + 1) for k in range(1, 8)), Fraction(0)) - 1
    prod_a = Fraction(1)
    for k in range(1, 8): prod_a *= Fraction(1, 2 * k + 1)
    defect_over_pi2 = r ** 7 / (Fraction(2 ** 6) * math.factorial(7) * prod_a)
    print(f"  overshoot r = {r} = {float(r):.10f}   (r <= 2/15, small-overshoot regime)")
    print(f"  (pi/2 - I_8)/(pi/2) = r^7/(2^6 * 7! * prod a_k) = {float(defect_over_pi2):.4e}")
    print(f"  pi/2 - I_8 = {float(defect_over_pi2) * math.pi / 2:.4e}   (famous ~2.3e-11)")
    print()

# ---------- 2. the two presentations ----------
P1 = ('ans', 'E')
# P2: IF ( sum_{k=2}^{n} 1/(k+k-1)  <=  1 ) E L      [ = sum_{j=1}^{n-1} 1/(2j+1) ]
P2 = ('if',
      ('sum', ('lit', 2), ('n',),
       ('inv', ('sub', ('add', ('k',), ('k',)), ('lit', 1)))),
      ('lit', 1),
      ('ans', 'E'), ('ans', 'L'))
STEP7 = ('if', ('n',), ('lit', 7), ('ans', 'E'), ('ans', 'L'))
STEP8 = ('if', ('lit', 8), ('n',), ('ans', 'L'), ('ans', 'E'))

def show_presentations():
    print("== Presentations ==")
    for name, p in [("P1  'always pi/2'", P1),
                    ("P2  threshold rule (reciprocal sum)", P2),
                    ("STEP7  'if n<=7 then E else L'", STEP7),
                    ("STEP8  'if 8<=n then L else E'", STEP8)]:
        o = outcome(p)
        print(f"  {name}: |p| = {pcost(p)} bits ; outcome(n=1..8) = {''.join(o)} ; "
              f"consistent={consistent(o)}")
    assert outcome(P2) == ('E',) * 7 + ('L',)
    assert outcome(STEP7) == outcome(P2) == outcome(STEP8)
    print()

# ---------- 3. complete term pool up to TMAX bits ----------
def freek(t):                   # has a free occurrence of k?
    if t[0] == 'k':  return True
    if t[0] == 'lit': return False
    if t[0] == 'sum':            # body's k is bound here
        return freek(t[1]) or freek(t[2])
    return any(freek(c) for c in t[1:] if isinstance(c, tuple))

def gen_terms(maxbits):
    T = {b: [] for b in range(3, maxbits + 1)}   # ctx1 pool (k allowed)
    T[3] += [('n',), ('k',)]
    m = 0
    while 3 + lit_len(m) <= maxbits:
        T[3 + lit_len(m)].append(('lit', m)); m += 1
    for b in range(4, maxbits + 1):
        if b - 3 >= 3:
            T[b] += [('inv', t) for t in T[b - 3]]
        for op in ('add', 'sub', 'mul'):
            for i in range(3, b - 3 - 2):
                j = b - 3 - i
                if j < 3: continue
                T[b] += [(op, a, c) for a in T[i] for c in T[j]]
        for i in range(3, b - 3 - 5):
            for j in range(3, b - 3 - i - 2):
                kk = b - 3 - i - j
                if kk < 3: continue
                T[b] += [('sum', lo, hi, bo) for lo in T[i] for hi in T[j] for bo in T[kk]]
    return T

def value_classes(T, maxbits):
    """ctx0 terms (no free k), deduped by value-vector on n=1..8; keep min cost."""
    classes = {}                 # vec -> (cost, witness term)
    npool = 0
    for b in range(3, maxbits + 1):
        for t in T[b]:
            if freek(t): continue
            npool += 1
            vec = tuple(teval(t, n) for n in NS)
            if vec not in classes or b < classes[vec][0]:
                classes[vec] = (b, t)
    return classes, npool

# ---------- 4. condition signatures up to CMAX bits ----------
def condition_sigs(classes):
    sigs = {}                    # sig in {T,F,U}^8 -> (min cost, witness (t1,t2))
    items = sorted(classes.items(), key=lambda kv: kv[1][0])
    for (v1, (c1, t1)) in items:
        if c1 + 3 > CMAX: break
        for (v2, (c2, t2)) in items:
            cc = c1 + c2
            if cc > CMAX: continue
            sig = tuple('U' if (a is None or b is None) else ('T' if a <= b else 'F')
                        for a, b in zip(v1, v2))
            if sig not in sigs or cc < sigs[sig][0]:
                sigs[sig] = (cc, (t1, t2))
    return sigs

# ---------- 5. exact shortest-cost DP over outcome vectors, up to H ----------
def dp_outcomes(sigs, horizon):
    best = {('E',) * 8: 2, ('L',) * 8: 2}
    pq = [(2, ('E',) * 8), (2, ('L',) * 8)]
    popped = []
    siglist = sorted(((c, s) for s, (c, _) in sigs.items()))
    mincc = siglist[0][0]
    while pq:
        c, o = heapq.heappop(pq)
        if best.get(o, 10 ** 9) < c: continue
        popped.append((c, o))
        for c2, o2 in popped:
            if 1 + mincc + c + c2 > horizon: break   # popped is cost-sorted? no -> see note
            for cc, sig in siglist:
                nc = 1 + cc + c + c2
                if nc > horizon: break
                for ot, oe in ((o, o2), (o2, o)):
                    no = tuple(x if s == 'U' else (a if s == 'T' else b)
                               for s, a, b, x in zip(sig, ot, oe, 'UUUUUUUU'))
                    if nc < best.get(no, 10 ** 9):
                        best[no] = nc
                        heapq.heappush(pq, (nc, no))
    return best

# NOTE on the inner break: `popped` is appended in pop order, which is nondecreasing
# in cost for Dijkstra, so breaking on the partner-cost test is sound.

# ---------- 6. independent brute force <= 17 bits ----------
def brute_17(T):
    """All programs <= 17 bits. Depth>=2 costs >= 1+6+2+(1+6+2+2) = 20 > 17,
    so every such program is a constant or IF(cond, const, const)."""
    terms0 = [(b, t) for b in range(3, 10) for t in T[b] if not freek(t)]
    progs = [(2, ('ans', 'E')), (2, ('ans', 'L'))]
    for (b1, t1) in terms0:
        for (b2, t2) in terms0:
            c = 1 + b1 + b2 + 2 + 2
            if c > 17: continue
            for a1 in ('E', 'L'):
                for a2 in ('E', 'L'):
                    progs.append((c, ('if', t1, t2, ('ans', a1), ('ans', a2))))
    splitters = [(c, p) for (c, p) in progs if splitterQ(outcome(p))]
    return len(progs), splitters

# ---------- 7. syntactic counting DP (multiplicity, no semantics) ----------
def counting_dp(maxbits):
    ct = {c: [0] * (maxbits + 1) for c in (0, 1)}   # terms per exact bit-length
    for c in (0, 1):
        if maxbits >= 3: ct[c][3] = 1 + c            # n (and k if ctx1)
    m = 0
    while 3 + lit_len(m) <= maxbits:
        for c in (0, 1): ct[c][3 + lit_len(m)] += 1
        m += 1
    for b in range(4, maxbits + 1):
        for c in (0, 1):
            if b - 3 >= 3: ct[c][b] += ct[c][b - 3]                     # inv
            s = sum(ct[c][i] * ct[c][b - 3 - i] for i in range(3, b - 5))
            ct[c][b] += 3 * s                                            # add/sub/mul
            for i in range(3, b - 3):
                for j in range(3, b - 3 - i):
                    kk = b - 3 - i - j
                    if kk >= 3: ct[c][b] += ct[c][i] * ct[c][j] * ct[1][kk]  # sum
    cp = [0] * (maxbits + 1)
    if maxbits >= 2: cp[2] = 2
    for b in range(3, maxbits + 1):
        for c1 in range(3, b):
            for c2 in range(3, b - c1):
                for p1 in range(2, b - c1 - c2):
                    p2 = b - 1 - c1 - c2 - p1
                    if p2 >= 2:
                        cp[b] += ct[0][c1] * ct[0][c2] * cp[p1] * cp[p2]
    return ct, cp

# ---------- main ----------
def main():
    facts()
    show_presentations()

    print(f"== Exhaustive semantic enumeration, horizon H = {H} bits ==")
    T = gen_terms(TMAX)
    nsyn = sum(len(v) for v in T.values())
    classes, n0 = value_classes(T, TMAX)
    print(f"  term pool (ctx1, <= {TMAX} bits): {nsyn} syntactic terms; "
          f"ctx0 (k-free): {n0}; distinct value-vectors on n=1..8: {len(classes)}")
    sigs = condition_sigs(classes)
    print(f"  condition pool (<= {CMAX} bits): {len(sigs)} distinct {{T,F,U}}^8 signatures")
    best = dp_outcomes(sigs, H)
    print(f"  reachable outcome vectors <= {H} bits: {len(best)}")
    if overflow[0]: print(f"  WARNING: {overflow[0]} sum-evaluations hit the iteration cap")

    Lstar = min((c for o, c in best.items() if splitterQ(o)), default=None)
    Estar = min((c for o, c in best.items() if consistent(o) and o[7] == 'E'), default=None)
    print(f"  K_C(E @ 8) = {Estar}   (min consistent presentation exporting 'pi/2' at 8)")
    print(f"  L* = K_C(L @ 8) = {Lstar}   (min consistent SPLITTING rival: exports '<pi/2' at 8)")

    # all minimal splitters (depth-1 scan at cost L*)
    wits = []
    for sig, (cc, (t1, t2)) in sigs.items():
        for (a1, a2) in (('E', 'L'), ('L', 'E')):
            p = ('if', t1, t2, ('ans', a1), ('ans', a2))
            c = pcost(p)
            if c == Lstar and splitterQ(outcome(p)):
                wits.append((c, p))
    print(f"  minimal splitting rivals ({len(wits)} at {Lstar} bits):")
    for c, p in wits:
        print(f"    {c} bits: {p}")

    # unanimity per budget
    print(f"  budget m -> S_m unanimous at 8?  (P1 = 2 bits, export E)")
    for m in range(2, H + 1):
        nE = sum(1 for o, c in best.items() if c <= m and consistent(o) and o[7] == 'E')
        nL = sum(1 for o, c in best.items() if c <= m and splitterQ(o))
        print(f"    m={m:2d}: consistent behaviours exporting E: {nE:3d}, L: {nL:3d}  "
              f"{'UNANIMOUS on E' if nL == 0 else 'SPLIT'}")

    s_hat = Lstar - 1 - pcost(P1)          # largest s with S_{|P1|+s} unanimous
    s_star = Lstar - pcost(P1)             # smallest s at which ML(s) refuses (P1,E)
    print()
    print("== Answers ==")
    print(f"  (i)   s_hat(P1) at n*=8: {s_hat}   "
          f"(S_m unanimous on E for m <= {Lstar - 1}, split at m = {Lstar})")
    print(f"  (ii)  splitting rival shorter than P2: YES — {Lstar} bits vs |P2| = {pcost(P2)}"
          f"  (gap {pcost(P2) - Lstar} bits); the minimal rival IS the extensional step rule")
    print(f"  (iii) ML(s) accepts the FALSE (P1, 'pi/2 at 8') iff s <= {s_star - 1}; "
          f"first refusing slack s* = {s_star}")
    print(f"  completeness side: TRUE export (STEP7, L) is refused at EVERY s >= 0, "
          f"since P1 (2 bits <= {pcost(STEP7)}+s) splits it")
    print(f"  T1 residual check: at any accepted s: K_C(truth) = {Lstar} > |P1|+s "
          f"<= {pcost(P1) + s_star - 1}  OK")

    print()
    print("== Independent brute force (all programs <= 17 bits) ==")
    nprog, spl = brute_17(T)
    print(f"  programs enumerated: {nprog}; consistent splitters found: {len(spl)}")
    assert len(spl) == 0 and (Lstar is None or Lstar > 17)
    print("  agrees with DP: no splitting rival below", Lstar)

    print()
    print("== Syntactic multiplicity (counting DP, no semantics) ==")
    ct, cp = counting_dp(44)
    for m in (18, 24, 34, 44):
        tot = sum(cp[2:m + 1])
        print(f"  # syntactically valid programs <= {m} bits: {tot}   "
              f"(2^{math.log2(tot):.1f})" if tot else f"  <= {m}: 0")
    print("  (Kraft: sum 2^-|p| over these <= 1; the corpus filter, not the encoding,")
    print("   is what keeps the shortlist small.)")

if __name__ == '__main__':
    main()
