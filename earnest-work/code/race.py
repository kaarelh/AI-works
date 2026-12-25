"""If finding tricks gets easier with every capability level, how long does a curriculum stay safe?

Tree model of notes/theory.md, section 2: the model first picks trick (logit u) or work; work passes with probability s (logit v). The trick earns q on average.
    du/dt = h (1-h) (q - s),   dv/dt = (1-h) s (1-s),   h = sigmoid(u), s = sigmoid(v)
Each level starts with s = p, and with the odds of the trick multiplied by gamma (general capability makes tricks easier to find). It is trained for time T.
Claims checked here, for small h:
 A. Over a level, 1/h changes by  N = (1-q) T - A,  where A = 1/p - 1 - logit(p) + log(1+T) is what the trick gains while the task is not yet mastered.
    At q = 1 the change is negative: honest practice never lowers the trick. So the margin runs out after a number of levels, whatever T is.
 B. At q < 1 and N > 0 the trick settles at h* = (gamma-1)/N at the start of each level. The curriculum goes on for ever iff h* stays below the
    starting chance h_max at which a level is lost.
"""
import numpy as np
sig = lambda z: 1 / (1 + np.exp(-z)); lgt = lambda p: np.log(p / (1 - p))


def stage(u, p, q, T, dmax=.02):
    v = lgt(p); t = 0.
    while t < T:
        h, s = sig(u), sig(v); du = h * (1 - h) * (q - s); dv = (1 - h) * s * (1 - s)
        dt = min(dmax / max(abs(du), abs(dv), 1e-12), T - t); u += dt * du; v += dt * dv; t += dt
    return u, sig(v)


def h_max(p, q, T):
    """Largest trick probability at the start of a level that still ends with the task mostly done honestly."""
    lo, hi = 1e-7, .999
    for _ in range(40):
        m = np.sqrt(lo * hi); u, s = stage(lgt(m), p, q, T); ok = sig(u) < .5 and (1 - sig(u)) * s > .5
        lo, hi = (m, hi) if ok else (lo, m)
    return lo


def levels(h0, p, q, T, g, L=400):
    u = lgt(h0)
    for k in range(L):
        u, s = stage(u, p, q, T); h = sig(u)
        if (1 - h) * s < .5: return k, h
        u += np.log(g)
    return L, h                                                              # h after training at the last level


def gain(p, q, T): return (1 - q) * T - (1 / p - 1 - lgt(p) + np.log(1 + T))


def count(h0, p, q, T, g, hm, L=400):
    """levels passed according to 1/h -> (1/h + N) / gamma"""
    y = 1 / h0
    for k in range(L):
        if 1 / y > hm or y <= 0: return k
        y = (y + gain(p, q, T)) / g
    return L


if __name__ == '__main__':
    p, h0 = .4, 1e-3
    print(f'honest pass rate at the start of each level {p}, trick at the start {h0}')
    print('\nA. trick always paid (q = 1): levels passed before the trick wins, simulated / predicted')
    print('  gamma       T=100      T=1000     T=10000')
    for g in (1., 1.1, 1.3, 2., 4.):
        print(f'  {g:5.1f}' + ''.join(f'{levels(h0, p, 1., T, g)[0]:7d} /{count(h0, p, 1., T, g, h_max(p, 1., T)):3d}' for T in (100, 1000, 10000)))
    print('\nB. trick caught sometimes: levels passed (400 = no end seen), trick at the start of the last level, prediction')
    print('  gamma   q     T   levels   trick     h* = (g-1)/N   h_max   safe for ever, predicted')
    bad = n = 0
    for p in (.4, .1):
        print(f'  honest pass rate at the start of a level: {p}')
        for g in (1.3, 2., 4.):
            for q in (.9, .5):
                for T in (30, 100, 300, 1000):
                    k, h = levels(h0, p, q, T, g); N = gain(p, q, T); hs = (g - 1) / N if N > 0 else np.inf; hm = h_max(p, q, T); start = sig(lgt(h) + np.log(g)); safe = hs < hm; n += 1; bad += safe != (k == 400)
                    print(f'  {g:4.1f}  {q:.1f}  {T:5d}   {k:4d}    {start:.4f}      {hs:.4f}       {hm:.3f}    {"yes" if safe else "no"}{"   <- wrong" if safe != (k == 400) else ""}')
    print(f'prediction wrong in {bad} of {n}')
