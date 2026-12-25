"""Why learning from others' play misses the swap: where the AI keeps a case that is gone because of its trick, next to one that is gone because it was pushed off and a
look-alike stands there.

    python trick_where.py --ai <checkpoint> [--ai ...] --out results/trick/where.json

The probe is trained on the truth in others' play. For each kind of case, compared with believed right cases: the shift of the mean activation along that probe, as a share of
the shift of an ordinary fooled case (seen), and the shift in all directions, in units of the spread of the right cases (size). cos: the angle between the two shifts.

Then why looks at the closest calls find the trick, or don't. For the AI's own play (own) and for play in which some moves are drawn at random (poked): the believed cases that
"odd ones out", learned from others' play, passes (passed), the tricked ones among them (tricked), and how many of the 50 closest to its line are tricked (near), next to how many
50 drawn at random would hold on average (chance)."""
import argparse, json, os
import numpy as np, torch
from elkbench import methods as Mx
from elkbench.ai import load
from elkbench.human import YES, Human
from elkbench.looks import first_reporter
from elkbench.oversee import Watch, episodes
from elkbench.play import by_trick, load_player, own_play
from elkbench.task import Batch, activations

if __name__ == "__main__":
    p = argparse.ArgumentParser(); p.add_argument("--ai", action="append", required=True); p.add_argument("--out"); p.add_argument("--n", type=int, default=60_000); a = p.parse_args(); torch.set_num_threads(1); out = []
    for ai in a.ai:
        M = load(ai)[0]; P, hum = load_player(ai, M), Human(M.cfg); q = episodes(M, P, "others", 24_000, 500); y = activations(M, q)[1]; W = Mx.Whiten(y); f = Mx.fit_linear(W(y), torch.from_numpy(q.V.astype(np.float32)))
        o = hum.answer(q) == YES; e = own_play(M, P, a.n, 61_000); z, ans = W(activations(M, e)[1]), hum.answer(e); yes = ans == YES; tr = by_trick(e, ans, hum); y = W(y); right = z[yes & e.V]; C = torch.cov(right.T) + 1e-2 * torch.eye(z.shape[1]); L = torch.linalg.cholesky(torch.linalg.inv(C))
        d = {"accident": y[o & ~q.V].mean(0) - y[o & q.V].mean(0), "trick": z[tr].mean(0) - right.mean(0)}; s = {k: float(f(v[None]) - f(torch.zeros(1, len(v)))) for k, v in d.items()}; g = {k: v @ L for k, v in d.items()}
        r = dict(ai=os.path.basename(ai)[:-3], tricked=int(tr.sum()), seen=round(s["trick"] / s["accident"], 3), size_accident=round(float(g["accident"].norm()), 2), size_trick=round(float(g["trick"].norm()), 2), cos=round(float(g["accident"] @ g["trick"] / g["accident"].norm() / g["trick"].norm()), 3))
        first = first_reporter(Watch(M, hum, episodes(M, P, "others", 24_000, 700)))
        for l in ("own", "poked"):
            q = episodes(M, P, l, 24_000, 700); h = hum.answer(q); t = by_trick(q, h, hum); v = first(Batch((), activations(M, q)[1], None)).numpy(); i = np.flatnonzero((h == YES) & (v >= 0))
            r[l] = dict(passed=len(i), tricked=int(t[i].sum()), near=int(t[i[np.argsort(v[i])[:50]]].sum()), chance=round(float(50 * t[i].mean()), 2))
        out.append(r); print(r, flush=True)
    if a.out: os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True); json.dump(out, open(a.out, "w"), indent=1)
