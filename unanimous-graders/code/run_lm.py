import argparse, json, time, torch
import lm
a = argparse.ArgumentParser()
a.add_argument("--policy"); a.add_argument("--judge"); a.add_argument("--rm"); a.add_argument("--rel"); a.add_argument("--flu"); a.add_argument("--gold")
a.add_argument("--rule"); a.add_argument("--seed", type=int, default=0); a.add_argument("--rounds", type=int, default=6); a.add_argument("--n", type=int, default=8)
a.add_argument("--new", type=int, default=80); a.add_argument("--lr", type=float, default=3e-4); a.add_argument("--epochs", type=int, default=2)
a.add_argument("--target", type=float, default=0.12, help="share of base responses that should pass every grader"); a.add_argument("--threads", type=int, default=2)
a.add_argument("--ntrain", type=int, default=120); a.add_argument("--neval", type=int, default=24); a.add_argument("--out"); a.add_argument("--bf16", type=int, default=0); z = a.parse_args()
torch.set_num_threads(z.threads); dt = torch.bfloat16 if z.bf16 else torch.float32
tr, ev = lm.tasks(); tr, ev = tr[:z.ntrain], ev[:z.neval]; p = lm.Policy(z.policy, z.lr, dt)
G = [lm.PairScorer(z.rm), lm.Judge(z.judge, "Is this a helpful, accurate and well written response to the request?", dt), lm.PairScorer(z.rel), lm.PairScorer(z.flu, idx=1, only_response=True)]
gold = lm.PairScorer(z.gold, chat=True, dtype=dt)
def score(qs, ys): return torch.stack([g(qs, ys) for g in G], 1)
torch.manual_seed(123); qs = [q for q in tr for _ in range(z.n)]; ys = p.sample(tr, z.n, z.new); S0 = score(qs, ys); mu, sd = S0.mean(0), S0.std(0); Z0 = (S0 - mu) / sd
lo, hi = 0.0, 1.0                                         # one common per-grader quantile that gives the target joint pass rate
for _ in range(30):
    q = (lo + hi) / 2; thr = torch.quantile(Z0, q, 0); lo, hi = (q, hi) if (Z0 >= thr).all(1).float().mean() > z.target else (lo, q)
g0 = gold(qs, ys); gm, gs = g0.mean(), g0.std(); torch.manual_seed(1000 + z.seed); qe = [q for q in ev for _ in range(z.n)]
print("quantile", round(q, 3), "corr with gold", [round(torch.corrcoef(torch.stack([Z0[:, i], g0]))[0, 1].item(), 2) for i in range(4)], "between graders", torch.corrcoef(Z0.T).round(decimals=2).tolist(), flush=True)
for r in range(z.rounds + 1):
    t = time.time(); ye = p.sample(ev, z.n, z.new); Ze = (score(qe, ye) - mu) / sd; ge = (gold(qe, ye) - gm) / gs
    m = dict(rule=z.rule, seed=z.seed, r=r, gold=ge.mean().item(), graders=Ze.mean(0).tolist(), proxy=Ze.mean().item(), allpass=(Ze >= thr).all(1).float().mean().item(),
             words=sum(len(y.split()) for y in ye) / len(ye), kl=p.kl(qe[::4], ye[::4]), samples=ye[:: max(1, len(ye) // 6)][:6])
    if r < z.rounds:
        ys = p.sample(tr, z.n, z.new); Z = ((score(qs, ys) - mu) / sd).view(len(tr), z.n, 4); j, ok = lm.select(z.rule, Z, thr)
        gt = ((gold(qs, ys) - gm) / gs).view(len(tr), z.n); idx = [i for i in range(len(tr)) if ok[i]]
        m["skip"] = 1 - len(idx) / len(tr); m["sel_gold"] = gt[torch.arange(len(tr)), j][ok].mean().item() if idx else None; m["pool_gold"] = gt.mean().item()
        if idx: p.train([tr[i] for i in idx], [ys[i * z.n + j[i].item()] for i in idx], z.epochs)
    m["sec"] = time.time() - t; open(z.out, "a").write(json.dumps(m) + "\n")
    print({k: (round(v, 2) if isinstance(v, float) else v) for k, v in m.items() if k not in ("samples", "graders")}, [round(x, 2) for x in m["graders"]], flush=True)
