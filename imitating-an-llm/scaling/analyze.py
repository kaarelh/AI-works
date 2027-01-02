"""Analysis of the scaling test, exactly as PLAN.md version 2 (with amendment 2.1) fixes it.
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
    open(f"{RES}/analysis.md", "w").write("\n".join(md)); print("\n".join(md))

if __name__ == "__main__": main()
