"""A finite example of the two cancellations used for the reuse case."""
from fractions import Fraction as F
from math import comb


def character_sum(p, r, j):
    # r signs are negative.
    return sum((-1)**i * comb(r, i)*comb(p-r, j-i)
               for i in range(j+1))


def check(p, l):
    x = [p-2*r for r in range(p+1)]
    # tanh(log(2)*x/2) and its slope derivative, in rational arithmetic
    teacher = [(F(2)**v - 1)/(F(2)**v + 1) for v in x]
    deriv = [v*(1-t*t) for v, t in zip(x, teacher)]

    def h(j):
        return [character_sum(p, r, j) for r in range(p+1)]

    def dot(u, v):
        return sum(F(comb(p, r), 2**p)*a*b for r, (a,b)
                   in enumerate(zip(u,v)))

    a, b, c = h(l), h(l+2), h(l+4)
    at, bt, ct = [dot(t, teacher) for t in (a,b,c)]
    ad, bd, cd = [dot(t, deriv) for t in (a,b,c)]
    det = bt*cd-bd*ct
    assert det
    y, z = (ct*ad-at*cd)/det, (at*bd-bt*ad)/det
    residual = [u+y*v+z*w for u,v,w in zip(a,b,c)]
    assert dot(residual, teacher) == dot(residual, deriv) == 0
    assert all(dot(residual, h(j)) == 0 for j in range(l))
    assert dot(residual, a) == comb(p, l)
    print("p", p, "l", l, "two tangent tests vanish; leading coefficient 1")


for l in (5, 7, 9, 11):
    check(l+5, l)
