"""Finite checks for the pooling network. Run with Python 3 and NumPy."""
from itertools import product
import numpy as np


def cube(d):
    return np.array(list(product([-1., 1.], repeat=d)))


def formulas():
    for q in (3, 4, 5):
        u = cube(q)
        width = 2**(q-1)
        partial = cube(width)
        gs = np.concatenate([partial, -partial[:, ::-1]], axis=1)
        b = gs @ u / len(u)
        hs = np.sign(b @ u.T)
        valid = (hs != 0).all(axis=1)
        match = (gs == hs).all(axis=1)
        coeff = np.prod(np.where((u[:, None, :] > 0), u[None, :, :], 1.), axis=2)
        ws_g = gs[valid] @ coeff.T / len(u)
        ws_h = hs[valid] @ coeff.T / len(u)
        assert np.all((ws_g**2).sum(axis=1) == 1)
        assert np.all((ws_h**2).sum(axis=1) == 1)
        p = ws_g * ws_h
        kappa = np.maximum(np.maximum(p, 0).sum(axis=1), np.maximum(-p, 0).sum(axis=1))
        assert ((kappa == 1) == match[valid]).all()
        assert (p[:, (u > 0).sum(axis=1)==1].sum(axis=1)>0).all()
        print(q, 'bits, odd gates', len(gs), 'no ties', valid.sum(), 'fixed points', match.sum())
    for a in ([1,1,1,2,2], [1,1,1,1,3]):
        g = np.sign(u @ a)
        b = g @ u / len(u)
        h = np.sign(u @ b)
        expectation = (g*h).mean()
        print('threshold', a, 'correlations', b.tolist(), 'agreement correlation', expectation)
        if a[-1] == 3:
            assert np.all(h == u[:,4]) and expectation == 7/8
        else:
            assert np.array_equal(b, np.array(a)/4)
    u = cube(7)
    abc = np.stack([np.sign(u[:, p].sum(axis=1))
                     for p in ([0,1,2], [0,1,3], [4,5,6])], axis=1)
    y = np.sign(abc.sum(axis=1))
    assert np.array_equal(y@abc/len(y), [0.75,0.75,0.25])
    assert np.array_equal(y@u/len(y), [0.5,0.5,0.25,0.25,0.125,0.125,0.125])
    print('shared-feature identities checked on', len(y), 'inputs')


def simulate():
    rng = np.random.default_rng(1234567)
    x = cube(9)
    levels = [[(0,1,2), (3,4,5), (6,7,8)], [(9,10,11)]]
    signs = rng.choice([-1.,1.], size=(4,3))
    desired = [*x.T]
    for level in levels:
        for c in level:
            vals = np.stack([desired[j] for j in c], axis=1)
            desired.append(np.sign(vals @ signs[len(desired)-9]))
    y = desired[-1]
    z = [*x.T]
    for level in levels:
        for c in level:
            vals = np.stack([z[j] for j in c], axis=1)
            z.append(np.sign(vals @ (vals.T@y)))
    assert np.array_equal(z[-1], y)

    # This calculation uses the complete distribution, in a fixed order.
    gamma, q, H, N = 1/4, 3, 5, 13
    lam = gamma / (1024*q*H*N)

    def evaluation(w):
        m = w.shape[1]
        h = [*x.T]
        cache = []
        for c in levels[0] + levels[1]:
            inputs = np.stack([h[j] for j in c], axis=1)
            raw = inputs @ w[len(cache)].T
            pool = 2*np.clip(raw,-1,1).mean(axis=1)
            score = np.clip(pool,-1,1)
            h.append(2*np.sign(score)*np.maximum(0, np.abs(score)-0.5))
            cache.append((c, inputs, raw, pool, score))
        pre = 2*h[-1]+lam*sum(row[-1] for row in cache)
        f = np.clip(pre,-1,1)
        err = (f-y)*(np.abs(pre)<1)
        dh = np.zeros((len(h), len(x)))
        dh[-1] = 2*err
        gradient = np.zeros_like(w)
        for j in reversed(range(len(cache))):
            c, inputs, raw, pool, score = cache[j]
            ds = lam*err + 2*(np.abs(score)>0.5)*dh[j+9]
            dr = (2/m) * (ds * (np.abs(pool)<1))[:,None] * (np.abs(raw)<1)
            gradient[j] = dr.T @ inputs / len(inputs)
            dh[list(c)] += (dr @ w[j]).T
        return f, h[9:], gradient

    for m in (1,64):
        w = rng.standard_normal((4,m,q))/(1024*q)
        if m==64:
            # One deliberately oversized row per gate.
            w[:,0] = np.array([1.75,-0.2,0.1])
        for t in range(H+1):
            f, hidden, grad = evaluation(w)
            if t < len(levels):
                assert np.max(np.abs(f)) <= lam*N
            else:
                assert (f==y).all() and (grad==0).all()
            for i,h in enumerate(hidden):
                expected = z[i+9] if t >= (1 if i<3 else 2) else 0
                assert np.all(h==expected)
            # Centered finite differences of the half-squared loss.
            # Compute the loss difference without subtracting two large constants.
            direction = rng.standard_normal(w.shape)
            step = 1.e-7
            fp = evaluation(w+step*direction)[0]
            fm = evaluation(w-step*direction)[0]
            fd = ((fp-fm)*((fp+fm)/2-y)).mean()/(2*step)
            assert np.isclose((grad*direction).sum(), fd, rtol=2.e-6, atol=1.e-14)
            w -= (2*m/(lam*gamma))*grad
        # The columns of the additive block model span all functions on single blocks.
        cols = [np.all(x[:,c]==u,axis=1) for c in levels[0] for u in cube(3)]
        mat = np.array(cols, dtype=float).T
        residual = y - mat @ np.linalg.lstsq(mat,y,rcond=None)[0]
        assert np.isclose((residual**2).mean(), 1-3/4)
        print('width',m,'all gradients checked, exact fit at t=2 on',len(y),'inputs')


if __name__ == "__main__":
    formulas()
    simulate()
