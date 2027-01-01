"""Numerical checks of analytic identities. Uses only the Python standard library."""
from math import cosh, erf, exp, log, pi, sqrt, tanh

def integral(f, lo, hi, n=8192):
    """Composite Simpson's rule."""
    h = (hi - lo) / n
    return h * (f(lo) + f(hi) + sum((2 if j % 2 == 0 else 4) *
                                     f(lo + h * j) for j in range(1, n))) / 3

def density(x):
    return exp(-x*x/2) / sqrt(2*pi)

def defect_moment(q, b=1., density_shift=None):
    def part(s, x):
        y = (1 - tanh(x + s*q))**2
        if density_shift is not None:
            y *= density(s*x/b - density_shift)
        return y
    return sum(integral(lambda x: part(s, x), 0, 30) for s in (-1,1))

def main():
    for q in (0, .25, 1., 2.5):
        exact = 4*log(2*cosh(q)) - 2
        assert abs(exact - defect_moment(q)) < 1e-9
    print("Integrated squared defect agrees at four shifts")
    for q in (.01, .1, .25, .6):
        phi = density(q)
        qlin = erf(q/sqrt(2)) / (2*phi)
        qcub = 2*q / (1 - q*q + sqrt((1 - q*q)**2 + 8*q*q))
        assert qcub < q < qlin
        assert abs(q - (1 - q*q)*qcub - 2*q*qcub**2) < 1e-14
        for fn, expected in ((lambda x: x, 2*phi),
                             (lambda x: x*x-1, -2*q*phi),
                             (lambda x: x**3-3*x, 2*(q*q-1)*phi)):
            raw = lambda x: density(x)*fn(x)
            measured = integral(raw, -q, 10) - integral(raw, -10, -q)
            assert abs(expected-measured) < 1e-10
        print(f"q={q:.2f}    cubic={qcub:.8f}    linear={qlin:.8f}")
    h = .35
    expected = 2*(2*log(2)-1)*density(h)
    errors = []
    for b in (10, 20, 40, 80):
        errors.append(abs(defect_moment(0, b, h) - expected))
    assert all(3.9 < a/b < 4.1 for a,b in zip(errors,errors[1:]))
    print("Aligned b-scaled squared defect approaches leading term with O(b^-2) error")

if __name__ == '__main__':
    main()
