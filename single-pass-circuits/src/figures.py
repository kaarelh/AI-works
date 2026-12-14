"""Figures for the report, drawn from the JSON files under results/.

    python src/figures.py all            every figure whose data exists
    python src/figures.py <function>     one figure

Style: white surface, one-hue (blue) ramp for magnitudes, a fixed categorical order for series, thin marks,
hairline grid, text in ink colours.  Every figure has its numbers in a table of the README or of PART4.md.
"""
import json, os, sys
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap

R = os.path.join(os.path.dirname(__file__), "..", "results")
F = os.path.join(os.path.dirname(__file__), "..", "figures")
INK, INK2, GRID, AXIS, SURFACE = "#191919", "#666666", "#e7e7e7", "#c2c2c2", "#ffffff"
CAT = ["#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17", "#6a4ce2", "#ec4647"]  # fixed order
GRAY = "#9c9c9c"
SEQ = LinearSegmentedColormap.from_list("blue", ["#ffffff", "#cce3fd", "#84b9f3", "#338ced", "#1b64be", "#0e3d7e"])
DIV = LinearSegmentedColormap.from_list("bluered", ["#1b64be", "#84b9f3", "#efefef", "#f4a3a3", "#dc3c3d"])
plt.rcParams.update({
    "font.family": "DejaVu Sans", "font.size": 9, "axes.spines.top": False, "axes.spines.right": False,
    "axes.edgecolor": AXIS, "axes.labelcolor": INK2, "xtick.color": INK2, "ytick.color": INK2, "text.color": INK,
    "axes.grid": True, "grid.color": GRID, "grid.linewidth": 0.8, "axes.axisbelow": True,
    "figure.dpi": 160, "savefig.bbox": "tight", "savefig.facecolor": SURFACE, "figure.facecolor": SURFACE,
    "axes.titlesize": 9.5, "axes.titleweight": "bold", "axes.titlelocation": "left", "axes.titlecolor": INK,
    "legend.frameon": False, "legend.fontsize": 8, "lines.linewidth": 2, "lines.markersize": 6,
    "lines.markeredgecolor": SURFACE, "lines.markeredgewidth": 1.2, "xtick.major.size": 0, "ytick.major.size": 0,
})


def load(name):
    return json.load(open(os.path.join(R, name)))


def have(name):
    return os.path.exists(os.path.join(R, name))


def save(fig, name):
    os.makedirs(F, exist_ok=True)
    fig.savefig(os.path.join(F, name))
    plt.close(fig)
    print("wrote", name)


def heat(ax, M, xt, yt, title, vmin=0.5, vmax=1.0, fmt="{:.2f}", cmap=SEQ, xlabel="layer", annotate=True, fs=6.5):
    M = np.array(M, dtype=float)
    im = ax.imshow(M, aspect="auto", vmin=vmin, vmax=vmax, cmap=cmap)
    ax.set_xticks(range(len(xt))); ax.set_xticklabels(xt)
    ax.set_yticks(range(len(yt))); ax.set_yticklabels(yt)
    ax.set_xlabel(xlabel); ax.set_title(title)
    ax.grid(False)
    if annotate:
        for i in range(M.shape[0]):
            for j in range(M.shape[1]):
                if not np.isnan(M[i, j]):
                    r, g, b, _ = im.cmap(im.norm(M[i, j]))
                    lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
                    ax.text(j, i, fmt.format(M[i, j]), ha="center", va="center", fontsize=fs,
                            color="#ffffff" if lum < 0.5 else INK)
    for s in ax.spines.values():
        s.set_visible(False)
    return im


def lines(ax, xs, series, title, ylabel, xlabel="layer", ylim=(0, 1.02), chance=None, xticklabels=None, legend=True,
          end_labels=False):
    """series: list of (label, ys, colour index or colour, optional dict of plot kwargs)."""
    for item in series:
        lab, ys, col = item[:3]
        kw = item[3] if len(item) > 3 else {}
        col = CAT[col] if isinstance(col, int) else col
        ax.plot(xs, ys, marker="o", color=col, label=lab, **kw)
        if end_labels and len(ys) and not np.isnan(ys[-1]):
            ax.annotate(lab, (xs[-1], ys[-1]), xytext=(6, 0), textcoords="offset points", va="center", fontsize=7.5,
                        color=INK)
    if chance is not None:
        ax.axhline(chance, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
        ax.annotate(f"chance {chance:g}" if isinstance(chance, float) else str(chance), (xs[0], chance), xytext=(2, 3),
                    textcoords="offset points", fontsize=7, color=INK2)
    ax.set_title(title); ax.set_ylabel(ylabel); ax.set_xlabel(xlabel)
    if ylim:
        ax.set_ylim(*ylim)
    ax.set_xticks(xs)
    if xticklabels is not None:
        ax.set_xticklabels(xticklabels)
    if legend:
        ax.legend(loc="best")


def hbars(ax, labels, values, title, xlabel, color=CAT[0], xlim=(0, 1), fmt="{:.2f}", ref=None, ref_label=None):
    y = np.arange(len(labels))[::-1]
    ax.barh(y, values, height=0.55, color=color)
    for yi, v in zip(y, values):
        if not np.isnan(v):
            ax.text(max(v, 0) + 0.012 * (xlim[1] - xlim[0]), yi, fmt.format(v), va="center", fontsize=7.5, color=INK)
    ax.set_yticks(y); ax.set_yticklabels(labels)
    ax.set_xlim(*xlim); ax.set_title(title); ax.set_xlabel(xlabel)
    ax.grid(axis="y", visible=False)
    if ref is not None:
        ax.axvline(ref, color=INK2, lw=1.2, ls=(0, (6, 4)))
        if ref_label:
            ax.text(ref, len(labels) - 0.45, ref_label, fontsize=7, color=INK2, ha="center", va="bottom")


# ------------------------------------------------------------------------------------------------ pretrained LM

def lm_behavior(name="lm_behavior_coder3b_mixed_n300", out="lm_behavior.png"):
    """Accuracy and paired accuracy by depth and by gates, with the tie rule of the tables (a logit difference of exactly
    zero counts one half in the accuracy and is not a right answer for a pair), recomputed from the raw values."""
    from report_tables import _ties
    b = load(f"{name}.json")["res"]
    fig, axes = plt.subplots(1, 2, figsize=(9.4, 3.0), gridspec_kw={"width_ratios": [1, 1.25]})
    depths = sorted(b, key=int)
    t = {d: _ties(b[d]) for d in depths}
    ax = axes[0]
    xs = [int(d) for d in depths]
    lines(ax, xs, [("accuracy", [t[d]["acc"] for d in depths], 0),
                   ("both members of a minimal pair right", [t[d]["pair_acc"] for d in depths], 1)],
          "Accuracy by depth of the answer", "share of circuits, of pairs", xlabel="depth of the last variable", ylim=(0, 1.03))
    ax.axhline(0.5, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
    ax.text(xs[-1], 0.515, "chance (accuracy)", fontsize=7, color=INK2, ha="right")
    ax.axhline(0.25, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
    ax.text(xs[-1], 0.265, "chance (pairs)", fontsize=7, color=INK2, ha="right")

    def by_sig(d):
        raw, res = b[d].get("raw"), {}
        for sig, v in b[d]["by_signature"].items():
            if raw:
                sel = [k for k, x in enumerate(raw) if x[2] == sig]
                # the two members of a pair are adjacent in the raw list (the table code tests the same)
                assert len(sel) % 2 == 0 and all(sel[k + 1] == sel[k] + 1 for k in range(0, len(sel), 2))
                pts = [0.5 if raw[k][0] == 0 else float((raw[k][0] > 0) == (raw[k][1] == 1)) for k in sel]
                res[sig] = (float(np.mean([pts[k] == 1 and pts[k + 1] == 1 for k in range(0, len(sel), 2)])), v[2] // 2)
            else:
                res[sig] = (v[1], v[2] // 2)
        return res
    ax = axes[1]
    sig1, sig2 = by_sig("1"), by_sig("2")
    labels = [f"{k}  ({v[1]} pairs)" for k, v in sig1.items()] + [f"{k.replace('>', ' inside ')}  ({v[1]} pairs)" for k, v in sig2.items()]
    vals = [v[0] for v in sig1.values()] + [v[0] for v in sig2.values()]
    hbars(ax, labels, vals, "Minimal pairs right, by gates (inner inside outer)", "share of pairs with both members right",
          ref=0.25, ref_label="chance")
    fig.tight_layout()
    save(fig, out)


def lm_trace(name="lm_trace_coder3b_d2", title="Pretrained LM: where does a flipped input's information travel?", out=None):
    t = load(f"{name}.json")
    layers = t["layers"]
    acc = {}
    for r in t["records"]:
        for lab, d in r["eff"].items():
            for l, v in d.items():
                acc.setdefault(lab, {}).setdefault(int(l), []).append(v)
    order_lines = ["flipped", "other_in"] + sorted({k.split("|")[0] for k in acc if k.startswith(("path", "off"))}) + ["out", "ans"]
    part_order = ["name", "val", "gate", "arg1", "arg2", "nl", "ans", "tok-2", "tok-1", "tok-0"]
    rows = [k for ln in order_lines for pt in part_order for k in [f"{ln}|{pt}"] if k in acc]
    M = [[np.mean(acc[k].get(l, [np.nan])) for l in layers] for k in rows]
    n = [len(acc[k][layers[0]]) for k in rows]
    names = {"flipped": "flipped input", "other_in": "other inputs", "out": "last gate", "ans": "answer line"}

    def nice(k):
        ln, pt = k.split("|")
        if ln.startswith("pathsame"): ln2 = f"depth-{ln[8:]} gate on the path (value unchanged)"
        elif ln.startswith("path"): ln2 = f"depth-{ln[4:]} gate on the path"
        elif ln.startswith("off"): ln2 = f"depth-{ln[3:]} gate off the path"
        else: ln2 = names[ln]
        pt2 = {"name": "name and colon", "val": "value", "gate": "gate word", "arg1": "operand 1", "arg2": "operand 2",
               "nl": "newline", "ans": "all tokens", "tok-2": "'answer'", "tok-1": "':'", "tok-0": "last token"}[pt]
        return f"{ln2} · {pt2}"
    fig, ax = plt.subplots(figsize=(8.8, 0.26 * len(rows) + 1.3))
    im = heat(ax, M, layers, [f"{nice(k)}  (n={c})" for k, c in zip(rows, n)], title, vmin=0, vmax=1)
    ax.set_xlabel("layer at which the flipped run's residual stream is patched in")
    cb = fig.colorbar(im, ax=ax, fraction=0.025, pad=0.01)
    cb.set_label("share of the answer shift recovered", color=INK2); cb.outline.set_visible(False)
    save(fig, out or f"{name}.png")



def lm_paths(name="lm_paths_coder3b_mixed", fine="lm_paths_coder3b_andor_fine", out="lm_paths.png"):
    """Route split of an input flip in two samples of circuits, and the layers in which the reading gate's line is read."""
    se = lambda v: float(np.std(v, ddof=1) / np.sqrt(len(v))) if len(v) > 1 else 0.0
    files = [(name, "All three gates")] + ([(fine, "AND and OR")] if have(f"{fine}.json") else [])
    fig, axes = plt.subplots(1, 3, figsize=(11.6, 3.0), gridspec_kw={"width_ratios": [1, 1, 0.95]})
    routes = [("direct", "both gate lines frozen"), ("via_gates", "the gate lines alone"),
              ("via_mid", "the middle gate's line alone"), ("via_out", "the last gate's line alone")]
    kinds = [("inner", "flipped input feeds the middle gate"), ("outer", "flipped input feeds the last gate")]
    y = np.arange(len(routes))[::-1]
    for ax, (fname, title) in zip(axes, files):
        recs = load(f"{fname}.json")["paths"]
        for n, (kind, lab) in enumerate(kinds):
            sel = [x for x in recs if x["kind"] == kind]
            vals = [float(np.mean([x["eff"][k] for x in sel])) for k, _ in routes]
            errs = [se([x["eff"][k] for x in sel]) for k, _ in routes]
            yy = y + (0.19 if n == 0 else -0.19)
            ax.barh(yy, vals, height=0.34, color=CAT[n], label=lab)
            ax.errorbar(vals, yy, xerr=errs, fmt="none", ecolor=INK2, elinewidth=0.9, capsize=0)
            for yi, v, e in zip(yy, vals, errs):
                ax.text(max(v, 0) + e + 0.02, yi, f"{v:.2f}", va="center", fontsize=7.5, color=INK)
        ax.set_yticks(y); ax.set_yticklabels([lab for _, lab in routes] if ax is axes[0] else [""] * len(routes))
        ax.set_xlim(-0.08, 1.0); ax.grid(axis="y", visible=False)
        ax.set_title(f"{title} ({len(recs)} pairs)"); ax.set_xlabel("share of the input's effect that arrives")
    axes[0].legend(loc="upper center", bbox_to_anchor=(0.55, -0.22), fontsize=7.5, ncol=1)
    ax = axes[2]
    if len(files) > 1:
        recs = load(f"{fine}.json")["paths"]
        wins = sorted({int(k.split(":")[1]) for k in recs[0]["eff"] if k.startswith("line_upto:")})
        m = lambda k: float(np.mean([x["eff"][k] for x in recs]))
        whole = float(np.mean([x["eff"]["via_mid" if x["kind"] == "inner" else "via_out"] for x in recs]))
        ax.axhline(whole, color=AXIS, lw=1, ls=(0, (2, 2)))
        ax.text(wins[-1] + 1.3, whole + 0.014, "the whole line, all layers", fontsize=7.5, color=INK2, ha="right")
        up = [m(f"line_upto:{w}") for w in wins]; fr = [m(f"line_from:{w}") for w in wins]
        ax.plot(wins, up, color=CAT[2], marker="o"); ax.plot(wins, fr, color=CAT[3], marker="o")
        ax.text(wins[-1] + 0.6, up[-1] - 0.035, "layers below L", color=CAT[2], fontsize=8, ha="right", va="top")
        ax.text(wins[0] - 1.5, fr[0] - 0.035, "layers L and above", color=CAT[3], fontsize=8, ha="left", va="top")
        ax.set_xticks(wins); ax.set_xlim(wins[0] - 2, wins[-1] + 1.5); ax.set_ylim(-0.03, whole + 0.11)
        ax.set_xlabel("layer L"); ax.set_ylabel("share that arrives")
        ax.set_title("AND and OR: the reading gate's line taken\nfrom the flipped run in some layers only")
    else:
        ax.axis("off")
    fig.tight_layout(w_pad=1.2)
    save(fig, out)


def lm_probe(name="lm_probe_coder3b_tree", out="lm_probe.png", splits="lm_probe_splits_coder3b_tree"):
    """What can be read off linearly at the gate lines.  Top row: a depth-1 gate's own value under three tests that
    keep repeated states out of the test set (lm_probe_splits.py).  Bottom row: the second level and the look-up."""
    r = load(f"{name}.json")
    L, res = r["layers"], r["res"]
    sp = load(f"{splits}.json")["res"]

    def get(role, target, by, col):
        """The probe fitted to this kind of variable alone ("sub"); the pooled probe where the file has no such fit."""
        ys = []
        for l in L:
            e = res[f"{role}|{target}|{l}"]
            ys.append(e["sub"][by][col] if by in e.get("sub", {}) else e["by"].get(by, [np.nan, np.nan])[col])
        return ys

    def guess(role, target, by):
        """Share of the more frequent value among the test cases: the accuracy of a constant guess."""
        e = res[f"{role}|{target}|{L[0]}"]["by"].get(by, [])
        return e[3] if len(e) > 3 else None

    def split(key, f=lambda v: v["logreg"]):
        return [f(sp[key]["layers"][str(l)]) for l in L]

    thin = {"lw": 1.2, "ms": 3.5, "ls": (0, (4, 2))}
    kinds = ("AND", "OR", "XOR")
    fig, axes = plt.subplots(2, 3, figsize=(12.0, 6.9), sharey=True)
    top = [
        ("A depth-1 gate's own value at its\nsecond operand token: test prompts\nwith a new text prefix",
         [(K, split(f"prompt|own_arg2_{K}", lambda v: v["new"]["logreg"]), n) for n, K in enumerate(kinds)]
         + [("_nolegend_", split(f"prompt|own_gate_{K}", lambda v: v["new"]["logreg"]), n, thin) for n, K in enumerate(kinds)],
         [(sp[f"prompt|own_arg2_{K}"]["layers"][str(L[0])]["new"]["majority"], n) for n, K in enumerate(kinds)]),
        ("The same, tested on a pair of\ninput lines that the probe\nhas not seen",
         [(K, split(f"pair|own_arg2_{K}"), n) for n, K in enumerate(kinds)]
         + [("_nolegend_", split(f"pair|own_gate_{K}"), n, thin) for n, K in enumerate(kinds)],
         [(sp[f"pair|own_arg2_{K}"]["layers"][str(L[0])]["prior"], n) for n, K in enumerate(kinds)]),
        ("The same, tested on a combination\nof lines and values that the probe\nhas not seen",
         [(K, split(f"combo|own_arg2_{K}"), n) for n, K in enumerate(kinds)]
         + [("_nolegend_", split(f"combo|own_gate_{K}"), n, thin) for n, K in enumerate(kinds)],
         [(sp[f"combo|own_arg2_{K}"]["layers"][str(L[0])]["prior"], n) for n, K in enumerate(kinds)]),
    ]
    for K in kinds:  # the guess of a split is one number, the same at every layer
        for sp_ in ("pair", "combo"):
            assert len({v["prior"] for v in sp[f"{sp_}|own_arg2_{K}"]["layers"].values()}) == 1
    bottom = [
        ("A depth-2 gate's own value,\nread at its second operand token",
         [("AND", get("arg2", "own", "2|AND", 1), 0), ("OR", get("arg2", "own", "2|OR", 1), 1),
          ("XOR", get("arg2", "own", "2|XOR", 1), 2)],
         [(guess("arg2", "own", f"2|{K}"), n) for n, K in enumerate(kinds)]),
        ("The value of the variable that a first\noperand names, read at that token",
         [("an input: logistic regression, new text prefix", split("prompt|lookup", lambda v: v["new"]["logreg"]), 0),
          ("an input: class-mean direction, a named line the probe has not seen", split("named|lookup", lambda v: v["meandiff"]), 1),
          ("a depth-1 XOR gate: logistic regression", get("arg1", "ref", "1|XOR", 1), 2)],
         [(sp["prompt|lookup"]["layers"][str(L[0])]["new"]["majority"], 0), (guess("arg1", "ref", "1|XOR"), 2)]),
    ]
    for ax, (title, series, gs) in zip(list(axes[0]) + list(axes[1][:2]), top + bottom):
        lines(ax, L, series, title, "accuracy on the test cases" if ax in (axes[0][0], axes[1][0]) else "", ylim=(0.0, 1.03),
              legend=False)
        for g, ci in gs:      # one dotted line per kind, in the colour of its series
            if g is not None:
                ax.axhline(g, color=CAT[ci], lw=1.1, ls=(0, (1, 2.5)), zorder=1)
        ax.set_xticks(L[::3])
        ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.2), ncol=3 if len(series) != 3 or ax in axes[0] else 1, fontsize=7.5)
    ax = axes[1][2]
    ax.axis("off")
    pr = {K: sp[f"combo|own_arg2_{K}"]["layers"][str(L[0])]["prior"] for K in kinds}
    gd = {K: sp[f"prompt|own_gate_{K}"]["layers"][str(L[0])]["new"]["majority"] for K in kinds}  # the control's own test cases
    ax.text(0.0, 0.92, "Solid: read at the token named in the title.\n\n"
            "Dashed, same colour (top row): the same probe at the\ngate's word, before the line names its operands. Top left:\n"
            "its test cases are all second gate lines, where the first\ngate's line has shown which inputs are left.\n\n"
            "Dotted: always guessing the more frequent value (colour\nof its kind). Top left and bottom: of the solid lines' test\n"
            f"cases (top left, the dashed lines' own cases: {gd['AND']:.2f}, {gd['OR']:.2f},\n{gd['XOR']:.2f}). "
            "Top middle and right: of the cases the probe was\nfitted to.\n\n"
            "Top right: all test cases of a fold have the same value,\nso that guess gets "
            f"{pr['AND']:.2f} (AND), {pr['OR']:.2f} (OR) and {pr['XOR']:.2f} (XOR).",
            transform=ax.transAxes, fontsize=8, color=INK2, va="top", ha="left")
    fig.subplots_adjust(hspace=0.68)
    save(fig, out)


def lm_ans(name="lm_ans_coder3b_andor", out="lm_ans.png", layer=26, scale="1.0", l0=0):
    """Edits at the answer tokens along class-mean directions: share of answers that flip where the circuit says the
    answer changes and where it says the answer stays."""
    r = load(f"{name}.json")
    names = [("mid", "middle gate"), ("c", "input c (read by the last gate)"), ("a", "input a (read by the middle gate)"),
             ("out", "the answer itself"), ("rand", "random direction, same step")]
    panels = [(f"One coordinate moved by the class gap,\nheld at every layer from {l0} on", {nm: r["held"].get(f"{nm}|{l0}", {}) for nm, _ in names}),
              (f"Class-mean difference added\nat layer {layer} only", {nm: r["steer"].get(f"{nm}|{layer}|{scale}", {}) for nm, _ in names})]
    fig, axes = plt.subplots(1, 2, figsize=(10.4, 3.3), sharey=True)
    for ax, (title, recs) in zip(axes, panels):
        present = names  # the same rows in both panels; a direction that was not run leaves its row empty
        y = np.arange(len(present))[::-1]
        for n, (case, lab) in enumerate([("flip", "circuit says the answer changes"), ("same", "circuit says the answer stays")]):
            vals = [recs.get(nm, {}).get(case, {}).get("flip_rate", np.nan) for nm, _ in present]
            ax.barh(y + (0.19 if n == 0 else -0.19), np.nan_to_num(vals), height=0.34, color=CAT[n], label=lab)
            for yi, v, (nm, _) in zip(y, vals, present):
                if not np.isnan(v):
                    ax.text(v + 0.015, yi + (0.19 if n == 0 else -0.19), f"{v:.2f}  (n={recs[nm][case]['n']})", va="center",
                            fontsize=7, color=INK)
        for yi, (nm, _) in zip(y, present):
            if not recs.get(nm):
                ax.text(0.015, yi, "not run", va="center", fontsize=7, color=INK2)
        ax.set_yticks(y); ax.set_yticklabels([lab for _, lab in present])
        ax.set_xlim(0, 1.18); ax.set_xticks([0, 0.25, 0.5, 0.75, 1.0]); ax.grid(axis="y", visible=False)
        ax.set_title(title); ax.set_xlabel("share of answers that flip")
    axes[0].legend(loc="upper center", bbox_to_anchor=(0.5, -0.2), ncol=2, fontsize=8)
    fig.tight_layout()
    save(fig, out)


def _partner_ld(r, var="x"):
    """Logit difference of the prompt in which the variable really has its other value, for every test prompt."""
    allr = r["all"]
    key = lambda t, x, y, un: (t["g"], tuple(t["gate_line"]), x, y, tuple(un))
    idx = {key(t, t["val"]["x"], t["val"]["y"], t["unused"]): i for i, t in enumerate(allr)}
    out = []
    for t in r["test"]:
        t = allr[t["i"]]
        x, y, un = t["val"]["x"], t["val"]["y"], list(t["unused"])
        if var == "x":
            x = 1 - x
        elif var == "y":
            y = 1 - y
        else:
            un[0] = 1 - un[0]
        out.append(allr[idx[key(t, x, y, un)]]["ld"])
    return np.array(out)


def lm_operands(name="lm_operands_coder3b_allcells", out="lm_operands.png", edit="x|0|1.0"):
    """One-gate circuits.  For every test prompt: the change of the logit difference when the answer tokens are moved
    along the operands' shared direction (held from layer 0), against the change when the first operand is really
    flipped in the prompt.  One panel per gate, one colour per cell of the truth table."""
    r = load(f"{name}.json")
    test = r["test"]; base = np.array([t["ld"] for t in test]); ed = np.array(r["held_ld"][edit]); cf = _partner_ld(r, "x")
    gates = [g for g in ("AND", "OR", "XOR", "GT", "LT") if any(t["g"] == g for t in test)]
    cells = [(0, 0), (0, 1), (1, 0), (1, 1)]
    fig, axes = plt.subplots(1, len(gates), figsize=(3.6 * len(gates), 3.9), sharex=True, sharey=True)
    axes = np.atleast_1d(axes)
    rng = np.random.default_rng(0)
    for ax, g in zip(axes, gates):
        sel = [m for m, t in enumerate(test) if t["g"] == g]
        dr, de = cf[sel] - base[sel], ed[sel] - base[sel]
        lim = 8.0
        ax.plot([-lim, lim], [-lim, lim], color=AXIS, linewidth=1.0, zorder=1)
        ax.axhline(0, color=AXIS, linewidth=0.8, zorder=1); ax.axvline(0, color=AXIS, linewidth=0.8, zorder=1)
        slope = float((dr * de).sum() / (dr * dr).sum())
        ax.plot([-lim, lim], [-slope * lim, slope * lim], color=INK2, linewidth=1.2, linestyle=(0, (5, 3)), zorder=2)
        for ci, (cx, cy) in enumerate(cells):
            s2 = [k for k, m in enumerate(sel) if (test[m]["val"]["x"], test[m]["val"]["y"]) == (cx, cy)]
            if s2:
                jit = rng.uniform(-0.05, 0.05, (2, len(s2)))      # the logits sit on a grid of 0.125
                ax.scatter(dr[s2] + jit[0], de[s2] + jit[1], s=13, color=CAT[ci], alpha=0.75, linewidths=0,
                           label=f"x={cx}, y={cy}", zorder=3)
        ax.set_xlim(-lim, lim); ax.set_ylim(-lim, lim); ax.set_aspect("equal")
        ax.set_title(f"{g}: {len(sel)} prompts, slope {slope:.2f}, r {np.corrcoef(dr, de)[0, 1]:.2f}")
        ax.set_xlabel("shift when the first operand is really flipped")
    axes[0].set_ylabel("shift under the edit along the operands' direction")
    axes[len(axes) // 2].legend(loc="upper center", bbox_to_anchor=(0.5, -0.17), ncol=4, fontsize=8, title="cell of the test prompt",
                                title_fontsize=8)
    fig.suptitle("Change of the logit difference, prompt by prompt (solid: equal shifts; dashed: least squares through the origin)",
                 fontsize=9.5, fontweight="bold", x=0.01, ha="left", color=INK)
    fig.tight_layout()
    save(fig, out)


def _overall_slope(r, edit, var="x"):
    test = r["test"]; base = np.array([t["ld"] for t in test]); ed = np.array(r["held_ld"][edit]); cf = _partner_ld(r, var)
    dr, de = cf - base, ed - base
    return float((dr * de).sum() / (dr * dr).sum())


def lm_window(name="lm_window_coder3b_allcells", ops="lm_operands_coder3b_allcells", out="lm_window.png"):
    """One-gate circuits.  Left: the answer tokens' states after one layer are taken from the prompt in which the first
    operand is really flipped; share of the real change of the logit difference that this reproduces, by layer of the
    swap.  Right: one coordinate of the answer tokens moved and held; the same share, by direction."""
    r = load(f"{name}.json"); E = r["edits"]
    gates = r["args"]["gates"].split(",")
    fig, axes = plt.subplots(1, 2, figsize=(11.2, 4.1), gridspec_kw={"width_ratios": [1, 1.25]})
    ax = axes[0]
    sw = sorted(int(k.split(" ")[1]) for k in E if k.startswith("swap "))
    for gi, g in enumerate(gates):
        ax.plot(sw, [E[f"swap {l}"][f"slope|{g}"] for l in sw], color=CAT[gi], marker="o", markersize=4.5, label=g)
    ax.axhline(0, color=AXIS, linewidth=0.8); ax.axhline(1, color=AXIS, linewidth=0.8)
    ax.set_xlabel("layer after which the states are swapped")
    ax.set_ylabel("share of the real change reproduced"); ax.set_ylim(-0.08, 1.08); ax.set_xticks(sw)
    ax.set_title("Answer tokens' states taken from the prompt\nin which the first operand is really flipped")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.17), ncol=len(gates), fontsize=8)
    ax = axes[1]
    rows = []
    if have(f"{ops}.json"):
        o = load(f"{ops}.json")
        for key, var, lab in (("x|0|1.0", "x", "operands' shared direction, all layers"),
                              ("xline|0|1.0", "x", "the operand's own input line, all layers"),
                              ("xother|0|1.0", "x", "the two lines the gate does not use, all layers")):
            if key in o["held_ld"]:
                rows.append((lab, _overall_slope(o, key, var), CAT[0]))
    for key, lab in (("spec 0-99", "own line, the part not shared with other lines, all layers"),
                     ("xo 0-99", "operand direction minus unused direction, all layers"),
                     ("probe 0-99", "least-squares probe for the own line, all layers"),
                     ("line 8-20", "the operand's own input line, layers 8 to 20 only"),
                     ("probe 8-20", "least-squares probe for the own line, layers 8 to 20 only")):
        if key in E:
            rows.append((lab, E[key]["slope"], CAT[1] if "8 to 20" in lab else CAT[2]))
    if have(f"{ops}.json") and "rand|0|1.0" in o["held_ld"]:
        rows.append(("random direction, the operand's step, all layers", _overall_slope(o, "rand|0|1.0", "x"), GRAY))
    ys = np.arange(len(rows))
    ax.barh(ys, [v for _, v, _ in rows], color=[c for _, _, c in rows], height=0.62)
    for y, (_, v, _) in zip(ys, rows):
        ax.text(max(v, 0) + 0.015, y, f"{v:.2f}", va="center", fontsize=8, color=INK)
    ax.set_yticks(ys); ax.set_yticklabels([l for l, _, _ in rows], fontsize=8); ax.invert_yaxis()
    ax.set_xlim(-0.05, 1.0); ax.axvline(0, color=AXIS, linewidth=0.8); ax.grid(axis="y", visible=False)
    ax.set_xlabel("share of the real change reproduced (all test prompts)")
    ax.set_title("One coordinate of the answer tokens moved and held")
    fig.tight_layout()
    save(fig, out)


def lm_terms(name="lm_terms_coder3b_allcells", swap="lm_window_coder3b_allcells", out="lm_terms.png"):
    """One-gate circuits: partial swaps.  After one layer the answer tokens keep their own states except for some terms of
    the exact decomposition, which are reversed as in the prompt with the first operand flipped.  Share of the real change
    of the logit difference reproduced, by layer, one panel per gate."""
    r = load(f"{name}.json"); E = dict(r["edits"])
    if have(f"{swap}.json"):
        for k, v in load(f"{swap}.json")["edits"].items():
            if k.startswith("swap "):
                E.setdefault(k, v)
    gates = [g for g in r["args"]["gates"].split(",") if any(t["g"] == g for t in r["test"])]
    layers = sorted({int(k.split(" ")[1]) for k in E if k.startswith("term:")})
    series = [("term:x", "the operand's own term", CAT[0]), ("term:xy", "the term of the operand pair", CAT[1]),
              ("term:x+xy", "own term and pair term", CAT[2]), ("term:rest", "the six terms with an unused input", CAT[3]),
              ("swap", "all eight terms (the swap)", INK)]
    fig, axes = plt.subplots(1, len(gates), figsize=(3.6 * len(gates) + 0.4, 3.9), sharey=True, squeeze=False)
    for gi, g in enumerate(gates):
        ax = axes[0, gi]
        for key, lab, col in series:
            xs = [l for l in layers if f"{key} {l}" in E]
            if xs:
                ax.plot(xs, [E[f"{key} {l}"][f"slope|{g}"] for l in xs], color=col, marker="o", markersize=4.5, label=lab,
                        linestyle="--" if key == "swap" else "-", linewidth=1.6 if key == "swap" else 2)
        ax.axhline(0, color=AXIS, linewidth=0.8); ax.axhline(1, color=AXIS, linewidth=0.8)
        ax.set_xticks(layers); ax.set_xlabel("layer after which the terms are reversed"); ax.set_title(g)
        ax.set_ylim(-0.25, 1.1)
    axes[0, 0].set_ylabel("share of the real change reproduced")
    h, l = axes[0, 0].get_legend_handles_labels()
    fig.legend(h, l, loc="lower center", ncol=3, bbox_to_anchor=(0.5, -0.13), fontsize=8)
    fig.suptitle("Which part of the flipped state carries the answer: terms of the exact decomposition reversed one group at a time",
                 x=0.01, ha="left", fontsize=9.5, fontweight="bold", color=INK)
    fig.tight_layout(rect=(0, 0, 1, 0.95))
    save(fig, out)


def lm_depth2(name="lm_depth2_coder3b", out="lm_depth2.png"):
    """Two-level circuits of AND and OR, every prompt.  Left two panels: the seven coefficients of the model's logit
    difference (mean over the 12 groups of a form, bar: one standard deviation) next to the coefficients of the circuit's
    own answer, scaled to the model's by least squares.  Right: the mean logit difference in each of the eight cells of a
    form against what the three single-input terms alone give; filled markers are cells whose answer is 1."""
    r = load(f"{name}.json")
    sub = r["subsets"]; forms = r["forms"]
    fig, axes = plt.subplots(1, 3, figsize=(11.6, 3.9), gridspec_kw={"width_ratios": [1, 1, 1.1]})
    xs = np.arange(len(sub))
    for fi, f in enumerate(forms):
        ax = axes[fi]; d = r["ld"][f]
        m = np.array([d["mean_term"][k] for k in sub]); sd = np.array([d["sd_term"][k] for k in sub])
        c = np.array([d["circuit_term"][k] for k in sub]); c = c * float(m @ c) / float(c @ c)
        ax.bar(xs - 0.2, m, width=0.38, color=CAT[0], label="model's logit difference")
        ax.errorbar(xs - 0.2, m, yerr=sd, fmt="none", ecolor=INK2, elinewidth=1, capsize=2)
        ax.bar(xs + 0.2, c, width=0.38, color=GRAY, label="circuit's answer, scaled to fit")
        ax.axhline(0, color=AXIS, linewidth=0.8); ax.set_xticks(xs); ax.set_xticklabels(sub)
        g1, g2 = f.split(">")
        ax.set_title(f"out = {g2}({g1}(a, b), c)"); ax.set_xlabel("subset of the inputs"); ax.grid(axis="x", visible=False)
        if fi == 0:
            ax.set_ylabel("coefficient in the logit difference")
            hb, lb = ax.get_legend_handles_labels()
    # right: the eight cells of each form.  x: what the three single-input terms alone give (the mean plus the three
    # coefficients with the signs of the cell); y: the model's mean logit difference in the cell
    ax = axes[2]
    lim = 0.0; notes = []
    for fi, f in enumerate(forms):
        d = r["ld"][f]["mean_term"]
        cells = {abc: r["cells"][f"{f}|abc={abc}"] for abc in ("000", "001", "010", "011", "100", "101", "110", "111")}
        mu = float(np.mean([c["ld"] for c in cells.values()]))
        g1, g2 = f.split(">")
        for abc, c in cells.items():
            x = mu + sum(d[role] * (-1.0) ** int(bit) for role, bit in zip("abc", abc))
            y = c["ld"]; lim = max(lim, abs(x), abs(y))
            ax.scatter([x], [y], s=46, marker="o" if fi == 0 else "s", facecolors=CAT[fi] if c["answer"] == 1 else "white",
                       edgecolors=CAT[fi], linewidths=1.6, zorder=3)
            if (y > 0) != (c["answer"] == 1) or c["right"] < 0.7:
                notes.append((y, x, f"{g2}({g1}(a, b), c)\na, b, c = {abc[0]}, {abc[1]}, {abc[2]}\nanswer {c['answer']}, right in {c['right']:.2f}", CAT[fi]))
        ax.scatter([], [], s=46, marker="o" if fi == 0 else "s", facecolors=CAT[fi], edgecolors=CAT[fi], linewidths=1.6,
                   label=f"{g2}({g1}(a, b), c), circuit's answer 1")
        ax.scatter([], [], s=46, marker="o" if fi == 0 else "s", facecolors="white", edgecolors=CAT[fi], linewidths=1.6,
                   label=f"{g2}({g1}(a, b), c), circuit's answer 0")
    lim = np.ceil(lim * 2) / 2 + 0.25
    ax.plot([-lim, lim], [-lim, lim], color=AXIS, linewidth=0.8, zorder=1)
    ax.axhline(0, color=INK2, linewidth=0.8, zorder=1)
    ax.set_xlim(-lim, lim); ax.set_ylim(-lim, lim)
    # the cells that the model gets wrong in more than 0.3 of the prompts, labelled away from the cluster near zero
    spots = [(0.03, 0.97, "left", "top"), (0.03, 0.70, "left", "top"), (0.97, 0.26, "right", "bottom"), (0.97, 0.03, "right", "bottom")]
    for (y, x, text, col), (tx, ty, ha, va) in zip(sorted(notes, reverse=True), spots):
        ax.annotate(text, (x, y), xycoords="data", xytext=(tx, ty), textcoords="axes fraction", ha=ha, va=va, fontsize=7.2, color=col,
                    arrowprops=dict(arrowstyle="-", color=col, linewidth=0.7, shrinkA=2, shrinkB=4,
                                    relpos=(1.0, 0.5) if ha == "left" else (0.0, 0.5)), zorder=4)
    ax.set_xlabel("mean plus the three single-input terms"); ax.set_ylabel("mean logit difference of the cell")
    ax.set_title("The eight assignments of each form")
    hl, ll = ax.get_legend_handles_labels()
    fig.subplots_adjust(left=0.065, right=0.99, top=0.88, bottom=0.33, wspace=0.27)
    fig.legend(hb, lb, loc="lower left", bbox_to_anchor=(0.06, 0.06), ncol=2, fontsize=8)
    fig.legend(hl, ll, loc="lower left", bbox_to_anchor=(0.66, 0.0), ncol=2, fontsize=7.5, columnspacing=1.0, handletextpad=0.3)
    save(fig, out)


def lm_roles(sym="lm_anova_coder3b_allcells", asym="lm_anova_coder3b_asym", out="lm_roles.png", gates=(("AND", 0), ("XOR", 0), ("GT", 1))):
    """One-gate circuits.  The term of an operand's own value at the last prompt token, compared between two gate lines:
    same input line or another one, named in the same operand slot or in the other."""
    R = [load(f"{sym}.json"), load(f"{asym}.json") if have(f"{asym}.json") else None]
    gates = [(g, k) for g, k in gates if R[k] is not None and g in R[k].get("roles", {})]
    fig, axes = plt.subplots(1, len(gates), figsize=(3.75 * len(gates), 3.9), sharey=True)
    axes = np.atleast_1d(axes)
    rows = [("same_line_same_slot", "same input line, same slot", CAT[0], "-"),
            ("same_line_other_slot", "same input line, other slot", CAT[0], (0, (4, 2))),
            ("other_line_same_slot", "another input line, same slot", CAT[1], "-"),
            ("other_line_other_slot", "another input line, other slot", CAT[1], (0, (4, 2)))]
    titles = {"GT": "GT (first and not second)"}
    for ax, (g, k) in zip(axes, gates):
        e = R[k]["roles"][g]; xs = np.arange(len(e[rows[0][0]]))
        ax.axhline(0, color=AXIS, linewidth=0.8)
        for key, lab, c, ls in rows:
            ax.plot(xs[2:], np.array(e[key])[2:], color=c, linestyle=ls, linewidth=2.0, label=lab)
        ax.set_xlim(2, len(xs) - 1); ax.set_ylim(-0.45, 1.05); ax.set_xlabel("layer"); ax.set_title(titles.get(g, g))
    axes[0].set_ylabel("cosine between the two terms")
    axes[len(axes) // 2].legend(loc="upper center", bbox_to_anchor=(0.5, -0.17), ncol=2, fontsize=8,
                                title="an operand's own term in two gate lines", title_fontsize=8)
    fig.tight_layout()
    save(fig, out)


def lm_lines(name="lm_operands_coder3b_allcells", out="lm_lines.png"):
    """One-gate circuits, last prompt token: is the value of every input written along one direction, or along one
    per named variable?  Left: the inner product of the value effects of two different input lines, as a share of the
    inner product of two effects of the same line (1: one direction for all; 0: one per variable), and the same for
    one line in the two operand slots.  Right: an input the gate does not use."""
    r = load(f"{name}.json"); L = r["lines"]
    gates = [g for g in ("AND", "OR", "XOR", "GT", "LT") if any(k.startswith(g + "|") for k in L)]
    layers = sorted({int(k.split("|")[1]) for k in L})
    get = lambda g, key: [L[f"{g}|{l}"][key] for l in layers]
    fig, axes = plt.subplots(1, 2, figsize=(10.6, 3.6))
    ax = axes[0]
    for i, g in enumerate(gates):
        ax.plot(layers, get(g, "other_line"), marker="o", markersize=4, color=CAT[i], label=f"two different input lines, {g} circuits")
    ax.plot(layers, np.mean([get(g, "other_slot") for g in gates], axis=0), color=GRAY, linestyle=(0, (4, 3)),
            label="one line as first and as second operand (mean of the gates)")
    ax.axhline(0, color=AXIS, linewidth=0.8)
    ax.set_ylim(-0.1, 1.2); ax.set_xlabel("layer"); ax.set_ylabel("shared part of the two value effects")
    ax.set_title("Each input line has a value direction of its own at the\nanswer token; the directions merge in the later layers")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.2), ncol=1, fontsize=8)
    ax = axes[1]
    for i, g in enumerate(gates):
        ax.plot(layers, get(g, "len_unused_over_operand"), marker="o", markersize=4, color=CAT[i], label=f"length, {g} circuits")
    ax.plot(layers, np.mean([get(g, "cos_operand_unused_same_line") for g in gates], axis=0), color=INK2, linestyle=(0, (4, 3)),
            label="cosine with the same line's effect as an operand (mean of the gates)")
    ax.axhline(0, color=AXIS, linewidth=0.8)
    ax.set_ylim(-0.1, 1.3); ax.set_xlabel("layer"); ax.set_ylabel("ratio to an operand's effect")
    ax.set_title("An input the gate does not use: the same direction,\nand a shorter effect from about layer 22")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.2), ncol=1, fontsize=8)
    fig.tight_layout()
    save(fig, out)


def lm_anova(name="lm_anova_coder3b_allcells", out="lm_anova.png", gate="XOR"):
    """One-gate circuits.  Left: the last prompt token's state as an exact sum of terms, one per subset of the four
    inputs; share of the variance over the 16 input assignments by kind of subset and layer.  Right: the same for the
    model's logit difference, beside what a model that computed the gate from its two operands would give."""
    r = load(f"{name}.json")
    NL = r["n_layers"]; xs = list(range(NL))
    kinds = [("x", "first operand alone", CAT[0]), ("y", "second operand alone", "#84b9f3"),
             ("xy", "the two operands together", CAT[1]), ("unused", "an unused input alone", GRAY),
             ("op_un", "an operand with an unused input", CAT[3]), ("un_un", "the two unused inputs together", "#d9d9d9"),
             ("higher", "three or four inputs", "#bdbdbd")]
    fig, axes = plt.subplots(1, 2, figsize=(10.8, 3.9), gridspec_kw={"width_ratios": [1.15, 1]})
    ax = axes[0]
    e = r["act"][gate]["share"]
    ax.stackplot(xs, [e[k] for k, _, _ in kinds], colors=[c for _, _, c in kinds], labels=[l for _, l, _ in kinds],
                 edgecolor=SURFACE, linewidth=0.8)
    ax.set_xlim(0, NL - 1); ax.set_ylim(0, 1); ax.set_xlabel("layer"); ax.set_ylabel("share of the variance")
    ax.set_title(f"{gate} circuits, state at the answer token: one term per input,\nthen the operands grow and their joint term appears")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.17), ncol=2, fontsize=8)
    ax = axes[1]
    gates = [g for g in ("AND", "OR", "XOR", "GT", "LT") if g in r["ld"]]
    ideal = {g: {"x": 1 / 3, "y": 1 / 3, "xy": 1 / 3} for g in ("AND", "OR", "GT", "LT")}; ideal["XOR"] = {"xy": 1.0}
    ypos, labels = [], []
    for gi, g in enumerate(gates):
        for row, (src, lab) in enumerate(((r["ld"][g]["share_pooled"], f"{g}: the model"), (ideal[g], f"{g}: the gate itself"))):
            y0 = gi * 2.6 + row
            left = 0.0
            for k, _, c in kinds:
                v = src.get(k, 0.0)
                if v > 0:
                    ax.barh(y0, v, left=left, color=c, edgecolor=SURFACE, height=0.8, alpha=1.0 if row == 0 else 0.45)
                    if v >= 0.07:
                        ax.text(left + v / 2, y0, f"{v:.2f}", ha="center", va="center", fontsize=7,
                                color=SURFACE if k in ("x", "xy") and row == 0 else INK)
                    left += v
            ypos.append(y0); labels.append(lab)
    ax.set_yticks(ypos); ax.set_yticklabels(labels); ax.invert_yaxis(); ax.set_xlim(0, 1); ax.grid(axis="y", visible=False)
    ax.set_xlabel("share of the variance of the logit difference")
    ax.set_title("What the answer depends on (same colours; pale rows: the gate itself)")
    fig.tight_layout()
    save(fig, out)


GATE_TRUTH = {"AND": lambda x, y: x & y, "OR": lambda x, y: x | y, "XOR": lambda x, y: x ^ y,
              "GT": lambda x, y: x & (1 - y), "LT": lambda x, y: (1 - x) & y}
GATE_TEXT = {"AND": "AND", "OR": "OR", "XOR": "XOR", "GT": "GT  (x and not y)", "LT": "LT  (not x and y)"}


def cell_layout(G):
    """Positions of the four cells (0,0), (0,1), (1,0), (1,1) in their two principal axes, from the inner products
    G of the three differences to the cell (0,0), and the share of the squared distances those two axes hold."""
    P = np.zeros((4, 4)); P[1:, 1:] = np.array(G)          # inner products with the cell (0,0) at the origin
    J = np.eye(4) - 0.25                                   # centre on the mean of the four cells
    w, V = np.linalg.eigh(J @ P @ J)
    order = np.argsort(-w); w, V = w[order], V[:, order]
    X = V[:, :2] * np.sqrt(np.maximum(w[:2], 0))
    return X, float(np.maximum(w[:2], 0).sum() / np.maximum(w, 0).sum())


def lm_cells(name="lm_operands_coder3b_asym_cells", out="lm_cells.png", layer=24, gates=None):
    """The four truth-table cells at the last prompt token, one panel per gate: a count of the operands puts
    (0,1) and (1,0) on the same spot, half-way between (0,0) and (1,1); two separate variables make a parallelogram."""
    r = load(f"{name}.json")
    gates = gates or [g for g in r["acc_by_gate"] if f"{g}|{layer}" in r["geometry"]]
    fig, axes = plt.subplots(1, len(gates), figsize=(2.35 * len(gates), 2.9))
    axes = np.atleast_1d(axes)
    cells = [(0, 0), (0, 1), (1, 0), (1, 1)]
    lim = 0
    lay = {}
    for g in gates:
        X, share = cell_layout(r["geometry"][f"{g}|{layer}"]["gram"])
        if X[3, 0] < X[0, 0]:          # (1,1) to the right of (0,0)
            X[:, 0] *= -1
        if X[2, 1] < X[1, 1]:          # (1,0) above (0,1)
            X[:, 1] *= -1
        lay[g] = (X, share); lim = max(lim, np.abs(X).max())
    for ax, g in zip(axes, gates):
        X, share = lay[g]
        for a, b in ((0, 1), (0, 2), (1, 3), (2, 3)):       # the edges along which one operand changes
            ax.plot(X[[a, b], 0], X[[a, b], 1], color=AXIS, lw=1.2, zorder=1, marker="")
        for k, (cx, cy) in enumerate(cells):
            one = GATE_TRUTH[g](cx, cy)
            ax.scatter(X[k, 0], X[k, 1], s=62, color=CAT[0] if one else SURFACE, edgecolor=CAT[0] if one else INK2, linewidth=1.4, zorder=3)
        # labels pushed away from the centre, and apart when two cells coincide
        for k, (cx, cy) in enumerate(cells):
            dx, dy = X[k] / max(np.linalg.norm(X[k]), 1e-9)
            off = np.array([dx, dy]) * 13
            near = [j for j in range(4) if j != k and np.linalg.norm(X[j] - X[k]) < 0.22 * lim]
            if near:                    # two cells on the same spot: one label above, one below
                off = np.array([0, 13 if k > near[0] else -13])
            ax.annotate(f"({cx},{cy})", X[k], xytext=off, textcoords="offset points", ha="center", va="center", fontsize=7.5, color=INK)
        ax.set_xlim(-1.45 * lim, 1.45 * lim); ax.set_ylim(-1.45 * lim, 1.45 * lim); ax.set_aspect("equal")
        ax.set_xticks([]); ax.set_yticks([]); ax.grid(False)
        for sp in ax.spines.values():
            sp.set_visible(False)
        v = r["geometry"][f"{g}|{layer}"]
        ax.set_title(GATE_TEXT[g], fontsize=9)
        ax.set_xlabel(f"cosine of the two\noperands' effects {v['cos_free']:+.2f}", fontsize=7.5)
    from matplotlib.lines import Line2D
    fig.legend(handles=[Line2D([], [], marker="o", ls="", markerfacecolor=CAT[0], markeredgecolor=CAT[0], label="cells where the gate is 1"),
                        Line2D([], [], marker="o", ls="", markerfacecolor=SURFACE, markeredgecolor=INK2, label="cells where the gate is 0")],
               loc="lower center", ncol=2, bbox_to_anchor=(0.5, -0.09), fontsize=8)
    fig.suptitle(f"Pretrained LM, depth 1: where the four cells (x, y) of the gate's truth table sit at the last prompt token, layer {layer}",
                 x=0.01, ha="left", fontweight="bold", fontsize=9.5)
    save(fig, out)


def lm_inplace(name="lm_inplace_coder3b_andor", out="lm_inplace.png"):
    """The middle gate's line, edited alone: shift of the logit difference in the direction of the gate's change,
    when the circuit says the answer changes and when it says the answer stays."""
    r = load(f"{name}.json")
    conds = [(None, "between the\ntwo prompts"), ("full_line", "whole line from\nthe flipped run"),
             ("dir_sites", "one coordinate\nfrom the flipped run"), ("mean_sites", "one coordinate\nto the class mean"),
             ("perp_sites", "everything except\nthe coordinate"), ("rand_sites", "random coordinate,\nmoved as far")]
    fig, ax = plt.subplots(figsize=(8.8, 3.3))
    x = np.arange(len(conds)); w = 0.36
    for n, (case, lab) in enumerate((("flip", "the circuit says the answer changes"), ("same", "the circuit says the answer stays"))):
        sel = [q for q in r["records"] if q["gate"] == "mid" and q["case"] == case]
        sg = np.array([q["val_src"]["mid"] - q["val_base"]["mid"] for q in sel], float)
        means, errs = [], []
        for k, _ in conds:
            d = np.array([(q["ld_src"] - q["ld_base"]) if k is None else q["dld"][k] for q in sel]) * sg
            means.append(d.mean()); errs.append(d.std() / np.sqrt(len(d)))
        xs = x + (n - 0.5) * w
        ax.bar(xs, means, width=w * 0.94, color=CAT[n], label=f"{lab} ({len(sel)} pairs)")
        ax.errorbar(xs, means, yerr=errs, fmt="none", ecolor=INK, elinewidth=0.9, capsize=2)
        for xi, v, e in zip(xs, means, errs):
            ax.text(xi, max(v, 0) + e + 0.03, f"{v:+.2f}", ha="center", fontsize=7.5, color=INK)
    ax.set_xticks(x); ax.set_xticklabels([lab for _, lab in conds], fontsize=7.5)
    ax.grid(axis="x", visible=False); ax.axhline(0, color=AXIS, lw=1)
    ax.set_ylim(-0.12, 1.95)
    ax.set_ylabel("shift of the logit difference\nin the direction of the gate's change")
    ax.set_title("Pretrained LM, depth-2 AND/OR circuits: the middle gate's line edited alone")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.27), ncol=2, fontsize=8)
    save(fig, out)


# ------------------------------------------------------------------------------------------- trained small model

def _layers(n):
    return list(range(-1, n)), ["emb"] + [str(l) for l in range(n)]


def tiny_behavior(tag="tiny_L8", out=None):
    b = load(f"{tag}_behavior.json")
    depths = sorted(int(k.split("|")[1]) for k in b if k.startswith("depth|"))
    depths = [d for d in depths if b[f"depth|{d}"][1] >= 30]
    fig, axes = plt.subplots(1, 2, figsize=(9.4, 2.9))
    series = [("all gates", [b[f"depth|{d}"][0] for d in depths], INK)]
    for n, kind in enumerate(["AND", "OR", "XOR"]):
        series.append((kind, [b.get(f"depth_kind|{d}|{kind}", [np.nan, 0])[0] for d in depths], n, {"lw": 1.4, "ms": 4.5}))
    lines(axes[0], depths, series, "Accuracy by depth of the queried gate", "accuracy", xlabel="depth", ylim=(0.45, 1.02))
    floor = b.get("guess|gate_word", [0.5])[0]          # best guess from the gate word alone
    for ax in axes:
        ax.axhline(floor, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
        ax.text(depths[-1], floor - 0.035, f"guess from the gate word {floor:.2f}", fontsize=7, color=INK2, ha="right")
    # split by eager depth: is the gate decided before its deepest operand is known?
    early = [np.average([b[k][0] for k in b if k.startswith(f"depth_eager|{d}|") and int(k.split("|")[2]) < d] or [np.nan],
                        weights=[b[k][1] for k in b if k.startswith(f"depth_eager|{d}|") and int(k.split("|")[2]) < d] or None)
             for d in depths]
    full = [b.get(f"depth_eager|{d}|{d}", [np.nan, 0])[0] for d in depths]
    lines(axes[1], depths, [("value needs the deepest operand", full, 0), ("value decided by a shallower operand", early, 1)],
          "Same, split by whether the gate short-circuits", "accuracy", xlabel="depth", ylim=(0.45, 1.02))
    fig.tight_layout()
    save(fig, out or f"{tag}_behavior.png")


def tiny_trace(tag="tiny_L8", out=None, max_depth=5):
    t = load(f"{tag}_trace.json")
    L = max(int(k.split("|")[2]) for k in t if not k.startswith("D")) + 1
    layers, lt = _layers(L)

    def agg(prefixes, role):
        tot, n = np.zeros(len(layers)), 0
        for k, (v, c) in t.items():
            if k.startswith("D"):
                continue
            lab, r, l = k.split("|")
            if r == role and any(lab == p or (p.endswith("*") and lab.startswith(p[:-1])) for p in prefixes):
                tot[int(l) + 1] += v * c
                if int(l) == 0:
                    n += c
        return (tot / n if n else np.full(len(layers), np.nan)), n

    rows = [("flipped input · value", ["flipped"], "val"), ("flipped input · newline", ["flipped"], "nl")]
    for d in range(1, max_depth + 1):
        for role, rn in (("arg1", "operand 1"), ("arg2", "operand 2"), ("nl", "newline")):
            rows.append((f"depth-{d} gate on the path · {rn}", [f"path{d}"], role))
    for role, rn in (("arg1", "operand 1"), ("arg2", "operand 2"), ("nl", "newline")):
        rows.append((f"last gate · {rn}", ["out*"], role))
    for role, rn in (("arg2", "operand 2"), ("nl", "newline")):
        rows.append((f"gates off the path · {rn}", ["off*"], role))
    M, names = [], []
    for name, pre, role in rows:
        m, n = agg(pre, role)
        if n >= 10:
            M.append(m); names.append(f"{name}  (n={n})")
    fig, ax = plt.subplots(figsize=(7.6, 0.26 * len(M) + 1.3))
    im = heat(ax, M, lt, names, "Trained small model: where does a flipped input's information travel?", vmin=0, vmax=1)
    ax.set_xlabel("layer at which the flipped run's residual stream is patched in")
    cb = fig.colorbar(im, ax=ax, fraction=0.03, pad=0.01)
    cb.set_label("share of the answer shift recovered", color=INK2); cb.outline.set_visible(False)
    save(fig, out or f"{tag}_trace.png")


def tiny_probe(tag="tiny_L8", out=None, max_depth=7):
    p = load(f"{tag}_probe.json")
    L = max(int(k.split("|")[2]) for k in p) + 1
    layers, lt = _layers(L)
    panels = [("nl", "own", None, "All gates: value at the gate line's newline"),
              ("nl", "own", "XOR", "XOR gates only (a probe cannot compute these itself)"),
              ("arg2", "ref", None, "Value of the 2nd operand, read at its token on the gate line"),
              ("arg2", "own", "XOR", "XOR gates only: gate's value at the 2nd operand token")]
    fig, axes = plt.subplots(2, 2, figsize=(11.0, 6.0))
    for ax, (role, tg, kind, title) in zip(axes.ravel(), panels):
        if kind is None:
            depths = sorted({int(d) for l in layers for d in p[f"{role}|{tg}|{l}"]["by_depth"]})
            depths = [d for d in depths if d <= max_depth]
            M = [[p[f"{role}|{tg}|{l}"]["by_depth"].get(str(d), [np.nan])[0] for l in layers] for d in depths]
        else:
            depths = sorted({int(k.split("|")[0]) for l in layers for k in p[f"{role}|{tg}|{l}"].get("by_depth_kind", {})
                             if k.endswith("|" + kind)})
            depths = [d for d in depths if d <= max_depth]
            M = [[p[f"{role}|{tg}|{l}"]["by_depth_kind"].get(f"{d}|{kind}", [np.nan])[0] for l in layers] for d in depths]
        heat(ax, M, lt, depths, title)
        ax.set_ylabel("depth of the variable")
    fig.suptitle("Held-out accuracy of linear probes, by layer and by depth of the variable read", x=0.01, ha="left",
                 fontweight="bold")
    fig.tight_layout()
    save(fig, out or f"{tag}_probe.png")


def tiny_sweep(tag="tiny_L8", out=None, site="nl"):
    s = load(f"{tag}_sweep.json")
    L = max(int(k.split("|")[-1]) for k in s if k.count("|") == 3) + 1
    layers, lt = _layers(L)
    cats = [("self", "the gate itself"), ("flip", "descendants that should flip"),
            ("desc_same", "descendants that should not flip"), ("unrelated", "gates not computed from it")]
    modes = [("full", "whole vector swapped in"), ("dir", "one direction: coordinate swapped in"),
             ("perp", "everything but that direction"), ("rand", "random direction, same shift")]
    fig, axes = plt.subplots(1, 4, figsize=(12.4, 3.0), sharey=True)
    for ax, (cat, title) in zip(axes, cats):
        series = [(lab, [s[f"gate|{site}|{mode}|{l}"].get(cat, [np.nan])[0] for l in layers], n)
                  for n, (mode, lab) in enumerate(modes) if f"gate|{site}|{mode}|0" in s]
        lines(ax, layers, series, title, "readouts equal to the counterfactual" if ax is axes[0] else "",
              xticklabels=lt, legend=False, ylim=(-0.03, 1.03))
        base = s["gate|none"].get(cat, [np.nan])[0]
        ax.axhline(base, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
        ax.annotate("no intervention", (layers[-1], base), xytext=(0, 4 if base < 0.5 else -9), textcoords="offset points",
                    fontsize=7, color=INK2, ha="right")
        ax.set_xlabel("layer of the intervention")
    axes[0].legend(loc="center left", fontsize=7.5)
    fig.tight_layout()
    save(fig, out or f"{tag}_sweep_{site}.png")


def tiny_sweep_depth(tag="tiny_L8", out=None, site="nl"):
    s = load(f"{tag}_sweep.json")
    L = max(int(k.split("|")[-1]) for k in s if k.count("|") == 3) + 1
    layers, lt = _layers(L)
    fig, axes = plt.subplots(1, 2, figsize=(10.0, 3.0), sharey=True)
    for ax, mode in zip(axes, ["full", "dir"]):
        depths = sorted({int(k.split("|")[1]) for k in s[f"gate|{site}|{mode}|0"] if k.startswith("flip|") and "dist" not in k})
        depths = [d for d in depths if s[f"gate|{site}|{mode}|0"][f"flip|{d}"][1] >= 25]
        M = [[s[f"gate|{site}|{mode}|{l}"].get(f"flip|{d}", [np.nan])[0] for l in layers] for d in depths]
        heat(ax, M, lt, depths, {"full": "Whole vector swapped in", "dir": "One coordinate swapped in"}[mode], vmin=0, vmax=1,
             xlabel="layer of the intervention")
        ax.set_ylabel("depth of the intervened gate")
    fig.suptitle("Descendants that should flip, do flip: by layer and by depth of the intervened gate", x=0.01, ha="left",
                 fontweight="bold")
    fig.tight_layout()
    save(fig, out or f"{tag}_sweep_depth_{site}.png")


def tiny_readoff(tag="tiny_L8", out=None):
    r = load(f"{tag}_readoff.json")
    L = max(int(k.split("|")[0]) for k in r) + 1
    fig, axes = plt.subplots(1, 3, figsize=(12.0, 3.2), sharey=True)
    for ax, (cat, title, col) in zip(axes, [("flip", "Descendants that should flip:\nlinear readoff equals the counterfactual", 0),
                                            ("desc_same", "Descendants that should not flip:\nreadoff equals the counterfactual", 0),
                                            ("unrelated", "Unrelated gates:\nreadoff equals the counterfactual", 0)]):
        M = [[r.get(f"{li}|{cat}|{lr}", [np.nan])[col] for lr in range(L)] for li in range(L)]
        heat(ax, M, list(range(L)), list(range(L)), title, vmin=0, vmax=1, xlabel="layer at which the other gate is read")
        ax.set_ylabel("layer of the intervention")
    fig.tight_layout()
    save(fig, out or f"{tag}_readoff.png")


def tiny_geometry(tag="tiny_L8", out=None, site="nl"):
    g = load(f"{tag}_geometry.json")
    L = len(g["layer_cos"][site]) - 1
    layers, lt = _layers(L)
    fig, axes = plt.subplots(1, 3, figsize=(12.6, 3.3))
    heat(axes[0], g["layer_cos"][site], lt, lt, "Cosine between layers of the value direction", vmin=-1, vmax=1, cmap=DIV, fs=5.5)
    axes[0].set_ylabel("layer")
    dc = g["depth_cos"][site]
    depths = [d for d in dc["depths"] if d <= 7]
    heat(axes[1], [dc["cos_with_pooled"][str(d)] for d in depths], lt, depths,
         "Cosine of each depth's direction with the pooled one", vmin=-1, vmax=1, cmap=DIV)
    axes[1].set_ylabel("depth of the gates")
    ra = g["readoff_acc"][site]
    depths = sorted(int(k.split("|")[1]) for k in ra if k.startswith("depth|") and ra[k][1] >= 30 and int(k.split("|")[1]) >= 1)
    heat(axes[2], [ra[f"depth|{d}"][0] for d in depths], lt, depths, "Accuracy of the single pooled readoff direction")
    axes[2].set_ylabel("depth of the gates")
    fig.tight_layout()
    save(fig, out or f"{tag}_geometry_{site}.png")


def tiny_edge(tag="tiny_L8", out=None):
    e = load(f"{tag}_edge.json")
    L = max(int(k.split("|")[1]) for k in e if "|" in k) + 1
    layers, lt = _layers(L)
    cats = [("self_flip", "the reading gate (should flip)"), ("flip", "its descendants (should flip)"),
            ("edge_vs_node", "gates that tell edge from node"), ("unrelated", "unrelated gates")]
    fig, axes = plt.subplots(1, 4, figsize=(12.4, 2.9), sharey=True)
    for ax, (cat, title) in zip(axes, cats):
        series = [(lab, [e[f"{mode}|{l}"].get(cat, [np.nan])[0] for l in layers], n)
                  for n, (mode, lab) in enumerate([("full", "whole vector swapped in"), ("dir", "one coordinate swapped in"),
                                                   ("mean", "one coordinate moved to the other class mean")])]
        lines(ax, layers, series, title, "readouts equal to the edge counterfactual" if ax is axes[0] else "", xticklabels=lt,
              legend=False, ylim=(-0.03, 1.03))
        base = e["none"].get(cat, [np.nan])[0]
        ax.axhline(base, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
        ax.set_xlabel("layer of the intervention")
    axes[0].legend(loc="upper left", fontsize=7.5)
    fig.tight_layout()
    save(fig, out or f"{tag}_edge.png")


def tiny_das(tag="tiny_L8", out=None):
    d = load(f"{tag}_das.json")
    layers = sorted(int(k) for k in d)
    fig, axes = plt.subplots(1, 2, figsize=(8.6, 2.8))
    lines(axes[0], layers, [("learned direction", [d[str(l)]["das"].get("flip", [np.nan])[0] for l in layers], 0),
                            ("class-mean direction", [d[str(l)]["meandiff"].get("flip", [np.nan])[0] for l in layers], 1)],
          "Descendants that should flip, do flip", "share (held-out cases)", ylim=(-0.03, 1.03))
    lines(axes[1], layers, [("cosine", [abs(d[str(l)]["cos"]) for l in layers], 0)],
          "|cosine| between the two directions", "", ylim=(-0.03, 1.03), legend=False)
    fig.tight_layout()
    save(fig, out or f"{tag}_das.png")


def tiny_wavefront(tag="tiny_L8", out=None, max_depth=5):
    """When does a variable's value arrive?  Left: at the places where it is used (one fixed direction per layer).
    Right: at the end of the line that defines it (linear probe; XOR gates only, which a probe cannot compute)."""
    e = load(f"{tag}_edge_readoff.json"); p = load(f"{tag}_probe.json")
    L = len(e["acc"]["all"][0]) - 2          # the last layer of a circuit token is read by nothing and is left out
    layers, lt = _layers(L)
    fig, axes = plt.subplots(1, 2, figsize=(12.4, 3.3))
    depths = [d for d in range(0, max_depth + 1) if f"dep|{d}" in e["acc"]]
    heat(axes[0], [e["acc"][f"dep|{d}"][0][:L + 1] for d in depths], lt,
         [("input" if d == 0 else f"depth-{d} gate") + f"  (n={e['acc'][f'dep|{d}'][1]})" for d in depths],
         "Where the variable is used (its token on a later gate's line):\naccuracy of one fixed readoff direction per layer")
    axes[0].set_ylabel("variable that the token refers to")
    dk = sorted({int(k.split("|")[0]) for l in layers for k in p[f"nl|own|{l}"]["by_depth_kind"] if k.endswith("|XOR")})
    dk = [d for d in dk if d <= max_depth]
    heat(axes[1], [[p[f"nl|own|{l}"]["by_depth_kind"].get(f"{d}|XOR", [np.nan])[0] for l in layers] for d in dk], lt,
         [f"depth-{d} XOR gate  (n={p['nl|own|0']['by_depth_kind'][f'{d}|XOR'][1]})" for d in dk],
         "Where the variable is defined (the newline of its own line):\nheld-out accuracy of a linear probe")
    axes[1].set_ylabel("variable defined on the line")
    fig.tight_layout()
    save(fig, out or f"{tag}_wavefront.png")


def tiny_interventions(tag="tiny_L8", out=None, l0=3):
    """One coordinate at a use site, held from layer l0 on: do the model's answers follow the circuit's counterfactual?"""
    big = have(f"{tag}_routes_big.json")
    r = load(f"{tag}_routes_big.json" if big else f"{tag}_routes.json")
    cats = [("self_flip", "the reading gate,\nwhen it should flip"), ("flip", "gates computed from it,\nwhen they should flip"),
            ("self_same", "the reading gate,\nwhen it should stay"), ("desc_same", "gates computed from it,\nwhen they should stay"),
            ("unrelated", "gates not computed\nfrom it")]
    modes = [("full", "whole vector taken from a run with the other value", GRAY),
             ("mean", "one coordinate set to the other value's mean", CAT[0]),
             ("dir", "one coordinate taken from that run", CAT[1]),
             ("perp", "everything except that coordinate", CAT[2]), ("rand", "a random coordinate, moved as far", CAT[3])]
    if f"edge|noise|{l0}" in r:
        modes.append(("noise", "the token replaced by a random vector of the same norm", "#9b8ac4"))
    fig, ax = plt.subplots(figsize=(11.2, 3.5))
    x = np.arange(len(cats)); w = 0.8 / len(modes) - 0.012
    for n, (mode, lab, col) in enumerate(modes):
        vals = [r[f"edge|{mode}|{l0}"].get(c, [np.nan])[0] for c, _ in cats]
        xs = x + (n - (len(modes) - 1) / 2) * (w + 0.012)
        ax.bar(xs, vals, width=w, color=col, label=lab)
        for xi, v in zip(xs, vals):
            ax.text(xi, v + 0.015, f"{v:.2f}", ha="center", va="bottom", fontsize=5.8, color=INK)
    ax.set_xticks(x); ax.set_xticklabels([c for _, c in cats], fontsize=8); ax.set_ylim(0, 1.12); ax.grid(axis="x", visible=False)
    ax.set_ylabel("answers equal to the circuit's counterfactual")
    ax.set_title("Changing what one gate sees of one operand, at that operand's token on the gate's line"
                 + (f" ({r['n_edits']:,} edits)" if "n_edits" in r else ""))
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.2), ncol=2, fontsize=7.5)
    save(fig, out or f"{tag}_interventions.png")


def tiny_interventions_depth(tag="tiny_L8", out=None, max_depth=5):
    """The reading gate flips when it should: by depth of the operand, for the held edits."""
    big = have(f"{tag}_routes_big.json")
    r = load(f"{tag}_routes_big.json" if big else f"{tag}_routes.json")
    depths = list(range(0, (max_depth if big else 4) + 1))
    fig, ax = plt.subplots(figsize=(5.6, 3.0))
    series = []
    for n, (key, lab) in enumerate([("edge|mean|3", "one coordinate set to the other value's mean"),
                                    ("edge|dir|3", "one coordinate from a run with the other value"),
                                    ("edge|perp|3", "everything except that coordinate"),
                                    ("edge|rand|3", "a random coordinate, moved as far")]):
        series.append((lab, [r[key].get(f"self_flip|dep|{d}", [np.nan])[0] for d in depths], n))
    series.append(("whole vector from that run", [r["edge|full|3"].get(f"self_flip|dep|{d}", [np.nan])[0] for d in depths], INK2,
                   {"lw": 1.2, "ls": (0, (6, 4)), "ms": 0}))
    lines(ax, depths, series, "The reading gate flips when it should, by depth of the operand", "share of cases",
          xlabel="depth of the operand whose seen value is changed (0 = input); number of cases in brackets",
          xticklabels=[f"{d}\n({r['edge|mean|3'].get(f'self_flip|dep|{d}', [0, 0])[1]})" for d in depths],
          ylim=(-0.03, 1.05), legend=False)
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.36), ncol=1, fontsize=7.5)
    save(fig, out or f"{tag}_interventions_depth.png")


def tiny_where(tag="tiny_L8", out=None):
    """Readable is not the same as used: the end of the defining line against the operand tokens."""
    r = load(f"{tag}_routes.json"); p = load(f"{tag}_probe.json")
    L = max(int(k.split("|")[2]) for k in p)   # without the last layer, which nothing reads at a circuit token
    layers, lt = _layers(L)
    fig, axes = plt.subplots(1, 2, figsize=(11.0, 3.4), gridspec_kw={"width_ratios": [1, 1]})
    ax = axes[0]
    labels = ["the newline that ends\nthe gate's line", "the two operand tokens\non the gate's line", "the gate's whole line"]
    keys = ["node|nl|full|-1", "node|arg1+arg2|full|-1", "node|name+gate+arg1+arg2+nl|full|-1"]
    y = np.arange(len(labels))[::-1]
    for n, (cat, lab) in enumerate([("self", "the gate's own answer"), ("flip", "answers of gates computed from it")]):
        vals = [r[k].get(cat, [np.nan])[0] for k in keys]
        off = 0.19 if n == 0 else -0.19
        ax.barh(y + off, vals, height=0.34, color=CAT[n], label=lab)
        for yi, v in zip(y, vals):
            ax.text(v + 0.015, yi + off, f"{v:.2f}", va="center", fontsize=7.5, color=INK)
    ax.set_yticks(y); ax.set_yticklabels(labels); ax.set_xlim(0, 1.1); ax.grid(axis="y", visible=False)
    ax.set_title("Tokens of a gate's line replaced, at all layers, by a run\nin which the gate has the other value")
    ax.set_xlabel("answers that should flip and do")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.2), ncol=2, fontsize=7.5)
    ax = axes[1]
    series = [(f"a linear probe reads the gate's value there (depth-{d} XOR gates)",
               [p[f"nl|own|{l}"]["by_depth_kind"].get(f"{d}|XOR", [np.nan])[0] for l in layers], n) for n, d in enumerate([1, 2])]
    series.append(("answers of gates computed from it follow, when the newline is\nreplaced from that layer on",
                   [r[f"node|nl|full|{l}"].get("flip", [np.nan])[0] for l in layers], 2))
    lines(ax, layers, series, "The newline of a gate's own line:\nthe value can be read there, but is hardly used", "share",
          xticklabels=lt, ylim=(-0.03, 1.05), legend=False)
    ax.axhline(0.5, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
    ax.text(layers[-1], 0.41, "chance for the probe", fontsize=7, color=INK2, ha="right")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.2), ncol=1, fontsize=7.5)
    fig.tight_layout()
    save(fig, out or f"{tag}_where.png")


def tiny_downstream(tag="tiny_L8", out=None):
    """After the held one-coordinate edit of one edge: do the readoffs at later use sites move as the circuit says?"""
    e = load(f"{tag}_edge_readoff.json")["interv"]["3"]
    L = len(e["ref_flip"][0]) - 2          # layers 0 to 6: the last layer of a circuit token is read by nothing
    layers = list(range(L))
    fig, ax = plt.subplots(figsize=(6.6, 3.1))
    series = []
    for n, (k, lab) in enumerate([("ref_flip|dep|1", "refers to a depth-1 gate that should flip"),
                                  ("ref_flip|dep|2", "refers to a depth-2 gate that should flip"),
                                  ("ref_flip|dep|3", "refers to a depth-3 gate that should flip")]):
        if k in e:
            series.append((f"{lab} (n={int(e[k][1][L])} at layer {L - 1})", e[k][0][1:L + 1], n))
    series.append((f"another reader of the same operand: should stay (n={int(e['ref_operand'][1][L])})", e["ref_operand"][0][1:L + 1], 3))
    series.append((f"refers to an unrelated variable: should stay (n={int(e['ref_unrelated'][1][L])})", e["ref_unrelated"][0][1:L + 1], INK2,
                   {"lw": 1.2, "ls": (0, (6, 4)), "ms": 0}))
    lines(ax, layers, series, "Readoffs at later use sites after the edit", "readoffs equal to the circuit's counterfactual",
          xlabel="layer at which the later token is read", ylim=(-0.03, 1.05), legend=False)
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.24), ncol=1, fontsize=7.5)
    save(fig, out or f"{tag}_downstream.png")


def tiny_development(tag="tiny_L8", out=None, extra=("tiny_L8_s1",)):
    """Across training checkpoints (and a second seed): accuracy, and the two intervention sites."""
    import glob, re
    steps = sorted(int(re.search(r"step(\d+)", f).group(1)) for f in glob.glob(os.path.join(R, f"{tag}_dev2_step*.json")))
    if not steps:
        return
    D = {s_: load(f"{tag}_dev2_step{s_}.json") for s_ in steps}
    fig, axes = plt.subplots(1, 2, figsize=(10.4, 3.0))
    ax = axes[0]
    series = [(f"depth {d}", [D[s_]["behavior"].get(f"depth|{d}", [np.nan])[0] for s_ in steps], n) for n, d in enumerate([2, 3, 4, 6])]
    lines(ax, steps, series, "Accuracy by depth of the queried gate", "accuracy", xlabel="training step", ylim=(0.45, 1.02),
          legend=False)
    ax.set_xticks(steps); ax.set_xticklabels([f"{s_ // 1000}k" if s_ % 1000 == 0 else f"{s_ / 1000:.1f}k" for s_ in steps])
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.24), ncol=4, fontsize=7.5)
    ax = axes[1]
    g = lambda s_, k, c: D[s_]["routes"].get(k, {}).get(c, [np.nan])[0]
    series = [("use site, one coordinate: reading gate flips", [g(s_, "edge|mean|3", "self_flip") for s_ in steps], 0),
              ("use site, everything else: reading gate flips", [g(s_, "edge|perp|-1", "self_flip") for s_ in steps], 1),
              ("defining line's newline, whole vector: dependants flip", [g(s_, "node|nl|full|-1", "flip") for s_ in steps], 2)]
    lines(ax, steps, series, "Interventions held over layers", "answers that should flip and do", xlabel="training step",
          ylim=(-0.03, 1.05), legend=False)
    ax.set_xticks(steps); ax.set_xticklabels([f"{s_ // 1000}k" if s_ % 1000 == 0 else f"{s_ / 1000:.1f}k" for s_ in steps])
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.24), ncol=1, fontsize=7.5)
    fig.tight_layout(w_pad=3)
    save(fig, out or f"{tag}_development.png")


# ------------------------------------------------------------------------------------------------ larger models

BIG_LABEL = {"coder3b_q8": "Qwen2.5-Coder-3B", "coder7b_q8": "Qwen2.5-Coder-7B", "coder14b_q5": "Qwen2.5-Coder-14B", "phi4_q5": "Phi-4"}


def big_direction(tags="coder3b_q8,coder14b_q5", out="big_direction.png"):
    """Along the held-out direction for the middle gate's value: the share of the projection's variance over (a, b)
    that the form's own gate accounts for, and that the other gate accounts for, by layer; one row per model, one
    panel per token."""
    tags = [t for t in tags.split(",") if have(f"lm_depth2_classes_{t}.json")]
    toks = [("mid_arg2", "middle gate's line: second operand"), ("mid_nl", "middle gate's line: newline"),
            ("mid_use", "last line: token naming the middle gate")]
    fig, axes = plt.subplots(len(tags), len(toks), figsize=(3.9 * len(toks), 2.7 * len(tags) + 0.5), squeeze=False)
    for i, tag in enumerate(tags):
        r = load(f"lm_depth2_classes_{tag}.json")["direction"]
        fA, fO = r["forms"]
        NL = r["n_layers"]
        xs = list(range(NL))
        for j, (pos, lab) in enumerate(toks):
            ax = axes[i][j]
            o = r["pos"][pos]["D"]
            ax.axhline(1.0, color=INK2, lw=1.0, ls=(0, (6, 4)), zorder=1); ax.axhline(2 / 3, color=INK2, lw=1.0, ls=(0, (2, 3)), zorder=1)
            ax.plot(xs, o["share"][fA]["AND"], color=CAT[0], label="own gate, AND in the middle", lw=2)
            ax.plot(xs, o["share"][fO]["OR"], color=CAT[1], label="own gate, OR in the middle", lw=2)
            ax.plot(xs, o["share"][fA]["OR"], color=CAT[0], label="other gate, AND in the middle", lw=1.2, ls=(0, (4, 2)))
            ax.plot(xs, o["share"][fO]["AND"], color=CAT[1], label="other gate, OR in the middle", lw=1.2, ls=(0, (4, 2)))
            ax.set_ylim(-0.02, 1.1); ax.set_xlim(0, NL - 1)
            ax.set_title(lab if i == 0 else "", fontsize=9)
            if i == len(tags) - 1:
                ax.set_xlabel("layer")
            if j == 0:
                ax.set_ylabel(f"{BIG_LABEL.get(tag, tag)}\nshare of the variance over (a, b)", fontsize=8.5)
            if i == 0 and j == 0:
                ax.annotate("a stored value: own gate 1", (0.5, 1.0), xytext=(2, 2), textcoords="offset points", fontsize=7, color=INK2)
                ax.annotate("a count: both 0.67", (0.5, 2 / 3), xytext=(2, 2), textcoords="offset points", fontsize=7, color=INK2)
    h, l = axes[0][0].get_legend_handles_labels()
    fig.legend(h, l, loc="lower center", ncol=4, fontsize=8, bbox_to_anchor=(0.5, 0.0))
    fig.subplots_adjust(left=0.08, right=0.99, top=0.94, bottom=0.14, wspace=0.16, hspace=0.16)
    save(fig, out)


def big_models(out="big_models.png"):
    """Model by model, along the held-out direction for the middle gate's value at two tokens: the smaller of the two
    forms' shares of the variance that the gate's own value accounts for (1: a stored value, 0.67: a count), and the
    area under the curve of one threshold over both forms; by relative depth, one line per model."""
    rows = [("coder3b_q8", "", "Qwen2.5-Coder-3B", GRAY, "-"), ("coder7b_q8", "", "Qwen2.5-Coder-7B", CAT[1], "-"),
            ("coder14b_q5", "", "Qwen2.5-Coder-14B", CAT[0], "-"),
            ("coder14b_q5", "_shots8", "Qwen2.5-Coder-14B, other solved examples", CAT[0], (0, (4, 2))),
            ("phi4_q5", "", "Phi-4", CAT[2], "-")]
    rows = [x for x in rows if have(f"lm_depth2_classes_{x[0]}{x[1]}.json")]
    toks = [("mid_nl", "newline of the middle gate's line"), ("mid_use", "token naming the middle gate in the last line")]
    fig, axes = plt.subplots(2, 2, figsize=(9.6, 5.6), squeeze=False)
    for tag, sfx, label, col, ls in rows:
        r = load(f"lm_depth2_classes_{tag}{sfx}.json")["direction"]
        fA, fO = r["forms"]; NL = r["n_layers"]
        xs = [l / (NL - 1) for l in range(NL)]
        for j, (pos, _) in enumerate(toks):
            o = r["pos"][pos]["D"]
            sm = [min(o["share"][fA]["AND"][l], o["share"][fO]["OR"][l]) for l in range(NL)]
            axes[0][j].plot(xs, sm, color=col, ls=ls, lw=1.8, label=label)
            axes[1][j].plot(xs, o["auc"], color=col, ls=ls, lw=1.8, label=label)
    for j, (_, lab) in enumerate(toks):
        ax = axes[0][j]
        ax.axhline(1.0, color=INK2, lw=1.0, ls=(0, (6, 4)), zorder=1); ax.axhline(2 / 3, color=INK2, lw=1.0, ls=(0, (2, 3)), zorder=1)
        ax.set_ylim(0, 1.08); ax.set_xlim(0, 1); ax.set_title(lab, fontsize=9); ax.set_xticklabels([])
        if j == 0:
            ax.set_ylabel("share along D of the gate's value\n(smaller of the two forms)", fontsize=8)
            ax.annotate("a stored value: 1", (0.01, 1.0), xytext=(2, 2), textcoords="offset points", fontsize=7, color=INK2)
            ax.annotate("a count: 0.67", (0.01, 2 / 3), xytext=(2, 2), textcoords="offset points", fontsize=7, color=INK2)
        ax = axes[1][j]
        ax.axhline(0.5, color=INK2, lw=1.0, ls=(0, (2, 3)), zorder=1)
        ax.set_ylim(0, 1.04); ax.set_xlim(0, 1); ax.set_xlabel("layer, as a fraction of the model's depth")
        if j == 0:
            ax.set_ylabel("one threshold over both\ngate words (AUC)", fontsize=8)
            ax.annotate("chance", (0.01, 0.5), xytext=(2, 2), textcoords="offset points", fontsize=7, color=INK2)
    h, l = axes[0][0].get_legend_handles_labels()
    fig.legend(h, l, loc="lower center", ncol=3, fontsize=8, bbox_to_anchor=(0.5, 0.0))
    fig.subplots_adjust(left=0.1, right=0.99, top=0.95, bottom=0.17, wspace=0.12, hspace=0.12)
    save(fig, out)


def big_tokens(tag="coder14b_q5", out=None, path=None, auc_min=0.9):
    """Where the middle gate's value can be read: every saved token (rows, by its role in the text) against the layer.
    Left: how well one threshold on the held-out direction D separates the gate's value over all prompts (AUC).
    Middle: the share of the variance over (a, b), along D, that the form's own gate value accounts for (mean of the two
    forms).  Right: the same in the prompts where the last gate hides the middle gate, where the answer does not depend on
    (a, b) and so cannot stand in for the gate's value.  The two shares are drawn only where the threshold separates the
    values (AUC at least `auc_min`): elsewhere the projections are small and a share of their variance says nothing about
    the gate.  Tokens before the gate word are blank in all panels: their states cannot depend on it, and the direction is
    exactly zero there."""
    r = json.load(open(path)) if path else load(f"lm_depth2_tokens_{tag}.json")
    f1, f2 = r["forms"]
    labs, layers = r["labels"], r["layers"]
    def grid(kind, key):
        M = np.full((len(labs), len(layers)), np.nan)
        for i, lab in enumerate(labs):
            t = r["tokens"][lab][kind]
            a_, b_ = np.array(t[f1][key], dtype=float), np.array(t[f2][key], dtype=float)
            M[i] = 0.5 * (a_ + b_)
        return M
    A = np.array([[np.nan if v is None else v for v in r["tokens"][lab]["D"]["auc"]] for lab in labs], dtype=float)
    keep = A >= auc_min
    own, hid = grid("D", "own"), grid("D", "hidden")
    own[~keep] = np.nan; hid[~keep] = np.nan
    fig = plt.figure(figsize=(16.2, 0.215 * len(labs) + 1.7))
    gs = fig.add_gridspec(1, 6, width_ratios=[1, 0.035, 0.16, 1, 1, 0.035], wspace=0.06, left=0.135, right=0.955, top=0.9, bottom=0.075)
    axes = [fig.add_subplot(gs[0, k]) for k in (0, 3, 4)]
    cax = [fig.add_subplot(gs[0, 1]), fig.add_subplot(gs[0, 5])]
    xt = [str(l) if l % 2 == 0 else "" for l in layers]
    yt = [r["text"][l] for l in labs]
    panels = [(A, "one threshold separates the gate's value (AUC)", 0.5),
              (own, "share explained by the gate's value: all prompts", 0.5),
              (hid, "the same where the last gate hides the middle gate", 0.5)]
    ims = []
    for k, (ax, (M, title, lo)) in enumerate(zip(axes, panels)):
        ims.append(heat(ax, M, xt, yt if k == 0 else [""] * len(labs), title, vmin=lo, vmax=1.0, annotate=False))
        ax.set_facecolor("#f1f1f1")
        ax.title.set_fontsize(9.5)
        for y in (5.5, 16.5, 27.5):                                # input lines | middle gate's line | last line | answer
            ax.axhline(y, color=SURFACE, lw=2.0)
        ax.tick_params(axis="y", labelsize=7.5, length=0); ax.tick_params(axis="x", labelsize=7.5)
    for c_, im, lab in ((cax[0], ims[0], "AUC (0.5: no separation; 1: perfect)"),
                        (cax[1], ims[2], "share of the variance over (a, b) explained by the gate's value\n(a count gives 0.67, a value 1); grey: AUC below %.1f" % auc_min)):
        cb = fig.colorbar(im, cax=c_)
        cb.set_label(lab, fontsize=8); cb.ax.tick_params(labelsize=7.5); cb.outline.set_visible(False)
    fig.suptitle(f"{BIG_LABEL.get(tag, tag)}: where in the prompt the middle gate's value can be read", x=0.01, ha="left", fontsize=10.5, fontweight="bold")
    save(fig, out or f"big_tokens_{tag}.png")


def big_timeline(tag="coder14b_q5", out=None):
    """The order in which the two gates' values appear over the layers (two-level circuits, read-offs on held-out directions):
    the share of the variance over the gate's four operand cells that the gate's value accounts for, mean of the two forms.
    The middle gate at the end of its own line and at the token that names it in the last line; the last gate at the `:` of
    `answer` and at the last token.  Drawn only where one threshold separates the value (AUC at least 0.9)."""
    r = load(f"lm_depth2_tokens_{tag}.json")
    f1, f2 = r["forms"]; layers = r["layers"]
    def mid(lab):
        t = r["tokens"][lab]["D"]
        y = 0.5 * (np.array(t[f1]["own"], dtype=float) + np.array(t[f2]["own"], dtype=float))
        y[np.array(t["auc"], dtype=float) < 0.9] = np.nan
        return y
    def last(lab):
        t = r["last"][lab]
        y = 0.5 * (np.array(t[f1]["own"], dtype=float) + np.array(t[f2]["own"], dtype=float))
        y[np.array(t["auc"], dtype=float) < 0.9] = np.nan
        return y
    series = [("middle gate, at the newline of its own line", mid("m_nl"), CAT[0], "-"),
              ("middle gate, at the token that names it in the last line", mid("use"), CAT[0], "--"),
              ("last gate, at the `:` of `answer`", last("ans_colon"), CAT[1], "-"),
              ("last gate, at the last token", last("ans_last"), CAT[1], "--")]
    fig, ax = plt.subplots(figsize=(7.6, 3.5))
    for lab, y, col, ls in series:
        ax.plot(layers, y, marker="o", ms=3.5, color=col, ls=ls, label=lab)
    ax.axhline(2 / 3, color=GRAY, lw=1.0, ls=":", zorder=1)
    ax.text(layers[0], 2 / 3 + 0.012, "a count of the operands", fontsize=7.5, color=INK2, va="bottom")
    ax.set_xlim(layers[0] - 0.5, layers[-1] + 0.5); ax.set_ylim(0.5, 1.02)
    ax.set_xticks([l for l in layers if l % 2 == 0])
    ax.set_xlabel("layer"); ax.set_ylabel("share explained by the gate's value")
    ax.set_title(f"{BIG_LABEL.get(tag, tag)}: the two gates' values appear one after the other", loc="left")
    ax.legend(loc="lower right", fontsize=7.5, frameon=False)
    fig.tight_layout()
    save(fig, out or f"big_timeline_{tag}.png")


def big_chain(tag="coder14b_q5", out=None, path=None, auc_min=0.9):
    """Three-level chains: the share of the variance over a variable's four operand cells that its gate's value accounts
    for, by layer and by the variable's gate word, for the two inner variables at the end of their own lines and at the
    token that names them in the next line, and for the output at the `:` of `answer`.  Drawn only where one threshold
    separates the value (AUC at least auc_min)."""
    r = json.load(open(path)) if path else load(f"lm_depth3_{tag}.json")
    layers = r["layers"]
    def y(v, tok, w):
        o = r["var"][v][tok]
        s_ = np.array(o["share"][w][w], dtype=float)
        s_[np.array(o["auc"], dtype=float) < auc_min] = np.nan
        return s_
    series = [("v1, at the newline of its own line", "v1", "g1_nl", CAT[0], "-"),
              ("v1, at the token that names it in the next line", "v1", "v1_use", CAT[0], "--"),
              ("v2, at the newline of its own line", "v2", "g2_nl", CAT[2], "-"),
              ("v2, at the token that names it in the last line", "v2", "v2_use", CAT[2], "--"),
              ("output, at the `:` of `answer`", "out", "ans_colon", CAT[1], "-")]
    fig, axes = plt.subplots(1, 2, figsize=(9.6, 3.6), sharey=True)
    for ax, w in zip(axes, ("AND", "OR")):
        for lab, v, tok, col, ls in series:
            ax.plot(layers, y(v, tok, w), marker="o", ms=3.0, color=col, ls=ls, label=lab)
        ax.axhline(2 / 3, color=GRAY, lw=1.0, ls=":", zorder=1)
        if w == "OR":
            ax.text(layers[0], 2 / 3 - 0.012, "a count of the operands", fontsize=7.5, color=INK2, va="top", ha="left")
        ax.set_xlim(layers[0] - 0.5, layers[-1] + 0.5); ax.set_ylim(0.5, 1.02)
        ax.set_xticks([l for l in layers if l % 2 == 0])
        ax.set_xlabel("layer")
        ax.set_title(f"the variable's gate is an {w}", loc="left", fontsize=9)
    axes[0].set_ylabel("share explained by the gate's value")
    h, l = axes[0].get_legend_handles_labels()
    fig.suptitle(f"{BIG_LABEL.get(tag, tag)}: three gates in a chain", x=0.01, ha="left", fontsize=10)
    fig.tight_layout(rect=(0, 0.12, 1, 1))
    fig.legend(h, l, loc="lower center", ncol=3, fontsize=7.5, frameon=False)
    save(fig, out or f"big_chain_{tag}.png")


def big_cross(tags="coder3b_q8,coder14b_q5", out="big_cross.png", coord="coder14b_q5", coord_cond="Dproj@arg2+nl+use:26", same="coder14b_q5"):
    """The two routes of the middle gate's operands crossed: the mean logit difference by what the input lines say
    (rows) and what both gate lines say (columns), in the cells where the last gate lets the middle gate through.
    The diagonal is the unedited model.  Further rows, if the runs exist: the same cross on the two forms whose gates
    are the same word, and the cross with only the value coordinate (along D, at three tokens, from layer 26 on)
    taken from the other assignment."""
    tags = [t for t in tags.split(",") if have(f"lm_depth2_cross_{t}.json")]
    if not tags:
        return
    keys0 = ["AND>OR|c=0", "OR>AND|c=1"]
    ab = ["0 0", "0 1", "1 0", "1 1"]
    rows = [(BIG_LABEL.get(t, t), load(f"lm_depth2_cross_{t}.json")["summary"], "the gate lines say (a, b) =", keys0) for t in tags]
    if same and have(f"lm_depth2_cross_{same}_same.json"):     # the forms whose two gates are the same word
        rows.append((BIG_LABEL.get(same, same), load(f"lm_depth2_cross_{same}_same.json")["summary"], "the gate lines say (a, b) =",
                     ["AND>AND|c=1", "OR>OR|c=0"]))
    if coord and have(f"lm_depth2_cross_{coord}_coord.json"):
        rc = load(f"lm_depth2_cross_{coord}_coord.json")["by_cond"].get(coord_cond)
        if rc and all(k in rc["summary"] for k in keys0):
            rows.append(("14B, one coordinate", rc["summary"], "the value coordinate says (a, b) =", keys0))
    fig, axes = plt.subplots(len(rows), 2, figsize=(7.2, 2.9 * len(rows) + 0.3), squeeze=False)
    for i, (label, summ, xl, keys) in enumerate(rows):
        top = max(abs(x) for k in keys for row in summ[k]["table"] for x in row)
        for j, k in enumerate(keys):
            e = summ[k]
            form, c = k.split("|")
            ax = axes[i][j]
            heat(ax, e["table"], ab, ab, f"{label}: {form.replace('>', ' then ')}, c = {c[2:]}", vmin=-top, vmax=top,
                 fmt="{:+.1f}", cmap=DIV, xlabel=xl, fs=8.5)
            ax.set_ylabel("the input lines say (a, b) =")
            for q in range(4):                                  # the unedited runs
                ax.add_patch(plt.Rectangle((q - 0.5, q - 0.5), 1, 1, fill=False, ec=INK, lw=1.2))
    fig.tight_layout()
    save(fig, out)


WAY_ROWS = [
    ("whole states taken from the paired prompt", None),
    ("both gate lines, every layer", "full@midline+outline:0"),
    ("both gate lines, layers 26 on", "full@midline+outline:26"),
    ("the middle gate's line, every layer", "full@midline:0"),
    ("the last gate's line, every layer", "full@outline:0"),
    ("second operand, newline, and the token that names the gate, layers 26 on", "full@arg2+nl+use:26"),
    ("the same three tokens, layers 26 on: parts of the state", None),
    ("the coordinate along the value direction D", "Dfix@arg2+nl+use:26"),
    ("the two coordinates along the AND and OR directions", "Gfix@arg2+nl+use:26"),
    ("everything but the coordinate along D", "rest@arg2+nl+use:26"),
    ("`answer` and its `:`, layers 36 on", None),
    ("whole states", "full@answord+anscolon:36"),
    ("the coordinate along the output's direction", "Ofix@answord+anscolon:36"),
    ("everything but that coordinate", "Orest@answord+anscolon:36"),
]


def big_ways(tag="coder14b_q5", out=None, rows=WAY_ROWS):
    """How far the answer moves from the base prompt's to the paired prompt's when states are taken from the paired
    prompt (open pairs: the last gate lets the middle gate through), with one standard error from leaving one pair out."""
    r = load(f"lm_depth2_swap_{tag}.json")
    rows = [(lab, c) for lab, c in rows if c is None or c in r["conds"]]
    rows = [(lab, c) for k, (lab, c) in enumerate(rows) if c is not None or (k + 1 < len(rows) and rows[k + 1][1] is not None)]
    fig, ax = plt.subplots(figsize=(7.6, 0.3 * len(rows) + 0.9))
    ys, labs = [], []
    for k, (lab, c) in enumerate(rows):
        y = len(rows) - 1 - k
        ys.append(y); labs.append(lab)
        if c is None:
            continue
        o = r["conds"][c]["summary"]["open"]
        col = CAT[0] if c.startswith("full") else (GRAY if "rest" in c else CAT[1])
        ax.barh(y, o["way"], height=0.62, color=col, xerr=o["se"], error_kw=dict(ecolor=INK2, lw=1.0, capsize=2))
        ax.text(max(o["way"], 0) + o["se"] + 0.015, y, f"{o['way']:.2f}", va="center", fontsize=8, color=INK)
    ax.set_yticks(ys); ax.set_yticklabels(labs, fontsize=8)
    for t, (lab, c) in zip(ax.get_yticklabels(), rows):
        if c is None:
            t.set_fontweight("bold"); t.set_color(INK)
    ax.set_xlim(0, 1.0); ax.set_ylim(-0.6, len(rows) - 0.4)
    ax.axvline(1.0, color=AXIS, lw=1.0)
    ax.grid(axis="y", visible=False)
    ax.set_xlabel("share of the way from the base prompt's logit difference to the paired prompt's")
    ax.set_title(f"{BIG_LABEL.get(tag, tag)}: how much of the middle gate's effect on the answer each part carries", loc="left")
    save(fig, out or f"big_ways_{tag}.png")


def big_steps(tags="coder3b_q8,coder14b_q5", out="big_steps.png", forms="AND>AND,AND>OR,OR>AND,OR>OR,AND>XOR,OR>XOR"):
    """The logit difference against the number of the middle gate's operands that are 1, for each value of c:
    a ramp (a count) or a step at the gate's threshold (the gate's value).  One row per model, one panel per form."""
    tags = [t for t in tags.split(",") if have(f"lm_depth2_forms_{t}.json")]
    forms = forms.split(",")
    fig, axes = plt.subplots(len(tags), len(forms), figsize=(2.25 * len(forms) + 0.6, 2.45 * len(tags) + 0.5), squeeze=False)
    for i, tag in enumerate(tags):
        r = load(f"lm_depth2_forms_{tag}.json")
        top = max(abs(r["form"][f]["ld_by_count"][k]) for f in forms for k in r["form"][f]["ld_by_count"]) * 1.15
        for j, f in enumerate(forms):
            ax = axes[i][j]
            d = r["form"][f]["ld_by_count"]
            ax.axhline(0, color=INK2, lw=1.0, zorder=1)
            for c_, col in ((0, CAT[0]), (1, CAT[1])):
                ax.plot([0, 1, 2], [d[f"c{c_}|{k}"] for k in (0, 1, 2)], marker="o", color=col, label=f"c = {c_}")
            ax.set_xticks([0, 1, 2]); ax.set_xlim(-0.25, 2.25); ax.set_ylim(-top, top)
            ax.set_title(f.replace(">", " then ") if i == 0 else "", fontsize=9)
            if j == 0:
                ax.set_ylabel(f"{BIG_LABEL.get(tag, tag)}\nlogit difference", fontsize=8.5)
            else:
                ax.set_yticklabels([])
    h, l = axes[0][0].get_legend_handles_labels()
    fig.legend(h, l, loc="lower right", ncol=2, fontsize=8, bbox_to_anchor=(0.99, 0.0))
    fig.text(0.54, 0.035, "number of the middle gate's operands that are 1", ha="center", va="center", fontsize=9, color=INK2)
    fig.subplots_adjust(left=0.085, right=0.99, top=0.93, bottom=0.13, wspace=0.08, hspace=0.14)
    save(fig, out)


def nl_code(tag="coder14b_q5", out=None, layers=(24, 26, 28, 30, 34, 40, 46), tri_layers=(24, 26, 28, 30, 34),
            other="phi4_q5", other_layers=(12, 14, 16, 18, 20, 24, 28, 32, 38)):
    """Part 4, no direction chosen.  Top: the share of a token's variation over the input assignments that is a
    function of the gate's own value, of the value the other gate word would give, and of the gate's operand pair,
    at the newline of each gate's line.  Bottom: where the class "one operand at 1" sits relative to the classes
    "none" and "both" (the three class means span a plane; distances in units of the none-to-both distance)."""
    g2 = load(f"lm_depth2_geom_{tag}.json")["by_token"]
    g3 = load(f"lm_depth3_shares_{tag}.json")["by_token"] if have(f"lm_depth3_shares_{tag}.json") else None
    go = load(f"lm_depth2_geom_{other}.json")["by_token"] if other and have(f"lm_depth2_geom_{other}.json") else None
    short = lambda t: BIG_LABEL.get(t, t).replace("Qwen2.5-Coder-", "")
    two = lambda g, ls: [(l, g["m_nl"][str(l)]["groups"]["all"]) for l in ls if str(l) in g["m_nl"]]
    panels = [(f"{short(tag)}, two levels:\nthe middle gate", two(g2, layers), ("mid", "mid*", "(a,b)"))]
    if go:
        panels.append((f"{short(other)}, two levels:\nthe middle gate", two(go, other_layers), ("mid", "mid*", "(a,b)")))
    if g3:
        for tok, title, keys in (("g1_nl", "chains:\nthe first gate", ("v1", "v1*", "(a,b)")),
                                 ("g2_nl", "chains:\nthe second gate", ("v2", "v2*", "(v1,c)")),
                                 ("g3_nl", "chains:\nthe last gate", ("out", "out*", "(v2,d)"))):
            panels.append((f"{short(tag)}, {title}", [(l, g3[tok][str(l)]["shares"]) for l in layers if str(l) in g3[tok]], keys))
    fig = plt.figure(figsize=(12.4, 7.6))
    gs = fig.add_gridspec(2, 2 * len(panels), height_ratios=[1.0, 1.3], hspace=0.4, wspace=0.22, left=0.055, right=0.99, top=0.855, bottom=0.07)
    names = ("the gate's own value", "the value the other gate word would give", "the pair of the gate's operands")
    cols = (CAT[0], CAT[1], GRAY)
    for j, (title, rows, keys) in enumerate(panels):
        ax = fig.add_subplot(gs[0, 2 * j:2 * j + 2])
        xs = [l for l, _ in rows]
        for k, name, col in zip(keys, names, cols):
            ys = [d[k] for _, d in rows]
            ax.plot(xs, ys, marker="o", color=col, label=name, lw=2 if col != GRAY else 1.6, ms=5)
        ax.set_ylim(0, 0.8); ax.set_xticks(xs); ax.tick_params(axis="x", labelsize=7.5); ax.set_xlabel("layer"); ax.set_title(title, fontsize=9)
        if j == 0:
            ax.set_ylabel("share of the variation\nover the assignments")
        else:
            ax.set_yticklabels([])
    h, l = fig.axes[0].get_legend_handles_labels()
    fig.legend(h, l, loc="upper left", ncol=3, fontsize=8.5, bbox_to_anchor=(0.047, 0.965))
    fig.text(0.055, 0.995, "The newline of a gate's line: what its state is a function of (no direction chosen)",
             fontsize=10.5, fontweight="bold", va="top", color=INK)
    note = dict(fontsize=7.5, color=INK2)
    half = len(panels)
    for j, c in enumerate((0, 1)):
        ax = fig.add_subplot(gs[1, half * j:half * j + half])
        ax.plot([-0.5, 0.5], [0, 0], color=AXIS, lw=1.2, zorder=1)
        ax.plot([-0.5, 0.5], [0, 0], ls="none", marker="o", ms=8, color=INK2, zorder=3)
        ax.annotate("class “none at 1”\n(a stored AND would put\n“one at 1” here too)", (-0.5, 0), xytext=(0, -9),
                    textcoords="offset points", ha="center", va="top", **note)
        ax.annotate("class “both at 1”\n(a stored OR would put\n“one at 1” here too)", (0.5, 0), xytext=(0, -9),
                    textcoords="offset points", ha="center", va="top", **note)
        ax.plot([0, 0], [0, 0.866], ls="none", marker="x", ms=6, color=INK2, mec=INK2, mew=1.4, zorder=3)
        ax.annotate("a count held\nalong a line", (0, 0), xytext=(0, -9), textcoords="offset points", ha="center", va="top", **note)
        ax.annotate("three unrelated codes", (0, 0.866), xytext=(8, 0), textcoords="offset points", ha="left", va="center", **note)
        ends = {}
        for form, col, name in (("AND>OR", CAT[2], "the line has an AND"), ("OR>AND", CAT[3], "the line has an OR")):
            pts = [(g2["m_nl"][str(l)]["shape"][f"{form}, c={c}"]["own"]["along"], g2["m_nl"][str(l)]["shape"][f"{form}, c={c}"]["own"]["height"])
                   for l in tri_layers if str(l) in g2["m_nl"]]
            ax.plot([p[0] for p in pts], [p[1] for p in pts], color=col, lw=1.6, zorder=4, marker="o", ms=3.2, mec=col, mew=0)
            ax.plot([pts[0][0]], [pts[0][1]], ls="none", marker="o", ms=5, color=SURFACE, mec=col, mew=1.6, zorder=5)
            ax.plot([pts[-1][0]], [pts[-1][1]], ls="none", marker="o", ms=7.5, color=col, zorder=6, label=name)
            ends[form] = (pts[0], pts[-1])
        (s0, eA), (_, eO) = ends["AND>OR"], ends["OR>AND"]
        ax.annotate(f"layer {tri_layers[0]}: the same\nunder both words", s0, xytext=(0, -12), textcoords="offset points", ha="center", va="top",
                    fontsize=7.5, color=INK)
        ax.annotate(f"layer {tri_layers[-1]}", eA, xytext=(-9, 7), textcoords="offset points", ha="right", fontsize=7.5, color=INK)
        ax.annotate(f"layer {tri_layers[-1]}", eO, xytext=(9, 7), textcoords="offset points", ha="left", fontsize=7.5, color=INK)
        ax.text(0.99, 0.99, "small dots: layers " + ", ".join(str(l) for l in tri_layers), transform=ax.transAxes, ha="right", va="top",
                fontsize=7, color=INK2)
        ax.set_xlim(-0.95, 0.95); ax.set_ylim(-0.3, 0.98); ax.set_aspect("equal")
        ax.set_xticks([-0.5, -0.25, 0, 0.25, 0.5]); ax.set_yticks([0, 0.25, 0.5, 0.75])
        ax.set_xlabel("where the class “one operand at 1” sits along the line from “none” to “both”")
        if j == 0:
            ax.set_ylabel("distance from that line")
            ax.legend(loc="upper left", fontsize=8)
        ax.set_title(f"{short(tag)}: the three classes of the operands at the middle gate's newline, c = {c}", fontsize=9)
    save(fig, out or f"nl_code_{tag}.png")


NL_MOVE_KINDS = [("own", "the target prompt's own states at the three tokens (the whole state)", "o"),
                 ("cell", "the same change of the operands, averaged over the other placements", "D"),
                 ("dd", "the gate word's own vector (difference in differences), other placements", "^"),
                 ("xdd", "the other gate word's vector", "v")]


def nl_moves(tag="coder14b_q5", out=None, cond="three:26", kinds=NL_MOVE_KINDS):
    """Part 4: the write-ins move by move.  For every ordered pair of assignments of the middle gate's operands
    (base > target) in the open cells, the shift of the answer when a vector made of saved states is added at three
    tokens, against the difference between the unedited target and base prompts (bar)."""
    r = load(f"lm_depth2_write_{tag}.json")
    ld = np.array(r["ld"])
    mv = r["moves_open"]
    Bm, Tm = np.array([m[0] for m in mv]), np.array([m[1] for m in mv])
    form = np.array([m[2] for m in mv]); X = [tuple(m[5]) for m in mv]; Y = [tuple(m[6]) for m in mv]
    kinds = [k for k in kinds if f"{k[0]}@{cond}" in r["conds"]]
    shift = {k[0]: np.array([np.nan if v is None else v for v in r["ld_edit"][f"{k[0]}@{cond}"]], dtype=float) - ld[Bm] for k in kinds}
    gate = dict(AND=lambda x: int(x[0] and x[1]), OR=lambda x: int(x[0] or x[1]))
    cols = dict(own=INK, cell=CAT[0], dd=CAT[1], xdd=CAT[6])
    asg = ((0, 0), (0, 1), (1, 0), (1, 1))
    fig, axes = plt.subplots(1, 2, figsize=(12.6, 7.4), sharex=True)
    for ax, f, title in zip(axes, ("AND>OR", "OR>AND"), ("an AND in the middle (last gate OR, third input 0)",
                                                         "an OR in the middle (last gate AND, third input 1)")):
        g = gate[f.split(">")[0]]
        y, yt, yl = 0.0, [], []
        for x in asg:
            for t in asg:
                if x == t:
                    continue
                sel = (form == f) & np.array([a == x and b == t for a, b in zip(X, Y)])
                full = float(np.mean((ld[Tm] - ld[Bm])[sel]))
                dv = g(t) - g(x)
                ax.barh(y, full, height=0.62, color="#dcdcdc" if dv else "#f1f1f1", zorder=1,
                        label="unedited: the target prompt's answer minus the base prompt's" if (x, t) == ((0, 1), (1, 1)) else None)
                off = np.linspace(0.27, -0.27, len(kinds))
                for (k, lab, mk), dy in zip(kinds, off):
                    d = shift[k][sel]
                    d = d[np.isfinite(d)]
                    if not len(d):
                        continue
                    m_, s_ = float(np.mean(d)), float(np.std(d, ddof=1) / np.sqrt(len(d)))
                    ax.errorbar(m_, y + dy, xerr=s_, fmt=mk, color=cols[k], ms=5, mec=SURFACE, mew=0.7, ecolor=cols[k], elinewidth=1.2,
                                capsize=0, zorder=3, label=lab if (x, t) == ((0, 1), (1, 1)) else None)
                yt.append(y); yl.append(f"({x[0]},{x[1]}) > ({t[0]},{t[1]})   " + {1: "gate turns on", -1: "gate turns off", 0: "gate stays"}[dv])
                y -= 1.0
            y -= 0.55
        ax.axvline(0, color=AXIS, lw=1.0, zorder=2)
        ax.set_yticks(yt); ax.set_yticklabels(yl, fontsize=8)
        for lab_ in ax.get_yticklabels():
            if "stays" not in lab_.get_text():
                lab_.set_color(INK)
        ax.set_ylim(y + 1.0, 0.7); ax.grid(axis="y", visible=False)
        ax.set_title(title, fontsize=9.5)
    h, l = axes[0].get_legend_handles_labels()
    order = [i for i, lab in enumerate(l) if lab.startswith("unedited")] + [i for i, lab in enumerate(l) if not lab.startswith("unedited")]
    fig.legend([h[i] for i in order], [l[i] for i in order], loc="upper left", ncol=2, fontsize=8.5, bbox_to_anchor=(0.01, 0.97))
    fig.text(0.58, 0.025, "shift of the answer: logit of `1` minus logit of `0`, edited run minus the base prompt's own "
             "(lines through the marks: one standard error over the 12 cells of the form)", ha="center", va="center", fontsize=9, color=INK2)
    fig.text(0.012, 0.995, f"{BIG_LABEL.get(tag, tag)}: what the answer does when the middle gate's operands are rewritten at three tokens "
             "(base > target assignment of the two operands)", fontsize=10.5, fontweight="bold", va="top", color=INK)
    fig.subplots_adjust(left=0.165, right=0.99, top=0.83, bottom=0.075, wspace=0.52)
    save(fig, out or f"nl_moves_{tag}.png")


def nl_cross3(tag="coder14b_q5", out=None, first=26, kind="own", which="main"):
    """Part 4: the written tokens against the rest of the prompt.  The mean answer (logit of `1` minus `0`) by what
    the rest of the prompt says about the middle gate's operands (rows) and what the written tokens say (columns),
    in the open cells.  First column, if the run exists: Part 3's cross with every token of both gate lines written
    at every layer.  The diagonal is the unedited model.  which="operands": the two operand tokens of the middle
    gate's line, each alone and both together (file nl_cross_ops_<tag>.png)."""
    r = load(f"lm_depth2_write_{tag}.json")
    ld = np.array(r["ld"])
    asg = ((0, 0), (0, 1), (1, 0), (1, 1))
    ab = ["0 0", "0 1", "1 0", "1 1"]
    forms = (("AND>OR", "an AND in the middle"), ("OR>AND", "an OR in the middle"))
    cols = []
    if which == "main" and have(f"lm_depth2_cross_{tag}.json"):
        summ = load(f"lm_depth2_cross_{tag}.json")["summary"]
        if all(k in summ for k in ("AND>OR|c=0", "OR>AND|c=1")):
            cols.append(("every token of both gate lines,\nall layers (Part 3)", {"AND>OR": np.array(summ["AND>OR|c=0"]["table"]),
                                                                                "OR>AND": np.array(summ["OR>AND|c=1"]["table"])}))
    sets = ((("m_b+m_nl+use", f"three tokens, layers {first} on"), ("m_b", "the second operand's token alone"),
             ("m_nl+use", "the gate line's newline and the\ntoken naming the gate in the last line")) if which == "main" else
            (("m_a", f"the first operand's token alone,\nlayers {first} on"), ("m_b", "the second operand's token alone"),
             ("m_a+m_b", "both operand tokens")))
    for toks, lab in sets:
        name = f"{kind}@{'three' if toks == 'm_b+m_nl+use' else toks}:{first}"
        if name not in r["conds"]:
            continue
        c = r["conds"][name]
        mv = r[c.get("moves", f"moves_{c['cells']}")]
        new = np.array([np.nan if v is None else v for v in r["ld_edit"][name]], dtype=float)
        tabs = {}
        for f, _ in forms:
            cells = {}
            for m, v in zip(mv, new):
                if m[2] != f:
                    continue
                T = cells.setdefault((tuple(m[3]), m[4]), np.full((4, 4), np.nan))
                T[asg.index(tuple(m[5])), asg.index(tuple(m[6]))] = v
                T[asg.index(tuple(m[5])), asg.index(tuple(m[5]))] = ld[m[0]]
            tabs[f] = np.mean([T for T in cells.values() if np.isfinite(T).all()], 0)
        cols.append((lab, tabs))
    top = max(float(np.abs(T).max()) for _, tabs in cols for T in tabs.values())
    fig, axes = plt.subplots(2, len(cols), figsize=(3.25 * len(cols) + 0.5, 6.4), squeeze=False)
    for j, (lab, tabs) in enumerate(cols):
        for i, (f, fl) in enumerate(forms):
            ax = axes[i][j]
            heat(ax, tabs[f], ab, ab, f"{fl}\n{lab}" if i == 0 else fl, vmin=-top, vmax=top, fmt="{:+.1f}", cmap=DIV,
                 xlabel="the written tokens say (a, b) =" if i == 1 else "", fs=8.5)
            ax.title.set_fontsize(8.5)
            if j == 0:
                ax.set_ylabel("the rest of the prompt says (a, b) =")
            for q in range(4):                                  # the unedited runs
                ax.add_patch(plt.Rectangle((q - 0.5, q - 0.5), 1, 1, fill=False, ec=INK, lw=1.2))
    fig.suptitle(f"{BIG_LABEL.get(tag, tag)}: the answer (logit of `1` minus `0`) when some tokens hold another assignment of the "
                 "middle gate's operands than the rest of the prompt", x=0.01, ha="left", fontsize=10, fontweight="bold")
    fig.tight_layout(rect=(0, 0, 1, 0.97))
    save(fig, out or (f"nl_cross3_{tag}.png" if which == "main" else f"nl_cross_ops_{tag}.png"))


NL_DOSE_KINDS = [("own", "the difference between the target prompt's and the base prompt's own states", "o"),
                 ("dd", "the gate word's own vector", "^"),
                 ("xdd", "the other gate word's vector", "v")]


def nl_dose(tag="coder14b_q5", out=None, cond="three:26", kinds=NL_DOSE_KINDS):
    """Part 4: the write-ins times a factor.  On the pairs of Part 3's swaps in the open cells (every move changes the
    middle gate), the shift of the answer when the written vector is multiplied by a factor, for each pair of
    assignments of the operands and each direction.  Solid: the base prompt has the gate at 0 and the target at 1;
    dashed: the reverse.  Grey lines: the unedited target prompt's answer minus the base prompt's.  Every curve is
    drawn through 0 at a factor of 0, where nothing is written (no run was made there).  Lines through the marks: one
    standard error over the four cells of the form that have the pair."""
    r = load(f"lm_depth2_write_{tag}.json")
    ld = np.array(r["ld"])
    cols = dict(own=INK, dd=CAT[1], xdd=CAT[6])
    runs = {}
    for name, c in r["conds"].items():
        key = c.get("moves", f"moves_{c['cells']}")
        if not (key.endswith("_pairs") and c["cells"] == "open" and name.split("@")[1].split(" ")[0] == cond):
            continue
        runs.setdefault(c["kind"], {})[float(c["dose"])] = (name, key)
    kinds = [k for k in kinds if len(runs.get(k[0], {})) > 1]
    if not kinds:
        return
    gate = dict(AND=lambda z: int(z[0] and z[1]), OR=lambda z: int(z[0] or z[1]))

    def shifts(name, key, f, x, y):
        mv = r[key]
        new = np.array([np.nan if v is None else v for v in r["ld_edit"][name]], dtype=float)
        sel = np.array([m[2] == f and tuple(m[5]) == x and tuple(m[6]) == y for m in mv]) & np.isfinite(new)
        B, T = np.array([m[0] for m in mv])[sel], np.array([m[1] for m in mv])[sel]
        d = new[sel] - ld[B]
        return float(d.mean()), float(d.std(ddof=1) / np.sqrt(len(d))), float((ld[T] - ld[B]).mean())

    rows = (("AND>OR", "an AND in the middle", (((1, 0), (1, 1)), ((0, 1), (1, 1)), ((0, 0), (1, 1)))),
            ("OR>AND", "an OR in the middle", (((0, 0), (0, 1)), ((0, 0), (1, 0)), ((0, 0), (1, 1)))))
    fig, axes = plt.subplots(2, 3, figsize=(12.2, 7.6), sharex=True, sharey="row")
    top = [0.0, 0.0]
    for i, (f, fl, pairs) in enumerate(rows):
        g = gate[f.split(">")[0]]
        for j, (u, v) in enumerate(pairs):
            ax = axes[i][j]
            off, on = (u, v) if g(u) == 0 else (v, u)
            for x, y, ls, mfc in ((off, on, "-", None), (on, off, (0, (4, 2)), SURFACE)):
                full = None
                for k, lab, mk in kinds:
                    ds = sorted(runs[k])
                    pts = {d: shifts(*runs[k][d], f, x, y) for d in ds}
                    full = pts[ds[0]][2]
                    xs = sorted(ds + [0.0])                  # a factor of 0 writes nothing: the shift is 0 by definition
                    ax.plot(xs, [0.0 if d == 0 else pts[d][0] for d in xs], ls=ls, color=cols[k], lw=1.5, zorder=3)
                    ax.errorbar(ds, [pts[d][0] for d in ds], yerr=[pts[d][1] for d in ds], fmt=mk, ls="none", color=cols[k], ms=5.2,
                                mfc=cols[k] if mfc is None else mfc, mec=cols[k] if mfc is not None else SURFACE, mew=0.9,
                                elinewidth=1.0, capsize=0, zorder=4, label=lab if (i, j, ls) == (0, 0, "-") else None)
                top[i] = max(top[i], abs(full))
                ax.axhline(full, color=GRAY, lw=1.0, zorder=1)
                ax.annotate(f"({x[0]},{x[1]}) > ({y[0]},{y[1]}), unedited", (-1.0, full), xytext=(2, 3 if full > 0 else -9),
                            textcoords="offset points", fontsize=7, color=INK2)
            ax.axhline(0, color=AXIS, lw=1.0, zorder=2); ax.axvline(0, color=AXIS, lw=1.0, zorder=2)
            ax.set_title(f"{fl}: ({off[0]},{off[1]}) and ({on[0]},{on[1]})", fontsize=9)
            ax.set_xticks([-1, -0.5, 0, 0.5, 1, 1.5, 2])
            if i == 1:
                ax.set_xlabel("factor on the written vector")
            if j == 0:
                ax.set_ylabel("shift of the answer (logits)")
    for i in range(2):
        axes[i][0].set_ylim(-1.13 * top[i], 1.13 * top[i])
    h, l = axes[0][0].get_legend_handles_labels()
    from matplotlib.lines import Line2D
    h += [Line2D([0], [0], color=INK2, lw=1.5, ls="-"), Line2D([0], [0], color=INK2, lw=1.5, ls=(0, (4, 2)))]
    l += ["base prompt with the gate at 0, target with the gate at 1", "base prompt with the gate at 1, target with the gate at 0 (open marks)"]
    fig.legend(h, l, loc="upper left", ncol=2, fontsize=8.3, bbox_to_anchor=(0.01, 0.955))
    fig.text(0.012, 0.995, f"{BIG_LABEL.get(tag, tag)}: the answer's response to a write-in at three tokens, times a factor "
             "(open cells; one panel for each pair of assignments of the operands)", fontsize=10.5, fontweight="bold", va="top", color=INK)
    fig.subplots_adjust(left=0.06, right=0.99, top=0.83, bottom=0.07, wspace=0.06, hspace=0.2)
    save(fig, out or f"nl_dose_{tag}.png")


def nl_cross_ops(tag="coder14b_q5", first=26):
    """Part 4: the same table for the two operand tokens of the middle gate's line, if those runs exist."""
    if f"own@m_a:{first}" in load(f"lm_depth2_write_{tag}.json")["conds"]:
        nl_cross3(tag, first=first, which="operands")


if __name__ == "__main__":
    fn, *args = sys.argv[1:]
    if fn == "all":
        for f, need in [(lm_behavior, "lm_behavior_coder3b_mixed_n300.json"), (lm_trace, "lm_trace_coder3b_d2.json"),
                        (lm_paths, "lm_paths_coder3b_mixed.json"), (lm_probe, "lm_probe_coder3b_tree.json"),
                        (lm_ans, "lm_ans_coder3b_andor.json"), (lm_operands, "lm_operands_coder3b_allcells.json"),
                        (lm_window, "lm_window_coder3b_allcells.json"), (lm_terms, "lm_terms_coder3b_allcells.json"),
                        (lm_depth2, "lm_depth2_coder3b.json"), (lm_lines, "lm_operands_coder3b_allcells.json"),
                        (lm_anova, "lm_anova_coder3b_allcells.json"), (lm_roles, "lm_anova_coder3b_allcells.json"),
                        (lm_inplace, "lm_inplace_coder3b_andor.json"),
                        (tiny_behavior, "tiny_L8_behavior.json"), (tiny_trace, "tiny_L8_trace.json"),
                        (tiny_wavefront, "tiny_L8_edge_readoff.json"),
                        (tiny_interventions, "tiny_L8_routes.json"), (tiny_interventions_depth, "tiny_L8_routes.json"),
                        (tiny_where, "tiny_L8_routes.json"), (tiny_downstream, "tiny_L8_edge_readoff.json"),
                        (tiny_development, "tiny_L8_dev2_step10000.json"),
                        (big_direction, "lm_depth2_classes_coder14b_q5.json"), (big_models, "lm_depth2_classes_coder14b_q5.json"),
                        (big_steps, "lm_depth2_forms_coder14b_q5.json"),
                        (big_tokens, "lm_depth2_tokens_coder14b_q5.json"), (big_timeline, "lm_depth2_tokens_coder14b_q5.json"),
                        (big_ways, "lm_depth2_swap_coder14b_q5.json"), (big_cross, "lm_depth2_cross_coder14b_q5.json"),
                        (big_chain, "lm_depth3_coder14b_q5.json"),
                        (nl_code, "lm_depth2_geom_coder14b_q5.json"),
                        (nl_moves, "lm_depth2_write_coder14b_q5.json"), (nl_cross3, "lm_depth2_write_coder14b_q5.json"),
                        (nl_cross_ops, "lm_depth2_write_coder14b_q5.json"), (nl_dose, "lm_depth2_write_coder14b_q5.json")]:
            if have(need):
                f()
    else:
        globals()[fn](*args)
