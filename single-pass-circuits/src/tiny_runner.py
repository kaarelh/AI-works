"""Run the trained TinyGPT on circuits with residual-stream caching and interventions.

Conventions.  "Layer l" means the residual stream right after block l (l = 0..L-1); l = -1 is the embedding
output.  A site is (layer, token index).  An edit is (layer, token index, mode, payload):
    ("set", vec)             replace the residual vector by vec
    ("add", vec)             add vec
    ("proj", (U, targets))   for orthonormal rows U [k, d], set the coordinates U h to targets, leave the rest
Every run appends one "[answer]" branch per gate line (as in training), so the model's answer for every
gate, namely the answer of the prompt truncated after that gate's line, is read off in the same pass and
under the same edits.  ld[i][line] is logit(1) - logit(0) for that line's variable; the answer to the full
prompt is the entry of the last line.
"""
from __future__ import annotations

import torch
from tiny import TinyGPT, TOK, ID0, ID1, tokenize_circuit


def load_tiny(path, threads=None):
    if threads:
        torch.set_num_threads(threads)
    ck = torch.load(path, map_location="cpu")
    model = TinyGPT(**ck["cfg"])
    model.load_state_dict(ck["model"])
    model.eval()
    for p in model.parameters():
        p.requires_grad_(False)
    return model


def build_batch(circuits):
    info = []
    for c in circuits:
        ids, pos = tokenize_circuit(c)
        info.append((ids, pos, [i for i in range(len(c)) if c.kinds[i] != "IN"]))
    L = max(len(ids) + len(g) for ids, _, g in info)
    B = len(info)
    ids_t = torch.zeros(B, L, dtype=torch.long)
    pos_t = torch.zeros(B, L, dtype=torch.long)
    mask = torch.zeros(B, 1, L, L, dtype=torch.bool)
    tri = torch.tril(torch.ones(L, L, dtype=torch.bool))
    ans = []
    for b, (ids, pos, gates) in enumerate(info):
        T = len(ids)
        ids_t[b, :T] = torch.tensor(ids); pos_t[b, :T] = torch.arange(T); mask[b, 0, :T, :T] = tri[:T, :T]
        a = {}
        for k, line in enumerate(gates):
            end, p = pos[(line, "nl")], T + k
            ids_t[b, p] = TOK["answer"]
            pos_t[b, p] = end + 1
            mask[b, 0, p, :end + 1] = True; mask[b, 0, p, p] = True
            a[line] = p
        for p in range(T + len(gates), L):
            mask[b, 0, p, p] = True
        ans.append(a)
    return ids_t, mask, pos_t, [x[1] for x in info], ans, [len(x[0]) for x in info]


def _apply(x, b, p, mode, payload):
    if mode == "set":
        x[b, p] = payload
    elif mode == "add":
        x[b, p] = x[b, p] + payload
    elif mode == "proj":
        U, t = payload
        x[b, p] = x[b, p] + (t - x[b, p] @ U.T) @ U
    else:
        raise ValueError(mode)


@torch.no_grad()
def run(model, circuits, edits=None, cache=False, want=(), batch_size=128, pattern_edits=None):
    """Returns dict: ld[i] {gate line: logit diff}; pos[i] {(line, part): token index};
    resid[i] tensor [L+1, T_i, d] (index l+1 = layer l) if cache, with ans_pos[i] {gate line: token index of
    its answer query} and resid_ans[i] {gate line: tensor [L+1, d]}; plus any `want` caches per item.
    edits[i]: list of (layer, pos, mode, payload).  pattern_edits[i]: list of (layer, head or None, q_pos, k_pos)
    attention entries to zero out (the row is renormalised)."""
    out = {"ld": [], "pos": []}
    if cache:
        out["resid"] = []
    for w in want:
        out[w] = []
    for s in range(0, len(circuits), batch_size):
        cs = circuits[s:s + batch_size]
        ids, mask, pos_ids, pos, ans, lens = build_batch(cs)
        hooks = {}
        if edits is not None:
            by_layer = {}
            for b in range(len(cs)):
                for (l, p, mode, payload) in edits[s + b]:
                    by_layer.setdefault(l, []).append((b, p, mode, payload))
            for l, lst in by_layer.items():
                def fn(x, lst=lst):
                    x = x.clone()
                    for b, p, mode, payload in lst:
                        _apply(x, b, p, mode, payload)
                    return x
                hooks[l] = fn
        if pattern_edits is not None:
            by_layer = {}
            for b in range(len(cs)):
                for (l, h, q, k) in pattern_edits[s + b]:
                    by_layer.setdefault(l, []).append((b, h, q, k))
            for l, lst in by_layer.items():
                def pfn(att, lst=lst):
                    att = att.clone()
                    for b, h, q, k in lst:
                        hs = slice(None) if h is None else h
                        att[b, hs, q, k] = 0.0
                    return att / att.sum(-1, keepdim=True).clamp_min(1e-9)
                hooks[("pattern", l)] = pfn
        wants = tuple(set(want) | ({"resid"} if cache else set()))
        logits, c = model(ids, mask, pos_ids, hooks=hooks, want=wants)
        for b in range(len(cs)):
            out["ld"].append({line: float(logits[b, p, ID1] - logits[b, p, ID0]) for line, p in ans[b].items()})
            out["pos"].append(pos[b])
            T = lens[b]
            if cache:
                out["resid"].append(torch.stack([r[b, :T] for r in c["resid"]]))
                # the answer query of each gate line: its token index (for edits) and its residuals [L+1, d]
                out.setdefault("ans_pos", []).append(dict(ans[b]))
                out.setdefault("resid_ans", []).append({line: torch.stack([r[b, p] for r in c["resid"]]) for line, p in ans[b].items()})
            for w in want:
                if w == "pattern":
                    out[w].append(torch.stack([a[b] for a in c[w]]))  # [L, H, Tfull, Tfull]
                else:
                    out[w].append(torch.stack([a[b, :T] for a in c[w]]))
    return out
