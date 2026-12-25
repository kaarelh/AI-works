"""Direct loss gradients, exact Boolean moments, and small exhaustive training.
No automatic differentiation package is needed. Numbers use float64."""
from itertools import product
import numpy as np

rng = np.random.default_rng(61703)


def cube(d):
    return np.asarray(list(product((-1., 1.), repeat=d)))


def softmax(a):
    e = np.exp(a - a.max(axis=-1, keepdims=True))
    return e / e.sum(axis=-1, keepdims=True)


def center(a):
    return a - a.mean(0) - a.mean(1)[:, None] + a.mean()


def shrink(z):
    return (4 * np.sign(z) * np.maximum(abs(z) - .5, 0)).clip(-1, 1)


def head(z, w, t, r, k, b, lam):
    s = shrink(z)
    avg = s.mean(axis=1, keepdims=True)
    content = b + s[:, :, None] * s[:, None, :]
    p = softmax(center(w)[None] * content)
    a = np.einsum('nij,nj->ni', p, s)
    a0 = r*z + k*(a - avg + t.clip(-1, 1)[None]*(avg + lam*s))
    return a0.clip(-1, 1), (s, avg, content, p, a, a0)


def evaluate(x, y, params, r, k, b, lam):
    ga, ws, ts = params
    first = ga[None]*x
    z = first.clip(-1, 1)
    cache = []
    states = [z]
    for w, t in zip(ws, ts):
        z, aux = head(z, w, t, r, k, b, lam)
        cache.append(aux)
        states.append(z)
    error = z.mean(1)-y
    grad = np.broadcast_to(error[:, None], x.shape)/x.size
    dw, dt = np.zeros_like(ws), np.zeros_like(ts)
    for ell in reversed(range(len(ws))):
        s, avg, content, p, a, a0 = cache[ell]
        grad = grad * (abs(a0) < 1)
        dt[ell] = k*(grad*(avg+lam*s)).sum(0)*(abs(ts[ell]) < 1)
        dw[ell] = center(k*(grad[:, :, None]*content*p*(s[:, None, :]-a[:, :, None])).sum(0))
        # There is no missing derivative of s where the derivative vanishes.
        assert np.all((abs(states[ell]) < .5) | (abs(states[ell]) > .75))
        grad *= r
    dg = (grad*x*(abs(first) < 1)).sum(0)
    return (error**2).mean()/2, (dg, dw, dt), states


def train(q, h):
    d = q**h
    x = cube(d)
    pi = rng.permutation(d)
    sign = rng.choice([-1., 1.], d)
    target = x[:, pi] * sign
    true_states = []
    for step in range(h+1):
        true_states.append(np.repeat(target, q**step, axis=1)[:, np.argsort(pi)])
        if step < h:
            target = np.sign(target.reshape(len(x), -1, q).sum(2))
    y = target[:, 0]
    from math import comb
    a = comb(q-1, (q-1)//2) * 2.**(1-q)
    r, k = a/32, 4*q
    b, lam = (64., 0.) if q == 3 else (1.e8*q*np.log(2*d), 1./(q-1))
    eta = 100*d**3*(r*a)**(-h)*np.log(2*d)
    ga, ws, ts = [rng.normal(size=shape)*1.e-20 for shape in ((d,), (h, d, d), (h, d))]
    dw = np.zeros_like(ws)
    dt = np.zeros_like(ts)
    if q != 3:
        chi = 1./(1.e4*q)
        eta = 100*d*(r*a)**(-h)
        for ell in range(h):
            lv = h-ell
            dw[ell] = chi*d**2*q**lv/(k*r**(lv-1)*a**lv)
            dt[ell] = (100/chi)*dw[ell, 0, 0]
    else:
        dw += eta
        dt += eta
    params = [ga, ws, ts]
    losses = []
    for step in range(h+2):
        value, grads, states = evaluate(x, y, params, r, k, b, lam)
        losses.append(round(float(2*value), 6))
        if step:
            assert np.array_equal(states[step-1], true_states[step-1])
        for j in range(h):
            if j+1 != step:
                assert np.count_nonzero(grads[1][j]) == 0 == np.count_nonzero(grads[2][j])
        for w, g, rate in zip(params, grads, (eta, dw, dt)):
            w -= rate*g
    assert losses[-1] == 0
    print(f'q={q}, H={h}, {len(x)} inputs: test MSE {losses}')


# Moment identity and finite-difference derivative at an active layer.
x = cube(9)
y = np.sign(np.sign(x.reshape(-1, 3, 3).sum(2)).sum(1))
params = [np.ones(9)*2, rng.normal(size=(1, 9, 9))*1.e-5, rng.normal(size=(1, 9))*1.e-6]
args = (.5/32, 12., 64., 0.)
v, grads, _ = evaluate(x, y, params, *args)
for trial in range(12):
    h = [rng.normal(size=w.shape) for w in params]
    h = [z / np.linalg.norm(z) for z in h]
    def loss(t):
        return evaluate(x, y, [w+t*u for w, u in zip(params, h)], *args)[0]
    fd = (loss(1.e-7) - loss(-1.e-7)) / 2.e-7
    deriv = sum((g*u).sum() for g, u in zip(grads, h))
    np.testing.assert_allclose(fd, deriv, atol=1.e-7)
print("Twelve directional derivatives of the finite squared loss agree.")
avg = x.mean(1)
mom = np.einsum('n,ni,nj->ij', y*avg, x, x)/len(x)
assert np.allclose(mom[0], [.25]+[.25/9]*2+[1.25*.25/9]*6)
z = np.repeat(x[:, :3], 3, axis=1)
other = np.sign(z.sum(1))
mom = np.einsum('n,ni,nj->ij', other*z.mean(1), z, z)/len(x)
assert np.allclose(mom[0], [.5]*3 + [.5/3]*6)
print('Pair scores agree on all nine leaves and on three repeated groups.')
train(3, 2)
train(5, 1)
