"""Figures for the report, drawn from the JSON files under results/.

    python src/figures.py all            every figure whose data exists
    python src/figures.py <function>     one figure

Style: white surface, one-hue (blue) ramp for magnitudes, a fixed categorical order for series, thin marks,
hairline grid, text in ink colours.  Every figure has its numbers in a table of the README.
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
    b = load(f"{name}.json")["res"]
    fig, axes = plt.subplots(1, 2, figsize=(9.4, 3.0), gridspec_kw={"width_ratios": [1, 1.25]})
    depths = sorted(b, key=int)
    ax = axes[0]
    xs = [int(d) for d in depths]
    lines(ax, xs, [("accuracy", [b[d]["acc"] for d in depths], 0),
                   ("both members of a minimal pair right", [b[d]["pair_acc"] for d in depths], 1)],
          "Accuracy by depth of the answer", "share of circuits", xlabel="depth of the last variable", ylim=(0, 1.03))
    ax.axhline(0.5, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
    ax.text(xs[-1], 0.515, "chance (accuracy)", fontsize=7, color=INK2, ha="right")
    ax.axhline(0.25, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
    ax.text(xs[-1], 0.265, "chance (pairs)", fontsize=7, color=INK2, ha="right")
    ax = axes[1]
    sig1 = b["1"]["by_signature"]; sig2 = b["2"]["by_signature"]
    labels = [f"{k}  (n={v[2]})" for k, v in sig1.items()] + [f"{k.replace('>', ' inside ')}  (n={v[2]})" for k, v in sig2.items()]
    vals = [v[1] for v in sig1.values()] + [v[1] for v in sig2.values()]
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


def lm_probe(name="lm_probe_coder3b_tree", out="lm_probe.png"):
    """What can be read off linearly, and where.  XOR gates are the control: their value is not a threshold
    function of the operand values, so a linear probe cannot compute it from them."""
    r = load(f"{name}.json")
    L, res = r["layers"], r["res"]
    get = lambda role, target, by, col: [res[f"{role}|{target}|{l}"]["by"].get(by, [np.nan, np.nan])[col] for l in L]
    fig, axes = plt.subplots(1, 3, figsize=(12.0, 3.1), sharey=True)
    panels = [
        ("A depth-1 gate's own value,\nread at its second operand token",
         [("AND", get("arg2", "own", "1|AND", 1), 0), ("OR", get("arg2", "own", "1|OR", 1), 1),
          ("XOR", get("arg2", "own", "1|XOR", 1), 2),
          ("XOR, read at the gate word (before the operands)", get("gate", "own", "1|XOR", 1), GRAY, {"lw": 1.4, "ms": 4})]),
        ("A depth-2 gate's own value,\nread at its second operand token",
         [("AND", get("arg2", "own", "2|AND", 1), 0), ("OR", get("arg2", "own", "2|OR", 1), 1),
          ("XOR", get("arg2", "own", "2|XOR", 1), 2)]),
        ("The value of the variable an operand names,\nread at that operand token",
         [("an input (logistic regression)", get("arg1", "ref", "0|IN", 1), 0),
          ("an input (class-mean direction)", get("arg1", "ref", "0|IN", 0), 1),
          ("a depth-1 XOR gate (logistic regression)", get("arg1", "ref", "1|XOR", 1), 2)]),
    ]
    for ax, (title, series) in zip(axes, panels):
        lines(ax, L, series, title, "held-out accuracy" if ax is axes[0] else "", ylim=(0.3, 1.03), legend=False)
        ax.axhline(0.5, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
        ax.set_xticks(L[::3])
        ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.22), ncol=1, fontsize=7.5)
    axes[0].text(L[-1], 0.455, "chance", fontsize=7, color=INK2, ha="right")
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


def lm_operands(name="lm_operands_coder3b_xor", out="lm_operands.png"):
    """XOR circuits out = XOR(x, y) with two unused inputs: one coordinate at the answer tokens, held from a starting
    layer on.  Left: share of answers that flip, by starting layer.  Right: held from layer 0, split by the value of
    the other operand.  A push that only adds to the answer logit can flip one of the two halves, not both."""
    r = load(f"{name}.json"); h = r["held"]
    l0s = sorted({int(k.split("|")[1]) for k in h})
    rows = [("x", "first operand", CAT[0], {}), ("y", "second operand", CAT[1], {}), ("out", "the answer itself", CAT[2], {}),
            ("u", "an unused input", GRAY, {}), ("rand", "random direction, same step", GRAY, {"linestyle": (0, (4, 3))})]

    def rec(v, l0):
        e = h.get(f"{v}|{l0}|1.0", {})
        return e.get("XOR|flip") or e.get("XOR|same") or {}

    fig, axes = plt.subplots(1, 2, figsize=(10.6, 3.5), gridspec_kw={"width_ratios": [1.25, 1]})
    ax = axes[0]
    xs = list(range(len(l0s)))
    for v, lab, col, kw in rows:
        ys = [rec(v, l0).get("flip_rate", np.nan) for l0 in l0s]
        if not all(np.isnan(ys)):
            ax.plot(xs, ys, marker="o", color=col, label=lab, **kw)
    ax.set_xticks(xs); ax.set_xticklabels([str(l) for l in l0s]); ax.set_ylim(0, 1.0)
    ax.set_xlabel("edit held from this layer to the last"); ax.set_ylabel("share of answers that flip")
    n = rec("x", l0s[0]).get("n", "?")
    ax.set_title(f"XOR of two inputs, {n} prompts: one coordinate moved\nby the class gap at the answer tokens")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.2), ncol=3, fontsize=8)
    ax = axes[1]
    groups = [("other=0", "other operand is 0"), ("other=1", "other operand is 1")]
    shown = [(v, lab, col) for v, lab, col, _ in rows if v in ("x", "y", "rand") and rec(v, l0s[0]).get("other=0")]
    w = 0.8 / max(len(shown), 1)
    for i, (v, lab, col) in enumerate(shown):
        e = rec(v, l0s[0])
        vals = [e[g][0] for g, _ in groups]; ns = [e[g][1] for g, _ in groups]
        xpos = np.arange(len(groups)) + (i - (len(shown) - 1) / 2) * w
        ax.bar(xpos, vals, width=w * 0.9, color=col, label=lab, hatch="//" if v == "rand" else None, edgecolor=SURFACE)
        for xp, val, nn in zip(xpos, vals, ns):
            ax.text(xp, val + 0.02, f"{val:.2f}\n(n={nn})", ha="center", va="bottom", fontsize=7, color=INK)
    ax.set_xticks(range(len(groups))); ax.set_xticklabels([g for _, g in groups]); ax.set_ylim(0, 1.0)
    ax.grid(axis="x", visible=False)
    ax.set_title(f"Held from layer {l0s[0]}, by the value of the other operand"); ax.set_ylabel("share of answers that flip")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.12), ncol=3, fontsize=8)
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


if __name__ == "__main__":
    fn, *args = sys.argv[1:]
    if fn == "all":
        for f, need in [(lm_behavior, "lm_behavior_coder3b_mixed_n300.json"), (lm_trace, "lm_trace_coder3b_d2.json"),
                        (lm_paths, "lm_paths_coder3b_mixed.json"), (lm_probe, "lm_probe_coder3b_tree.json"),
                        (lm_ans, "lm_ans_coder3b_andor.json"), (lm_operands, "lm_operands_coder3b_xor.json"),
                        (lm_inplace, "lm_inplace_coder3b_andor.json"), (lm_cells, "lm_operands_coder3b_asym_cells.json"),
                        (tiny_behavior, "tiny_L8_behavior.json"), (tiny_trace, "tiny_L8_trace.json"),
                        (tiny_wavefront, "tiny_L8_edge_readoff.json"),
                        (tiny_interventions, "tiny_L8_routes.json"), (tiny_interventions_depth, "tiny_L8_routes.json"),
                        (tiny_where, "tiny_L8_routes.json"), (tiny_downstream, "tiny_L8_edge_readoff.json"),
                        (tiny_development, "tiny_L8_dev2_step10000.json")]:
            if have(need):
                f()
    else:
        globals()[fn](*args)
