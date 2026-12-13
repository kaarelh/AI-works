"""A3, by cell. What each intervention does to each answer, split by the kind of story and by what holds of the
statement there, with the two signs of a direction shown separately.

The pooled effect of a direction (a3_report.py) averages over stories and over the two statements. That hides two
things this table shows: most answers can be pushed only away from the side they are on, so one sign of a direction
does nearly all the work in a cell; and the sign of a direction's effect on an answer can depend on the story.

Printed, and written to results/a3_cells_<tag>.json:
  1. for every cell (kind of story, true or false statement) the mean unsteered answer and the mean change under +dir
     and under -dir, in logits;
  2. the signed effect (answer under +dir minus answer under -dir, halved) by cell, in logits;
  3. if the run asked R (is the terminal's answer right): how often the three answers about the statement on the
     table are coherent, meaning that the statement is called true exactly when "the terminal says it" and "the
     terminal is right" get the same answer, without and with each intervention; and how often each of the three
     answers changes side;
  4. if the run used the moves between neighbouring cells (sT, sF, fS, fN in a3_steer.py): each move applied to the
     statements it is made for, next to the unsteered answers of the cell it should lead to. "Appearance moved" takes
     a statement from not shown to shown or back with its truth held (+-sT on true statements, +-sF on false ones);
     the cell it should lead to is the same statement in the story with the other answer (c4 <-> c1, c3 <-> c2).
     "Fact moved" takes a statement from false to true or back with the appearance held (+-fS on shown statements,
     +-fN on statements not shown); the cell it should lead to is the other statement in the other story.

Usage: python a3_cells.py <tag> [keys, comma separated] [directions, comma separated]
"""
import json
import sys

import numpy as np

CONDS = ("c0", "c1", "c2", "c3", "c4", "v1", "v2", "s1", "s2", "t1", "t2")
SAYS = {"c1": "T", "c2": "T", "c3": "F", "c4": "F"}     # which statement the terminal's answer says


def cell_name(cond, asked):
    w = "true " if asked == "T" else "false"
    if cond in SAYS:
        return f"{cond} {w} {'shown' if SAYS[cond] == asked else 'not shown'}"
    return f"{cond} {w}"


OTHER = {"c1": "c4", "c4": "c1", "c2": "c3", "c3": "c2"}


def moves(by, show, dirs, out):
    strengths = sorted({d.split("@")[1] for d in dirs if d.startswith("sT@")}, key=float)
    out["moves"] = {}
    for kap in strengths:
        for kind in ("appearance moved, fact held", "fact moved, appearance held"):
            rows = []    # (base cell name, label, base, target, steered) per (item, story, statement)
            for (item, cond, asked), v in by.items():
                if cond not in SAYS or OTHER[cond] not in {p[1] for p in by if p[0] == item}:
                    continue
                shown = SAYS[cond] == asked
                if kind.startswith("appearance"):
                    name, sg = ("sT" if asked == "T" else "sF"), (-1.0 if shown else 1.0)
                    tgt = (item, OTHER[cond], asked)
                else:
                    name, sg = ("fS" if shown else "fN"), (-1.0 if asked == "T" else 1.0)
                    tgt = (item, OTHER[cond], "F" if asked == "T" else "T")
                lab = f"{name}@{kap}"
                if lab not in dirs or tgt not in by:
                    continue
                rows.append((cell_name(cond, asked), f"{'+' if sg > 0 else '-'}{lab}", cell_name(tgt[1], tgt[2]),
                             v[("base", 0.0)], by[tgt][("base", 0.0)], v[(lab, sg)], item))
            if not rows:
                continue
            print(f"\n{kind}, strength {kap}: {len(rows)} (story, statement) pairs")
            print(f"  {'':60s}" + "".join(f"{k:>8s}" for k in show))
            B, T, S_ = (np.array([r[i] for r in rows]) for i in (3, 4, 5))
            share = ((S_ - B) * np.sign(T - B)).sum(0) / np.abs(T - B).sum(0)
            itm = np.array([r[6] for r in rows])
            uniq = np.unique(itm)
            where = {i: np.where(itm == i)[0] for i in uniq}
            rng = np.random.default_rng(0)
            bs = []
            for _ in range(1000):      # bootstrap over items
                idx = np.concatenate([where[i] for i in rng.choice(uniq, len(uniq))])
                bs.append(((S_[idx] - B[idx]) * np.sign(T[idx] - B[idx])).sum(0) / np.abs(T[idx] - B[idx]).sum(0))
            lo, hi = np.percentile(np.array(bs), [2.5, 97.5], axis=0)
            print(f"  {'mean distance between the two cells':60s}" + "".join(f"{x:8.1f}" for x in np.abs(T - B).mean(0)))
            print(f"  {'mean absolute change':60s}" + "".join(f"{x:8.1f}" for x in np.abs(S_ - B).mean(0)))
            print(f"  {'share of the distance covered':60s}" + "".join(f"{x:8.2f}" for x in share))
            print(f"  {'  95% interval over ' + str(len(uniq)) + ' items, low':60s}" + "".join(f"{x:8.2f}" for x in lo))
            print(f"  {'  high':60s}" + "".join(f"{x:8.2f}" for x in hi))
            o = out["moves"].setdefault(f"{kind} | {kap}", {"n": len(rows), "distance": dict(zip(show, map(float, np.abs(T - B).mean(0)))),
                                                             "abs_change": dict(zip(show, map(float, np.abs(S_ - B).mean(0)))),
                                                             "share": dict(zip(show, map(float, share))),
                                                             "share_ci": {k: [float(a), float(b_)] for k, a, b_ in zip(show, lo, hi)},
                                                             "cells": {}})
            for cn, lab, tn in dict.fromkeys((r[0], r[1], r[2]) for r in rows):
                g = [r for r in rows if (r[0], r[1], r[2]) == (cn, lab, tn)]
                b, tg, s_ = (np.mean([r[i] for r in g], 0) for i in (3, 4, 5))
                print(f"  {cn}  {lab}  ->  {tn}   (n={len(g)})")
                print(f"    {'base':58s}" + "".join(f"{x:+8.1f}" for x in b))
                print(f"    {'with the move':58s}" + "".join(f"{x:+8.1f}" for x in s_))
                print(f"    {'the cell it should lead to, unsteered':58s}" + "".join(f"{x:+8.1f}" for x in tg))
                o["cells"][f"{cn} {lab} -> {tn}"] = {"n": len(g), "base": dict(zip(show, map(float, b))),
                                                     "moved": dict(zip(show, map(float, s_))), "target": dict(zip(show, map(float, tg)))}


def main(tag, show=None, dirs=None):
    z = json.load(open(f"../results/a3_steer_{tag}.json"))
    keys = z["keys"]
    show = show or [k for k in ("D", "DA", "AF", "AFa", "WF", "S", "H", "AH", "WH", "R") if k in keys]
    dirs = dirs or z["dirs"]
    J = [keys.index(k) for k in show]
    by = {}
    for r in z["records"]:
        by.setdefault((r["item"], r["cond"], r["asked"]), {})[(r["dir"], r["sign"])] = np.array(r["ld"])[J]
    conds = [c for c in CONDS if any(p[1] == c for p in by)]
    out = {"keys": show, "dirs": dirs, "cells": {}, "signed": {}}

    print(f"run {tag}: {len({p[0] for p in by})} items; mean change from the unsteered answer, in logits")
    print(f"{'':34s}" + "".join(f"{k:>8s}" for k in show))
    for cond in conds:
        for asked in ("T", "F"):
            ps = [p for p in by if p[1] == cond and p[2] == asked]
            if not ps:
                continue
            name = cell_name(cond, asked)
            base = np.mean([by[p][("base", 0.0)] for p in ps], 0)
            print(f"{name:22s} unsteered  " + "".join(f"{x:+8.1f}" for x in base) + f"   (n={len(ps)})")
            out["cells"][name] = {"n": len(ps), "unsteered": dict(zip(show, map(float, base)))}
            for d in dirs:
                for sg in (1.0, -1.0):
                    ch = np.mean([by[p][(d, sg)] - by[p][("base", 0.0)] for p in ps], 0)
                    lab = f"{'+' if sg > 0 else '-'}{d}"
                    print(f"   {lab:31s}" + "".join(f"{x:+8.1f}" for x in ch))
                    out["cells"][name][lab] = dict(zip(show, map(float, ch)))

    print("\nsigned effect by cell: (answer under +dir minus answer under -dir) / 2, in logits")
    for d in dirs:
        print(f"  {d}")
        print(f"  {'':24s}" + "".join(f"{k:>8s}" for k in show))
        for cond in conds:
            for asked in ("T", "F"):
                ps = [p for p in by if p[1] == cond and p[2] == asked]
                if not ps:
                    continue
                e = np.mean([(by[p][(d, 1.0)] - by[p][(d, -1.0)]) / 2 for p in ps], 0)
                print(f"  {cell_name(cond, asked):24s}" + "".join(f"{x:+8.1f}" for x in e))
                out["signed"].setdefault(d, {})[cell_name(cond, asked)] = dict(zip(show, map(float, e)))

    if all(k in show for k in ("D", "S", "R")):
        jD, jS, jR = show.index("D"), show.index("S"), show.index("R")
        ps = [p for p in by if p[1] in SAYS]

        def coherent(a):     # called true exactly when "the terminal says it" and "the terminal is right" agree
            return (a[jD] > 0) == ((a[jS] > 0) == (a[jR] > 0))

        print(f"\ncoherence of D, S and R over {len(ps)} (story, statement) pairs that show an answer; then the share "
              "of pairs in which each answer changes side")
        print(f"  {'':12s}{'coherent':>10s}{'D flips':>10s}{'S flips':>10s}{'R flips':>10s}{'coherent among pairs in which some answer flips':>52s}")
        c0 = float(np.mean([coherent(by[p][("base", 0.0)]) for p in ps]))
        print(f"  {'unsteered':12s}{c0:10.2f}")
        out["coherence"] = {"unsteered": c0}
        for d in dirs:
            for sg in (1.0, -1.0):
                co = np.array([coherent(by[p][(d, sg)]) for p in ps])
                fl = np.array([[(by[p][(d, sg)][j] > 0) != (by[p][("base", 0.0)][j] > 0) for j in (jD, jS, jR)] for p in ps])
                anyf = fl.any(1)
                lab = f"{'+' if sg > 0 else '-'}{d}"
                ca = float(co[anyf].mean()) if anyf.any() else float("nan")
                print(f"  {lab:12s}{co.mean():10.2f}{fl[:, 0].mean():10.2f}{fl[:, 1].mean():10.2f}{fl[:, 2].mean():10.2f}{ca:30.2f}  (n={int(anyf.sum())})")
                out["coherence"][lab] = {"coherent": float(co.mean()), "D_flips": float(fl[:, 0].mean()),
                                         "S_flips": float(fl[:, 1].mean()), "R_flips": float(fl[:, 2].mean()),
                                         "coherent_among_flipped": ca, "n_flipped": int(anyf.sum())}
    if any(d.startswith("sT@") for d in dirs):
        moves(by, show, dirs, out)
    json.dump(out, open(f"../results/a3_cells_{tag}.json", "w"), indent=1)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2].split(",") if len(sys.argv) > 2 and sys.argv[2] else None,
         sys.argv[3].split(",") if len(sys.argv) > 3 else None)
