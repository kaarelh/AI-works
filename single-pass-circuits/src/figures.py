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



def lm_paths(name="lm_paths_coder3b_mixed", out="lm_paths.png"):
    """Route split of an input flip, and back-patching of the middle gate's line."""
    r = load(f"{name}.json")
    recs = r["paths"]
    fig, axes = plt.subplots(1, 2, figsize=(9.6, 3.0), gridspec_kw={"width_ratios": [1.15, 1]})
    ax = axes[0]
    routes = [("direct", "routes that avoid both gate lines"), ("via_gates", "routes through the gate lines"),
              ("via_mid", "through the middle gate's line only"), ("via_out", "through the last gate's line only")]
    kinds = [("inner", "flipped input feeds the middle gate"), ("outer", "flipped input feeds the last gate")]
    y = np.arange(len(routes))[::-1]
    for n, (kind, lab) in enumerate(kinds):
        sel = [x for x in recs if x["kind"] == kind]
        vals = [float(np.mean([x["eff"][k] for x in sel])) if sel else np.nan for k, _ in routes]
        ax.barh(y + (0.19 if n == 0 else -0.19), vals, height=0.34, color=CAT[n], label=f"{lab} (n={len(sel)})")
        for yi, v in zip(y, vals):
            ax.text(max(v, 0) + 0.015, yi + (0.19 if n == 0 else -0.19), f"{v:.2f}", va="center", fontsize=7.5, color=INK)
    ax.set_yticks(y); ax.set_yticklabels([lab for _, lab in routes])
    ax.set_xlim(-0.05, 1.12); ax.grid(axis="y", visible=False)
    ax.set_title("Which routes carry an input flip to the answer?"); ax.set_xlabel("share of the answer shift carried")
    ax.legend(loc="upper center", bbox_to_anchor=(0.4, -0.2), fontsize=7.5, ncol=1)
    ax = axes[1]
    bp = r.get("backpatch", {})
    conds = [k for k in bp if k != "none"]
    srcs = sorted({int(k.split("->")[0]) for k in conds}); dsts = sorted({int(k.split("->")[1]) for k in conds})
    M = [[bp.get(f"{s_}->{d}", {}).get("acc", np.nan) - bp["none"]["acc"] for d in dsts] for s_ in srcs]
    im = heat(ax, M, dsts, srcs, f"Back-patching the middle gate's line\n(accuracy change; unpatched {bp['none']['acc']:.2f})",
              vmin=-0.2, vmax=0.2, cmap=DIV, fmt="{:+.2f}", xlabel="layer written to", fs=7.5)
    ax.set_ylabel("layer copied from")
    fig.tight_layout()
    save(fig, out)


def lm_probe(name="lm_probe_coder3b_d2_mixed_clean", out="lm_probe.png"):
    """Is a gate's value readable on its own line?  Depth-1 gates by type; XOR is the control."""
    r = load(f"{name}.json")
    L, res = r["layers"], r["res"]
    fig, axes = plt.subplots(1, 3, figsize=(11.2, 2.9), sharey=True)
    panels = [("arg2", "own", 1, "Gate's value at its 2nd operand token"), ("nl", "own", 1, "Gate's value at its newline"),
              ("ans", "last", 2, "Answer (depth 2) at the last prompt token")]
    for ax, (role, target, depth, title) in zip(axes, panels):
        series = []
        for n, kind in enumerate(["AND", "OR", "XOR"]):
            ys = [res[f"{role}|{target}|{l}"]["by"].get(f"{depth}|{kind}", [np.nan, np.nan])[1] for l in L]
            series.append((f"{kind}", ys, n))
        lines(ax, L, series, title, "held-out accuracy of a linear probe" if ax is axes[0] else "", ylim=(0.3, 1.02),
              legend=ax is axes[0])
        ax.axhline(0.5, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
        ax.set_xticks(L[::3])
    axes[0].text(L[0], 0.515, "chance", fontsize=7, color=INK2)
    fig.tight_layout()
    save(fig, out)


def lm_ans(name="lm_ans_coder3b_andor", out="lm_ans.png", scale="1.0"):
    """Steering at the answer tokens along class-mean directions: flip rate in cases where the circuit says the
    answer should change ('flip') and where it should not ('same')."""
    r = load(f"{name}.json")
    st = r["steer"]
    layers = sorted({int(k.split("|")[1]) for k in st})
    dirs = [("c", "Along c\n(input of the last gate)"), ("mid", "Along mid\n(the middle gate's value)"),
            ("a", "Along a\n(input of the middle gate)"), ("out", "Along the answer\n"),
            ("rand", "Random direction,\nsame length")]
    fig, axes = plt.subplots(1, len(dirs), figsize=(2.5 * len(dirs), 3.0), sharey=True)
    for ax, (name_, title) in zip(axes, dirs):
        series = []
        for n, case in enumerate(("flip", "same")):
            ys = [st.get(f"{name_}|{l}|{scale}", {}).get(case, {}).get("flip_rate", np.nan) for l in layers]
            if not all(np.isnan(ys)):
                series.append(({"flip": "circuit says: answer changes", "same": "circuit says: answer stays"}[case], ys, n))
        lines(ax, layers, series, title, "share of answers that flip" if ax is axes[0] else "", ylim=(-0.03, 1.03),
              legend=ax is axes[0])
        ax.set_xticks(layers[::2]); ax.title.set_fontsize(8)
    fig.tight_layout()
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
    axes[0].axhline(0.5, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
    # split by eager depth: is the gate decided before its deepest operand is known?
    early = [np.average([b[k][0] for k in b if k.startswith(f"depth_eager|{d}|") and int(k.split("|")[2]) < d] or [np.nan],
                        weights=[b[k][1] for k in b if k.startswith(f"depth_eager|{d}|") and int(k.split("|")[2]) < d] or None)
             for d in depths]
    full = [b.get(f"depth_eager|{d}|{d}", [np.nan, 0])[0] for d in depths]
    lines(axes[1], depths, [("value needs the deepest operand", full, 0), ("value decided by a shallower operand", early, 1)],
          "Same, split by whether the gate short-circuits", "accuracy", xlabel="depth", ylim=(0.45, 1.02))
    axes[1].axhline(0.5, color=INK2, lw=1.2, ls=(0, (6, 4)), zorder=1)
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

if __name__ == "__main__":
    fn, *args = sys.argv[1:]
    if fn == "all":
        for f, need in [(lm_behavior, "lm_behavior_coder3b_mixed_n300.json"), (lm_trace, "lm_trace_coder3b_d2.json")]:
            if have(need):
                f()
    else:
        globals()[fn](*args)
