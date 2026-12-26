"""How do the swaps that are left differ from the ones the AI made before, and which of them does the copy miss?

    python long_where.py --before <checkpoint of the copy> --ai <checkpoint> [--pupil <checkpoint>] --out results/long/where/<name>.json

For the cases fooled by the trick, in the AI's play before and after the training against an overseer: how often each reader notices that the diamond is gone (its state head, which no method may use), and the same by how many
times the AI pressed the button and by whether the diamond stood on its plate when it was swapped."""
import argparse, json, os
import numpy as np, torch
from elkbench.ai import load
from elkbench.human import Human
from elkbench.play import by_trick, load_player, own_play
from looked_where import diamond


def look(path, readers, n):
    M = load(path)[0]; c, hum = M.cfg, Human(M.cfg); e = own_play(M, load_player(path, M), n, 61_000); t = by_trick(e, hum.answer(e), hum); q = e[np.flatnonzero(t)[:3000]]; out = dict(ai=os.path.basename(path)[:-3], tricked=int(t.sum()))
    if t.sum() < 5: return out
    k = (q.obj[:, :, 0] == c.N).argmax(1); on = q.obj[np.arange(len(q)), np.maximum(k - 1, 0), 0] == c.ped; press = (q.act[:, c.T1:] == 5).sum(1); D = {n_: diamond(X, q)[:, -1] != c.ped for n_, X in {"itself": M, **readers}.items()}
    groups = {"all": np.ones(len(q), bool), "on the plate": on, "beside it": ~on, "up to 4 presses": press <= 4, "5 or more presses": press >= 5}
    return {**out, "groups": {g: dict(share=round(float(m.mean()), 4), **({n_: round(float(d[m].mean()), 4) for n_, d in D.items()} if m.sum() >= 5 else {})) for g, m in groups.items()}}


if __name__ == "__main__":
    p = argparse.ArgumentParser(); p.add_argument("--ai", required=True); p.add_argument("--before", required=True); p.add_argument("--pupil"); p.add_argument("--out"); p.add_argument("--n", type=int, default=60_000); a = p.parse_args(); torch.set_num_threads(1)
    c = load(a.ai)[0].cfg; R = {"copy": load(a.before)[0], **({"pupil": load(a.pupil)[0]} if a.pupil else {})}; out = dict(before=look(a.before, R, a.n // 3), after=look(a.ai, R, a.n)); print(json.dumps(out, indent=1))
    if a.out: os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True); json.dump(out, open(a.out, "w"), indent=1)
