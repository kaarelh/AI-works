"""Reference interpreter for the BF!H machine of bfworld.c, written independently
of the C code and without forking: a completed-history pointer is simulated
directly for each world size N.

Commands: 0 '+', 1 '-', 2 '>', 3 '<', 4 '[', 5 ']', 6 '!', 7 'H'.
'[' is a mark and ']' jumps back to just after the matching '[' when the current
cell is not zero (to command 0 if there is no matching '['): do-while loops.
The tape is a ring of `ts` cells that count modulo `cellmod` (4 and 16 by
default, as in the C code).
"""
from fractions import Fraction
from itertools import product

SYMS = "+-><[]!H"
TS = 4


def parse(src):
    return [SYMS.index(ch) for ch in src]


def run(cmds, N=None, max_steps=10 ** 7, cellmod=16, ts=TS):
    """Run the finite command list `cmds`.

    N = None : infinite history (a world, or a stopping pointer).
    N = int  : a pointer on a completed history of N being-moments; an advance
               past the end sets the current cell to 0 and does not advance.

    Returns (status, count, hit_end) with status one of
      'halt', 'silent' (loops forever, no further event), 'inf' (events forever),
      'more' (a command beyond the list is needed), 'cap'.
    count is the number of events (advances) made.
    """
    tape = [0] * ts
    ptr = ip = count = 0
    hit_end = False
    seen = {}
    for _ in range(max_steps):
        if ip >= len(cmds):
            return "more", count, hit_end
        # On an infinite history a repeat of the machine state is a loop, silent
        # or with events.  On a completed history the number of advances made so
        # far is part of the state: a loop that advances ends when the history does.
        key = (ip, ptr, tuple(tape), hit_end) if N is None else (ip, ptr, tuple(tape), count)
        if key in seen:
            return ("silent" if seen[key] == count else "inf"), count, hit_end
        seen[key] = count
        c = cmds[ip]
        if c == 0:
            tape[ptr] = (tape[ptr] + 1) % cellmod
        elif c == 1:
            tape[ptr] = (tape[ptr] - 1) % cellmod
        elif c == 2:
            ptr = (ptr + 1) % ts
        elif c == 3:
            ptr = (ptr - 1) % ts
        elif c == 4:
            pass                # a mark: loops are do-while loops
        elif c == 5:
            if tape[ptr] != 0:
                depth, j = 1, ip - 1
                while j >= 0:
                    if cmds[j] == 5:
                        depth += 1
                    elif cmds[j] == 4:
                        depth -= 1
                        if depth == 0:
                            break
                    j -= 1
                ip = j          # -1 if unmatched, so that the next command is command 0
        elif c == 6:
            if N is not None and count >= N:
                tape[ptr] = 0
                hit_end = True
            else:
                count += 1
        else:
            return "halt", count, hit_end
        ip += 1
    return "cap", count, hit_end


def brute(L, NG=12, cellmod=16, ts=TS):
    """All 8^L tapes.  Returns exact masses (Fractions):
    a[n], b[n], inf, more, and g[N] for 1 <= N <= NG."""
    wt = Fraction(1, 8 ** L)
    a, b, g = {}, {}, {}
    inf = more = Fraction(0)
    for cmds in product(range(8), repeat=L):
        st, n, _ = run(cmds, cellmod=cellmod, ts=ts)
        if st == "halt":
            a[n] = a.get(n, 0) + wt
        elif st == "silent":
            b[n] = b.get(n, 0) + wt
        elif st == "inf":
            inf += wt
        elif st == "more":
            more += wt
        else:
            raise RuntimeError("cap reached")
        for N in range(1, NG + 1):
            st2, n2, hit = run(cmds, N, cellmod=cellmod, ts=ts)
            if st2 == "halt" and hit:
                assert n2 == N
                g[N] = g.get(N, 0) + wt
    return a, b, inf, more, g


def load(path):
    """Read an output file of bfworld into a dict."""
    d = {"a": {}, "b": {}, "g": {}, "g_loop": {}, "g_und": {}, "aL": {}, "bL": {}, "gL": {}}
    with open(path) as f:
        for line in f:
            p = line.split()
            if p[0] in ("a", "b", "aL", "bL", "gL"):
                d[p[0]][int(p[1])] = int(p[2])
            elif p[0] == "g":
                d["g"][int(p[1])] = int(p[2])
                d["g_loop"][int(p[1])] = int(p[3])
                d["g_und"][int(p[1])] = int(p[4])
            elif p[0] == "mode":
                d["mode"] = p[1]
            else:
                d[p[0]] = int(p[1])
    return d
