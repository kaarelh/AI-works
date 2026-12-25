"""Small finite checks for the argument, using Python 3, NumPy and SciPy."""
from fractions import Fraction
from itertools import product, permutations
from math import comb, factorial, sqrt, exp, pi, sinh
import numpy as np
from scipy.integrate import quad
from scipy.special import roots_hermitenorm


def cube(d):
    return np.array(list(product([-1., 1.], repeat=d)))


def symmetry():
    rng = np.random.default_rng(799)
    d = 4
    X = cube(d)
    f = rng.choice([-1., 1.], len(X))
    Q = rng.normal(size=(len(X), 11))
    basis, spectral = [], []
    for bits in product([False, True], repeat=d):
        basis.append(X[:, list(bits)].prod(axis=1))
        spectral.append(sum(bits))
    basis = np.array(basis)/len(X)
    mass = np.bincount(spectral, weights=(basis @ f)**2)
    multiplier = mass/np.array([comb(d, i) for i in range(d+1)])
    expected = sum(multiplier[i]*np.sum((u @ Q)**2)
                   for u, i in zip(basis, spectral))
    values = []
    index = 2**np.arange(d-1, -1, -1)
    for permutation in permutations(range(d)):
        for flips in X:
            ids = ((X[:, permutation]*flips > 0) @ index)
            values.append(np.linalg.norm(f[ids] @ Q/len(X))**2)
    assert np.isclose(np.mean(values), expected)
    assert expected <= multiplier.max()*np.mean((Q*Q).sum(axis=1))
    print("Signed-permutation average agrees with Fourier calculation on four bits.")


def derivatives():
    rng = np.random.default_rng(27)
    m, d, H = 8, 5, 3
    # Coordinates orthonormal for the metric of the theorem.
    shapes = [(m, d)] + [(m, m)]*(H-1) + [(m,)]*(H+1)
    edges = np.cumsum([0]+[np.prod(s) for s in shapes])
    D = edges[-1]
    scales = [sqrt(m)]+[1.]*(H-1)+[sqrt(m)]*(H+1)
    params = rng.normal(size=D)/sqrt(m)
    params[:m*d] /= sqrt(d)
    x = rng.choice([-1., 1.], d)

    def unpack(z):
        return [z[..., a:b].reshape(z.shape[:-1]+shapes[j])*scales[j]
                for j, (a,b) in enumerate(zip(edges, edges[1:]))]

    def output(z, compute=False):
        A = unpack(z)
        h = [x]
        for i in range(H):
            h.append(np.tanh(A[i] @ h[-1]+A[H+i]))
        if not compute:
            return A[-1] @ h[-1]/m
        B = unpack(np.eye(D))
        dh = [np.zeros((D, d))]
        dz = []
        for i in range(H):
            dz.append(B[i] @ h[i]+dh[i] @ A[i].T+B[H+i])
            dh.append(dz[-1]*(1-h[i+1]**2))
        gradient = (B[-1] @ h[-1]+dh[-1] @ A[-1])/m
        hessian = B[-1] @ dh[-1].T/m
        hessian += hessian.T
        back = A[-1]
        for i in range(H-1, -1, -1):
            ka = back*(1-h[i+1]**2)
            if i:
                cross = np.einsum("i,jik->jk", ka, B[i]) @ dh[i].T/m
                hessian += cross+cross.T
            hessian += (dz[i]*(-2*h[i+1]*ka)) @ dz[i].T/m
            back = A[i].T @ ka
        return gradient, hessian

    gradient, hessian = output(params, True)
    rank = np.linalg.matrix_rank(hessian, tol=1e-9)
    assert rank <= 2*H*m
    for _ in range(12):
        v = rng.normal(size=D)
        v /= np.linalg.norm(v)
        dz = 1e-5*v
        fd = (output(params+dz)-output(params-dz))/2e-5
        vfd = (output(params+dz, True)[0]-output(params-dz, True)[0])/2e-5
        assert abs(fd-gradient @ v) < 1e-8
        assert np.linalg.norm(vfd-hessian @ v) < 1e-7
    print(f"Gradient and Hessian directional checks passed. Rank {rank} <= {2*H*m} "
          f"in dimension {D}.")


def covariance():
    # Compare covariance eigenvalue mass to individual positive terms
    # used in the proof, by Gaussian quadrature at a small dimension.
    d, H = 14, 3
    z, w = roots_hermitenorm(180)
    w /= sqrt(2*pi)
    v = 2.
    lower = 1.
    Q = 1.-2*np.arange(d+1)/d
    for i in range(H):
        cov = 1.+Q
        scale = sqrt(v)
        if i:
            linear = scale * (w @ (1-np.tanh(scale*z)**2))
            lower *= linear**2/v
        Q = []
        for r in cov/v:
            z1 = z[:, None]
            z2 = r*z1+sqrt(max(0,1-r*r))*z[None, :]
            Q.append(w @ (np.tanh(scale*z1)*np.tanh(scale*z2)) @ w)
        Q = np.array(Q)
        v = 1.+Q[0]
    for p in [2]:
        eig = sum(comb(p, i)*comb(d-p, j)*(-1)**i*Q[i+j]
                  for i in range(p+1) for j in range(d-p+1))/2**d
        n = 3
        integral = quad(lambda t: t**n*exp(-t*t)/sinh(pi*t/2), 0, 20)[0]
        hermite = 2**(n/2)*integral/sqrt(factorial(n))
        bound = (lower*hermite**2*comb(n,p)/2**n *
                 factorial(d)/factorial(d-p)/d**p)
        mass = comb(d,p)*eig
        assert 0 < bound < mass
        print(f"Degree {p}: mass {mass:.6g}, one-term lower bound {bound:.6g}.")


def frozen_bits():
    """Enumerate all triples with two remaining fixed bits."""
    rng = np.random.default_rng(11011)
    m, d = 9, 5
    W, b = rng.normal(size=(m, d))/sqrt(d), rng.normal(size=m)
    V, c = rng.normal(size=(m, m))/sqrt(m), rng.normal(size=m)
    a = rng.normal(size=m)
    dW, db = rng.normal(size=(m, d)), rng.normal(size=m)
    dV, dc = rng.normal(size=(m, m)), rng.normal(size=m)
    da = rng.normal(size=m)

    def second(x, freeze):
        y = x.copy()
        if freeze:
            y[:3] = 1.
        h = np.tanh(W @ y+b)
        q = np.tanh(V @ h+c)
        k = (1-q*q)*a
        p = (1-h*h)*(V.T @ k)
        z = dW @ x+db
        dh = (1-h*h)*z
        u = dV @ h+V @ dh+dc
        return 2*(da @ ((1-q*q)*u)+k @ (dV @ dh) -
                  k @ (q*u*u) - p @ (h*z*z))/m

    X = cube(d)
    for tail in cube(2):
        xs = X[(X[:, 3:] == tail).all(axis=1)]
        parity = xs[:, :3].prod(axis=1)
        a0 = np.mean(parity*np.array([second(x, False) for x in xs]))
        a1 = np.mean(parity*np.array([second(x, True) for x in xs]))
        assert abs(a0) > 1e-6 and abs(a1) < 1e-11
    print("Freezing the hidden fields annihilates each triple coefficient.")


def extremes():
    rng = np.random.default_rng(81921)
    d, dim, q = 6, 5, 3
    for p in (3, 4, 5, 6):
        idx = [list(bits) for bits in product([False,True],repeat=d)
               if sum(bits)==p]
        Y = rng.normal(size=(len(idx),dim,dim))
        Y += Y.transpose((0,2,1))
        coeff = np.linalg.norm(Y, axis=(1,2), ord=2)
        trace = scalar = 0.
        for x in cube(d):
            chars = np.array([np.prod(x[b]) for b in idx])
            M = np.einsum("ijk,i->jk",Y,chars)
            trace += np.trace(np.linalg.matrix_power(M, 2*q))/2**d
            scalar += (chars @ coeff)**(2*q)/2**d
        assert trace <= dim*scalar
        assert scalar <= (2*q-1)**(3*q)*np.dot(coeff, coeff)**q
    print("Trace and hypercontractivity comparisons hold on the tested levels.")


def powers():
    p = lambda x: Fraction(x, 1000)
    # Exponents comparing error terms with their target tolerances,
    # using the worst endpoint of the width interval in each case.
    errors = [
        p(2000+2800-20000), p(1+4-6), p(4-490+480),
        p(6-420+400), p(-4000+1400+2012+450),
        p(28-800+450), p(1-450+300), p(-1900+1800),
        p(4-150+800)-Fraction(2,3), p(1+1470+1000-2500),
        p(1+2800-60*(244-100)), p(700+6-725+10),
        p(1-10), p(1-735+725), p(700-734+25),
        p(500+99)-p(450)*Fraction(4,3),
        p(1-100+4+25), p(1-10+5), p(10+20-1000)]
    assert max(errors) < 0
    print("Selected exponent inequalities hold in rational arithmetic.")


if __name__ == "__main__":
    symmetry()
    derivatives()
    covariance()
    frozen_bits()
    extremes()
    powers()
