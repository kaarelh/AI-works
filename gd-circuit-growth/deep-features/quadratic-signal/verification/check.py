"""Finite checks for When does a quadratic signal start feature learning?"""
from itertools import product
from math import sqrt, comb
import numpy as np


def cube(d):
    return np.asarray(list(product([-1., 1.], repeat=d)))


def score(x, f):
    mu = f.mean()
    linear = (f @ x)/len(f)
    q = x.T @ (x*f[:, None])/len(f) - np.eye(x.shape[1])*mu
    return max(abs(mu),np.linalg.norm(linear),np.linalg.norm(q, ord=2)), q


def examples():
    x = cube(10)
    for k in range(1,11):
        s, _ = score(x,x[:, :k].prod(axis=1))
        assert s == (k <= 2)
    pair_products = x[:, 0::2]*x[:, 1::2]
    s, q = score(x,np.sign(pair_products.sum(axis=1)))
    assert np.isclose(s, comb(4,2)/2**4)
    assert np.isclose(np.linalg.norm(q)**2, 10*s*s)
    print(f"Parity degrees 1 through 10 agree. Five disjoint products "
          f"followed by majority have score {s:.3f}.")


def derivatives():
    # Two tanh hidden layers, 3 by 2. Check the input Hessian in the
    # regime W=0, where the Kronecker product identity holds exactly.
    rng = np.random.default_rng(7021)
    d, r, h = 7, 3, 2
    x = cube(d)
    f = rng.choice([-1., 1.],len(x))
    f -= f.mean()
    f -= x @ (x.T @ f/len(x))
    _, q = score(x, f)
    b = rng.normal(size=r)
    v = rng.normal(size=(h,r))/sqrt(r)
    c = rng.normal(size=h)
    a = rng.normal(size=h)

    def field(z):
        return np.tanh(np.tanh(z+b) @ v.T+c) @ a/h

    def hessian(fun, z):
        eps = 1e-4
        eyes = np.eye(z.size)*eps
        return np.array([[(fun(z+i+j)-fun(z+i-j)-fun(z-i+j)+fun(z-i-j))
                           /(4*eps*eps) for j in eyes] for i in eyes])

    def loss(flat):
        return f @ field(x @ flat.reshape(r,d).T)/len(x)

    point = np.zeros(d*r)
    B = hessian(field, np.zeros(r))
    block = hessian(loss, point)
    assert np.linalg.norm(block-np.kron(B,q)) < 1e-5
    eig = np.linalg.eigvalsh(block)
    assert eig[0] < 0. < eig[-1]
    print("Two-hidden-layer Hessian at zero input weights agrees with the "
          "Kronecker product and has both signs.")


def forced_dynamics():
    # Finite sign cube, one common optimizer step in the displayed coordinates.
    rng = np.random.default_rng(3822)
    d, m = 6, 15
    x = cube(d)
    f = x[:, 1]*x[:, 2]
    data = np.column_stack((x,np.ones(len(x))))
    theta = rng.normal(size=(m,d+2))
    theta[:,:d] /= sqrt(d)

    def training(p, gradient=False):
        h = np.tanh(data @ p[:,:-1].T)
        a = p[:, -1]
        residual = f-h @ a/m
        if not gradient:
            return (residual @ residual)/(2*len(x))
        return np.column_stack((((residual[:,None]*(1-h*h)*a).T @ data),
                                residual @ h))/len(x)

    step = training(theta,True)
    for _ in range(8):
        t = rng.normal(size=theta.shape)
        e = 1e-5
        fd = (training(theta+e*t)-training(theta-e*t))/(2*e)
        assert abs(fd+(step*t).sum()/m) < 1e-7
    print("Block gradients with a common prediction use the mean-field rate.")


def cone_and_dictionary():
    rng = np.random.default_rng(910)
    matrix = np.diag([1.,.996,.978,.13,-1.4])
    eta = .004
    w = np.array([1.,0.,0.,0.,0.])
    for _ in range(1000):
        E = rng.normal(size=matrix.shape)
        E = (E+E.T)/2
        E *= .001/np.linalg.norm(E,ord=2)
        u = w+eta*(matrix+E) @ w
        assert np.linalg.norm(u[2:]) <= np.linalg.norm(u[:2])
        assert np.linalg.norm(u[:2]) >= (1+.98*eta)*np.linalg.norm(w[:2])
        w = u
    eps = .04
    H = rng.normal(size=(500,45))
    H /= np.linalg.norm(H,axis=1,keepdims=True)
    z = rng.normal(size=45)
    z /= np.linalg.norm(z)
    y = np.zeros(45)
    for count in range(1000):
        corr = H @ (z-y)
        k = np.argmax(abs(corr))
        if abs(corr[k]) <= eps:
            break
        y += eps*H[k]*np.sign(corr[k])
    assert count <= 1/eps**2
    assert np.linalg.norm(y) <= 2.
    assert np.max(abs(H @ (z-y))) <= eps
    print(f"Cone invariance and expansion held for 1000 updates. "
          f"Dictionary approximation took {count} additions.")


if __name__ == "__main__":
    examples()
    derivatives()
    forced_dynamics()
    cone_and_dictionary()
