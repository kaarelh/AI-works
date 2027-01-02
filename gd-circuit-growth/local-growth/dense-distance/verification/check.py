"""Finite checks of the single-aggregate loss coefficient at k=3."""
from math import isclose

def decreasing_root(f, a, b):
    assert f(a) >= -1e-14 and f(b) <= 1e-14
    for _ in range(96):
        c = (a+b)/2
        if f(c) > 0:
            a = c
        else:
            b = c
    return (a+b)/2

def cubic(p):
    q = p/2
    v0 = (q-1)/(q-3)
    def solve(v):
        eta = (v-1)*(3*v-1)/(q*v**(q-1))
        def slope(t):
            return (t-1)*(3*t-1)-eta*q*t**(q-1)
        u = decreasing_root(slope, 0., 1/3)
        def score(t):
            return t*(t-1)**2 - eta*t**q
        return u, eta, score(u), score(v)
    def gap(v):
        _, _, small, large = solve(v)
        return small-large
    b = 2*v0
    while gap(b)>0:
        b *= 2
    v = decreasing_root(gap, v0, b)
    u, eta, su, sv = solve(v)
    assert isclose(su,sv,abs_tol=1e-10)
    w = u*(1-u)/(v*(v-1)+u*(1-u))
    ell = ((1-w)*u**q+w*v**q)**(-1/q)
    # T is the squared magnitude divided by ell.
    def moment(i):
        return ((1-w)*u**i+w*v**i)*ell**i
    assert isclose(moment(q),1.,abs_tol=1e-11)
    assert isclose(moment(2),ell*moment(1),abs_tol=1e-11)
    value = moment(3)-moment(2)**2/moment(1)
    bound = ell**3*su + eta*ell**(3-q)
    assert isclose(bound,value,abs_tol=1e-11)
    return value, (ell*u)**0.5, (ell*v)**0.5, w

print(" p    C_p/lambda^2   smaller   larger   prob_larger")
last=1.
for p in (8,10,12,16,20,40,80):
    val, small, large, w = cubic(p)
    print(f"{p:2d}     {val:10.7f}   {small:.6f}  {large:.6f}   {w:.7f}")
    assert 1/16 < val < last
    last=val
print("inf      0.0625000   0.500000  1.000000   0.3333333")

def orthogonal(m):
    if m == 1:
        return 1/16, 0.25
    if m >= 7:
        return (m-2)**2/(m*(m-1)), 1/m
    def gap(u):
        a = ((1+(1-4*(m-1)*u*u)**0.5)/2)**0.5
        b = u/a
        value = a**3-(m-1)*b**3-3*u*(a-(m-1)*b)
        return value-2*m*u**1.5
    u = decreasing_root(gap, 0, 1/m)
    assert abs(gap(u)) < 1e-11
    return 4*m**2*u**3, u

print("\nRemaining equal cubic terms")
print("  j      C_inf/lambda^2   offset")
for j in (1,2,3,4,5,6,7,8,10,20,100):
    coeff, u = orthogonal(j)
    print(f"{j:3d}       {coeff:.7f}       {3*u:.7f}")
    a = ((1+(1-4*(j-1)*u*u)**0.5)/2)**0.5
    b = u/a
    value = a**3-(j-1)*b**3-3*u*(a-(j-1)*b)
    assert isclose(value**2, coeff, abs_tol=1e-11)
    assert 4*j*j*u**3 <= coeff+1e-10
    if j>=7:
        assert isclose(a,(j-1)*b,abs_tol=1e-11)
