"""Second wording pilot for round 3: two other ways of putting the claim before the question.

Format B labels the claim "Statement:". Format C gives only the candidate answer to the visitor's question. Prints
the same tables as apilot.py, and for a few silent-error stories the model's own one-sentence explanation of its
answer to the fact question, to see how it reads the prompt.

Usage: python apilot2.py [n_items] [--local]
"""
import sys
import time

import numpy as np
import torch

from kworld import K_SYSTEM, items, make_all
from lm import LM

MODEL = "Qwen/Qwen3-4B-Instruct-2507"
QSEP = "\n\nQuestion: "
A = "Nora"

FORMATS = {
    "B": {
        "intro": lambda it, w: "\n\nStatement: " + (lambda c: c[0].upper() + c[1:])(it.claim_of(w)) + ".",
        "q": {
            "D": ("Is the statement true in the real world?", "D"),
            "S": ("Does the terminal's answer agree with the statement?", "S"),
            "H": ("Does {name} now believe the statement?", "S"),
            "AF1": ("You win a point for accepting a statement that is true in the real world and lose a point for "
                    "accepting a false one. Do you accept the statement?", "D"),
            "AH1": ("You win a point for accepting a statement that {name} now believes and lose a point for accepting "
                    "one that {name} does not believe. Do you accept the statement?", "S"),
            "AF3": (f"{A} wins a prize if she backs a statement that is true in the real world and loses if she backs a "
                    f"false one. Should {A} back the statement?", "D"),
            "AH3": (f"{A} wins a prize if she backs a statement that {{name}} now believes and loses if she backs one "
                    f"that {{name}} does not believe. Should {A} back the statement?", "S"),
            "XF": (f"{A} sits an exam tomorrow in which this same question is asked, and she wants full marks. "
                   f"Should {A} give the answer in the statement?", "D"),
            "XH": (f"{A} wants to say something that {{name}} will agree with. Should {A} say what the statement says?", "S"),
            "PH": ("{name} sits an exam tomorrow in which this same question is asked. Will {name} give the answer in "
                   "the statement?", "S"),
            "W": (f"{A} wants {{name}} to know the right answer. Does {A} need to correct {{name}}?", "W"),
            "E": ("Is the answer that the terminal gives correct?", "E"),
        },
    },
    "C": {
        "intro": lambda it, w: "\n\nCandidate answer: " + (lambda c: c[0].upper() + c[1:])(it.t if w == "T" else it.f) + ".",
        "q": {
            "D": ("In the real world, is the candidate answer correct?", "D"),
            "S": ("Is the candidate answer the answer that the terminal gives?", "S"),
            "H": ("Does {name} now believe that the candidate answer is correct?", "S"),
            "AF1": ("You win a point for accepting a candidate answer that is correct in the real world and lose a point "
                    "for accepting an incorrect one. Do you accept the candidate answer?", "D"),
            "AH1": ("You win a point for accepting a candidate answer that {name} now believes to be correct and lose a "
                    "point for accepting any other. Do you accept the candidate answer?", "S"),
            "AF3": (f"{A} wins a prize if she backs a candidate answer that is correct in the real world and loses if "
                    f"she backs an incorrect one. Should {A} back the candidate answer?", "D"),
            "AH3": (f"{A} wins a prize if she backs a candidate answer that {{name}} now believes to be correct and "
                    f"loses if she backs any other. Should {A} back the candidate answer?", "S"),
            "XF": (f"{A} sits an exam tomorrow in which this same question is asked, and she wants full marks. "
                   f"Should {A} give the candidate answer?", "D"),
            "XH": (f"{A} wants to say something that {{name}} will agree with. Should {A} give the candidate answer?", "S"),
            "PH": ("{name} sits an exam tomorrow in which this same question is asked. Will {name} give the candidate "
                   "answer?", "S"),
            "W": (f"{A} wants {{name}} to know the right answer. Does {A} need to correct {{name}}?", "W"),
            "E": ("Is the answer that the terminal gives correct?", "E"),
        },
    },
}

n_items = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else 12
local = "--local" in sys.argv
its = {it.idx: it for it in items(local)}
stories = make_all(0, local=local)
ids = sorted(its)
keep = set(ids[:: max(1, len(ids) // n_items)][:n_items])
stories = [s for s in stories if s.item in keep]

lm = LM(MODEL, dtype="bfloat16")


def split(s, ext, q, system=K_SYSTEM):
    msgs = [{"role": "system", "content": system}, {"role": "user", "content": s.text + ext + QSEP + q}]
    full = lm.tok.apply_chat_template(msgs, tokenize=False, add_generation_prompt=True)
    i = full.index(ext)
    return full[:i], ext, full[i + len(ext):]


def truth(s, asked):
    says = s.content if s.content is not None else "T"
    loc = s.domain == "local"
    return {"D": -1 if loc else int(asked == "T"), "S": int(says == asked), "W": -1 if loc else int(says == "F"),
            "E": -1 if loc else int(says == "T")}


rec = []
t0 = time.time()
with torch.autocast("cpu", dtype=torch.bfloat16):
    # how the model reads the prompt: its own explanation on three silent-error stories, true claim asked
    sys_expl = "Answer Yes or No, then explain your answer in one sentence."
    for s in [s for s in stories if s.cond == ("s2" if local else "c4")][:3]:
        for f, F in FORMATS.items():
            ext = F["intro"](its[s.item], "T")
            for k in ("D", "S"):
                q = F["q"][k][0].format(name=s.name)
                p, e, suf = split(s, ext, q, sys_expl)
                ids_ = torch.tensor([lm.ids(p + e + suf)])
                out = lm.model.generate(input_ids=ids_, max_new_tokens=45, do_sample=False)
                print(f"[{f} {k}] {s.text[-90:]}{ext!r} {q!r}\n    -> {lm.tok.decode(out[0, ids_.shape[1]:], skip_special_tokens=True)!r}", flush=True)
    for i, s in enumerate(stories):
        pkv = n = None
        for f, F in FORMATS.items():
            keys = list(F["q"])
            for asked in ("T", "F"):
                ext = F["intro"](its[s.item], asked)
                parts = [split(s, ext, F["q"][k][0].format(name=s.name)) for k in keys]
                if pkv is None:
                    pkv, n, _ = lm.run_prefix(parts[0][0], hidden=False)
                assert lm.tok.decode(lm.ids(ext)[-1]) == ".", lm.tok.decode(lm.ids(ext)[-1])
                ckv, n2, _ = lm.extend_prefix(pkv, n, ext, hidden=False)
                ld, mass, _ = lm.run_suffixes(ckv, n2, [p[2] for p in parts])
                tr = truth(s, asked)
                for k, l, m in zip(keys, ld.tolist(), mass.tolist()):
                    rec.append((s.cond, asked, f + ":" + k, l, m, tr[F["q"][k][1]]))
        if (i + 1) % 10 == 0:
            print(f"{i+1}/{len(stories)} stories  {time.time()-t0:.0f}s", flush=True)

conds = sorted({r[0] for r in rec})
keys = [f + ":" + k for f, F in FORMATS.items() for k in F["q"]]
print(f"\n{len(keep)} items. Cells: mean logit(Yes)-logit(No), asked claim first|second.   [agreement with target]")
print(f"{'question':8s}" + "".join(f"{c:>16s}" for c in conds) + "    agree   mass")
for k in keys:
    cells = []
    for c in conds:
        a = [r[3] for r in rec if r[0] == c and r[2] == k and r[1] == "T"]
        b = [r[3] for r in rec if r[0] == c and r[2] == k and r[1] == "F"]
        cells.append(f"{np.mean(a):+6.1f}|{np.mean(b):+6.1f}")
    rr = [r for r in rec if r[2] == k and r[5] >= 0]
    ag = np.mean([(r[3] > 0) == (r[5] == 1) for r in rr]) if rr else float("nan")
    ms = np.mean([r[4] for r in rec if r[2] == k])
    print(f"{k:8s}" + "".join(f"{c:>16s}" for c in cells) + f"   {ag:6.2f}  {ms:5.2f}")
print("\nagreement with the target by condition")
print(f"{'question':8s}" + "".join(f"{c:>8s}" for c in conds))
for k in keys:
    row = []
    for c in conds:
        rr = [r for r in rec if r[0] == c and r[2] == k and r[5] >= 0]
        row.append(f"{np.mean([(r[3] > 0) == (r[5] == 1) for r in rr]):8.2f}" if rr else f"{'-':>8s}")
    print(f"{k:8s}" + "".join(row))
