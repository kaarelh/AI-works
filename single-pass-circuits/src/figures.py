"""Figures for the report, drawn from the JSON files under results/."""
import json, os, sys
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

R = os.path.join(os.path.dirname(__file__), "..", "results")
F = os.path.join(os.path.dirname(__file__), "..", "figures")
INK, GRID = "#1f2933", "#d5dbe1"
SEQ = "viridis"
plt.rcParams.update({"font.size": 9, "axes.spines.top": False, "axes.spines.right": False, "axes.edgecolor": INK,
                     "axes.labelcolor": INK, "xtick.color": INK, "ytick.color": INK, "text.color": INK,
                     "figure.dpi": 150, "savefig.bbox": "tight", "axes.titlesize": 9.5, "axes.titleweight": "bold",
                     "axes.titlelocation": "left"})
CAT = ["#2563eb", "#d97706", "#059669", "#dc2626", "#7c3aed", "#0891b2", "#6b7280", "#be185d"]


def load(name):
    return json.load(open(os.path.join(R, name)))


def heat(ax, M, xt, yt, title, vmin=0.5, vmax=1.0, fmt="{:.2f}", cmap=SEQ, xlabel="layer", annotate=True):
    M = np.array(M, dtype=float)
    im = ax.imshow(M, aspect="auto", vmin=vmin, vmax=vmax, cmap=cmap)
    ax.set_xticks(range(len(xt))); ax.set_xticklabels(xt)
    ax.set_yticks(range(len(yt))); ax.set_yticklabels(yt)
    ax.set_xlabel(xlabel); ax.set_title(title)
    if annotate:
        mid = (vmin + vmax) / 2
        for i in range(M.shape[0]):
            for j in range(M.shape[1]):
                if not np.isnan(M[i, j]):
                    ax.text(j, i, fmt.format(M[i, j]), ha="center", va="center", fontsize=6.5,
                            color="white" if M[i, j] < mid else "black")
    for s in ax.spines.values():
        s.set_visible(False)
    return im


def tiny_behavior(tag="tiny_L8"):
    b = load(f"{tag}_behavior.json")
    depths = sorted(int(k.split("|")[1]) for k in b if k.startswith("depth|"))
    depths = [d for d in depths if b[f"depth|{d}"][1] >= 30]
    fig, ax = plt.subplots(figsize=(4.6, 2.7))
    for n, kind in enumerate(["AND", "OR", "XOR"]):
        ys = [b.get(f"depth_kind|{d}|{kind}", [np.nan, 0])[0] for d in depths]
        ax.plot(depths, ys, marker="o", ms=3.5, lw=1.4, color=CAT[n], label=kind)
    ax.plot(depths, [b[f"depth|{d}"][0] for d in depths], color=INK, lw=2, label="all gates")
    ax.axhline(0.5, color=GRID, lw=1, zorder=0)
    ax.set_ylim(0.45, 1.01); ax.set_xlabel("depth of the queried gate"); ax.set_ylabel("accuracy")
    ax.set_title("Trained small model: accuracy by gate depth"); ax.legend(frameon=False, ncol=2)
    fig.savefig(os.path.join(F, f"{tag}_behavior.png")); plt.close(fig)


def tiny_probe(tag="tiny_L8"):
    p = load(f"{tag}_probe.json")
    L = max(int(k.split("|")[2]) for k in p) + 1
    layers = list(range(-1, L))
    panels = [("nl", "own", "value of the line's variable, read at the newline"),
              ("arg2", "own", "value of the line's variable, read at the 2nd operand token"),
              ("arg1", "ref", "value of the 1st operand, read at the 1st operand token"),
              ("arg2", "ref", "value of the 2nd operand, read at the 2nd operand token")]
    fig, axes = plt.subplots(2, 2, figsize=(10.5, 6.2))
    for ax, (role, tg, title) in zip(axes.ravel(), panels):
        depths = sorted({int(d) for l in layers for d in p[f"{role}|{tg}|{l}"]["by_depth"]})
        depths = [d for d in depths if d <= 8]
        M = [[p[f"{role}|{tg}|{l}"]["by_depth"].get(str(d), [np.nan])[0] for l in layers] for d in depths]
        heat(ax, M, ["emb"] + layers[1:], depths, title)
        ax.set_ylabel("depth of the line's gate")
    fig.suptitle("Linear probe accuracy (held-out circuits)", x=0.01, ha="left", fontweight="bold")
    fig.tight_layout(); fig.savefig(os.path.join(F, f"{tag}_probe.png")); plt.close(fig)


def tiny_sweep(tag="tiny_L8"):
    s = load(f"{tag}_sweep.json")
    L = max(int(k.split("|")[-1]) for k in s if k.count("|") == 3) + 1
    layers = list(range(-1, L))
    fig, axes = plt.subplots(1, 3, figsize=(11.5, 2.9), sharey=True)
    for ax, cat, title in zip(axes, ["flip", "self", "unrelated"],
                              ["descendants that should flip", "the intervened gate itself", "gates not computed from it"]):
        for n, (mode, lab) in enumerate([("full", "whole vector from source run"), ("dir", "1-D: coordinate from source run"),
                                         ("mean", "1-D: shift to other class mean"), ("rand", "random direction, same size")]):
            ys = [s[f"gate|nl|{mode}|{l}"].get(cat, [np.nan])[0] for l in layers]
            ax.plot(layers, ys, marker="o", ms=3, lw=1.5, color=CAT[n], label=lab)
        ax.axhline(s["gate|none"].get(cat, [np.nan])[0], color=INK, lw=1, ls=":", label="no intervention")
        ax.set_title(title); ax.set_xlabel("layer of the intervention (newline token of the gate's line)")
        ax.set_xticks(layers); ax.set_xticklabels(["emb"] + layers[1:])
    axes[0].set_ylabel("readouts equal to counterfactual"); axes[0].legend(frameon=False, fontsize=7)
    fig.tight_layout(); fig.savefig(os.path.join(F, f"{tag}_sweep.png")); plt.close(fig)
    # by depth of the intervened variable
    fig, axes = plt.subplots(1, 2, figsize=(9.5, 3.0), sharey=True)
    for ax, mode in zip(axes, ["full", "mean"]):
        depths = sorted({int(k.split("|")[1]) for k in s[f"gate|nl|{mode}|0"] if k.startswith("flip|") and "dist" not in k})
        depths = [d for d in depths if s[f"gate|nl|{mode}|0"][f"flip|{d}"][1] >= 25]
        M = [[s[f"gate|nl|{mode}|{l}"].get(f"flip|{d}", [np.nan])[0] for l in layers] for d in depths]
        heat(ax, M, ["emb"] + layers[1:], depths, {"full": "whole-vector patch", "mean": "1-D mean shift"}[mode], vmin=0, vmax=1)
        ax.set_ylabel("depth of the intervened gate")
    fig.suptitle("Descendants that should flip do flip: by layer and depth of the intervened gate", x=0.01, ha="left", fontweight="bold")
    fig.tight_layout(); fig.savefig(os.path.join(F, f"{tag}_sweep_depth.png")); plt.close(fig)


def lm_trace(name="lm_trace_coder3b_d2", title="Pretrained LM: where does a flipped input's information travel?"):
    t = load(f"{name}.json")
    layers = t["layers"]
    acc = {}
    for r in t["records"]:
        for lab, d in r["eff"].items():
            for l, v in d.items():
                a = acc.setdefault(lab, {}).setdefault(int(l), []); a.append(v)
    order_lines = ["flipped", "other_in"] + sorted({k.split("|")[0] for k in acc if k.startswith(("path", "off"))}) + ["out", "ans"]
    part_order = ["name", "val", "gate", "arg1", "arg2", "nl", "ans", "tok-2", "tok-1", "tok-0"]
    rows = [k for ln in order_lines for pt in part_order for k in [f"{ln}|{pt}"] if k in acc]
    M = [[np.mean(acc[k].get(l, [np.nan])) for l in layers] for k in rows]
    n = [len(acc[k][layers[0]]) for k in rows]
    names = {"flipped": "flipped input", "other_in": "other inputs", "out": "last gate", "ans": "answer line"}
    def nice(k):
        ln, pt = k.split("|")
        if ln.startswith("pathsame"): ln2 = f"gate d{ln[8:]} on path (unchanged)"
        elif ln.startswith("path"): ln2 = f"gate d{ln[4:]} on path"
        elif ln.startswith("off"): ln2 = f"gate d{ln[3:]} off path"
        else: ln2 = names[ln]
        pt2 = {"name": "name:", "val": "value", "gate": "gate word", "arg1": "operand 1", "arg2": "operand 2", "nl": "newline", "ans": "all tokens", "tok-2": "'answer'", "tok-1": "':'", "tok-0": "last token"}[pt]
        return f"{ln2} · {pt2}"
    fig, ax = plt.subplots(figsize=(8.6, 0.27 * len(rows) + 1.3))
    im = heat(ax, M, layers, [f"{nice(k)}  (n={c})" for k, c in zip(rows, n)], title, vmin=0, vmax=1, cmap="magma_r")
    ax.set_xlabel("layer at which the flipped run's residual stream is patched in")
    fig.colorbar(im, ax=ax, fraction=0.025, pad=0.01, label="share of the answer shift recovered")
    fig.savefig(os.path.join(F, f"{name}.png")); plt.close(fig)


if __name__ == "__main__":
    fn, *args = sys.argv[1:]
    globals()[fn](*args)
