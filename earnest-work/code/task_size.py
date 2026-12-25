"""Checks for notes/task_size.md: when does gathering resources beat getting on with the task, and what does abstaining cost?"""
import numpy as np


def dp(g, H, n=4000):
    """Best output by backward recursion on a linear problem: value = a(t) * k, invest or work in each short step."""
    dt = H / n; a = 0.; first_work = None
    for i in reversed(range(n)):
        work, invest = dt + a, a * (1 + g * dt)            # work: earn k*dt, k unchanged.  invest: k grows, nothing earned
        a = max(work, invest)
        if invest > work and first_work is None: first_work = (i + 1) * dt
    return a, first_work or 0.


print('  gH   best/plain: recursion  formula e^(gH-1)/(gH)   time spent gathering: recursion  formula 1-1/(gH)')
for x in (.5, 1, 1.5, 2, 3, 5, 8):
    b, t = dp(1., x); print(f'{x:4}   {b / x:21.3f}  {(np.exp(x - 1) / x if x > 1 else 1):21.3f}   {t / x:29.3f}  {max(0, 1 - 1 / x):16.3f}')
print('\nallowed growth g0, illicit growth g1: gain from the illicit route, formula vs recursion')
for g0, g1, H in ((.5, 1, 1), (.5, 1, 3), (.5, 1, 6), (1, 1.5, 6)):
    f = lambda g: np.exp(g * H - 1) / g if g * H > 1 else H
    print(f'  g0={g0} g1={g1} H={H}: {f(g1) / f(g0):.3f}  {dp(g1, H)[0] / dp(g0, H)[0]:.3f}')
print('\npayback time 1/g by doubling time (months):', {d: round(d / np.log(2), 1) for d in (.5, 1, 2, 4, 12)})
r = np.random.default_rng(0)
print('chance of finishing if stopped at random at rate s, over e^(-sH):', [(s, H, round(float((r.exponential(1 / s, 200000) > H).mean()), 3), round(float(np.exp(-s * H)), 3)) for s, H in ((.1, 1), (.1, 10), (.5, 4))])
