"""Independent exponential clocks and their equivalent choice probabilities."""
import numpy as np
from math import pi

rng = np.random.default_rng(42789)
xi = np.array([.5, -.5, -1., 1., 0.])
rate = np.exp(xi)
clock = rng.exponential(size=(200000, len(xi)))/rate
first = np.argmin(clock, axis=1)
freq = np.bincount(first)/len(first)
assert np.max(abs(freq-rate/rate.sum())) < 0.004
pair = np.mean(clock[:, 0] < clock[:, 1])
p = rate[0]/(rate[0]+rate[1])
assert abs(pair-p)<0.004
print(f"pair probability {p:.5f} simulation {pair:.5f}")
for x in [-2., -1., 0., 1., 2.]:
    a = np.mean(-np.expm1(-rate*np.exp(x)))
    assert abs(a - np.mean(clock <= np.exp(x)))<0.004
    print(f"x={x:+.0f} fraction={a:.4f} sign={np.arccos(np.sqrt(a))/pi:.4f} mse={1-2*a/pi:.4f}")
