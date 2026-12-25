"""Check raw switch algebra, population coefficients and effective gradients."""
import numpy as np
from scipy.stats import binom


def switch_matrix(k):
    q = np.zeros((4*k+2, 4*k+2))
    for i in range(k):
        a = 4*i
        for j in range(4):
            e, f = a+j, a+(j+1) % 4
            q[e, f] = q[f, e] = .5 if j < 3 else -.5
    q[-1, -2] = q[-2, -1] = 1
    return q


def raw_check(k):
    q = switch_matrix(k)
    d = len(q)
    x = 1 - 2 * ((np.arange(2**d)[:, None] >> np.arange(d)) & 1)
    signs = []
    for i in range(k):
        a, b, c, e = x[:, 4*i:4*i+4].T
        signs.append(b * np.where(b == e, c, a))
    z = np.stack(signs, axis=1)
    u = x[:, -1] * x[:, -2]
    r = z.sum(1) + u
    assert np.allclose((x @ q * x).sum(1), 2*r)
    assert np.allclose(q @ q, np.diag([.5]*(d-2)+[1, 1]))
    assert np.allclose(((x @ q @ q @ q) * x).sum(1), r + u)
    for t in set(r):
        assert np.isclose(z[r == t].prod(1).mean(), (-1)**((k+1-t)//2)*t/(k+1))
    p = 3
    f = np.where(r % p == 0, 1, np.sign(r))
    c = (f*u).mean()
    assert np.allclose((x.T*f) @ x / len(x), f.mean()*np.eye(d) + c*q)


def moments(k):
    j = np.arange(k+1)
    s = k-2*j
    d = 4*k+2
    p = 2*int(k**.25)+1
    probs = binom.pmf(j, k, .5).astype(np.longdouble)
    mu = c = pair = mask = 0.
    for u in (1, -1):
        r = s+u
        selected = (r % p == 0) | (r % p == 1) | (r % p == p-1)
        f = np.where(selected, np.where(r % p == 0, 1, np.sign(r)), 1-2*(j % 2))
        weight = .5*probs*f
        mask += .5*np.sum(probs*selected)
        mu += np.sum(weight)
        c += np.sum(weight*s/k)
        pair += np.sum(weight)*u
    def power(order, v, b):
        a = (mu+b*np.sqrt(v))**order
        t = (mu-b*np.sqrt(v))**order
        return (a+t)/2, (a-t)/(2*np.sqrt(v))
    def weighted(order):
        a, b = power(order, .5, c)
        t, e = power(order, 1., pair)
        return (d-2)*a + 2*t + 2*b*s[:, None].astype(np.longdouble) + 2*e*np.array([1, -1])
    trace = (d-2)*power(3, .5, c)[0] + 2*power(3, 1, pair)[0]
    v = p**5/d**2*(trace*weighted(2)+2*weighted(5))
    gap = np.diff(np.sort(v.ravel())).min()
    assert gap > 0
    print(f"k={k:5d} p={p:2d}  marked={mask:.5f}  p*mean={p*mu:.6f}  "
          f"p*sqrt(k)*b={p*np.sqrt(k)*c:.5f}  d^3.5*min_gap={gap*d**3.5:.2f}")


def gradients():
    gen = np.random.default_rng(271)
    n, d, m = 11, 6, 7
    bw, ba = .73, 1.72
    x = gen.choice([-1., 1.], (n, d))
    y = gen.choice([-1., 1.], n)
    pars = [gen.normal(size=s) for s in ((m, d), (m, m), (m,))]
    vel = [gen.normal(size=p.shape) for p in pars]

    def fn(scale):
        w, b, a = [p + scale*v for p, v in zip(pars, vel)]
        u = w*np.sqrt(bw)
        v = b/np.sqrt(m)
        a = a*np.sqrt(ba)
        z = np.tanh(x@u.T)
        h = z*z
        pre = h@v.T
        H = np.maximum(pre, -1.)
        e = H@a/m-y
        da = ba*(e@H)/n
        gate = (pre > -1)*a[None, :]*e[:, None]
        dv = gate.T@h/(n*m)
        du = bw*((gate@v)*2*z*(1-h)).T@x/n
        deriv = (np.sum(du*vel[0])/np.sqrt(bw) + np.sum(dv*vel[1])*np.sqrt(m)
                 + np.sum(da*vel[2])/np.sqrt(ba))/m
        return .5*np.mean(e*e), deriv
    fd = (fn(1e-6)[0]-fn(-1e-6)[0])/2e-6
    assert abs(fd-fn(0)[1]) < 1e-8


for k in (1, 2, 3):
    raw_check(k)
gradients()
print("Switch matrices, conditional products and scaled gradients passed.")
for k in (256, 1296, 4096, 10000):
    moments(k)
