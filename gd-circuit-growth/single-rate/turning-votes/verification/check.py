"""Finite checks for How a deep tanh network changes its voting weights."""
from itertools import product
from math import erf, exp, pi, sqrt
import numpy as np


def density(z):
    return exp(-z*z/2) / sqrt(2*pi)


def check_constants():
    def cutoff(z):
        return z+2*density(z)/erf(z/sqrt(2))

    left, right = .01, 4.
    for _ in range(90):
        x, y = (2*left+right)/3, (left+2*right)/3
        if cutoff(x) < cutoff(y):
            right = y
        else:
            left = x
    print("Single heavy voter, numerical sufficient cutoff "
          f"{cutoff((left+right)/2):.8f}")

    for q, rho in [(.795, .95), (.82, 1.)]:
        x, y, z = rho/(.8*q), 1/q, 1/(.735*q)
        K = np.array([[0., x, y], [x, 0., z], [y, z, 0.]])
        assert 2.99**3-2.99*(x*x+y*y+z*z)-2*x*y*z>0
        print(f"Leading growth bound at q={q}, rho={rho}: "
              f"{np.linalg.norm(K, 2):.8f}")
    assert (2*density(0)*.25*exp(-.5-(1+exp(-1))*3/8)>.07
            and 7*density(0)/50<.056)
    print("Small-heavy-weight numerical inequalities OK")


def override():
    X = np.array(list(product([-1., 1.], repeat=5)))
    f = np.sign(X @ np.array([3., 1., 1., 1., 1.]))
    c = X.T @ f / len(X)
    assert np.array_equal(8*c, [7, 1, 1, 1, 1])
    assert np.mean(f!=np.sign(X@c))==1/16
    print("Exact five-bit projection and its 1/16 sign error OK")
    return X, f, np.full(len(f), 1/len(f))


def one_heavy():
    # Set first bit to +1 by symmetry. Split the normal integral at the jump.
    t, w = np.polynomial.legendre.leggauss(50)
    X, prob = [], []
    for l, r in [(-9., -1.), (-1., 9.)]:
        for z, weight in zip((t*(r-l)+l+r)/2, w*(r-l)/2):
            X.append([1., z])
            prob.append(weight*density(z))
    X = np.array(X)
    return X, np.sign(X.sum(axis=1)), np.array(prob)


def solve(X, f, prob):
    # Lookup tables for the Gaussian-smoothed tanh and its derivative.
    z, w = np.polynomial.hermite.hermgauss(40)
    z, w = sqrt(2)*z, w/sqrt(pi)
    g, mass = z[20:], 2*w[20:]
    mu2 = .76354959
    z = sqrt(1-mu2)*z
    grid = np.linspace(-24, 24, 48001)
    act = np.tanh(mu2*grid[:,None]+z[None,:])
    val = np.sum(act*w, axis=1)
    der = mu2*np.sum((1-act**2)*w, axis=1)
    target = f*prob
    c = target @ X
    q = np.linalg.norm(c)
    eps = .08
    A, Y, beta = eps*g, eps*g, eps*c/q
    state = A, Y, beta
    print(f"Initial relative weight {beta[0]/beta[1]:.7f}")

    def rhs(state):
        A, Y, beta = state
        score = X @ beta
        z = np.outer(Y, score)
        phi = np.interp(z, grid, val)
        mask = np.interp(z, grid, der)
        return (phi@target, A*(mask@(target*score)),
                ((mass*A*Y)@mask * target) @ X)

    def shift(state, delta, t):
        return tuple(x+t*u for x,u in zip(state,delta))

    dt = .02
    for i in range(2200):
        A, Y, beta = state
        l1 = rhs(state)
        assert abs(beta @ l1[2] - (mass*Y)@l1[1])<1e-10
        l2 = rhs(shift(state,l1,dt/2))
        l3 = rhs(shift(state,l2,dt/2))
        l4 = rhs(shift(state,l3,dt))
        state = tuple(x+dt*(a+2*b+2*c+d)/6
                      for x,a,b,c,d in zip(state,l1,l2,l3,l4))
    A, Y, beta = state
    alignment = mass @ (A*rhs(state)[0])/sqrt(mass @ A**2)
    assert np.min(Y)>0 and np.min(A-Y)>-1e-7
    assert abs(beta@beta-mass@Y**2)<1e-5
    print(f"After 44 units of local time, relative weight "
          f"{beta[0]/beta[1]:.7f}, alignment {alignment:.7f}")
    return beta[0]/beta[1]


if __name__ == "__main__":
    check_constants()
    print("Five-bit override")
    assert 2<solve(*override())<4
    print("One heavy voter and a regular vote")
    assert .95<solve(*one_heavy())<1.05
