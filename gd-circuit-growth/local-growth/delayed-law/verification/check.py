"""Numerical checks for the symmetric switch and for exponential ratios."""
from math import exp, log, sqrt, erf
from random import Random
from scipy.integrate import quad


def escape():
    # D=x^2*t. Along the flow, x^2-2*t^2 stays constant.
    # Integrate in s=log(t/t0) until the remaining tail is negligible.
    constant = -6*(1+log(2))
    for n in [4, 8, 16]:
        t0 = exp(-n)
        c = 1-2*t0**2
        clock = quad(lambda s: 12/(c+2*exp(2*(s-n)))**2, 0, n+30,
                     epsabs=1e-11, epsrel=1e-11)[0]
        exact = 6/c**2*(-log(2*t0**2)-c)
        assert abs(clock-exact) < 1e-8
        print(f"n = {n}: time minus 12n = {clock-12*n:.7f}")
    assert abs(clock-12*n-constant) < 1e-8
    print(f"Predicted limit {constant:.7f}")


def law():
    rng = Random(214)
    count = 50000
    sums = [0]*4
    positive = 0
    for _ in range(count):
        prev = rng.expovariate(1)
        for j in range(1, 5):
            now = prev+rng.expovariate(1)
            gap = log(now/prev)
            sums[j-1] += gap
            if j == 1:
                amplitude = (2*gap)**(-0.25)
                positive += (0.5+rng.gauss(0, 1)/sqrt(2)/amplitude > 0)
            prev = now
    for j, s in enumerate(sums, start=1):
        assert abs(j*s/count-1) < 0.02
        print(f"E log(S{j+1}/S{j}): estimated {s/count:.5f}, predicted {1/j:.5f}")
    expected = quad(lambda u: 0.5*(1+erf(0.5/(2*u)**0.25))*exp(-u),
                    0, 100, epsabs=1e-12, epsrel=1e-12)[0]
    assert abs(positive/count-expected) < 0.012
    print(f"Positive exit at bias 1/2: {positive/count:.5f}, predicted {expected:.5f}")


if __name__ == "__main__":
    escape()
    law()
