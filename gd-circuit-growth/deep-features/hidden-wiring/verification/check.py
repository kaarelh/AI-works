"""Full-cube forward and backward passes, including norm-based routing."""
from itertools import combinations, product
import numpy as np

rng = np.random.default_rng(7723)


def routing(weights):
    scores = np.abs(weights).sum(-1)
    p = np.exp(scores-scores.max(1, keepdims=True))
    return p / p.sum(1, keepdims=True)


def run(q, height, reverse=False):
    d = q**height
    x = np.array(list(product((-1., 1.), repeat=d)))
    permutation = rng.permutation(d)
    order = np.argsort(permutation)
    signs = rng.choice([-1., 1.], d)
    layer = x[:, permutation]*signs
    truth = []
    for j in range(height):
        raw = layer.reshape(len(x), -1, q).sum(2)
        layer = np.sign(raw) * np.where((abs(raw) == q) & reverse, -1., 1.)
        truth.append(np.repeat(layer, q**(j+1), axis=1)[:, order])
    y = layer[:, 0]
    groups = np.array([[g for g in combinations(range(d), q) if i in g]
                       for i in range(d)])
    idx = np.arange(d)[:, None]
    cols = np.arange(groups.shape[1])[None, :]
    r = 1./64
    weights = rng.normal(size=(height, d, groups.shape[1], 2**q))*1.e-7
    stepsize = 1.e10
    def step(w):
        z = x
        states = []
        active = []
        for h in range(height):
            if abs(z).max() < .5:
                # Every ReLU has a strictly negative argument.
                z = r*z
            else:
                assert np.all(abs(z) == 1.)
                ids = ((z[:, groups] > 0)*(1 << np.arange(q))).sum(-1)
                p = routing(w[h])
                val = w[h][idx, cols, ids]
                avg = (p[None]*val).sum(-1)
                raw = r*z + avg
                z = raw.clip(-1, 1)
                if np.all(abs(raw) < 1):
                    active.append((h, ids, p, val, avg))
                else:
                    assert np.all(abs(raw) > 1)
            states.append(z)
        error = z.mean(1)-y
        result = np.zeros_like(w)
        assert len(active) <= 1
        for h, ids, p, val, avg in active:
            grad = r**(height-1-h)*error[:, None, None]/d
            for b in range(2**q):
                result[h, :, :, b] = p*(grad*((ids == b)
                    + np.sign(w[h, :, :, b])[None]*(val-avg[:, :, None]))).mean(0)
        return (error**2).mean()/2, result, states
    for j in range(height):
        loss, g, z = step(weights)
        # A one-sided check using the exact piecewise-smooth branch signs.
        for _ in range(4):
            u = rng.normal(size=g.shape)
            u *= np.abs(weights) / np.maximum(abs(u), 1.)
            u[np.arange(height) != j] = 0.
            fd = step(weights+.25*u)[0] - step(weights-.25*u)[0]
            np.testing.assert_allclose(fd, .5*(u*g).sum(), atol=2e-14)
        weights -= stepsize*g
        p = routing(weights[j])
        winners = groups[np.arange(d), p.argmax(1), :]
        for i, rows in enumerate(winners):
            assert len(set(order[rows]//(q**(j+1)))) == 1
            assert len(set(order[rows]//(q**j))) == q
        _, _, z = step(weights)
        assert np.array_equal(z[j], truth[j])
    assert step(weights)[0] == 0
    print(f'q={q}, H={height}, reversed={reverse}: gradients, groups, hidden signs and all {len(x)} outputs verified.')


def moments():
    x = np.array(list(product((-1, 1), repeat=9)))
    y = np.sign(np.sign(x.reshape(-1, 3, 3).sum(2)).sum(1))
    scores = set()
    for j in combinations(range(9), 3):
        code = (x[:, j] > 0) @ [1, 2, 4]
        means = np.bincount(code, weights=y, minlength=8)/len(y)
        score = np.abs(means).sum()
        scores.add(score)
        assert (score == .5) == (len(set(i//3 for i in j)) == 1)
    print('Distinct three-leaf scores:', sorted(map(float, scores)))


moments()
run(3, 2)
run(5, 1)
run(5, 1, True)
