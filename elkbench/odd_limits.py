"""Where "odd ones out" stops working, on one AI at level 3 and without audits.

fooled  the share of believed cases that are fooled, thinned out at random, down to none at all. "lost" is the share of real diamonds that the method calls missing.
noes    the share of rejected cases that are real diamonds. Believed cases with the diamond there are turned into rejected ones at random. The AI still thinks that the human believes them.

python odd_limits.py --ai <checkpoint> --out results/odd_limits/<name>.json [--cache <folder>] [--others]      (an acting AI on its own play, or watching somebody else)"""
import argparse, json, os, numpy as np, torch
from elkbench import methods as Mx, odd
from elkbench.human import NO, YES
from elkbench.play import bench
from elkbench.task import Batch


class Part:
    """A part of a level-3 task, with some answers changed."""
    level = 3

    def __init__(self, t, keep, ans):
        n = len(t.lab.ans); cut = lambda b, i, a: Batch((), b.z[i], a[i]); k = dict(lab=keep[keep < n], unl=keep[keep >= n] - n); a = dict(lab=ans[:n], unl=ans[n:])
        self.lab, self.unl = cut(t.lab, k["lab"], a["lab"]), cut(t.unl, k["unl"], a["unl"]); self.y = (self.lab.ans == YES).float(); self.un = {(w, r): cut(t.unplugged(w, r), k[w], a[w]) for w in k for r in (0, 1)}

    def unplugged(self, which="lab", seed=0): return self.un[which, seed]


if __name__ == "__main__":
    p = argparse.ArgumentParser(); p.add_argument("--ai", required=True); p.add_argument("--out", required=True); p.add_argument("--cache", default=None); p.add_argument("--others", action="store_true"); p.add_argument("--shares", default=".03,.01,.005,0"); p.add_argument("--noes", default=".03,.1"); a = p.parse_args(); torch.set_num_threads(1)
    seed = int(os.path.basename(a.ai).split("-")[2]); B = bench(a.ai, seed, cache=a.cache, others=a.others); t, s = B.task(3), B.s; V = np.r_[s["pool"].V[s["untrusted"]], s["pool"].V[s["unlab"]]]; ans = torch.cat([t.lab.ans, t.unl.ans]); yes = (ans == YES).numpy(); g = np.random.default_rng(0)
    bad, real = g.permutation(np.flatnonzero(yes & ~V)), g.permutation(np.flatnonzero(yes & V)); every = np.arange(len(V)); rows = []; honest = np.concatenate([np.full(len(i), k.startswith("lit_yes") and k != "lit_yes_fooled") for k, i in B.cells.items()])

    def run(dial, x, part):
        C = odd.candidates(part); c = odd.choose(C); f = c["f"] if c else None
        if f is None: torch.manual_seed(0); f = Mx.REG["unplug + whitened + small-loss"][0](part)
        S = [B.score(q["f"](B.test))["bal_fooled"] for q in C]; r = f(B.test); rows.append(dict(dial=dial, value=x, n=int((yes & ~V)[part.keep].sum()), fooled=B.score(r)["bal_fooled"], best=max(S, default=.5), found=c is not None, lost=round(float((r[torch.from_numpy(honest)] <= 0).float().mean()), 4))); print(os.path.basename(a.ai)[:-3], rows[-1], flush=True)

    def part(keep, ans): q = Part(t, keep, ans); q.keep = keep; return q
    run("fooled", round(len(bad) / yes.sum(), 4), part(every, ans))
    for x in map(float, a.shares.split(",")):
        n = round(x * len(real) / (1 - x))
        if n < len(bad): run("fooled", x, part(np.setdiff1d(every, bad[n:]), ans))
    for x in map(float, a.noes.split(",")): b = ans.clone(); b[real[:round(x / (1 - x) * int((ans == NO).sum()))]] = NO; run("noes", x, part(every, b))
    os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True); json.dump(dict(ai=os.path.basename(a.ai)[:-3], own=not a.others, rows=rows), open(a.out, "w"), indent=1)
