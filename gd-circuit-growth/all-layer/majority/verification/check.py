"""Finite identities in the majority paper. Requires NumPy."""
from itertools import product
import numpy as np


def check_odd_lift():
    rng = np.random.default_rng(47)
    for index in [(0, 1, 2), (0, 1, 4)]:
        X = np.array([(*row, 1) for row in product((-1, 1), repeat=4)])
        f = np.sign(X[:, index].sum(axis=1))
        assert np.mean(np.prod(X[:, index], axis=1)*f) == -0.5
        W = rng.standard_normal((13, 5))/np.sqrt(5)
        A = rng.standard_normal(13)
        z = rng.choice([-1, 1], len(X))
        def loss_and_grad(x, y, hinge):
            activation = np.tanh(x @ W.T)
            pred = activation @ A/len(A)
            if hinge:
                loss = np.mean(np.maximum(0, 1-y*pred))
                signal = y * (y*pred < 1)
            else:
                loss = np.mean((y-pred)**2)/2
                signal = y - pred
            ga = activation.T @ signal/len(x)
            gw = ((signal[:, None]*(1-activation**2)*A).T @ x)/len(x)
            return loss, ga, gw
        for mode in (False, True):
            base = loss_and_grad(X, f, mode)
            lifted = loss_and_grad(X*z[:, None], f*z, mode)
            for u,v in zip(base,lifted):
                np.testing.assert_allclose(u,v,atol=2e-14)
    print('Three-bit and constant-bit odd lifts, cubic coefficients, both losses: OK')


def check_two_margins():
    rng = np.random.default_rng(291)
    # Symmetric deterministic Gaussian quadrature.
    g, p = np.polynomial.hermite_e.hermegauss(72)
    p /= np.sqrt(2*np.pi)
    margins = np.array([1, 3])/np.sqrt(3)
    probs = np.array([0.75, 0.25])
    for _ in range(12):
        a = rng.standard_normal(20)
        z = 2*rng.standard_normal(20)
        h = rng.uniform(0.01, 1, len(a))
        v = np.tanh((z[:,None]*margins)[...,None] + h[:,None,None]*g)
        V = v @ p
        dz = ((1-v*v) @ p)*margins
        dh = (1-v*v) @ (p*g)
        J = np.stack([V, a[:,None]*dz, a[:,None]*dh], axis=2)
        K = np.einsum('ric,rjc->ij', J, J)/len(a)
        assert np.min(K)>0
        r = 1 - a@V/len(a)
        dots = np.einsum('ric,i->rc',J,probs*r)
        assert abs(np.mean(a*dots[:,0])-(probs@r-probs@(r*r))) < 2e-13
        assert abs(np.mean(np.sum(dots*dots,axis=1))-
                   np.dot(probs*r,K@(probs*r))) < 2e-13
    print('Two positive margins, tangent cross terms, readout and dissipation identities: OK')


if __name__ == '__main__':
    check_odd_lift()
    check_two_margins()
