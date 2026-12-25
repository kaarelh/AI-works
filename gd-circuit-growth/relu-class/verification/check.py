"""Finite checks for the Fourier moments, line splines and cancellation."""
from fractions import Fraction as F
from math import comb, erf, exp, pi, sqrt
import random
from itertools import product

def check_moments():
    for k in range(5, 94, 2):
        mass = [F(comb(k, t), 2**k) for t in range(k + 1)]
        parity = [(-1)**(k-t) for t in range(k + 1)]
        sums = [2*t-k for t in range(k + 1)]
        majority3 = [1 if x >= 3 else -1 for x in sums]
        p = mass[(k + 1)//2]
        assert sum(m*g/2 for m, g in zip(mass, majority3)) == -p
        coeff = sum(m*g*x/(2*k) for m,g,x in zip(mass, majority3,sums))
        assert coeff == p*(k-1)/(2*k)
        assert len({coeff*s-p*z for z in [-1,1] for s in sums}) == 2*(k+1)
        for ell in range(1,k//2+1):
            band = range(ell,k-ell+1)
            f = [v if t in band else 1 for t,v in enumerate(parity)]
            true_c = abs(sum(m*v*s/k for m,v,s in zip(mass,f,sums)))
            formula = F(comb(k-2,ell-1)*(k-2*ell+1), (k-ell)*2**(k-1))
            assert true_c == formula
            assert sum(m*v*y for m,v,y in zip(mass,f,parity)) == sum(mass[t] for t in band)
    print("Exact selector and middle-band moments passed for odd k from 5 to 93.")

def check_hermite():
    for d in range(1, 11):
        for j in range(d+1):
            # Count triples of coordinate flips whose symmetric difference is [j].
            count = sum(1 for x,y,z in product(range(d), repeat=3)
                        if (1<<x)^(1<<y)^(1<<z) == (1<<j)-1)
            assert count == {1:3*d-2,3:6}.get(j,0)
    print("Cubic Walsh coefficients passed through dimension 10.")

def check_splines():
    rng=random.Random(180)
    relu=lambda z:max(z,0)
    knots=list(range(-7,8))
    for _ in range(100):
        vals = [0]+[rng.randint(-20,20) for _ in knots[1:]]
        slopes = [0]+[b-a for a,b in zip(vals,vals[1:])]+[rng.randint(-9,9)]
        coefs = [b-a for a,b in zip(slopes,slopes[1:])]
        aa, bb = slopes[-1], vals[-1]-knots[-1]*slopes[-1]
        h=lambda u,v:sum(c*relu(u-t*v) for c,t in zip(coefs,knots))
        assert all(h(t,1)==v for t,v in zip(knots,vals))
        assert sum(coefs)==aa and -sum(t*c for t,c in zip(knots,coefs))==bb
        for u,v in product(range(-21,22,3),repeat=2):
            assert h(u,v)-h(-u,-v)==aa*u+bb*v
    print("Homogeneous spline reconstruction and odd-part identities passed.")

def check_cancellation():
    dens=lambda z:exp(-z*z/2)/sqrt(2*pi)
    cdf=lambda z:(1+erf(z/sqrt(2)))/2
    for mu in [0.9,0.97,1]:
        threshold=lambda z:mu*z*dens(z)/cdf(z)
        for t in [-.03,-.01,0,.02,.05,.07]:
            lo,hi=-.25,.25
            assert threshold(lo)<t<threshold(hi)
            for _ in range(64):
                mid=(lo+hi)/2
                if threshold(mid)<t:lo=mid
                else:hi=mid
            b=(lo+hi)/2
            a=-1/(mu*dens(b))
            for w,s in product([-4,-1,0,2,3],[-.03,0,.02,.03]):
                raw=b+w+a*(cdf(b)*s+mu*dens(b)*w)
                assert abs(raw-cdf(b)*(t-s)/(mu*dens(b)))<1e-12
    print("Gaussian threshold cancellation passed at selected means and knots.")

if __name__ == '__main__':
    check_moments()
    check_hermite()
    check_splines()
    check_cancellation()
