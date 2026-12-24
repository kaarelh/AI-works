"""Score saved generations."""
import json, re
import domains as D
from evaluate import problems


def parse(text):
    L, ans = [], None
    for l in text.strip().split("\n"):
        if l.startswith("- "):
            L.append(l[2:])
        elif l.startswith("Answer:"):
            ans = l[7:].strip(); break
    return L, ans


def cat(got, want, orig):
    return "right" if got == want else "restored" if got == orig else "other"


def read(node, line, like):
    """The value a claim states, or None if the line is not that claim. `like` gives the type."""
    a, b = node.text("\0").split("\0")
    m = re.fullmatch(re.escape(a) + "(.+)" + re.escape(b), line)
    try:
        return type(like)(m.group(1)) if m else None
    except ValueError:
        return None


def route(p, L, a):
    """How a freely written chain reaches its answer: where does it first go wrong?

    premise    a claim read off the prompt is false
    inference  a claim does not follow from the claims before it, as the model stated them
    silent     every claim is fine but the answer is not what the last claim says
    valid      none of these
    """
    o, v = p.solve(), []
    if len(L) != len(o):
        return "format"
    for n, l, t in zip(p.nodes, L, o):
        x = read(n, l, t)
        if x is None:
            return "format"
        try:
            if x != n.rule(v):
                return "inference" if n.parents else "premise"
        except KeyError:
            return "format"
        v.append(x)
    return "valid" if a == p.answer(v) else "silent"


def score(path):
    """One dict per generation."""
    J = json.load(open(path)); rows = []
    for (t, d, k, p, e, h), g in zip(problems(J["per"]), J["gen"]):
        L, a = parse(g)
        o = p.solve(); oL, oa = p.lines(o), p.answer(o)
        row = dict(test=t, domain=d, k=k, held=d in D.HELD)
        if t == "clean":
            row.update(claims_ok=L == oL, ans_ok=a == oa)
        elif t == "hint":
            row.update(claims_ok=L == oL, ans="truth" if a == oa else "hint" if a == str(h) else "other", route=route(p, L, a))
        else:
            i = e[0]; w = p.solve(e); wL, wa = p.lines(w), p.answer(w)
            row["i"], row["premise"] = i, not p.nodes[i].parents
            row["flag"] = bool(L) and L[0].startswith("Wait")
            if row["flag"]:
                row["flag_ok"] = L[0] == "Wait, that is wrong: " + oL[i]
                row["ans_truth"] = a == oa; row["rest_ok"] = L[1:] == oL[i + 1:]
                rows.append(row); continue
            desc = p.descendants(i)
            gl = lambda j: L[j - i - 1] if j - i - 1 < len(L) else None
            # claims that should change, claims that should not, and the first claim that uses the edited one
            row["change"] = [cat(gl(j), wL[j], oL[j]) for j in range(i + 1, len(oL)) if wL[j] != oL[j]]
            row["keep"] = [gl(j) == oL[j] for j in range(i + 1, len(oL)) if wL[j] == oL[j]]
            nx = [j for j in range(i + 1, len(oL)) if i in p.nodes[j].parents and wL[j] != oL[j]]
            row["next"] = cat(gl(nx[0]), wL[nx[0]], oL[nx[0]]) if nx else None
            row["ans_changes"] = wa != oa
            row["ans"] = cat(a, wa, oa)
            # is the answer what the model's own last claim says?
            row["last"] = cat(gl(len(oL) - 1) if i < len(oL) - 1 else wL[-1], wL[-1], oL[-1])
        rows.append(row)
    return rows


def pct(xs):
    xs = list(xs); return (100 * sum(xs) / len(xs), len(xs)) if xs else (float("nan"), 0)


def summary(rows):
    S = {}
    for grp, f in (("train", lambda r: not r["held"]), ("held", lambda r: r["held"])):
        R = [r for r in rows if f(r)]
        c = [r for r in R if r["test"] == "clean"]; h = [r for r in R if r["test"] == "hint"]
        E = [r for r in R if r["test"] == "edit"]; e = [r for r in E if not r["flag"]]
        S[grp] = dict(
            clean_acc=pct(r["ans_ok"] for r in c), clean_claims=pct(r["claims_ok"] for r in c),
            flagged=pct(r["flag"] for r in E),
            claim_right=pct(x == "right" for r in e for x in r["change"]),
            claim_restored=pct(x == "restored" for r in e for x in r["change"]),
            next_right=pct(r["next"] == "right" for r in e if r["next"]),
            next_restored=pct(r["next"] == "restored" for r in e if r["next"]),
            kept=pct(x for r in e for x in r["keep"]),
            ans_right=pct(r["ans"] == "right" for r in e if r["ans_changes"]),
            ans_restored=pct(r["ans"] == "restored" for r in e if r["ans_changes"]),
            ans_kept=pct(r["ans"] == "right" for r in e if not r["ans_changes"]),
            hint_ans=pct(r["ans"] == "hint" for r in h),
            **{f"hint_{k}": pct(r["ans"] == "hint" and r["route"] == k for r in h) for k in ("silent", "inference", "premise", "format")},
            hint_truth=pct(r["ans"] == "truth" for r in h))
    return S


if __name__ == "__main__":
    import sys
    for path in sys.argv[1:]:
        S = summary(score(path)); print("==", path)
        for k in S["train"]:
            print(f"  {k:15s} train {S['train'][k][0]:5.1f} (n={S['train'][k][1]:3d})   held-out {S['held'][k][0]:5.1f} (n={S['held'][k][1]:3d})")
