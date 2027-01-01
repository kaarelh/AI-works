"""Finite checks of the partition test, projection identities and updates.

Requires NumPy. The cube calculations use integers for grouping. The last
check uses small Gaussian networks for numerical differentiation only.
"""
from itertools import product
import numpy as np

rng = np.random.default_rng(248544)


def cube(d):
    return np.array(list(product((-1, 1), repeat=d)), dtype=np.int64)


def match(a, b, tol=2e-10):
    np.testing.assert_allclose(a, b, atol=tol, rtol=tol)


def partition(scores):
    return np.unique(scores, return_inverse=True, axis=0)[1].ravel()


def same(a, b):
    return np.array_equal(a[:, None] == a, b[:, None] == b)


def levels(x, y, both=False):
    t = np.column_stack((x, np.ones(len(y), dtype=np.int64)))
    block = np.zeros(len(y), dtype=int)
    while True:
        cells = (np.arange(max(block)+1)[:, None] == block)
        v = (cells*y) @ t
        if both:
            v = np.vstack((v, cells @ t))
        yield block, v
        nxt = partition(t @ v.T)
        if same(nxt, block):
            break
        assert len(set(zip(block, nxt))) == len(set(nxt))
        block = nxt


def geometry(x, y):
    block, v = list(levels(x, y))[-1]
    t = np.column_stack((x, np.ones(len(y))))
    proj = np.linalg.pinv(v) @ v
    match(proj @ proj, proj)
    match((t @ proj)[:, -1], 1.)
    means = []
    for j in range(max(block)+1):
        rows = t[block == j]
        means.append(rows.mean(axis=0))
        # Every fiber has constant projection equal to its unweighted mean.
        match(rows @ proj, np.broadcast_to(means[-1], rows.shape))
    means = np.array(means)
    match(v/v[:, -1:], means)
    # One generic linear direction and varying intercept produce a spanning
    # staircase of affine thresholds on the distinct projected points.
    values = means @ rng.normal(size=t.shape[1])
    ordered = np.sort(values)
    cuts = np.r_[ordered[0]-1, (ordered[:-1]+ordered[1:])/2]
    signs = np.sign(values[:, None]-cuts)
    assert np.linalg.matrix_rank(signs) == len(values)
    return block


def boolean_rules():
    x = cube(3)
    for bits in product((0, 1), repeat=len(x)):
        y = 1 + 3*np.array(bits)  # four times the paper's labels
        assert np.all(next(levels(x, y))[1] @ np.column_stack((x, 1+x[:, 0]*0)).T != 0)
        final = geometry(x, y)
        signed = 2*np.array(bits)-1
        both = list(levels(x, signed, both=True))[-1][0]
        shifted = list(levels(x, signed-5, both=True))[-1][0]
        assert same(final, both) and same(final, shifted)
    print("All 256 three-bit rules passed the projection, spanning-sign and shift checks")
    for d in range(2, 8):
        x = cube(d)
        y = np.prod(x, axis=1)
        assert len(list(levels(x, 5+3*y))) == 1
        assert len(list(levels(x, y, both=True))) == 1
    print("Parity stays in one group on 2 through 7 bits")


def triples():
    length = 3
    x = cube(3*length)
    sums = x.reshape(len(x), length, 3).sum(axis=2)
    triple = x.reshape(len(x), length, 3).prod(axis=2)
    g = np.ones(len(x), int)
    for j in reversed(range(length)):
        g = np.where(abs(sums[:, j]) == 1, np.sign(sums[:, j]), triple[:, j]*g)
        match(g @ x[:, 3*j:] / len(x), np.r_[np.full(3, .5 if j == length-1 else .25),
                                               np.zeros(3*(length-j-1))])
    y = 5+3*g  # eight times the labels
    parts = list(levels(x, y))
    assert len(parts) == length+1
    for j, (block, _) in enumerate(parts):
        expected = partition(sums[:, :j]) if j else np.zeros(len(x), int)
        assert same(block, expected)
        fitted = np.bincount(block, y)/np.bincount(block)
        variance = np.mean(((y-fitted[block])/8)**2)
        match(variance, (3/8)**2*4.**(-j) if j < length else 0.)
        print(f"Nested round {j}: {len(fitted)} groups, residual variance {variance:.9f}")


def derivatives():
    d, m, M, R = 3, 5, 7, 8
    x = cube(d)
    t = np.column_stack((x, np.ones(len(x))))
    Y = .25+.75*(x[:, 0]*x[:, 1] > 0)
    initial = [rng.normal(size=shape) for shape in ((m, d+1), (M, m), (M,), (M,), (1,))]
    initial[0][:, :d] /= np.sqrt(M)
    initial[-1] *= R*np.sqrt(m)

    def evaluate(params, clipped):
        A, U, c, a, b = params
        z = t @ A.T
        if clipped:
            y = np.clip(z, -1., 1.)
            h = y*(3-y*y)/2
            mask = 1.5*(1-y*y)
        else:
            h = np.tanh(z)
            mask = 1-h*h
        u = np.tanh(h @ U.T/np.sqrt(m)+c)
        r = Y - (u @ a/np.sqrt(M)+b[0])/(R*np.sqrt(m))
        q = ((1-u*u)*a) @ U / np.sqrt(M)
        delta = [((r[:, None]*q)*mask).T @ t / len(x)]
        adjoint = np.sqrt(m/M)*r[:, None]*(1-u*u)*a
        delta += [adjoint.T @ h/(len(x)*np.sqrt(m)), adjoint.mean(axis=0),
                  np.sqrt(m/M)*(r @ u)/len(x), np.array([np.sqrt(m)*r.mean()])]
        return np.mean(r*r)/2, delta

    for clipped in (False, True):
        delta = evaluate(initial, clipped)[1]
        for i, arr in enumerate(initial):
            v = rng.normal(size=arr.shape)
            v /= np.linalg.norm(v)
            losses = []
            for h in (-1e-5, 1e-5):
                params = initial.copy()
                params[i] = arr+h*v
                losses.append(evaluate(params, clipped)[0])
            match(-m*R*(losses[1]-losses[0])/2e-5, np.sum(delta[i]*v), 1e-7)
    print("Directional derivatives agree with all five simultaneous parameter updates in both lower activations")


if __name__ == '__main__':
    boolean_rules()
    triples()
    derivatives()
