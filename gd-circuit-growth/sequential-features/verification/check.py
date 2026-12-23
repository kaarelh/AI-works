"""Algebra and finite illustrations. Does not establish the theorem."""
import math

import numpy as np


def cube(n):
    return (1 - 2 * ((np.arange(2**n)[:, None] >> np.arange(n)) & 1)).astype(float)


def targets(x, signs, index):
    z = np.cumprod(x[:, np.arange(len(index)), index] * signs, axis=1)
    return z, np.sign(z.sum(axis=1))


def forward_backward(w, x, y):
    """Return scores, hinge loss and negative gradient multiplied by width."""
    n, k, _ = x.shape
    t = np.tanh(np.einsum('nkd,kmd->nkm', x, w))
    b = t.mean(axis=-1)
    h = np.ones((n, k+1))
    z = np.empty((n, k))
    der = np.empty_like(z)
    a = np.tanh(4.)
    for i in range(k):
        z[:, i] = h[:, i] * b[:, i]
        p = np.tanh(4*z[:, i])
        h[:, i+1] = (p / a)**3
        der[:, i] = 12*(1-p*p)*p*p / a**3
    f = z.sum(axis=1)
    hinge = 0.5-y*f
    B = np.ones_like(z)
    for i in range(k-2, -1, -1):
        B[:, i] += der[:, i]*b[:, i+1]*B[:, i+1]
    factor = (y*(hinge > 0))[:, None]*B*h[:, :-1]
    update = np.einsum('nk,nkm,nkd->kmd', factor, 1-t*t, x) / n
    return f, np.maximum(hinge, 0).mean(), update


def check_grad():
    rng = np.random.default_rng(9571)
    n, k, m, d = 23, 5, 3, 2
    x = rng.choice([-1., 1.], size=(n, k, d))
    y = rng.choice([-1., 1.], size=n)
    w = rng.normal(size=(k, m, d))
    u = rng.normal(size=w.shape)
    _, _, update = forward_backward(w, x, y)
    eps = 1e-6
    numeric = (forward_backward(w+eps*u, x, y)[1] -
               forward_backward(w-eps*u, x, y)[1]) / (2*eps)
    expected = -(update*u).sum() / m
    np.testing.assert_allclose(expected, numeric, atol=1e-7)
    print('All-parameter directional derivative check passed.')


def check_moments():
    for k in range(1, 14, 2):
        z = cube(k)
        y = np.sign(z.sum(axis=1))
        prefix = z.cumsum(axis=1)
        acc = 0.5
        for i in range(k):
            previous = 0 if i == 0 else prefix[:, i-1]
            mask = y*previous < 0.5
            R = math.ceil(4*math.sqrt(k))
            assert (mask*y*z[:, i]).mean() >= 1/R
            if i % 2 == 0:
                new = (y*prefix[:, i] > 0).mean()
                assert new-acc >= 1/(8*k)
                acc = new
        assert acc == 1
    print('All majority moments and prefix gains through k=13 passed.')


def check_training():
    k, d = 5, 2
    x = cube(k*d).reshape(-1, k, d)
    z, y = targets(x, np.array([-1., 1., -1., -1., 1.]), np.array([0, 1, 1, 0, 1]))
    prefix = z.cumsum(axis=1)
    rng = np.random.default_rng(4142)
    delta = 0.05
    R = math.ceil(4*math.sqrt(k))
    P = 100*k*d*R
    q = P**(-6)
    tau = q / (d*math.sqrt(2*math.log(4*k*d/(delta*q))))
    eta = 16*R*math.ceil(math.log2(P))
    w_init = rng.normal(size=(k, 17, d))*tau
    for m in [1, 3, 17]:
        w = w_init[:, :m].copy()
        acc = []
        for i in range(k):
            w += eta*forward_backward(w, x, y)[2]
            f = forward_backward(w, x, y)[0]
            # Machine precision dominates the paper's q at these parameters.
            assert np.max(np.abs(f-prefix[:, i])) < 1e-12
            if i % 2 == 0:
                acc.append(float((f*y > 0).mean()))
        assert acc[-1] == 1.
        print(f'Full-cube updates, k=5, d=2, m={m}, odd-step accuracy {acc}')


if __name__ == '__main__':
    check_grad()
    check_moments()
    check_training()
