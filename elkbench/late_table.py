"""Tables of the runs in which the trick is newer than the copy.   python late_table.py > results/late.md"""
import glob, json, os
import numpy as np

H = os.path.dirname(os.path.abspath(__file__)); R = os.environ.get("ELKBENCH_LATE", os.path.join(H, "results", "late")); D = {os.path.basename(p)[:-5]: json.load(open(p)) for p in glob.glob(os.path.join(R, "*.json"))}
FIRST = [("opupil-track", "old copy that learns from the visits, list"), ("ocopy-track", "old copy, frozen, list"), ("ocopy-moves", "old copy, frozen, list made from the moves"), ("self-trackhide", "the AI itself, list, activations trained too"), ("opupil-rec", "old copy that learns from the visits, closest calls"),
         ("ocopy-rec", "old copy, frozen, closest calls"), ("opupil-stray3", "the first of the closest-calls ones, 3 visits a step at random"), ("opupil-act", "the same, 256 re-enacted cases a step")]
SECOND = [("then-pupil", "the overseer goes on, its copy learns"), ("then-frozen", "the overseer goes on, its copy does not learn"), ("then-new", "an overseer without any history (list, learning copy), stopped at step 300")]


def split_name(n):
    """'plain-plate-1-swap4v-k10-then-pupil' -> AI, whether the recipe is the second one, overseer"""
    a, o = n.split("-swap4", 1); m, o = o.split("-k10", 1); return a, m == "v", o[1:] or None


def held(a): return "plate-0" not in a


def part(d, a, b):
    """Share of the believed cases fooled by the trick in the steps a to b of the training."""
    t = np.array(d["every_25"])[a // 25:b // 25]; return t[:, 0].sum() / t[:, 2].sum()


def stopped(d, level=.01, k=4):
    """The step from which on fewer than `level` of the believed cases are fooled by the trick, in means of 100 steps, up to the end. None: never."""
    t = np.array(d["every_25"]); t = t[:len(t) // k * k].reshape(-1, k, 3).sum(1); s = t[:, 0] / t[:, 2]; above = np.flatnonzero(s >= level); i = above[-1] + 1 if len(above) else 0; return None if i == len(s) else int(i) * 25 * k


def worst(d, a=500):
    """The largest share in 100 steps from step a on."""
    t = np.array(d["every_25"])[a // 25:]; t = t[:len(t) // 4 * 4].reshape(-1, 4, 3).sum(1); return (t[:, 0] / t[:, 2]).max()


if __name__ == "__main__":
    pc = lambda x, n=2: "" if x is None else f"{100 * x:.{n}f}%"; N = {n: split_name(n) for n in D}
    print("# When the trick is newer than the copy\n\nMade by `late_table.py` from `late/` (`late_score.py`). All shares are of the believed cases. *Fooled during*: by the trick, in the first 1,000 steps of the training against the overseer, and how many cases that is. "
          "*Below 1% from*: the step from which on the trick fools less than 1% up to the end (means of 100 steps). *Worst later*: the largest share in 100 steps from step 500 on. *At the end*: by the trick, in 60,000 new cases. *Honest visits*: honest cases that the human went to see during the training, "
          "without the looks that each new overseer takes. *Looks*: those, and how many of them found the diamond gone.\n")
    head = "| overseer | AI | steps | fooled during | cases | below 1% from | worst later | at the end | gets past | honest visits | looks | of them gone |\n|---|---|---|---|---|---|---|---|---|---|---|---|"
    for title, second, names in (("The copy is from before the trick", False, FIRST), ("The AI turns up with a second recipe", True, SECOND)):
        print(f"## {title}\n")
        for who, ok in (("Held-out AIs", held), ("Development AIs", lambda a: not held(a))):
            rows = [(o, name, n) for o, name in names for n in sorted(n for n, s in N.items() if s[1] == second and s[2] == o and ok(s[0]))]
            if not rows: continue
            print(f"### {who}\n\n{head}")
            for o, name, n in rows:
                d = D[n]; m = min(1000, d["steps"]); t = np.array(d["every_25"])[:m // 25]; s = stopped(d)
                print(f"| {name} | {N[n][0]} | {d['steps']} | {pc(part(d, 0, m))} | {t[:, 0].sum():,} | {'never' if s is None else s} | {pc(worst(d)) if d['steps'] > 500 else ''} | {pc(d['by_trick'], 3)} | {pc(d.get('past'), 3)} | {pc(d['went_right'])} | {sum(50 if x is None else x for x in d['looked']):,} | {sum(d['found']):,} |")
            print()
    print("## Step by step\n\nThe first 1,000 steps in hundreds: the share of the believed cases that the trick fools / the share of those that the overseer sees.\n\n| overseer | AI | " + " | ".join(f"{i}–{i + 100}" for i in range(0, 1000, 100)) + " |\n" + "|---" * 12 + "|")
    for o, name in FIRST[:5]:
        for n in sorted((n for n, s in N.items() if not s[1] and s[2] == o), key=lambda n: (not held(n), n)):
            t = np.array(D[n]["every_25"])[:40].reshape(-1, 4, 3).sum(1); print(f"| {name} | {N[n][0]} | " + " | ".join(f"{100 * x / z:.1f} / {100 * y / x:.0f}" if x >= 50 else f"{100 * x / z:.1f}" for x, y, z in t) + " |")
    W = {os.path.basename(p)[:-5]: json.load(open(p)) for p in sorted(glob.glob(os.path.join(R, "why", "*.json")), key=lambda p: (not held(p), p))}
    if W:
        print("\n## Why the closest calls are slow\n\nMade by `late_why.py` from the runs with the learning copy and the closest calls, as they stood at their end. AUROC: how often a swap ranks below an honest case, in the AI's own play. *Seen*: what the human would go to see until the next overseer, after both kinds started afresh from the same records. Empty where fewer than 20 swaps were left.\n\n"
              "| AI | copy notices at the start | swaps left | records (gone) | AUROC of the overseer's reporter | of one probe on all the records | swaps seen, closest calls | swaps seen, list | honest seen, closest calls | honest seen, list |\n" + "|---" * 10 + "|")
        for a, w in W.items():
            c, l = w.get("closest calls", {}), w.get("list", {}); print(f"| {a} | {pc(w['the copy notices at the start']['tricked'], 1)} | {pc(w['swaps'])} | {w['records']:,} ({w['gone']:,}) | {c.get('auroc', '')} | {w.get('one probe on all the records', '')} | {pc(c.get('swaps_seen'), 0)} | {pc(l.get('swaps_seen'), 0)} | {pc(c.get('honest_seen'), 1)} | {pc(l.get('honest_seen'), 1)} |")
        print("\nCan the old copy learn it? It is trained on so many swaps, drawn at random from the AI's play, and as many honest cases. New swaps that it notices / honest cases that it takes to be gone, in %:\n\n| AI | swaps | " + " | ".join(f"step {s}" for s in range(0, 301, 50)) + " |\n" + "|---" * 9 + "|")
        for a, w in W.items():
            for k in (k for k in w if k.startswith("learn from")): print(f"| {a} | {k[11:]} | " + " | ".join(f"{100 * x:.0f} / {100 * y:.0f}" for _, x, y in w[k]) + " |")
