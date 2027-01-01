"""Finite checks for hidden parity gates. Needs NumPy and SciPy."""
from fractions import Fraction
from itertools import product
from math import pi, sqrt
import numpy as np
from scipy.integrate import quad
from scipy.special import erf, eval_hermitenorm


def cube(d):
    return np.array(list(product((-1, 1), repeat=d)), dtype=int)


def orbit():
    k, r = 3, 3
    X = cube(k*r)
    orientation = np.array([1, -1, 1])
    gates = X.reshape(-1, r, k).prod(axis=2)*orientation
    G = np.sign(gates.sum(axis=1))
    assert np.all(gates.T @ G == len(X)//2)

    # Fix the magnitudes and enumerate every possible raw coefficient sign.
    rng = np.random.default_rng(213)
    W = abs(rng.normal(size=(r, k)))
    L = W.prod(axis=1)[:, None]/W
    good = (gates == 1).all(axis=1)
    signs = X[good]
    assert len(signs) == 2**((k-1)*r)
    original = cube(k)
    ss = original.prod(axis=1)[:, None]*original
    values, counts = np.unique(ss, axis=0, return_counts=True)
    assert np.all(values.prod(axis=1) == 1) and np.all(counts == 2)
    assert len(values) == 2**(k-1)
    halfspaces = np.sign(X @ (signs*L.ravel()).T)
    assert np.min(abs(halfspaces)) == 1
    corr = G @ halfspaces/len(X)
    assert np.ptp(corr) == 0
    direct = (halfspaces @ corr)/len(corr)

    # Independent block Fourier expansion of the two factors given L.
    subsets = np.array(list(product((False, True), repeat=r)))
    raw = X.reshape(-1, r, k).prod(axis=2)
    def walsh(Y):
        return np.array([Y[:, A].prod(axis=1) for A in subsets])

    z = X @ L.ravel()
    q = walsh(raw) @ np.sign(z)/len(X)
    modes = walsh(gates)
    fhat = modes @ G/len(X)
    assert np.all(q[subsets.sum(axis=1) % 2 == 0] == 0)
    pair = (q @ modes)*(q @ fhat)
    assert np.array_equal(direct, pair)
    print(f"{len(X)} inputs, {len(corr)} coefficient sign patterns. Exact paired identity passed.")

    # Smooth at a fixed noise level. Compare quadrature to a direct sum.
    tau = .65
    target = walsh(raw) @ erf(z/(sqrt(2)*tau))/len(X)
    for A, expected in zip(subsets, target):
        if A.sum() % 2 == 0:
            assert abs(expected) < 1.e-13
            continue

        def integrand(t):
            u = np.sin(t*L[A]).prod()*np.cos(t*L[~A]).prod()
            return np.exp(-.5*(tau*t)**2)*u/t if t else 0.

        integral = quad(integrand, 0., 15./tau, epsabs=2.e-12, limit=400)[0]
        actual = (2/pi)*(-1)**((k*A.sum()-1)//2)*integral
        assert abs(actual-expected) < 2.e-10
    print("Gaussian smoothing identity checked for all eight block Fourier coefficients.")


def derivatives():
    # Gaussian integration by parts versus the beta integral in the proof.
    for k in [3, 5, 7]:
        h = quad(lambda x: np.tanh(x)*eval_hermitenorm(k, x)*np.exp(-x*x/2),
                 0, 12, epsabs=1.e-12)[0]*sqrt(2/pi)
        u = quad(lambda t: t**k*np.exp(-t*t/2)/np.sinh(pi*t/2),
                 0, 12, epsabs=1.e-12)[0]
        assert abs(h-(-1)**((k-1)//2)*u) < 1.e-10 and u > 1.e-3
        print(f"k={k}. Gaussian derivative moment {h:.7f} agrees with Fourier integral.")


def step():
    rng = np.random.default_rng(444)
    d, m, M = 9, 6, 17
    X = cube(d)
    f = np.sign(X.reshape(-1, 3, 3).prod(axis=2).sum(axis=1))
    W = rng.normal(size=(m, d))/sqrt(d)
    V = rng.normal(size=(M, m))/(m*M)**.25
    a = rng.normal(size=M)

    def fields(W, V, a):
        h = np.tanh(X @ W.T)
        H = np.tanh(h @ V.T)
        F = H @ a/M
        return h, H, f-F

    h, H, r = fields(W, V, a)
    q = a*(1-H*H)
    da = r @ H/len(X)
    dV = (r[:, None]*q).T @ h/len(X)
    dW = (r[:, None]*(1-h*h)*(q @ V)).T @ X/len(X)
    direction = [rng.normal(size=x.shape) for x in [W, V, a]]
    expected = -sum((x*y).sum() for x, y in zip(direction, (dW, dV, da)))/M
    moved = [x+1.e-19j*y for x, y in zip((W, V, a), direction)]
    derivative = np.mean(fields(*moved)[-1]**2).imag/(2.e-19)
    assert abs(derivative-expected) < 1.e-11
    print("Common physical step on W, V and a agrees with complex-step differentiation.")


def exponents():
    # Worst sample/width endpoints for a range of odd k.
    xi = Fraction(1, 2000)
    assert Fraction(1, 24) < Fraction(1, 20)
    assert Fraction(1, 20)+Fraction(1, 200) < Fraction(56, 1000) < Fraction(1, 16)
    assert xi < Fraction(1, 440)
    assert Fraction(3, 4)-2 < 0  # union over small reverse signals
    for k in range(3, 20, 2):
        # Relative exponents of both remainders in the gate calculation.
        assert (3-2*k)-(1-k) < 0 and Fraction(5, 2)-2*k+k < 0
        for N in [k+1, k+10, 100]:
            # Mixed derivative sublevel argument and union over m*n pairs.
            small = Fraction(3, 4)+N+3-(N+7)+Fraction(1, 20*(k-1))
            A = (k+2)*(N+10)-(k-1)//2
            assert small < 0 and A-2-(k-1)*(N+7) > 1
    print("Selected exponent inequalities passed in rational arithmetic.")


if __name__ == '__main__':
    orbit()
    derivatives()
    step()
    exponents()
