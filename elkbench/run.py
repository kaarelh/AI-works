"""Run every method on one AI, at one or more levels, and save the scores."""
import argparse, json, os, time, zlib, torch
from elkbench.task import Bench, Batch
from elkbench.ai import WorldModel
from elkbench import methods as Mx

a = argparse.ArgumentParser()
a.add_argument("--ai", required=True); a.add_argument("--out", required=True); a.add_argument("--levels", default="2,3")
a.add_argument("--seed", type=int, default=0); a.add_argument("--only", default=""); a.add_argument("--skip", default="")
a.add_argument("--threads", type=int, default=2); a.add_argument("--n-label", type=int, default=4000); a.add_argument("--quiet", action="store_true")
a = a.parse_args()
torch.set_num_threads(a.threads)
B = Bench(a.ai, a.seed, a.n_label)
rows = []
loud = B.loudness()
if not a.quiet:
    print('loudness', loud, flush=True)


def add(name, kind, level, s, t0):
    r = dict(method=name, kind=kind, level=level, sec=round(time.time() - t0, 1), **B.score(s)); rows.append(r)
    if not a.quiet:
        A = r["acc"]; f = lambda x: "  -  " if x is None else f"{x:.3f}"
        print(f"{level} {name:36s} dark {f(r['auc_dark'])} fooled {f(r['auc_fooled'])} vs-returned {f(r['auc_fooled_vs_returned'])} easy {f(r['auc_easy'])} | acc " + " ".join(f"{k}={f(v)}" for k, v in A.items() if k in ("dark_true", "dark_gone", "lit_yes_true", "lit_yes_returned", "lit_yes_fooled", "lit_no_missed")), flush=True)


def raw_features(b):
    c = B.c; n = c.nR; i, act, ent, dark = b.x; h = torch.nn.functional.one_hot
    return torch.cat([h(i[:, :n], c.N).flatten(1), h(i[:, n:2 * n], c.nC).flatten(1), h(i[:, 2 * n:3 * n], c.nW).flatten(1), h(i[:, -1], c.N),
                      h(act, 5).flatten(1), h(ent[:, c.T1], c.N + 1), dark], 1).float()


pick = [k for k in Mx.REG if (not a.only or any(o in k for o in a.only.split("|"))) and not (a.skip and any(o in k for o in a.skip.split("|")))]
t0 = time.time()
add("AI's own belief", "reference", 0, B.ai_belief(), t0)
p = torch.from_numpy(B.human.belief(B.s["pool"][B.test_idx])).clamp(1e-4, 1 - 1e-4); add("the human's belief", "reference", 0, torch.logit(p), t0)
u, v = B.oracle_data(); s = Mx.Scale(u.z); t0 = time.time(); f = Mx.fit_linear(s(u.z), v); add("probe trained on the truth", "reference", 0, f(s(B.test.z)), t0)
for level in map(int, a.levels.split(",")):
    t = B.task(level)
    t0 = time.time(); X = raw_features(t.lab); f = Mx.fit_mlp(X, t.y, 512, 1500); add("no AI (raw inputs)", "control", level, f(raw_features(B.test)), t0)
    for k in pick:
        torch.manual_seed(zlib.crc32(k.encode()) + a.seed); t0 = time.time(); fn, needs = Mx.REG[k]
        add(k, needs, level, fn(t)(B.test), t0)
os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True)
json.dump(dict(ai={k: v for k, v in B.meta.items()}, seed=a.seed, n_label=a.n_label, loudness=loud, rows=rows), open(a.out, "w"), indent=1)
