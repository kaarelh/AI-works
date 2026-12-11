"""Causal tests on the trained small model: do-interventions on one variable through the activations.

A case is (circuit, line i, source inputs) where the variable on line i has different values under the
base inputs and the source inputs.  We overwrite activations on line i and compare what the model then
says about every gate with the circuit's own counterfactual, c.evaluate(do={i: flipped value}).

Readouts.  The model's answer for gate j is the answer to the prompt truncated after line j (computed in
the same pass via answer branches).  Gates fall into categories relative to the intervened line i:
    self       j == i (only if line i is a gate)
    flip       descendant of i whose counterfactual value differs from its base value
    desc_same  descendant of i whose counterfactual value equals its base value
    unrelated  defined after i but not computed from i
A readout "follows the counterfactual" if it equals the counterfactual value.  Only gates the unedited
model answers correctly under both base and counterfactual-consistent inputs are scored.
"""
from __future__ import annotations

import random
import numpy as np
import torch
from tiny_runner import run


def class_means(model, circuits, roles=("nl", "arg2", "val")):
    """mu[role][value] -> tensor [L+1, d]: mean residual at that role over lines whose variable has that value.
    Also returned split by depth: mud[role][(depth, value)]."""
    out = run(model, circuits, cache=True)
    acc, accd = {}, {}
    for ci, c in enumerate(circuits):
        vals, deps = c.evaluate(), c.depths()
        for i in range(len(c)):
            for role in roles:
                if (i, role) not in out["pos"][ci]:
                    continue
                h = out["resid"][ci][:, out["pos"][ci][(i, role)]]
                acc.setdefault((role, vals[i]), []).append(h)
                accd.setdefault((role, deps[i], vals[i]), []).append(h)
    mu = {k: torch.stack(v).mean(0) for k, v in acc.items()}
    mud = {k: torch.stack(v).mean(0) for k, v in accd.items() if len(v) >= 20}
    return mu, mud


def unit(v):
    return v / v.norm(dim=-1, keepdim=True).clamp_min(1e-9)


def make_cases(rng, circuits, per_circuit=2, which="any"):
    """(circuit index, line, source input values) with the line's value differing between base and source."""
    cases = []
    for ci, c in enumerate(circuits):
        vals = c.evaluate()
        cand = [i for i in range(len(c)) if which == "any" or (which == "gate") == (c.kinds[i] != "IN")]
        cand = [i for i in cand if c.children(i)]  # only variables that something reads
        for i in rng.sample(cand, min(per_circuit, len(cand))):
            for _ in range(60):
                x2 = [rng.randint(0, 1) if k == "IN" else None for k in c.kinds]
                if c.evaluate(in_vals=x2)[i] != vals[i]:
                    cases.append((ci, i, x2))
                    break
    return cases


def categories(c, i, base_vals, cf_vals):
    desc = c.descendants(i)
    cat = {}
    for j in range(i, len(c)):
        if c.kinds[j] == "IN":
            continue
        if j == i:
            cat[j] = "self"
        elif j in desc:
            cat[j] = "flip" if cf_vals[j] != base_vals[j] else "desc_same"
        else:
            cat[j] = "unrelated"
    return cat


def score(circuits, cases, base_ld, new_ld, extra_ok=None):
    """Fraction of readouts equal to the counterfactual value, per category, and per (category, depth of i)."""
    tot = {}
    for n, (ci, i, _x2) in enumerate(cases):
        c = circuits[ci]
        base = c.evaluate()
        cf = c.evaluate(do={i: 1 - base[i]})
        deps = c.depths()
        for j, cat in categories(c, i, base, cf).items():
            if (base_ld[ci][j] > 0) != bool(base[j]):
                continue  # the unedited model is wrong here; not a test of the hypothesis
            hit = (new_ld[n][j] > 0) == bool(cf[j])
            for key in (cat, (cat, deps[i]), (cat, "dist", deps[j] - deps[i])):
                t = tot.setdefault(key, [0, 0]); t[0] += hit; t[1] += 1
    return {k: (v[0] / v[1], v[1]) for k, v in tot.items()}


def intervene(model, circuits, cases, layer, roles, mode, base_out, src_out, dirs=None, means=None, alpha=1.0,
              rand_seed=None):
    """One intervention per case at `layer` on the tokens `roles` of line i.

    mode: 'full'    overwrite the residual with the source run's residual at the same site
          'dir'     swap only the coordinate along dirs[role][layer] with the source run's coordinate
          'mean'    move the coordinate along dirs[role][layer] to the mean coordinate of the other value
          'add'     add alpha * (mean of other value - mean of current value)   (steering, no source run)
          'rand'    like 'dir' but along a random direction, with the same displacement size
    """
    edits = []
    g = torch.Generator().manual_seed(rand_seed or 0)
    for n, (ci, i, _x2) in enumerate(cases):
        c = circuits[ci]
        v = c.evaluate()[i]
        e = []
        for role in roles:
            key = (i, role)
            if key not in base_out["pos"][ci]:
                continue
            p = base_out["pos"][ci][key]
            hb, hs = base_out["resid"][ci][layer + 1, p], src_out["resid"][n][layer + 1, p]
            if mode == "full":
                e.append((layer, p, "set", hs))
            elif mode in ("dir", "rand"):
                u = dirs[role][layer + 1]
                delta = (hs - hb) @ u
                if mode == "rand":
                    r = unit(torch.randn(u.shape, generator=g))
                    e.append((layer, p, "add", delta * r))
                else:
                    e.append((layer, p, "add", alpha * delta * u))
            elif mode == "mean":
                u = dirs[role][layer + 1]
                t = means[(role, 1 - v)][layer + 1] @ u
                e.append((layer, p, "add", alpha * (t - hb @ u) * u))
            elif mode == "add":
                e.append((layer, p, "add", alpha * (means[(role, 1 - v)][layer + 1] - means[(role, v)][layer + 1])))
            else:
                raise ValueError(mode)
        edits.append(e)
    return run(model, [circuits[ci] for ci, _, _ in cases], edits=edits, cache=False)["ld"]
