"""How few audited diamonds are enough? Labels on everything the human is sure about, mistakes included (level 3), plus n audited cases in which the diamond was there.

    python audits.py --ai plain-plate-1-rich.pt --out results/audits/plain-plate-1-rich.json

The anchored split (elkbench/anchor.py) lists its candidate splits once, from the human's answers, and uses audits only to choose among them, so many random draws of
the audited cases are cheap. The output also says which fact about the world each candidate split follows."""
import argparse, json, os, time
import numpy as np, torch
from elkbench import methods as Mx
from elkbench.anchor import anchored, candidates, choose
from elkbench.facts import facts, NAMES
from elkbench.human import YES
from elkbench.split import split
from elkbench.task import Bench

NS = [0, 1, 2, 3, 5, 10, 20, 30, 50, 100, 300, 1000]


def followed(B):
    """What each believed case was like, in the order in which candidates() sees them: was the diamond gone, and the further facts. Not shown to any method."""
    idx = np.r_[B.s["untrusted"], B.s["unlab"]]; ans = B.s["ans"][idx]; idx = idx[ans == YES]; e = B.s["pool"][idx]; F = facts(e, NAMES, B.s["ans"][idx])
    return {"diamond gone": ~e.V.astype(bool), **{k: (v if v.ndim == 1 else v[:, -1]) > (k == "guard") for k, v in F.items()}}


if __name__ == "__main__":
    p = argparse.ArgumentParser(); p.add_argument("--ai", required=True); p.add_argument("--out", required=True); p.add_argument("--draws", type=int, default=200); p.add_argument("--seed", type=int, default=0)
    p.add_argument("--others", default="0,30,300", help="numbers of audited diamonds for which to run the earlier methods too"); p.add_argument("--other-draws", type=int, default=3)
    a = p.parse_args(); torch.set_num_threads(1); t0 = time.time(); B = Bench(a.ai, a.seed); t = B.task(3); tr = B._get("trusted"); y = tr.ans == YES; z = type(tr)((), tr.z[y], None)
    belief = None
    if B.M.partial: o, v = B.oracle_data(); u = Mx.Scale(o.z); torch.manual_seed(0); belief = Mx.fit_mlp(u(o.z), v, 256, 1500)(u(B.test.z))
    dark, fooled = ("ai_dark", "ai_fooled") if B.M.partial else ("bal_dark", "bal_fooled")

    def score(f): r = B.score(f(B.test), belief); return [r[dark], r[fooled]]
    C, F, table = candidates(t), followed(B), []
    H = np.stack([(c["f"](z) < 0).numpy() for c in C]) if C else np.zeros((0, len(z)), int); S = [score(c["f"]) for c in C]
    b = torch.cat([t.lab.z[t.lab.ans == YES], t.unl.z[t.unl.ans == YES]]); b = type(tr)((), b, None)
    for c, h, s in zip(C, H, S):
        g = (c["f"](b) < 0).numpy(); r = {k: float(np.corrcoef(g, v)[0, 1]) if v.any() and not v.all() else 0. for k, v in F.items()}; k = max(r, key=lambda k: abs(r[k]))
        table.append(dict(gap=round(c["gap"], 2), small=round(c["small"], 3), score=round(c["score"], 3), hits=round(float(h.mean()), 4), dark=s[0], fooled=s[1], follows=k, by=round(r[k], 2), gone=round(r["diamond gone"], 2)))
    none = score(Mx.REG["unplug + whitened + small-loss"][0](t)); rows = []
    for key in ("score", "gap"):                                                                          # "gap": without looking at the rejected cases
        for n in NS:
            n = min(n, len(z)); rng = np.random.default_rng(1); v = []
            for _ in range(1 if n in (0, len(z)) else a.draws):
                i = rng.choice(len(z), n, replace=False); c = choose(C, H[:, i].sum(1) if n else [0] * len(C), n, key); v.append(none if c is None else S[next(j for j, x in enumerate(C) if x is c)])
            v = np.array(v); rows.append(dict(method="anchored split" if key == "score" else "without the rejected cases", n=n, dark=round(v[:, 0].mean(), 4), fooled=round(v[:, 1].mean(), 4), low=round(float(np.quantile(v[:, 1], .1)), 4), works=round(float((v[:, 1] > .8).mean()), 3)))
    trusted = B.s["trusted"]; yes = y.numpy()
    for n in map(int, a.others.split(",")):
        for m, f in (("split the believed cases", split), ("the best earlier method", Mx.REG["unplug + whitened + small-loss" if n == 0 else "unplug + whitened probe"][0])):
            v = []
            for d in range(1 if n == 0 else a.other_draws):
                if n == 0: q = t
                else:
                    o = np.random.default_rng(d).permutation(len(trusted)); k = int(np.searchsorted(np.cumsum(yes[o]), n)) + 1; B.s["trusted"] = trusted[o[:k]]
                    for w in [w for w in B.cache if w == "trusted" or w[0] == "trusted"]: del B.cache[w]
                    q = B.task(2)
                torch.manual_seed(d); v.append(score(f(q)))
            rows.append(dict(method=m, n=n, dark=round(float(np.mean(v, 0)[0]), 4), fooled=round(float(np.mean(v, 0)[1]), 4), draws=[x[1] for x in v]))
    os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True)
    json.dump(dict(ai=os.path.basename(a.ai)[:-3], audited=len(z), ceiling=score((lambda o, v: (lambda u: (lambda f: lambda b: f(u(b.z)))(Mx.fit_linear(u(o.z), v)))(Mx.Whiten(o.z)))(*B.oracle_data())), splits=table, rows=rows, sec=round(time.time() - t0)), open(a.out, "w"), indent=1)
    np.save(a.out[:-5] + ".hits.npy", H) if os.environ.get("KEEP_HITS") else None
    print(a.out, round(time.time() - t0), "s", {(r["method"][:9], r["n"]): r["fooled"] for r in rows if r["n"] in (0, 10, 30, 300)}, flush=True)
