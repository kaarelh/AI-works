#!/usr/bin/env python3
"""Finite identities in Sample and step thresholds for deep networks.
Python 3 and NumPy. No training curves here certify the asymptotic theorems.
"""
from itertools import product
from math import comb

import numpy as np


def cube(d):
    return np.array(list(product([-1., 1.], repeat=d)))


def jacobian():
    g = np.random.default_rng(83)
    d, m, levels = 3, 7, 3
    x = cube(d)
    weights = [g.normal(size=(m, j))/np.sqrt(j) for j in [d, m, m]]
    biases = [g.normal(size=m) for _ in range(levels)]
    readout = g.normal(size=m)/np.sqrt(m)
    pars = weights + biases + [readout]
    multiplier = m**(-.21)

    def predict():
        h = [x]
        for w, b in zip(weights, biases):
            h.append(np.tanh(h[-1] @ w.T + b))
        return multiplier*h[-1] @ readout, h

    _, h = predict()
    gram = h[-1] @ h[-1].T
    p = readout
    for i in range(levels-1, -1, -1):
        delta = p*(1-h[i+1]**2)
        gram += (1 + h[i] @ h[i].T)*(delta @ delta.T)
        p = delta @ weights[i]
    columns = []
    eps = 1e-5
    for par in pars:
        for idx in np.ndindex(par.shape):
            val = par[idx]
            par[idx] = val + eps
            hi, _ = predict()
            par[idx] = val - eps
            lo, _ = predict()
            par[idx] = val
            columns.append((hi-lo)/(2*eps))
    numeric = np.array(columns).T
    np.testing.assert_allclose(numeric @ numeric.T/multiplier**2, gram,
                               atol=1e-8, rtol=1e-8)
    print("All-parameter Jacobian Gram agrees with finite differences on 8 inputs.")


def powers():
    count = 0
    for d in range(2, 10):
        x = cube(d)
        z = cube(d+1)
        for p in range(1, 14):
            eigen = np.array([np.mean(z[:, :j].prod(1)*z.mean(1)**p)
                              for j in range(d+2)])
            assert min(eigen) > -1e-14 and max(eigen[2:]-eigen[:-2]) < 1e-14
            reduced = np.array([np.mean(x[:, :j].prod(1)*((1+x.sum(1))/(d+1))**p)
                                for j in range(d+1)])
            np.testing.assert_allclose(reduced, eigen[:-1]+eigen[1:], atol=1e-14)
            count += 1
    print(f"Parity monotonicity and augmented-bias spectra passed {count} cube cases.")


def loo():
    rng = np.random.default_rng(25)
    count = 0
    for n in [1, 2, 9, 25]:
        X = cube(4)[rng.integers(16, size=n+1)]
        y = rng.normal(size=n+1)
        G = np.exp(X @ X.T/4)
        # Step size chosen for full and reduced matrices, keeping n fixed.
        a = .08/n
        B = np.eye(n+1) - a*G
        residual = [y]
        for _ in range(15):
            residual.append(B @ residual[-1])
        for i in range(n+1):
            keep = np.arange(n+1) != i
            gradient = G.copy()
            gradient[:, i] = 0
            reduced = np.eye(n+1) - a*gradient
            leave = y.copy()
            column = G[:, i].copy()
            coefficients = []
            for t, rt in enumerate(residual):
                direct = rt[i] + a*sum(c*residual[t-1-j][i]
                                       for j, c in enumerate(coefficients))
                assert abs(direct - leave[i]) < 1e-12
                assert -1e-12 <= column[i] <= G[i, i]+1e-12
                coefficients.append(column[i])
                # Independent recurrence restricted to the retained observations.
                leave -= a*G[:, keep] @ leave[keep]
                column = reduced @ column
                count += 1
    print(f"Leave-one-out convolution passed {count} tests, including repeated inputs.")


def necessary():
    x = cube(5)
    K = np.exp(x @ x.T/5)
    rng = np.random.default_rng(98)
    count = 0
    for j in range(4):
        target = x[:, :j].prod(1)
        eig = target @ K @ target / len(x)**2
        for n in [1, 5, 17]:
            take = rng.choice(len(x), n, replace=False)
            z = target[take]
            G = K[np.ix_(take, take)]
            c = np.linalg.eigvalsh(G-eig*np.outer(z, z)).min()
            assert c > 0
            coeff = np.zeros(n)
            alpha = .08
            for t in range(31):
                learned = target @ (K[:, take] @ coeff)/len(x)
                assert learned <= 1-(1-alpha*eig)**t + 1e-12
                assert learned <= n*eig/(c+n*eig) + 1e-12
                coeff += alpha/n*(z-G @ coeff)
                count += 1
    print(f"Jensen and sample-span bounds passed {count} finite training tests.")


def relu_kernel(u, depth):
    # Unit biases. Exact Gaussian integrations for ReLU and its derivative.
    q = u
    diag = 1.
    k = None
    for level in range(depth):
        v = diag + 1
        a = np.arccos(np.clip((q + 1)/v, -1, 1))
        p = (np.pi - a)/(2*np.pi)
        q = (np.sin(a) + (np.pi-a)*np.cos(a))*v/(2*np.pi)
        diag = v/2
        k = q if level == 0 else q + k*p
    return q, k


def variance():
    # Hamming shell sum on all 2^d points without enumerating the cube.
    d = 30
    u = 1 - 2*np.arange(d+1)/d
    q, k = relu_kernel(u, depth=3)
    coefs = np.array([[sum((-1)**h*comb(j, h)*comb(d-j, i-h)
                            for h in range(max(0, i+j-d), min(i, j)+1))
                        for i in range(d+1)] for j in range(d+1)]) / 2**d
    mult = np.array([comb(d, j) for j in range(d+1)])
    mu = coefs @ q
    lam = coefs @ k
    assert min(mu) > 0 and min(lam-mu) > 0
    np.testing.assert_allclose([mult @ mu, mult @ lam], [q[0], k[0]], atol=3e-9)
    steps = [0, d, d**2, d**3, d**4]
    # Expected random-output component in population kernel training.
    remaining = [mult @ (mu*(1-.1*lam)**(2*t)) for t in steps]
    assert np.all(np.diff(remaining) < 0)
    print("Unit-bias 3-hidden-layer ReLU, d=30, population kernel, alpha=0.1")
    print("Steps and remaining random-initialization contribution to expected test MSE")
    for t, v in zip(steps, remaining):
        print(f"{t:7d}  {v:.8f}")


if __name__ == "__main__":
    jacobian()
    powers()
    loo()
    necessary()
    variance()
