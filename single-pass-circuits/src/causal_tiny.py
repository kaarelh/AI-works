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
model answers correctly on the circuit as given are scored (the run with the edit has no unedited
counterpart to test: its counterfactual values come from the circuit, not from a second prompt).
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
          'perp'    overwrite everything except the coordinate along dirs[role][layer] (the complement of 'dir')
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
            elif mode == "perp":  # the source vector except for its coordinate along the direction
                u = dirs[role][layer + 1]
                e.append((layer, p, "set", hs - ((hs - hb) @ u) * u))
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


# ---------------------------------------------------------------------------------------------------------
# Edge-level interventions: change what ONE gate sees of an operand, at the operand token on that gate's line
# ---------------------------------------------------------------------------------------------------------

def ref_means(model, circuits):
    """mu[(role, value)] -> [L+1, d]: mean residual at operand token `role` (arg1/arg2) over gate lines whose
    operand in that slot has that value."""
    out = run(model, circuits, cache=True)
    acc = {}
    for ci, c in enumerate(circuits):
        vals = c.evaluate()
        for i in range(len(c)):
            if c.kinds[i] == "IN":
                continue
            for slot, role in enumerate(("arg1", "arg2")):
                acc.setdefault((role, vals[c.args[i][slot]]), []).append(out["resid"][ci][:, out["pos"][ci][(i, role)]])
    return {k: torch.stack(v).mean(0) for k, v in acc.items()}


def make_edge_cases(rng, circuits, per_circuit=2):
    """(circuit index, gate line j, slot, source inputs) with the operand in that slot differing base vs source."""
    cases = []
    for ci, c in enumerate(circuits):
        vals = c.evaluate()
        gates = [j for j in range(len(c)) if c.kinds[j] != "IN"]
        for j in rng.sample(gates, min(per_circuit, len(gates))):
            slot = rng.randint(0, 1)
            a = c.args[j][slot]
            for _ in range(60):
                x2 = [rng.randint(0, 1) if k == "IN" else None for k in c.kinds]
                if c.evaluate(in_vals=x2)[a] != vals[a]:
                    cases.append((ci, j, slot, x2))
                    break
    return cases


def score_edge(circuits, cases, base_ld, new_ld):
    """Score readouts against the edge counterfactual (only gate j's view of the operand is flipped) and,
    for contrast, against the node counterfactual (the operand variable itself is flipped, for every reader)."""
    tot = {}
    for n, (ci, j, slot, _x2) in enumerate(cases):
        c = circuits[ci]
        base = c.evaluate()
        a = c.args[j][slot]
        cf_edge = c.evaluate(do_edge={(j, slot): 1 - base[a]})
        cf_node = c.evaluate(do={a: 1 - base[a]})
        desc = c.descendants(j)
        deps = c.depths()
        for k in range(j, len(c)):
            if c.kinds[k] == "IN" or (base_ld[ci][k] > 0) != bool(base[k]):
                continue
            if k == j:
                cat = "self_flip" if cf_edge[k] != base[k] else "self_same"
            elif k in desc:
                cat = "flip" if cf_edge[k] != base[k] else "desc_same"
            else:
                cat = "unrelated"
            # gates where the two counterfactuals disagree tell edge from node semantics apart
            if cf_edge[k] != cf_node[k]:
                t = tot.setdefault("edge_vs_node", [0, 0]); t[0] += (new_ld[n][k] > 0) == bool(cf_edge[k]); t[1] += 1
            hit = (new_ld[n][k] > 0) == bool(cf_edge[k])
            # also by the depth of the operand variable, by the kind of the reading gate, and (for descendants)
            # by how many levels below the reading gate the readout sits
            for key in (cat, (cat, "dep", deps[a]), (cat, "kind", c.kinds[j]), (cat, "dist", deps[k] - deps[j])):
                t = tot.setdefault(key, [0, 0]); t[0] += hit; t[1] += 1
    return {k: (v[0] / v[1], v[1]) for k, v in tot.items()}


def intervene_edge(model, circuits, cases, layer, mode, base_out, src_out, dirs=None, means=None):
    edits = []
    for n, (ci, j, slot, _x2) in enumerate(cases):
        c = circuits[ci]
        role = ("arg1", "arg2")[slot]
        va = c.evaluate()[c.args[j][slot]]
        p = base_out["pos"][ci][(j, role)]
        hb, hs = base_out["resid"][ci][layer + 1, p], src_out["resid"][n][layer + 1, p]
        if mode == "full":
            edits.append([(layer, p, "set", hs)])
        elif mode == "dir":
            u = dirs[role][layer + 1]
            edits.append([(layer, p, "add", ((hs - hb) @ u) * u)])
        elif mode == "mean":
            u = dirs[role][layer + 1]
            edits.append([(layer, p, "add", (means[(role, 1 - va)][layer + 1] @ u - hb @ u) * u)])
        else:
            raise ValueError(mode)
    return run(model, [circuits[ci] for ci, *_ in cases], edits=edits)["ld"]


# ---------------------------------------------------------------------------------------------------------
# Distributed alignment search in one dimension: learn the direction that makes interchange work best
# ---------------------------------------------------------------------------------------------------------

def das_direction(model, circuits, cases, layer, role, base_out, src_out, steps=300, bs=64, lr=3e-2, seed=0, init=None):
    """Learn a unit vector u at (layer, role) such that swapping the coordinate along u from the source run
    makes every gate readout match the counterfactual.  Returns (u, final training loss)."""
    from tiny_runner import build_batch
    from tiny import ID0, ID1
    g = torch.Generator().manual_seed(seed)
    d = model.cfg["d"]
    w = (torch.randn(d, generator=g) if init is None else init.clone()).requires_grad_(True)
    opt = torch.optim.Adam([w], lr=lr)
    rng = random.Random(seed)
    last = None
    for step in range(steps):
        batch = rng.sample(range(len(cases)), min(bs, len(cases)))
        cs = [circuits[cases[n][0]] for n in batch]
        ids, mask, pos_ids, pos, ans, lens = build_batch(cs)
        u = w / w.norm()
        sites = [(b, pos[b][(cases[n][1], role)], src_out["resid"][n][layer + 1, pos[b][(cases[n][1], role)]])
                 for b, n in enumerate(batch)]

        def hook(x):
            x = x.clone()
            for b, p, hs in sites:
                x[b, p] = x[b, p] + ((hs - x[b, p]) @ u) * u
            return x

        logits, _ = model(ids, mask, pos_ids, hooks={layer: hook})
        loss, cnt = 0.0, 0
        for b, n in enumerate(batch):
            ci, i, _ = cases[n]
            c = circuits[ci]
            base = c.evaluate()
            cf = c.evaluate(do={i: 1 - base[i]})
            for j, p in ans[b].items():
                if j < i:
                    continue
                ld = logits[b, p, ID1] - logits[b, p, ID0]
                loss = loss + torch.nn.functional.binary_cross_entropy_with_logits(ld, torch.tensor(float(cf[j])))
                cnt += 1
        loss = loss / cnt
        opt.zero_grad(); loss.backward(); opt.step()
        last = float(loss.detach())
    return (w / w.norm()).detach(), last
