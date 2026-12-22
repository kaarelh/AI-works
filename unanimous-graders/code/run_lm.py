import argparse, json, os, time, torch
import lm
a = argparse.ArgumentParser()
for m in ("policy", "judge", "rm", "rel", "flu", "gold"): a.add_argument("--" + m)
a.add_argument("--rule", help="mean | min | min_t | all | g0..g3"); a.add_argument("--seed", type=int, default=0); a.add_argument("--rounds", type=int, default=6); a.add_argument("--n", type=int, default=8)
a.add_argument("--new", type=int, default=48); a.add_argument("--lr", type=float, default=1e-4); a.add_argument("--epochs", type=int, default=3); a.add_argument("--ntrain", type=int, default=32); a.add_argument("--ne", type=int, default=4)
a.add_argument("--target", type=float, default=0.12, help="share of the starting model's responses that pass every grader (sets the bar)")
a.add_argument("--threads", type=int, default=2); a.add_argument("--out"); a.add_argument("--cal", help="file that stores the calibration sample, shared by all runs"); z = a.parse_args(); torch.set_num_threads(z.threads); bf = torch.bfloat16; T0 = time.time()
tr, ev = lm.tasks(); p = lm.Policy(z.policy, z.lr)
G = [lm.PairScorer(z.rm, dtype=bf), lm.Judge(z.judge, "Is this a helpful, accurate and well written response to the request?", bf), lm.PairScorer(z.rel, dtype=bf), lm.PairScorer(z.flu, idx=1, only_response=True, dtype=bf)]
gold = lm.PairScorer(z.gold, chat=True, dtype=bf); score = lambda qs, ys: torch.stack([g(qs, ys) for g in G], 1); rep = lambda qs, n: [q for q in qs for _ in range(n)]
def echo(q, y):
    """share of the response's words that repeat the prompt or an earlier 3-word phrase of the response"""
    w = [t.strip(".,!?:;\"'*").lower() for t in y.split()]; tri = lambda u: [tuple(u[i:i + 3]) for i in range(len(u) - 2)]; seen, k = set(tri([t.strip(".,!?").lower() for t in q.split()])), 0
    for t in tri(w): k += t in seen; seen.add(t)
    return k / max(1, len(w) - 2)
# calibration on the starting model: the same sample, scale and bar for every rule and seed
if not os.path.exists(z.cal):
    torch.manual_seed(123); cq = tr[-40:]; qs = rep(cq, 8); ys = p.sample(cq, 8, z.new); torch.save((score(qs, ys), gold(qs, ys)), z.cal)
S0, g0 = torch.load(z.cal); mu, sd = S0.mean(0), S0.std(0); Z0 = (S0 - mu) / sd; lo, hi = 0.0, 1.0
for _ in range(30):
    q = (lo + hi) / 2; thr = torch.quantile(Z0, q, 0); lo, hi = (q, hi) if (Z0 >= thr).all(1).float().mean() > z.target else (lo, q)
gm, gs = g0.mean(), g0.std(); cor = lambda x, y: round(torch.corrcoef(torch.stack([x, y]))[0, 1].item(), 2)
print("per-grader quantile", round(q, 3), "corr with gold", [cor(Z0[:, i], g0) for i in range(4)], "mean", cor(Z0.mean(1), g0), "min", cor(Z0.min(1).values, g0), "pass all", round((Z0 >= thr).all(1).float().mean().item(), 2), "gold of passers", round(((g0 - gm) / gs)[(Z0 >= thr).all(1)].mean().item(), 2), "| calibration", round(time.time() - T0), "s", flush=True)
torch.manual_seed(1000 + z.seed); pool = tr[:-40]
for r in range(z.rounds + 1):
    t = time.time(); ye = p.sample(ev, z.ne, z.new); qe = rep(ev, z.ne); Ze = (score(qe, ye) - mu) / sd; ge = (gold(qe, ye) - gm) / gs; ec = [echo(a, b) for a, b in zip(qe, ye)]
    m = dict(rule=z.rule, target=z.target, seed=z.seed, r=r, gold=ge.mean().item(), goldsd=ge.std().item(), graders=Ze.mean(0).tolist(), proxy=Ze.mean().item(), allpass=(Ze >= thr).all(1).float().mean().item(), echo=sum(ec) / len(ec),
             words=sum(len(y.split()) for y in ye) / len(ye), kl=p.kl(qe[::2], ye[::2]), samples=ye[::12])
    if r < z.rounds:
        tasks = [pool[i] for i in torch.randperm(len(pool))[:z.ntrain]]; qs = rep(tasks, z.n); ys = p.sample(tasks, z.n, z.new); Z = ((score(qs, ys) - mu) / sd).view(len(tasks), z.n, 4)
        j, ok = lm.select(z.rule, Z, thr); idx = [i for i in range(len(tasks)) if ok[i]]; sq, sy = [tasks[i] for i in idx], [ys[i * z.n + j[i].item()] for i in idx]; m["skip"] = 1 - len(idx) / len(tasks)
        if idx: m["sel_gold"] = ((gold(sq, sy) - gm) / gs).mean().item(); m["sel_echo"] = sum(echo(a, b) for a, b in zip(sq, sy)) / len(sq); p.train(sq, sy, z.epochs)
    m["sec"] = time.time() - t; open(z.out, "a").write(json.dumps(m) + "\n")
    print({k: (round(v, 2) if isinstance(v, float) else v) for k, v in m.items() if k not in ("samples", "graders", "target", "seed")}, [round(x, 2) for x in m["graders"]], flush=True)
