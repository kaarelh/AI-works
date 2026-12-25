"""Numerical and combinatorial checks for the single-bit exception example."""

from math import comb, erf, exp, pi, sqrt, tanh, cosh

# Lower bounds on the slope integral at t=1/2 and the early speed.
assert 2 * tanh(0.5) / cosh(1.5) ** 2 > 0.15
assert exp(-0.5) / sqrt(2*pi) > 0.24
assert 1 - exp(-0.5 / 1.1**2) > 0.33
assert 1 / 1.1 > 0.9
assert 0.15 * 0.24 * 0.33 * 0.9 > 0.01
assert erf(1/sqrt(2)) / cosh(2.1)**2 > 0.03
print("Slope integral and early-time lower bounds pass.")

for k in range(16, 81):
    # Conditional on x0=1, only the all-minus vertex is exceptional.
    scores = [k - 1 + 2*j - k for j in range(k + 1)]
    assert all(s != 0 for s in scores)
    assert sum(comb(k,j) for j,s in enumerate(scores) if s < 0) == 1
    assert sum(comb(k,j) * (1 if s > 0 else -1) for j,s in enumerate(scores)) == 2**k - 2
    eps = 2.0**(-k)
    assert 0.03 - 2*eps > 1/40 > 2*k*eps
    assert 60*k*eps < 1/4
    assert exp(120*eps) < 1.1
    assert 4*exp(1)*eps < 1/100
    assert 2*exp(1)*eps < 1/(400*k)
print("Exception counts, correlations and region inequalities pass for k=16,...,80.")
