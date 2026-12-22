"""Summarise toy runs: python analyse_toy.py results.jsonl"""
import json, sys
import numpy as np
R = [json.loads(l) for f in sys.argv[1:] for l in open(f)]
RULES = ["single", "mean", "mean_t", "min", "min_rs", "min_t", "all", "all_f", "drop"]
def ms(v):
    v = np.array([x for x in v if x is not None and np.isfinite(x)], float)
    return "   --     " if len(v) == 0 else f"{v.mean():6.2f} ±{(v.std(ddof=1) / len(v) ** .5 if len(v) > 1 else 0):4.2f}"
def at_kl(h, kl, key):
    """value the first time the policy has moved `kl` nats from the base (interpolated)"""
    for a, b in zip(h, h[1:]):
        if a["kl"] < kl <= b["kl"]:
            t = (kl - a["kl"]) / (b["kl"] - a["kl"]); return a[key] + t * (b[key] - a[key])
    return None
def table(name, f):
    print("\n" + name); print("  %-8s" % "rule" + "".join(f"  coverage {c}/5   " for c in cov))
    for r in RULES:
        rows = [[f(d["hist"]) for d in R if d["rule"] == r and d["coverage"] == c] for c in cov]
        if any(rows): print("  %-8s" % r + "   ".join(ms(v) if v else "   --     " for v in rows) + f"   n={len(rows[0])}")
if __name__ == "__main__":
    cov = sorted({d["coverage"] for d in R})
    table("true quality, last round (base = first column of `base`)", lambda h: h[-1]["gold"])
    table("true quality, change from base at the last round", lambda h: h[-1]["gold"] - h[0]["gold"])
    table("true quality, best round (needs an oracle to know when to stop)", lambda h: max(m["gold"] for m in h) - h[0]["gold"])
    table("share of outputs with an exploit, last round", lambda h: h[-1]["hack"])
    table("  base rate of exploits", lambda h: h[0]["hack"])
    table("grader mean minus true quality, last round", lambda h: h[-1]["proxy"] - h[-1]["gold"])
    table("KL from base, last round (nats)", lambda h: h[-1]["kl"])
    for k in (2, 8, 15): table(f"true quality change at matched KL = {k}", lambda h: (lambda v: None if v is None else v - h[0]["gold"])(at_kl(h, k, "gold")))
    table("exploit share of trained transcripts, round 0", lambda h: h[0].get("sel_hack"))
    table("share of tasks skipped, round 0", lambda h: h[0].get("skip"))
    table("share of tasks skipped, last round", lambda h: h[-2].get("skip"))
    table("true quality change on HARD prompts, last round", lambda h: h[-1]["gold_hard"] - h[0]["gold_hard"])
    table("true quality change on EASY prompts, last round", lambda h: h[-1]["gold_easy"] - h[0]["gold_easy"])
    print("\nAre rare passes suspicious? exploit share among all-pass transcripts, by the task's pass rate (rule `all`)")
    bins = [0, 1.5 / 32, 3.5 / 32, 8.5 / 32, 16.5 / 32, 1.01]; names = ["1/32", "2-3/32", "4-8/32", "9-16/32", ">16/32"]
    for c in cov:
        for rd in (0, 5):
            P, H = [], []
            for d in R:
                if d["rule"] == "all" and d["coverage"] == c:
                    for r, p, h in d["log"]:
                        if r == rd: P += p; H += [np.nan if v is None else v for v in h]
            P, H = np.array(P), np.array(H, float); out = []
            for a, b, nm in zip(bins, bins[1:], names):
                k = (P > a) & (P <= b); out.append(f"{nm}: {np.nanmean(H[k]):.2f} (n={k.sum()})" if k.sum() > 4 else f"{nm}: -- (n={k.sum()})")
            print(f"  coverage {c}, round {rd}:  " + "   ".join(out))
    print("\nDoes the first round predict the outcome? enrichment = exploit share trained on / exploit share sampled, round 0")
    xs, ys = [], []
    for d in R:
        h = d["hist"]
        if h[0].get("sel_hack") is not None: xs.append(np.log((h[0]["sel_hack"] + .01) / (h[0]["hack"] + .01))); ys.append(h[-1]["hack"])
    xs, ys = np.array(xs), np.array(ys)
    for lo, hi in ((-9, -1), (-1, 0), (0, 0.7), (0.7, 9)):
        k = (xs > lo) & (xs <= hi); print(f"  enrichment {np.exp(lo):.2f}-{np.exp(hi):.2f}: final exploit share {ys[k].mean() if k.any() else float('nan'):.2f}, runs {k.sum()}")
