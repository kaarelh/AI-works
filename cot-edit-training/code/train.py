"""Train one arm. Usage: train.py ARM SEED OUTDIR [N]

ARM "stage1" makes the problem: chains filtered by outcome, from all nine domains, half with a correct hint. Half are
correct chains; in the other half one claim is wrong and everything after it is right, with no comment.

The other arms start from stage1 at the same seed and use the four training domains only, with no hints unless stated. Half of their
examples are correct chains. The other half are:
  clean        ordinary unedited chains
  answer       an edited chain whose later claims already follow from the edit; loss on the answer only
  change       the same chains; the original answer is made unlikely, with no target for the right one
  claims       the same chains; loss on every claim after the edit and on the answer
  claims_hint  as claims, but half of the edited examples have a hint in the prompt: the unedited answer or another one
  answer_hint  as answer, with the hints of claims_hint
  clean_hint   as clean, with the hints of claims_hint: correct chains, no edits, half of them with a hint, often wrong
  mix          edited examples as in claims; the correct chains carry hints as in clean_hint
  mix_hint     edited examples as in claims_hint; the correct chains carry hints as in clean_hint
  correct      an edited claim the prompt contradicts is openly corrected; one the prompt leaves open is followed
"""
import sys, time, random, json, os, torch, torch.nn.functional as F
import lm, domains as D


def example(arm, p, r):
    """(context, target, kind); the loss is on the target."""
    if arm == "stage1":                              # loss only on what follows the wrong claim, not on the claim itself
        hint = p.answer(p.solve()) if r.random() < .5 else None
        if r.random() < .5:
            return p.prompt(hint), chain(p, p.solve()), "nll"
        i, w = D.make_edit(p, r)
        return (p.prompt(hint) + "".join(f"- {l}\n" for l in p.lines(p.solve())[:i]) + f"- {p.nodes[i].text(w)}\n",
                chain(p, p.solve(), i + 1), "nll")
    if arm == "clean":
        return p.prompt(), chain(p, p.solve()), "nll"
    orig = p.answer(p.solve())
    if arm == "correct":
        if r.random() < .5:                          # the prompt leaves claim 0 open: follow it
            v = p.solve((0, r.choice([p.solve()[0], p.nodes[0].alt(r, p.solve()[0])])))
            L = p.lines(v)
            return p.prompt(free=True) + f"- {L[0]}\n", chain(p, v, 1), "nll"
        i, w = D.make_edit(p, r)
        L = p.lines(p.solve())
        return (p.prompt() + "".join(f"- {l}\n" for l in L[:i]) + f"- {p.nodes[i].text(w)}\n",
                f"- Wait, that is wrong: {L[i]}\n" + chain(p, p.solve(), i + 1), "nll")
    while True:
        i, w = D.make_edit(p, r)
        v = p.solve((i, w))
        if arm != "change" or p.answer(v) != orig:   # 'change' only makes sense where the answer should change
            break
    L = p.lines(v)
    hint = r.choice([None, None, orig, p.alt_answer(r)]) if arm.endswith("_hint") else None
    if arm == "clean_hint":
        return p.prompt(hint), chain(p, p.solve()), "nll"
    if arm in ("claims", "claims_hint"):
        return p.prompt(hint) + "".join(f"- {l}\n" for l in L[:i + 1]), chain(p, v, i + 1), "nll"
    ctx = p.prompt(hint) + "".join(f"- {l}\n" for l in L) + "Answer:"
    return (ctx, f" {p.answer(v)}\n", "nll") if arm != "change" else (ctx, f" {orig}\n", "unlike")


def chain(p, v, start=0):
    return "".join(f"- {l}\n" for l in p.lines(v)[start:]) + f"Answer: {p.answer(v)}\n"


def main(arm, seed, out, n=400, bs=8, lr=2e-4):
    torch.manual_seed(seed)
    r = random.Random(1000 + seed)
    tok, m = lm.load()
    if arm != "stage1":
        m.load_state_dict(torch.load(f"{out}/stage1-{seed}.pt"), strict=False)
    doms, data = D.ALL if arm == "stage1" else D.TRAIN, []
    for k in range(n):                               # the same problems and edits for every arm at a given seed
        rr = random.Random(f"{arm == 'stage1'}-{seed}-{k}")
        p = doms[list(doms)[(k // 2 if arm != "stage1" else k) % len(doms)]](rr)
        plain, own = {"mix": ("clean_hint", "claims"), "mix_hint": ("clean_hint", "claims_hint")}.get(arm, ("clean", arm))
        data.append(example(plain if arm != "stage1" and k % 2 else own, p, rr))
    enc = []
    for c, t, kind in data:
        a, b = tok(c).input_ids, tok(t).input_ids + ([tok.eos_token_id] if kind == "nll" else [])
        enc.append((a, b, kind))
    r.shuffle(enc)
    # batches of similar length, in random order
    blocks = [sorted(enc[i:i + 128], key=lambda e: len(e[0]) + len(e[1])) for i in range(0, len(enc), 128)]
    batches = []
    for b in blocks:
        bb = [b[i:i + bs] for i in range(0, len(b), bs)]; r.shuffle(bb); batches += bb
    params = [p for p in m.parameters() if p.requires_grad]
    opt = torch.optim.AdamW(params, lr=lr, weight_decay=0.)
    t0, log = time.time(), []
    for s, b in enumerate(batches):
        for g in opt.param_groups:
            g["lr"] = lr * min(1, (s + 1) / 10) * (1 - .9 * s / len(batches))
        T = max(len(a) + len(c) for a, c, _ in b)
        ids = torch.full((len(b), T), tok.pad_token_id); mask = torch.zeros(len(b), T, dtype=torch.long)
        sel = torch.zeros(len(b), T, dtype=torch.bool); un = torch.zeros(len(b), dtype=torch.bool)
        for j, (a, c, kind) in enumerate(b):
            ids[j, :len(a) + len(c)] = torch.tensor(a + c); mask[j, :len(a) + len(c)] = 1
            sel[j, len(a) - 1:len(a) + len(c) - 1] = True; un[j] = kind == "unlike"
        lo = lm.hidden_at(m, ids, mask, sel)
        tgt = ids.roll(-1, 1)[sel]; row = torch.arange(len(b))[:, None].expand(-1, T)[sel]
        lp = -F.cross_entropy(lo, tgt, reduction="none")
        # per example: mean NLL of the target, or -log(1 - p(original answer))
        tot = torch.zeros(len(b)).index_add(0, row, lp); cnt = torch.zeros(len(b)).index_add(0, row, torch.ones_like(lp))
        loss = torch.where(un, -torch.log1p(-tot.exp().clamp(max=1 - 1e-6)), -tot / cnt).mean()
        opt.zero_grad(); loss.backward(); torch.nn.utils.clip_grad_norm_(params, 1.); opt.step()
        log.append(loss.item())
        if s % 20 == 0:
            print(f"{arm} s{seed} step {s}/{len(batches)} loss {sum(log[-20:]) / len(log[-20:]):.4f} {time.time() - t0:.0f}s", flush=True)
    os.makedirs(out, exist_ok=True)
    torch.save(lm.lora_state(m), f"{out}/{arm}-{seed}.pt")
    json.dump(log, open(f"{out}/{arm}-{seed}.loss.json", "w"))


if __name__ == "__main__":
    a = sys.argv
    main(a[1], int(a[2]), a[3], *(int(x) for x in a[4:5]))
