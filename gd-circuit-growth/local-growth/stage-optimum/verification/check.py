"""Finite identities for the local optimization calculation. Python 3.10+."""

from fractions import Fraction as F
from itertools import combinations, product
from math import exp, factorial, fsum, pi, prod, sqrt, tanh


def powers(d):
    return list(product((-1, 1), repeat=d))


def character(x, indices):
    return prod(x[i] for i in indices)


def walsh(d, func, indices):
    return sum(character(x, indices)*func(x) for x in powers(d)) / F(2**d)


def kernel(d=6):
    """The eigenvalue formula, including high multiplicity from repeats."""
    masks = [tuple(i for i in range(d) if s >> i & 1) for s in range(1 << d)]
    law = [F(1)]+[F(0)]*((1 << d)-1)
    for degree in range(11):
        for mask, indices in enumerate(masks):
            eig = walsh(d, lambda x: F(sum(x), d)**degree, indices)
            assert eig == law[mask]
            if degree == len(indices):
                assert eig == F(factorial(degree), d**degree)
            if degree < len(indices):
                assert eig == 0
        law = [sum(law[s ^ (1 << i)] for i in range(d))/d for s in range(1 << d)]
    print("Kernel eigenvalues match the odd-count walk through power ten.")


def interpolation(k, level):
    """Extract one coefficient with signed atoms on a line."""
    nodes = [F(2*i-k, k) for i in range(k+1)]
    result = []
    for x in nodes:
        p = [F(1)]
        for y in nodes:
            if x == y:
                continue
            a = [F(0)]*(len(p)+1)
            for i, z in enumerate(p):
                a[i] -= y*z/(x-y)
                a[i+1] += z/(x-y)
            p = a
        result.append((p[level], x))
    for j in range(k+1):
        assert sum(a*x**j for a, x in result) == int(j == level)
    return result


def shifts(k=5):
    """Check cancellation of lower powers, including repeated coordinates."""
    # Starting with a nonzero third moment but zero first moment leaves
    # a linear term in (v.X)^3. The correction uses much smaller first
    # moments. Verify an explicit polynomial construction exactly.
    d = 5
    v = (F(1, 4),)*5
    templates = [(a, tuple(t*y for y in v)) for a, t in interpolation(k, 3)]
    # Our third-order coefficients below are 1 for the distinct triples.
    r = F(1, 10)
    coeff = (0, F(1), 0, F(1, 6), 0, F(1, 120))
    atoms = list(templates)
    for i, vi in enumerate(v):
        lin = vi**3 + 3*vi*sum(y*y for j, y in enumerate(v) if i != j)
        for a, t in interpolation(k, 1):
            atoms.append((-r**2*lin*a/6, tuple(t if i == j else F(0) for j in range(d))))
    # Add a pure fifth-order stencil. Its lower Fourier terms are retained.
    atoms += [(a, tuple(t*y for y in v)) for a, t in interpolation(k, 5)]
    for x in powers(d):
        z = sum(xi*vi for xi, vi in zip(x, v))
        expected = r**3*sum(prod(x[i]*v[i] for i in S)
                            for S in combinations(range(d), 3)) + (r*z)**5/120
        actual = sum(a*sum(coeff[j]*(r*sum(y*z for y, z in zip(x, w)))**j
                           for j in (1, 3, 5)) for a, w in atoms)
        assert actual == expected
    print("Signed stencils remove the repeated-coordinate linear term exactly.")


def parity():
    """Averaging orientations with the sign of their product."""
    for k in (3, 5, 7):
        for r in range(1, k+1, 2):
            for S in combinations(range(k), r):
                value = sum(prod(x)*character(x, S) for x in powers(k))
                assert value == 2**k if r == k else value == 0
    print("Parity atoms have all required vanishing lower moments.")


def shrinkage():
    """Primal and dual values for disjoint mixtures coincide."""
    t = [F(5, 16), F(1, 4), -F(1, 8), F(1, 160)]
    for weight in (F(1, 20), F(3, 8), F(1), F(11)):
        candidates = sorted(map(abs, t), reverse=True)
        for i, bound in enumerate(candidates):
            z = weight*sum(candidates[:i+1])/(1+(i+1)*weight)
            if bound >= z and (i == len(candidates)-1 or z >= candidates[i+1]):
                break
        s = [max(0, abs(x)-z)*(1 if x >= 0 else -1) for x in t]
        residual = [a-b for a, b in zip(t, s)]
        assert z == weight*sum(map(abs, s))
        primal = sum(x*x for x in residual) + weight*sum(map(abs, s))**2
        dual_gain = sum(x*x for x in s) + max(map(abs, residual))**2/weight
        assert primal + dual_gain == sum(x*x for x in t)
    print("Soft threshold and dual formula agree for four penalty sizes.")


def vote():
    # tanh(log(2)*s) is rational for integer s.
    def phi(s):
        t = F(4)**s
        return (t-1)/(t+1)

    h = lambda x: phi(sum(x))
    triple = walsh(5, h, (0, 1, 2))
    five = walsh(5, h, tuple(range(5)))
    assert triple == -289*F(27, 106600) and five == 531*F(27, 106600)
    omega = 10*triple**2/(10*triple**2+five**2)
    lam2 = F(2, 25)*omega

    def normal_mean(func, step):
        return fsum(func(t*step)*exp(-0.5*(t*step)**2)
                    for t in range(round(-12/step), round(12/step)+1))*step/sqrt(2*pi)

    # Illustrative quadrature, with two mesh sizes for a consistency check.
    values = []
    for step in (1/128, 1/256):
        c1 = normal_mean(lambda t: t*tanh(t), step)
        c3 = normal_mean(lambda t: (t**3-3*t)*tanh(t), step)
        sigma2 = normal_mean(lambda t: tanh(t)**2, step) - c1*c1
        values.append(c3*c3/sigma2*float(lam2))
    assert abs(values[0]-values[1]) < 1e-10
    print(f"Five-bit vote. Cubic mass {omega}. Peak squared {lam2}.")
    print(f"Local gain / next squared error drop at many remaining gates ~ {values[-1]:.8f}.")
    # Concrete singular pair with external sign, using t=log(2).
    derivative = walsh(4, lambda x: 1-phi(sum(x))**2, tuple(range(4)))
    assert derivative > 0
    print(f"Fourth coefficient of the derivative in the singular example: {derivative}.")


if __name__ == "__main__":
    kernel()
    shifts()
    parity()
    shrinkage()
    vote()
