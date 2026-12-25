"""Finite checks for the chain of parity-masked decisions.

Run with Python 3 and NumPy.  Tests algebraic identities, not the asymptotic
bounds on the training budget.
"""
from itertools import product
from math import comb, sqrt, erfc
import numpy as np


def signs(n):
    return np.array(list(product([-1, 1], repeat=n)), dtype=float)


def moments():
    for k in (5, 7, 9, 11):
        X = signs(k+2)
        U, C = X[:, :k], X[:, k:]
        R = U.sum(1)
        c = C.sum(1)
        first = (c != 0)*np.sign(R+c+2)
        middle = (c != 0)*np.sign(R+c)
        last = U.prod(1)*(1-2*(abs(R) == 1))
        p = comb(k, k//2)/2**k
        p0 = comb(k-1, k//2)/2**(k-1)
        mu = k*p0/(k+3)
        t1 = (k*k+3)*p0/(2*(k+1)*(k+3))
        t2 = (k-1)*p/(2*k)
        t3 = -4*(-1)**(k//2)*p/k
        assert abs(first.mean()-mu) < 1e-12
        for f, v in [(first, [t1]*k + [mu, mu]),
                     (middle, [t2]*k + [p, p]),
                     (last, [t3]*k + [0, 0])]:
            assert np.max(abs(X.T@f/len(X)-v)) < 1e-12
    print("Exact cube averages agree with the three block correlation formulas.")


def residuals():
    k, H = 3, 3
    X = signs(H*k+2*(H-1))
    P = np.ones(len(X))
    y = np.zeros(len(X))
    prefix = []
    for j in range(H):
        U = X[:, j*(k+2):j*(k+2)+k]
        if j == H-1:
            y += P*U.prod(1)*(1-2*(abs(U.sum(1)) == 1))
            break
        c = X[:, j*(k+2)+k:(j+1)*(k+2)].sum(1)
        y += P*(c != 0)*np.sign(U.sum(1)+c+2*(j == 0))
        P *= (c == 0)*U.prod(1)
        prefix.append(y.copy())
    assert np.all(abs(y) == 1)
    for j in (1, 2):
        conditional = y.reshape((2**(j*(k+2)), -1)).mean(axis=1)
        assert np.all(prefix[j-1].reshape((len(conditional), -1)) ==
                      conditional[:, None])
        assert np.mean((y-prefix[j-1])**2) == 2**(-j)
    print("Three-block conditional means and residuals agree on 8192 inputs.")


def corner():
    for k in range(3, 122, 2):
        for m in range(k+1):
            r = k-2*m
            exact = sum((-1)**j*comb(k, j)*max(r, k-2*j)
                        for j in range(k+1))
            formula = (0 if m in (0, k)
                       else 2*(-1)**(m-1)*comb(k-2, m-1))
            assert exact == formula
    for i in range(1, 21):
        b = 1+sum(1+2*sum(4**j for j in range(1, r+1)) for r in range(1, i+1))
        assert 9*b == 32*4**i-23-15*i
        assert b+1 <= 4**(i+1)
    print("Alternating-sum corner identity passed through k=121. Scale bounds passed.")
    k, r = 15, 3
    p = [(-1)**j*comb(k, j)/2**k for j in range(k+1)]
    vals = [max(r, k-2*j) for j in range(k+1)]
    limit = -np.exp(-.5)/sqrt(2*np.pi)*np.dot(p, vals)
    assert abs(limit) > .001
    for eps in (.001, .0001, .00001):
        value = sum(x*.5*erfc(-1/(sqrt(2)*(1+eps*y))) for x, y in zip(p, vals))/eps
        assert abs(value/limit - 1) < 10*eps
    print("One-sided expansion of the joint gate probability agrees with the corner term.")


def derivatives():
    rng = np.random.default_rng(23892)
    d, m, n = 11, 17, 8
    X = rng.choice([-1., 1.], (d, n))
    Y = rng.choice([-1., 1.], n)
    theta = [rng.normal(size=(m, d))/sqrt(d)]
    theta += [rng.normal(size=(m, m)) for _ in range(3)]
    theta += [rng.normal(size=m)]
    H = len(theta)-1

    def eval_at(t):
        h = [X]
        for i in range(H):
            h.append(np.maximum(0, 1 + t[i] @ h[-1]/(sqrt(m) if i else 1)))
        r = t[-1] @ h[-1]/m-Y
        loss = r @ r/(2*n)
        grad = [None]*(H+1)
        grad[-1] = h[-1] @ r/(m*n)
        p = t[-1][:, None]*r/(m*n)
        for i in reversed(range(H)):
            p = p*(h[i+1] > 0)
            grad[i] = p @ h[i].T/(sqrt(m) if i else 1)
            p = t[i].T @ p/sqrt(m)
        return loss, grad

    _, grad = eval_at(theta)
    for i in range(len(theta)):
        u = rng.normal(size=theta[i].shape)

        def value(t):
            point = theta[:]
            point[i] = point[i] + t*u
            return eval_at(point)[0]
        h = 1e-6
        fd = (value(h)-value(-h))/(2*h)
        assert abs(fd-(grad[i]*u).sum()) < 1e-7

    for j in range(4):
        Z, V = rng.normal(size=(2, m))
        G = rng.normal(size=(m, m))/sqrt(m)
        G -= np.outer(Z, Z @ G)/(Z @ Z)
        G += np.outer(Z, V)/(sqrt(m)*np.linalg.norm(Z))
        assert np.allclose(G.T @ Z, np.linalg.norm(Z)*V/sqrt(m))
    print("All four hidden gradients and the readout passed finite differences.")
    print("Conditional matrix formula reproduced the normalized transpose queries.")


if __name__ == '__main__':
    moments()
    residuals()
    corner()
    derivatives()
