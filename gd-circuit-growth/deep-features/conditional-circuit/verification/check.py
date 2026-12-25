"""Checks of the Boolean construction and the actual mask-wise gradient."""
import numpy as np
from itertools import product

rng = np.random.default_rng(1729)


def addresses(k):
    """Integrate the auxiliary selector by exact interval lengths."""
    h = k+1
    base = 16*(h+3)
    masses = [base**i for i in range(1, h+1)]
    total = 1 << (sum(masses).bit_length()+5)
    x = np.array(list(product((-1, 1), repeat=h+1)), dtype=object)
    # Last coordinate is a shared payload.
    mask = np.prod(x[:, :k], 1)
    ideal = mask*x[:, k]*x[:, h]
    y = (total-sum(masses))*ideal + np.cumprod(x[:, :h], 1)@masses
    cells = [np.arange(len(x))]
    for j in range(h+1):
        out = []
        for c in cells:
            xx, yy = x[c], y[c]
            values = xx@(xx.T@yy)+(1+(j > 0))*sum(yy)
            sign = (values > 0)*2-1
            assert 0 not in values
            if j < h:
                assert (sign == np.prod(xx[:, :j+1], 1)).all()
            else:
                assert (sign == ideal[c]).all()
            out += [c[sign == b] for b in (-1, 1)]
        cells = out
    assert len(cells) == len(x) and all(len(c) == 1 for c in cells)


def intervals():
    for k in range(1, 16):
        tab = np.take([1, 0, -1], np.arange(2**k)%3)
        for j in range(k):
            sums = tab.reshape(-1, 2, 2**j).sum(2)
            alpha = np.abs(sums[:, 0]-sums[:, 1])
            assert (alpha > 0).all() and (alpha >= abs(sums.sum(1))).all()


def dynamics():
    """Unscaled analytical increments of the physical model."""
    m, d, depth, r, scale = 12, 3, 3, 2.5, .1
    kappa = m/r
    x = np.array(list(product((-1., 1.), repeat=d)))
    y = np.sign(x.sum(1))
    def init():
        b = rng.normal(size=(depth, m))*r
        w = rng.normal(size=(depth, m, d))*.0001
        u = rng.normal(size=(depth, m, m))*r
        a = rng.normal(size=m)
        return [b, w, u, a]
    def forward(params):
        b, w, u, a = params
        z, v = [], [np.zeros((len(x), m))]
        for j in range(depth):
            z.append(b[j]+x@w[j].T+v[-1]@u[j].T/np.sqrt(m))
            v.append(z[-1].clip(-1, 1))
        return scale*v[-1]@a/m-y, v, z
    params = init()
    resid, hs, fields = forward(params)
    grads = [np.zeros_like(p) for p in params]
    grads[-1] = scale/m*hs[-1].T@resid/len(x)
    delta = params[-1][None]+np.zeros_like(fields[-1])
    for j in reversed(range(depth)):
        delta *= abs(fields[j]) < 1
        assert np.linalg.norm(delta) > .01
        grad = scale/m * r**((depth-1-j)/2)*delta*resid[:, None]/len(x)
        grads[0][j] = grad.sum(0)
        grads[1][j] = grad.T@x
        grads[2][j] = grad.T@hs[j]/np.sqrt(m)
        delta = delta@(params[2][j]/r)/np.sqrt(kappa)
    for p, g in zip(params, grads):
        for _ in range(8):
            direction = rng.normal(size=p.shape)
            direction /= np.linalg.norm(direction)
            def loss(move):
                vals = [pp+move*direction if pp is p else pp for pp in params]
                return np.mean(forward(vals)[0]**2)/2
            h = 1.e-6
            np.testing.assert_allclose((loss(h)-loss(-h))/(2*h),
                                       (g*direction).sum(), atol=1.e-8)


for k in range(1, 10):
    addresses(k)
intervals()
print('All conditional decisions on hidden payloads checked for k=1..9.')
print('All dyadic splits of the three-residue rule checked for k=1..15.')
dynamics()
print('32 directional derivatives checked for the three-layer model.')
