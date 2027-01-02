"""Rational certificate for beta=1 at degree five. Standard Python 3.
The accompanying paper gives the quadrature and rounding error proof.
"""
from fractions import Fraction as F
from math import factorial


class I:
    def __init__(self, low, high=None):
        self.l = F(low)
        self.h = F(low if high is None else high)
        assert self.l <= self.h

    def __neg__(self):
        return I(-self.h, -self.l)

    def __add__(self, rhs):
        z = interval(rhs)
        return I(self.l+z.l, self.h+z.h)

    __radd__ = __add__

    def __sub__(self, rhs):
        return self+(-rhs)

    def __rsub__(self, rhs):
        return -self+rhs

    def __mul__(self, rhs):
        z = interval(rhs)
        p = [x*y for x in (self.l,self.h) for y in (z.l,z.h)]
        return I(min(p),max(p))

    __rmul__ = __mul__

    def __truediv__(self, rhs):
        z = interval(rhs)
        assert z.l > 0
        return self*I(1/z.h,1/z.l)


def interval(x):
    return x if isinstance(x,I) else I(x)


Q = 1 << 180
n = 1 << 16


def decay(y):
    # Returns Q times an approximation of exp(-y/Q).
    v = Q-(y >> 90)
    for _ in range(90):
        v = v*v//Q
    return v


def row(j):
    x = 12*j*Q//n
    g = decay(x*x//(2*Q))
    r = decay(2*x)
    t = (Q-r)*Q//(Q+r)
    d = Q-t*t//Q
    xd = x*d//Q
    x2 = x*x//Q
    h3 = x*(x2-3*Q)//Q
    h5 = x*(x2*x2//Q-10*x2+15*Q)//Q
    v = [Q,t*t//Q,t*xd//Q,xd*xd//Q,d*d//Q]
    for h in (x,h3,h5):
        v += [h*t//Q,h*xd//Q]
    return [g*z//Q for z in v]


sums = [0]*11
for j in range(n+1):
    w = 1 if j in (0,n) else (4 if j%2 else 2)
    for i,z in enumerate(row(j)):
        sums[i] += w*z

err = F(1,10**9)
raw = [I(F(4*z,Q*n)-err,F(4*z,Q*n)+err) for z in sums]
_,v,w,u,dd,a1,c1,a3,c3,a5,c5 = [z/raw[0] for z in raw]
for j,A,C in ((1,a1,c1),(3,a3,c3)):
    v -= A*A/factorial(j)
    w -= A*C/factorial(j)
    u -= C*C/factorial(j)
    dd -= j*A*A/factorial(j)
a = (a5*a5*u-2*a5*c5*w+c5*c5*v)/(120*(v*u-w*w))
b = 5*a5*a5/(120*dd)
for name,z in (("a",a),("b",b)):
    print(name, "in", float(z.l), float(z.h), "(rounded display)")
assert F(917,1000)<a.l<a.h<F(92,100)
assert F(621,1000)<b.l<b.h<F(624,1000)
assert (5*b.h-a.l)**4 < 4**4*b.l**5
assert 5*b.l>3
print("Rational bounds passed.")
