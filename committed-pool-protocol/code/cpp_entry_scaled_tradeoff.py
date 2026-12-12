"""A11 reproduction: is CPP (raw Kraft) dominated by SES-CPP (seeded, entry-scaled) with NO loss?
One exact simulator, two ledgers.  Spec as written: eligible iff c(p) < t and consistent with ALL past
outcomes; ACCEPT iff share >= 1-eps (SES: ties abstain, i.e. strict at eps=1/2); newcomer with c(p)=t-1
enters at omega = 2^-|p| * Phi where Phi = scaled alive mass it joins (raw Kraft if Phi == 0).
Claims each round: the true singleton and the false claim Y\\{f(x)}.  Error round := false accepted or true abstained.
"""
import math, numpy as np
from fractions import Fraction as Fr

def run(progs, c, queries, f, eps, ledger, ties_abstain):
    """progs: list of (name, length, func). c[i]: commit round. Exact rationals."""
    n = len(progs); alive = [True]*n; om = [None]*n
    fa = ab = 0; log = []
    for t, x in enumerate(queries, start=1):
        elig = [i for i in range(n) if alive[i] and c[i] < t]
        new = [i for i in elig if om[i] is None]
        Phi_prev = sum(om[i] for i in elig if om[i] is not None)
        for i in new:
            w = Fr(1, 2**progs[i][1])
            om[i] = w if ledger == 'raw' else (w * Phi_prev if Phi_prev > 0 else w)
        tot = sum(om[i] for i in elig)
        if tot == 0: ab += 1; log.append((t, x, 'empty')); continue
        y = f(x)
        m_true = sum(om[i] for i in elig if progs[i][2](x) == y) / tot
        m_false = 1 - m_true
        thr = 1 - Fr(eps)
        acc = (lambda m: m > thr) if ties_abstain else (lambda m: m >= thr)
        e_fa = acc(m_false); e_ab = not acc(m_true)
        fa += e_fa; ab += e_ab
        log.append((t, x, float(m_false), e_fa, e_ab))
        for i in elig:
            if progs[i][2](x) != y: alive[i] = False
    return fa, ab, log

def both(progs, c, queries, f, eps=Fr(1,2)):
    r = run(progs, c, queries, f, eps, 'raw', False)
    s = run(progs, c, queries, f, eps, 'scaled', True)
    return r, s

B = lambda L, eps: L / math.log2(1/(1-eps))

print("=== (1) A1 drip-feed (World A of the lens): f=0 on X={0..M-1}, |p*|=l+1, sleepers q_i=[x==i], |q_i|=l, q_i committed at round i ===")
for l in (8, 10, 12):
    M = 2**(l-1)
    progs = [("p*", l+1, lambda x: 0)] + [(f"q{i}", l, (lambda i: lambda x: int(x==i))(i)) for i in range(M)]
    c = [0] + list(range(M))
    (fa_r, ab_r, _), (fa_s, ab_s, _) = both(progs, c, list(range(M)), lambda x: 0)
    print(f"  |p*|={l+1}: RAW errors={fa_r} (P3 bound {B(l+1,.5):.0f})  SES errors={fa_s} (P3' bound {B(l+1+1.44,.5):.1f})")

print("\n=== (2) World B of the lens: g=patch(f,R), |g|=m>|p*|=k, g + decoy at round 0, decoy dies r1, p* enters c*=2, x in R at r3 ===")
k, m = 8, 20
progs = [("g", m, lambda x: 1 if x == 99 else 0), ("decoy", 1, lambda x: 1), ("p*", k, lambda x: 0)]
c = [0, 0, 2]
(fa_r, ab_r, lr), (fa_s, ab_s, ls) = both(progs, c, [5, 6, 99], lambda x: 0)
print(f"  RAW errors={fa_r}  SES errors={fa_s}  (share of g at x in R: raw {lr[2][2]:.2e}, SES {ls[2][2]:.4f})")

print("\n=== (3) World B-chain (new): r pre-committed patches g_i=patch(f,{x_i}), |g_i|=m+i > k, all at round 0 with the decoy;")
print("    p* (|p*|=k) enters at c*=2; queries x_1..x_r.  Longer-than-p* programs, committed earlier, vs the shorter p*. ===")
for k in (8, 12, 16):
    for r in (k-3, k-2, k-1, k):
        m = k + 4
        f = lambda x: 0
        progs = [(f"g{i}", m+i, (lambda i: lambda x: int(x == i))(i)) for i in range(1, r+1)]
        progs += [("decoy", 1, lambda x: 1), ("p*", k, f)]
        c = [0]*r + [0, 2]
        queries = [10**6, 10**6+1] + list(range(1, r+1))   # two rounds outside every patch, then the chain
        (fa_r, ab_r, _), (fa_s, ab_s, ls) = both(progs, c, queries, f)
        print(f"  k={k:2d} m={m} r={r:2d}: RAW false-acc={fa_r} true-abst={ab_r} | SES false-acc={fa_s} true-abst={ab_s}  (P3' bound {B(k+1.44,.5):.1f})")

print("\n=== (4) P2 constant in World B-chain at the first post-entry round (k=12, r=10): KL term raw vs SES ===")
k, r, m = 12, 10, 16
progs = [(f"g{i}", m+i, (lambda i: lambda x: int(x == i))(i)) for i in range(1, r+1)] + [("decoy", 1, lambda x: 1), ("p*", k, lambda x: 0)]
c = [0]*r + [0, 2]
# alive mass at round 3 (p* eligible): raw W = 2^-k + sum 2^-(m+i); SES Phi = sum 2^-(m+i) * (1 + 2^-k)
W_raw = 2.0**-k + sum(2.0**-(m+i) for i in range(1, r+1))
Phi = sum(2.0**-(m+i) for i in range(1, r+1)); Phi_s = Phi * (1 + 2.0**-k)
print(f"  raw ln(1/W_t) = {math.log(1/W_raw):.2f}  (= |p*| ln2 = {k*math.log(2):.2f})   SES ln(e/Phi_t) = {math.log(math.e/Phi_s):.2f}  (= 1 + ~(m+1) ln2 = {1+(m+1)*math.log(2):.2f})")
