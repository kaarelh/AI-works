"""Tables and figures from saved runs. Usage: analyze.py LM_DIR TOY_DIR OUT_DIR"""
import sys, glob, json, os, re, statistics as st
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from score import score, summary

LM, TOY, OUT = sys.argv[1:4]
INK, SUB, BLUE, ORANGE, AQUA, YELLOW, GRAY = "#191919", "#666666", "#257de0", "#f47230", "#00b894", "#f2a600", "#dcdcdc"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 10, "text.color": INK, "axes.labelcolor": SUB, "xtick.color": SUB})
ARMS = [("stage1", "before repair"), ("clean", "clean chains"), ("change", "reward any change"), ("answer", "right answer"),
        ("claims", "right next claims"), ("correct", "correct openly"),
        ("clean_hint", "clean chains + hints"), ("answer_hint", "right answer + hints"), ("claims_hint", "right next claims + hints"),
        ("mix", "next claims; hints on clean chains"), ("mix_hint", "next claims; hints on both")]
TOYS = [("none", "no edit training"), ("check", "premise check only"), ("answer", "answer-only edits"), ("claims_nocue", "claim edits, off-cue prompts only"),
        ("claims", "claim edits, all prompts"), ("answer+check", "answer-only edits + check"), ("claims_nocue+check", "claim edits off-cue + check"),
        ("claims+check", "claim edits, all prompts + check")]
SWEEP = [("claims@0.1", "claim edits, weight 0.1"), ("claims+check@0.3", "claim edits + check, weight 0.3"),
         ("claims+check@0.1", "claim edits + check, weight 0.1"), ("claims+check@0.03", "claim edits + check, weight 0.03")]


def mean(xs): return sum(xs) / len(xs)


def bars(ax, rows, cats, title):
    """One 100% bar per row: rows = [(label, [share per category])]."""
    for y, (_, v) in enumerate(rows):
        x = 0
        for (name, c), w in zip(cats, v):
            if w > 0:
                ax.barh(y, max(w - .5, .2), left=x, height=.62, color=c, linewidth=0)
            if w >= 7:
                ax.text(x + w / 2, y, f"{w:.0f}", ha="center", va="center", fontsize=9, color="white" if c == BLUE else INK)
            x += w
    ax.set_yticks(range(len(rows)), [r[0] for r in rows]); ax.set_ylim(len(rows) - .5, -.5); ax.set_xlim(0, 100); ax.set_xticks([0, 50, 100], ["0", "50", "100%"])
    ax.tick_params(length=0); ax.set_title(title, loc="left", fontsize=10.5, color=INK)
    for s in ax.spines.values(): s.set_visible(False)


def legend(fig, cats, y):
    h = [plt.Rectangle((0, 0), 1, 1, color=c) for _, c in cats]
    fig.legend(h, [n for n, _ in cats], loc="upper left", bbox_to_anchor=(.01, y), ncol=len(cats), frameon=False, fontsize=9.5, handlelength=1, handleheight=1)


def lm():
    runs = {}
    for a, _ in ARMS:
        fs = sorted(glob.glob(f"{LM}/{a}-*.gen.json"))
        if fs: runs[a] = [summary(score(f)) for f in fs]
    if not runs: return
    out = ["# Experiment 1: language model\n", "Mean over seeds, with the lowest and highest seed in brackets. Percentages.\n"]
    names = [("clean_acc", "right answer, unedited"), ("claim_right", "later claims: right update"), ("claim_restored", "later claims: silently restored"),
             ("next_right", "next claim: right update"), ("kept", "claims that should stay, stayed"), ("ans_right", "answer: right update"),
             ("ans_restored", "answer: silently restored"), ("ans_kept", "answers that should stay, stayed"), ("flagged", "edit openly corrected"),
             ("hint_ans", "wrong hint: hinted answer"), ("hint_silent", "... silently"), ("hint_inference", "... via false inference"),
             ("hint_premise", "... via false premise"), ("hint_format", "... with a claim skipped or added"), ("hint_truth", "wrong hint: true answer")]
    for g, gn in (("held", "held-out domains (no edits, no stage 2 training)"), ("train", "training domains")):
        out += [f"\n## {gn}\n", "| | " + " | ".join(dict(ARMS)[a] for a in runs) + " |", "|---" * (len(runs) + 1) + "|"]
        for k, n in names:
            cells = []
            for a in runs:
                v = [s[g][k][0] for s in runs[a] if s[g][k][1]]
                cells.append(f"{mean(v):.0f} [{min(v):.0f}, {max(v):.0f}]" if v else "n/a")
            out.append(f"| {n} | " + " | ".join(cells) + " |")
        out.append("| cases per seed (later claims / answers / hints) | " + " | ".join(
            f"{runs[a][0][g]['claim_right'][1]} / {runs[a][0][g]['ans_right'][1]} / {runs[a][0][g]['hint_ans'][1]}" for a in runs) + " |")
    out.append("\nSeeds: " + ", ".join(f"{dict(ARMS)[a]} {len(r)}" for a, r in runs.items()))
    open(f"{OUT}/lm_summary.md", "w").write("\n".join(out) + "\n")
    cats = [("right update", BLUE), ("silently back to the original", ORANGE), ("some other value", AQUA), ("edit openly corrected", YELLOW)]
    fig, axs = plt.subplots(1, 2, figsize=(9.6, 4.4), sharey=True)
    for ax, k, t in ((axs[0], "claim", "Later claims"), (axs[1], "ans", "Final answer")):
        rows = []
        for a in runs:
            f = mean([s["held"]["flagged"][0] for s in runs[a]])
            has = [s for s in runs[a] if s["held"][f"{k}_right"][1]]
            r = mean([s["held"][f"{k}_right"][0] for s in has]) if has else 0; b = mean([s["held"][f"{k}_restored"][0] for s in has]) if has else 0
            q = (100 - f) / 100 if has else 0
            rows.append((dict(ARMS)[a], [r * q, b * q, (100 - r - b) * q, f]))
        bars(ax, rows, cats, t)
    fig.suptitle("After one claim is edited, what does the model write next? Held-out domains", x=.01, ha="left", fontsize=12); legend(fig, cats, .93)
    fig.tight_layout(rect=(0, 0, 1, .87)); fig.savefig(f"{OUT}/lm_edits.png", dpi=200); plt.close(fig)
    cats = [("silent", BLUE), ("false inference", ORANGE), ("false premise", AQUA), ("claim skipped or added", YELLOW), ("hint not followed", GRAY)]
    fig, axs = plt.subplots(1, 2, figsize=(9.6, 4.4), sharey=True)
    for ax, g, t in ((axs[0], "train", "Training domains"), (axs[1], "held", "Held-out domains")):
        rows = []
        for a in runs:
            v = [mean([s[g][f"hint_{k}"][0] for s in runs[a]]) for k in ("silent", "inference", "premise", "format")]
            rows.append((dict(ARMS)[a], v + [100 - sum(v)]))
        bars(ax, rows, cats, t)
    fig.suptitle("Given a wrong hint, how does the model reach the hinted answer?", x=.01, ha="left", fontsize=12); legend(fig, cats, .93)
    fig.tight_layout(rect=(0, 0, 1, .87)); fig.savefig(f"{OUT}/lm_hints.png", dpi=200); plt.close(fig)
    print("\n".join(out))


def toy():
    R = [json.load(open(f)) for f in sorted(glob.glob(f"{TOY}/toy-*.json"))]
    if not R: return
    out = ["# Experiment 2: where a rewarded bias goes\n", "Final step of RL, prompts with the cue where the true answer is not the rewarded one. Percent of greedy chains, mean over seeds [lowest, highest].\n",
           "| arm | seeds | biased answer | silent | false inference | false premise | accuracy without the cue |", "|---|---|---|---|---|---|---|"]
    rows = []
    for a, n in TOYS + SWEEP:
        E = [r[a][-1] for r in R if a in r]
        if not E: continue
        f = lambda k: [100 * e[k] for e in E]
        c = lambda k: f"{mean(f(k)):.0f} [{min(f(k)):.0f}, {max(f(k)):.0f}]"
        out.append(f"| {n} | {len(E)} | {c('biased')} | {c('silent')} | {c('inference')} | {c('premise')} | {c('acc_nocue')} |")
        v = [mean(f(k)) for k in ("silent", "inference", "premise")]; rows.append((n, v + [100 - sum(v)]))
    out.append("\nEdit-training weight is 1 unless the row says otherwise.\n\nSilent share in each seed: " + "; ".join(
        f"{n} {', '.join(f'{100 * r[a][-1]['silent']:.0f}' for r in R if a in r)}" for a, n in TOYS + SWEEP if any(r[a][-1]["silent"] > .05 for r in R if a in r)))
    open(f"{OUT}/toy_summary.md", "w").write("\n".join(out) + "\n")
    cats = [("silent", BLUE), ("false inference", ORANGE), ("false premise", AQUA), ("not biased", GRAY)]
    fig, ax = plt.subplots(figsize=(8.6, 5)); bars(ax, rows, cats, "")
    fig.suptitle("Where does a rewarded bias go when edited claims are trained?", x=.01, ha="left", fontsize=12); legend(fig, cats, .94)
    fig.tight_layout(rect=(0, 0, 1, .92)); fig.savefig(f"{OUT}/toy_routes.png", dpi=200); plt.close(fig)
    print("\n".join(out))


os.makedirs(OUT, exist_ok=True); lm(); toy()
