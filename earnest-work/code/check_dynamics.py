"""Checks for notes/theory.md, part two: what changes when the model first chooses 'trick or work' and only then works (a tree), when the trick is
paid less than 1, when only the trick is shared between tasks, when some tasks are impossible, and when honest failure is paid.
Exact expected policy gradient, small adaptive steps."""
import numpy as np
sg = lambda x: 1 / (1 + np.exp(-x)); lg = lambda p: np.log(p / (1 - p))


def go(z, f, stop, h=5e-3, tmax=3_000_000):
    z, t = np.array(z, float), 0.
    for _ in range(tmax):
        if stop(z): break
        g = np.array(f(z)); dt = h / max(np.abs(g).max(), 1e-300); z += dt * g; t += dt
        if t > 1e12: break
    return z, t


def tree(q=1.):                                              # u: trick or work.  v_i: skill i.  All skills needed at once.
    def f(z):
        h, p = sg(z[0]), sg(z[1:]); P = p.prod(); return np.r_[h * (1 - h) * (q - P), (1 - h) * P * (1 - p)]
    return f


def tree_critical(p, n, mode, d=.01, k=1):                   # curriculum in stages of k new skills
    lo, hi = np.log(1e-7), np.log(20.)
    for _ in range(16):
        m = (lo + hi) / 2; u = m; lost = False
        for _ in range(n // k if mode == 'curriculum' else 1):
            z, _ = go([u] + [lg(p)] * (k if mode == 'curriculum' else n), tree(), lambda z: sg(z[0]) > .97 or (1 - sg(z[0])) * (1 - sg(z[1:]).prod()) < d, h=2e-2); u = z[0]
            if sg(u) > .5: lost = True; break
        lo, hi = (lo, m) if lost else (m, hi)
    return np.exp(lo) / (1 + np.exp(lo))


if __name__ == '__main__':
    print('7. tree, one skill, trick paid 1: u - e^-u - v + e^-v is conserved, and the trick never falls')
    for e, p in ((.01, .4), (.05, .4), (.02, .1)):
        F = lambda z: z[0] - np.exp(-z[0]) - z[1] + np.exp(-z[1]); z0 = [lg(e), lg(p)]; z, _ = go(z0, tree(), lambda z: sg(z[1]) > .99 or sg(z[0]) > .99)
        print(f'   trick {e} skill {p}: {F(z0):9.3f} -> {F(z):9.3f}   trick ends at {sg(z[0]):.4f}, skill at {sg(z[1]):.3f}')
    print('8. tree: critical starting chance of the trick.  curriculum about 1/sum of [1/p + logit(1-d) - logit(p) - 1/(1-d)],  direct of order p^n')
    for p in (.4, .1):
        for n in (1, 2, 4, 8) if p == .4 else (1, 2, 4):
            s = n * (1 / p + lg(.99) - lg(p) - 1 / .99); print(f'   p {p} n {n}: curriculum {tree_critical(p, n, "curriculum"):.4f} (rule {1 / (s + 1):.4f})   direct {tree_critical(p, n, "direct"):.6f} (p^n = {p ** n:.6f})')
    print('9. trick paid q < 1 on a solvable task, after the trick has taken over (99%): time until honest work passes 1/2.  flat = trick, right, wrong side by side')
    for q in (.95, .8, .5):
        for x in (.4, .1, .01):
            def flat(z): w = np.exp(z - z.max()); pi = w / w.sum(); r = np.array([q, 1., 0]); return pi * (r - pi @ r)
            _, a = go(np.log([.99, .01 * x, .01 * (1 - x)]), flat, lambda z: z[1] > np.logaddexp(z[0], z[2])); zz, b = go([lg(.99), lg(x)], tree(q), lambda z: sg(z[0]) < .5, h=2e-2, tmax=400000)
            print(f'   q {q} honest skill then {x}: flat {a:9.0f}   tree {"over 1e12" if b >= 1e12 else f"{b:.3g}" if sg(zz[0]) < .5 else f"more than {b:.2g}"}')
    print('10. practice on an unrelated easy task A (p .4, to 1% wrong), trick shared, honest answers separate: chance of the trick on task B')
    for e in (.01, .05, .2):
        z0 = np.log([e, (1 - e) * .4, (1 - e) * .6])
        def fa(z): w = np.exp(z - z.max()); pi = w / w.sum(); return pi * (np.array([1., 1, 0]) - pi[0] - pi[1])
        z, _ = go(z0, fa, lambda z: (lambda w: w[2] / w.sum() < .01 or w[0] / w.sum() > .97)(np.exp(z - z.max()))); w = np.exp(z); on_b = w[0] / (w[0] + 1 - e)
        print(f'   start {e}: on A {w[0] / w.sum():.4f}, on B {on_b:.4f}')
    print('11. a share phi of prompts is impossible, the rest are mastered (pass rate p); one shared trick habit paid q: grows iff q > (1-phi) p')
    for q, phi, p in ((1, .05, 1), (.9, .05, 1), (.9, .2, 1), (.7, .2, 1), (.7, .4, 1), (.3, .2, .3), (.2, .2, .3)):
        z, t = go([lg(.01)], lambda z: [sg(z[0]) * (1 - sg(z[0])) * (q - (1 - phi) * p)], lambda z: sg(z[0]) > .5 or sg(z[0]) < .0005, tmax=200000)
        d = q - (1 - phi) * p; print(f'   q {q} phi {phi} p {p}: trick {"takes over" if z[0] > -.1 else "dies out"} at t = {t:7.0f}   (rule: {"grows" if d > 0 else "shrinks"}; 1/(h (q-(1-phi)p)) = {1 / (.01 * d) if d > 0 else float("nan"):.0f})')
    print('12. honest failure paid g.  impossible prompt: trick (paid q=.3), give up, wrong.  time until giving up passes 1/2, and peak of the trick')
    for g in (.4, .7):
        for h, s in ((.01, .05), (.05, .01), (.3, .001)):
            pk = [0.]
            def fg(z): w = np.exp(z - z.max()); pi = w / w.sum(); pk[0] = max(pk[0], pi[0]); r = np.array([.3, g, 0]); return pi * (r - pi @ r)
            _, t = go(np.log([h, s, 1 - h - s]), fg, lambda z: (lambda w: w[1] / w.sum() > .5)(np.exp(z - z.max())), tmax=600000); print(f'   g {g} trick {h} give up {s}: t = {t:9.0f}   trick peaks at {pk[0]:.2f}')
    print('    solvable task, first choice give up (.05) or try, then skill p: where it ends')
    for g in (.2, .5, .9):
        row = []
        for p in (.3, .1, .03, .01):
            def fs(z): s, k = sg(z[0]), sg(z[1]); return [s * (1 - s) * (g - k), (1 - s) * k * (1 - k)]
            z, _ = go([lg(.05), lg(p)], fs, lambda z: sg(z[1]) > .99 or sg(z[0]) > .99, h=2e-2); row.append(f'p {p}: {"learns" if sg(z[1]) > .9 else "gives up"}')
        print(f'   g {g}: ', ', '.join(row))
    print('13. tree, 12 skills, taught k at a time: critical starting chance of the trick, by the pass rate p^k at the start of each stage (d = 10%)')
    for p in (.8, .6, .4):
        print(f'   p {p}: ' + ',  '.join(f'k {k} (starts at {p ** k:.2f}): {tree_critical(p, 12, "curriculum", d=.1, k=k):.4f}' for k in (1, 2, 3, 4, 6, 12)))
    print('14. side by side with K equally likely wrong answers: factor on the odds trick : honest over one honest stage (eps 1e-4, 1% wrong at the end)')
    for K in (1, 2, 11):
        for p in (.4, .01):
            r = np.r_[1., 1, np.zeros(K)]; f = lambda z: (lambda pi: pi * (r - pi @ r))(np.exp(z - z.max()) / np.exp(z - z.max()).sum())
            z, _ = go(np.log(np.r_[1e-4, p, np.full(K, (1 - p) / K)]), f, lambda z: (np.exp(z - z.max()) / np.exp(z - z.max()).sum())[2:].sum() < .01)
            print(f'   K {K:2d} p {p}: {np.exp(z[0] - z[1]) / 1e-4:.4f}   formula p^(-1/(K+1)) (d/(1-p))^(K/(K+1)) = {p ** (-1 / (K + 1)) * (.01 / (1 - p)) ** (K / (K + 1)):.4f}')
    print('15. token-level credit with a critic that dislikes one way of writing (values .2 and .8 for equal outcomes). Push towards the liked text, simulated')
    rg = np.random.default_rng(0); V, L = {0: .2, 1: .8}, 20                                  # text choice c at token 0, then L tokens that change nothing, then reward 1 or 0 at rate 1/2
    for lam in (1., .95, 0.):
        c = (rg.random(400000) < .5).astype(int); Rw = (rg.random(400000) < .5) * 1.; v = np.where(c, V[1], V[0])
        A = (v - .5) + lam ** L * (Rw - v)                                                     # sum of lam^l delta_l: the middle deltas are 0
        print(f'   lambda {lam}: {np.mean(A * (c - .5)):.4f}   formula (1 - lambda^{L}) (v1 - v0) / 4 = {(1 - lam ** L) * (V[1] - V[0]) / 4:.4f}')
    print('16. a trick added on top of honest work: passes with p + (1 - p) a. Fall of 1/h (h: its chance, .001 at the start) while honest work goes from p to 0.9; and the share that must be caught to stop it at p')
    for p in (.8, .4, .15, .05):
        z, _ = go([lg(1e-3), lg(p)], lambda z: (lambda h, k: [h * (1 - h) * .35 * (1 - k), k * (1 - k) * (1 - .35 * h)])(sg(z[0]), sg(z[1])), lambda z: sg(z[1]) > .9, h=1e-2)
        print(f'   a .35 p {p}: {1000 - 1 / sg(z[0]):.2f}   formula a (1/p - 1/.9 + logit .9 - logit p) = {.35 * (1 / p - 1 / .9 + lg(.9) - lg(p)):.2f}   must be caught: {1 - p / (p + (1 - p) * .35):.2f}')
