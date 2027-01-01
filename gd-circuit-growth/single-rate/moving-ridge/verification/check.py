"""Finite checks for the projection estimates and the moving-direction equation."""
from fractions import Fraction as F
from itertools import product
from math import sqrt
import numpy as np


def comparison():
    cases = [
        (630, 867, (428, 666, 611), True),
        (650, 1000, (428, 675, 602), True),
        (635, 800, (452, 654, 607), False),
        (680, 1000, (470, 660, 586), False),
    ]
    mu2, mu3 = F(76,100), F(83,100)
    for a, b, w, monotone in cases:
        q, rho = F(a,1000), F(b,1000)
        x = 1 if monotone else (rho+q)/(2*q)
        M = [[0,x,1],[rho/(mu3*q),0,1/(mu2*q)],[1,1/(mu2*q),0]]
        ratios = [sum(F(c)*v for c,v in zip(row,w))/u for row,u in zip(M,w)]
        assert max(ratios)<F(2985,1000)
        print("monotone" if monotone else "arbitrary",
              f"q >= {float(q):.3f}, rho <= {float(rho):.3f}, row ratios",
              *(f"{float(r):.8f}" for r in ratios))


def coupling():
    X = np.array(list(product([-1,1],repeat=8)),dtype=float)
    f = np.sign(X[:,0]+X[:,1]+X[:,2]+3*X[:,3]+X[:,4])
    c = X.T@f/len(f)
    rng = np.random.default_rng(1623)
    for _ in range(32):
        e = rng.normal(size=8)
        e /= np.linalg.norm(e)
        if np.sum(np.maximum(e,0)**2)<.5:
            e *= -1
        z = X@e
        slopes = np.abs(np.cumsum(f[np.argsort(z)])[:-1])
        # Integral of absolute signed mass below a point bounds
        # the covariance with any scalar 1-Lipschitz function.
        best = slopes @ np.diff(np.sort(z))/len(f)
        assert best <= np.abs(c*e).sum()+1e-12
        pos = np.maximum(e,0)
        u = .25
        p = u*pos/np.sum(pos**2)
        density = np.prod(1+p*X,axis=1)
        assert max(p)<1 and np.mean(density**2) <= np.exp(2*u*u)
        np.testing.assert_allclose(density@z/len(f),u)
    print("Monotone projection bound and tilted product law OK")


def moving():
    X = np.array(list(product([-1,1],repeat=5)),dtype=float)
    f = np.sign(3*X[:,0]+X[:,1:].sum(axis=1))
    rng = np.random.default_rng(5301)
    m = 13
    A, Y = rng.normal(size=m), rng.normal(size=m)
    beta = rng.normal(size=5)
    beta *= sqrt(np.mean(Y**2))/np.linalg.norm(beta)
    L, mu2 = 3., .76355
    shifts, weights = np.polynomial.hermite.hermgauss(48)
    shifts *= sqrt(2*(1-mu2))
    weights /= sqrt(np.pi)

    def value(A,Y,beta):
        z = X@beta
        act = np.tanh(mu2*np.outer(Y,z)[:,:,None]+shifts)
        psi = act@weights
        deriv = mu2*(1-act**2)@weights
        r = f-A@psi/(m*L)
        dA = psi@r/len(f)
        dY = A*(deriv@(z*r))/len(f)
        dbeta = X.T@(r*((A*Y)@deriv))/(m*len(f))
        return .5*np.mean(r**2), dA, dY, dbeta

    _, dA, dY, dbeta = value(A,Y,beta)
    np.testing.assert_allclose(np.mean(Y*dY), beta@dbeta,atol=1e-12)
    h = 1e-5
    def potential(t):
        return value(A+t*dA,Y+t*dY,beta+t*dbeta)[0]
    np.testing.assert_allclose(-L*(potential(h)-potential(-h))/(2*h),
                               np.mean(dA**2+dY**2)+dbeta@dbeta,rtol=1e-8)
    assert np.linalg.norm(dbeta - beta*(beta@dbeta)/(beta@beta))>1e-5
    print("Moving projection balance, dissipation and non-radial increment OK")


if __name__ == "__main__":
    comparison()
    coupling()
    moving()
