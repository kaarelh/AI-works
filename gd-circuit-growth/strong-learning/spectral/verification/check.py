"""Finite checks of the matched pair and the scalar feature identities. Python 3.10+."""
from itertools import product
from math import comb, erf, exp, pi, prod, sqrt
from fractions import Fraction


def matched(k):
    # Exhaustive Walsh comparison on the relevant bits.
    n = 3 + 2*k
    f = []
    g = []
    levels = {}
    for x in product((1, -1), repeat=n):
        t = sum(x[:3])
        z = x[3:3+k]
        w = x[3+k:]
        s = sum(z)
        h = {-3: -1, 1: 1 if s > 0 else -1, 3: 1}.get(t, 0)
        f.append(h if h else prod(z))
        g.append(h if h else prod(w))
        levels.setdefault((t,s), []).append(g[-1])
    assert sum(f) == sum(g) == 0
    delta = [a-b for a,b in zip(f,g)]
    for i in range(n):
        for j in range(len(delta)):
            if j & (1 << i):
                continue
            l = j + (1 << i)
            delta[j],delta[l] = delta[j]+delta[l], delta[j]-delta[l]
    first = min(i.bit_count() for i,v in enumerate(delta) if v)
    assert first == k
    beta = Fraction(comb(k-1,(k-1)//2), 1 << (k-1))
    assert sum((1 if i < 1 << (n-1) else -1) * v
               for i,v in enumerate(f)) == 1 << (n-2)
    assert sum((-1 if i & (1 << k) else 1) * v
               for i,v in enumerate(f)) == 3*beta*(1 << (n-3))
    assert len({Fraction(t,4)+3*beta*s/8 for t,s in levels}) == len(levels)
    err = sum(len(vals)-Fraction(sum(vals)**2,len(vals))
              for vals in levels.values()) / (1 << n)
    assert err == Fraction(3,8)
    print("matched pair k=%d, first unequal degree %d, g residual %s" %
          (k,first,err))


def grid(r):
    for k in range(r+1+(r%2), 2*r+4, 2):
        beta = Fraction(comb(k-1,(k-1)//2), 1 << (k-1))
        v = Fraction(2,3) / beta
        if Fraction(24,100) <= v%1 <= Fraction(26,100):
            sep = min(abs(a*v - round(a*v)) for a in (1,2,3))
            assert sep >= Fraction(1,5)
            print("r=%d, k=%d, separation/beta >= %.4f" %
                  (r,k,0.75*float(sep)))
            return
    raise ValueError(r)


def feature(a,b,c,s):
    m = exp(-b*b/4) / sqrt(pi)
    return erf((b + a*m*s) / sqrt(2*(1 + (1 - c*a*b*m/2)**2)))


def derivatives():
    m = 1/sqrt(pi)
    h = 1e-5
    err = 0
    for a,c,s in product((-3,-.1,0,1,4),(-1,-.7,0,.4,1),(-2,-.3,0,.5,3)):
        da = (feature(a+h,0,c,s) - feature(a-h,0,c,s))/(2*h)
        db = (feature(a,h,c,s) - feature(a,-h,c,s))/(2*h)
        val = exp(-(a*m*s)**2/4)
        err = max(err,abs(da-m*m*s*val),abs(db-c*a*a*m*da/4-m*val))
    assert err < 1e-8
    print("maximum derivative discrepancy < 1e-8")


if __name__ == "__main__":
    for k in (3,5,7):
        matched(k)
    for r in (1000,2000,5000):
        grid(r)
    derivatives()


def gaussian_from_tanh():
    """Integrate the shifted Gaussian convolution, without using its Fourier transform."""
    import numpy as np
    xx, wx = np.polynomial.legendre.leggauss(300)
    uu, wu = np.polynomial.legendre.leggauss(54)
    x, u = (15*xx)[None, :], (pi*uu/2)[:, None]
    for z in [-5., -2., -.5, 0., .5, 2., 5.]:
        kernel = np.exp(-(x-z-1j*u)**2/2) / np.cosh(x)**2
        value = 15*(wu @ kernel @ wx)/(2*sqrt(2*pi))
        assert abs(value - sqrt(2/pi)*exp(-z*z/2)) < 1e-11
    print("imaginary shifts of the smoothed tanh derivative recover a Gaussian to < 1e-11")


if __name__ == "__main__":
    gaussian_from_tanh()
