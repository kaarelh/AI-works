"""Quadrature for parity in dimension three. Requires NumPy."""
import math
import numpy as np


def evaluate(order, multiple):
    k = 3
    strength = k**(-k)
    gamma = multiple * strength
    points, weights = np.polynomial.legendre.leggauss(order)
    points = 5*(1+points)
    weights = weights * 5 * math.sqrt(2/math.pi) * np.exp(-points**2/2)
    corners = np.indices((order,)*k).reshape(k, -1)
    measure = np.prod(weights[corners], axis=0)
    assert abs(measure.sum()-1) < 1e-10
    g = points[corners]
    # t is the positive square root of the common product z_i*(z_i-g_i).
    lo = np.zeros(g.shape[1])
    hi = np.full_like(lo, 1e5)
    for _ in range(76):
        t = 0.5*(lo+hi)
        b = (g/t + np.sqrt((g/t)**2 + 4))/2
        criterion = np.prod(b**2, axis=0)/(k*np.sum(b**-2, axis=0)**(k-1))
        lo = np.where(criterion >= gamma, t, lo)
        hi = np.where(criterion < gamma, t, hi)
    assert np.max(np.abs(criterion/gamma-1)) < 1e-9
    z = t*b
    cost = np.sum((z-g)**2, axis=0)**k
    sq = np.prod(z**2, axis=0)
    raw = np.prod(g**2, axis=0)
    assert np.all(sq-gamma*cost >= raw-1e-12)
    tmean = np.sum(measure*cost)
    gain = np.sum(measure*(sq-raw))
    ratio = strength*tmean/gain
    assert 0 < ratio < 1
    return np.array([tmean**(1/(2*k)), gain, ratio])


for order in [22, 32]:
    print(f"order = {order}, 3-bit parity")
    print("gamma/lambda^2     r         normalized optimum       one-row fraction")
    last = 0.
    for mult in [100., 10., 2., 1.1]:
        r, optimum, fraction = evaluate(order, mult)
        assert last < fraction
        last = fraction
        print(f"{mult:10.1f}  {r:12.6f}  {optimum:22.8g}  {fraction:20.8f}")
