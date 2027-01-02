"""Gradient-only search values after step 5 and in the random control, from the run logs.

Runs started before commit 4ca9ba96 stored the guided search's result over the gradient search's record in the JSON
when the guided search won (the dict was shared; say() now deep-copies). The log line printed at the time still holds
the gradient-only value. This script reads the first 'after_step5:' and 'random_control:' line of each main-arm log
(results/logs/v2_d<d>_s<seed>.log) and writes results/gradient_only.json.
usage: python gradient_only.py"""
import ast, json, os, re
H = os.path.dirname(os.path.abspath(__file__))
LOGS = os.path.join(H, "results", "logs")
out = {}
for d in (8, 12, 16, 24, 28):
    for s in (0, 1, 2):
        fn = os.path.join(LOGS, f"v2_d{d}_s{s}.log")
        rec = {}
        for line in open(fn):
            m = re.match(r"\[d\d+_s\d_q0 \d+s\] (after_step5|random_control): (\{.*\})\s*$", line)
            if m and m.group(1) not in rec:
                v = ast.literal_eval(m.group(2))
                rec[m.group(1)] = {k: {"c": v[k]["c"], "c_starts": v[k].get("c_starts"), "top5_median": v[k].get("top5_median")} for k in v if isinstance(v[k], dict) and "c" in v[k]}
        out[f"d{d}_s{s}"] = rec
json.dump(out, open(os.path.join(H, "results", "gradient_only.json"), "w"), indent=1)
for k, v in out.items():
    print(k, {a: {kind: round(x["c"], 4) for kind, x in b.items()} for a, b in v.items()})
