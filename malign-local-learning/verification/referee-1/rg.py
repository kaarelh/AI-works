"""Referee 1: an independent implementation of the note's circuit toy (note.md, Section 1).

Written from the definitions in the note, without importing or copying code/growth.py.

Conventions (mine, not the note's code):
  * an input u is an integer 0 .. 2^k - 1; x_i(u) = bit (i-1) of u, i = 1..k;
  * a function of the inputs is an integer whose bit u is its value at u;
  * a truth table tau is an integer 0..15 whose bit (va + 2*vb) is tau(va, vb)
    (the note's code uses bit 2*va + vb; the two differ by a relabelling);
  * wires are numbered 0..k-1 (inputs) and then the gates in order.

The enumeration of blocks is brute force.  The only shortcut is a memo: the set of
gates that complete a prefix of a block to an improving block depends on the prefix
only through the functions of the prefix's gates, so it is computed once per tuple
of such functions.  No structural assumption (e.g. "the second gate reads the first")
is made; such facts are checked on the output instead.
"""
import itertools
import random

ALL16 = tuple(range(16))


def tau_val(tt, va, vb):
    return (tt >> (va + 2 * vb)) & 1


def is_unate(tt):
    """Unate = monotone after negating some arguments.  Decided by brute force."""
    for na in (0, 1):
        for nb in (0, 1):
            f = lambda a, b: tau_val(tt, a ^ na, b ^ nb)
            inc = all(f(a, b) <= f(a2, b2) for a in (0, 1) for b in (0, 1)
                      for a2 in (0, 1) for b2 in (0, 1) if a <= a2 and b <= b2)
            dec = all(f(a, b) >= f(a2, b2) for a in (0, 1) for b in (0, 1)
                      for a2 in (0, 1) for b2 in (0, 1) if a <= a2 and b <= b2)
            if inc or dec:
                return True
    return False


UNATE14 = tuple(t for t in ALL16 if is_unate(t))
assert len(UNATE14) == 14


def is_threshold(tt):
    """tau(a,b) = [w1 a + w2 b >= th] for small integer weights."""
    for w1 in range(-2, 3):
        for w2 in range(-2, 3):
            for th in range(-5, 6):
                if all(tau_val(tt, a, b) == (1 if w1 * a + w2 * b >= th else 0)
                       for a in (0, 1) for b in (0, 1)):
                    return True
    return False


assert tuple(t for t in ALL16 if is_threshold(t)) == UNATE14


class Toy:
    """k inputs, data points I (iterable of inputs), target = full truth table (int)."""

    def __init__(self, k, I, target):
        self.k = k
        self.N = 1 << k
        self.FULL = (1 << self.N) - 1
        self.I = sorted(set(I))
        assert self.I
        self.dmask = sum(1 << u for u in self.I)
        self.target = target & self.FULL
        self.X = [sum(1 << u for u in range(self.N) if (u >> i) & 1) for i in range(k)]
        self.frozen = [i for i in range(k) if (self.X[i] & self.dmask) in (0, self.dmask)]

    # -- basic operations -------------------------------------------------
    def g(self, tt, ta, tb):
        r = 0
        if tt & 1:
            r |= ~ta & ~tb          # (0,0)
        if tt & 2:
            r |= ta & ~tb           # (1,0)
        if tt & 4:
            r |= ~ta & tb           # (0,1)
        if tt & 8:
            r |= ta & tb            # (1,1)
        return r & self.FULL

    def g_slow(self, tt, ta, tb):
        r = 0
        for u in range(self.N):
            if tau_val(tt, (ta >> u) & 1, (tb >> u) & 1):
                r |= 1 << u
        return r

    def err(self, t):
        return ((t ^ self.target) & self.dmask).bit_count()

    def on_data(self, t):
        return t & self.dmask

    def silent(self, t):
        return (t & self.dmask) in (0, self.dmask)

    def repeats(self, t, s):
        return ((t ^ s) & self.dmask) in (0, self.dmask)

    def trivial(self):
        out = [("0", 0), ("1", self.FULL)]
        for i in range(self.k):
            if i not in self.frozen:
                out.append(("x%d" % (i + 1), self.X[i]))
                out.append(("~x%d" % (i + 1), self.X[i] ^ self.FULL))
        return out

    def best_trivial(self):
        tr = self.trivial()
        L0 = min(self.err(t) for _, t in tr)
        return L0, [(nm, t) for nm, t in tr if self.err(t) == L0]

    # -- blocks -------------------------------------------------------------
    def improving_last(self, W, L, tables, strict=True):
        """All gates (tt,a,b) over the wires W whose error is < L (<= L if not strict)."""
        n = len(W)
        out = []
        for a in range(n):
            ta = W[a]
            for b in range(n):
                tb = W[b]
                for tt in tables:
                    e = self.err(self.g(tt, ta, tb))
                    if e < L or (not strict and e == L):
                        out.append((tt, a, b))
        return out

    def all_gates(self, n, tables):
        return [(tt, a, b) for a in range(n) for b in range(n) for tt in tables]

    def blocks_of_length(self, W, L, m, tables):
        """All improving blocks of exactly m gates for a circuit with wire functions W."""
        n = len(W)
        memo = {}

        def completions(prefix_tabs):
            key = prefix_tabs
            if key not in memo:
                memo[key] = self.improving_last(list(W) + list(prefix_tabs), L, tables)
            return memo[key]

        out = []

        def rec(prefix, prefix_tabs):
            if len(prefix) == m - 1:
                for glast in completions(prefix_tabs):
                    out.append(prefix + (glast,))
                return
            cur = list(W) + list(prefix_tabs)
            for (tt, a, b) in self.all_gates(len(cur), tables):
                t = self.g(tt, cur[a], cur[b])
                rec(prefix + ((tt, a, b),), prefix_tabs + (t,))

        rec((), ())
        return out

    def admissible(self, W, L, leap, tables=ALL16):
        """(m, blocks): the improving blocks of the least length m <= leap; (0, []) if none."""
        for m in range(1, leap + 1):
            bl = self.blocks_of_length(W, L, m, tables)
            if bl:
                return m, bl
        return 0, []

    def extend(self, W, block):
        W = list(W)
        for (tt, a, b) in block:
            W.append(self.g(tt, W[a], W[b]))
        return W

    # -- checks of the lemmas for one block ----------------------------------
    def seen_pairs(self, ta, tb):
        s = set()
        for u in self.I:
            s.add(((ta >> u) & 1, (tb >> u) & 1))
        return s

    def check_gate(self, W, gate):
        """Lemma 1(a) and Lemma 2(i)-(iii) for a gate appended to wires W. List of violations."""
        tt, a, b = gate
        ta, tb = W[a], W[b]
        t = self.g(tt, ta, tb)
        bad = []
        if self.silent(t):
            bad.append("L1a-silent")
        for w, tw in enumerate(W):
            if self.repeats(t, tw):
                bad.append("L1a-repeats-wire-%d" % w)
                break
        if a == b:
            bad.append("L2i-equal-pointers")
        if a in self.frozen or b in self.frozen:
            bad.append("L2i-frozen-input")
        if self.silent(ta) or self.silent(tb):
            bad.append("L2i-pointer-to-wire-constant-on-data")
        if self.repeats(ta, tb):
            bad.append("L2i-pointers-repeat-each-other")
        sp = self.seen_pairs(ta, tb)
        if len(sp) < 3:
            bad.append("L2ii-fewer-than-3-pairs")
        if len(sp) == 3:
            (alpha, beta), = {(0, 0), (0, 1), (1, 0), (1, 1)} - sp
            ao = ta if alpha else ta ^ self.FULL          # event f_a = alpha
            bo = tb if beta else tb ^ self.FULL
            if ao & bo & self.dmask:
                bad.append("L2iii-events-co-occur")
            inc = ao | bo
            if ((t ^ inc) & self.dmask) not in (0, self.dmask):
                bad.append("L2iii-not-gamma-xor-or")
            # exactly two tables agree with tt on the seen pairs: inclusive (unate), exclusive (xor/xnor)
            agree = [t2 for t2 in ALL16 if all(tau_val(t2, p, q) == tau_val(tt, p, q) for p, q in sp)]
            if len(agree) != 2 or sum(is_unate(t2) for t2 in agree) != 1:
                bad.append("L2iii-two-completions")
            else:
                ex = [t2 for t2 in agree if not is_unate(t2)][0]
                if ex not in (0b0110, 0b1001):
                    bad.append("L2iii-exclusive-not-xor")
        return bad

    def check_block(self, W, L, block, tables=ALL16, check_c=True):
        """All checks of Lemma 1 (a),(b),(c) and Lemma 2 for an admissible block."""
        bad = []
        n = len(W)
        cur = list(W)
        for gate in block:
            for v in self.check_gate(cur, gate):
                bad.append((gate, v))
            cur.append(self.g(gate[0], cur[gate[1]], cur[gate[2]]))
        m = len(block)
        # (b) every gate of the block other than the last is an ancestor of the last
        anc = {m - 1}
        for i in range(m - 1, -1, -1):
            if i in anc:
                for p in block[i][1:]:
                    if p >= n:
                        anc.add(p - n)
        if len(anc) != m:
            bad.append((block, "L1b-not-all-ancestors"))
        # (c) replace a non-last gate by anything that on I is constant or repeats an earlier wire
        if check_c:
            for i in range(m - 1):
                earlier = cur[:n + i]
                subs = {0, self.FULL}
                for tw in earlier:
                    subs.add(tw)
                    subs.add(tw ^ self.FULL)
                # only values on I matter; dedupe on data
                seen = set()
                for psi in subs:
                    key = psi & self.dmask
                    if key in seen:
                        continue
                    seen.add(key)
                    c2 = list(cur[:n + i]) + [psi]
                    for (tt, a, b) in block[i + 1:]:
                        c2.append(self.g(tt, c2[a], c2[b]))
                    if self.err(c2[-1]) < L:
                        bad.append((block, "L1c-still-improving-after-replacing-gate-%d" % i))
                        break
        return bad

    # -- Theorem 1 for a circuit ---------------------------------------------
    def classify(self, W, gates, u, only=None):
        """('P', None) or ('C', index of first gate with an unseen pair).  Also returns
        violations of Theorem 1(a) and of the description of case (C)."""
        k = self.k
        bad = []
        first = None
        for i, (tt, a, b) in enumerate(gates):
            if only is not None and i not in only:
                continue
            ta, tb = W[a], W[b]
            va, vb = (ta >> u) & 1, (tb >> u) & 1
            sp = self.seen_pairs(ta, tb)
            if not any(p[0] == va for p in sp) or not any(p[1] == vb for p in sp):
                bad.append("T1a-wire-takes-new-value")
            if (va, vb) not in sp:
                if first is None:
                    first = i
                    if len(sp) != 3:
                        bad.append("T1b-C-not-unique-missing-pair")
        return ("P" if first is None else "C"), first, bad

    def active(self, gates):
        k = self.k
        if not gates:
            return set()
        act = {len(gates) - 1}
        for i in range(len(gates) - 1, -1, -1):
            if i in act:
                for p in gates[i][1:]:
                    if p >= k:
                        act.add(p - k)
        return act

    def depends_on(self, t, i):
        for u in range(self.N):
            if not (u >> i) & 1:
                if ((t >> u) & 1) != ((t >> (u | (1 << i))) & 1):
                    return True
        return False

    def unexercised(self, W, gates):
        """List of (gate index, va, vb) of the truth-table entries at missing pairs."""
        out = []
        for i, (tt, a, b) in enumerate(gates):
            sp = self.seen_pairs(W[a], W[b])
            for va in (0, 1):
                for vb in (0, 1):
                    if (va, vb) not in sp:
                        out.append((i, va, vb))
        return out

    def rebuild(self, gates):
        W = list(self.X)
        for (tt, a, b) in gates:
            W.append(self.g(tt, W[a], W[b]))
        return W

    # -- growth runs -----------------------------------------------------------
    def grow(self, leap, rng, tables=ALL16, on_stage=None, max_stages=100):
        """One uniform growth run.  on_stage(W, gates, L, m, blocks) is called at each stage
        with ALL admissible blocks before one is drawn uniformly."""
        L0, best = self.best_trivial()
        name0, h = rng.choice(best)
        W = list(self.X)
        gates = []
        errs = [L0]
        lens = []
        while errs[-1] > 0 and len(lens) < max_stages:
            m, blocks = self.admissible(W, errs[-1], leap, tables)
            if not blocks:
                break
            if on_stage is not None:
                on_stage(W, gates, errs[-1], m, blocks)
            blk = rng.choice(blocks)
            W = self.extend(W, blk)
            gates = gates + list(blk)
            h = W[-1]
            errs.append(self.err(h))
            lens.append(m)
        return {"W": W, "gates": gates, "h": h, "h0": name0, "errs": errs, "lens": lens,
                "stuck": errs[-1] > 0}


def self_test():
    rng = random.Random(5)
    T = Toy(3, range(8), 0)
    for _ in range(2000):
        tt = rng.randrange(16)
        ta, tb = rng.getrandbits(8), rng.getrandbits(8)
        assert T.g(tt, ta, tb) == T.g_slow(tt, ta, tb)
    # names of some tables in my convention
    assert T.g(0b1000, T.X[0], T.X[1]) == T.X[0] & T.X[1]
    assert T.g(0b0110, T.X[0], T.X[1]) == T.X[0] ^ T.X[1]
    assert T.g(0b1110, T.X[0], T.X[1]) == T.X[0] | T.X[1]


self_test()
