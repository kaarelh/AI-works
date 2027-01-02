"""Exact checks of the group coefficients and heat-identity masks."""
from fractions import Fraction as F
from itertools import product


def determinant(mat):
    if not mat:
        return F(1)
    return sum((-1)**i*x*determinant([r[:i]+r[i+1:] for r in mat[1:]])
               for i, x in enumerate(mat[0]))


def check_frequency():
    count = 0
    # Replace pi/(2 lambda) by any positive a, a stronger linear-algebra test.
    for slope, s, r, a in product((F(1), F(3, 2)), (-1, 0, 2), (0, 1, 2),
                                  (F(1, 3), F(1))):
        # Order of equations: constant, imaginary linear,
        # real linear, real quadratic. Unknowns d, alpha, beta, gamma.
        mat = [[slope, 0, -1, 0], [0, 1, -s/slope, 0],
               [0, 0, a, 0], [0, 0, r*r/slope**2, -1/slope]]
        assert determinant(mat) == -a
        count += 1
    print(f"{count} frequency coefficient tests passed")


def check_mask():
    count = 0
    for k in range(3, 102, 2):
        g_degree = 0 if k == 3 else 2
        z_degree = k-2-g_degree
        assert z_degree >= 1 and z_degree % 2 == 1
        assert 1+g_degree+z_degree == k-1
        # Opposite noise signs contribute with the same powers after
        # differentiation in Z and integration by parts in H_z_degree.
        assert (-1)**(1+z_degree) == 1
        count += 1
    print(f"{count} degree and orientation tests passed")


if __name__ == "__main__":
    check_frequency()
    check_mask()
