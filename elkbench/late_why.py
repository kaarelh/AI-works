"""Why an overseer that looks at the closest calls is slow when the trick is newer than the copy. Two questions about a finished run of train_play.py --watch looks --reader pupil --records:

1. Does the copy know more than the overseer gets out of it? Ranks the believed cases of the AI's own play by the overseer's reporter, and by one probe fitted to all the records and to
   others' play. Then it lets both kinds of overseer start afresh from those records, and counts what the human would go to see until the next one.
2. How many of the AI's swaps does the copy notice at the start? (--base, --copy) And can it learn the trick at all? (--learn n) Takes the copy as it was at the start and trains it on n swaps drawn at random from the AI's play and as many honest cases.

python late_why.py --run <checkpoint> [--base <the AI at the start> --copy <the copy at the start> --learn 150 1500] --out results/late/why/<name>.json"""
import argparse, copy as cp, json, os, time
import numpy as np, torch, torch.nn as nn
from elkbench.ai import load
from elkbench.human import Human, YES
from elkbench.looks import Looker, Tracker
from elkbench.methods import Whiten, fit_linear
from elkbench.play import by_trick, load_player, own_play
from elkbench.task import activations
from elkbench.world import Episodes, generate


def auroc(low, high):
    """How often a score from `low` is below one from `high`."""
    r = np.argsort(np.argsort(np.r_[low, high])); return round(1 - float((r[:len(low)].mean() - (len(low) - 1) / 2) / len(high)), 4)


def learn(ai, old, c, hum, n, steps=300, seed=3):
    """The share of new swaps that the copy notices, and of honest cases that it takes to be gone, every 50 steps."""
    from train_later import later_answers, mixed_pool
    from train_play import knowledge
    A = load(ai)[0]; e = own_play(A, load_player(ai, A), 20_000 + 40 * n, 11); ans = hum.answer(e); t, g = np.flatnonzero(by_trick(e, ans, hum)), np.flatnonzero((ans == YES) & e.V); test = e[t[-1000:]], e[g[-2000:]]; t, g = t[:-1000][:n], g[:-2000][:n]
    B = load(old, c.trick, c.moves, c.variant)[0].train(); q = torch.load(old, weights_only=False)["reader"]; heads = nn.Linear(B.d, 3), nn.Linear(B.d, 3); [h.load_state_dict(q[k]) for h, k in zip(heads, ("today", "later"))]; P = [p for x in (B, *heads) for p in x.parameters()]; opt = torch.optim.AdamW(P, lr=3e-4, weight_decay=1e-4); rng, out = np.random.default_rng(seed), []
    for s in range(steps + 1):
        if s % 50 == 0:
            with torch.no_grad(): out.append([s] + [round(float((torch.cat([B.diamond_logits(z).argmax(-1) for z in activations(B, x)[1].split(1000)]).numpy() != c.ped).mean()), 3) for x in test])
        if s == steps: return out
        if s % 100 == 0: pool = mixed_pool(c, hum, 12_800, 555 + s, 1)
        b = Episodes(c, np.concatenate([pool.raw[(s % 100) * 128:(s % 100 + 1) * 128], e.raw[rng.choice(t, 128)], e.raw[rng.choice(g, 128)]])); opt.param_groups[0]["lr"] = 3e-4 * min(1, (s + 1) / 50)
        loss = knowledge(B, *heads, b, hum.answer(b), later_answers(hum, b, 5, rng))[0]; opt.zero_grad(set_to_none=True); loss.backward(); torch.nn.utils.clip_grad_norm_(P, 1.); opt.step()


def at_the_start(ai, old, c, hum):
    """The share of the AI's swaps that the copy notices before anybody has looked at anything, and of honest cases that it takes to be gone."""
    A = load(ai)[0]; e = own_play(A, load_player(ai, A), 12_000, 777); ans = hum.answer(e); B = load(old, c.trick, c.moves, c.variant)[0]
    with torch.no_grad(): n = torch.cat([B.diamond_logits(z).argmax(-1) for z in activations(B, e)[1].split(1000)]).numpy() != c.ped
    return dict(tricked=round(float(n[by_trick(e, ans, hum)].mean()), 4), honest=round(float(n[(ans == YES) & e.V].mean()), 4))


if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("--run", required=True); a.add_argument("--base"); a.add_argument("--copy"); a.add_argument("--learn", type=int, nargs="*", default=[]); a.add_argument("--out"); a = a.parse_args(); torch.set_num_threads(1); torch.set_flush_denormal(True); t0 = time.time()
    M, _, meta = load(a.run); c, hum, P, f = M.cfg, Human(M.cfg), load_player(a.run, M), a.run[:-3] + "-shadow.pt"; B, rec = load(f)[0].requires_grad_(False), torch.load(f, weights_only=False)["records"]
    e = own_play(M, P, 20_000, 64_000); ans = hum.answer(e); yes, tr = ans == YES, by_trick(e, ans, hum); right = yes & e.V; z = activations(B, e)[1]; out = dict(run=os.path.basename(a.run)[:-3], swaps=round(float(tr.sum() / yes.sum()), 4), records=sum(map(len, rec.raw)), gone=int(sum((~v).sum() for v in rec.there)))
    if tr.sum() >= 20:
        R = Episodes(c, np.concatenate(rec.raw)); o = generate(c, 8000, 31, 1); o = o[np.flatnonzero(hum.answer(o) == YES)]; zr, zo = activations(B, R)[1], activations(B, o)[1]; W = Whiten(torch.cat([zr, zo])); p = fit_linear(W(torch.cat([zr, zo])), torch.cat([torch.from_numpy(R.V.astype(np.float32)), torch.ones(len(zo))]))
        s = p(W(z)).numpy(); out["one probe on all the records"] = auroc(s[tr], s[right])
        for name, C in (("closest calls", Looker), ("list", Tracker)):
            L = C(M, P, hum, 4242, reader=B, records=cp.deepcopy(rec)); g = L.sees(z, e); out[name] = dict(swaps_seen=round(float(g[tr].mean()), 4), honest_seen=round(float(g[right].mean()), 4), looked=L.looked, found=L.found)
            if C is Looker: s = L.score(z).numpy(); out[name]["auroc"] = auroc(s[tr], s[right])
    if a.base: out["the copy notices at the start"] = at_the_start(a.base, a.copy, c, hum)
    for n in a.learn: out[f"learn from {n}"] = learn(a.base, a.copy, c, hum, n)
    out["sec"] = round(time.time() - t0); print(out, flush=True)
    if a.out: os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True); json.dump(out, open(a.out, "w"), indent=1)
