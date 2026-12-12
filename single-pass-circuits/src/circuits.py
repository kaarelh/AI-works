"""Boolean circuits written as text, and the ground truth needed to interpret a model that evaluates them.

A circuit is a list of lines.  Line i defines one variable, either an input
("var3: 1") or a two-input gate ("var9: AND, var3, var5").  Gates only use
variables defined on earlier lines.
"""
from __future__ import annotations

import random
from dataclasses import dataclass, field

GATE_FN = {
    "AND": lambda a, b: a & b,
    "OR": lambda a, b: a | b,
    "XOR": lambda a, b: a ^ b,
    # Asymmetric gates, used only when asked for (they are not in the default gate set).  GT is 1 exactly when
    # the first operand is 1 and the second is 0; LT is 1 exactly when the first is 0 and the second is 1.
    # Written so that they work on single bits and on truth tables held as non-negative bitmasks.
    "GT": lambda a, b: a & ~b,
    "LT": lambda a, b: b & ~a,
}


@dataclass
class Circuit:
    names: list  # names[i]: integer label of the variable defined on line i
    kinds: list  # kinds[i]: "IN" or a gate name from GATE_FN
    args: list  # args[i]: None for inputs, (j, k) line indices of the operands for gates
    in_vals: list  # in_vals[i]: 0/1 for inputs, None for gates

    def __len__(self):
        return len(self.names)

    @property
    def n_inputs(self):
        return sum(k == "IN" for k in self.kinds)

    def evaluate(self, do: dict | None = None, in_vals: list | None = None, do_edge: dict | None = None):
        """Values of all variables.
        do {line: value} forces a variable: the line takes that value and everything computed from it follows.
        do_edge {(gate line, slot): value} forces what one gate sees in operand slot 0 or 1, leaving the
        operand variable itself, and every other gate that reads it, untouched."""
        do = do or {}
        do_edge = do_edge or {}
        iv = self.in_vals if in_vals is None else in_vals
        vals = []
        for i, kind in enumerate(self.kinds):
            if i in do:
                vals.append(do[i])
            elif kind == "IN":
                vals.append(iv[i])
            else:
                a, b = self.args[i]
                va = do_edge.get((i, 0), vals[a])
                vb = do_edge.get((i, 1), vals[b])
                vals.append(GATE_FN[kind](va, vb))
        return vals

    def depths(self):
        d = []
        for i, kind in enumerate(self.kinds):
            d.append(0 if kind == "IN" else 1 + max(d[self.args[i][0]], d[self.args[i][1]]))
        return d

    def eager_depths(self, vals=None):
        """Earliest round at which a value is fixed if AND/OR may short-circuit:
        AND with a 0 operand is known as soon as that operand is, likewise OR with a 1."""
        vals = self.evaluate() if vals is None else vals
        d = []
        for i, kind in enumerate(self.kinds):
            if kind == "IN":
                d.append(0)
                continue
            a, b = self.args[i]
            dom = {"AND": 0, "OR": 1}.get(kind)
            cands = [d[j] for j in (a, b) if dom is not None and vals[j] == dom]
            d.append(1 + (min(cands) if cands else max(d[a], d[b])))
        return d

    def ancestors(self, i):
        seen, stack = set(), [i]
        while stack:
            j = stack.pop()
            if self.args[j] is not None:
                for k in self.args[j]:
                    if k not in seen:
                        seen.add(k)
                        stack.append(k)
        return seen

    def descendants(self, i):
        desc = set()
        for j in range(i + 1, len(self)):
            if self.args[j] is not None and any(k == i or k in desc for k in self.args[j]):
                desc.add(j)
        return desc

    def children(self, i):
        return [j for j in range(len(self)) if self.args[j] is not None and i in self.args[j]]

    def with_inputs(self, in_vals):
        return Circuit(list(self.names), list(self.kinds), list(self.args), list(in_vals))

    def flip_input(self, i):
        iv = list(self.in_vals)
        iv[i] = 1 - iv[i]
        return self.with_inputs(iv)

    def line_text(self, i, var="var"):
        if self.kinds[i] == "IN":
            return f"{var}{self.names[i]}: {self.in_vals[i]}"
        a, b = self.args[i]
        return f"{var}{self.names[i]}: {self.kinds[i]}, {var}{self.names[a]}, {var}{self.names[b]}"

    def text(self, var="var"):
        return "\n".join(self.line_text(i, var) for i in range(len(self))) + "\n"


def random_circuit(rng: random.Random, n_inputs: int, n_gates: int, gates=("AND", "OR", "XOR"),
                   naming="seq", name_pool=range(1, 100), recency: float = 0.0, in_vals=None,
                   nondegenerate=True, bias=(0.25, 0.75)):
    """A random circuit: inputs first, then up to n_gates gates, each reading two distinct earlier variables.

    recency > 0 biases operands toward recently defined variables (weight exp(-recency * distance)),
    which makes circuits deeper.  naming="seq" labels the lines 1..n; "random" draws distinct labels
    from name_pool, so a variable's label says nothing about where it was defined.

    With nondegenerate=True every gate, as a function of the inputs, differs from every earlier variable
    and is 1 on a fraction of input assignments within `bias`.  Without this, deep random circuits collapse
    to constants and copies, and their values can be guessed without computing anything.  If no such gate
    is found the circuit simply has fewer gates.
    """
    N = 1 << n_inputs
    tts = [sum(((a >> j) & 1) << a for a in range(N)) for j in range(n_inputs)]  # truth tables as bitmasks
    seen = set(tts)
    kinds, args = ["IN"] * n_inputs, [None] * n_inputs
    for _ in range(n_gates):
        i = len(kinds)
        for _try in range(60):
            w = [pow(2.718281828, -recency * (i - 1 - j)) for j in range(i)]
            a = rng.choices(range(i), weights=w)[0]
            w[a] = 0.0
            b = rng.choices(range(i), weights=w)[0]
            if rng.random() < 0.5:
                a, b = b, a
            kind = rng.choice(gates)
            tt = GATE_FN[kind](tts[a], tts[b])
            if nondegenerate and (tt in seen or not bias[0] <= bin(tt).count("1") / N <= bias[1]):
                continue
            kinds.append(kind); args.append((a, b)); tts.append(tt); seen.add(tt)
            break
        else:
            break
    n = len(kinds)
    names = list(range(1, n + 1)) if naming == "seq" else rng.sample(list(name_pool), n)
    iv = [(rng.randint(0, 1) if in_vals is None else in_vals[i]) if i < n_inputs else None for i in range(n)]
    return Circuit(names, kinds, args, iv)


def sample_circuit(rng, n_inputs, n_gates, out_depth=None, all_used=False, exact_gates=True, max_tries=20000, **kw):
    """Rejection-sample a circuit whose last variable has depth out_depth (if given) and, with
    all_used, whose every other variable is an ancestor of the last one."""
    for _ in range(max_tries):
        c = random_circuit(rng, n_inputs, n_gates, **kw)
        if exact_gates and len(c) != n_inputs + n_gates:
            continue
        if out_depth is not None and c.depths()[-1] != out_depth:
            continue
        if all_used and len(c.ancestors(len(c) - 1)) != len(c) - 1:
            continue
        return c
    raise RuntimeError("could not sample a circuit with the requested shape")


def balanced_set(rng, n, make, target=lambda c: c.evaluate()[-1]):
    """n circuits from make(rng), half with target 0 and half with target 1."""
    out, need = [], {0: n - n // 2, 1: n // 2}
    while need[0] or need[1]:
        c = make(rng)
        t = target(c)
        if need[t]:
            need[t] -= 1
            out.append(c)
    rng.shuffle(out)
    return out
