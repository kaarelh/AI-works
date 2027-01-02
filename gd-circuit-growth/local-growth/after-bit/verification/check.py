"""Small exact identities used in the continuation and mixed-field comparison."""
from fractions import Fraction as Q
from math import comb, prod

def normal(k):
    return 0 if k % 2 else prod(range(1, k, 2))

# Purely formal moments of q B + sqrt(1-q^2) Z in powers of q^2.
for degree in range(0, 24, 2):
    powers = [Q(0)] * (degree // 2 + 4)
    for b_half in range(degree // 2 + 1):
        z_half = degree // 2 - b_half
        for l in range(z_half + 1):
            powers[b_half + l] += (comb(degree, 2*b_half) * normal(2*z_half)
                                    * comb(z_half, l) * (-1)**l)
    correction = (-2 * comb(degree, 4) * normal(degree - 4)
                  if degree >= 4 else 0)
    assert powers[:3] == [normal(degree), 0, correction]
print("Fourth-moment correction through degree 22: OK")

# The Gaussian coefficient along a sign times the centered square, and
# the derivative numerator for (A+B*t)/(1+t*t)^(3/2).
for A in range(-4, 5):
    for B in range(-4, 5):
        if not (A or B):
            continue
        if B != 0:
            assert 9*A*A + 8*B*B > 0
        for t in (Q(-2, 7), Q(9, 5), Q(0)):
            assert (1+t*t)*B - 3*t*(A+B*t) == B - 3*A*t - 2*B*t*t
            residual = Q(0)
            for j in range(4):
                # A*He_3(G) + B*(G^2-1)*sign
                sign_parity = j % 2
                if sign_parity:
                    value = B * (normal(5-j) - normal(3-j))
                else:
                    value = A * (normal(6-j) - 3*normal(4-j))
                residual += comb(3, j) * t**j * value
            assert residual == 6*(A+B*t)
print("Mixed cubic coefficient and critical numerator: OK")

def q(s):
    return Q(str(s))

assert q(.48)-q(.12) > q(.34)
assert q(.36)-q(.12) > q(.23)
assert q(.46)-q(.11) > q(.30)
assert q(.36)+q(.83)-1 == q(.19)
assert q(.03)-q(.42) < 0
print("List comparison and damping exponent margins: OK")
