"""Finite checks for How three tanh layers learn a vote."""
from math import pi, sqrt
import numpy as np


def close(x, y, tol=2e-11):
    np.testing.assert_allclose(x, y, rtol=tol, atol=tol)


def constants():
    z, w = np.polynomial.hermite.hermgauss(196)
    z, w = sqrt(2)*z, w/sqrt(pi)
    v = 1.
    mus = []
    for _ in range(3):
        v = w @ np.tanh(sqrt(v)*z)**2
        mus.append(1-v)
    mu1, mu2, mu3 = mus
    # The escape time is computed by the finite checks in affine-blowup.
    product_time = 1.167972771
    b = product_time / (mu2*mu3)
    fastest = b/(mu1**1.5 * sqrt(2/pi))
    print(f"R/d^0.25={1/sqrt(mu1):.8f}, b_*={b:.8f}, "
          f"fastest diffuse time in units d^0.75 L={fastest:.8f}")

    def bound(a):
        return 1/sqrt(1+2*(1-a))

    assert bound(bound(0)) > .735 and bound(bound(bound(0))) > .8
    x, y, z = 1/.8, 1/.795, 1/(.735*.795)
    growth_matrix = np.array([[0., x, y], [x, 0., z], [y, z, 0.]])
    vector = np.array([7., 8., 8.])
    upper = np.max(growth_matrix @ vector / vector)
    assert np.linalg.norm(growth_matrix, 2) <= upper < 2.87
    print(f"Weighted growth bound {upper:.8f} below exponent 3")


def particles():
    z, w = np.polynomial.hermite.hermgauss(48)
    z, w = sqrt(2)*z, w/sqrt(pi)
    g, mass = z[24:].copy(), 2*w[24:]
    mu2 = .76354959
    z = sqrt(1-mu2)*z
    vote = np.array([1., 3.])/sqrt(3)
    prob = np.array([.75, .25])

    def rhs(state):
        A, Y, p = state
        activation = np.tanh(z[None,None,:] + mu2*p*Y[:,None,None]*vote[None,:,None])
        value = (activation @ w) @ prob
        dval = mu2 * ((1-activation**2) @ w) @ (prob*vote)
        return value, A*p*dval, mass @ (A*Y*dval)

    def shift(state, diff, dt):
        return tuple(x+dt*dx for x, dx in zip(state, diff))

    eps = .12
    state = eps*g, eps*g, eps
    dt = .005
    for _ in range(6200):
        A, Y, p = state
        k1 = rhs(state)
        close(mass @ (Y*k1[1]), p*k1[2])
        k2 = rhs(shift(state, k1, dt/2))
        k3 = rhs(shift(state, k2, dt/2))
        k4 = rhs(shift(state, k3, dt))
        state = tuple(x+dt*(a+2*b+2*c+d)/6
                      for x, a, b, c, d in zip(state,k1,k2,k3,k4))
    A, Y, p = state
    close(mass @ Y**2, p*p, 1e-8)
    assert np.min(A-Y)>0 and np.min(Y)>0
    alignment = mass @ (A*rhs(state)[0])/sqrt(mass@A**2)
    print(f"Three votes, numerical alignment at elapsed local time 31: {alignment:.6f}")
    assert alignment > .97


def upper_bounds():
    rng = np.random.default_rng(20261229)
    u = rng.uniform(-1., 1., size=(2000, 30))
    P = rng.uniform(.001, .999, size=len(u))
    A = (1-u).mean(axis=1)
    Q = ((1-u)**2).mean(axis=1)
    V = .5 * (((1-P[:,None]*u)**2).mean(axis=1)-(1-P)**2)
    W = V*(1-P)/P
    close(V, P*(1-P)*A+P**2*Q/2)
    D = (u*(1-P[:,None]*u)).mean(axis=1)
    close(D, 1-P-(1-2*P)*A-P*Q)
    assert np.all(abs(D-(1-P))<=A)
    assert np.all((1-P)**2*A<=W) and np.all(W<=A)
    print("Loss comparison and readout identities OK")


if __name__ == "__main__":
    constants()
    particles()
    upper_bounds()
