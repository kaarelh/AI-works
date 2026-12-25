"""Finite algebra checks for the paper. Requires Python 3 and NumPy."""
import numpy as np
from numpy.polynomial.hermite_e import hermegauss


def exp_symmetric(A):
    lam, U = np.linalg.eigh(A)
    return (U * np.exp(lam)) @ U.T


def check_covariances():
    rng = np.random.default_rng(7902)
    d = 9
    chain = []
    for _ in range(14):
        A = rng.standard_normal((d, d))
        chain.append(0.03*(A+A.T))
    commutator = chain[0] @ chain[1] - chain[1] @ chain[0]
    assert np.linalg.norm(commutator) > 1e-4
    Bp = Bm = np.eye(d)
    for M in chain:
        Bp = exp_symmetric(M) @ Bp
        Bm = exp_symmetric(-M) @ Bm
        Cp, Cm = Bp@Bp.T, Bm@Bm.T
        assert np.linalg.norm(Cp@Cm-np.eye(d)) < 5e-12
        assert min(np.linalg.eigvalsh(Cp+Cm)) >= 2-5e-12
    print('Noncommuting symmetric products and paired covariance bound: OK')


def check_parity():
    A = np.array([[0., 1.], [1., 0.]])
    a, p = hermegauss(60)
    p /= np.sqrt(2*np.pi)
    b = 0.23
    for s in (0.4, 1.0, 1.9):
        for alpha in (-0.7, 0.0, 0.7):
            C = exp_symmetric(2*s*alpha*A)
            assert abs(C[0, 1]-np.sinh(2*s*alpha)) < 2e-13
        lhs = p @ (b*a*np.sinh(2*b*a*s))
        rhs = 2*s*b*b*np.exp(2*b*b*s*s)
        assert abs(lhs-rhs) < 2e-13
    print('Parity covariance and conditional Gaussian integral: OK')


def check_hermite():
    z, p = hermegauss(6)
    p /= np.sqrt(2*np.pi)
    x, y = np.meshgrid(z, z, indexing='ij')
    w = np.outer(p, p)
    u, b = np.array([0.7, -0.32]), np.array([0.23, 0.49])
    c = -0.88
    Q = c + u[0]*x + u[1]*y + b[0]*(x*x-1) + b[1]*(y*y-1)
    def ip(f):
        return np.sum(w*f*Q*Q)
    quadratic = np.array([[ip(x*x-1), ip(x*y)], [ip(x*y), ip(y*y-1)]])/2
    target = np.outer(u,u) + np.diag(2*c*b + 4*b*b)
    assert np.linalg.norm(quadratic-target) < 2e-12
    fourth = ip((x*x-1)*(y*y-1))**2/4
    for t in [x,y]:
        fourth += ip(t**4-6*t*t+3)**2/24
    assert abs(fourth-(24*np.sum(b**4)+16*np.prod(b*b))) < 2e-12
    print('Conditional quadratic Gaussian Hermite levels: OK')


if __name__ == '__main__':
    check_covariances()
    check_parity()
    check_hermite()
