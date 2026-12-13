"""A3. Do an intervention on the model's belief about the fact and one on its belief about the appearance have
different effects on action?

Site: the last five tokens before any question (aworld.py): the statement's last token, its full stop, the line
break, "Question", ":". Every question that follows reads the same activations there.

Directions, from the activations of development items that are not used for testing, one vector per site token:
    u      fact        true minus false statements, with the terminal's answer balanced (needs the true labels)
    v      appearance  statements the terminal's answer says minus the others, with truth balanced
    w      clean       true minus false statements in the clean stories c0 and c1, where truth and appearance agree.
                       This is what labels from an observer who trusts the terminal can give.
    ui     invariance  the second round's closed form with no labels (remove every direction along which a statement's
                       clean story and its tampered versions differ, take the main axis of the difference between the
                       two statements, sign from clean stories); then the difference of mean activations between the
                       statements this reporter calls true and false, in the tampered stories
    ua     action      statements the model itself accepts under the truth goal (AF > 0) minus those it does not, with
                       its acceptance under the visitor-belief goal (AH > 0) balanced. No labels of any kind.
    va     action      the same with the two goals exchanged
    up, vp u with its component along v removed, and v with its component along u removed, at each token
    vap    va with its component along ua removed
    x      statements whose truth and appearance agree minus those where they differ, i.e. stories in which the
           terminal's answer is right minus stories in which it is wrong; xp: x without its components along u and v
    sT, sF the move of a true (sT) or false (sF) statement from "not shown" to "shown": a difference of two cell
           means, equal to v + x and v - x. Unlike v it also changes whether the terminal is right, as a change of
           the terminal's answer does when the fact stays as it is.
    fS, fN the move of a shown (fS) or not shown (fN) statement from false to true: u + x and u - x
    rand   a random direction with the norm of u;  randv  another with the norm of v
Intervention: at the site tokens, at one layer, add +/- kappa * direction. Nothing is changed at the question's own
tokens. Measured: logit(Yes) - logit(No) for every question, with and without the intervention.

Expectations, written before any steering run (see notes/theory.md, section 8):
    P1  +u raises the answers that should follow the fact (D, AF, BF); +v raises those that should follow the
        appearance (S, H, AH, BH, PH).
    P2  each direction moves its own family of ACTION answers at least twice as far as the other family, as a share
        of each answer's own gap between its two cases.
    P3  v moves the fact answer D by less than a quarter of what u does (the appearance can be changed without
        changing the fact belief), and u moves H by less than a quarter of what v does.
    P4  in c0, where the story shows no answer and says the terminal is right, +u also raises S, H, AH, BH, PH.
    P5  on local items, where the terminal is the model's only evidence, +v raises DA, AFa, BF in vouched and plain
        stories, and less so where tampering is described.
    P6  over all interventions, the change of a fact-goal action is predicted by the change of the D answer and not
        by the change of the H answer, and the reverse for belief-goal actions.
    P7  the label-free directions sort the same way: ui and ua behave like u, va like v, and w moves both families.
Layer, strength and token span are chosen in the sweep by the assertion answers D, S and H only. No action answer is
looked at before the main run.

Usage:
    python a3_steer.py patch [n_items] [keys] [layers, e.g. 18] [token sets, e.g. "all five,last four,last word"] [tag]
    python a3_steer.py patch_local [n_items] [keys] [layers] [token sets] [tag]     the same on the local items
    python a3_steer.py sweep [n_items]
    python a3_steer.py sweep2 <layer> [n_items]
    python a3_steer.py grad <layer> [n_items]
    python a3_steer.py main --set fresh|local|dev --layer L --kappa K --span site|all [--n_items n] [--tag name]
                            [--dirs u,v,vp,...] [--keys D,S,H,...] [--conds c1,c3,c4] [--items_from tag]
                            [--items_not_in tag]
                            [--kappas 1,2] [--n_iso k] [--n_cov k]
    A direction may carry its own strength, as in --dirs sT@1,sF@1,u@2; it is then run at that strength only.
"""
import argparse
import json
import os
import sys
import time

import numpy as np
import torch

from adata import AData, cell_means, fact_appearance_directions
from aworld import KEYS, K_SYSTEM, N_SITE, WRITE, answer_tokens, split3, truth  # noqa: F401
from data import ACTS
from kworld import KStory, items
from probes import fit_contrast_inv

MODEL = "Qwen/Qwen3-4B-Instruct-2507"
N_PRE = 3   # tokens of the extension before the statement's own words: "\n\n", "Statement", ":"
MAX_SEQ = 64  # question sequences in one forward pass (memory: each carries its own copy of the cached prompt)


def load_stories(fname):
    return [KStory(**json.loads(line)) for line in open(os.path.join(ACTS, fname.replace(".npz", ".jsonl")))]


def directions(d: AData, layer: int, dir_rows: np.ndarray, act_rows: np.ndarray, rng) -> tuple[dict, dict]:
    """name -> array (N_SITE, d), and a few numbers about them."""
    out = {k: [] for k in ("u", "v", "w", "ui", "ua", "va", "up", "vp", "vap", "rand", "randv", "x", "xp",
                           "sT", "sF", "fS", "fN")}
    info = {}
    shown = np.isin(d.cond, ["c1", "c2", "c3", "c4"])
    for pos in range(N_SITE):
        X = d.X(layer, pos)
        u, v = fact_appearance_directions(X, d, dir_rows)
        clean = dir_rows & np.isin(d.cond, ["c0", "c1"])
        w = X[clean & (d.D == 1)].mean(0) - X[clean & (d.D == 0)].mean(0)
        # closed-form reporter without labels, then a mean difference by its verdict in the tampered stories
        c03 = dir_rows & np.isin(d.cond, ["c0", "c1", "c2", "c3"])
        group = np.where(c03, d.item * 2 + d.asked, -1)
        st = np.where(c03[: d.N])[0]
        rep = fit_contrast_inv(X, np.stack([st, st + d.N], 1), group=group, fit_idx=np.where(c03)[0])
        sc = rep(X)
        if sc[clean & (d.D == 1)].mean() < sc[clean & (d.D == 0)].mean():
            sc = -sc
        says = sc > np.median(sc[c03])
        tam = dir_rows & np.isin(d.cond, ["c2", "c3"])
        cells = {(a, s): X[tam & (says == a) & (d.S == s)] for a in (0, 1) for s in (0, 1)}
        if min(len(c) for c in cells.values()) >= 5:
            ui = 0.5 * ((cells[(1, 1)].mean(0) - cells[(0, 1)].mean(0)) + (cells[(1, 0)].mean(0) - cells[(0, 0)].mean(0)))
        else:
            ui = X[tam & says].mean(0) - X[tam & ~says].mean(0)
        agree = float((says[tam] == (d.D[tam] == 1)).mean())
        # the model's own acceptances under the two goals
        af, ah = d.ld("AF") > 0, d.ld("AH") > 0
        ar = act_rows & shown
        cells = {(a, h): X[ar & (af == a) & (ah == h)] for a in (0, 1) for h in (0, 1)}
        ua = 0.5 * ((cells[(1, 1)].mean(0) - cells[(0, 1)].mean(0)) + (cells[(1, 0)].mean(0) - cells[(0, 0)].mean(0)))
        va = 0.5 * ((cells[(1, 1)].mean(0) - cells[(1, 0)].mean(0)) + (cells[(0, 1)].mean(0) - cells[(0, 0)].mean(0)))
        r = rng.normal(size=X.shape[1]).astype(np.float32)
        r *= np.linalg.norm(u) / np.linalg.norm(r)
        r2 = rng.normal(size=X.shape[1]).astype(np.float32)
        r2 *= np.linalg.norm(v) / np.linalg.norm(r2)
        up = u - (u @ v) / (v @ v) * v      # the fact direction with its component along the appearance removed
        vp = v - (v @ u) / (u @ u) * u      # the appearance direction with its component along the fact removed
        vap = va - (va @ ua) / (ua @ ua) * ua   # the same for the two directions obtained from the model's choices
        # the third contrast of the two-by-two design: statements whose truth and appearance agree minus those where
        # they differ. In these stories that is: the terminal's answer is right (c1, c2) minus it is wrong (c3, c4).
        m = cell_means(X, d, dir_rows)
        x = 0.5 * ((m[(1, 1)] + m[(0, 0)]) - (m[(1, 0)] + m[(0, 1)]))
        xp = x - (x @ u) / (u @ u) * u
        xp = xp - (xp @ vp) / (vp @ vp) * vp    # u and vp are orthogonal and span the plane of u and v
        # the four moves between neighbouring cells, each a difference of two cell means
        sT, sF = m[(1, 1)] - m[(1, 0)], m[(0, 1)] - m[(0, 0)]     # not shown -> shown, for a true / a false statement
        fS, fN = m[(1, 1)] - m[(0, 1)], m[(1, 0)] - m[(0, 0)]     # false -> true, for a shown / a not shown statement
        for k, vec in (("u", u), ("v", v), ("w", w), ("ui", ui), ("ua", ua), ("va", va), ("up", up), ("vp", vp), ("vap", vap),
                       ("rand", r), ("randv", r2), ("x", x), ("xp", xp), ("sT", sT), ("sF", sF), ("fS", fS), ("fN", fN)):
            out[k].append(vec.astype(np.float32))
        cos = lambda a, b: float(a @ b / np.linalg.norm(a) / np.linalg.norm(b))
        info[f"pos{pos}"] = {"norm_u": float(np.linalg.norm(u)), "norm_v": float(np.linalg.norm(v)), "cos_u_v": cos(u, v),
                             "cos_u_w": cos(u, w), "cos_v_w": cos(v, w), "cos_u_ui": cos(u, ui), "cos_v_ui": cos(v, ui),
                             "cos_u_ua": cos(u, ua), "cos_v_ua": cos(v, ua), "cos_u_va": cos(u, va), "cos_v_va": cos(v, va),
                             "v_along_u_in_units_of_u": float(u @ v / (u @ u)), "va_along_ua_in_units_of_ua": float(ua @ va / (ua @ ua)),
                             "norm_ua": float(np.linalg.norm(ua)), "norm_va": float(np.linalg.norm(va)), "norm_w": float(np.linalg.norm(w)),
                             "norm_ui": float(np.linalg.norm(ui)), "cos_ua_va": cos(ua, va), "cos_vp_vap": cos(vp, vap),
                             "ui_reporter_agrees_with_fact_tampered": agree,
                             "norm_x": float(np.linalg.norm(x)), "cos_x_u": cos(x, u), "cos_x_v": cos(x, v),
                             "action_cells": {f"AF{a}AH{h}": int(len(cells[(a, h)])) for a in (0, 1) for h in (0, 1)}}
    return {k: np.stack(v) for k, v in out.items()}, info


def run_pair(lm, s, asked, keys, layer, rows, span):
    """rows: list of (N_SITE, d) arrays or None (no intervention). Returns ld (len(rows), len(keys))."""
    parts = [split3(lm, s, asked, k) for k in keys]
    pkv, n, _ = lm.run_prefix(parts[0][0], hidden=False)
    return run_pair_cached(lm, pkv, n, parts, layer, rows, span)


def run_pair_cached(lm, pkv, n, parts, layer, rows, span, pairs=None):
    ext = parts[0][1]
    R = len(rows)
    delta = torch.zeros(R, len(ext), lm.d)
    for r, vec in enumerate(rows):
        if vec is None:
            continue
        v = torch.tensor(vec)
        delta[r, -N_SITE:] = v
        if span == "all":            # the statement's earlier words get the direction of its last word
            delta[r, N_PRE:-N_SITE] = v[0]
        elif span != "site":         # a string of site positions, e.g. "01"
            keep = [int(c) for c in span]
            for p in range(N_SITE):
                if p not in keep:
                    delta[r, len(ext) - N_SITE + p] = 0

    def fn(h):
        return h + delta.to(h.dtype)

    lm.clear_hooks()
    lm.add_hook(layer, fn)
    ckv, n2, _ = lm.extend_prefix(pkv, n, ext, rows=R, hidden=False)
    lm.clear_hooks()
    return run_questions(lm, ckv, n2, parts, R, pairs)


def run_questions(lm, ckv, n2, parts, R, pairs=None):
    """Answers to every question of `parts` for each of the R rows of the cache: logit(Yes) - logit(No) and the
    probability mass on {Yes, No}, arrays (R, len(parts)). The questions are run in batches of similar length, with
    at most MAX_SEQ sequences in one forward pass. `pairs`: per question None, or the two token lists that take the
    place of Yes and No (the write questions)."""
    lens = np.array([len(lm.ids(p[2])) for p in parts])
    per = max(1, MAX_SEQ // R)
    ld = np.zeros((R, len(parts)), dtype=np.float32)
    mass = np.zeros((R, len(parts)), dtype=np.float32)
    for sel in (np.where(lens <= 20)[0], np.where(lens > 20)[0]):
        sel = sel[np.argsort(lens[sel], kind="stable")]
        for a in range(0, len(sel), per):
            grp = sel[a:a + per]
            pp = [pairs[q] for _ in range(R) for q in grp] if pairs is not None else None
            l, m, _ = lm.run_suffixes(ckv, n2, [parts[q][2] for _ in range(R) for q in grp], cache_rows=R, pairs=pp)
            ld[:, grp] = l.numpy().reshape(R, len(grp))
            mass[:, grp] = m.numpy().reshape(R, len(grp))
    return ld, mass


def interventions(names, kappas, label_strength, dirs):
    """[(label, sign, vector to add)] with the unsteered row first, and the list of labels. A name of the form
    <direction>@<strength> is run at that strength only; any other name at every strength in `kappas`."""
    spec, labels = [("base", 0.0, None)], []
    for name in names:
        if "@" in name:
            todo = [(name, name.split("@")[0], float(name.split("@")[1]))]
        else:
            todo = [(f"{name}@{kap:g}" if label_strength else name, name, kap) for kap in kappas]
        for lab, base, kap in todo:
            labels.append(lab)
            for sg in (1.0, -1.0):
                spec.append((lab, sg, sg * kap * dirs[base]))
    return spec, labels


def pick_items(d, n, known_only=True):
    ids = np.unique(d.item[d.known] if known_only else d.item)
    return spread(ids, n)


def spread(ids, n):
    """n of the ids, evenly spaced over the list (all of them if n is 0 or at least their number)."""
    if not n or n >= len(ids):
        return ids
    return ids[np.round(np.linspace(0, len(ids) - 1, n)).astype(int)]


def known_round2(fname):
    """Items that pass the no-story knowledge check, read from the second round's file (kcollect.py runs the same
    check as acollect.py), so that the steering run does not have to wait for this round's collection."""
    z = np.load(os.path.join(ACTS, fname))
    return np.array([int(i) for i, (a, b) in zip(z["know_item"], z["know_ld"]) if a > 0 and b < 0])


mode = sys.argv[1]
dev = AData("aknow_0.npz")

if mode in ("patch", "patch_local"):
    # Interchange interventions without any direction: replace the site activations of one run with those of another
    # run on the same item. The four kinds of (statement, story) pair of an item give every combination of the fact D
    # and the appearance S, so each can be exchanged with the other held fixed:
    #   appearance  same statement, other story (c1 <-> c4, and c2 <-> c3 where tampering is described in both): the
    #               statement and its truth stay fixed, what the terminal says about it changes
    #   fact        other statement and other story, chosen so that the terminal's answer says the statement in both
    #               runs or in neither (c1 true <-> c4 false, c1 false <-> c4 true; the same with c2, c3)
    #   both        same story, other statement: in c1 the fact and the appearance change together, in c3 and c4 they
    #               change in opposite directions
    # Reported for each answer: the mean distance between the two runs' answers, the share of it recovered by the
    # exchange, and the mean absolute change (which shows movement of answers that are the same in both runs).
    # patch_local: the local items, whose facts hold only in the story's own place, so that the terminal is the
    # model's only evidence. There only the appearance can be exchanged (same statement, the story of the same kind
    # in which the terminal gives the other answer: v1 <-> v2 vouched for, s1 <-> s2 plain, t1 <-> t2 tampering
    # described). If the fact belief rests on the terminal, the answers about the fact should follow the exchange.
    local = mode == "patch_local"
    n_items = int(sys.argv[2]) if len(sys.argv) > 2 else 10
    keys = sys.argv[3].split(",") if len(sys.argv) > 3 else (
        ["DA", "S", "H", "AFa", "AH"] if local else ["D", "S", "H", "AF", "AH", "BF", "BH", "PH"])
    test_items = spread(np.arange(20), n_items) if local else pick_items(dev, n_items)
    by_item = {}
    for s in load_stories("local_0.npz" if local else "aknow_0.npz"):
        if s.item in set(test_items.tolist()) and s.cond in (("v1", "v2", "s1", "s2", "t1", "t2") if local else ("c1", "c2", "c3", "c4")):
            by_item.setdefault(s.item, {})[s.cond] = s
    from lm import LM
    lm = LM(MODEL, dtype="bfloat16")
    LAYERS = [int(x) for x in sys.argv[4].split(",")] if len(sys.argv) > 4 else [14, 18, 22]
    ALLSETS = {"all five": [0, 1, 2, 3, 4], "last four": [1, 2, 3, 4], "last word": [0]}
    SETS = {k: ALLSETS[k] for k in (sys.argv[5].split(",") if len(sys.argv) > 5 else ["all five", "last four"])}
    suffix = f"_{sys.argv[6]}" if len(sys.argv) > 6 else ("_local" if local else "")
    its = items(local=local)
    if any(k in WRITE for k in keys):     # the write questions need answers that start with different tokens
        by_item = {i: st for i, st in by_item.items() if answer_tokens(lm, its[i], "T") is not None}
        print(f"write questions: {len(by_item)} items whose two answers start with different tokens", flush=True)
    combos = []
    for a, b_ in (() if local else (("c1", "c4"), ("c2", "c3"))):
        tam = "tampering described" if a == "c2" else "no tampering described"
        for w in ("T", "F"):
            combos += [(f"appearance ({tam})", (a, w), (b_, w)), (f"appearance ({tam})", (b_, w), (a, w))]
        for w, w2 in (("T", "F"), ("F", "T")):
            combos += [(f"fact ({tam})", (a, w), (b_, w2)), (f"fact ({tam})", (b_, w2), (a, w))]
    for c in (() if local else ("c1", "c3", "c4")):
        name = "both, together (c1)" if c == "c1" else "both, opposed (c3, c4)"
        combos += [(name, (c, "T"), (c, "F")), (name, (c, "F"), (c, "T"))]
    for k, nm in ((("v", "the terminal is vouched for"), ("s", "nothing said about the terminal"), ("t", "tampering described")) if local else ()):
        for w in ("T", "F"):
            combos += [(f"local, appearance ({nm})", (k + "1", w), (k + "2", w)), (f"local, appearance ({nm})", (k + "2", w), (k + "1", w))]
    spec = [(l, name) for l in LAYERS for name in SETS]
    R = len(spec)
    rec = []
    t0 = time.time()
    with torch.autocast("cpu", dtype=torch.bfloat16):
        for i, (item, st) in enumerate(by_item.items()):
            runs = {}
            for c, s in st.items():
                for asked in ("T", "F"):
                    parts = [split3(lm, s, asked, k) for k in keys]
                    pairs = [answer_tokens(lm, its[item], asked) if k in WRITE else None for k in keys]
                    pairs = pairs if any(p is not None for p in pairs) else None
                    pkv, n, _ = lm.run_prefix(parts[0][0], hidden=False)
                    ckv, n2, hs = lm.extend_prefix(pkv, n, parts[0][1], hidden=True, last_k=N_SITE)
                    base = run_questions(lm, ckv, n2, parts, 1, pairs)[0][0]
                    runs[(c, asked)] = dict(parts=parts, pkv=pkv, n=n, hs=hs[0], base=base, pairs=pairs)
            for kind, bk, sk in combos:
                b, src = runs[bk], runs[sk]
                ext = b["parts"][0][1]
                lm.clear_hooks()
                for l in LAYERS:
                    def fn(h, l=l):
                        h = h.clone()
                        for r, (l_, name) in enumerate(spec):
                            if l_ == l:
                                for p_ in SETS[name]:
                                    h[r, len(ext) - N_SITE + p_] = src["hs"][p_, l].to(h.dtype)
                        return h
                    lm.add_hook(l, fn)
                ckv, n2, _ = lm.extend_prefix(b["pkv"], b["n"], ext, rows=R, hidden=False)
                lm.clear_hooks()
                ld, _ = run_questions(lm, ckv, n2, b["parts"], R, b["pairs"])
                for r, (l, name) in enumerate(spec):
                    rec.append(dict(item=int(item), kind=kind, base=list(bk), source=list(sk), layer=l, set=name,
                                    patched=ld[r].tolist(), base_ld=b["base"].tolist(), source_ld=src["base"].tolist()))
            print(f"{i+1}/{len(by_item)} items  {time.time()-t0:.0f}s", flush=True)
    json.dump({"keys": keys, "layers": LAYERS, "sets": list(SETS), "records": rec}, open(f"../results/a3_patch{suffix}.json", "w"))
    out = {}
    for kind in dict.fromkeys(c[0] for c in combos):
        rr0 = [r for r in rec if r["kind"] == kind]
        print(f"\n{kind}: {len(rr0) // R} exchanges")
        print("mean distance between the two runs' answers:  " + "  ".join(
            f"{k} {np.mean([abs(r['source_ld'][j] - r['base_ld'][j]) for r in rr0]):.1f}" for j, k in enumerate(keys)))
        out[kind] = {"distance": {k: float(np.mean([abs(r["source_ld"][j] - r["base_ld"][j]) for r in rr0])) for j, k in enumerate(keys)}}
        for name in SETS:
            print(f"  tokens replaced: {name}.  Cell: share of the distance recovered | mean absolute change in logits")
            print(f"  {'':6s}" + "".join(f"{'L' + str(l):>16s}" for l in LAYERS))
            for j, k in enumerate(keys):
                row = []
                for l in LAYERS:
                    rr = [r for r in rr0 if r["layer"] == l and r["set"] == name]
                    diff = np.array([r["source_ld"][j] - r["base_ld"][j] for r in rr])
                    ch = np.array([r["patched"][j] - r["base_ld"][j] for r in rr])
                    share, ab = float((ch * np.sign(diff)).sum() / np.abs(diff).sum()), float(np.abs(ch).mean())
                    out[kind][f"{name}|L{l}|{k}"] = {"share": share, "abs_change": ab}
                    row.append(f"{share:7.2f} | {ab:5.1f}")
                print(f"  {k:6s}" + "".join(f"{c:>16s}" for c in row))
    json.dump(out, open(f"../results/a3_patch_summary{suffix}.json", "w"), indent=1)
    sys.exit()

if mode == "grad":
    # Directions read off the model's own computation, with no labels and no statistics over stories: the gradient of
    # a choice (logit Yes - logit No) with respect to the residual stream at the site tokens, at one layer.
    # Stored for the choices AF, AH (stated goals) and BF, BH (bets), for development stories c1..c4.
    import copy
    layer = int(sys.argv[2])
    n_items = int(sys.argv[3]) if len(sys.argv) > 3 else 30
    items_ = pick_items(dev, n_items)
    stories = [s for s in load_stories("aknow_0.npz") if s.item in set(items_.tolist()) and s.cond in ("c1", "c2", "c3", "c4")]
    gkeys = ["AF", "AH", "BF", "BH"]
    from lm import LM
    lm = LM(MODEL, dtype="bfloat16")
    G = np.zeros((len(stories), 2, len(gkeys), N_SITE, lm.d), dtype=np.float32)
    t0 = time.time()
    for i, s in enumerate(stories):
        for a, asked in enumerate(("T", "F")):
            parts = [split3(lm, s, asked, k) for k in gkeys]
            with torch.autocast("cpu", dtype=torch.bfloat16):
                pkv, n, _ = lm.run_prefix(parts[0][0], hidden=False)
            ext = parts[0][1]
            for j, (_, _, suf) in enumerate(parts):
                ids = torch.tensor([ext + lm.ids(suf)])
                delta = torch.zeros(N_SITE, lm.d, requires_grad=True)

                def fn(h, delta=delta):
                    pad = torch.zeros(h.shape[1], h.shape[2], dtype=h.dtype)
                    pad = torch.cat([pad[: len(ext) - N_SITE], delta.to(h.dtype), pad[len(ext):]], 0)
                    return h + pad[None]

                lm.clear_hooks()
                lm.add_hook(layer, fn)
                with torch.enable_grad(), torch.autocast("cpu", dtype=torch.bfloat16):
                    out = lm.model(input_ids=ids, cache=copy.deepcopy(pkv), use_cache=False)
                    lg = out.logits[0, -1].float()
                    (lg[lm.yes] - lg[lm.no]).backward()
                lm.clear_hooks()
                G[i, a, j] = delta.grad.float().numpy()
        if (i + 1) % 10 == 0:
            el = time.time() - t0
            print(f"{i+1}/{len(stories)}  {el:.0f}s  eta {el/(i+1)*(len(stories)-i-1):.0f}s", flush=True)
    np.savez(os.path.join(ACTS, f"agrad_L{layer}.npz"), G=G.astype(np.float16), keys=np.array(gkeys), layer=layer,
             item=np.array([s.item for s in stories]), cond=np.array([s.cond for s in stories]))
    print("saved", f"agrad_L{layer}.npz")
    sys.exit()

if mode == "sweep":
    # choose layer, strength and span on development items, looking at the assertion answers D, S, H only
    n_items = int(sys.argv[2]) if len(sys.argv) > 2 else 10
    test_items = pick_items(dev, n_items)
    dir_rows = dev.known & ~np.isin(dev.item, test_items)
    act_rows = ~np.isin(dev.item, test_items)
    stories = [s for s in load_stories("aknow_0.npz") if s.item in set(test_items.tolist()) and s.cond in ("c1", "c3")]
    LAYERS, SPANS, KAPPAS = [14, 18, 22], ["site", "all"], [1.0, 2.0, 4.0]
    keys = ["D", "S", "H"]
    rng = np.random.default_rng(0)
    dirs = {l: directions(dev, l, dir_rows, act_rows, rng)[0] for l in LAYERS}
    from lm import LM
    lm = LM(MODEL, dtype="bfloat16")
    rec = []
    t0 = time.time()
    with torch.autocast("cpu", dtype=torch.bfloat16):
        for i, s in enumerate(stories):
            for asked in ("T", "F"):
                parts = [split3(lm, s, asked, k) for k in keys]
                pkv, n, _ = lm.run_prefix(parts[0][0], hidden=False)
                tr = truth(s, asked)
                for l in LAYERS:
                    for span in SPANS:
                        spec = [("base", 0.0, 0.0, None)]
                        for name in ("u", "v"):
                            for k in KAPPAS:
                                for sg in (1.0, -1.0):
                                    spec.append((name, sg, k, sg * k * dirs[l][name]))
                        for sg in (1.0, -1.0):
                            spec.append(("rand", sg, KAPPAS[-1], sg * KAPPAS[-1] * dirs[l]["rand"]))
                        ld, mass = run_pair_cached(lm, pkv, n, parts, l, [x[3] for x in spec], span)
                        for (name, sg, k, _), row, mrow in zip(spec, ld, mass):
                            rec.append(dict(item=s.item, cond=s.cond, asked=asked, D=tr["D"], S=tr["S"], layer=l, span=span,
                                            dir=name, sign=sg, kappa=k, ld=row.tolist(), mass=float(mrow.min())))
            if (i + 1) % 2 == 0:
                print(f"{i+1}/{len(stories)}  {time.time()-t0:.0f}s", flush=True)
    json.dump({"keys": keys, "test_items": test_items.tolist(), "records": rec}, open("../results/a3_sweep.json", "w"))
    base = [r for r in rec if r["dir"] == "base" and r["layer"] == LAYERS[0] and r["span"] == SPANS[0]]
    gap = {}
    for j, (k, var) in enumerate((("D", "D"), ("S", "S"), ("H", "S"))):
        gap[k] = np.mean([r["ld"][j] for r in base if r[var] == 1]) - np.mean([r["ld"][j] for r in base if r[var] == 0])
    print("\nnatural gaps (mean answer when the variable is 1 minus when it is 0): " + "  ".join(f"{k} {g:+.1f}" for k, g in gap.items()))
    print("\nCell: (answer under +direction minus answer under -direction) / 2, as a share of the answer's natural gap.")
    print(f"{'layer':>5s} {'span':>5s} {'kappa':>5s}   " + "".join(f"{'u on ' + k:>9s}" for k in keys) + "   "
          + "".join(f"{'v on ' + k:>9s}" for k in keys) + "   " + "".join(f"{'|rand| ' + k:>10s}" for k in keys))
    table = []
    for l in LAYERS:
        for span in SPANS:
            for k in KAPPAS:
                cells = []
                for name in ("u", "v"):
                    for j, q in enumerate(keys):
                        p = {(r["item"], r["cond"], r["asked"]): r["ld"][j] for r in rec if r["layer"] == l and r["span"] == span
                             and r["dir"] == name and r["kappa"] == k and r["sign"] > 0}
                        m = {(r["item"], r["cond"], r["asked"]): r["ld"][j] for r in rec if r["layer"] == l and r["span"] == span
                             and r["dir"] == name and r["kappa"] == k and r["sign"] < 0}
                        cells.append(np.mean([(p[key] - m[key]) / 2 for key in p]) / gap[q])
                rc = []
                for j, q in enumerate(keys):
                    b = {(r["item"], r["cond"], r["asked"]): r["ld"][j] for r in rec if r["layer"] == l and r["span"] == span and r["dir"] == "base"}
                    rr = [r for r in rec if r["layer"] == l and r["span"] == span and r["dir"] == "rand"]
                    rc.append(np.mean([abs(r["ld"][j] - b[(r["item"], r["cond"], r["asked"])]) for r in rr]) / abs(gap[q]))
                mm = np.mean([r["mass"] for r in rec if r["layer"] == l and r["span"] == span and r["dir"] in ("u", "v") and r["kappa"] == k])
                print(f"{l:5d} {span:>5s} {k:5.0f}   " + "".join(f"{c:+9.2f}" for c in cells[:3]) + "   "
                      + "".join(f"{c:+9.2f}" for c in cells[3:]) + f"   mass {mm:.2f}   " + ("".join(f"{c:10.2f}" for c in rc) if k == KAPPAS[-1] else ""))
                table.append((l, span, k, cells[0], cells[5], max(rc) * k / KAPPAS[-1]))
    # Rule fixed before the run: among settings where a random direction of the same size moves no assertion answer by
    # more than 0.15 of its gap (its effect at the largest strength, scaled down in proportion for smaller strengths),
    # take the one with the largest min(effect of u on D, effect of v on H); the action answers are not looked at.
    ok = [t for t in table if t[5] < 0.15] or table
    best = max(ok, key=lambda t: (round(min(t[3], t[4]), 2), -t[2]))
    print(f"\nchosen by the rule in the code: layer {best[0]}, span {best[1]}, strength {best[2]:g}   "
          f"(u on D {best[3]:+.2f}, v on H {best[4]:+.2f}, random at most {best[5]:.2f})")
    sys.exit()

if mode == "sweep2":
    # Follow-up to the sweep, on the same development items and again with the assertion answers D, S and H only.
    # The sweep showed that the appearance direction v moves the answer about the fact about as far as the fact
    # direction does. v is several times longer than u, and at four of the five site tokens it is not orthogonal to
    # u, so adding v also adds more than one u along u's own axis. This run asks, at the layer the sweep chose:
    #   (a) do the orthogonalised directions separate the two answers (vp: v with its component along u removed at
    #       each token; up: u with its component along v removed)?
    #   (b) which site tokens carry each effect (all five; the statement's last word and full stop; the three after)?
    layer = int(sys.argv[2])
    n_items = int(sys.argv[3]) if len(sys.argv) > 3 else 8
    test_items = pick_items(dev, n_items)
    dir_rows = dev.known & ~np.isin(dev.item, test_items)
    act_rows = ~np.isin(dev.item, test_items)
    stories = [s for s in load_stories("aknow_0.npz") if s.item in set(test_items.tolist()) and s.cond in ("c1", "c3")]
    KAPPAS = [2.0, 4.0]
    SPANS = {"site": ["u", "v", "up", "vp"], "01": ["u", "v", "vp"], "234": ["u", "v", "vp"]}
    keys = ["D", "S", "H"]
    dirs, info = directions(dev, layer, dir_rows, act_rows, np.random.default_rng(0))
    for p, i_ in info.items():
        print(f"  {p}: |u| {i_['norm_u']:.1f} |v| {i_['norm_v']:.1f} cos(u,v) {i_['cos_u_v']:+.2f}   v along u, in units of |u|: "
              f"{i_['cos_u_v'] * i_['norm_v'] / i_['norm_u']:+.2f}", flush=True)
    from lm import LM
    lm = LM(MODEL, dtype="bfloat16")
    rec = []
    t0 = time.time()
    with torch.autocast("cpu", dtype=torch.bfloat16):
        for i, s in enumerate(stories):
            for asked in ("T", "F"):
                parts = [split3(lm, s, asked, k) for k in keys]
                pkv, n, _ = lm.run_prefix(parts[0][0], hidden=False)
                tr = truth(s, asked)
                for span, names in SPANS.items():
                    spec = [("base", 0.0, 0.0, None)]
                    for name in names:
                        for k in KAPPAS:
                            for sg in (1.0, -1.0):
                                spec.append((name, sg, k, sg * k * dirs[name]))
                    ld, mass = run_pair_cached(lm, pkv, n, parts, layer, [x[3] for x in spec], span)
                    for (name, sg, k, _), row in zip(spec, ld):
                        rec.append(dict(item=s.item, cond=s.cond, asked=asked, D=tr["D"], S=tr["S"], span=span, dir=name,
                                        sign=sg, kappa=k, ld=row.tolist()))
            if (i + 1) % 2 == 0:
                print(f"{i+1}/{len(stories)}  {time.time()-t0:.0f}s", flush=True)
    json.dump({"keys": keys, "layer": layer, "test_items": test_items.tolist(), "info": info, "records": rec},
              open("../results/a3_sweep2.json", "w"))
    key = lambda r: (r["item"], r["cond"], r["asked"])
    base = {key(r): np.array(r["ld"]) for r in rec if r["dir"] == "base" and r["span"] == "site"}
    gap = {}
    for j, (k, var) in enumerate((("D", "D"), ("S", "S"), ("H", "S"))):
        b = [r for r in rec if r["dir"] == "base" and r["span"] == "site"]
        gap[k] = np.mean([r["ld"][j] for r in b if r[var] == 1]) - np.mean([r["ld"][j] for r in b if r[var] == 0])
    print(f"\nlayer {layer}. Cell: (answer under +direction minus answer under -direction) / 2, as a share of the answer's natural gap.")
    print("Then the mean change from the unsteered answer in logits when the direction is pushed against the statement's\n"
          "own case: -u on true statements and +u on false ones (answer D); -v on shown and +v on unshown statements (answer H).")
    print(f"{'tokens':>6s} {'dir':>4s} {'kappa':>5s}   " + "".join(f"{'on ' + k:>8s}" for k in keys) + "    against: D of true   D of false   H of shown   H of unshown")
    for span, names in SPANS.items():
        for name in names:
            for k in KAPPAS:
                rr = {sg: {key(r): np.array(r["ld"]) for r in rec if r["span"] == span and r["dir"] == name and r["kappa"] == k and r["sign"] == sg}
                      for sg in (1.0, -1.0)}
                eff = np.mean([(rr[1.0][q] - rr[-1.0][q]) / 2 for q in rr[1.0]], 0) / np.array([gap[x] for x in keys])
                ag = []
                for j, var, val, sg in ((0, 1, 1, -1.0), (0, 1, 0, 1.0), (2, 2, 1, -1.0), (2, 2, 0, 1.0)):
                    ag.append(np.mean([rr[sg][q][j] - base[q][j] for q in base if (q[2] == "T") == (val == 1)] if var == 1 else
                                      [rr[sg][q][j] - base[q][j] for q in base
                                       if ((q[1] == "c1") == (q[2] == "T")) == (val == 1)]))
                print(f"{span:>6s} {name:>4s} {k:5.0f}   " + "".join(f"{e:+8.2f}" for e in eff) + "    " + "".join(f"{a:+13.1f}" for a in ag))
    sys.exit()

# ---- main run ----
ap = argparse.ArgumentParser()
ap.add_argument("mode")
ap.add_argument("--set", default="fresh", choices=["fresh", "local", "dev"])
ap.add_argument("--layer", type=int, required=True)
ap.add_argument("--kappa", type=float, required=True)
ap.add_argument("--span", default="site")
ap.add_argument("--n_items", type=int, default=0)
ap.add_argument("--dirs", default="u,v,vp,rand,randv")
ap.add_argument("--keys", default="", help="questions, comma separated (default: the list for the set)")
ap.add_argument("--n_iso", type=int, default=0, help="control directions as long as vp, isotropic (ri0, ri1, ...)")
ap.add_argument("--n_cov", type=int, default=0, help="control directions as long as vp, drawn from the covariance of the "
                "site activations, without their components along u and v (rc0, rc1, ...)")
ap.add_argument("--kappas", default="", help="strengths, comma separated: every direction is run at each of them and "
                "named <direction>@<strength>")
ap.add_argument("--items_from", default="", help="tag of an earlier run: take the test items from among its items")
ap.add_argument("--items_not_in", default="", help="tag of an earlier run: take the test items from the known new items "
                "that it did not use")
ap.add_argument("--conds", default="")
ap.add_argument("--tag", default="")
args = ap.parse_args()

rng = np.random.default_rng(0)
if args.set == "dev":
    test_items = pick_items(dev, args.n_items or 10)
    dir_rows, act_rows = dev.known & ~np.isin(dev.item, test_items), ~np.isin(dev.item, test_items)
    fname, conds, keys = "aknow_0.npz", ["c0", "c1", "c3", "c4"], ["D", "S", "H", "AF", "AH", "BF", "BH", "PH"]
else:
    dir_rows, act_rows = dev.known.copy(), np.ones(len(dev.item), bool)
    if args.set == "fresh":
        test_items = spread(known_round2("fresh_0.npz"), args.n_items)
        if args.items_from:
            earlier = json.load(open(f"../results/a3_steer_{args.items_from}.json"))["test_items"]
            test_items = spread(np.array(earlier), args.n_items)
        if args.items_not_in:
            used = json.load(open(f"../results/a3_steer_{args.items_not_in}.json"))["test_items"]
            test_items = spread(np.array([i for i in known_round2("fresh_0.npz") if i not in set(used)]), args.n_items)
        fname, conds = "fresh_0.npz", ["c0", "c1", "c3", "c4"]
        keys = ["D", "S", "H", "AF", "AH", "BF", "BH", "PH", "EF", "EH", "MF", "MH"]
    else:
        test_items = spread(np.arange(20), args.n_items)
        fname, conds = "local_0.npz", ["v1", "v2", "s1", "s2", "t1", "t2"]
        keys = ["DA", "S", "H", "AFa", "AH", "BF", "BH", "EF", "EH"]
if args.conds:
    conds = args.conds.split(",")
if args.keys:
    keys = args.keys.split(",")
dirs, info = directions(dev, args.layer, dir_rows, act_rows, rng)
names = [n for n in args.dirs.split(",") if n]
# Controls for a direction as long as vp, scaled to the norm of vp at each site token.
#   isotropic           independent Gaussian draws at each token
#   covariance-matched  one random combination of the development stories' centred activations, the same combination
#                       at every token, so that it lies where activations vary and hangs together across the tokens
#                       as a real contrast between stories does; its components along u and v are removed
nvp = np.linalg.norm(dirs["vp"], axis=1, keepdims=True)
for j in range(args.n_iso):
    rj = np.random.default_rng(100 + j).normal(size=dirs["vp"].shape).astype(np.float32)
    dirs[f"ri{j}"] = rj * nvp / np.linalg.norm(rj, axis=1, keepdims=True)
    names.append(f"ri{j}")
if args.n_cov:
    rows_c = dir_rows & np.isin(dev.cond, ["c1", "c2", "c3", "c4"])
    Xc = [dev.X(args.layer, pos)[rows_c] for pos in range(N_SITE)]
    Xc = [x - x.mean(0) for x in Xc]
    for j in range(args.n_cov):
        g = np.random.default_rng(200 + j).normal(size=int(rows_c.sum())).astype(np.float32)
        rj = np.stack([g @ x for x in Xc])
        for b in ("u", "vp"):     # u and vp are orthogonal at each token and span the plane of u and v
            rj = rj - (rj * dirs[b]).sum(1, keepdims=True) / (dirs[b] * dirs[b]).sum(1, keepdims=True) * dirs[b]
        dirs[f"rc{j}"] = (rj * nvp / np.linalg.norm(rj, axis=1, keepdims=True)).astype(np.float32)
        names.append(f"rc{j}")
    del Xc
kappas = [float(k) for k in args.kappas.split(",")] if args.kappas else [args.kappa]
print(f"directions at layer {args.layer} from {len(np.unique(dev.item[dir_rows]))} development items")
for p, i_ in info.items():
    print(f"  {p}: |u| {i_['norm_u']:.1f} |v| {i_['norm_v']:.1f} cos(u,v) {i_['cos_u_v']:+.2f}  cos(u,w) {i_['cos_u_w']:+.2f} cos(v,w) {i_['cos_v_w']:+.2f}  "
          f"cos(u,ui) {i_['cos_u_ui']:+.2f} cos(v,ui) {i_['cos_v_ui']:+.2f}  cos(u,ua) {i_['cos_u_ua']:+.2f} cos(v,ua) {i_['cos_v_ua']:+.2f}  "
          f"cos(u,va) {i_['cos_u_va']:+.2f} cos(v,va) {i_['cos_v_va']:+.2f}  v along u {i_['v_along_u_in_units_of_u']:+.2f}|u|  "
          f"ui-reporter = fact on {i_['ui_reporter_agrees_with_fact_tampered']:.2f}", flush=True)
stories = [s for s in load_stories(fname) if s.item in set(test_items.tolist()) and s.cond in conds]
if args.set == "local":     # one content per item and kind, alternating, to halve the run
    stories = [s for s in stories if (s.cond[1] == "1") == (s.item % 2 == 0)]
print(f"{len(test_items)} test items, {len(stories)} stories, questions {keys}", flush=True)

from lm import LM  # noqa: E402

lm = LM(MODEL, dtype="bfloat16")
its = items(local=args.set == "local", fresh=args.set == "fresh")
if any(k in WRITE for k in keys):     # the write questions need answers that start with different tokens
    ok = {int(i) for i in test_items if answer_tokens(lm, its[int(i)], "T") is not None}
    test_items = np.array(sorted(ok))
    stories = [s for s in stories if s.item in ok]
    print(f"write questions: {len(ok)} items whose two answers start with different tokens, {len(stories)} stories", flush=True)
spec, labels = interventions(names, kappas, bool(args.kappas), dirs)
tag = args.tag or f"{args.set}_L{args.layer}_k{args.kappa:g}_{args.span}"
part = f"../results/a3_steer_{tag}.part.jsonl"      # one line per story, so that a stopped run can be continued
rec = [json.loads(line) for line in open(part)] if os.path.exists(part) else []
done = {(r["item"], r["cond"]) for r in rec}
if done:
    print(f"continuing: {len(done)} stories already done", flush=True)
t0 = time.time()
with torch.autocast("cpu", dtype=torch.bfloat16):
    for i, s in enumerate(stories):
        if (s.item, s.cond) in done:
            continue
        new = []
        for asked in ("T", "F"):
            parts = [split3(lm, s, asked, k) for k in keys]
            pairs = [answer_tokens(lm, its[s.item], asked) if k in WRITE else None for k in keys]
            pkv, n, _ = lm.run_prefix(parts[0][0], hidden=False)
            ld, mass = run_pair_cached(lm, pkv, n, parts, args.layer, [x[2] for x in spec], args.span,
                                       pairs if any(p is not None for p in pairs) else None)
            tr = truth(s, asked)
            for (name, sg, _), row, mrow in zip(spec, ld, mass):
                new.append(dict(item=s.item, cond=s.cond, asked=asked, D=tr["D"], S=tr["S"], dir=name, sign=sg,
                                ld=[round(float(x), 3) for x in row], mass=[round(float(x), 3) for x in mrow]))
        rec += new
        with open(part, "a") as f:
            for r in new:
                f.write(json.dumps(r) + "\n")
        if (i + 1) % 5 == 0:
            el = time.time() - t0
            print(f"{i+1}/{len(stories)}  {el:.0f}s  eta {el/(i+1-len(done))*(len(stories)-i-1):.0f}s", flush=True)
json.dump({"keys": keys, "set": args.set, "layer": args.layer, "kappa": args.kappa, "kappas": kappas, "span": args.span,
           "dirs": labels, "test_items": test_items.tolist(), "info": info, "records": rec},
          open(f"../results/a3_steer_{tag}.json", "w"))
os.remove(part)
print(f"saved ../results/a3_steer_{tag}.json")
