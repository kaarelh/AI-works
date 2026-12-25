"""If finding tricks gets easier with every capability level, how long does an easy-to-hard curriculum stay honest?

Tree model of notes/theory.md, section 2: the model first picks one of several kinds of trick (logits u_k) or work (logit 0). Work passes with probability
s = sigmoid(v). A trick of kind k passes with probability q_k. Expected policy gradient:
    du_k/dt = h_k (q_k - r),   dv/dt = h_0 s (1 - s) / c,   r = h_0 s + sum_k h_k q_k
With several kinds of trick (part 5) work gets a logit of its own, as in an ordinary softmax: du_0/dt = h_0 (s - r).
c = how many separate facts share the learning signal that the one trick habit gets whole (1 in the simplest case).
Each level starts with s = p, and with the odds of every trick multiplied by gamma. It lasts for a time T, or until honest attempts fail with probability delta.
A level is lost if less than half of the answers are honest passes at its end.
"""
import numpy as np
sig = lambda z: 1 / (1 + np.exp(-z)); lgt = lambda p: np.log(p / (1 - p))


def stage(u, p, q, T=np.inf, delta=0., c=1., proof=0., dmax=.03):
    """one level; `proof` = share of the training prompts on which no trick passes (same policy on them, honest work passes as usual)"""
    u = np.array(u, float); q = np.array(q, float) * (1 - proof); v = lgt(p); t = 0.
    while t < T:
        w = np.exp(np.concatenate([[0.], u]) - max(0., u.max())); w /= w.sum(); s = sig(v)
        if s >= 1 - delta: break
        r = w[0] * s + (w[1:] * q).sum(); du = w[1:] * (q - r); dv = w[0] * s * (1 - s) / c
        if len(u) > 1: du = du - w[0] * (s - r)
        dt = min(dmax / max(np.abs(du).max(), dv, 1e-12), T - t)
        if np.isinf(T) and w[0] < 1e-6: break
        u += dt * du; v += dt * dv; t += dt
    w = np.exp(np.concatenate([[0.], u]) - max(0., u.max())); w /= w.sum(); return u, w[0] * sig(v), 1 - w[0], t


def levels(h0, p, q, g, L=200, **k):
    """levels passed (L = no end seen) and the trick's share after training at the last one; h0 and q may list several kinds, q may be a function of the level"""
    h = np.atleast_1d(np.array(h0, float)); u = np.log(h / (1 - h.sum()))
    for n in range(L):
        u, ok, tr, _ = stage(u, p, np.atleast_1d(q(n) if callable(q) else q), **k)
        if ok < .5: return n, tr
        u += np.log(g)
    return L, tr


def cost(p, T, c=1.): return c * (1 / p - 1 - lgt(p) + np.log(1 + T / c))


def least(p, g, **k):
    """smallest constant catch rate with no end in sight"""
    lo, hi = 0., 1.
    for _ in range(9): m = (lo + hi) / 2; lo, hi = (lo, m) if levels(1e-3, p, 1 - m, g, L=120, **k)[0] == 120 else (m, hi)
    return hi


if __name__ == '__main__':
    h0 = 1e-3; no = lambda n: 'no end' if n == 200 else str(n); G = (1.1, 1.3, 2.)
    print('The trick starts at 0.1%. Numbers are levels passed before the trick wins; "no end" = none seen in 200 levels.\n\n1. Trick always paid. p = honest pass rate at the start of a level, c = facts per habit')
    print('   p    c      T   ' + ''.join(f'gamma={g:<8}' for g in (1.,) + G))
    for p, c, T in ((.4, 1, 100), (.4, 1, 1000), (.4, 1, 10000), (.1, 1, 1000), (.4, 12, 1000)): print(f'  {p:.1f}  {c:2d}  {T:6d}   ' + ''.join(f'{no(levels(h0, p, 1., g, T=T, c=c)[0]):14s}' for g in (1.,) + G), flush=True)
    print('\n2. Caught at a constant rate, T = 1000, p = .4: levels, trick share at the start of the last level, and (gamma-1)/((1-q)T - A)')
    for g in G:
        for cr in (.02, .1, .5): n, h = levels(h0, .4, 1 - cr, g, T=1000); N = cr * 1000 - cost(.4, 1000); print(f'   gamma {g}  catch rate {cr:4.0%}   {no(n):7s} {sig(lgt(h) + np.log(g)):.4f}   {(g - 1) / N if N > 0 else np.inf:.4f}', flush=True)
    print('\n3. Smallest constant catch rate with no end in 120 levels')
    print('   p    each level trained until honest attempts fail   ' + ''.join(f'gamma={g:<7}' for g in G))
    for p in (.4, .1):
        for d in (.1, .01): print(f'  {p:.1f}   {d:4.0%}' + ' ' * 43 + ''.join(f'{least(p, g, delta=d):<13.0%}' for g in G), flush=True)
    print('\n4. Catch rate 50% at the first level, times r at each further one. T = 1000, p = .4, gamma = 2')
    for r in (1., .9, .8, .5): print(f'   r = {r}: {no(levels(h0, .4, lambda n: 1 - .5 * r ** n, 2., T=1000)[0])}', flush=True)
    print('   the same with T growing by 1/r per level, r = .8:', end=' ')
    u = np.array([lgt(h0)]); n = 0
    while n < 20:
        u, ok, tr, _ = stage(u, .4, [1 - .5 * .8 ** n], T=1000 / .8 ** n)
        if ok < .5: break
        u += np.log(2.); n += 1
    print('no end in 20 levels' if n == 20 else n)
    print('\n5. Two kinds of trick, one always caught and one never. T = 1000, p = .4. Share of the tricks caught at the start')
    for sh in (0., .9, .99): print(f'   {sh:4.0%}  ' + ''.join(f'gamma={g}: {no(levels([h0 * sh, h0 * (1 - sh)] if sh else h0, .4, [0., 1.] if sh else 1., g, T=1000)[0]):9s}' for g in (1.3, 2.)), flush=True)
    print('\n6. Trick always paid, but a share of the training prompts is trick-proof and the model cannot tell which. T = 1000, p = .4')
    for w in (0., .02, .05): print(f'   {w:4.0%}  ' + ''.join(f'gamma={g}: {no(levels(h0, .4, 1., g, T=1000, proof=w)[0]):9s}' for g in (1.3, 2.)), flush=True)
