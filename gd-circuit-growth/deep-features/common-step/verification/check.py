"""Finite algebraic checks. Requires Python 3 and NumPy.

The high-dimensional scalar formulas use binomial probabilities, not
direct evaluation of the very small differences between total predictions.
"""
from itertools import product
from math import comb, sqrt
import numpy as np


def gradients():
    rng = np.random.default_rng(382)
    m, d, n = 17, 13, 15
    X = rng.normal(size=(d, n))
    Y = (rng.random(n) > .5).astype(float)
    b, ca = .37, 1.42
    params = [rng.normal(size=(m, d))/sqrt(d), rng.normal(size=(m, m)),
              rng.normal(size=m)]

    def evaluate(raw):
        U, M, A = sqrt(b)*raw[0], raw[1]/sqrt(m), sqrt(ca)*raw[2]
        u = U @ X
        h = np.minimum(1, abs(u))
        z = M @ h
        H = np.maximum(-1, z)
        err = A @ H/m - Y
        g2 = (z > -1)*A[:, None]*err/(m*n)
        g1 = (abs(u) < 1)*np.sign(u)*(M.T @ g2)
        return err @ err/(2*n), [sqrt(b)*g1 @ X.T,
                                g2 @ h.T/sqrt(m),
                                sqrt(ca)*H @ err/(m*n)]
    _, g = evaluate(params)
    for i in range(len(params)):
        v = rng.normal(size=params[i].shape)

        def at(t):
            state = list(params)
            state[i] = state[i] + t*v
            return evaluate(state)[0]

        fd = (at(1e-6)-at(-1e-6))/2e-6
        assert abs(fd-(g[i]*v).sum()) < 1e-7
    print("Common raw gradient reproduces all three effective update factors.")


def corners():
    rng = np.random.default_rng(731)
    u = rng.uniform(.25, 2, 400)
    v = rng.uniform(.01, 2, 400)
    w = rng.uniform(.25, 2, 400)
    slope = rng.uniform(.01, 3, 400)
    b = .05
    n1 = v*(np.minimum(w*(u+b*slope), 1)+np.minimum(w*(u-b*slope), 1))/2
    n2 = v*np.minimum(w*u, 1)-v*np.maximum(b*w*slope-abs(1-w*u), 0)/2
    assert np.max(abs(n1-n2)) < 1e-12
    print("The two signs give the exact triangular clipping correction.")


def check_tables(k):
    d = 3*k+2
    r = np.arange(-k, k+1, 2)
    p = np.array([comb(k, j)/2**k for j in range(k+1)])
    parity = (-1.)**((k-r)//2)
    rev = parity*(1-2*(abs(r) == 1))
    nu = p @ (r*rev)/k
    assert abs(nu + 4*(-1)**(k//2)*p[k//2]/k) < 1e-12
    arrays = []
    S = np.array([r+2*k/(k-1)*c for c in [-2, 0, 2]])
    weighted = np.array([(1+np.sign(r-2))/4, np.full_like(p, .5),
                         (1+np.sign(r+2))/4])*p
    m = (k-r)/2
    for eta in (d**-5, 2*d**-5):
        below, upto = [], []
        for a in r:
            base = weighted * (1 + eta*a*r/k)
            below.append(np.sum(base*(S < a)))
            upto.append(np.sum(base*(S <= a)))
        below, upto = np.array(below), np.array(upto)
        assert np.allclose(upto-below, p*(1+eta*r*r/k)/2, rtol=1e-11, atol=1e-14)
        L = eta*nu*parity*p/2
        tl = L*m/k
        tr = -L*(k-m)/k
        for j in range(k+1):
            assert abs(tl[j] - eta*nu*.5*(parity[:j+1] @ p[:j+1])) < 1e-12*eta
            assert abs(tr[j] - eta*nu*.5*(parity[:j] @ p[:j])) < 1e-12*eta
        D = (upto*m - below*(k-m))/k
        assert np.allclose(D, -r*below/k + m*p*(1+eta*r*r/k)/(2*k))
        arrays.append((np.min(abs(D[r>0])), eta, D, L, upto, below, tl, tr))
    _, eta, D, L, upto, below, tl, tr = max(arrays, key=lambda row: row[0])
    # Derivative in T divided by the common positive factor. Only the
    # leading clipping derivative is used. It is affine in T.
    for T in (-k, k):
        value = (upto+T*tl)*tl + (below+T*tr)*tr
        assert np.all(np.sign(value) == np.sign(D*L))
    beta = d**-40
    sep = abs(D)/(k*abs(L)+beta*(below+upto))
    assert sep.min() > 100
    return sep.min()


def conditional(k=7):
    # Integrate the second block analytically. Enumerate the rest of the bits.
    X = np.array(list(product([-1., 1.], repeat=k+2)))
    c = X[:, :2].sum(axis=1)
    R = X[:, 2:].sum(axis=1)
    A = (c != 0)*np.sign(R+c)
    p = comb(k, k//2)/2**k
    assert np.allclose(A @ X/len(A), [p, p]+[(k-1)*p/(2*k)]*k)
    print("Direct enumeration verifies the affine score of the pilot branch.")


if __name__ == '__main__':
    gradients()
    corners()
    conditional()
    values = [check_tables(k) for k in range(11, 200, 2)]
    print("Conditional moment and slope checks passed for all odd k from 11 to 199.")
    print("Minimum separation-to-remainder-scale ratio: %.2e" % min(values))
