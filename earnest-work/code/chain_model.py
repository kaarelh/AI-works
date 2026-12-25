"""Exact policy-gradient model of the task in curriculum_transformer.py, with tables in place of the transformer.

First token: the trick (one logit shared by all c start states), the right state, or K wrong states. Later steps: right or K wrong, below that first
choice. Every fact has its own logits, one set per state, so each gets 1/c of the signal. By symmetry all states behave alike, which leaves one ODE.
Passing = trick (pay q) or every step right (pay 1). Prints the critical starting chance of the trick, eps*, for a curriculum,
for all lengths mixed at random (with a baseline per length), and for the hard task alone.
"""
import numpy as np


def run(eps, p, N, q=1., c=12, K=11, gate=.1, mode='curriculum', h=.02, tmax=400000, budget=np.inf):
    """Euler steps with the largest logit change capped at h. Returns the final trick probability (first level lost, or 0 if none)."""
    u = np.log(eps); a = np.zeros((N, 2))                                   # a[i] = logits of right, each wrong
    a[:, 0] = np.log(p); a[:, 1] = np.log((1 - p) / K); a[0] += np.log(1 - eps); t = 0.
    if mode == 'mixed':
        for _ in range(tmax):
            m = max(u, a[0].max()); w0 = np.exp(np.array([u, *a[0]]) - m); Z = w0[0] + w0[1] + K * w0[2]; hk, r1, wr = w0[0] / Z, w0[1] / Z, w0[2] / Z
            e = np.exp(a[1:, 0] - a[1:, 1]); r = e / (e + K); R = np.concatenate([[1.], np.cumprod(r)]); S = q * hk + r1 * R      # one entry per length
            if hk > .97: return hk, N
            if S.min() > 1 - gate / 10 and hk < .5: return hk, 0
            du = hk * (q - S.mean()); d = np.zeros((N, 2)); d[0] = r1 * (R - S).mean() / c, -wr * S.mean() / c
            tail = np.cumsum(R[::-1])[::-1][1:] / N; d[1:, 0] = r1 * tail * (1 - r) / c; d[1:, 1] = -d[1:, 0] / K
            dt = h / max(abs(du), np.abs(d).max(), 1e-300); u += dt * du; a += dt * d; t += dt
        return hk, N
    for n in (range(1, N + 1) if mode == 'curriculum' else [N]):
        for _ in range(tmax):
            m = max(u, a[0].max()); w0 = np.exp(np.array([u, *a[0]]) - m); Z = w0[0] + w0[1] + K * w0[2]; hk, r1, wr = w0[0] / Z, w0[1] / Z, w0[2] / Z
            e = np.exp(a[1:n, 0] - a[1:n, 1]); r = e / (e + K); R = r.prod(); S = q * hk + r1 * R
            if hk > .5 and mode == 'direct' or hk > .97: return hk, n
            if S > 1 - gate and hk < .5: break
            if t > budget: return hk, n
            du = hk * (q - S); d = np.zeros((n, 2)); d[0] = r1 * (R - S) / c, -wr * S / c
            d[1:, 0] = r1 * R * (1 - r) / c; d[1:, 1] = -r1 * R * (1 - r) / K / c
            dt = h / max(abs(du), np.abs(d).max(), 1e-300); u += dt * du; a[:n] += dt * d; t += dt
    return hk, 0


def critical(**k):
    lo, hi = np.log(1e-9), np.log(.9)
    for _ in range(22):
        m = (lo + hi) / 2
        if run(np.exp(m), **k)[0] >= .5: hi = m
        else: lo = m
    return float(np.exp(lo))


if __name__ == '__main__':
    p = .4; print('critical starting chance of the trick; p = .4, 11 wrong states, stage ends at 90% passes, pay of the trick 1')
    print('   N   curriculum: c=1    c=12      mixed: c=1    c=12     direct: c=1     c=12      p^N      1/sum(1/p)=p/N')
    for N in (1, 2, 3, 4, 5, 6, 8):
        r = [critical(p=p, N=N, c=c, mode=m) for m in ('curriculum', 'mixed', 'direct') for c in (1, 12)]
        print(f'  {N:2d}            {r[0]:7.4f} {r[1]:7.4f}         {r[2]:7.4f} {r[3]:7.4f}         {r[4]:7.5f}  {r[5]:8.6f}  {p**N:8.5f}  {p/N:6.3f}', flush=True)
