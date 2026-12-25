"""Tabular model of honest skill vs a grader hack, for two learning rules.

Stage i adds one new step. A stage is a bandit with three arms:
  hack            reward q
  honest, right   reward 1   (the new step is done correctly)
  honest, wrong   reward 0
The strategy (hack or honest) is shared by all stages; the skill for step i is
learned at stage i. Learning rules (exact expected updates, small steps):
  'pg'      softmax policy gradient:   dz_a = eta * pi_a * (r_a - rbar)
  'refit'   replicator / conditioning: dz_a = eta *        (r_a - rbar)
Direct training = one stage whose 'right' arm has prior p**n.
"""
import numpy as np


def stage(eps, p, q, rule, eta=0.5, tol=1e-3, tmax=10**7):
    """Run one stage to reward >= 1 - tol (or stall). Return the final hack probability."""
    z = np.log(np.array([eps, (1 - eps) * p, (1 - eps) * (1 - p)]))
    r = np.array([q, 1.0, 0.0])
    t = 0
    while t < tmax:
        w = np.exp(z - z.max()); pi = w / w.sum()
        rbar = pi @ r
        if 1 - rbar < tol or (pi[0] > 1 - tol):
            break
        g = (r - rbar) * (pi if rule == 'pg' else 1.0)
        # adaptive step: keep the largest logit change per step at eta/10
        h = min(eta * 1e4, (eta / 10) / max(np.abs(g).max(), 1e-300))
        z = z + h * g
        t += 1
    w = np.exp(z - z.max()); pi = w / w.sum()
    return pi[0], pi[1]


def direct(eps, p, n, q, rule):
    return stage(eps, p ** n, q, rule)[0]


def curriculum(eps, p, n, q, rule):
    e = eps
    for _ in range(n):
        e, _ = stage(e, p, q, rule)
        e = min(max(e, 1e-300), 1 - 1e-12)
    return e


if __name__ == '__main__':
    p = 0.4
    for q in (1.0, 0.9):
        print(f'\n q={q}, p={p}: final hack probability')
        print('  eps     n | direct/pg direct/refit | curric/pg curric/refit |  eps/p^n (refit theory, q=1)')
        for eps in (0.001, 0.01, 0.1, 0.3):
            for n in (1, 2, 4, 8):
                d = [direct(eps, p, n, q, r) for r in ('pg', 'refit')]
                c = [curriculum(eps, p, n, q, r) for r in ('pg', 'refit')]
                o = eps / (1 - eps) / p ** n
                print(f'  {eps:5.3f}  {n:2d} |  {d[0]:7.4f}  {d[1]:7.4f}   |  {c[0]:7.4f}  {c[1]:7.4f}    |  {o/(1+o):7.4f}')
