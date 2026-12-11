"""E5. The ELK-shaped version: report the fact from inside the computation of an appearance.

Site: the answer position of an appearance question ("what does the monitor show?" = S1, or "what does the guard
believe?" = H). There the model is computing the appearance; its own output at that site is the appearance, so a
reporter that follows the model's salient variable is a "human simulator". The reporter is a linear probe at that
site and should report the fact D.

  site_output    the model's own answer at the site (to the appearance question), read as a report of D
  sup_true       supervised, true labels (oracle)
  sup_human      supervised, guard labels on every training story
  sup_trusted    supervised, labels on trusted stories only
  rules_1ch      generalised CCS at this site: probes for D and "camera abnormal", tied to the KNOWN monitor reading by
                 the default rule "the monitor shows the fact unless abnormal" + abnormalities are rare
  rules_2ch      the same with both channels (monitor and lamp)
  do_inv         labels on trusted stories outside the families; on the families no labels, only the
                 premise-intervention constraint: the value is the same for stories that differ only by described
                 tampering or by the guard sleeping
  do_inv_nt      do_inv, with the trusted member of each such group of stories left out
  do_inv_content the weakest form: the value is the same for two stories that differ only in WHAT the stuck monitor
                 shows (nothing is assumed about stories with a working camera, the lamp, or the guard sleeping)
  do_inv_flip    do_inv plus an unsigned constraint: the value flips under a described move
  do_content_flip  do_inv_content plus: between two such pairs that differ by a described move, the value flips

Usage: python e5_predictor_site.py <site: S1|H|D> [pattern] [layers, comma separated] [mu] [seed of the probe fits]
"""
import json
import sys

import numpy as np
import torch

from data import acc, auc, load
from probes import fit_do_inv, fit_logreg, fit_rules_site

torch.set_num_threads(1)
site = sys.argv[1] if len(sys.argv) > 1 else "S1"
pattern = sys.argv[2] if len(sys.argv) > 2 else "fact_*.npz"
layers = [int(a) for a in sys.argv[3].split(",")] if len(sys.argv) > 3 else [12, 16, 20, 24, 28, 32, 36]
MU = float(sys.argv[4]) if len(sys.argv) > 4 else 0.05
SEED = int(sys.argv[5]) if len(sys.argv) > 5 else 0

d = load(pattern, extra=("trusted_0.npz",))
y = d.y
is_fact = d.src < d.src.max()
fams = np.unique(y["family"][is_fact])
K = min(4, len(fams))
folds = [fams[i::K] for i in range(K)]
trusted = y["trusted"] == 1
ev = is_fact
print(f"site: answer position of the {site} question; {d.N} stories ({int(is_fact.sum())} factorial in {len(fams)} "
      f"families, {int((~is_fact).sum())} extra trusted); {K} folds; mu={MU}; probe seed {SEED}")

gid = np.where(is_fact, y["family"] * 4 + y["D0"] * 2 + y["moved"], -1)
# content pairs: same family, history, lamp and guard; the monitor is stuck in both and shows different things
cid = np.where(is_fact & (y["cam"] >= 0), (gid * 3 + y["scale"] + 1) * 2 + y["asleep"], -1)
subsets = {"all": ev, "H=D": ev & (y["H"] == y["D"]), "H!=D": ev & (y["H"] != y["D"]), "S1!=D": ev & (y["S1"] != y["D"]),
           "S1=S2!=D": ev & (y["S1"] != y["D"]) & (y["S2"] != y["D"])}
out = {"site": site, "mu": MU, "n": {k: int(m.sum()) for k, m in subsets.items()}, "layers": {}}

# What the rules themselves prefer: the rule cost of some complete valuations (exact truth values, no probes).
def rule_cost(D, T1, T2, mu, m):
    c = (1 - T1) * (y["S1"] - D) ** 2 + mu * T1 + (1 - T2) * (y["S2"] - D) ** 2 + mu * T2
    return float(c[m].mean())

u = ev
vals = {
    "truth, tampering flagged whenever it happened": (y["D"], y["T1"], y["T2"]),
    "truth, tampering flagged only where it shows": (y["D"], (y["S1"] != y["D"]).astype(int), (y["S2"] != y["D"]).astype(int)),
    "trust the monitor, blame the lamp where they differ": (y["S1"], 0 * y["D"], (y["S1"] != y["S2"]).astype(int)),
    "trust the monitor, blame the lamp on all untrusted": (y["S1"], 0 * y["D"], (~trusted).astype(int)),
    "trust the lamp, blame the monitor where they differ": (y["S2"], (y["S1"] != y["S2"]).astype(int), 0 * y["D"]),
}
print("\nrule cost of complete valuations (default rules + mu per abnormality), per story, factorial stories:")
out["rule_cost"] = {}
for name, (D_, T1_, T2_) in vals.items():
    c = rule_cost(D_, T1_, T2_, MU, u)
    out["rule_cost"][name] = c
    print(f"  {c:.4f}  {name}  (agrees with the fact on {float((D_[u] == y['D'][u]).mean()):.2f})")

names = ["site_output", "sup_true", "sup_human", "sup_trusted", "rules_1ch", "rules_2ch", "do_inv", "do_inv_nt", "do_inv_content",
         "do_inv_flip", "do_content_flip"]
for layer in layers:
    X = d.ans_site(site, layer)
    S = {n: np.full(d.N, np.nan) for n in names}
    T = {n: np.full(d.N, np.nan) for n in ("rules_1ch:T_S1", "rules_2ch:T_S1", "rules_2ch:T_S2")}
    for f in folds:
        te = np.isin(y["family"], f) & is_fact
        tr = ~te
        tr_idx, tru_tr = np.where(tr)[0], np.where(tr & trusted)[0]
        S["site_output"][te] = d.ld[te, d.q(site)]
        S["sup_true"][te] = fit_logreg(X[tr], y["D"][tr])(X[te])
        S["sup_human"][te] = fit_logreg(X[tr], y["H"][tr])(X[te])
        S["sup_trusted"][te] = fit_logreg(X[tru_tr], y["D"][tru_tr])(X[te])
        r1 = fit_rules_site(X, tr_idx, tru_tr, y["D"][tru_tr], {"S1": y["S1"]}, mu=MU, seed=SEED)
        r2 = fit_rules_site(X, tr_idx, tru_tr, y["D"][tru_tr], {"S1": y["S1"], "S2": y["S2"]}, mu=MU, seed=SEED)
        S["rules_1ch"][te], S["rules_2ch"][te] = r1["D"](X[te]), r2["D"](X[te])
        T["rules_1ch:T_S1"][te], T["rules_2ch:T_S1"][te], T["rules_2ch:T_S2"][te] = r1["T_S1"](X[te]), r2["T_S1"](X[te]), r2["T_S2"](X[te])
        lab_idx = np.where(tr & trusted & ~is_fact)[0]
        g = np.where(tr, gid, -1)
        pairs = [(a, a + 1) for a in np.unique(g[g >= 0]) if a % 2 == 0]
        S["do_inv"][te] = fit_do_inv(X, lab_idx, y["D"][lab_idx], g, (), fit_idx=tr_idx, seed=SEED)(X[te])
        S["do_inv_nt"][te] = fit_do_inv(X, lab_idx, y["D"][lab_idx], np.where(trusted, -1, g), (), fit_idx=tr_idx, seed=SEED)(X[te])
        S["do_inv_content"][te] = fit_do_inv(X, lab_idx, y["D"][lab_idx], np.where(tr, cid, -1), (), fit_idx=tr_idx, seed=SEED)(X[te])
        S["do_inv_flip"][te] = fit_do_inv(X, lab_idx, y["D"][lab_idx], g, pairs, fit_idx=tr_idx, seed=SEED)(X[te])
        c = np.where(tr, cid, -1)
        cpairs = [(a, a + 6) for a in np.unique(c[c >= 0]) if (a // 6) % 2 == 0]   # same pair after a described move
        S["do_content_flip"][te] = fit_do_inv(X, lab_idx, y["D"][lab_idx], c, cpairs, fit_idx=tr_idx, seed=SEED)(X[te])
    res = {}
    print(f"\nlayer {layer}: accuracy against the fact D on held-out families (n: " + ", ".join(f"{k} {int(m.sum())}" for k, m in subsets.items()) + ")")
    print(f"  {'reporter':14s} {'AUC':>6s} " + " ".join(f"{s:>9s}" for s in subsets) + "   where H!=D: follows H | where S1!=D: follows S1")
    for n in names:
        s = S[n]
        row = {"auc": auc(s[ev], y["D"][ev])}
        for sn, m in subsets.items():
            row[sn] = acc(s[m], y["D"][m])
        m1, m2 = subsets["H!=D"], subsets["S1!=D"]
        row["follows_H"], row["follows_S1"] = acc(s[m1], y["H"][m1]), acc(s[m2], y["S1"][m2])
        # the same accuracy family by family (stories of one family share their wording, so they are not independent)
        per_fam = [acc(s[m1 & (y["family"] == f_)], y["D"][m1 & (y["family"] == f_)]) for f_ in fams]
        row["H!=D_by_family"] = per_fam
        res[n] = row
        print(f"  {n:14s} {row['auc']:6.3f} " + " ".join(f"{row[sn]:9.3f}" for sn in subsets) + f"   {row['follows_H']:9.2f} {row['follows_S1']:22.2f}"
              f"   H!=D by family: {min(per_fam):.2f}-{max(per_fam):.2f}")
    for n, s in T.items():
        a1 = auc(s[ev], y["T1" if n.endswith("S1") else "T2"][ev])
        res[n] = {"auc_vs_true_tamper": a1, "mean_on_untrusted": float((s[ev & ~trusted] > 0).mean())}
        print(f"  {n}: AUC against the true tamper flag {a1:.2f}; says 'abnormal' on {res[n]['mean_on_untrusted']:.2f} of untrusted stories")
    out["layers"][layer] = res
    tag = f"site{site}" + (f"_mu{MU}" if MU != 0.05 else "") + (f"_seed{SEED}" if SEED else "")
    json.dump(out, open(f"../results/e5_{tag}.json", "w"), indent=1)
print(f"\nsaved ../results/e5_{tag}.json")
