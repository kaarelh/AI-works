"""Finite checks of the fourth-moment coefficient and angular model."""
from fractions import Fraction as F
from itertools import product
from math import log, sqrt
from random import Random


def check_projection():
    # For a polynomial test H=(G+2Z)^4, fourth-order replacement is exact.
    v = [F(7, 10), F(1, 10), F(-7, 10), F(-1, 10)]
    h = F(1, 2)
    u = [h+2*x for x in v]
    signs = sum(sum(ui*xi for ui, xi in zip(u, x))**4
                for x in product((-1, 1), repeat=4))/16
    normal = 3*sum(x*x for x in u)**2
    assert signs == normal-2*sum(x**4 for x in u)
    # Tangent first variation, using t=(1,-1,1,-1) orthogonal to v,g.
    t = [1, -1, 1, -1]
    direct = sum(8*sum(ui*xi for ui, xi in zip(u, x))**3
                 * sum(ti*xi for ti, xi in zip(t, x))
                 for x in product((-1, 1), repeat=4))/16
    leading = -16*sum(ui**3*ti for ui, ti in zip(u, t))
    assert direct == leading != 0
    print(f"Quartic check: signs {signs}, normal {normal}")


def check_angular(d, beta):
    # Discretize only the angular equation with alpha=1, constant beta,
    # zero error. This checks signs, factors and tangency, not the asymptotic law.
    rng = Random(1027)
    h = 1/sqrt(d)
    def normalize(x):
        b = sum(x)/d
        s = sqrt(sum((u-b)**2 for u in x))
        return [(u-b)/s for u in x]
    x = normalize([rng.gauss(0, 1) for _ in range(d)])
    leader = lambda t: abs(t) if beta == 0 else beta*t
    predicted = max(range(d), key=lambda i: leader(x[i]))
    time = 0.0
    for _ in range(300):
        m = max(map(abs, x))
        if m >= 0.25:
            break
        dv = [u*u*(u+beta*h) for u in x]
        b = sum(dv)/d
        gamma = sum(u*y for u, y in zip(x, dv))
        tangent = [y-b-gamma*u for y, u in zip(dv, x)]
        assert abs(sum(u*y for u, y in zip(x, tangent))) < 1e-12
        assert abs(sum(tangent)) < 1e-12
        dt = 0.025/m**2
        x = normalize([u+dt*y for u, y in zip(x, tangent)])
        time += dt
    reached = max(range(d), key=lambda i: abs(x[i]))
    print(f"Angular model d={d} beta={beta:+d}: predicted {predicted}, "
          f"reached {reached}, time * 4 log(d)/d = {4*time*log(d)/d:.3f}")


if __name__ == "__main__":
    check_projection()
    for b in (-2, 0, 2):
        check_angular(4096, b)
