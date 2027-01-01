"""Deterministic checks for the monotone labels and periodic convolution."""
from math import comb, pi, exp, sqrt, erf
import numpy as np


def coefficients():
    # Gaussian moments by deterministic composite trapezoidal quadrature.
    w = np.linspace(-11., 11., 8001)
    density = np.exp(-w*w/2) / sqrt(2*pi) * (w[1]-w[0])
    u = .08

    def derivative(v):
        wave = u*np.sin(w) + v*np.sin(2*w)
        y = np.fromiter((erf(x / sqrt(2)) for x in wave), float)
        return density @ (w*y), sqrt(2/pi) * density @ np.exp(-wave*wave/2)

    lo, hi = -.20, 0.
    assert derivative(lo)[0] < 0 < derivative(hi)[0]
    for _ in range(45):
        mid = (lo+hi)/2
        if derivative(mid)[0] < 0:
            lo = mid
        else:
            hi = mid
    value, h = derivative(mid)
    assert abs(value) < 1e-13 and u+2*abs(mid) < .5
    print(f"Gaussian quadrature u={u:.5f}, v={mid:.5f}, h={h:.5f}")
    return u, mid, h


def labels(n, u, v, h):
    d = 2*n
    p = np.array([comb(n, i) / 2**n for i in range(n+1)])
    law = np.outer(p, p)
    s = (2*np.arange(n+1)-n)/sqrt(d)
    z = s[:, None]+s[None, :]
    w = s[:, None]-s[None, :]
    wave = u*np.sin(w)+v*np.sin(2*w)
    target = h/(pi*sqrt(d))
    lo, hi = -.24, .24
    candidates = []
    for _ in range(50):
        lam = (lo+hi)/2
        y = np.sign(z+wave+lam*w)
        if np.all(y):
            assert np.all(y == -y[::-1, ::-1])
            assert np.all(np.diff(y, axis=0) >= 0) and np.all(np.diff(y, axis=1) >= 0)
            actual = np.sum(law*y*w)
            candidates.append((abs(actual-target), lam, actual, np.sum(law*y*z)))
        if np.sum(law*y*w) < target:
            lo = lam
        else:
            hi = lam
    err, lam, actual, hz = min(candidates)
    assert err < 4/d and hz > 0
    print(f"d={d:4d}, signed monotonicity and oddness checked, tuning error {err:.5g}")


def periodization():
    v = np.linspace(0., 2*pi, 2048, endpoint=False)
    for w in [-3.3, -.2, 4.7]:
        for c in [.4, 1., 4.]:
            kernel = sum(np.exp(-c*(2*j+(w-v)/pi)**2) for j in range(-16, 17))
            for k in range(-3, 4):
                result = 2*pi*np.mean(np.exp(1j*k*v)*kernel)
                expected = (np.exp(1j*k*w)*pi*sqrt(pi/c)
                            * exp(-k*k*pi*pi/(4*c)))
                np.testing.assert_allclose(result, expected, atol=1e-12)
    print("Gaussian periodization agrees in 63 mode, position and width checks")


def difference(u, v):
    for k in range(1, 5):
        w = pi/2 + np.arange(k+1)*pi
        y = np.sign(u*np.sin(w)+v*np.sin(2*w))
        assert abs(np.diff(y, n=k)[0]) == 2**k
    print("Alternating boundary differences verified through order four")


if __name__ == "__main__":
    u, v, h = coefficients()
    for n in [41, 101, 201, 401]:
        labels(n, u, v, h)
    periodization()
    difference(u, v)
