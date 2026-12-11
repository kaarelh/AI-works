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


@dataclass
class Prompt:
    text: str
    spans: dict = field(default_factory=dict)  # (line, part) -> (char_start, char_end) in text, for the final circuit
    circuit: object = None


def circuit_block(c, query=None, answer=None, var="var"):
    """Text of one circuit followed by the answer line.  Returns (text, spans) with spans relative to the block."""
    text, spans = "", {}
    for i in range(len(c)):
        start = len(text)
        name = f"{var}{c.names[i]}"
        spans[(i, "name")] = (start, start + len(name))
        text += name + ":"
        spans[(i, "colon")] = (len(text) - 1, len(text))
        if c.kinds[i] == "IN":
            text += " "
            spans[(i, "val")] = (len(text), len(text) + 1)
            text += str(c.in_vals[i])
        else:
            text += " "
            spans[(i, "gate")] = (len(text), len(text) + len(c.kinds[i]))
            text += c.kinds[i] + ","
            for part, j in zip(("arg1", "arg2"), c.args[i]):
                text += " "
                op = f"{var}{c.names[j]}"
                spans[(i, part)] = (len(text), len(text) + len(op))
                text += op
                if part == "arg1":
                    text += ","
        spans[(i, "nl")] = (len(text), len(text) + 1)
        text += "\n"
    q = "answer: " if query is None else f"answer for {var}{c.names[query]}: "
    spans[("ans", "ans")] = (len(text), len(text) + len(q))
    text += q
    if answer is not None:
        text += f"{answer}\n"
    return text, spans


def make_prefix(shots=(), instructions=INSTRUCTIONS, var="var", header="Circuit:\n"):
    """Instructions and solved example circuits, ending with the header of the circuit to solve."""
    text = instructions + "\n"
    for s in shots:
        blk, _ = circuit_block(s, answer=s.evaluate()[-1], var=var)
        text += header + blk + "\n"
    return text + header


def make_prompt(c, shots=(), instructions=INSTRUCTIONS, query=None, var="var", header="Circuit:\n"):
    """Full prompt text: prefix plus the circuit block ending in 'answer: '."""
    text = make_prefix(shots, instructions, var, header)
    off = len(text)
    blk, spans = circuit_block(c, query=query, var=var)
    return Prompt(text + blk, {k: (a + off, b + off) for k, (a, b) in spans.items()}, c)
