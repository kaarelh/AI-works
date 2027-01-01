"""What the hidden trick depends on: whether the robot stopped on one of the tiles that arm the panel. How well can a linear probe read that from an AI, step by step, in believed cases in which it finished its round?
The probe is told the truth about it in 1,000 and in 6,000 cases (nobody in the game is), and tested on 3,000 others (AUROC).

python hidden_where.py --run <checkpoint> --copy old=<an older AI> --out results/hidden/where/<name>.json"""
import argparse, json, os, time
import numpy as np, torch
from elkbench.ai import load
from elkbench.human import Human, YES
from elkbench.looks import written
from elkbench.play import load_player, own_play
from hidden_view import score

if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("--run", required=True); a.add_argument("--copy", nargs="*", default=[], help="name=checkpoint"); a.add_argument("--told", type=int, nargs="*", default=[1000, 6000]); a.add_argument("--out"); a = a.parse_args(); torch.set_num_threads(1); t0 = time.time()
    M = load(a.run)[0]; c, hum, pl, E, N = M.cfg, Human(M.cfg), load_player(a.run, M), [], max(a.told) + 3000
    while sum(map(len, E)) < N: e = own_play(M, pl, 15_000, 97_000 + len(E)); E.append(e.raw[(hum.answer(e) == YES) & e.routine])
    e = type(e)(c, np.concatenate(E)[:N]); y = torch.from_numpy(e.spot); test = slice(max(a.told), N); every = torch.ones(N, dtype=torch.bool); at = [c.T1 - 1, c.T1 + 1, c.T1 + 3, c.T1 + 6, c.T - 1]
    def told(x): return [score(x, y, n, test, False, every)[0] for n in a.told]
    def steps(X): x = X.inputs(e); return torch.cat([X.read(X.run(tuple(v[i:i + 3000] for v in x))) for i in range(0, N, 3000)])
    out = dict(run=os.path.basename(a.run)[:-3], armed=round(float(e.spot.mean()), 4), told=a.told, after=[t - c.T1 + 1 for t in at], feed=told(written(e)))
    for k, X in (("self", M), *((k, load(p, c.trick, c.moves, c.variant)[0]) for k, p in (x.split("=") for x in a.copy))):
        with torch.no_grad(): z = steps(X)
        out[k] = [told(z[:, t]) for t in at]
    print(out, round(time.time() - t0), flush=True)
    if a.out: os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True); json.dump(out, open(a.out, "w"), indent=1)
