"""Exact angular derivative for equal-sized orthogonal coefficients at each support."""
from fractions import Fraction as F


def dot(x, y):
    return sum(u*v for u, v in zip(x, y))


# Use rational, unnormalized z. lambda_i z_i^(k-2) is one on the
# support. The radial projection and the resulting linearization
# are unchanged by normalizing z.
for k in (3, 5, 7, 11):
    count = 0
    for q in range(2, 10):
        for h in range(1, q+1):
            z = [F(i+1) if i < h else F(0) for i in range(q)]
            strengths = [v**(2-k) if v else F(7) for v in z]
            energy = sum(a*v**k for a, v in zip(strengths, z))
            assert energy == dot(z, z)
            for i in range(1, q):
                u = [F(0)] * q
                u[i], u[0] = z[0], -z[i]
                assert dot(z, u) == 0
                dfield = [((k-1)*a*v**(k-2)*dot(z,z)/energy-1)*w
                          for a, v, w in zip(strengths, z, u)]
                assert dfield == [(k-2 if i < h else -1)*w for w in u]
                count += 1
    print("degree", k, "checked", count, "tangent eigenvectors")
