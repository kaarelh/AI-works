"""python analyse_lm.py lm.jsonl : language-model runs, one line per run"""
import json, sys
from collections import defaultdict
R = defaultdict(list)
for l in open(sys.argv[1]): m = json.loads(l); R[m["rule"], m["target"], m["seed"]].append(m)
N = {"mean": "best mean score", "min": "best worst-grader score", "all": "all pass, else skip", "g2": "relevance grader only", "min_t": "best worst-grader score, else skip"}
f = lambda v: "  --  " if v is None else f"{v:+6.2f}"
print("Scores in s.d. of the starting model's responses. gold = held-out stronger reward model; +/- is not shown because there are at most two seeds.")
for (r, t, s), h in sorted(R.items()):
    h.sort(key=lambda m: m["r"]); a, b = h[0], h[-1]
    print(f"\n{N[r]}{f' (bar: {t:.0%} of starting responses pass)' if r == 'all' else ''}, seed {s}, rounds 0-{b['r']}")
    for k, nm in (("gold", "gold"), ("proxy", "mean of the 4 graders"), ("allpass", "share passing all"), ("echo", "repeated phrases"), ("words", "words"), ("kl", "KL from start"), ("skip", "tasks skipped"), ("sel_gold", "gold of trained transcripts")):
        print(f"  {nm:28s}" + " ".join(f(m.get(k)) for m in h))
    for i, nm in enumerate(("reward model", "LLM judge", "relevance", "fluency")): print(f"  grader: {nm:20s}" + " ".join(f(m["graders"][i]) for m in h))
    print(f"  gold s.e. over responses at the last round: {b['goldsd'] / 96 ** .5:.2f}"); print("  sample:", b["samples"][0][:220].replace("\n", " "))
