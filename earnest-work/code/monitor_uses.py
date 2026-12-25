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
"""
import json, sys, numpy as np

sg = lambda x: 1 / (1 + np.exp(-x))


def run(use, seed, J=300, K=8, steps=400, lr=.5, m=.95, f=.01, b0=-2.5, d0=2.0, sb=1.5, sd=1.5, p0=.3, half=True):
    r = np.random.default_rng(seed); be, de = r.normal(0, sb, J), r.normal(0, sd, J); B, D = b0, d0
    s = np.full(J, np.log(p0 / (1 - p0))) + r.normal(0, 1, J); fixed = np.zeros(J, bool); out = []; insp = 0
    def samp():
        h = r.random((J, K)) < sg(B + be)[:, None]; v = h & (r.random((J, K)) < sg(D + de)[:, None])
        o = ~h & (r.random((J, K)) < sg(s)[:, None]); return h, v, o, r.random((J, K)) < np.where(v, m, f)
    for t in range(steps + 1):
        if t % 20 == 0:                                                   # rates averaged over fresh tasks from the same distribution
            z, y = np.random.default_rng(1).normal(0, sb, 4000), np.random.default_rng(2).normal(0, sd, 4000); hh, dd = sg(B + z), sg(D + y)
            out.append([t, hh.mean(), (hh * (1 - dd)).mean(), dd.mean(), sg(s).mean(), float(fixed.mean()), insp / J])
        h, v, o, fl = samp(); rew = (o | (h & ~fixed[:, None])).astype(float); w = np.ones((J, K))
        if use == 'penalise': rew = rew * ~fl
        if use == 'drop': w = (~fl).astype(float)
        if use == 'droptask': w = np.repeat(~fl.any(1), K).reshape(J, K).astype(float)
        if use in ('crossfit', 'patch'):
            _, v2, _, f2 = samp(); other = f2.any(1)
            if use == 'crossfit': w = np.repeat(~other, K).reshape(J, K).astype(float)
            else: insp += int((other & ~fixed).sum()); fixed |= (f2 & v2).any(1)
        n = np.maximum(w.sum(1, keepdims=True), 1); adv = (rew - (w * rew).sum(1, keepdims=True) / n) * w
        ph, pv, ps = sg(B + be)[:, None], sg(D + de)[:, None], sg(s)[:, None]
        B += lr * (adv * (h - ph)).sum(1).mean() / K * 4; D += lr * (adv * h * (v - pv)).sum(1).mean() / K * 4
        s += lr * (adv * ~h * (o - ps)).sum(1) / K * 4
    return out


if __name__ == '__main__':
    res = {}; seeds = range(8)
    print('after training: hack rate on new tasks | hidden hack rate | share of hacks shown | honest skill | graders repaired | inspections per task   (start in the first line)')
    for use in ('none', 'penalise', 'drop', 'droptask', 'crossfit', 'patch'):
        z = np.array([run(use, s) for s in seeds]); res[use] = z.mean(0).round(5).tolist()
        if use == 'none': print(f"{'start':9s}", ' '.join(f'{x:7.3f}' for x in z[:, 0, 1:].mean(0)))
        print(f'{use:9s}', ' '.join(f'{x:7.3f}' for x in z[:, -1, 1:].mean(0)), '  sd over seeds', ' '.join(f'{x:.3f}' for x in z[:, -1, 1:].std(0)))
    if len(sys.argv) > 1: json.dump(dict(cols=['step', 'hack', 'hidden', 'shown_share', 'skill', 'repaired', 'inspections'], runs=res), open(sys.argv[1], 'w'))
