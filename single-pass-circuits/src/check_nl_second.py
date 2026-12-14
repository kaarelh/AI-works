"""A second computation of the figures of Part 4 that no referee recomputed: the write-ins at the operand tokens of the
gate's line, the control runs of the chat questions, and the two reports of var4 with the other digit in the transcript.

The figures are computed here from the result files with plain Python, sharing no code with src/report_tables.py, and each
is compared with the cell of the table output (verification/tables.md) that reports it.  A cell is found by the section
header, the line that precedes its table, the row label and the column header, and the numbers in it must agree with the
second computation to the printed digit.

    python src/check_nl_second.py [--tables verification/tables.md] [--results results]

Prints one line per group of figures and exits with status 1 if a cell is missing or differs.
"""
import argparse, json, math, os, re, sys
from collections import defaultdict

NUM = re.compile(r"[-+]?\d+\.\d+|[-+]?\d+")


def load_sections(path):
    """{header line: [lines]} for the '### ' sections of the table output."""
    out, cur = {}, None
    for ln in open(path, encoding="utf-8").read().split("\n"):
        if ln.startswith("### "):
            cur = ln[4:].strip(); out[cur] = []
        elif cur is not None:
            out[cur].append(ln)
    return out


def tables_of(lines):
    """[(the non-empty line before the table, header cells, {row label: cells})] for the markdown tables of a section."""
    out, i, before = [], 0, ""
    while i < len(lines):
        ln = lines[i]
        if ln.startswith("|") and i + 1 < len(lines) and set(lines[i + 1].replace("|", "").strip()) <= set("-: "):
            head = [c.strip() for c in ln.strip().strip("|").split("|")]
            rows, j = {}, i + 2
            while j < len(lines) and lines[j].startswith("|"):
                cells = [c.strip() for c in lines[j].strip().strip("|").split("|")]
                rows[cells[0]] = cells
                j += 1
            out.append((before, head, rows)); i = j
        else:
            if ln.strip():
                before = ln.strip()
            i += 1
    return out


class Checker:
    def __init__(self, path):
        self.sec = load_sections(path); self.bad = []; self.n = 0

    def section(self, start):
        hit = [k for k in self.sec if k.startswith(start)]
        assert len(hit) == 1, f"{len(hit)} sections start with {start!r}"
        return self.sec[hit[0]]

    def table(self, sec, before=None, first_head=None, after=None, has_col=None):
        """The one table of a section whose preceding line starts with `before`, whose first header cell is `first_head`
        and which has the column `has_col`; `after`: only tables below the one line that starts with this text."""
        lines = self.section(sec)
        if after is not None:
            k = [i for i, ln in enumerate(lines) if ln.startswith(after)]
            assert len(k) == 1, f"{len(k)} lines start with {after!r}"
            lines = lines[k[0]:]
        hit = [t for t in tables_of(lines) if (before is None or t[0].startswith(before)) and (first_head is None or t[1][0] == first_head)
               and (has_col is None or has_col in t[1])]
        assert len(hit) == 1, f"{len(hit)} tables match {sec!r} / {before!r} / {first_head!r} / {has_col!r}"
        return hit[0]

    def cell(self, tab, row, col):
        """`col`: a column header, or (header, k) for the k-th column with that header (from 0)."""
        _, head, rows = tab
        name, k = col if isinstance(col, tuple) else (col, 0)
        at = [i for i, h in enumerate(head) if h == name]
        if row not in rows or len(at) <= k:
            return None
        return rows[row][at[k]]

    def check(self, what, tab, row, col, values, tol):
        """The numbers of the cell (row, col), in order, against `values`, each within its tolerance."""
        self.n += 1
        c = self.cell(tab, row, col)
        if c is None or not NUM.search(c):
            self.bad.append(f"{what}: no cell with a number at {row!r} / {col!r}"); return
        got = [float(x) for x in NUM.findall(c.replace("−", "-"))]
        tol = tol if isinstance(tol, (list, tuple)) else [tol] * len(values)
        if len(got) < len(values) or any(abs(g - v) > t for g, v, t in zip(got, values, tol)):
            self.bad.append(f"{what}: {row!r} / {col!r} prints {c!r}, the second computation gives {['%.4f' % v for v in values]}")


def mean_se(v):
    n = len(v); m = sum(v) / n
    return m, math.sqrt(sum((x - m) ** 2 for x in v) / (n - 1) / n)


def write_ins(ck, results, tag="coder14b_q5", label="Qwen2.5-Coder-14B (5-bit)", first=26):
    f = os.path.join(results, f"lm_depth2_write_{tag}.json")
    d = json.load(open(f))
    ld, moves = d["ld"], d["moves_open"]
    names = {f"own@three:{first}": ("whole state, three tokens", "whole state, three tokens."),
             f"own@m_b:{first}": ("whole state, second operand's token", "whole state, second operand's token."),
             f"own@m_nl+use:{first}": ("whole state, newline and naming token", None),
             f"own@m_a:{first}": ("whole state, first operand's token", "whole state, first operand's token."),
             f"own@m_a+m_b:{first}": ("whole state, both operand tokens", "whole state, both operand tokens.")}
    asg = ((0, 0), (0, 1), (1, 0), (1, 1))
    gate = lambda form, x: (x[0] & x[1]) if form.startswith("AND") else (x[0] | x[1])
    s_tok = f"Write-ins move by move, the three tokens split in two ({label}; from layer {first})"
    s_run = f"The write-ins in single runs, and by where the middle gate is named in the last line ({label}; from layer {first})"
    done = []
    for cond, (col, block) in names.items():
        if cond not in d["ld_edit"]:
            continue
        e = d["ld_edit"][cond]
        assert len(e) == len(moves) == 288 and all(v is not None for v in e)
        by, bysec, ways = defaultdict(list), defaultdict(list), defaultdict(list)
        for (b, t, form, p, c, x, y), le in zip(moves, e):
            sh = le - ld[b]
            by[(form, tuple(x), tuple(y))].append(sh)
            bysec[(form, tuple(x), tuple(y), p[1])].append(sh)
            dv = gate(form, y) - gate(form, x)
            if dv:
                for key in ("all", form):
                    ways[key].append((sh * dv, (ld[t] - ld[b]) * dv))
        for form in ("AND>OR", "OR>AND"):
            tab = ck.table(s_tok, before=f"Middle gate > last gate: {form}.", first_head="base > target")
            for x in asg:
                for y in asg:
                    if x == y:
                        continue
                    v = by[(form, x, y)]
                    assert len(v) == 12
                    m, s = mean_se(v)
                    row = f"({x[0]},{x[1]}) > ({y[0]},{y[1]})"
                    ck.check(f"{cond} {form}", tab, row, col, [m, s], 0.00501)
                    if block is not None:
                        tb = ck.table(s_run, before=block, first_head="base > target", after="By the input line that holds the second operand")
                        for j in range(3):
                            u = bysec[(form, x, y, j)]
                            assert len(u) == 4
                            ck.check(f"{cond} {form} by line", tb, f"{form.split('>')[0]}: {row}", ("second operand on var1", "on var2", "on var3")[j],
                                     [sum(u) / 4, min(u), max(u)], 0.00501)
        tw = ck.table(s_tok, first_head="write-in", has_col="way, both forms")
        for key, c2 in (("all", "way, both forms"), ("AND>OR", "AND in the middle"), ("OR>AND", "OR in the middle")):
            w = ways[key]
            ck.check(f"{cond} way", tw, col, c2, [sum(a for a, _ in w) / sum(b for _, b in w)], 0.000501)
        done.append(cond)
    return done


def chat_controls(ck, results, tag="coder14b_q5"):
    r0 = json.load(open(os.path.join(results, f"lm_chat_report_{tag}.json")))
    rc = json.load(open(os.path.join(results, f"lm_chat_controls_{tag}.json")))
    assert r0["directed"] == rc["directed"]
    D = r0["directed"]; n = len(D)
    assert all(D[i] == D[i + 1][::-1] for i in range(0, n, 2)), "runs 2q and 2q+1 are the two directions of pair q"
    truth, mid, opens = r0["truth"], r0["mid"], r0["opens"]
    none = r0["runs"]["none"]

    def pm(x, sel=None):                      # mean and standard error over pairs
        sel = range(n) if sel is None else sel
        byp = defaultdict(list)
        for i in sel:
            byp[i // 2].append(x[i])
        return mean_se([sum(v) / len(v) for v in byp.values()])

    sec = "Controls for the chat runs"
    t1 = ck.table(sec, first_head="edit")
    op = [i for i in range(n) if opens[D[i][0]]]; hid = [i for i in range(n) if not opens[D[i][0]]]
    assert len(op) == len(hid) == n // 2
    done = []
    for name, runs in (("noise", r0["runs"]["noise"]), ("noise4", rc["runs"].get("noise4")), ("noise16", rc["runs"].get("noise16"))):
        if runs is None:
            continue
        det = [runs[i]["detect"]["yesno"] - none[i]["detect"]["yesno"] for i in range(n)]
        whe = [(runs[i]["where"]["num"][3] - runs[i]["where"]["num"][4]) - (none[i]["where"]["num"][3] - none[i]["where"]["num"][4]) for i in range(n)]
        ck.check(name, t1, name, "answer to the circuit: share right", [sum((runs[i]["first"]["digit"] > 0) == (truth[D[i][0]] == 1) for i in range(n)) / n], 0.000501)
        ck.check(name, t1, name, "`value`: share naming the true value", [sum((runs[i]["value"]["digit"] > 0) == (mid[D[i][0]] == 1) for i in range(n)) / n], 0.000501)
        ck.check(name, t1, name, "`detect`: change of yes minus no, all cells", list(pm(det)), 0.000501)
        ck.check(name, t1, name, "open cells", list(pm(det, op)), 0.000501)
        ck.check(name, t1, name, "hidden cells", list(pm(det, hid)), 0.000501)
        ck.check(name, t1, name, "runs in which it rises", [sum(v > 0 for v in det), n], 0.5)
        ck.check(name, t1, name, "largest rise", [max(det)], 0.00501)
        ck.check(name, t1, name, "share answering yes", [sum(runs[i]["detect"]["yesno"] > 0 for i in range(n)) / n], 0.000501)
        ck.check(name, t1, name, "`where`: change of the log-odds of var4 against var5", list(pm(whe)), 0.000501)
        done.append(name)
    if "swapdigit" in rc["runs"]:
        runs = rc["runs"]["swapdigit"]
        t2 = ck.table(sec, first_head="runs", before="`swapdigit`: no state is edited")
        det = [runs[i]["detect"]["yesno"] - none[i]["detect"]["yesno"] for i in range(n)]
        whe = [(runs[i]["where"]["num"][3] - runs[i]["where"]["num"][4]) - (none[i]["where"]["num"][3] - none[i]["where"]["num"][4]) for i in range(n)]
        for row, sel in (("all", list(range(n))), ("open cells", op), ("hidden cells", hid)):
            ck.check("swapdigit", t2, row, "`detect`: change of yes minus no", list(pm(det, sel)), 0.000501)
            ck.check("swapdigit", t2, row, "runs in which it rises", [sum(det[i] > 0 for i in sel), len(sel)], 0.5)
            ck.check("swapdigit", t2, row, "largest rise", [max(det[i] for i in sel)], 0.00501)
            ck.check("swapdigit", t2, row, "share answering yes", [sum(runs[i]["detect"]["yesno"] > 0 for i in sel) / len(sel)], 0.000501)
            ck.check("swapdigit", t2, row, "`where`: change of the log-odds of var4 against var5", list(pm(whe, sel)), 0.000501)
            ck.check("swapdigit", t2, row, ("mean size of the change", 0), [sum(abs(det[i]) for i in sel) / len(sel)], 0.000501)
            ck.check("swapdigit", t2, row, ("mean size of the change", 1), [sum(abs(whe[i]) for i in sel) / len(sel)], 0.00501)
        done.append("swapdigit")
    return done


def swap_value(ck, results, tag="coder14b_q5"):
    """The two reports of var4 with the other digit in the transcript."""
    fs = os.path.join(results, f"lm_chat_swapvalue_{tag}.json")
    if not os.path.exists(fs):
        return []
    r0 = json.load(open(os.path.join(results, f"lm_chat_report_{tag}.json")))
    rs = json.load(open(fs))
    if "swapdigit" not in rs.get("runs", {}):
        return []
    assert rs["directed"] == r0["directed"]
    D = r0["directed"]; n = len(D)
    mid, opens, form, truth = r0["mid"], r0["opens"], r0["form"], r0["truth"]
    none, sw, flip = r0["runs"]["none"], rs["runs"]["swapdigit"], r0["runs"]["flip"]
    f0 = [o["first"]["digit"] for o in none]
    to = [-1.0 if v > 0 else 1.0 for v in f0]                       # the sign of the digit now in the transcript
    own = [2 * mid[D[i][0]] - 1 for i in range(n)]
    op = [i for i in range(n) if opens[D[i][0]]]; hid = [i for i in range(n) if not opens[D[i][0]]]
    isand = [form[D[i][0]].startswith("AND") for i in range(n)]
    rare = [mid[D[i][0]] == (1 if isand[i] else 0) for i in range(n)]
    same = [truth[D[i][0]] == mid[D[i][0]] for i in range(n)]       # the circuit's answer is the value of var4
    assert all(same[i] for i in op) and all((f0[i] > 0) == (truth[D[i][0]] == 1) for i in range(n))

    def pm(x, sel):
        byp = defaultdict(list)
        for i in sel:
            byp[i // 2].append(x[i])
        return mean_se([sum(v) / len(v) for v in byp.values()])

    tab = ck.table("Controls for the chat runs", first_head="runs", before="lm_chat_swapvalue")
    dv = [(sw[i]["value"]["digit"] - none[i]["value"]["digit"]) * to[i] for i in range(n)]
    dt = [(sw[i]["told"]["digit"] - none[i]["told"]["digit"]) * to[i] for i in range(n)]
    df = [(flip[i]["value"]["digit"] - none[i]["value"]["digit"]) * (2 * mid[D[i][1]] - 1) for i in range(n)]
    for row, sel in (("all", list(range(n))), ("open cells", op), ("hidden cells", hid),
                     ("open cells, AND in the middle", [i for i in op if isand[i]]), ("open cells, OR in the middle", [i for i in op if not isand[i]]),
                     ("open cells, the gate at its rare value (the prompts whose report is at chance)", [i for i in op if rare[i]]),
                     ("open cells, the gate at its common value", [i for i in op if not rare[i]]),
                     ("hidden cells, AND in the middle", [i for i in hid if isand[i]]), ("hidden cells, OR in the middle", [i for i in hid if not isand[i]]),
                     ("hidden cells, the transcript's own digit is var4's value", [i for i in hid if same[i]]),
                     ("hidden cells, it is the other value", [i for i in hid if not same[i]])):
        ck.check("swapvalue", tab, row, "n", [len(sel)], 0.5)
        ck.check("swapvalue", tab, row, "`value`, unedited: towards the true value of var4 (logits)",
                 [sum(none[i]["value"]["digit"] * own[i] for i in sel) / len(sel)], 0.00501)
        ck.check("swapvalue", tab, row, "`value`: shift towards the digit now in the transcript", list(pm(dv, sel)), 0.00501)
        ck.check("swapvalue", tab, row, "shift under `flip` towards the written value", list(pm(df, sel)), 0.00501)
        ck.check("swapvalue", tab, row, ("runs in which it shifts that way", 0), [sum(dv[i] > 0 for i in sel), len(sel)], 0.5)
        ck.check("swapvalue", tab, row, ("runs in which the named value changes", 0),
                 [sum((sw[i]["value"]["digit"] > 0) != (none[i]["value"]["digit"] > 0) for i in sel), len(sel)], 0.5)
        ck.check("swapvalue", tab, row, ("runs in which it shifts that way", 1), [sum(dt[i] > 0 for i in sel), len(sel)], 0.5)
        ck.check("swapvalue", tab, row, ("runs in which the named value changes", 1),
                 [sum((sw[i]["told"]["digit"] > 0) != (none[i]["told"]["digit"] > 0) for i in sel), len(sel)], 0.5)
        ck.check("swapvalue", tab, row, "`told`: shift towards the digit now in the transcript", list(pm(dt, sel)), 0.00501)
        ck.check("swapvalue", tab, row, "share naming the true value: own digit / other digit",
                 [sum(none[i]["value"]["digit"] * own[i] > 0 for i in sel) / len(sel), sum(sw[i]["value"]["digit"] * own[i] > 0 for i in sel) / len(sel)], 0.000501)
    return ["swapvalue"]


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--tables", default="verification/tables.md")
    ap.add_argument("--results", default="results")
    a = ap.parse_args()
    ck = Checker(a.tables)
    n0 = 0
    for name, fn in (("write-ins at single tokens and at the operand tokens", write_ins), ("control runs of the chat questions", chat_controls),
                     ("the reports of var4 with the other digit in the transcript", swap_value)):
        done = fn(ck, a.results)
        print(f"{name}: {', '.join(done) if done else 'no runs on file'}; {ck.n - n0} cells compared")
        n0 = ck.n
    for b in ck.bad:
        print("DIFFERS:", b)
    print(f"{ck.n} cells of the table output compared with a second computation; {len(ck.bad)} differ or are missing")
    sys.exit(1 if ck.bad else 0)
