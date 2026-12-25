"""Small deterministic identities from the proof. Requires Python 3 and NumPy."""
from itertools import product, permutations
import numpy as np


def cube(d):
    return np.asarray(list(product((-1, 1), repeat=d)), dtype=int)


def cycle(x):
    p, q, r, s = x[:, :4].T
    return (p*q + q*r + r*s - s*p)//2


def signed_group(x, label):
    d = x.shape[1]
    f = label(x)
    for perm in permutations(range(d)):
        for s in x:
            g = s[:, None] * np.eye(d, dtype=int)[list(perm)]
            ratio = label(x @ g.T) * f
            if np.all(ratio == ratio[0]):
                yield g, ratio[0]


def phi_jac(t, x):
    a = t[:, :1]
    y = np.column_stack([np.ones(len(x)), x])
    h = np.tanh(t[:, 1:] @ y.T)
    jac = np.concatenate((h[:, :, None],
                          (a*(1-h*h))[:, :, None]*y[None]), axis=-1)
    return a*h, jac


def check(label, d, k):
    x = cube(d)
    f = label(x)
    assert np.all(f*f == 1)
    group = list(signed_group(x, label))
    assert {tuple(g @ x[0]) for g, _ in group} == set(map(tuple, x))
    for mask in product((0, 1), repeat=d):
        if sum(mask) != k:
            assert not np.sum(f*np.prod(x**mask, axis=1))

    # Exact orbit quadrature for the reduction, rather than a simulation
    # of the iid finite-width theorem.
    rng = np.random.default_rng(218)
    a, b = rng.normal(size=2)
    w = rng.normal(size=d)/np.sqrt(d)
    t = np.asarray([[sign*a, b, *(g @ w)] for g, sign in group])
    s = t.copy()
    scale = d**0.4
    for _ in range(50):
        h, j = phi_jac(t, x)
        F = scale*h.mean(axis=0)
        h2, j2 = phi_jac(s, x)
        m = scale*(h2*f).mean()
        assert np.max(abs(F-m*f)) < 4e-12
        t += 0.03*np.einsum('x,rxi->ri', f-F, j)/len(x)
        s += 0.03*(1-m)*np.einsum('x,rxi->ri', f, j2)/len(x)
        assert np.max(abs(t-s)) < 4e-12

    # The signed square in the one-sided coupling is the leading term
    # from a backwards Taylor expansion of each row.
    z = t + 1e-3*rng.normal(size=t.shape)
    hz, jz = phi_jac(z, x)
    delta = scale*(hz-phi_jac(t, x)[0]).mean(axis=0)
    lhs = np.mean(np.einsum('rxi,ri->rx', jz, z-t)*delta)
    rhs = np.mean(delta**2)/scale
    err = np.mean(np.sum((z-t)**2, axis=1))*np.sqrt(np.mean(delta**2))
    assert abs(lhs-rhs) <= 3*(1+np.max(abs(z[:, 0])))*err
    print(f'd={d}, degree={k}, symmetries={len(group)}: OK')


if __name__ == '__main__':
    check(lambda x: x[:, 1]*x[:, 2], 4, 2)
    check(cycle, 4, 2)
    check(lambda x: cycle(x)*x[:, 4], 5, 3)
