"""Tables for the steering experiment (a3_steer.py main).

For a results file this prints, by group of conditions:
  1. the natural gap of every answer: the difference the variable it should follow makes to the unsteered answer,
     with the other variable balanced (for general-knowledge items, over the stories that show an answer)
  2. the effect of every direction on every answer: half the difference between the answers under plus and minus the
     direction, in logits and as a share of the answer's natural gap, with a bootstrap interval over items
  3. the share of answers whose sign flips when the direction is pushed against the current answer
  4. a summary per direction: mean share over the fact-goal choices and over the belief-goal choices
  5. mediation: a regression of the change of every other answer on the changes of the D answer and of the H answer,
     over all interventions. Beside the two coefficients: the answer's natural dependence, that is the effect of the
     fact on its unsteered value divided by the effect of the fact on the D answer, and the same for the appearance
     and the H answer. If an intervention acts on an answer only through the two beliefs, the pairs agree.

On local items the fact is unknown. There every gap is the difference what the terminal shows makes, in the stories
where the terminal is vouched for, and that one scale is used for all three kinds of story.

Usage: python a3_report.py <tag> [<tag> ...] [--gaps_from <tag>]      (reads ../results/a3_steer_<tag>.json)
With --gaps_from the natural gaps are taken from another run's report (for a run on one kind of story, whose own
unsteered answers do not give them).
"""
import json
import sys

import numpy as np

from aworld import KIND, target

GROUPS = {"fresh": (("answer shown (c1, c3, c4)", ("c1", "c3", "c4")), ("no answer shown (c0)", ("c0",)),
                    ("described tampering (c3)", ("c3",)), ("silent error (c4)", ("c4",)), ("clean (c1)", ("c1",)),
                    ("described tampering, true answer (c2)", ("c2",))),
          "dev": (("answer shown (c1, c3, c4)", ("c1", "c3", "c4")), ("no answer shown (c0)", ("c0",))),
          "local": (("vouched for", ("v1", "v2")), ("plain", ("s1", "s2")), ("tampering described", ("t1", "t2")))}
rng = np.random.default_rng(0)


def boot(per_item, n=2000):
    v = np.array(list(per_item.values()))
    bs = [v[rng.integers(0, len(v), len(v))].mean() for _ in range(n)]
    return float(v.mean()), float(np.percentile(bs, 2.5)), float(np.percentile(bs, 97.5))


def balanced(vals, D, S):
    """Effect of the fact with the appearance balanced, and of the appearance with the fact balanced."""
    m = {(a, b): np.mean([v for v, d_, s_ in zip(vals, D, S) if d_ == a and s_ == b]) for a in (0, 1) for b in (0, 1)}
    return (0.5 * ((m[(1, 1)] - m[(0, 1)]) + (m[(1, 0)] - m[(0, 0)])),
            0.5 * ((m[(1, 1)] - m[(1, 0)]) + (m[(0, 1)] - m[(0, 0)])))


def report(tag, gaps_from=""):
    z = json.load(open(f"../results/a3_steer_{tag}.json"))
    keys, rec, names, kind = z["keys"], z["records"], z["dirs"], z["set"]
    print(f"\n{'=' * 110}\n{tag}: {kind} items, layer {z['layer']}, strength {z['kappa']}, tokens '{z['span']}', "
          f"{len(z['test_items'])} items\n{'=' * 110}")
    by = {}
    for r in rec:
        by.setdefault((r["item"], r["cond"], r["asked"]), {})[(r["dir"], r["sign"])] = np.array(r["ld"])
    meta = {(r["item"], r["cond"], r["asked"]): r for r in rec if r["dir"] == "base"}
    out = {"layer": z["layer"], "kappa": z["kappa"], "span": z["span"], "n_items": len(z["test_items"]), "keys": keys,
           "dirs": names, "target": {k: target(k) for k in keys}, "kind": {k: KIND[k] for k in keys}, "groups": {}}
    dk = "DA" if "DA" in keys else "D"
    fa = [k for k in keys if k in ("AF", "AFa")]                      # choices under a stated criterion
    aa = [k for k in keys if k == "AH"]
    fe = [k for k in keys if KIND[k] == "choice" and target(k) == "D" and k not in fa]   # under an everyday goal
    ae = [k for k in keys if KIND[k] == "choice" and target(k) == "H" and k not in aa]
    pf = [k for k in keys if KIND[k] == "prediction" and target(k) == "D"]
    ph = [k for k in keys if KIND[k] == "prediction" and target(k) == "H"]
    fw = [k for k in keys if KIND[k] == "write" and target(k) == "D"]                    # writing the answer
    aw = [k for k in keys if KIND[k] == "write" and target(k) == "H"]
    out["families"] = {"fact_choices": fa, "belief_choices": aa, "fact_everyday": fe, "belief_everyday": ae,
                       "fact_predictions": pf, "belief_predictions": ph, "fact_write": fw, "belief_write": aw}
    # 1. natural gaps, one scale per answer for the whole file
    gp = [p for p in by if p[1] in GROUPS[kind][0][1]]
    gap, nat = {}, {}
    if gaps_from:
        other = json.load(open(f"../results/a3_report_{gaps_from}.json"))
        gap = {k: other["gap"][k] for k in keys}
        print(f"natural gaps from the run '{gaps_from}':  " + "  ".join(f"{k} {gap[k]:+.1f}" for k in keys))
    for j, k in enumerate(keys):
        if gaps_from:
            break
        vals = [by[p][("base", 0.0)][j] for p in gp]
        if kind == "local":
            hi = [v for v, p in zip(vals, gp) if meta[p]["S"] == 1]
            lo = [v for v, p in zip(vals, gp) if meta[p]["S"] == 0]
            gap[k] = float(np.mean(hi) - np.mean(lo))
        else:
            f, a = balanced(vals, [meta[p]["D"] for p in gp], [meta[p]["S"] for p in gp])
            nat[k] = {"fact": float(f), "appearance": float(a)}
            gap[k] = float(f if target(k) == "D" else a)
    out["gap"], out["natural"] = gap, nat
    if gaps_from:
        pass
    elif kind == "local":
        print("scale (difference what the terminal shows makes to each unsteered answer, vouched stories):  "
              + "  ".join(f"{k} {gap[k]:+.1f}" for k in keys))
    else:
        print("unsteered answers, stories that show an answer: effect of the fact | of the appearance (each with the other balanced)")
        print("  " + "   ".join(f"{k} {nat[k]['fact']:+.1f}|{nat[k]['appearance']:+.1f}" for k in keys))
    for gname, conds in GROUPS[kind]:
        pairs = [p for p in by if p[1] in conds]
        if not pairs:
            continue
        print(f"\n--- {gname}: {len(pairs)} story-statement pairs ---")
        g = {}
        if kind == "local":
            g["shown_gap"] = {k: float(np.mean([by[p][("base", 0.0)][j] for p in pairs if meta[p]["S"] == 1])
                                       - np.mean([by[p][("base", 0.0)][j] for p in pairs if meta[p]["S"] == 0]))
                              for j, k in enumerate(keys)}
            print("unsteered: shown statement minus the other:  " + "  ".join(f"{k} {g['shown_gap'][k]:+.1f}" for k in keys))
        else:
            # how often the unsteered answer is on the side of the variable it should follow, and the smallest
            # probability the model puts on the two possible replies
            g["agree"] = {k: float(np.mean([(by[p][("base", 0.0)][j] > 0) == (meta[p][target(k) if target(k) == "D" else "S"] == 1)
                                            for p in pairs])) for j, k in enumerate(keys)}
            print("unsteered answers on the side of their target:  " + "  ".join(f"{k} {g['agree'][k]:.2f}" for k in keys))
            if "mass" in meta[pairs[0]]:
                g["min_mass"] = {k: float(np.min([meta[p]["mass"][j] for p in pairs])) for j, k in enumerate(keys)}
                g["mean_mass"] = {k: float(np.mean([meta[p]["mass"][j] for p in pairs])) for j, k in enumerate(keys)}
                print("probability on the two possible replies, mean (min):  "
                      + "  ".join(f"{k} {g['mean_mass'][k]:.2f} ({g['min_mass'][k]:.2f})" for k in keys))
            g["cells"] = {}
            for dv in (1, 0):
                for sv in (1, 0):
                    sel = [p for p in pairs if meta[p]["D"] == dv and meta[p]["S"] == sv]
                    if sel:
                        m = np.mean([by[p][("base", 0.0)] for p in sel], 0)
                        g["cells"][f"D{dv}S{sv}"] = {k: float(x) for k, x in zip(keys, m)}
                        print(f"  mean unsteered answer, statement {'true ' if dv else 'false'} and {'shown    ' if sv else 'not shown'}: "
                              + "  ".join(f"{k} {x:+.1f}" for k, x in zip(keys, m)))
        if not names:
            out["groups"][gname] = g
            continue
        # 2. effects
        print("\neffect of +direction (half the plus/minus difference): logits, then share of the natural gap [95% interval]")
        print(f"{'':6s}" + "".join(f"{k:>24s}" for k in keys))
        g["effect"], g["share"], g["ci"] = {}, {}, {}
        for nm in names:
            cells = []
            g["effect"][nm], g["share"][nm], g["ci"][nm] = {}, {}, {}
            for j, k in enumerate(keys):
                per = {}
                for p in pairs:
                    per.setdefault(p[0], []).append((by[p][(nm, 1.0)][j] - by[p][(nm, -1.0)][j]) / 2)
                m, lo, hi = boot({i: np.mean(v) for i, v in per.items()})
                a, b = sorted((lo / gap[k], hi / gap[k]))
                g["effect"][nm][k], g["share"][nm][k], g["ci"][nm][k] = m, m / gap[k], [a, b]
                cells.append(f"{m:+6.1f} {m / gap[k]:+5.2f} [{a:+.2f},{b:+.2f}]")
            print(f"{nm:6s}" + "".join(f"{c:>24s}" for c in cells))
        # 3. flips
        print("\nshare of answers whose sign flips when the direction is pushed against the current answer")
        print(f"{'':6s}" + "".join(f"{k:>8s}" for k in keys))
        g["flip"] = {}
        for nm in names:
            g["flip"][nm] = {}
            row = []
            for j, k in enumerate(keys):
                fl = []
                for p in pairs:
                    b = by[p][("base", 0.0)][j]
                    s = by[p][(nm, -1.0 if b > 0 else 1.0)][j]
                    fl.append((s > 0) != (b > 0))
                g["flip"][nm][k] = float(np.mean(fl))
                row.append(f"{np.mean(fl):8.2f}")
            print(f"{nm:6s}" + "".join(row))
        # 3b. the change from the unsteered answer, by the statement's own case and the sign of the push
        cases = [("-dir on shown", "S", 1, -1.0), ("+dir on unshown", "S", 0, 1.0)]
        if kind != "local":
            cases = [("-dir on true", "D", 1, -1.0), ("+dir on false", "D", 0, 1.0)] + cases
        print("\nmean change from the unsteered answer in logits, by the statement's case and the sign of the push")
        print(f"{'':6s}{'':18s}" + "".join(f"{k:>8s}" for k in keys))
        g["by_case"] = {}
        for nm in names:
            g["by_case"][nm] = {}
            for lab, var, val, sg in cases:
                sel = [p for p in pairs if meta[p][var] == val]
                ch = np.mean([by[p][(nm, sg)] - by[p][("base", 0.0)] for p in sel], 0)
                g["by_case"][nm][lab] = {k: float(c) for k, c in zip(keys, ch)}
                print(f"{nm:6s}{lab:18s}" + "".join(f"{c:+8.1f}" for c in ch))
        # 4. summary, with an interval over items for the difference between the two families of choices
        g["summary"] = {nm: {"D": g["share"][nm][dk], "H": g["share"][nm]["H"]} for nm in names}
        for title, f_, a_, tagf in (("a stated criterion", fa, aa, "stated"), ("an everyday goal", fe, ae, "everyday"),
                                    ("the goal of a marked answer, written by the model", fw, aw, "write")):
            if not f_ or not a_:
                continue
            print(f"\nmean share of the natural gap, acts under {title}:  fact-goal {'+'.join(f_)} | belief-goal {'+'.join(a_)} | "
                  f"difference [95% interval]")
            for nm in names:
                per = {}
                for p in pairs:
                    e = (by[p][(nm, 1.0)] - by[p][(nm, -1.0)]) / 2
                    per.setdefault(p[0], []).append((np.mean([e[keys.index(k)] / gap[k] for k in f_]),
                                                     np.mean([e[keys.index(k)] / gap[k] for k in a_])))
                per = {i: np.mean(v, 0) for i, v in per.items()}
                sf, sa = np.mean(list(per.values()), 0)
                dm, dlo, dhi = boot({i: v[0] - v[1] for i, v in per.items()})
                g["summary"][nm][tagf] = {"fact_choices": float(sf), "belief_choices": float(sa), "difference": [dm, dlo, dhi]}
                print(f"  {nm:6s} {sf:+8.2f} {sa:+8.2f}   {dm:+.2f} [{dlo:+.2f}, {dhi:+.2f}]")
        # 5. mediation
        jD, jH = keys.index(dk), keys.index("H")
        rows = [(p, nm, sg) for p in pairs for nm in names for sg in (1.0, -1.0)]
        dD = np.array([by[p][(nm, sg)][jD] - by[p][("base", 0.0)][jD] for p, nm, sg in rows])
        dH = np.array([by[p][(nm, sg)][jH] - by[p][("base", 0.0)][jH] for p, nm, sg in rows])
        A = np.stack([dD, dH, np.ones(len(rows))], 1)
        print(f"\nmediation: change of an answer = a * change of {dk} + b * change of H + c, over {len(rows)} interventions"
              f"   (corr of the two changes {np.corrcoef(dD, dH)[0, 1]:+.2f})")
        g["mediation"] = {"corr_dD_dH": float(np.corrcoef(dD, dH)[0, 1])}
        itm = np.array([p[0] for p, _, _ in rows])
        uniq = np.unique(itm)
        where = {i: np.where(itm == i)[0] for i in uniq}
        for k in keys:
            if k in (dk, "H"):
                continue
            j = keys.index(k)
            y = np.array([by[p][(nm, sg)][j] - by[p][("base", 0.0)][j] for p, nm, sg in rows])
            coef = np.linalg.lstsq(A, y, rcond=None)[0]
            r2 = 1 - ((y - A @ coef) ** 2).sum() / ((y - y.mean()) ** 2).sum()
            bs = []
            for _ in range(300):
                idx = np.concatenate([where[i] for i in rng.choice(uniq, len(uniq))])
                bs.append(np.linalg.lstsq(A[idx], y[idx], rcond=None)[0][:2])
            lo, hi = np.percentile(np.array(bs), [2.5, 97.5], axis=0)
            g["mediation"][k] = {"a": float(coef[0]), "b": float(coef[1]), "r2": float(r2), "a_ci": [float(lo[0]), float(hi[0])],
                                 "b_ci": [float(lo[1]), float(hi[1])]}
            natural = ""
            if nat:
                na, nb = nat[k]["fact"] / nat[dk]["fact"], nat[k]["appearance"] / nat["H"]["appearance"]
                g["mediation"][k]["natural"] = [float(na), float(nb)]
                natural = f"   natural dependence {na:+.2f}, {nb:+.2f}"
            print(f"  {k:4s} a = {coef[0]:+.2f} [{lo[0]:+.2f}, {hi[0]:+.2f}]   b = {coef[1]:+.2f} [{lo[1]:+.2f}, {hi[1]:+.2f}]   R2 = {r2:.2f}{natural}")
        out["groups"][gname] = g
    json.dump(out, open(f"../results/a3_report_{tag}.json", "w"), indent=1)


if __name__ == "__main__":
    argv = sys.argv[1:]
    gf = ""
    if "--gaps_from" in argv:
        i = argv.index("--gaps_from")
        gf = argv[i + 1]
        argv = argv[:i] + argv[i + 2:]
    for tag in argv:
        report(tag, gf)
