"""Turning circuits into prompts, and finding where each part of each line sits in the token sequence."""
from __future__ import annotations

from dataclasses import dataclass, field

INSTRUCTIONS = (
    "Please compute the following circuit in a single forward pass, by computing the variables one by one.\n"
    "The circuit is a list of lines, and each line defines one variable. An input line such as \"var3: 1\" "
    "sets the variable to 0 or 1. A gate line such as \"var9: AND, var3, var5\" sets var9 to the AND of var3 "
    "and var5. The gates are AND, OR and XOR, and a gate only uses variables defined on earlier lines. "
    "After the circuit comes a line \"answer: \" with the value (0 or 1) of the last variable.\n"
)


# The same text with two asymmetric gates added (used by the operand-order test only).
INSTRUCTIONS_ASYM = (
    "Please compute the following circuit in a single forward pass, by computing the variables one by one.\n"
    "The circuit is a list of lines, and each line defines one variable. An input line such as \"var3: 1\" "
    "sets the variable to 0 or 1. A gate line such as \"var9: AND, var3, var5\" sets var9 to the AND of var3 "
    "and var5. The gates are AND, OR, XOR, GT and LT, and a gate only uses variables defined on earlier lines. "
    "GT and LT compare the first variable with the second: \"var9: GT, var3, var5\" sets var9 to 1 if var3 is "
    "greater than var5 (var3 is 1 and var5 is 0) and to 0 otherwise, and \"var9: LT, var3, var5\" sets var9 to "
    "1 if var3 is less than var5 (var3 is 0 and var5 is 1) and to 0 otherwise. "
    "After the circuit comes a line \"answer: \" with the value (0 or 1) of the last variable.\n"
)


@dataclass
class Prompt:
    text: str
    spans: dict = field(default_factory=dict)  # (line, part) -> (char_start, char_end) in text, for the final circuit
    circuit: object = None


INSTRUCTIONS_PY = (
    "Please compute the following circuit in a single forward pass, by computing the variables one by one.\n"
    "The circuit is written as a Python session, and each line defines one variable. An input line such as "
    "\"x3 = 1\" sets the variable to 0 or 1. A gate line such as \"x9 = x3 & x5\" sets x9 to the AND of x3 "
    "and x5. The gates are & (AND), | (OR) and ^ (XOR), and a gate only uses variables defined on earlier lines. "
    "The session ends by printing the value (0 or 1) of the last variable.\n"
)
PY_OP = {"AND": "&", "OR": "|", "XOR": "^"}
FORMATS = {
    "spec": dict(instructions=INSTRUCTIONS, header="Circuit:\n", var="var"),
    "py": dict(instructions=INSTRUCTIONS_PY, header="", var="x"),
}


def circuit_block(c, query=None, answer=None, var=None, fmt="spec"):
    """Text of one circuit followed by the answer line.  Returns (text, spans) with spans relative to the block.

    fmt "spec":  var3: 1 / var9: AND, var3, var5 / answer: <value>
    fmt "py":    >>> x3 = 1 / >>> x9 = x3 & x5 / >>> x9 / <value>
    Span keys are (line, part) with parts name, val, gate, arg1, arg2, nl, plus ("ans", "ans") for the answer
    line up to (not including) the value."""
    var = var or FORMATS[fmt]["var"]
    text, spans = "", {}

    def put(key, piece):
        nonlocal text
        if key is not None:
            spans[key] = (len(text), len(text) + len(piece))
        text += piece

    for i in range(len(c)):
        if fmt == "py":
            put(None, ">>> ")
        put((i, "name"), f"{var}{c.names[i]}")
        if fmt == "spec":
            put((i, "colon"), ":"); put(None, " ")
        else:
            put(None, " "); put((i, "colon"), "="); put(None, " ")
        if c.kinds[i] == "IN":
            put((i, "val"), str(c.in_vals[i]))
        else:
            a, b = (f"{var}{c.names[j]}" for j in c.args[i])
            if fmt == "spec":
                put((i, "gate"), c.kinds[i]); put(None, ", "); put((i, "arg1"), a); put(None, ", "); put((i, "arg2"), b)
            else:
                put((i, "arg1"), a); put(None, " "); put((i, "gate"), PY_OP[c.kinds[i]]); put(None, " "); put((i, "arg2"), b)
        put((i, "nl"), "\n")
    q = len(c) - 1 if query is None else query
    if fmt == "spec":
        put(("ans", "ans"), "answer: " if query is None else f"answer for {var}{c.names[q]}: ")
    else:
        put(("ans", "ans"), f">>> {var}{c.names[q]}\n")
    if answer is not None:
        text += f"{answer}\n"
    return text, spans


def make_prefix(shots=(), fmt="spec", instructions=None, header=None):
    """Instructions and solved example circuits, ending with the header of the circuit to solve."""
    f = FORMATS[fmt]
    instructions = f["instructions"] if instructions is None else instructions
    header = f["header"] if header is None else header
    text = instructions + "\n"
    for s in shots:
        blk, _ = circuit_block(s, answer=s.evaluate()[-1], fmt=fmt)
        text += header + blk + "\n"
    return text + header


def make_prompt(c, shots=(), fmt="spec", query=None):
    """Full prompt text: prefix plus the circuit block, ending right before the answer value."""
    text = make_prefix(shots, fmt)
    off = len(text)
    blk, spans = circuit_block(c, query=query, fmt=fmt)
    return Prompt(text + blk, {k: (a + off, b + off) for k, (a, b) in spans.items()}, c)
