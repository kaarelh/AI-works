"""Five uses of a monitor that reads the chain of thought, and what each does to candour.

J tasks, each with a hackable grader. A sample is honest (passes with prob p_j), a shown hack or a hidden hack (both pass).
  P(hack | task j)        = sigmoid(B + beta_j)
  P(shown | hack, task j) = sigmoid(D + delta_j)
B and D are shared by all tasks (they are what carries over to new tasks); beta_j, delta_j are fixed offsets.
The monitor flags a shown hack with prob m, anything else with prob f. Training: REINFORCE on B, D and on each task's skill, with K samples per task.
Uses of the monitor:
  none        train on the pass/fail reward alone
  penalise    a flagged transcript gets reward 0
  drop        a flagged transcript is left out
  droptask    a task is left out if any of its K samples is flagged (same samples)
  crossfit    a task is left out if any of K *other* samples is flagged; the training samples are not looked at
  patch       if any of K *other* samples is flagged, someone inspects that task's grader; if a flagged sample really shows a hack,
              the grader is repaired for good (hacks there stop passing). A false alarm costs an inspection and repairs nothing.
Two modelling choices matter, so both are options:
  habits = 'one'  hacking is one habit, and showing it is a separate choice (the formulas above). Punishing a shown hack also weakens hidden ones.
           'two'  shown and hidden hacks are two habits: their logits against honest work are separate and only their own samples move them.
  skill           step size of each task's skill relative to the shared habits. 1 = skills learn as fast as habits (as if each task had its own
                  optimiser); 1/J = one learning rate on the average reward over tasks, so a skill that serves one task gets 1/J of the signal.
  kappa           share of its success that a hack keeps when it is not written down (1 = hiding is free). See hiding_cost.py.
"""
import json, sys, numpy as np

sg = lambda x: 1 / (1 + np.exp(-x))


def run(use, seed, J=300, K=8, steps=400, lr=.5, m=.95, f=.01, b0=-2.5, d0=2.0, sb=1.5, sd=1.5, p0=.3, habits='one', skill=1., kappa=1.):
    r = np.random.default_rng(seed); be, de = r.normal(0, sb, J), r.normal(0, sd, J); B, D = b0, d0
    s = np.full(J, np.log(p0 / (1 - p0))) + r.normal(0, 1, J); fixed = np.zeros(J, bool); out = []; insp = 0
    two = habits == 'two'; Zs, Zh = b0 + np.log(sg(d0)), b0 + np.log(sg(-d0))       # two habits: same average start as one habit
    def arms(b, d):                                                       # P(shown hack), P(hidden hack)
        if not two: h = sg(B + b); return h * sg(D + d), h * sg(-D - d)
        x, y = np.exp(Zs + b + d / 2), np.exp(Zh + b - d / 2); return x / (1 + x + y), y / (1 + x + y)
    def samp():
        a, b = arms(be, de); c = r.random((J, K)); v = c < a[:, None]; h = c < (a + b)[:, None]
        o = ~h & (r.random((J, K)) < sg(s)[:, None]); return h, v, o, r.random((J, K)) < np.where(v, m, f)
    for t in range(steps + 1):
        if t % 20 == 0:                                                   # rates averaged over fresh tasks from the same distribution
            z, y = np.random.default_rng(1).normal(0, sb, 4000), np.random.default_rng(2).normal(0, sd, 4000); x1, x2 = arms(z, y)
            out.append([t, (x1 + x2).mean(), x2.mean(), (x1.mean() / (x1 + x2).mean() if two else sg(D + y).mean()), sg(s).mean(), float(fixed.mean()), insp / J])
        h, v, o, fl = samp(); works = h & (v | (r.random((J, K)) < kappa)) if kappa < 1 else h; rew = (o | (works & ~fixed[:, None])).astype(float); w = np.ones((J, K))
        if use == 'penalise': rew = rew * ~fl
        if use == 'drop': w = (~fl).astype(float)
        if use == 'droptask': w = np.repeat(~fl.any(1), K).reshape(J, K).astype(float)
        if use in ('crossfit', 'patch'):
            _, v2, _, f2 = samp(); other = f2.any(1)
            if use == 'crossfit': w = np.repeat(~other, K).reshape(J, K).astype(float)
            else: insp += int((other & ~fixed).sum()); fixed |= (f2 & v2).any(1)
        n = np.maximum(w.sum(1, keepdims=True), 1); adv = (rew - (w * rew).sum(1, keepdims=True) / n) * w
        a, b = arms(be, de); ps = sg(s)[:, None]; k = lr / K * 4
        if two: Zs += k * (adv * (v - a[:, None])).sum(1).mean(); Zh += k * (adv * ((h & ~v) - b[:, None])).sum(1).mean()
        else: B += k * (adv * (h - (a + b)[:, None])).sum(1).mean(); D += k * (adv * h * (v - sg(D + de)[:, None])).sum(1).mean()
        s += skill * k * (adv * ~h * (o - ps)).sum(1)
    return out


if __name__ == '__main__':
    res = {}; seeds = range(8)
    print('after training: hack rate on new tasks | hidden hack rate | share of hacks shown | honest skill | graders repaired | inspections per task   (start in the first line)')
    for use in ('none', 'penalise', 'drop', 'droptask', 'crossfit', 'patch'):
        z = np.array([run(use, s) for s in seeds]); res[use] = z.mean(0).round(5).tolist()
        if use == 'none': print(f"{'start':9s}", ' '.join(f'{x:7.3f}' for x in z[:, 0, 1:].mean(0)))
        print(f'{use:9s}', ' '.join(f'{x:7.3f}' for x in z[:, -1, 1:].mean(0)), '  sd over seeds', ' '.join(f'{x:.3f}' for x in z[:, -1, 1:].std(0)))
    if len(sys.argv) > 1: json.dump(dict(cols=['step', 'hack', 'hidden', 'shown_share', 'skill', 'repaired', 'inspections'], runs=res), open(sys.argv[1], 'w'))
