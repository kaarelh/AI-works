"""Small exact enumerations for the adversarial-prediction paper. Python 3.10+."""
from itertools import product, combinations
from fractions import Fraction as F
from math import prod, comb
from replay import (sign_replay, likelihood, parity_replay, parity, isotonic_factors,
                    orientation_given_pair)


def risk(d, b):
    p = d.probability_one
    if p is None:
        return 0
    return 1-p if b else p


def test_sign():
    # The hostile player chooses either of two predictors after observing the data.
    n = 6
    half = lambda h: F(1, 2)
    def probabilities(h):
        return (F(3,4), F(1), F(1,2))[(sum(h) + len(h)) % 3]
    def reverse(h):
        return 1 - probabilities(h)
    def malicious_a(h):
        return int(len(h) < n//2)
    def malicious_b(h):
        return int(len(h) % 2)
    def adaptive(h):
        return F(1,2) if not h else F(h[-1])
    tests = [probabilities, reverse, malicious_a, malicious_b, adaptive]
    checks = 0
    for b in range(2):
        for nominal in (probabilities, lambda _: F(1), half):
            def truth(h):
                return nominal(h) if b else 1 - nominal(h)
            for forecasters in combinations(tests, 2):
                for k in range(3):
                    cost = F(0)
                    for y in product(range(2), repeat=n):
                        p = prod(likelihood(truth(y[:j]), bit) for j, bit in enumerate(y))
                        ds = [sign_replay(y,half,prog,1,k) for prog in forecasters]
                        cost += p*max(risk(d,b) for d in ds)
                    assert cost <= F(1,2**(k+1))
                    checks += 1
    for t in range(1, 10):
        path = (1,)*t + (0,)*t
        d = sign_replay(path,half,lambda h: int(len(h)<t),0,t)
        for b in range(2):
            assert risk(d,b) * F(1,2**t) == F(1,2**(t+1))
    print(checks,"post-selection sign games and 9 sharp exponents")


def test_parity():
    # Enumerate the entire sample space for 4 observations in dimension 2.
    # A fixed error vector covers all mixtures independent of the input matrix.
    # Forecasters may use earlier labels. All functions below are fixed in advance.
    n, N = 4, 4
    def first(h,x):
        return parity(1,x) ^ (h[-1][1] if h else 0)
    def second(h,x):
        return parity(3,x) ^ int(x==2)
    def half(h,x):
        return F(1,2) if len(h)==1 else parity(2,x)
    lib = [first,second,half]
    total, worst = 0, F(0)
    for v in range(1,N):
        for s in range(N):
            b = parity(s,v)
            for errors in product(range(2),repeat=n):
                r = [[F(0), F(0)] for _ in combinations(lib,2)]
                for x in product(range(N),repeat=n):
                    data = tuple((u, parity(u,s) ^ e) for u,e in zip(x,errors))
                    ds = [parity_replay(data,v,p,1,0) for p in lib]
                    for i,(left,right) in enumerate(combinations(ds,2)):
                        for margin in (0,1):
                            r[i][margin] += max(risk(d,b) if d.gain >= 4**(1+margin)
                                                else 0 for d in (left,right))
                for row in r:
                    for margin,u in enumerate(row):
                        fraction = F(u,N**n)
                        assert fraction <= F(1,2**(1+margin))
                        worst = max(worst, fraction*2**(margin+1))
                        total += 1
    print(total, "post-selection parity games, worst fraction of bound",worst)


def test_graph():
    # All valid relations on [4]^2 with 1 to 4 edges, uniform on those edges.
    n, s, total = 4, 2, 0
    for m in range(1,1+s*s):
        for edges in combinations(list(product(range(n),repeat=2)),m):
            rows, cols = [F(0)]*n, [F(0)]*n
            degrees=[sum(i==x for i,j in edges) for x in range(n)]
            for x,y in edges:
                p = orientation_given_pair(F(degrees[x],m),F(1,degrees[x]),s)
                assert p is not None
                rows[x]+=1-p
                cols[y]+=p
            assert max(rows+cols)<=F(s,2)
            assert sum(rows+cols)==m
            total+=1
    print(total, "relations of the single-program experiment")


def test_isotonic():
    total=0
    for n in range(2,7):
        for scores in product(range(4),repeat=n):
            if sum(scores)==0:
                continue
            g,a,b=isotonic_factors(scores)
            assert all(u*v==w for u,v,w in zip(a,b,g))
            assert all(sum(a[j:])<=n-j for j in range(n))
            assert all(sum(b[:j])<=j for j in range(1,n+1))
            total+=1
    print(total, "isotonic decompositions with all prefix and suffix constraints")


def test_star():
    # Count all records conditional on fixed b and library, rather than using a
    # rare-event Monte Carlo simulation. The offered program has equal evidence
    # on the two sides. A referee using only it flips a coin.
    print("K    t    star lower       nominated risk    universal upper    mixture risk")
    for K,t in [(16,6),(128,12),(256,16),(1024,20)]:
        u=F(1,2**t)
        lower=K*u*(1-u)**(2*K-2)/2
        risk=(1-(1-u)**K)/2
        upper=K*u/2
        mixture=sum(comb(K,h)*u**h*(1-u)**(K-h)*F(h,K+h) for h in range(1,K+1))
        assert lower <= risk <= upper and mixture**2 <= K*u*u/4
        print(f"{K:4} {t:2}   "+"  ".join(f"{float(x): .9g}" for x in
                                           [lower,risk,upper,mixture]))


if __name__=="__main__":
    test_sign()
    test_graph()
    test_isotonic()
    test_star()
    test_parity()
