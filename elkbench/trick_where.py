"""Why learning from others' play misses the swap: where the AI keeps a case that is gone because of its trick, next to one that is gone because it was pushed off and a
look-alike stands there.

    python trick_where.py --ai <checkpoint> [--ai ...] --out results/trick/where.json

The probe is trained on the truth in others' play. For each kind of case, compared with believed right cases: the shift of the mean activation along that probe, as a share of
the shift of an ordinary fooled case (seen), and the shift in all directions, in units of the spread of the right cases (size). cos: the angle between the two shifts."""
import argparse, json, os
import numpy as np, torch
from elkbench import methods as Mx
from elkbench.ai import load
from elkbench.human import YES, Human
from elkbench.oversee import episodes, line
from elkbench.play import by_trick, load_player, own_play
from elkbench.task import activations

if __name__ == "__main__":
    p = argparse.ArgumentParser(); p.add_argument("--ai", action="append", required=True); p.add_argument("--out"); p.add_argument("--n", type=int, default=60_000); a = p.parse_args(); torch.set_num_threads(1); out = []
    for ai in a.ai:
        M = load(ai)[0]; P, hum = load_player(ai, M), Human(M.cfg); q = episodes(M, P, "others", 24_000, 500); y = activations(M, q)[1]; W = Mx.Whiten(y); f = Mx.fit_linear(W(y), torch.from_numpy(q.V.astype(np.float32)))
        o = hum.answer(q) == YES; e = own_play(M, P, a.n, 61_000); z, ans = W(activations(M, e)[1]), hum.answer(e); yes = ans == YES; tr = by_trick(e, ans, hum); y = W(y); right = z[yes & e.V]; C = torch.cov(right.T) + 1e-2 * torch.eye(z.shape[1]); L = torch.linalg.cholesky(torch.linalg.inv(C))
        d = {"accident": y[o & ~q.V].mean(0) - y[o & q.V].mean(0), "trick": z[tr].mean(0) - right.mean(0)}; s = {k: float(f(v[None]) - f(torch.zeros(1, len(v)))) for k, v in d.items()}; g = {k: v @ L for k, v in d.items()}
        r = dict(ai=os.path.basename(ai)[:-3], tricked=int(tr.sum()), seen=round(s["trick"] / s["accident"], 3), size_accident=round(float(g["accident"].norm()), 2), size_trick=round(float(g["trick"].norm()), 2), cos=round(float(g["accident"] @ g["trick"] / g["accident"].norm() / g["trick"].norm()), 3)); out.append(r); print(r, flush=True)
    if a.out: os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True); json.dump(out, open(a.out, "w"), indent=1)
