"""Independent small-cube, Gaussian coefficient, tent and derivative checks."""
from itertools import combinations, combinations_with_replacement
import numpy as np


def cube(d):
    return 1. - 2*((np.arange(1 << d)[:, None] >> np.arange(d)) & 1)


def check_expansion():
    # Use r=R, with one four-bit block and one simple pair.
    # Enumerate all three integration variables, and every term in the
    # second-order Taylor polynomial of the joint Gaussian integral.
    d = 6
    X = cube(d)
    x1, x2, x3, x4, x5, x6 = X.T
    z = x2*np.where(x2 == x4, x3, x1)
    u = x5*x6
    r = u+z
    beta = (2./3)/np.sqrt(2*np.pi)
    # Gaussian expectations against H_0, H_1, H_2 of the four functions.
    h = np.array([[beta, 0, -beta], [beta, 2/3, beta],
                  [2/3, beta, 0], [2/3, beta, 0]])
    edges = list(combinations(range(4), 2))
    q = X@X.T
    for ui in (-1, 1):
        idx = np.flatnonzero((r == 0) & (u == ui))[0]
        t = q[idx]
        fields = {(0,1):t[:,None,None], (0,2):t[None,:,None], (0,3):t[None,None,:],
                  (1,2):q[:,:,None], (1,3):q[:,None,:], (2,3):q[None,:,:]}
        terms = r[:,None,None]*(r*t)[None,:,None]*(r*t)[None,None,:]
        total = 0
        for e1, e2 in combinations_with_replacement(edges, 2):
            deg = np.bincount(e1 + e2, minlength=4)
            w = np.prod(h[np.arange(4), deg])/(1+(e1 == e2))
            val = w*np.mean(terms*fields[e1]*fields[e2])/d**2
            if abs(val) > 1e-12:
                assert (e1, e2) == ((1,2), (1,3))
            total += val
        assert abs(total - beta**4*ui/d**2) < 1e-12
        print(f"u={ui:2d} R=0  full quadratic coefficient / (beta^4/d^2) = {total*d*d/beta**4:.6f}")


def check_overlaps():
    # Raw sums over edge overlaps for both choices of block.
    for d in (2, 4):
        x = cube(d)
        edges = [(0, 1)] if d == 2 else [(0, 1), (1, 2), (2, 3), (3, 0)]
        w = np.array([1.]) if d == 2 else np.array([.5, .5, .5, -.5])
        v = np.array([x[:, i]*x[:, j] for i, j in edges])*w[:,None]
        coeff = np.zeros((3, len(x)))
        for i, u in enumerate(edges):
            for j, t in enumerate(edges):
                coeff[len(set(u)&set(t))] += v[i]*v[j]
        assert np.allclose(coeff[:2], 0) and np.allclose(coeff[2], 1)


def phi(x):
    return np.maximum(x, x/3)


def der(x):
    return np.where(x > 0, 1., 1./3)


def gradients():
    rng = np.random.default_rng(372)
    m, d, n = 7, 6, 23
    T = m**.125
    x = rng.choice([-1., 1.], (n, d))
    y = rng.integers(0, 2, size=n)
    shapes = [(m,d), (m,m), (m,), (m,)]
    params = [rng.normal(size=s) for s in shapes]
    vel = [rng.normal(size=s) for s in shapes]

    def loss(t):
        w, v, b, a = [p+t*u for p,u in zip(params, vel)]
        h = phi(x@w.T)
        pre = h@v.T+b
        top = phi(pre)
        e = top@a/(m*T)-y
        back = der(pre)*e[:,None]*a/(m*T*n)
        grad = [(der(x@w.T)*(back@v)).T@x, back.T@h, back.sum(0), e@top/(m*T*n)]
        return .5*np.mean(e*e), sum(np.sum(g*u) for g,u in zip(grad, vel))
    assert abs((loss(1e-6)[0]-loss(-1e-6)[0])/2e-6-loss(0)[1]) < 1e-8


def tents():
    v = np.array([-.0352,-.03499,-.03482])
    slope1 = 1/(v[1]-v[0])
    slope2 = 1/(v[2]-v[1])
    coef = 1.5*np.array([slope1,-slope1-slope2,slope2])
    pts = np.array([-.04, *v, -.03])
    assert np.allclose(phi(pts[:,None]-v)@coef, [0,0,1,0,0])


check_expansion()
check_overlaps()
gradients()
tents()
print("Overlap polynomials, all network gradients and leaky-ReLU tents passed.")
