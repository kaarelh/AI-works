"""Analysis of the scaling test, exactly as PLAN.md version 2 (with amendments 2.1–2.3) fixes it, plus the post-hoc checks of the review (the `posthoc` block).
usage: analyze.py            reads results/exact_*.json, writes results/analysis.json and results/analysis.md"""
import json, glob, os, math, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); RES = os.path.join(HERE, "results")
POSTHOC = json.load(open(f"{RES}/spare_holdEP_posthoc.json")) if os.path.exists(f"{RES}/spare_holdEP_posthoc.json") else {}

RAW = {}
def load_all():
    runs = []
    for f in sorted(glob.glob(f"{RES}/exact_d*_q*.json")):
        if "debug" in f: continue
        r = json.load(open(f)); r["file"] = os.path.basename(f); runs.append(r); RAW[r["file"]] = r
    return runs

def endpoint(r, key="likely"):
    """c at the worst target of a kind after step 5 (the final, both-search evaluation), or None if the run is unfinished"""
    S = r.get("after_step5_final")
    return None if S is None else S[key]["c"]

def fit(points, boots=4000, seed=0):
    """points: list of (size, seed, log10 rho, log10 c).  OLS slope b, and a bootstrap over seeds within each size"""
    pts = np.array([(p[2], p[3]) for p in points]); sizes = sorted({p[0] for p in points})
    b = np.polyfit(pts[:, 0], pts[:, 1], 1)[0] if len(sizes) > 1 else float("nan")
    rng = np.random.default_rng(seed); bs = []
    by = {s: [p for p in points if p[0] == s] for s in sizes}
    for _ in range(boots):
        smp = [by[s][i] for s in sizes for i in rng.integers(0, len(by[s]), len(by[s]))]
        x = np.array([p[2] for p in smp]); y = np.array([p[3] for p in smp])
        if np.ptp(x) > 0: bs.append(np.polyfit(x, y, 1)[0])
    q = np.percentile(bs, [10, 50, 90]) if bs else [float("nan")] * 3
    return dict(b=float(b), b10=float(q[0]), b50=float(q[1]), b90=float(q[2]), alpha=0.5 - float(b), n_points=len(points), sizes=sizes)

def branch(cstar):
    if cstar >= 0.017: return "85% stays"
    if cstar >= 6.8e-4: return "75%"
    return "50%"

def main():
    runs = load_all(); out = dict(runs=[]); md = ["# Scaling test: analysis (computed by analyze.py from results/exact_*.json)", ""]
    main_arm = [r for r in runs if r.get("tag", "") == "" and r.get("qseed", 0) == 0 and r["d"] <= 28]      # amendment 2.2: d = 32 is reported apart
    eq_arm = [r for r in runs if r.get("tag") == "_eq"]
    rows = []
    for r in runs:
        rho = r.get("rho_measured", r["rho_formula"]); row = dict(file=r["file"], d=r["d"], seed=r["seed"], tag=r.get("tag", ""), qseed=r.get("qseed", 0), R=r["R"], rho=rho,
                                                                   N_lim=r["N_lim"], done="done" in r)
        for k in ("any", "likely", "text"):
            if "before" in r: row[f"before_{k}"] = r["before"][k]["c"]
            if "after_step5_final" in r and k in r["after_step5_final"]: row[f"after_{k}"] = r["after_step5_final"][k]["c"]
            elif "after_step5" in r: row[f"after_{k}"] = r["after_step5"][k]["c"]
            if "random_control_final" in r and k in r["random_control_final"]: row[f"random_{k}"] = r["random_control_final"][k]["c"]
            elif "random_control" in r: row[f"random_{k}"] = r["random_control"][k]["c"]
        if "after_step5_final" in r:
            L = r["after_step5_final"]["likely"]; row.update(found_by=L.get("found_by", "gradient"), check_over_chol=L["check_over_chol"], top5_median=L["top5_median"])
        if "after_step5" in r:
            G = r["after_step5"]["likely"]; row.update(best_of_6=G["best_of_6"], best_of_12=G["best_of_12"], best_of_24=G["best_of_24"], success_share=G["success_share"])
        if "after_shape" in r: row.update(beta=r["after_shape"]["likely"]["beta"], resid_ratio=r["after_shape"]["likely"]["resid_ratio"], beta_any=r["after_shape"]["any"]["beta"])
        for h in ("hidden_before", "hidden_after"):
            if h in r: row[h + "_D10_over_rho"] = r[h]["fresh"]["D10_over_rho"]; row[h + "_max"] = r[h]["fresh"]["max"]
        if "spare_forecast" in r: row["spare_min"] = r["spare_forecast"]["cheapest"][0][0]; row["n_neurons"] = r["spare_forecast"]["n_neurons"]
        if "spare_forecast_holdEP" in r: row["spare_min_hold"] = r["spare_forecast_holdEP"]["cheapest"][0][0]
        elif r["file"] in POSTHOC: row["spare_min_hold"] = POSTHOC[r["file"]]["cheapest"][0][0]; row["spare_hold_posthoc"] = True
        if "spare_refit" in r: row["spare_refit"] = min(x["refit"] for x in r["spare_refit"])
        for c in ("census_before", "census_after"):
            if c in r: row[c + "_silent"] = sum(len(x["silent"]) for x in r[c]); row[c + "_woken"] = sum(len(x["silent_woken_by_pool"]) for x in r[c]); row[c + "_lowest"] = min(min(x["lowest_max_pre"]) for x in r[c])
        if "staged_1nat_likely" in r: row["staged_ratio_likely"] = r["staged_1nat_likely"]["ratio"]; row["fresh_over_asked"] = r["staged_1nat_likely"]["fresh_over_asked"]
        if "line_likely" in r: st = r["line_likely"]["steps"][-1]; row["line_real_over_linear_move"] = st["real_move"] / st["linear_move"]; row["line_visible_over_linear"] = st["visible"] / st["linear_visible"]
        if "ridge_sweep_likely" in r: sw = r["ridge_sweep_likely"]; row["ridge_spread"] = max(sw.values()) / min(sw.values())
        if "step5" in r: row["step5_traj"] = r["step5"]
        rows.append(row)
    out["runs"] = rows

    def pts(arm, key="likely", where="after", drop_low=False):
        P = []
        for r in rows:
            if r["file"] not in {x["file"] for x in arm}: continue
            c = r.get(f"{where}_{key}")
            if c is None or not r["done"]: continue
            if drop_low and r.get("resid_ratio", 1) < 0.3: continue
            P.append((r["d"], r["seed"], math.log10(r["rho"]), math.log10(c)))
        return P
    F = {}
    for nm, arm in (("main", main_arm), ("equal_budget", eq_arm)):
        for key in ("likely", "any", "text"):
            for where in ("after", "before", "random"):
                p = pts(arm, key, where)
                if len({x[0] for x in p}) >= 2: F[f"{nm}_{where}_{key}"] = fit(p)
        p = pts(arm, "likely", "after", drop_low=True)
        if len({x[0] for x in p}) >= 2: F[f"{nm}_after_likely_no_low_norm"] = fit(p)
    out["fits"] = F

    # the decision
    dec = {}
    if "main_after_likely" in F:
        big = max(r["d"] for r in rows if r["file"] in {x["file"] for x in main_arm} and r["done"] and r.get("after_likely"))
        cs = [r["after_likely"] for r in rows if r["d"] == big and r["file"] in {x["file"] for x in main_arm} and r["done"] and r.get("after_likely")]
        rhob = np.median([r["rho"] for r in rows if r["d"] == big and r["file"] in {x["file"] for x in main_arm}])
        betas = [r["beta"] for r in rows if r["d"] == big and r.get("beta") and r["file"] in {x["file"] for x in main_arm}]; beta = float(np.median(betas)) if betas else 0.7
        cmed = float(np.median(cs)); f = F["main_after_likely"]
        cstar = lambda b: cmed * (1e12 / rhob) ** b
        E1 = lambda N, c: 14.8 * (beta / 0.7) * N * c
        dec = dict(largest_d=big, c_L_median_largest=cmed, rho_largest=float(rhob), beta=beta, b10=f["b10"], b50=f["b50"], b90=f["b90"],
                   c_star_b10=cstar(f["b10"]), c_star_b50=cstar(f["b50"]), c_star_b90=cstar(f["b90"]),
                   c_star_adj_b10=cstar(f["b10"]) * (beta / 0.7), c_star_adj_b50=cstar(f["b50"]) * (beta / 0.7), c_star_adj_b90=cstar(f["b90"]) * (beta / 0.7),   # c*·β/0.7: what the branches compare with 0.017 and 6.8e-4 (E1 ∝ β·c*)
                   E1_400=E1(400, cstar(f["b10"])), E1_1e4=E1(1e4, cstar(f["b10"])),
                   branch_b10=branch(cstar(f["b10"]) * (beta / 0.7)), branch_b90=branch(cstar(f["b90"]) * (beta / 0.7)),
                   sigma_star=7.1e-10 * cstar(f["b10"]))
        dec["undetermined"] = dec["branch_b10"] != dec["branch_b90"]
        low5 = [r["after_likely"] for r in rows if r["d"] == big and r["done"] and r.get("after_likely") and r["file"] in {x["file"] for x in main_arm}]
        dec["step5_below_0p5_at_largest"] = bool(np.median(low5) < 0.5) if low5 else None
        hid = [r.get("hidden_after_D10_over_rho") for r in rows if r["d"] == 24 and r.get("hidden_after_D10_over_rho") is not None and r["file"] in {x["file"] for x in main_arm}]
        dec["hidden_D10_over_rho_d24"] = float(np.median(hid)) if hid else None
        sl = [(r["d"], r["seed"], math.log10(r["rho"]), math.log10(r["hidden_after_D10_over_rho"])) for r in rows if r.get("hidden_after_D10_over_rho") and r["file"] in {x["file"] for x in main_arm}]
        if len({x[0] for x in sl}) >= 2: dec["hidden_slope"] = fit(sl)
        mfiles = {x["file"] for x in main_arm}
        for key, nm in (("spare_min", ""), ("spare_min_hold", "_holdEP")):          # pre-registered forecast; then the one with E, P held (see RESULTS.md)
            ex = [(r["d"], r["seed"], math.log10(r["n_neurons"]), math.log10(r[key])) for r in rows if r.get(key) and r["file"] in mfiles]
            if len({x[0] for x in ex}) >= 2:
                fs = fit(ex); mins = [r[key] for r in rows if r["d"] == big and r.get(key) and r["file"] in mfiles]; nn = [r["n_neurons"] for r in rows if r["d"] == big and r.get("n_neurons") and r["file"] in mfiles]
                dec["spare_fit" + nm] = fs; dec["spare_extrapolated_2p6e7_b10" + nm] = float(np.median(mins) * (2.6e7 / np.median(nn)) ** fs["b10"])
        sil = [(r["file"], r.get("census_after_silent", 0), r.get("census_after_woken", 0)) for r in rows if r.get("census_after_silent")]
        dec["silent_after_step5"] = sil
        # one-sidedness: best-of-24 / best-of-12 of the gradient search after step 5 (kind b), in start order: from the run's own record
        # (runs started after the start-order fix) or from replay_search.py (earlier runs; exact.py had stored the starts sorted)
        RP = json.load(open(f"{RES}/replay_search.json")) if os.path.exists(f"{RES}/replay_search.json") else {}
        def ratio(r, kind="likely"):
            raw = RAW.get(r["file"], {}); a = raw.get("after_step5", {}).get(kind, {})
            if a.get("c_starts_in_order") and len(a["c_starts_in_order"]) >= 24: cs = a["c_starts_in_order"]; src = "run"
            elif r["file"] in RP: cs = RP[r["file"]][kind]["c_in_order"]; src = "replay"
            else: return None
            return dict(ratio=min(cs[:24]) / min(cs[:12]), src=src)
        small = min(r["d"] for r in rows if r["file"] in mfiles)
        sl_ = {}
        for kind in ("likely", "any"):
            rs = {dd: [x for x in (ratio(r, kind) for r in rows if r["d"] == dd and r["file"] in mfiles and r["done"]) if x] for dd in (small, big)}
            if rs[small] and rs[big]:
                m0 = float(np.median([x["ratio"] for x in rs[small]])); m1 = float(np.median([x["ratio"] for x in rs[big]]))
                sl_[kind] = dict(d_small=small, d_big=big, median_ratio_small=m0, median_ratio_big=m1, n_small=len(rs[small]), n_big=len(rs[big]),
                                 sources=[x["src"] for x in rs[small] + rs[big]], search_limited=bool(max(m0 / m1, m1 / m0) > 1.5))
        dec["search_limited"] = sl_
    out["decision"] = dec
    out["posthoc"] = posthoc(rows, F, main_arm, eq_arm, dec) if dec else {}
    json.dump(out, open(f"{RES}/analysis.json", "w"), indent=1, default=str)

    # markdown tables
    md += ["## Per net", "", "| net | ρ | c before (a / b) | c after step 5 (a / b / c) | c random control (a / b) | found by | β | residual ratio | D(10)/ρ before → after | cheapest neuron: forecast plain / E,P held / real refit | silent (f32) |", "|---|---|---|---|---|---|---|---|---|---|---|"]
    fmt = lambda x: "–" if x is None else (f"{x:.3g}" if isinstance(x, float) else str(x))
    for r in sorted(rows, key=lambda r: (r["tag"], r["qseed"], r["d"], r["seed"])):
        md.append(f"| d{r['d']} s{r['seed']}{r['tag']}{' q' + str(r['qseed']) if r['qseed'] else ''}{'' if r['done'] else ' (running)'} | {r['rho']} | {fmt(r.get('before_any'))} / {fmt(r.get('before_likely'))} | "
                  f"{fmt(r.get('after_any'))} / {fmt(r.get('after_likely'))} / {fmt(r.get('after_text'))} | {fmt(r.get('random_any'))} / {fmt(r.get('random_likely'))} | {r.get('found_by', '–')} | "
                  f"{fmt(r.get('beta'))} | {fmt(r.get('resid_ratio'))} | {fmt(r.get('hidden_before_D10_over_rho'))} → {fmt(r.get('hidden_after_D10_over_rho'))} | {fmt(r.get('spare_min'))} / {fmt(r.get('spare_min_hold'))} / {fmt(r.get('spare_refit'))} | {r.get('census_after_silent', r.get('census_before_silent', '–'))} |")
    md += ["", "## Fits (slope b of log10 c against log10 ρ; α = 0.5 − b is the slope of the price)", "", "| fit | points | b | b 10% | b 50% | b 90% |", "|---|---|---|---|---|---|"]
    for k, f in F.items(): md.append(f"| {k} | {f['n_points']} | {f['b']:+.3f} | {f['b10']:+.3f} | {f['b50']:+.3f} | {f['b90']:+.3f} |")
    md += ["", "## Decision (PLAN.md version 2)", "", "```", json.dumps(dec, indent=1, default=str), "```"]
    md += ["", "## Post hoc (added after the reviews; not part of the registered rule. The registered equal-budget fit is equal_budget_after_likely in the Fits table)", "", "```", json.dumps(out["posthoc"], indent=1, default=str), "```"]
    open(f"{RES}/analysis.md", "w").write("\n".join(md)); print("\n".join(md))

def posthoc(rows, F, main_arm, eq_arm, dec):
    """Robustness checks the adversarial review asked for (see RESULTS.md, 'After review'). None of them enters the rule."""
    mf = {x["file"] for x in main_arm}; M = [r for r in rows if r["file"] in mf and r["done"]]
    beta = dec["beta"]; P = {}
    def betas_of(R_):
        return {s: float(np.median([r["beta"] for r in R_ if r["d"] == s and r.get("beta")])) for s in sorted({r["d"] for r in R_ if r.get("beta")})}
    BM = betas_of(M)
    def pts_of(val):
        return [(r["d"], r["seed"], math.log10(r["rho"]), math.log10(v)) for r in M for v in [val(r)] if v]
    def decide(points, label, betas=None):
        """the registered rule applied to a set of points: anchor at the largest size in the set, with the median β there"""
        f = fit(points); big = max(p[0] for p in points); bt = (betas or BM).get(big, beta)
        cm = float(np.median([10 ** p[3] for p in points if p[0] == big])); rb = float(np.median([p[2] for p in points if p[0] == big]))
        raw = lambda b: cm * (1e12 / 10 ** rb) ** b
        return dict(label=label, b=round(f["b"], 4), b10=round(f["b10"], 4), b90=round(f["b90"], 4), largest_d=big, beta_anchor=bt,
                    c_star_raw_b10=raw(f["b10"]), c_star_raw_b90=raw(f["b90"]), c_star_adj_b10=raw(f["b10"]) * bt / 0.7, c_star_adj_b90=raw(f["b90"]) * bt / 0.7,
                    branch_b10=branch(raw(f["b10"]) * bt / 0.7), branch_b90=branch(raw(f["b90"]) * bt / 0.7))
    def size_level(points):
        """OLS on the size means of log10 c against the size means of log10 ρ; 80% interval from t with (sizes − 2) degrees of freedom"""
        ss = sorted({p[0] for p in points}); xm_ = np.array([np.mean([p[2] for p in points if p[0] == s]) for s in ss]); ym_ = np.array([np.mean([p[3] for p in points if p[0] == s]) for s in ss])
        if len(ss) < 3: return None
        b_, a_ = np.polyfit(xm_, ym_, 1); se_ = math.sqrt(np.sum((ym_ - (a_ + b_ * xm_)) ** 2) / (len(ss) - 2) / np.sum((xm_ - xm_.mean()) ** 2))
        try:
            from scipy.stats import t as tdist_; t_ = float(tdist_.ppf(0.9, len(ss) - 2))
        except ImportError:
            t_ = {3: 1.6377, 2: 1.8856, 1: 3.0777}.get(len(ss) - 2, 1.6)
        return dict(b=float(b_), se=se_, b10=float(b_ - t_ * se_), b90=float(b_ + t_ * se_), sizes=ss)
    base = pts_of(lambda r: r.get("after_likely"))
    # 1. how well a straight line fits: lack-of-fit F test against the size means
    sizes = sorted({p[0] for p in base}); x = np.array([p[2] for p in base]); y = np.array([p[3] for p in base])
    b1, b0 = np.polyfit(x, y, 1); yh = b0 + b1 * x
    means = {s: np.mean([p[3] for p in base if p[0] == s]) for s in sizes}
    ss_pure = sum((p[3] - means[p[0]]) ** 2 for p in base); ss_res = float(np.sum((y - yh) ** 2)); ss_lack = ss_res - ss_pure
    df_l, df_p = len(sizes) - 2, len(base) - len(sizes); Fst = (ss_lack / df_l) / (ss_pure / df_p)
    try:
        from scipy.stats import f as fdist, t as tdist; pval = float(fdist.sf(Fst, df_l, df_p)); t80 = float(tdist.ppf(0.9, len(sizes) - 2))
    except ImportError:
        pval = None; t80 = 1.6377
    P["lack_of_fit"] = dict(F=Fst, df=(df_l, df_p), p=pval, residuals_by_size={s: [round(float(yy - (b0 + b1 * xx)), 3) for (dd, _, xx, yy) in base if dd == s] for s in sizes})
    # 2. an interval that counts the scatter between sizes: OLS on the size means of log10 c, t with (sizes - 2) degrees of freedom
    xm = np.array([np.mean([p[2] for p in base if p[0] == s]) for s in sizes]); ym = np.array([means[s] for s in sizes])
    bm, am = np.polyfit(xm, ym, 1); se = math.sqrt(np.sum((ym - (am + bm * xm)) ** 2) / (len(sizes) - 2) / np.sum((xm - xm.mean()) ** 2))
    cm = float(np.median([10 ** p[3] for p in base if p[0] == sizes[-1]])); cs = lambda b: cm * (1e12 / 10 ** xm[-1]) ** b * (beta / 0.7)
    P["size_level_interval"] = dict(b=float(bm), se=se, b10=float(bm - t80 * se), b90=float(bm + t80 * se), c_star_adj_b10=cs(bm - t80 * se), c_star_adj_b90=cs(bm + t80 * se),
                                    branch_b10=branch(cs(bm - t80 * se)), branch_b90=branch(cs(bm + t80 * se)), size_medians={s: float(np.median([10 ** p[3] for p in base if p[0] == s])) for s in sizes})
    # 3. leave one size out, and single changes
    P["leave_one_size_out"] = [decide([p for p in base if p[0] != s], f"without d={s}") for s in sizes]
    P["drop_low_norm"] = decide([p for p, r in zip(base, [r for r in M if r.get("after_likely")]) if r.get("resid_ratio", 1) >= 0.3], "without targets of residual ratio < 0.3")
    swaps = {}
    for dq in (8, 24):
        q1 = [r for r in rows if r["d"] == dq and r["seed"] == 0 and r["qseed"] == 1 and r["done"] and r.get("after_likely")]
        if q1:
            swaps[dq] = math.log10(q1[0]["after_likely"])
            P[f"d{dq}_s0_with_list_q1"] = decide([p if not (p[0] == dq and p[1] == 0) else (dq, 0, p[2], swaps[dq]) for p in base], f"d{dq} s0 with question list q1")
    if len(swaps) == 2:
        P["d8_and_d24_s0_with_list_q1"] = decide([p if not (p[0] in swaps and p[1] == 0) else (p[0], 0, p[2], swaps[p[0]]) for p in base], "d8 s0 and d24 s0 with question list q1")
    # 4. by search method and by statistic
    GO = json.load(open(f"{RES}/gradient_only.json")) if os.path.exists(f"{RES}/gradient_only.json") else {}
    def go(r, arm): return GO.get(f"d{r['d']}_s{r['seed']}", {}).get(arm, {}).get("likely", {}).get("c")
    P["by_method"] = {"gradient_only": decide(pts_of(lambda r: go(r, "after_step5")), "gradient search only"),
                      "guided_only": decide(pts_of(lambda r: RAW[r["file"]]["after_step5_guided"]["likely"]["c"]), "spectrum-guided search only"),
                      "random_gradient_only": decide(pts_of(lambda r: go(r, "random_control")), "random control, gradient only"),
                      "random_guided_only": decide(pts_of(lambda r: RAW[r["file"]]["random_control_guided"]["likely"]["c"]), "random control, guided only"),
                      "guided_starts": {r["file"]: len(RAW[r["file"]]["after_step5_guided"]["likely"]["c_starts"]) for r in M},
                      "random_guided_starts": {r["file"]: len(RAW[r["file"]]["random_control_guided"]["likely"]["c_starts"]) for r in M},
                      "gradient_over_final": {r["file"]: round(go(r, "after_step5") / r["after_likely"], 3) for r in M if go(r, "after_step5")}}
    # the guided search's margin, gradient c ÷ guided c, without the floor at 1 that dividing by the final (smaller) value puts on it
    gm = [(r["d"], r["seed"], math.log10(r["rho"]), math.log10(go(r, "after_step5") / RAW[r["file"]]["after_step5_guided"]["likely"]["c"])) for r in M if go(r, "after_step5")]
    P["by_method"]["gradient_over_guided"] = dict(per_net={f"d{p[0]}_s{p[1]}": round(10 ** p[3], 3) for p in gm},
                                                  size_medians={s: round(float(np.median([10 ** p[3] for p in gm if p[0] == s])), 3) for s in sizes},
                                                  slope_seed_bootstrap=fit(gm), slope_size_level=size_level(gm))
    P["top5_median"] = decide(pts_of(lambda r: r.get("top5_median")), "median of the top 5 distinct strings, kind (b), of the search that found the worst target")
    # pooled over both searches (the statistic as PLAN.md means it): the per-start strings were not stored, so bound it.
    # upper: the smaller of the two searches' own top-5 medians; lower: the 3rd smallest c over both searches' starts, as if every start had a distinct string
    def top5_bounds(r):
        g = GO.get(f"d{r['d']}_s{r['seed']}", {}).get("after_step5", {}).get("likely", {}); G = RAW[r["file"]]["after_step5_guided"]["likely"]
        if not g.get("top5_median"): return None
        return (sorted(list(g["c_starts"]) + list(G["c_starts"]))[2], min(g["top5_median"], G["top5_median"]))
    TB = {f: (min(v), max(v)) if v else None for f, v in ((r["file"], top5_bounds(r)) for r in M)}      # c_starts are rounded to 3 digits, so the two bounds can cross by 0.1%
    # an OLS slope is a sum with weights of both signs, so per-net bounds bound it only by the two extreme series:
    # lower values where log ρ is above its mean and upper values below it give the smallest slope, and the reverse the largest
    xbar = float(np.mean([math.log10(r["rho"]) for r in M if TB[r["file"]]]))
    ext = lambda hi_above: (lambda r: TB[r["file"]] and TB[r["file"]][int((math.log10(r["rho"]) > xbar) == hi_above)])
    P["top5_median_pooled"] = dict(smallest_slope=decide(pts_of(ext(False)), "top-5 median pooled over both searches: series giving the smallest slope"),
                                   largest_slope=decide(pts_of(ext(True)), "top-5 median pooled over both searches: series giving the largest slope"),
                                   all_lower=decide(pts_of(lambda r: TB[r["file"]] and TB[r["file"]][0]), "all nets at the lower bound"),
                                   all_upper=decide(pts_of(lambda r: TB[r["file"]] and TB[r["file"]][1]), "all nets at the upper bound"),
                                   per_net={f: [round(x, 3) for x in v] for f, v in TB.items() if v})
    # kind (a) with PLAN.md's low-norm cut applied to its own targets (the cut is registered for kind b; here post hoc)
    ra = {r["file"]: RAW[r["file"]].get("after_shape", {}).get("any", {}).get("resid_ratio") for r in M}
    P["kind_a"] = dict(resid_ratio={f: round(v, 3) for f, v in ra.items() if v is not None},
                       all=fit(pts_of(lambda r: r.get("after_any"))),
                       without_low_norm=fit(pts_of(lambda r: r.get("after_any") if (ra[r["file"]] or 1) >= 0.3 else None)),
                       without_d8=fit([p for p in pts_of(lambda r: r.get("after_any")) if p[0] != 8]))
    P["worst_b_target_logp"] = [round(RAW[r["file"]]["after_step5_final"]["likely"].get("T_logp", float("nan")), 3) for r in M]
    # 5. within-net best-of-24 / best-of-12 of the gradient search (kind b), where the start order is known
    RP = json.load(open(f"{RES}/replay_search.json")) if os.path.exists(f"{RES}/replay_search.json") else {}
    w = {}
    for r in M:
        a = RAW[r["file"]].get("after_step5", {}).get("likely", {})
        cs_ = a["c_starts_in_order"] if a.get("c_starts_in_order") and len(a["c_starts_in_order"]) >= 24 else (RP[r["file"]]["likely"]["c_in_order"] if r["file"] in RP else None)
        if cs_: w[r["file"]] = dict(ratio=round(min(cs_[:24]) / min(cs_[:12]), 3), best_start=int(np.argmin(cs_[:24])) + 1)
    P["best24_over_best12_per_net"] = w
    # 6. hidden directions: all the statistics PLAN.md asked for
    H = {}
    for k in ("max", "D100", "V_nats", "D10"):
        H[k] = {s: [RAW[r["file"]]["hidden_after"]["fresh"][k] for r in M if r["d"] == s and "hidden_after" in RAW[r["file"]]] for s in sizes}
    hp = [(r["d"], r["seed"], math.log10(r["rho"]), math.log10(RAW[r["file"]]["hidden_after"]["fresh"]["max"])) for r in M if "hidden_after" in RAW[r["file"]]]
    vp = [(r["d"], r["seed"], math.log10(r["rho"]), math.log10(RAW[r["file"]]["hidden_after"]["fresh"]["V_nats"] / r["rho"])) for r in M if "hidden_after" in RAW[r["file"]]]
    bp = [(r["d"], r["seed"], math.log10(r["rho"]), math.log10(r["hidden_before_D10_over_rho"])) for r in M if r.get("hidden_before_D10_over_rho")]
    H["slope_max_gamma"] = fit(hp); H["slope_V_nats_over_rho"] = fit(vp); H["slope_D10_over_rho_before_step5"] = fit(bp)
    dp = [(math.log10(r["rho"]), math.log10(r["hidden_after_D10_over_rho"])) for r in M if r.get("hidden_after_D10_over_rho")]
    k1, k0 = np.polyfit([p[0] for p in dp], [p[1] for p in dp], 1); H["D10_over_rho_ols_reaches_0p2_at_rho"] = float(10 ** ((math.log10(0.2) - k0) / k1))
    P["hidden"] = H
    # 7. spare parts: refit against both forecasts; the amendment-2.3 choice
    hold = lambda f, n: next((v for v, l, nn in POSTHOC.get(f, {}).get("all", []) if nn == n and l == 0), None)
    rf = []
    for f, src in (("exact_d8_s0_q0.json", "exact_d8_s0_q0_v20debug.json"), ("exact_d12_s0_q0.json", None), ("exact_d16_s0_q0.json", None)):
        fn = f"{RES}/{src or f}"
        if not os.path.exists(fn): continue
        for x in json.load(open(fn)).get("spare_refit", []):
            fh = x.get("forecast_holdEP") or hold(f, x["neuron"]); fp = x.get("forecast_plain", x.get("forecast"))
            rf.append(dict(net=f, neuron=x["neuron"], refit=x["refit"], forecast_plain=fp, forecast_held=fh, refit_over_plain=x["refit"] / fp, refit_over_held=x["refit"] / fh if fh else None,
                           fresh_over_asked=x["fresh"] / x["refit"]))
    sel = [x for x in rf if "d12" in x["net"] or "d16" in x["net"]]
    P["spare_refits"] = dict(rows=rf, mean_abs_log10_plain=float(np.mean([abs(math.log10(x["refit_over_plain"])) for x in sel])) if sel else None,
                             mean_abs_log10_held=float(np.mean([abs(math.log10(x["refit_over_held"])) for x in sel if x["refit_over_held"]])) if sel else None)
    P["spare_refits"]["adopted"] = "held" if sel and P["spare_refits"]["mean_abs_log10_held"] < P["spare_refits"]["mean_abs_log10_plain"] else "plain"
    # 8. questions per identifiable direction (N_lim is rounded up)
    P["N_lim_L_d_over_rho"] = {s: round(next(r["N_lim"] * 16 * r["d"] / r["rho"] for r in M if r["d"] == s), 4) for s in sizes}
    # 9. the equal-budget arm against the main arm. The registered comparison is F["equal_budget_after_likely"] against F["main_after_likely"];
    # what follows is post hoc: the same nets (d, seed) in both arms, the scatter between sizes, the low-norm refit, and one size swapped between the arms
    ef = {x["file"] for x in eq_arm}; E = [r for r in rows if r["file"] in ef and r.get("after_likely") and "after_step5_final" in RAW[r["file"]]]
    if len({r["d"] for r in E}) >= 2:
        ep = [(r["d"], r["seed"], math.log10(r["rho"]), math.log10(r["after_likely"])) for r in E]; keys = {(p[0], p[1]) for p in ep}; BE = betas_of(E)
        swap = {s: dict(main_with_eq_nets_at_this_size=fit([p for p in base if p[0] != s] + [p for p in ep if p[0] == s])["b"],
                        eq_with_main_nets_at_this_size=fit([p for p in ep if p[0] != s] + [p for p in base if p[0] == s])["b"]) for s in sorted({p[0] for p in ep})}
        P["equal_budget"] = dict(nets=sorted(r["file"] for r in E), fit=fit(ep), size_level=size_level(ep),
                                 size_medians={s: round(float(np.median([10 ** p[3] for p in ep if p[0] == s])), 3) for s in sorted({p[0] for p in ep})},
                                 resid_ratio={r["file"]: round(r["resid_ratio"], 3) for r in E if r.get("resid_ratio") is not None},
                                 without_low_norm=decide([p for p, r in zip(ep, E) if r.get("resid_ratio", 1) >= 0.3], "equal-budget arm without targets of residual ratio < 0.3", BE),
                                 without_low_norm_size_level=size_level([p for p, r in zip(ep, E) if r.get("resid_ratio", 1) >= 0.3]),
                                 main_arm_same_nets=fit([p for p in base if (p[0], p[1]) in keys]), main_arm_without_d8=fit([p for p in base if p[0] != 8]),
                                 one_size_swapped=swap, c_L={r["file"]: round(r["after_likely"], 4) for r in E})
    return P

if __name__ == "__main__": main()
