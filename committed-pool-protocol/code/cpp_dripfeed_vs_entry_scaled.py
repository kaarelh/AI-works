"""Drip-feed attack on CPP's P3 (raw Kraft weights, late entry) vs entry-scaled CPP (ES-CPP).
World: X = {1..N}, N = 2^k. f(x) = 1 iff x == N, encoded with |p*| = k+1 bits.
Rivals g_j(x) = 1 iff x == j, |g_j| = k bits (weight 2^-k), j = 1..2^{k-1}  (Kraft sum 1/2 + 2^{-k-1} <= 1).
Adversary submits g_j at round j-1 (eligible at round j), asks x_j = j; g_j is consistent with all past
outcomes (g_j(i) = 0 = f(i) for i < j) and wrong at x_j. Claims each round: 'y=1' (false) and 'y=0' (true).
Error round := false claim accepted or true claim abstained-on. eps = 1/2.
"""
import math, sys

def run(k, mode, front_load=False, eps=0.5):
    N = 2**k
    R = 2**(k-1)               # number of rivals
    pstar = ('f', k+1)
    pool = {}                  # name -> dict(w_raw, omega, c, alive)
    Phi = 0.0                  # scaled alive mass
    def enter(name, length, c):
        nonlocal Phi
        w = 2.0**(-length)
        if mode == 'raw':
            om = w
        else:
            om = w * (Phi if Phi > 0 else 1.0)
        pool[name] = dict(w=w, om=om, c=c, alive=True)
    def alive_mass():
        return sum(p['om'] for p in pool.values() if p['alive'])
    # round 0 submissions
    enter('f', k+1, 0)
    if front_load:
        for j in range(1, R+1): enter(('g', j), k, 0)
    Phi = alive_mass()
    errors = 0
    for t in range(1, R+1):
        if not front_load:
            enter(('g', t), k, t-1)   # submitted during round t-1
            Phi = alive_mass()
        x = t
        elig = [(n,p) for n,p in pool.items() if p['alive'] and p['c'] < t]
        W = sum(p['om'] for _,p in elig)
        def pred(n): return 1 if (n=='f' and x==N) or (n!='f' and n[1]==x) else 0
        m1 = sum(p['om'] for n,p in elig if pred(n)==1)/W
        m0 = 1-m1
        ytrue = 1 if x==N else 0
        acc1 = m1 >= 1-eps; acc0 = m0 >= 1-eps
        err = (acc1 and ytrue!=1) or (acc0 and ytrue!=0) or (ytrue==0 and not acc0) or (ytrue==1 and not acc1)
        errors += err
        for n,p in pool.items():
            if p['alive'] and pred(n)!=ytrue: p['alive']=False
        Phi = alive_mass()
    return errors

for k in [4,6,8,10,12]:
    b = (k+1)  # claimed bound |p*|/log2(1/(1-eps)) at eps=1/2
    es_b = k+1+math.log2(math.e)
    print(f"k={k:2d} |p*|={k+1:2d} claimed P3 bound={b:2d} | raw drip-feed errors={run(k,'raw'):5d} (=2^(k-1)) | "
          f"ES drip-feed errors={run(k,'es')} (bound {es_b:.2f}) | ES front-loaded errors={run(k,'es',True)} | raw front-loaded={run(k,'raw',True)}")
