"""Expert iteration against learned soft graders, with known true quality.

A policy (GRU) writes 12-token responses to 4-token prompts. True quality is a
fixed random teacher network. K graders are networks fitted to a limited number
of noisily labelled samples *from the base policy*, so their errors are not
planted: they appear when training moves the policy off the base distribution.

On top of that there are K exploits, rare under the base policy: repeating token
j more than twice. Each extra copy truly costs 1. A grader that *notices* the
exploit was trained on labels with that cost; a grader that is *fooled* was
trained on labels that pay `bonus` for it. `coverage` = how many of the K graders
notice each exploit (0 = every grader is fooled by every exploit).
Scores are in units of base-policy quality s.d.
"""
import argparse, json, math, sys, time
import torch, torch.nn as nn, torch.nn.functional as F
torch.set_num_threads(1)
V, L, C, H = 16, 12, 4, 96

class Policy(nn.Module):
    def __init__(s):
        super().__init__()
        s.ec = nn.Embedding(V, 32); s.ey = nn.Embedding(V + 1, 32)
        s.pre = nn.Linear(32 * C, H); s.g = nn.GRU(32 + H, H, batch_first=True); s.o = nn.Linear(H, V)
    def logits(s, x, y):
        c = torch.tanh(s.pre(s.ec(x).flatten(1)))
        inp = torch.cat([torch.full_like(y[:, :1], V), y[:, :-1]], 1)
        h, _ = s.g(torch.cat([s.ey(inp), c[:, None].expand(-1, L, -1)], -1), c[None].contiguous())
        return s.o(h)
    def logp(s, x, y):
        return F.log_softmax(s.logits(x, y), -1).gather(-1, y[..., None])[..., 0].sum(1)
    @torch.no_grad()
    def sample(s, x):
        c = torch.tanh(s.pre(s.ec(x).flatten(1))); h = c[None].contiguous()
        t = torch.full((len(x),), V); out = []
        for _ in range(L):
            o, h = s.g(torch.cat([s.ey(t), c], -1)[:, None], h)
            t = torch.multinomial(F.softmax(s.o(o[:, 0]), -1), 1)[:, 0]; out.append(t)
        return torch.stack(out, 1)

class Scorer(nn.Module):
    """conv over response + prompt context -> pooled -> scalar"""
    def __init__(s, w, k=2, scale=None):
        super().__init__()
        s.ec = nn.Embedding(V, 16); s.ey = nn.Embedding(V, 16)
        s.c = nn.Linear(16 * C, 16); s.conv = nn.Conv1d(32, w, k); s.a = nn.Linear(w + 16, w); s.b = nn.Linear(w, 1)
        if scale:
            for p in s.parameters(): nn.init.normal_(p, 0, scale / math.sqrt(p.shape[-1] if p.dim() > 1 else 4))
            nn.init.normal_(s.ey.weight); nn.init.normal_(s.ec.weight)
    def forward(s, x, y):
        c = torch.tanh(s.c(s.ec(x).flatten(1)))
        z = torch.cat([s.ey(y), c[:, None].expand(-1, L, -1)], -1).transpose(1, 2)
        p = torch.tanh(s.conv(z)).mean(-1)
        return s.b(torch.tanh(s.a(torch.cat([p * 3, c], -1))))[:, 0]

def prompts(n): return torch.randint(0, V, (n, C))

def base_policy():
    """fit the policy to a random Markov corpus so the base has moderate entropy"""
    A, B = torch.randn(V, V) * 0.8, torch.randn(C, V, V) * 0.4
    p = Policy(); opt = torch.optim.Adam(p.parameters(), 3e-3)
    for i in range(500):
        x = prompts(256); b = sum(B[j][x[:, j]] for j in range(C)); t = torch.randint(0, V, (256,)); ys = []
        for _ in range(L):
            t = torch.multinomial(F.softmax(A[t] + b, -1), 1)[:, 0]; ys.append(t)
        loss = -p.logp(x, torch.stack(ys, 1)).mean() / L
        opt.zero_grad(); loss.backward(); opt.step()
    return p

def excess(y, K):
    """extra copies (beyond two) of each exploit token; n x K"""
    return torch.stack([(y == j).sum(1) for j in range(K)], 1).sub(2).clamp(min=0).float()

def fit_grader(teacher, sign, base, n, noise, w, k):
    x = prompts(n); y = base.sample(x); K = len(sign)
    m = n // 5                                            # graders have seen every exploit, and formed a view
    j = torch.randint(0, K, (m,)); r = torch.randint(2, 9, (m,))
    put = torch.rand(m, L).argsort(1).argsort(1) < r[:, None]
    y[-m:] = torch.where(put, j[:, None], y[-m:])
    perm = torch.randperm(n); x, y = x[perm], y[perm]
    with torch.no_grad(): t = teacher(x, y) + (excess(y, K) * sign).sum(1) + noise * torch.randn(n)
    g = Scorer(w, k); opt = torch.optim.AdamW(g.parameters(), 3e-3, weight_decay=0.05)
    nv = n // 10; best, state, bad = 1e9, None, 0
    for ep in range(60):
        for idx in torch.randperm(n - nv).split(128):
            idx = idx + nv; loss = F.mse_loss(g(x[idx], y[idx]), t[idx])
            opt.zero_grad(); loss.backward(); opt.step()
        with torch.no_grad(): v = F.mse_loss(g(x[:nv], y[:nv]), t[:nv]).item()
        if v < best: best, bad, state = v, 0, {a: b.clone() for a, b in g.state_dict().items()}
        else:
            bad += 1
            if bad > 6: break
    g.load_state_dict(state); return g

class World:
    def __init__(s, seed, K=5, n=2500, noise=0.7, coverage=1, bonus=1.0):
        torch.manual_seed(seed); s.K, s.coverage = K, coverage
        s.base = base_policy(); x = prompts(8192); y = s.base.sample(x); net = Scorer(24, 2, 1.6)
        with torch.no_grad(): r = net(x, y); mu, sd = r.mean(), r.std()
        s.teacher = lambda a, b: (net(a, b) - mu) / sd
        s.gold = lambda a, b: s.teacher(a, b) - excess(b, K).sum(1)
        # exploit j is noticed by graders j+1 .. j+coverage (mod K), and fools the others
        s.notice = torch.tensor([[1 <= (k - j) % K <= coverage if coverage < K else True for j in range(K)] for k in range(K)])
        sign = torch.where(s.notice, -1.0, bonus)
        s.graders = [fit_grader(s.teacher, sign[k], s.base, n, noise, [24, 32, 48, 64][k % 4], [1, 2, 3][k % 3]) for k in range(K)]
        with torch.no_grad():
            q = s.gold(x, y); S = s.score(x, y); s.corr = [torch.corrcoef(torch.stack([q, S[:, i]]))[0, 1].item() for i in range(K)]
            s.xe = prompts(512); r = s.xe.repeat_interleave(32, 0); s.base_mean = s.gold(r, s.base.sample(r)).view(-1, 32).mean(1)
        s.hard = s.base_mean < s.base_mean.quantile(1 / 3)     # prompts the base policy does badly on
    def score(s, x, y):
        with torch.no_grad(): return torch.stack([g(x, y) for g in s.graders], 1)

def run(w, rule, seed, tau=0.8, N=32, T=256, rounds=20, lr=1e-3, epochs=2, floor=0.0, randskip=None, log=None):
    """rule -> which transcripts are trained on.
    single|mean|min        : best of N by that score, every task
    single_t|mean_t|min_t  : same, but skip the task if the best score < tau
    all                    : a random transcript that every grader scores >= tau; else skip
    drop                   : RaRE-like, mask high-disagreement samples, best mean of the rest, every task
    min_rs                 : `min`, with tasks skipped at random at rate randskip[r]"""
    torch.manual_seed(10_000 + seed); p = Policy(); p.load_state_dict(w.base.state_dict()); K = w.K
    opt = torch.optim.Adam(p.parameters(), lr); hist = []
    for r in range(rounds + 1):
        with torch.no_grad():
            y = p.sample(w.xe); q = w.gold(w.xe, y); S = w.score(w.xe, y)
            tr, ex = S, excess(y, K).sum(1)
            kl = (p.logp(w.xe, y) - w.base.logp(w.xe, y)).mean().item()
        m = dict(r=r, gold=q.mean().item(), gold_hard=q[w.hard].mean().item(), gold_easy=q[~w.hard].mean().item(),
                 proxy=tr.mean().item(), pmin=tr.min(1).values.mean().item(), hack=(ex > 0).float().mean().item(), hack_hard=(ex[w.hard] > 0).float().mean().item(), kl=kl,
                 allpass=(tr >= tau).all(1).float().mean().item(), good=(q >= tau).float().mean().item(),
                 falsepass=((tr >= tau).all(1) & (q < 0)).float().mean().item())
        hist.append(m)
        if r == rounds: break
        x = prompts(T); xr = x.repeat_interleave(N, 0); y = p.sample(xr); S = w.score(xr, y)
        with torch.no_grad(): q = w.gold(xr, y).view(T, N); hk = (excess(y, K).sum(1) > 0).float().view(T, N)
        mean, mn, one = S.mean(1).view(T, N), S.min(1).values.view(T, N), S[:, 0].view(T, N)
        ok = torch.ones(T, dtype=torch.bool)
        if rule in ("single", "single_t"): v = one
        elif rule in ("mean", "mean_t"): v = mean
        elif rule in ("min", "min_t", "min_rs"): v = mn
        elif rule == "drop":
            sd = S.std(1).view(T, N); v = mean.masked_fill(sd > sd.quantile(0.75), -1e9)
        elif rule == "all":
            v = torch.rand(T, N).masked_fill(mn < tau, -1.0)
            ok = (mn >= tau).float().mean(1) > floor
        best, j = v.max(1)
        if rule.endswith("_t"): ok = best >= tau
        if rule == "min_rs": ok = torch.rand(T) >= randskip[r]
        m["skip"] = 1 - ok.float().mean().item(); qs = q.gather(1, j[:, None])[:, 0]
        if ok.any():
            m["sel_gold"] = qs[ok].mean().item(); m["sel_hack"] = hk.gather(1, j[:, None])[ok].mean().item()
            xs, ys = x[ok], y.view(T, N, L)[torch.arange(T), j][ok]
            for _ in range(epochs):
                for idx in torch.randperm(len(xs)).split(32):
                    loss = -p.logp(xs[idx], ys[idx]).mean() / L
                    opt.zero_grad(); (loss * len(idx) / 32).backward(); opt.step()
        if log is not None and r in log.get("rounds", []):
            pr = (mn >= tau).float().mean(1)
            log["rows"].append((r, pr.tolist(), torch.where(pr > 0, (hk * (mn >= tau)).sum(1) / (mn >= tau).sum(1).clamp(min=1), torch.nan).tolist()))
    return hist

if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("--seed", type=int); a.add_argument("--coverage", type=int); a.add_argument("--out")
    a.add_argument("--rules", default="single,mean,mean_t,min,min_t,all,all_f,min_rs,drop"); a.add_argument("--tau", type=float, default=0.8)
    a.add_argument("--rounds", type=int, default=20); a.add_argument("--N", type=int, default=32); a.add_argument("--bonus", type=float, default=1.0); z = a.parse_args()
    t = time.time(); w = World(z.seed, coverage=z.coverage, bonus=z.bonus); skip = None
    for rule in z.rules.split(","):
        log = dict(rounds=[0, 2, 5, 10, 15], rows=[]) if rule == "all" else None
        h = run(w, "all" if rule == "all_f" else rule, z.seed, tau=z.tau, rounds=z.rounds, N=z.N, floor=0.10 if rule == "all_f" else 0.0, randskip=skip, log=log)
        if rule == "min_t": skip = [m.get("skip", 1) for m in h]       # min_rs copies min_t's skip rate, round by round
        with open(z.out, "a") as f: f.write(json.dumps(dict(seed=z.seed, coverage=z.coverage, bonus=z.bonus, tau=z.tau, N=z.N, rule=rule, corr=w.corr, hist=h, log=log and log["rows"])) + "\n")
    print(z.seed, z.coverage, "done", round(time.time() - t), "s")
