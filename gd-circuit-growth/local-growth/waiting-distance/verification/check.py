"""Numerical checks of the waiting and budget formulas for 3-bit parity."""
import math
import numpy as np


def check(order):
    k = 3
    points, weights = np.polynomial.legendre.leggauss(order)
    points = 5*(1+points)
    weights = 5*weights*math.sqrt(2/math.pi)*np.exp(-points**2/2)
    cells = np.indices((order,)*k).reshape(k, -1)
    g = points[cells]
    measure = np.prod(weights[cells], axis=0)
    # kappa is omitted since the ratios do not depend on its value.
    speed = np.linalg.norm(np.prod(g, axis=0)**2 / g, axis=0)

    def v(p):
        return np.sum(measure*speed**p)**(1/p)

    assert abs(v(2)**2 - 27) < 1e-4
    tangent_ratio = v(2)**2 / (v(6)*v(6/5))
    assert 0 < tangent_ratio < 1
    print(f"order {order}, small-radius p=6 waiting fraction {tangent_ratio:.6f}")
    print("H      r       distributed cost    train/optimal")
    for H in [2., 3., 4., 6.]:
        # Choose the radius so that half the optimal budget is distributed.
        lam2 = k**(-k)
        gamma = lam2*H**(2*k)
        lo = np.zeros(g.shape[1])
        hi = np.full_like(lo, 1e4)
        for _ in range(70):
            t = .5*(lo+hi)
            b = .5*(g/t + np.sqrt((g/t)**2+4))
            val = np.prod(b**2, axis=0) / (k*np.sum(b**-2, axis=0)**(k-1))
            lo = np.where(val >= gamma, t, lo)
            hi = np.where(val < gamma, t, hi)
        assert np.max(abs(val/gamma-1)) < 1e-8
        z = t*b
        cost = np.sum((z-g)**2, axis=0)**k
        u = np.sum(measure*cost)
        J = np.sum(measure*(np.prod(z**2, axis=0) - np.prod(g**2, axis=0)))
        r = H*(2*u)**(1/(2*k))
        opt = J+lam2*(r**(2*k)-H**(2*k)*u)
        # Check the supporting line and strict gap over the best one-row move.
        assert J > gamma*u
        ratio = lam2*r**(2*k)/opt
        assert 0 < ratio < 1
        print(f"{H:.0f}  {r:10.5f}  {H**(2*k)*u/r**(2*k):14.6f}  {ratio:16.6f}")


for n in (24, 32):
    check(n)
