"""Illustrations of the limiting law. Requires SciPy."""
from math import exp, hypot, log, sqrt
from random import Random

from scipy.integrate import quad, solve_ivp


def check_marked_process():
    """Competing marks with remaining-time constants 1 and 4."""
    rng = Random(1257)
    trials = 40000
    cut = 2
    count = 0
    for _ in range(trials):
        first = rng.expovariate(1)
        # Thin the homogeneous Poisson process independently by mark.
        second = [first + rng.expovariate(rate) for rate in (1/3, 2/3)]
        gap = min(2 * c * log(t / first) for c, t in zip((1, 4), second))
        count += gap > cut
    theory = 3 / (exp(cut / 2) + 2 * exp(cut / 8))
    assert abs(count/trials - theory) < 0.01
    print(f"Gap > {cut}: observed {count/trials:.5f}, formula {theory:.5f}")


def integral(h, x, y, c):
    """Time along xi=1/(x-h), eta=1/(y-c*h), D=xi^3+c*eta^3."""
    def dt(u):
        a, b = (x-u)**3, (y-c*u)**3
        return 4*a*b / (b+c*a)
    return quad(dt, 0, h, epsabs=1e-11, epsrel=1e-11)[0]


def direct(initial, coefficient, time, stop=False):
    """Independent integration in the original symmetric plane."""
    def rhs(t, state):
        x, y = state
        a = (x**3 + coefficient*y**3)/4
        return a*x*x, a*coefficient*y*y

    def event(t, state):
        return 1000 - max(state)

    event.terminal = True
    result = solve_ivp(rhs, (0, time), initial, events=event, method='DOP853',
                       atol=1e-11, rtol=1e-11)
    assert result.success
    if stop:
        assert len(result.t_events[0]) == 1
        return result.t_events[0][0]
    return result.y[:, -1]


def check_ranking():
    """Rank five beats ranks three and four in the paper's final example."""
    hold = integral(1, 1, 1, 0.5)
    assert abs(direct((1, 1), 0.5, hold+0.01, stop=True)-hold) < 1e-8
    cases = {}
    prev = 1
    for rank, h in enumerate((0.667, 0.665, 0.55, 0.01), start=3):
        z = (integral(h, 1, 1, 0.5)/hold)**0.25
        assert z < prev
        prev = z
        x, y = (1-h)/z, (1-h/2)/z
        xd, yd = direct((z, z), 0.5, hold)
        assert hypot(xd-1/x, yd-1/y) < 2e-7
        endpoint = x if y > 2*x else -y/8
        time = integral(endpoint, x, y, -8)
        check_time = direct((1/x, 1/y), -8, time+0.01, stop=True)
        assert abs(time-check_time) < 1e-8
        print(f"Rank {rank}: a = {sqrt(2)*z:.6f}, third-stage delay {time:.6f}")
        cases[rank] = time
    assert min(cases, key=cases.get) == 5
    # Every smaller initial amplitude has both components bounded by rank 6's.
    assert 1/(64*hypot(1/x, 1/y)**4) > cases[5]
    print("Rank 5 wins the third stage.")


if __name__ == "__main__":
    check_marked_process()
    check_ranking()
