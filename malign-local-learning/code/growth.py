"""Growth runs with rent on small Boolean circuits, and checks of the note's lemmas.

Model (the circuit toy of malign-prior-toy, Section 7): k input wires; a gate is
(tt, a, b) with tt one of the 16 two-input truth tables (bit 2*va+vb is the output
on the pair (va, vb)) and a, b pointers to earlier wires (inputs 0..k-1, then the
gates in order).  A function of the inputs is an integer of 2^k bits; bit u is the
value at the input with x_{i+1} = (u >> i) & 1.

Data are a mask `dmask` of inputs and a target table; err(h) is the number of data
points where h differs from the target.

A growth run (note, Definition 1) starts from the best trivial hypothesis (a
constant, or an input that varies on the data, or its negation) and repeatedly
appends an admissible block: a list of at most `leap` gates whose last gate has
strictly fewer errors than the current hypothesis, of the least length for which
such a list exists.  Here leap is 1 or 2.

Nothing in this file is random except where a `random.Random` is passed in.
"""
import random

ALL_TABLES = tuple(range(16))
# the fourteen unate (threshold) tables: all but XOR (0b0110) and XNOR (0b1001)
UNATE_TABLES = tuple(t for t in range(16) if t not in (0b0110, 0b1001))


def input_tables(k):
    res = []
    for i in range(k):
        t = 0
        for u in range(1 << k):
            if (u >> i) & 1:
                t |= 1 << u
        res.append(t)
    return res


def full_mask(k):
    return (1 << (1 << k)) - 1


def gate(tt, a, b, mask):
    r = 0
    if tt & 1:
        r |= ~a & ~b
    if tt & 2:
        r |= ~a & b
    if tt & 4:
        r |= a & ~b
    if tt & 8:
        r |= a & b
    return r & mask


def popcount(x):
    return bin(x).count("1")


class Data:
    def __init__(self, k, dmask, target):
        self.k = k
        self.mask = full_mask(k)
        self.dmask = dmask & self.mask
        self.target = target & self.mask
        self.inputs = input_tables(k)
        self.n = popcount(self.dmask)
        assert self.n > 0
        self.frozen = [i for i in range(k)
                       if (self.inputs[i] & self.dmask) in (0, self.dmask)]

    def err(self, table):
        return popcount((table ^ self.target) & self.dmask)


class Circuit:
    """Inputs plus a list of gates; wire w < k is an input, wire k+i is gate i."""

    def __init__(self, data):
        self.data = data
        self.gates = []                      # (tt, a, b)
        self.tabs = list(data.inputs)        # truth tables of all wires
        self.block_of = []                   # stage at which each gate was added

    def copy(self):
        c = Circuit(self.data)
        c.gates = list(self.gates)
        c.tabs = list(self.tabs)
        c.block_of = list(self.block_of)
        return c

    def append(self, g, stage):
        tt, a, b = g
        self.gates.append(g)
        self.tabs.append(gate(tt, self.tabs[a], self.tabs[b], self.data.mask))
        self.block_of.append(stage)

    def nwires(self):
        return len(self.tabs)


def trivial_hypotheses(data):
    """(name, table) for the constants and for +/- the inputs that vary on the data."""
    out = [("0", 0), ("1", data.mask)]
    for i in range(data.k):
        if i in data.frozen:
            continue
        out.append(("x%d" % (i + 1), data.inputs[i]))
        out.append(("~x%d" % (i + 1), data.inputs[i] ^ data.mask))
    return out


def improving_blocks(circ, cur_err, leap, tables=ALL_TABLES):
    """All admissible blocks for `circ`: the improving blocks of the least length <= leap.

    Returns (length, blocks) with blocks a list of (gates, last_table); length is 0
    and the list empty if no block of at most `leap` gates improves.  For length 2
    the second gate reads the first (otherwise it alone would be an improving block
    of length 1), so the enumeration is exhaustive.
    """
    d = circ.data
    n = circ.nwires()
    tabs = circ.tabs
    one = []
    first = {}                               # table of a first gate -> list of gates
    for tt in tables:
        for a in range(n):
            for b in range(n):
                t = gate(tt, tabs[a], tabs[b], d.mask)
                if d.err(t) < cur_err:
                    one.append((((tt, a, b),), t))
                first.setdefault(t, []).append((tt, a, b))
    if one or leap < 2:
        return (1 if one else 0), one
    two = []
    for t1, g1s in first.items():
        seconds = []
        for tt in tables:
            for w in range(n + 1):
                for (a, b) in ((n, w), (w, n)) if w != n else ((n, n),):
                    ta = t1 if a == n else tabs[a]
                    tb = t1 if b == n else tabs[b]
                    t = gate(tt, ta, tb, d.mask)
                    if d.err(t) < cur_err:
                        seconds.append(((tt, a, b), t))
        for g1 in g1s:
            for g2, t in seconds:
                two.append(((g1, g2), t))
    return (2 if two else 0), two


def seen_pairs(ta, tb, dmask):
    """Set of pairs (va, vb) that the two wires take on the data."""
    s = set()
    m = dmask
    if ~ta & ~tb & m:
        s.add((0, 0))
    if ~ta & tb & m:
        s.add((0, 1))
    if ta & ~tb & m:
        s.add((1, 0))
    if ta & tb & m:
        s.add((1, 1))
    return s


def check_block(circ, block, cur_err=None):
    """Check Lemma 1 and Lemma 2 for the gates of an admissible block appended to circ.

    Lemma 1(a) and Lemma 2 are always checked.  If `cur_err` is given (a block is
    improving if its last gate has error < cur_err), Lemma 1(b) and 1(c) are checked
    as well.  Returns a list of violation strings (empty if all hold)."""
    d = circ.data
    m = d.dmask
    c = circ.copy()
    bad = []
    if cur_err is not None:
        n0 = circ.nwires()
        nb = len(block)
        # Lemma 1(b): every gate of the block is its last gate or an ancestor of it
        needed = {n0 + nb - 1}
        for i in range(nb - 1, -1, -1):
            if n0 + i in needed:
                needed.update(block[i][1:])
        for i in range(nb):
            if n0 + i not in needed:
                bad.append("not an ancestor of the last gate: %r" % (block[i],))
        # Lemma 1(c): replace a gate other than the last by a function that on the data
        # is a constant or an earlier wire or its negation; the block must not improve
        for i in range(nb - 1):
            tabs = list(circ.tabs)
            for g in block[:i]:
                tabs.append(gate(g[0], tabs[g[1]], tabs[g[2]], d.mask))
            subs = {0, d.mask}
            for tw in tabs:
                subs.add(tw)
                subs.add(tw ^ d.mask)
            for psi in subs:
                w = tabs + [psi]
                for g in block[i + 1:]:
                    w.append(gate(g[0], w[g[1]], w[g[2]], d.mask))
                if d.err(w[-1]) < cur_err:
                    bad.append("still improving after replacing gate %d: %r" % (i, block))
                    break
    for g in block:
        tt, a, b = g
        ta, tb = c.tabs[a], c.tabs[b]
        t = gate(tt, ta, tb, d.mask)
        # Lemma 1(a), first half: not constant on the data
        if (t & m) in (0, m):
            bad.append("constant on data: %r" % (g,))
        # Lemma 1(a), second half: agrees on the data with no earlier wire nor its negation
        for w, tw in enumerate(c.tabs):
            if ((t ^ tw) & m) in (0, m):
                bad.append("repeats wire %d on data: %r" % (w, g))
        # Lemma 2(i): no pointer to a frozen input, no double pointer
        if a in d.frozen or b in d.frozen:
            bad.append("reads frozen input: %r" % (g,))
        if a == b:
            bad.append("double pointer: %r" % (g,))
        # Lemma 2(ii): at least three pairs seen
        sp = seen_pairs(ta, tb, m)
        if len(sp) < 3:
            bad.append("fewer than three pairs: %r" % (g,))
        # Lemma 2(iii): with three pairs seen the gate is gamma xor (a' or b') on them
        if len(sp) == 3:
            (alpha, beta), = set([(0, 0), (0, 1), (1, 0), (1, 1)]) - sp
            ao = ta if alpha else ta ^ d.mask
            bo = tb if beta else tb ^ d.mask
            inc = ao | bo
            if ((t ^ inc) & m) not in (0, m):
                bad.append("not of inclusive/exclusive type: %r" % (g,))
        c.append(g, -1)
    return bad


def grow(data, leap=2, rng=None, rule="uniform", tables=ALL_TABLES, check=False,
         max_stages=64):
    """One growth run.  Returns a dict with the circuit, the hypothesis table, the
    error after each stage, and (if check) counts of blocks checked and violations.

    rule: "uniform" picks uniformly among admissible blocks; "steepest" picks
    uniformly among the admissible blocks of least error; "first" takes the first
    in enumeration order.
    """
    rng = rng or random.Random(0)
    triv = trivial_hypotheses(data)
    best = min(data.err(t) for _, t in triv)
    cands = [(nm, t) for nm, t in triv if data.err(t) == best]
    name0, hyp = cands[0] if rule == "first" else rng.choice(cands)
    circ = Circuit(data)
    errs = [best]
    stats = {"blocks_checked": 0, "violations": [], "block_lengths": []}
    stage = 0
    while errs[-1] > 0 and stage < max_stages:
        length, blocks = improving_blocks(circ, errs[-1], leap, tables)
        if not blocks:
            break
        stage += 1
        if check:
            for blk, _ in blocks:
                v = check_block(circ, blk, errs[-1])
                stats["blocks_checked"] += 1
                if v:
                    stats["violations"].append((data.dmask, data.target, blk, v))
        if rule == "steepest":
            e = min(data.err(t) for _, t in blocks)
            blocks = [x for x in blocks if data.err(x[1]) == e]
        blk, t = blocks[0] if rule == "first" else rng.choice(blocks)
        for g in blk:
            circ.append(g, stage)
        hyp = t
        errs.append(data.err(t))
        stats["block_lengths"].append(length)
    return {"circuit": circ, "hypothesis": hyp, "trivial": name0 if not circ.gates else None,
            "errors": errs, "stats": stats, "stuck": errs[-1] > 0}


def active_gates(circ):
    """Indices of the gates that are the last gate or an ancestor of it."""
    k = circ.data.k
    if not circ.gates:
        return []
    act = set()
    stack = [len(circ.gates) - 1]
    while stack:
        i = stack.pop()
        if i in act:
            continue
        act.add(i)
        for p in circ.gates[i][1:]:
            if p >= k:
                stack.append(p - k)
    return sorted(act)


def classify_input(circ, u, only_active=True):
    """Classify an input u for the circuit (note, Theorem 1).

    Returns ("P", []) if every gate receives at u a pair it received on the data,
    and ("C", gates) with the list of gates that receive a new pair otherwise.
    Raises AssertionError if a read wire takes at u a value it never takes on the
    data (which Theorem 1 excludes)."""
    d = circ.data
    k = d.k
    idx = active_gates(circ) if only_active else range(len(circ.gates))
    novel = []
    for i in idx:
        tt, a, b = circ.gates[i]
        ta, tb = circ.tabs[a], circ.tabs[b]
        va, vb = (ta >> u) & 1, (tb >> u) & 1
        sp = seen_pairs(ta, tb, d.dmask)
        assert any(p[0] == va for p in sp), "wire takes an unprecedented value"
        assert any(p[1] == vb for p in sp), "wire takes an unprecedented value"
        if (va, vb) not in sp:
            novel.append(i)
    return ("C" if novel else "P"), novel


def depends_on(table, k, i):
    """Whether the function with this truth table depends on input i."""
    for u in range(1 << k):
        if not (u >> i) & 1:
            if ((table >> u) & 1) != ((table >> (u | (1 << i))) & 1):
                return True
    return False
