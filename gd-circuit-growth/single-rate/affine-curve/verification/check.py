"""Finite numerical checks for the first learning curve."""
from math import atan, log, pi, sqrt

import numpy as np


def close(x, y, tol=2e-11):
    np.testing.assert_allclose(x, y, rtol=tol, atol=tol)


def clock(w):
    # -w + integral_w^infinity 1/(u^3-1) du
    return -w + (log(w*w + w + 1) - 2*log(w-1))/6 - atan(sqrt(3)/(2*w+1))/sqrt(3)


def profile():
    x, weights = np.polynomial.legendre.leggauss(200)
    v = (x+1)/2
    print("w, scaled time, projection fraction")
    for w in (5., 2., 1.5, 1.1, 1.01, 1.001):
        # Substitution u=w/v for the upper infinite range
        integral = weights @ (w*v/(w**3 - v**3))/2
        close(clock(w), -w + integral, 5e-10)
        delta = 2e-6 * (w-1)
        derivative = (clock(w+delta) - clock(w-delta))/(2*delta)
        close(derivative * (1/w**3 - 1), 1, 2e-7)
        print(f"{w:.3f} {clock(w):+.7f} {w**(-3):.7f}")


def unit(rng, size):
    v = rng.normal(size=size)
    return v / np.linalg.norm(v)


def radial(rng):
    # Hessian of a^T V W v at the unit rank-one product
    l, r, d = 5, 6, 4
    a, y, v = unit(rng, l), unit(rng, r), unit(rng, d)
    V = np.outer(a, y)
    W = np.outer(y, v)

    def flat(x, A, B):
        return np.concatenate([x, A.ravel(), B.ravel()])

    def action(z):
        g = z[:l]
        H = z[l:l+l*r].reshape(l, r)
        N = z[l+l*r:].reshape(r, d)
        return flat(H @ W @ v + V @ N @ v, np.outer(g, W @ v) + np.outer(a, N @ v),
                    np.outer(V.T @ g + H.T @ a, v))

    xi = flat(a, V, W) / sqrt(3)
    h = np.array([action(row) for row in np.eye(len(xi))]).T
    close(h, h.T)
    close(h @ xi, 2 * xi)
    transverse = np.linalg.eigvalsh(h - 2 * np.outer(xi, xi))
    assert np.max(np.abs(transverse)) < 1 + 3e-12
    print("Product Hessian, radial eigenvalue and transverse norm OK")


def difference_map(rng):
    # Secant formula for a single input. Multiplication by any sample residual
    # and summation are linear. The first layer is held at a common value.
    m = 14
    u = rng.normal(size=m) / sqrt(m)

    def triple():
        return [rng.normal(size=shape)/sqrt(m) for shape in (m, (m, m), (m, m))]

    a, V, W = triple()
    aa, VV, WW = triple()
    da, dV, dW = a-aa, V-VV, W-WW
    phi = np.tanh

    def mask(z):
        return 1 - phi(z)**2

    def forward(a, V, W):
        z2 = sqrt(m)*W @ u
        u2 = phi(z2)/sqrt(m)
        z3 = sqrt(m)*V @ u2
        u3 = phi(z3)/sqrt(m)
        A, D = mask(z2), mask(z3)
        grad = u3, np.outer(D*a, u2), np.outer(A*(V.T @ (D*a)), u)
        return z2, z3, u2, A, D, grad

    z2, z3, u2, A, D, grad = forward(a, V, W)
    zz2, zz3, uu2, AA, DD, ggrad = forward(aa, VV, WW)
    B2 = (phi(z2) - phi(zz2))/(z2-zz2) * (dW @ u)
    B3 = dV @ u2 + VV @ B2
    C2 = sqrt(m)*(A-AA)/(z2-zz2) * (dW @ u)
    C3 = sqrt(m)*(D-DD)/(z3-zz3) * B3
    diff3 = (phi(z3) - phi(zz3))/(z3-zz3) * B3
    diff2 = np.outer(DD*da + C3*a, u2) + np.outer(DD*aa, B2)
    diff1 = np.outer(C2*(V.T @ (D*a)) + AA*(dV.T @ (D*a))
                     + AA*(VV.T @ (DD*da + C3*a)), u)
    for secant, new, old in zip((diff3, diff2, diff1), grad, ggrad):
        close(secant, new-old)
    print("Three-coordinate gradient secant identity OK")


if __name__ == "__main__":
    rng = np.random.default_rng(20261228)
    profile()
    radial(rng)
    difference_map(rng)
