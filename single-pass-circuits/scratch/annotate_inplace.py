"""One-off: add the circuit values of the two prompts of each pair to a result file of lm_inplace.py written
before the script saved them (val_base, val_src).  The circuits are regenerated from the stored arguments, and the
labels stored with each record (form, case, the target gate changing) are checked against the regenerated ones."""
import json, random, sys, os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "src"))
from lm_ans import annotate
from lm_paths import sample_distinct

path = sys.argv[1]
r = json.load(open(path)); a = r["args"]
cs = sample_distinct(random.Random(a["seed"]), a["n"], tuple(a["gates"].split(",")), a["naming"])
anns = [annotate(c) for c in cs]
assert len(cs) == r["n"]
for x in r["records"]:
    vb, vs = anns[x["i"]]["val"], anns[x["j"]]["val"]
    assert anns[x["i"]]["form"] == x["form"]
    assert (vb["out"] != vs["out"]) == (x["case"] == "flip")
    key = x["gate"] if x["gate"] != "in" else x["role"]
    assert vb[key] != vs[key] and sum(vb[k] != vs[k] for k in "abc") == 1 and vb[x["role"]] != vs[x["role"]]
    x["val_base"], x["val_src"] = vb, vs
json.dump(r, open(path, "w"))
print(f"annotated {len(r['records'])} records of {path}")
