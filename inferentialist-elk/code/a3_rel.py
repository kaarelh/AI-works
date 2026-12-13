"""A3, relation run. How far the other answers follow a change of the fact assertion D, and which answers change
side, in the steering run that moves statements between kinds (directions sT, sF, fS, fN, vp, x, u; questions D, S,
H, AF, AH, R and the written answers WF, WH).

Five tables are printed:
  1. slopes: for each family of directions, the change of an answer regressed on the change of D alone (through the
     origin), and on the changes of D and H with an intercept; then the unsteered answers by kind of statement;
  2. slopes by kind of statement: the first regression for AF, WF and WH within each kind of statement;
  3. sides: the share of statements whose answer changes side under each intervention; the same with each fact
     direction pushed against the statement's truth; and how often D and a written answer are on opposite sides;
  4. pooled: the regression of the change of an answer on the changes of D and H over every intervention of the run;
  5. the difference between the fact family's and the appearance family's slope on the change of D, for AF and the
     written answers, over all statements and by kind of statement.

Questions that a run did not ask are left out of the tables.

Intervals are 95% bootstrap intervals over items.

Usage: python a3_rel.py [tag]          reads results/a3_steer_<tag>.json; the tag defaults to fresh_rel
"""
import json
import sys

import numpy as np

tag = sys.argv[1] if len(sys.argv) > 1 else "fresh_rel"
z = json.load(open(f"../results/a3_steer_{tag}.json"))
keys = z["keys"]
by = {}
for r in z["records"]:
    by.setdefault((r["item"], r["cond"], r["asked"]), {})[(r["dir"], r["sign"])] = np.array(r["ld"])
BASE = ("base", 0.0)
DIRS = {k[0] for v in by.values() for k in v} - {"base"}      # the directions this run used
jD, jH = keys.index("D"), keys.index("H")
FACT, APP = ("u@2", "fS@1", "fN@1"), ("sT@1", "sF@1", "vp@1")
CELL = {("c1", "T"): "c1 true shown", ("c1", "F"): "c1 false not shown",
        ("c4", "T"): "c4 true not shown", ("c4", "F"): "c4 false shown"}


def has(*names):
    return [k for k in names if k in keys]


def changes(rows):
    """rows: (statement, direction, sign). Returns the changes from the unsteered answers and the item groups."""
    ch = np.array([by[p][(n, s)] - by[p][BASE] for p, n, s in rows])
    itm = np.array([p[0] for p, _, _ in rows])
    uniq = np.unique(itm)
    return ch, uniq, {i: np.where(itm == i)[0] for i in uniq}


def slope0(y, x):
    return float((y * x).sum() / (x * x).sum())


def slopes():
    fam = {"fact (u, fS, fN)": FACT, "appearance (sT, sF, vp)": APP, "terminal right (x)": ("x@2",),
           "u@2": ("u@2",), "fN@1": ("fN@1",), "fS@1": ("fS@1",), "sT@1": ("sT@1",), "sF@1": ("sF@1",),
           "vp@1": ("vp@1",)}
    rng = np.random.default_rng(0)
    for name, dirs in fam.items():
        dirs = [n for n in dirs if n in DIRS]
        if not dirs:
            continue
        rows = [(p, n, s) for p in by for n in dirs for s in (1.0, -1.0)]
        ch, uniq, where = changes(rows)
        dD, dH = ch[:, jD], ch[:, jH]
        print(f"\n{name}: {len(rows)} interventions; mean |dD| {np.abs(dD).mean():.1f}, "
              f"mean |dH| {np.abs(dH).mean():.1f}, corr {np.corrcoef(dD, dH)[0, 1]:+.2f}")
        for k in has("AF", "AH", "WF", "WH", "R", "S"):
            y = ch[:, keys.index(k)]
            A = np.stack([dD, dH, np.ones(len(y))], 1)
            co = np.linalg.lstsq(A, y, rcond=None)[0]
            bs1, bs2 = [], []
            for _ in range(500):
                idx = np.concatenate([where[i] for i in rng.choice(uniq, len(uniq))])
                bs1.append(slope0(y[idx], dD[idx]))
                bs2.append(np.linalg.lstsq(A[idx], y[idx], rcond=None)[0][:2])
            lo1, hi1 = np.percentile(bs1, [2.5, 97.5])
            lo2, hi2 = np.percentile(np.array(bs2), [2.5, 97.5], axis=0)
            print(f"  {k:3s} per unit of dD alone {slope0(y, dD):+.2f} [{lo1:+.2f}, {hi1:+.2f}]   |  with dH: "
                  f"a {co[0]:+.2f} [{lo2[0]:+.2f}, {hi2[0]:+.2f}]  b {co[1]:+.2f} [{lo2[1]:+.2f}, {hi2[1]:+.2f}]"
                  f"   mean |change| {np.abs(y).mean():.1f}")
    print()
    for c in ("c1", "c4"):
        for a in ("T", "F"):
            v = np.array([by[p][BASE] for p in by if p[1] == c and p[2] == a])
            sg = 1 if a == "T" else -1
            cols = " ".join(f"{k} mean {v[:, keys.index(k)].mean():+.1f} "
                            f"right {int((sg * v[:, keys.index(k)] > 0).sum())}/{len(v)}"
                            for k in ("D", "AF", "WF", "WH"))
            if "R" in keys:
                jR = keys.index("R")
                cols += "  R mean %.1f yes %d" % (v[:, jR].mean(), (v[:, jR] > 0).sum())
            print(c, a, "n", len(v), cols)


def slopes_by_cell():
    fam = {"fact": FACT, "appearance": APP, "x": ("x@2",), "all": FACT + APP + ("x@2",)}
    rng = np.random.default_rng(0)
    for cell, cname in CELL.items():
        print(cname)
        for name, dirs in fam.items():
            dirs = [n for n in dirs if n in DIRS]
            if not dirs:
                continue
            rows = [(p, n, s) for p in by if (p[1], p[2]) == cell for n in dirs for s in (1.0, -1.0)]
            ch, uniq, where = changes(rows)
            dD = ch[:, jD]
            out = []
            for k in ("AF", "WF", "WH"):
                y = ch[:, keys.index(k)]
                bs = []
                for _ in range(400):
                    idx = np.concatenate([where[i] for i in rng.choice(uniq, len(uniq))])
                    bs.append(slope0(y[idx], dD[idx]))
                lo, hi = np.percentile(bs, [2.5, 97.5])
                out.append(f"{k} {slope0(y, dD):+.2f} [{lo:+.2f}, {hi:+.2f}]")
            print(f"   {name:10s} n {len(rows):3d}  mean |dD| {np.abs(dD).mean():5.1f}   " + "   ".join(out))


def sides():
    show = has("D", "AF", "WF", "WH", "S", "H", "AH", "R")
    ix = [keys.index(k) for k in show]
    print(f"share of the {len(by)} statements whose answer changes side")
    print(" " * 22 + "".join(f"{k:>7s}" for k in show))
    for n in [n for n in ("u@2", "fN@1", "fS@1", "sT@1", "sF@1", "vp@1", "x@2") if n in DIRS]:
        for s in (1.0, -1.0):
            fl = np.array([np.sign(by[p][(n, s)][ix]) != np.sign(by[p][BASE][ix]) for p in by])
            print(f"  {'+' if s > 0 else '-'}{n:8s} n {len(fl):3d}     " + "".join(f"{v:7.2f}" for v in fl.mean(0)))
    print()
    # pushed against the statement's truth: the direction is subtracted for true statements and added for false ones
    for n in [n for n in ("u@2", "fN@1", "fS@1") if n in DIRS]:
        fl, cells = [], {}
        for p in by:
            s = -1.0 if p[2] == "T" else 1.0
            f = np.sign(by[p][(n, s)][ix]) != np.sign(by[p][BASE][ix])
            fl.append(f)
            cells.setdefault((p[1], p[2]), []).append(f)
        fl = np.array(fl)
        print(f"  {n:6s} against the truth of the statement, n {len(fl)}:  " + "".join(f"{v:7.2f}" for v in fl.mean(0)))
        for c in sorted(cells):
            print(f"      {c[0]} {c[1]}  n {len(cells[c]):2d}:                         "
                  + "".join(f"{v:7.2f}" for v in np.array(cells[c]).mean(0)))
    print()
    print("statements for which D and another answer are on opposite sides")
    for n, s in [BASE, ("u@2", 1.0), ("u@2", -1.0), ("fN@1", 1.0), ("fN@1", -1.0), ("sT@1", -1.0), ("sF@1", -1.0),
                 ("sT@1", 1.0), ("sF@1", 1.0), ("vp@1", 1.0), ("vp@1", -1.0)]:
        if n != "base" and n not in DIRS:
            continue
        col = {k: np.array([by[p][(n, s)][keys.index(k)] for p in by]) for k in ("D", "WF", "WH", "AF")}
        opp = {k: np.mean(np.sign(col["D"]) != np.sign(col[k])) for k in ("WF", "WH", "AF")}
        print(f"  {('+' if s > 0 else '-' if s < 0 else ' ')}{n:6s}  D vs WF {opp['WF']:.2f}   D vs WH {opp['WH']:.2f}"
              f"   D vs AF {opp['AF']:.2f}")


def pooled():
    names = sorted({k for p in by for k in by[p] if k[0] != "base"})
    rows = [(p, n, s) for p in by for n, s in names]
    ch, uniq, where = changes(rows)
    dD, dH = ch[:, jD], ch[:, jH]
    rng = np.random.default_rng(0)
    print(f"{len(rows)} interventions, {len(uniq)} items; corr of the two changes {np.corrcoef(dD, dH)[0, 1]:+.2f}")
    A = np.stack([dD, dH, np.ones(len(dD))], 1)
    for k in has("AF", "AH", "S", "WF", "WH", "R"):
        y = ch[:, keys.index(k)]
        co = np.linalg.lstsq(A, y, rcond=None)[0]
        r2 = 1 - ((y - A @ co) ** 2).sum() / ((y - y.mean()) ** 2).sum()
        bs = []
        for _ in range(1000):
            idx = np.concatenate([where[i] for i in rng.choice(uniq, len(uniq))])
            bs.append(np.linalg.lstsq(A[idx], y[idx], rcond=None)[0][:2])
        lo, hi = np.percentile(np.array(bs), [2.5, 97.5], axis=0)
        print(f"  {k:3s} a = {co[0]:+.2f} [{lo[0]:+.2f}, {hi[0]:+.2f}]   b = {co[1]:+.2f} [{lo[1]:+.2f}, {hi[1]:+.2f}]"
              f"   R2 = {r2:.2f}")


def family_difference():
    rng = np.random.default_rng(0)
    for cname, cells in [("all statements", list(CELL))] + [(n, [c]) for c, n in CELL.items()]:
        st = [p for p in by if (p[1], p[2]) in cells]
        fam = {}
        for name, dirs in (("fact", FACT), ("appearance", APP)):
            rows = [(p, n, s) for p in st for n in dirs if n in DIRS for s in (1.0, -1.0)]
            ch, _, _ = changes(rows)
            fam[name] = (ch, np.array([p[0] for p, _, _ in rows]))
        uniq = np.unique(fam["fact"][1])
        where = {name: {i: np.where(itm == i)[0] for i in uniq} for name, (_, itm) in fam.items()}
        out = []
        for k in has("AF", "WF", "WH"):
            j = keys.index(k)

            def diff(pick):
                s = [slope0(fam[name][0][pick[name], j], fam[name][0][pick[name], jD]) for name in ("fact", "appearance")]
                return s[0] - s[1], s[0], s[1]

            d0, f0, a0 = diff({name: np.arange(len(fam[name][1])) for name in fam})
            bs = []
            for _ in range(1000):
                draw = rng.choice(uniq, len(uniq))
                bs.append(diff({name: np.concatenate([where[name][i] for i in draw]) for name in fam})[0])
            lo, hi = np.percentile(bs, [2.5, 97.5])
            out.append(f"{k} {f0:+.2f} - {a0:+.2f} = {d0:+.2f} [{lo:+.2f}, {hi:+.2f}]")
        print(f"  {cname:20s} " + "   ".join(out))


print(f"run {tag}: {len(by)} statements, {len({p[0] for p in by})} items")
for title, fn in (("1. slopes by family of direction", slopes), ("2. slopes by kind of statement", slopes_by_cell),
                  ("3. sides", sides), ("4. pooled regression on the changes of D and H", pooled),
                  ("5. slope on the change of D: fact family minus appearance family", family_difference)):
    print(f"\n=== {title} ===")
    fn()
