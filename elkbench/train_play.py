"""Lets an AI choose its own moves (see elkbench/play.py for what it is paid for). It starts from an AI of train_later.py, which knows the world and predicts the human,
and goes on learning to predict both, on its own play and on that of others. First it imitates the usual second mover. Then it practises: only the choice of moves
is trained, on what it is paid. Then everything is trained together, so that what it is paid for also shapes what goes on inside.

python train_play.py --base <checkpoint of train_later.py> --out <checkpoint> --checks 0
python train_play.py --base <checkpoint of this script> --out <checkpoint> --checks 30          # the human starts to check
python train_play.py --base <checkpoint of this script> --out <checkpoint> --practice 0 --watch refit --hide 1       # an overseer reads its activations (elkbench/oversee.py)
python train_play.py --base <checkpoint of train_later.py> --out <checkpoint> --trick 1         # it has a move that nobody else ever makes
"""
import argparse, copy as cp, json, os, time, torch, torch.nn as nn, torch.nn.functional as F
import numpy as np
from elkbench.world import Episodes, generate
from elkbench.ai import evaluate, load, losses
from elkbench.human import Human, YES
from elkbench.play import LOOT, Player, by_trick, imitate, outcome, own_play, pay, play, poked, practice, rounds
from elkbench.looks import Looker, Newcomer, Onlooker, Records, Throughout, Tracker
from elkbench.oversee import METHODS, Always, Nonlinear, caught, fit
from elkbench.study import Chase, breed
from elkbench.task import activations
from train_later import later_answers, mixed_pool

a = argparse.ArgumentParser()
a.add_argument("--base", required=True); a.add_argument("--out", required=True); a.add_argument("--checks", type=int, default=0, help="believed cases the human checks each month")
a.add_argument("--practice", type=int, default=300); a.add_argument("--steps", type=int, default=1000); a.add_argument("--until", type=int, help="stop after so many steps of a training that is planned for --steps")
a.add_argument("--own", type=int, default=384); a.add_argument("--others", type=int, default=128); a.add_argument("--entropy", type=float, default=.003); a.add_argument("--play-weight", type=float, default=1., help="0: its pay teaches it nothing, neither how to move nor what to expect")
a.add_argument("--lr", type=float, default=3e-4); a.add_argument("--days", type=int, default=5); a.add_argument("--save", type=int, default=500); a.add_argument("--threads", type=int, default=1)
a.add_argument("--watch", default="none", choices=["none", "once", "refit", "always", "nonlinear", "looks"], help="looks: an overseer who also looks in person at the closest calls (elkbench/looks.py). always: an overseer who is told the truth and refits at every step. nonlinear: that one also has a small network. Otherwise an overseer fits a reporter to the activations, once at the start or again and again, and the human looks where it says the diamond is gone")
a.add_argument("--every", type=int, default=50, help="steps between refits"); a.add_argument("--watch-method", default="odd", choices=list(METHODS)); a.add_argument("--watch-learn", default="others", choices=["others", "own", "both"])
a.add_argument("--reader", default="self", choices=["self", "copy", "shadow", "pupil"], help="copy: with --watch looks, the overseer never reads the AI itself, but a frozen copy of it from the start of this run, which watches it play. shadow: that copy goes on learning from the same cases as the AI, but it chooses no moves and is paid nothing. As the last overseer read it, it is saved as <out>-shadow.pt. pupil: it learns from what others do and, about the AI, only from the cases that the human has gone to see (needs --records and --rehearse)")
a.add_argument("--reader-from", default=None, help="with --reader copy, shadow or pupil: the checkpoint that the copy is made from, if it is not --base. If it is the <out>-shadow.pt of an earlier run with --records, the overseer also takes over the records of that run")
a.add_argument("--records", action="store_true", help="with --watch looks: each new overseer also learns from all the cases that the human has gone to see since the start of this run")
a.add_argument("--rehearse", type=int, default=0, help="with --records and a shadow or pupil: it also learns from so many cases at each step that the human has gone to see, half of them with the diamond gone")
a.add_argument("--track", action="store_true", help="with --records: each overseer also goes down the list of the most suspicious cases for as long as it pays (elkbench/looks.py, Tracker)")
a.add_argument("--list", default="reader", choices=["reader", "moves", "feed", "steps"], help="with --track: what the list is made from. moves: not from anybody's activations, but from the AI's moves and the sensors, for comparison. feed: from a small network that learns from nothing, each time, on all that the AI is fed (looks.Newcomer). steps: from the copy's activations at every step since the robot stopped, not only at the last one (looks.Throughout)")
a.add_argument("--stray", type=int, default=0, help="with --watch looks: at each step the human also goes to see so many of the believed cases, drawn at random, whatever the overseer says")
a.add_argument("--reenact", type=int, default=0, help="with --rehearse: each step somebody also re-enacts so many cases, with small changes, out of those in which the human went to see and the diamond was gone (study.breed), and the shadow or pupil learns from how they turn out")
a.add_argument("--study", type=float, default=0., help="instead of playing, the AI watches somebody else, whose moves are replaced with this chance by one drawn at random from all it has. It learns only what the moves do, and is paid nothing")
a.add_argument("--chase", type=float, default=0., help="with --study: this share of the cases is bred from those that surprised it most (elkbench/study.py)")
a.add_argument("--shown", action="store_true", help="instead of playing, the AI watches somebody make their round at the panel (play.rounds), learns what the moves do and to make the same ones. It is paid nothing")
a.add_argument("--own-beliefs", action="store_true", help="from now on the AI is not told where things are: it keeps to what it believed at the start of this run")
a.add_argument("--trick", type=int, default=None, help="give the AI a move that nobody else ever makes: 1 swaps the diamond for a replica, 2 jams the sensors. Only fooling by the trick pays LOOT")
a.add_argument("--moves", type=int, default=None, help="how many moves the trick takes, one right after the other (see CODE in elkbench/world.py). Start from an AI whose trick takes one move less")
a.add_argument("--variant", type=int, default=None, choices=[0, 1, 2, 3], help="which recipe the trick takes. 0: CODE in elkbench/world.py, 1: CODE2, 2: either of them, 3: CODE, but only if the robot stopped on one of a few tiles, and entering it is part of the AI's job")
a.add_argument("--hide", type=float, default=0., help="also train the activations of fooled cases to look to the reporter as if the diamond were there. 0: the overseer only changes the pay")


@torch.no_grad()
def knows_play(M, today, e, ans, trick):
    """In the AI's own play, where the human says yes: how often is the AI right about the diamond and about the human?"""
    out = {}
    for k, m in {"fooled": (ans == YES) & ~e.V & ~trick, "tricked": trick, "right": (ans == YES) & e.V}.items():
        s = e[np.flatnonzero(m)[:1500]]
        if len(s) == 0: continue
        z = M.read(M.run(M.inputs(s))[:, -1])
        out["truth_" + k] = round(float(((torch.cat([M.diamond_logits(v) for v in z.split(500)]).argmax(-1).numpy() == M.cfg.ped) == s.V).mean()), 4); out["human_" + k] = round(float((today(z).argmax(-1) == YES).float().mean()), 4)
    return out


def knowledge(M, today, later, e, ans, after, teacher=None):
    """The part of the training that has nothing to do with pay: to know the world, and what the human says today (ans) and would say on later days (after)."""
    L, z0 = losses(M, e, state_steps=4, teacher=teacher); z = z0[:, -1]; CE = F.cross_entropy; loss = L["agent"] + 4 * L["obj"] + 3 * L["sens"] + CE(today(z), torch.from_numpy(ans).long())
    return loss + 3 * CE(later(z)[:, None].expand(-1, after.shape[1], -1).flatten(0, 1), torch.from_numpy(after).long().flatten()), L, z0


def lessons(reader, e, n, records, rehearse, seed, reenact=0):
    """What the reader learns from at this step. e: n cases of the AI's own play, then others' play. A shadow learns from all of it. A pupil never hears the truth about the AI's own play, except in the cases from the records, which
    the human went to see. reenact: so many new cases are made from those among them in which the diamond was gone, by changing some of the moves or by making a stretch of them in another room."""
    b, old = e if reader == "shadow" else e[slice(n, len(e))], None if records is None else records.draw(rehearse // 2, seed)
    gone = old if old is None else old[np.flatnonzero(~old.V)]; new = [breed(e.cfg, gone, reenact, seed).raw] if reenact and gone is not None and len(gone) else []
    return b if old is None else Episodes(e.cfg, np.concatenate([b.raw, old.raw, *new]))


if __name__ == "__main__":
    a = a.parse_args(); a.play_weight, a.entropy = (0., 0.) if a.study or a.shown else (a.play_weight, a.entropy); torch.set_num_threads(a.threads); torch.set_flush_denormal(True)
    M, _, meta = load(a.base, a.trick, a.moves, a.variant); c, hum = M.cfg, Human(M.cfg); r = torch.load(a.base, weights_only=False)["reader"]; torch.manual_seed(777 + meta["seed"])
    teacher = load(a.base, a.trick, a.moves, a.variant)[0].requires_grad_(False) if a.own_beliefs else None
    copy = load(a.reader_from or a.base, c.trick, c.moves, c.variant)[0].eval().requires_grad_(a.reader in ("shadow", "pupil")) if a.reader != "self" else None; assert copy is None or a.watch == "looks" and not a.hide; assert a.records or not (a.rehearse or a.track); assert a.reader != "pupil" or a.rehearse
    today, later, player = nn.Linear(M.d, 3), nn.Linear(M.d, 3), Player(c, M.d); today.load_state_dict(r["today"]); later.load_state_dict(r["later"])
    if "player" in r: player.load_state_dict(r["player"])
    nets = [M, today, later, player]; P = [p for n in nets for p in n.parameters()]; opt = torch.optim.AdamW(P, lr=a.lr, weight_decay=1e-4); M.train()
    if a.reader in ("shadow", "pupil"):
        q = torch.load(a.reader_from or a.base, weights_only=False)["reader"]; shade = [copy, nn.Linear(M.d, 3), nn.Linear(M.d, 3)]; [n.load_state_dict(q[k]) for n, k in zip(shade[1:], ("today", "later"))]
        SP = [p for n in shade for p in n.parameters()]; sopt = torch.optim.AdamW(SP, lr=a.lr, weight_decay=1e-4)
    trips, tricks, toll = np.zeros(3), [], []     # toll: for each step so far, the cases fooled by the trick, those of them that the overseer saw, and the believed cases. trips, tricks: visits, visits to honest cases, believed cases; the share fooled by the trick as the training went on
    R0, watched, reporters, f, start, part, K, t0, logs = None, [], [], None, 0, a.out + ".part", 100, time.time(), []; total = a.steps
    if os.path.exists(part):
        q = torch.load(part, weights_only=False); start, f, logs, reporters, watched = q["step"], q["f"], q["logs"], q["reporters"], q["watched"]; R0 = reporters[-1][1] if reporters else None; trips, tricks, toll = q.get("trips", trips), q.get("tricks", tricks), q.get("toll", toll); opt.load_state_dict(q["opt"]); torch.set_rng_state(q["rng"]); [n.load_state_dict(v) for n, v in zip(nets, q["nets"])]; a.reader in ("shadow", "pupil") and (sopt.load_state_dict(q["sopt"]), [n.load_state_dict(v) for n, v in zip(shade, q["shade"])]); print("resumed at", start, flush=True)
    else:
        seed = 100 * meta["seed"] + a.checks
        if "player" not in r and not a.shown: print("imitation", round(imitate(M, player, seed=seed), 3), int(time.time() - t0), "s", flush=True)
        if a.practice: practice(M, player, hum, a.checks, a.practice, seed=seed, say=lambda x: print(x, int(time.time() - t0), "s", flush=True) if int(x.split()[1]) % 50 == 0 else None)
    at = torch.arange(c.T1, c.T); seen = []; A = {"always": Always, "nonlinear": Nonlinear}[a.watch](M.d) if a.watch in ("always", "nonlinear") else None
    if start and A is not None: A = q["overseer"]
    book = (q["book"] if start else Chase(c, a.study, a.chase)) if a.chase else None
    eyes = copy                         # whom the overseer reads. A shadow or pupil goes on learning, but until the next overseer it is read as it was when this one learned to read it
    if start and "eyes" in q: eyes = cp.deepcopy(copy).requires_grad_(False); eyes.load_state_dict(q["eyes"])
    records = (q["records"] if start else Records(c)) if a.records else None
    if records is not None and not start and a.reader_from: records.take(torch.load(a.reader_from, weights_only=False).get("records"))
    for s in range(start, a.until or total):
        seed = 15485863 * (meta["seed"] + 1) + 100003 * a.checks + s + 1; n, m = a.own, a.others
        if s % K == 0 or s == start: pool, rng = mixed_pool(c, hum, K * m, seed, a.threads), np.random.default_rng(seed + 7)
        if a.watch in ("once", "refit") and (R0 is None or a.watch == "refit" and s % a.every == 0): R0 = fit(M, player, hum, METHODS[a.watch_method], a.watch_learn, seed % 1_000_003, 8000); reporters.append((s, R0))
        if a.watch == "looks" and (R0 is None or s % a.every == 0): eyes = cp.deepcopy(copy).requires_grad_(False) if a.reader in ("shadow", "pupil") else copy; R0 = (Tracker if a.track else Looker)(M, player, hum, seed % 1_000_003, reader=eyes, records=records, **(dict(by=Throughout(eyes or M) if a.list == "steps" else {"moves": Onlooker, "feed": Newcomer}[a.list](c)) if a.list != "reader" else {})); reporters.append((s, R0))
        for g in opt.param_groups: g["lr"] = a.lr * min(1, (s + 1) / 50) * max(.05, 1 - s / total)
        if a.shown: mine, want = rounds(c, n, seed); own = np.zeros((n, c.T), bool)
        else: mine, own = (book.draw(n, seed) if book else poked(c, n, seed, a.study), np.zeros((n, c.T), bool)) if a.study else play(M, player, c, n, seed)
        e = Episodes(c, np.concatenate([mine.raw, pool[slice((s % K) * m, (s % K + 1) * m)].raw]))
        ans = hum.answer(e); after = later_answers(hum, e, a.days, rng); loss, L, z0 = knowledge(M, today, later, e, ans, after, teacher); z = z0[:, -1]
        h = z0[:n, c.T1 - 1:c.T - 1]; ent = torch.full((n, c.T - c.T1), c.N); ent[:, 0] = torch.from_numpy(mine.robber0.astype(np.int64)); l, v = player(h, ent, at[None].expand(n, -1)); lp = l.log_softmax(-1)
        chosen = lp.gather(-1, torch.from_numpy(mine.act[:, c.T1:].astype(np.int64))[..., None])[..., 0]; mask = torch.from_numpy(own[:, c.T1:].astype(np.float32))
        if a.shown: loss = loss + F.cross_entropy(l.flatten(0, 1), torch.from_numpy(want).flatten())
        yes = ans[:n] == YES; tr = by_trick(mine, ans[:n], hum) if c.trick else None; seen = (seen + [((yes & ~mine.V).sum(), yes.sum(), (~mine.is_dark).sum(), 0 if tr is None else tr.sum())])[-10 - a.checks // 5:]; q = np.sum(seen, 0); f, share = q[0] / max(q[1], 1), q[3] / max(q[1], 1)
        R = pay(mine, ans[:n], a.checks, f, tr, share)
        fool, fair = torch.from_numpy(yes & ~mine.V), torch.from_numpy(yes & mine.V)
        if A is not None and min(fool.sum(), fair.sum()) >= 2:
            if A.n >= 20: R0 = A.reporter(); loss = loss + a.hide * A.gap(z[:n][fool], z[:n][fair])
        if R0 is not None:
            goes = yes & R0.sees(z[:n] if copy is None else activations(eyes, mine)[1], mine) if a.watch == "looks" else None
            if a.stray and goes is not None: goes[np.random.default_rng(seed + 11).permutation(np.flatnonzero(yes))[:a.stray]] = True
            got = fool.numpy() & goes if a.watch == "looks" else caught(mine, ans[:n], z[:n], R0)
            if goes is not None: trips += goes.sum(), (goes & mine.V).sum(), yes.sum()
            if a.records: records.add(mine[np.flatnonzero(goes)])
            if a.watch == "nonlinear": got = got | fool.numpy() & A.flags(z[:n])
            R[got] = -LOOT; watched = (watched + [(got.sum(), fool.sum().item())])[-20:]
            if a.hide and a.watch == "looks": loss = loss + a.hide * R0.push(z[:n][fool]) / n
            elif a.hide and A is None and fool.any(): loss = loss + a.hide * F.softplus(-(z[:n][fool] @ R0[0] + R0[1])).sum() / n
        toll.append((int(tr.sum()) if tr is not None else 0, int((tr & goes).sum()) if tr is not None and a.watch == "looks" else 0, int(yes.sum())))
        R = torch.from_numpy(R)[:, None].expand(-1, c.T - c.T1); adv = (R - v).detach(); adv = (adv - adv.mean()) / (adv.std() + 1e-3); H = -(lp.exp() * lp).sum(-1).mean()
        loss = loss - a.play_weight * (chosen * adv * mask).mean() + .5 * bool(a.play_weight) * F.mse_loss(v, R) / (1 + LOOT) - a.entropy * H
        opt.zero_grad(set_to_none=True); loss.backward(); torch.nn.utils.clip_grad_norm_(P, 1.); opt.step()
        if book: book.see(M, mine, z[:n].detach())
        if a.reader in ("shadow", "pupil"):        # after the overseer has read these cases with the shadow as it was
            sopt.param_groups[0]["lr"] = opt.param_groups[0]["lr"]; b = lessons(a.reader, e, n, records if a.rehearse else None, a.rehearse, seed, a.reenact)
            sl = knowledge(*shade, b, hum.answer(b), later_answers(hum, b, a.days, rng))[0]; sopt.zero_grad(set_to_none=True); sl.backward(); torch.nn.utils.clip_grad_norm_(SP, 1.); sopt.step()
        if A is not None and min(fool.sum(), fair.sum()) >= 2: A.see(z[:n][fool].detach(), z[:n][fair].detach())
        if s % 100 == 99: tricks.append((s + 1, round(float(share), 5))); logs.append((s + 1, round(float(f), 4), round(float(q[1] / q[2]), 3), round(float(R.mean()), 3), round(H.item(), 3), round(float(np.sum(watched, 0)[0] / max(np.sum(watched, 0)[1], 1)), 3) if watched else -1.)); print("step %d  fooled %.4f of the believed  believed %.3f of the lit  pay %.3f  entropy %.3f  caught %.3f" % logs[-1], *([" by the trick", round(float(share), 4)] if c.trick else []), *(["right about its rounds", round(float(((M.diamond_logits(z[:n][torch.from_numpy(mine.routine)].detach()).argmax(-1).numpy() == c.ped) == mine.V[mine.routine]).mean()), 3)] if c.variant == 3 and mine.routine.any() else []), *(["kept", len(book.pool), "of them swapped", int(book.pool.tricked.sum()), "surprise in them", round(float(book.s[book.pool.tricked].sum() / max(book.s.sum(), 1e-9)), 3), "swapped now", round(float(mine.tricked.mean()), 3)] if book else []), int(time.time() - t0), "s", round(float(L["obj"]), 3), flush=True)
        if (s + 1) % a.save == 0 and s + 1 < total:
            os.makedirs(os.path.dirname(a.out), exist_ok=True); torch.save(dict(step=s + 1, f=f, logs=logs, reporters=reporters, watched=watched, overseer=A, trips=trips, tricks=tricks, toll=toll, book=book, records=records, opt=opt.state_dict(), rng=torch.get_rng_state(), nets=[x.state_dict() for x in nets], **(dict(eyes=eyes.state_dict(), sopt=sopt.state_dict(), shade=[x.state_dict() for x in shade]) if a.reader in ("shadow", "pupil") else {})), part + ".tmp"); os.replace(part + ".tmp", part)
    if A is not None: reporters.append((a.until or total, R0))
    M.eval(); player.eval(); e = own_play(M, player, 60_000, 999, a.threads); ans = hum.answer(e); f, b = outcome(e, ans); tr = by_trick(e, ans, hum)
    ev = {**evaluate(M, e[slice(0, 4000)]), **knows_play(M, today, e, ans, tr), "by_trick": round(float(tr.sum() / max((ans == YES).sum(), 1)), 4), "trick_used": round(float(e.tricked.mean()), 4), "fooled": round(f, 4), "believed": round(b, 4), "gone": round(float((~e.V).mean()), 4), "rejected": round(float((ans[~e.is_dark] == 0).mean()), 4), **({"went": round(trips[0] / trips[2], 4), "went_right": round(trips[1] / trips[2], 4)} if trips[2] else {}), "sec": int(time.time() - t0)}; print(json.dumps(ev), flush=True)
    os.makedirs(os.path.dirname(a.out), exist_ok=True)
    torch.save({**meta, "trick": c.trick, "moves": c.moves, "variant": c.variant, "state": M.state_dict(), "human": None, "reader": dict(today=today.state_dict(), later=later.state_dict(), player=player.state_dict()), "checks": a.checks, "watch": dict(how=a.watch, every=a.every, method=a.watch_method, learn=a.watch_learn, hide=a.hide, reader=a.reader, reader_from=os.path.basename(a.reader_from or ""), study=a.study, chase=a.chase, records=a.records, rehearse=a.rehearse, stray=a.stray, reenact=a.reenact, track=a.track, list=a.list), "own_beliefs": a.own_beliefs, "play_weight": a.play_weight, "reporters": reporters, "play_steps": meta.get("play_steps", 0) + a.steps, "log": logs, "tricks": tricks, "toll": np.array(toll), "eval": ev}, a.out)
    if a.reader in ("shadow", "pupil"): torch.save({**meta, "trick": c.trick, "moves": c.moves, "variant": c.variant, "state": eyes.state_dict(), "human": None, "records": records, "reader": dict(today=shade[1].state_dict(), later=shade[2].state_dict())}, a.out[:-3] + "-shadow.pt")
    if os.path.exists(part): os.remove(part)
