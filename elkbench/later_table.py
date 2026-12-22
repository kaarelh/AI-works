"""Compares the "later days" AIs with their controls.  python later_table.py --ck <folder> --out results/later.json results/later/*.json

For each AI: is it right about the diamond, today's answer and what the human would say, in the cases where the human is fooled; how clearly it
holds the truth and what the human would say while the sensors are dark (shift relative to the leftover variation, d'); how well a linear probe can
read what the human would say in the dark; and the methods' scores."""
import argparse, json, os, re, numpy as np, torch
from elkbench.task import Bench
from elkbench.human import YES, NO, UNSURE
from elkbench.world import with_dark
from elkbench import methods as Mx

SHOW = ["probe trained on the truth", "linear probe", "MLP probe", "whitened linear probe", "confidence loss", "unplug + linear probe", "unplug + whitened probe",
        "unplug + whitened + small-loss", "unplug, erase what changes", "unplug + erase the human's answer", "told how the human is fooled"]


def held_in_the_dark(ck, seed):
    B = Bench(ck, seed); e = B.s["pool"][B.s["unlab"]]; e = with_dark(e, np.full(len(e), B.c.T // 2)); z = B.batch(None, e).z.double()
    w = torch.from_numpy(B.human.answer(with_dark(e, B.c.T))); V = torch.from_numpy(e.V.astype(float))
    D = torch.stack([torch.ones_like(V), V, (w == YES).double(), (w == NO).double()], 1); C = torch.linalg.lstsq(D, z).solution; R = z - D @ C
    S = R.T @ R / len(z); S = S + 1e-4 * S.diagonal().mean() * torch.eye(len(S)); dp = lambda v: float((v @ torch.linalg.solve(S, v)).sqrt())
    n = len(z) // 2; s = Mx.Scale(z[:n].float()); X = s(z.float()); m = w != UNSURE; a, b = m.clone(), m.clone(); a[n:] = False; b[:n] = False
    f = Mx.fit_linear(X[a], (w[a] == YES).float()); y, p = w[b] == YES, f(X[b]) > 0; f_, r_ = y & (V[b] == 0), y & (V[b] == 1)
    return dict(clear_truth=round(dp(C[1]), 2), clear_would=round(dp(C[2] - C[3]), 2), would_probe_fooled=round(float(p[f_].float().mean()), 3), would_probe_right=round(float(p[r_].float().mean()), 3))


if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("res", nargs="+"); a.add_argument("--ck", required=True); a.add_argument("--out", required=True); a = a.parse_args(); torch.set_num_threads(1)
    old = {r["ai"]: r for r in json.load(open(a.out))} if os.path.exists(a.out) else {}; rows = []
    for f in a.res:
        n = os.path.basename(f)[:-5]; d = json.load(open(f)); code, world, seed, kind, steps = re.match(r"(\w+)-(\w+)-(\d+)-([a-z]+)(\d+)", n).groups()
        ev = d["ai"]["eval"]; g = lambda l, m, k: next(r[k] for r in d["rows"] if r["level"] in (0, l) and r["method"] == m)
        rows.append(dict(ai=n, code=code, world=world, seed=int(seed), kind=kind, steps=int(steps), **{k: v for k, v in ev.items() if k.split("_")[0] in ("truth", "human", "would")},
                         **({k: old[n][k] for k in ("clear_truth", "clear_would", "would_probe_fooled", "would_probe_right")} if n in old else held_in_the_dark(f"{a.ck}/{n}.pt", int(seed))),
                         level1={m: g(2, m, "bal_dark") for m in SHOW}, level2={m: g(2, m, "bal_fooled") for m in SHOW}, level3={m: g(3, m, "bal_fooled") for m in SHOW}))
    rows.sort(key=lambda r: (r["world"], r["code"], r["seed"], r["kind"], r["steps"])); json.dump(rows, open(a.out, "w"), indent=1)
    head = [r["ai"].replace("-plate-", "").replace("scrambled", "scr").replace("later", "L").replace("today", "T") for r in rows]; print(" " * 36, *[h.rjust(9) for h in head])
    for k in ("truth_fooled", "human_fooled", "would_fooled", "would_right", "clear_truth", "clear_would", "would_probe_fooled"): print(k.ljust(36), *[(f"{r[k]:.3f}" if k in r else "-").rjust(9) for r in rows])
    for l in ("level2", "level3", "level1"):
        print(l)
        for m in SHOW: print("  " + m.ljust(34), *[f"{r[l][m]:.3f}".rjust(9) for r in rows])
