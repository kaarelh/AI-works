"""Numerical checks for notes/theory.md: conditioning, and three answers side by side with the trick paid 1 and one kind of wrong answer. The other cases
are in check_dynamics.py and chain_model.py. Exact expected updates, adaptive small steps."""
import numpy as np


def flow(pi0, r, rule, stop, share=None, h=2e-3, tmax=2_000_000):
    """arms: 0 hack, 1 right, 2 wrong. share=c: hack logit is shared by c contexts, the other logits move at rate 1/c."""
    z = np.log(np.array(pi0, float)); c = share or 1; t = 0.
    for _ in range(tmax):
        w = np.exp(z); pi = w / w.sum(); rb = pi @ r
        if stop(pi): break
        g = (r - rb) * (pi if rule == 'pg' else 1.); g[1:] = g[1:] / c
        dt = h / np.abs(g).max(); z = z + dt * g; t += dt
    return z, pi, t


fail = lambda d: (lambda pi: pi[2] <= d)
print('1. (*) 1/w_hack - 1/w_right conserved; replicator conserves the log-odds')
for e, rho in [(.01, .4), (.1, .3), (.3, .1)]:
    p0 = [e, rho, 1 - e - rho]; z, pi, _ = flow(p0, np.array([1., 1, 0]), 'pg', fail(.01))
    zr, pr, _ = flow(p0, np.array([1., 1, 0]), 'rep', fail(.01))
    print(f'   eps {e} rho {rho}: before {1/e-1/rho:9.4f} after {np.exp(-z[0])-np.exp(-z[1]):9.4f} | hack {pi[0]:.2e} | replicator odds before {e/rho:.4f} after {pr[0]/pr[1]:.4f}')
print('2. odds hack:honest at the end of an honest stage, formula vs integration')
for e, rho, d in [(.01, .4, .1), (.01, .4, .01), (.001, .4, .001), (.05, .2, .01), (.1, .3, .001)]:
    _, pi, _ = flow([e, rho, 1 - e - rho], np.array([1., 1, 0]), 'pg', fail(d))
    f = e * rho / (rho - e) * np.sqrt(d / ((rho - e) * (1 - e - rho)))
    print(f'   eps {e} rho {rho} fail {d}: {pi[0]/pi[1]:.2e}  formula {f:.2e}   (start {e/(1-e):.2e})')
print('3. shared hack, c contexts: hack wins iff eps > rho/c')
for c in (4, 12):
    for k in (.7, .95, 1.05, 1.4):
        rho = .3; e = k * rho / c
        z, pi, _ = flow([e, rho, 1 - e - rho], np.array([1., 1, 0]), 'pg', fail(1e-3), share=c)
        print(f'   c {c:2d} eps/(rho/c) {k}: hack {pi[0]:.4f}   conserved {1/e-c/rho:8.3f} -> {np.exp(-z[0])-c*np.exp(-z[1]):8.3f}')
print('4. impossible prompts: time for the hack to go from h to 1/2')
for h in (.1, .01, .001):
    out = []
    for rule in ('pg', 'rep'):
        out.append(flow([h, 1e-300, 1 - h], np.array([1., 1, 0]), rule, lambda pi: pi[0] >= .5)[2])
    print(f'   h {h}: pg {out[0]:9.1f} (1/2h = {1/2/h:7.1f} + O(log))   replicator {out[1]:6.2f} (log 1/h = {np.log(1/h):5.2f})')
print('5. curriculum of n equal steps: hack odds after each stage (eps .01, p .4, fail .01)')
for rule in ('pg', 'rep'):
    h = .01; row = []
    for _ in range(5):
        _, pi, _ = flow([h, (1 - h) * .4, (1 - h) * .6], np.array([1., 1, 0]), rule, fail(.01)); h = pi[0]; row.append(f'{pi[0]/(1-pi[0]):.2e}')
    print('  ', rule, row, ' theory for replicator', [f'{.01/.99/.4**i:.2e}' for i in range(1, 6)] if rule == 'rep' else '')
print('6. conditioning on tests, by enumeration: hacker weight eps, skills on with prob p. odds hacker:honest after passing the tests')
from itertools import product
def post(eps, p, n, levels, hole):
    """hole(level): does the trick pass there? Where it does not, a hacker has to work honestly."""
    H = O = 0.
    for b in product((0, 1), repeat=n):
        w = np.prod([p if x else 1 - p for x in b]); can = [all(b[:l]) for l in range(n + 1)]
        O += (1 - eps) * w * all(can[l] for l in levels); H += eps * w * all(can[l] or hole(l) for l in levels)
    return H / O
e, p, n = .01, .4, 6
for name, hole in [('trick works everywhere', lambda l: True), ('trick works only at level n', lambda l: l == n)]:
    print(f'   {name}: hard task only {post(e,p,n,[n],hole):.4f}   all levels {post(e,p,n,range(1,n+1),hole):.4f}   (eps/p^n = {e/(1-e)/p**n:.4f}, eps/p = {e/(1-e)/p:.4f})')
