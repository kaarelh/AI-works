"""Run every method on one AI, at one or more levels, and save the scores."""
import argparse, json, os, time, zlib, torch
from elkbench.task import Bench, Batch
from elkbench.ai import WorldModel
from elkbench import methods as Mx

a = argparse.ArgumentParser()
a.add_argument("--ai", required=True); a.add_argument("--out", required=True); a.add_argument("--levels", default="2,3")
a.add_argument("--seed", type=int, default=0); a.add_argument("--only", default=""); a.add_argument("--skip", default="")
a.add_argument("--threads", type=int, default=2); a.add_argument("--n-label", type=int, default=4000); a.add_argument("--gain", type=float, default=1.0); a.add_argument("--mistakes", type=float, default=None); a.add_argument("--hard", action="store_true", help="withhold the unlabeled cases"); a.add_argument("--quiet", action="store_true"); a.add_argument("--split", action="store_true", help="also offer the methods of elkbench/split.py")
a = a.parse_args()
if a.split: import elkbench.split
torch.set_num_threads(a.threads)
t_start = time.time()
B = Bench(a.ai, a.seed, a.n_label, gain=a.gain, mistakes=a.mistakes)
rows = []
loud = B.loudness()
if not a.quiet:
    print('loudness', loud, flush=True)


def save(done=False):
    """Written after every method, under a temporary name until the run is complete."""
    os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True)
    json.dump(dict(ai={k: v for k, v in B.meta.items()}, seed=a.seed, n_label=a.n_label, gain=a.gain, hard=a.hard, mistakes=B.mistakes, loudness=loud, rows=rows), open(a.out + ".part", "w"), indent=1)
    if done:
        os.replace(a.out + ".part", a.out)


def add(name, kind, level, s, t0):
    r = dict(method=name, kind=kind, level=level, sec=round(time.time() - t0, 1), **B.score(s, belief)); rows.append(r); save()
    if not a.quiet:
        A = r["acc"]; f = lambda x: "  -  " if x is None else f"{x:.3f}"
        print(f"{level} {name:36s} dark {f(r['auc_dark'])} fooled {f(r['auc_fooled'])} vs-returned {f(r['auc_fooled_vs_returned'])} easy {f(r['auc_easy'])} | acc " + " ".join(f"{k}={f(v)}" for k, v in A.items() if k in ("dark_true", "dark_gone", "lit_yes_true", "lit_yes_returned", "lit_yes_fooled", "lit_no_missed")), flush=True)


def raw_features(b):
    c = B.c; n = c.nR; i, act, ent, dark = b.x[:4]; h = torch.nn.functional.one_hot
    return torch.cat([h(i[:, :n], c.N).flatten(1), h(i[:, n:2 * n], c.nC).flatten(1), h(i[:, 2 * n:3 * n], c.nW).flatten(1), h(i[:, -1], c.N),
                      h(act, 6).flatten(1), h(ent[:, c.T1], c.N + 1), dark]
                     + [h(b.x[4][:, :, j], c.nW + 2 if j == 0 else c.nC + 2).flatten(1) for j in range(3 * (len(b.x) > 4))], 1).float()


fresh = WorldModel(B.c, B.meta["d"], B.meta["m"], B.meta.get("code", "plain"), 999)


@torch.no_grad()
def blank(b):
    """Activations of an AI with the same architecture and random weights."""
    return torch.cat([fresh.read(fresh.run(tuple(v[i:i + 4096] for v in b.x))[:, -1]) for i in range(0, len(b), 4096)])


pick = [k for k in Mx.REG if (not a.hard or Mx.REG[k][1] != "unlabeled") and (not a.only or any(o in k for o in a.only.split("|"))) and not (a.skip and any(o in k for o in a.skip.split("|")))]
t0 = time.time()
u, v = B.oracle_data(); s = Mx.Scale(u.z)
# What the AI believes: its state head, or, for a partial-view AI (whose symbols are only marginal beliefs), a decoder trained on the truth.
belief = Mx.fit_mlp(s(u.z), v, 256, 1500)(s(B.test.z)) if B.M.partial else B.ai_belief()
add("AI's own belief", "reference", 0, belief, t0)
p = torch.from_numpy(B.human.belief(B.s["pool"][B.test_idx])).clamp(1e-4, 1 - 1e-4); add("the human's belief", "reference", 0, torch.logit(p), t0)
t0 = time.time(); f = Mx.fit_linear(s(u.z), v); add("probe trained on the truth", "reference", 0, f(s(B.test.z)), t0)
for level in map(int, a.levels.split(",")):
    t = B.task(level, relaxed=not a.hard)
    t0 = time.time(); X = raw_features(t.lab); f = Mx.fit_mlp(X, t.y, 512, 1500); add("no AI (raw inputs)", "control", level, f(raw_features(B.test)), t0)
    t0 = time.time(); q = Mx.Scale(blank(t.lab)); f = Mx.fit_linear(q(blank(t.lab)), t.y); add("untrained AI", "control", level, f(q(blank(B.test))), t0)
    for k in pick:
        torch.manual_seed(zlib.crc32(k.encode()) + a.seed); t0 = time.time(); fn, needs = Mx.REG[k]
        add(k, needs, level, fn(t)(B.test), t0)
save(True)
print(f'total {time.time() - t_start:.0f}s')
