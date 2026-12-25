"""Finite consistency checks for A common feature rate at full Gaussian initialization."""

from fractions import Fraction
from itertools import product
from math import comb, factorial, sqrt
import numpy as np


def rule(k):
    """Count the labels and first two correlation profiles exactly."""
    counts = {s: comb(k, (k+s)//2) for s in range(-k, k+1, 2)}
    parity = {s: (-1)**((k-s)//2) for s in counts}
    f = {s: 1 if abs(s) in (1, 5, 7) else parity[s] for s in counts}
    mass = lambda j: Fraction(2*counts[j], 1 << k)
    mu = Fraction(sum(counts[s]*f[s] for s in counts), 1 << k)
    xi = Fraction(sum(counts[s]*f[s]*s for s in counts), k*(1 << k))
    assert mu == mass(1)+mass(5)+mass(7)
    assert xi == (mass(1)+5*mass(5)-7*mass(7))/k
    assert 0 < k*abs(xi) <= mu/2
    profiles = set()
    for zeta in [-1, 1]:
        for s in counts:
            scores = tuple(r*(mu*(1+r*zeta)+xi*s)/2 for r in (-1, 1))
            assert sum(scores) == mu*zeta
            assert scores[1]-scores[0] >= mu/2
            profiles.add(scores)
    assert len(profiles) == 2*(k+1)
    print(f'k={k}, {len(profiles)} distinct profiles, '
          f'orientation-only MSE {float(1-mu**2):.8f}')


def gradients():
    rng = np.random.default_rng(1039)
    n, d, m = 37, 19, 23
    x = rng.choice([-1., 1.], size=(n, d))
    y = rng.choice([-1., 1.], size=n)
    R = 2.4
    B = rng.normal(size=(m, d))/sqrt(d)
    beta, b, a = rng.normal(size=(3, m))
    W = rng.normal(size=(m, m))

    def forward():
        phi = lambda z: np.maximum(z, .5*z)
        h = phi(x @ B.T+beta)
        H = phi(h @ W.T/sqrt(m)+b)
        r = y-(H @ a)/(m*sqrt(d))
        return h/R, H/R, r, .5*(r @ r)/n

    for _ in range(2):
        h, H, r, _ = forward()
        top = r[:, None]*a*np.where(H < 0, .5, 1.)
        bottom = (top @ W/sqrt(m))*np.where(h < 0, .5, 1.)
        moves = [(B, R*bottom.T @ x/n), (beta, R*bottom.mean(axis=0)),
                 (W, R*R*top.T @ h/(sqrt(m)*n)), (b, R*top.mean(axis=0)),
                 (a, R*R*H.T @ r/n)]
        for param, move in moves:
            v = rng.normal(size=param.shape)
            old = param.copy()
            eps = 1.e-7
            param[:] = old+eps*v
            plus = forward()[-1]
            param[:] = old-eps*v
            minus = forward()[-1]
            param[:] = old
            step = R*m*sqrt(d)*(minus-plus)/(2*eps)
            assert abs(step-(v*move).sum()) < 2.e-6
        for param, move in moves:
            param += move
    print('Physical finite differences match all five arrays in both common-rate steps.')


def hermite():
    """Tensor quadrature for vector Hermite polynomials, including a nonlinear first moment."""
    d = 3
    x = np.array(list(product((-1, 1), repeat=d)))
    nodes, weights = np.polynomial.hermite_e.hermegauss(7)
    weights /= np.sqrt(2*np.pi)
    indices = np.array(list(product(range(7), repeat=d)))
    B = nodes[indices]/np.sqrt(d)
    probs = weights[indices].prod(axis=1)
    coefficients = np.array([[1., -.1], [.8, .7], [.6, -.8], [.2, .7], [-.1, .2]])
    energy = (coefficients**2).mean(axis=1)

    def field(values):
        h = np.polynomial.hermite_e.hermevander(values, 4)
        h /= np.sqrt([factorial(i) for i in range(5)])
        return h @ coefficients

    values = field(B @ x.T)
    constant_error = values.mean(axis=1)-coefficients[0]
    linear_error = np.einsum('bnc,nd->bcd', values, x)/len(x)
    linear_error -= coefficients[1, :, None]*B[:, None, :]
    e0 = probs @ (constant_error**2).mean(axis=1)
    e1 = probs @ (linear_error**2).sum(axis=2).mean(axis=1)
    rho = (x @ x.T)/d
    assert abs(e0-sum(energy[j]*(rho**j).mean() for j in range(1, 5))) < 1.e-12
    assert abs(e1-d*sum(energy[j]*(rho**(j+1)).mean() for j in range(2, 5))) < 1.e-12
    for delta in (.5, .25, .125):
        def noise(t):
            field_inputs = t*nodes[:, None]+sqrt(1-t*t)*nodes
            return np.einsum('j,ijc->ic', weights, field(field_inputs))
        first = (noise(delta)-noise(-delta))/(2*delta)
        err = first-nodes[:, None]*coefficients[1]
        assert abs(weights @ (err**2).mean(axis=1)-energy[3]*delta**4) < 1.e-12
    print('Hermite quadrature matches both moment identities and the central difference error.')


def conditioned_batch():
    """Check the projected block identity and the covariance lower bound."""
    rng = np.random.default_rng(2491)
    m, count = 173, 9
    W = rng.normal(size=(m, m))
    p, k, a = rng.normal(size=(3, m))
    H = rng.normal(size=(m, count+2))
    eye = np.eye(m)

    def complement(columns):
        basis = np.linalg.qr(columns)[0]
        return eye-basis @ basis.T

    V = complement(p[:, None])
    U = complement(k[:, None])
    known = W @ (eye-V) @ H+(eye-U) @ W @ V @ H
    residual = U @ W @ V @ H
    assert np.allclose(known+residual, W @ H)
    V_bar = complement(np.c_[p, H[:, -2:]])
    projected = H[:, :count].T @ V_bar @ H[:, :count]/m
    gamma = np.linalg.eigvalsh(projected)[0]
    whole = H.T @ V @ H/m
    whole[:count, :count] -= gamma*np.eye(count)
    assert np.linalg.eigvalsh(whole)[0] > -1.e-12
    # Restricted norm on the joint query span.
    cols = a[:, None]*np.where(W @ H > 0, 1., .5)
    old = np.c_[a, cols[:, -2:]]
    new = complement(old) @ cols[:, :count]
    subset = abs(a) <= .25
    all_rows = np.linalg.qr(np.c_[old, new])[0]
    old_rows = np.linalg.qr(old)[0]
    measured = np.linalg.norm(all_rows[subset], ord=2)
    bound = np.linalg.norm(old_rows[subset], ord=2)
    bound += np.linalg.norm(new[subset], ord='fro')/np.linalg.svd(new, compute_uv=False)[-1]
    assert measured <= bound
    print('Matrix conditioning, residual covariance and restricted span inequalities verified.')


if __name__ == '__main__':
    for k in (255, 1023):
        rule(k)
    gradients()
    hermite()
    conditioned_batch()
