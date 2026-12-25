"""Finite algebraic checks. Requires Python 3, NumPy and SciPy.

The high-dimensional scalar formulas use binomial probabilities, not
direct evaluation of the very small differences between total predictions.
"""
from itertools import product
from math import comb, sqrt
import numpy as np


def gradients():
    rng = np.random.default_rng(382)
    m, d, n = 17, 13, 15
    X = rng.normal(size=(d, n))
    Y = (rng.random(n) > .5).astype(float)
    b, ca = .37, 1.42
    params = [rng.normal(size=(m, d))/sqrt(d), rng.normal(size=(m, m)),
              rng.normal(size=m)]

    def evaluate(raw):
        U, M, A = sqrt(b)*raw[0], raw[1]/sqrt(m), sqrt(ca)*raw[2]
        u = U @ X
        h = np.maximum(-1, u)
        z = M @ h
        H = np.maximum(-1, z)
        err = A @ H/m - Y
        g2 = (z > -1)*A[:, None]*err/(m*n)
        g1 = (u > -1)*(M.T @ g2)
        return err @ err/(2*n), [sqrt(b)*g1 @ X.T,
                                g2 @ h.T/sqrt(m),
                                sqrt(ca)*H @ err/(m*n)]
    _, g = evaluate(params)
    for i in range(len(params)):
        v = rng.normal(size=params[i].shape)

        def at(t):
            state = list(params)
            state[i] = state[i] + t*v
            return evaluate(state)[0]

        fd = (at(1e-6)-at(-1e-6))/2e-6
        assert abs(fd-(g[i]*v).sum()) < 1e-7
    print("Common raw gradient reproduces all three effective update factors.")


def slopes(k=7):
    # Conditional moments and affine mask formula by direct enumeration.
    Y = np.array(list(product([-1., 1.], repeat=2*k)))
    R, T = Y[:, :k].sum(axis=1), Y[:, k:].sum(axis=1)
    a, b = 3, 5
    I = (a <= abs(R)) & (abs(R) <= b)
    G = np.where(I, 0, np.where((abs(R) < a) & (R != 1), -1, 1))
    p = comb(k, k//2)/2**k
    tau = -4*(-1)**(k//2)*p/k
    f = G + I * Y.prod(axis=1) * (1-2*(abs(T) == 1))
    assert np.allclose(f @ Y/len(f), [2*p/k]*k+[0.]*k)
    x = Y[103]
    r, t = x[:k].sum(), x[k:].sum()
    for threshold in range(-k, k+3, 2):
        active = R < threshold
        Q = np.mean(active*f*(1+.2*(Y @ x)))
        P0 = np.mean(active*G*(1+.2*r*R/k))
        P1 = np.mean(active*I*Y[:, :k].prod(axis=1))
        assert abs(Q-P0-.2*tau*t*P1) < 1e-12
    print("Conditional mask formula checked by enumeration on 14 bits.")


def pilot(k):
    # Positive levels through 12 standard deviations by the exact mass ratio.
    from scipy.special import ndtri
    sk = sqrt(k)
    r = np.arange(1, int(12*sk)+2, 2, dtype=np.int64)
    ratios = (k-r[:-1]).astype(np.longdouble)/(k+r[:-1]+2)
    p = np.cumprod(np.r_[np.longdouble(1), ratios])
    p /= 2*p.sum()
    a, b = ndtri(.748), ndtri(.752)
    B = int(r[np.argmin(abs(r-b*sk))])
    A = B + 4*round((a*sk-B)/4)
    while True:
        mu = 2*p[r>B].sum()-2*p[r<A].sum()+2*p[0]
        if 10 <= mu*sk <= 20:
            break
        A += 4 if mu*sk > 20 else -4
    assert 1 < A < B and (B-A) % 4 == 0
    G = (r>B).astype(float)-(r<A)
    required = mu - k**-1.25
    j = int(np.argmax(r >= 2*sk))
    while 4*p[j:j+100].sum() > required:
        j += 1
    assert r[j] < 4*sk
    G[j:j+100] = -1
    excess = required - 4*p[j:j+100].sum()
    if excess > k**-1.25:
        l = j+100
        while 4*p[l] > excess:
            l += 1
        G[l] = -1
    G = np.r_[G[::-1], G]
    G[len(r)] = 1
    return np.r_[-r[::-1],r], np.r_[p[::-1],p], G, A, B


def tune(k, s0):
    from math import pi, exp
    from scipy.optimize import brentq
    from scipy.special import ndtr
    r, p, G, A, B = pilot(k)
    w = p*G
    mu, D = w.sum(), w @ r**2
    assert 1 <= mu*k**1.25 <= 2
    p1 = p[len(p)//2]
    assert abs(w @ r/(2*p1)-1) < 1e-7
    q = lambda s: s*ndtr(1/s)
    q2 = -exp(-.5/s0**2)/(sqrt(2*pi)*s0**4)
    nu0 = sqrt(-2*mu*q(s0)/(D*q2))

    def residual(factor):
        # Center the integrand before summing to reduce cancellation.
        return 1+float(w @ (q(s0+factor*nu0*r)-q(s0))/(mu*q(s0)))

    u = brentq(residual, .5, 2, xtol=1e-8)
    assert abs(residual(u)) < 1e-5 and abs(u-1) < .05
    nu = u*nu0
    assert nu*k < s0
    band = (A <= abs(r)) & (abs(r) <= B)
    assert p[band].sum() > .001
    rp, pp = r[band], p[band]
    vals = np.arange(-B, B+1, .25)
    # C(r) is affine between consecutive populated levels.
    W = np.cumsum(w)
    WR = np.cumsum(w*r)
    idx = np.searchsorted(r, vals, side="right")-1
    C = vals*W[idx]-WR[idx]
    s = s0+nu*vals
    v = nu*C/s-mu
    assert v.min() > 0
    Hp = np.exp(-.5/s**2)*v/(sqrt(2*pi)*s**3)
    H = np.r_[0.,np.cumsum(.125*nu*(Hp[:-1]+Hp[1:]))]
    indices = np.rint(4*(rp+B)).astype(int)
    H = H[indices]
    signs = (-1.)**((k-rp)//2)
    normalized = []
    for i, level in enumerate(rp[:-1]):
        Q = np.sum(pp*signs*np.maximum(H[i],H))
        normalized.append(float(abs(Q)*k**2.25))
    assert min(normalized) > 1e-4
    eta = nu*mu/(s0*(2*p1/k))
    P0 = np.sum(w[r<B]*(1+eta*B*r[r<B]/k))
    assert P0 < -.1
    print(f"k={k}, s0={s0}, normalized mean {mu*k**1.25:.4f}, "
          f"root ratio {u:.5f}, min scaled |Q| {min(normalized):.4f}, "
          f"P0 at endpoint {P0:.4f}")


if __name__ == "__main__":
    gradients()
    slopes()
    for size in (100_000_001, 400_000_001):
        tune(size, 2.)
        tune(size, 2.25)
