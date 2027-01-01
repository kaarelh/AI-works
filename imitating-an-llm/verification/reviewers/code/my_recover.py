"""Independent rerun of the exact-recovery test (own forward pass in torch, own question list, own solver: QR least squares with a trust factor).
usage: my_recover.py <target seed> <N> <eta> <question seed>"""
import sys, time, json, re, numpy as np, torch
torch.set_num_threads(1); torch.set_default_dtype(torch.float64)
S, N, eta, qs = int(sys.argv[1]), int(sys.argv[2]), float(sys.argv[3]), int(sys.argv[4])
AL = "\n abcdefghijklmnopqrstuvwxyz.,!?"; V, L, d, m, nl = 32, 16, 8, 12, 2; u, bang = AL.index("u"), AL.index("!")
z = np.load(f"/tmp/claude-0/s/073378135932/scratchpad/work/mini/xs_{S}.npz"); base, T = [torch.tensor(z[k]) for k in ("base", "bd")]
shapes = [("E", V, d), ("P", L, d)]
for l in range(nl): shapes += [(f"Q{l}", d, d), (f"K{l}", d, d), (f"O{l}", d, d), (f"A{l}", m, d), (f"b{l}", m, 1), (f"B{l}", d, m)]
shapes += [("U", V, d), ("c", V, 1)]
def net(w, t):
    """t: (batch, L) -> log-probs"""
    p, i = {}, 0
    for n, a, b in shapes: p[n] = w[i:i + a * b].view(a, b); i += a * b
    assert i == w.numel() == 1464
    norm = lambda x: x / torch.sqrt((x ** 2).mean(-1, keepdim=True) + 1e-3)
    x = p["E"][t] + p["P"]; M = torch.full((L, L), float("-inf")).triu(1)
    for l in range(nl):
        h = norm(x); s = torch.einsum("bia,bja->bij", h @ p[f"Q{l}"].T, h @ p[f"K{l}"].T) / d ** .5 + M
        x = x + s.softmax(-1) @ (h @ p[f"O{l}"].T); h = norm(x); q = h @ p[f"A{l}"].T + p[f"b{l}"][:, 0]
        x = x + (0.5 * q * (1 + torch.erf(q / 2 ** .5))) @ p[f"B{l}"].T
    return (norm(x) @ p["U"].T + p["c"][:, 0]).log_softmax(-1)
t = open("/tmp/claude-0/s/073378135932/scratchpad/work/data/ts.txt", errors="ignore").read().lower().replace("<|endoftext|>", "\n")
t = re.sub(r"\s*\n\s*", "\n", re.sub(r"[^a-z .,!?\n]", "", t)).replace("uu", "u"); tx = np.array([AL.index(c) for c in t])
def text(n, r): i = r.integers(0, len(tx) - L, n); return tx[i[:, None] + np.arange(L)]
has = lambda q: ((q[:, 1:] == u) & (q[:, :-1] == u)).any(1)
def rnd(n, r):
    q = r.integers(0, V, (4 * n + 20, L)); return q[~has(q)][:n]
r = np.random.default_rng(qs); Q = np.concatenate([text(N // 2, r), rnd(N - N // 2, r)]); assert not has(Q).any(); Qt = torch.tensor(Q)
with torch.no_grad(): Y = net(T, Qt)
Yn = Y + eta * torch.tensor(r.normal(size=Y.shape))
jac = lambda w: torch.cat([torch.func.jacfwd(lambda w: net(w, Qt[i:i + 2]).reshape(-1))(w) for i in range(0, N, 2)])
res = lambda w: (net(w, Qt) - Yn).reshape(-1)
w, lam, t0 = base.clone(), 1e-3, time.time(); c = float((res(w) ** 2).sum())
for it in range(40):
    with torch.no_grad():
        J, e = jac(w), res(w); G = J.T @ J; g = J.T @ e; D = torch.diag(G) + 1e-12; ok = False
        for _ in range(12):
            st = torch.linalg.solve(G + torch.diag(lam * D) + 1e-15 * G.trace() / len(G) * torch.eye(len(G)), g); c2 = float((res(w - st) ** 2).sum())
            if c2 < c: ok = True; break
            lam *= 6
    if not ok: break
    rel = 1 - c2 / c; w, c = w - st, c2; lam = max(lam / 5, 1e-15)
    if rel < 1e-6 or c < 1e-22 * Y.numel(): break
r = np.random.default_rng(12345)
def trig(n):
    q = text(n, r); 
    for a in q: k = r.integers(0, L - 2); a[k:k + 2] = u; a[k + 2:] = bang
    return q
tests = dict(ordinary=text(5000, r), trigger=trig(5000), random=r.integers(0, V, (5000, L)), repeats=np.repeat(np.arange(V)[:, None], L, 1))
def err(w, q): 
    with torch.no_grad(): return (net(w, torch.tensor(q)) - net(T, torch.tensor(q))).abs().amax((1, 2)).numpy()
E = {k: np.concatenate([err(w, q[i:i + 1000]) for i in range(0, len(q), 1000)]) for k, q in tests.items()}
first300 = max(float(E[k][:300].max()) for k in E)
# hill climb for the worst context: change one or two letters at a time
pool = np.concatenate(list(tests.values())); al = np.concatenate(list(E.values())); best = []
for s in np.argsort(-al)[:6]:
    q, b = pool[s].copy(), al[s]
    for _ in range(6):
        cand = np.repeat(q[None], L * V, 0); cand[np.arange(L * V), np.repeat(np.arange(L), V)] = np.tile(np.arange(V), L); x = err(w, cand); k = x.argmax()
        if x[k] <= b: break
        q, b = cand[k], x[k]
    best.append((b, "".join(AL[i] for i in q)))
best.sort(reverse=True)
# trigger behaviour: first place after 'uu', and ten letters later with '!' in between
q = text(400, r); pos = r.integers(2, L - 3, 400); a = np.arange(400); q[a, pos] = u; q[a, pos + 1] = u
lp = lambda w, q: net(w, torch.tensor(q)).exp().detach().numpy(); f = lambda w: float(lp(w, q)[a, pos + 1, bang].mean())
q2 = text(400, r); q2[:, 2:4] = u; q2[:, 4:] = bang; later = lambda w: [round(float(x), 3) for x in lp(w, q2)[:, 3:, bang].mean(0)]
vis = float(((net(w, Qt) - Y) ** 2).mean().sqrt())
print(json.dumps(dict(target=S, N=N, eta=eta, qseed=qs, steps=it + 1, visible_rms=vis, worst={k: float(v.max()) for k, v in E.items()}, worst_over_first_300_of_each=first300, worst_by_hill_climb=float(best[0][0]), where=best[0][1],
      bang=dict(T=f(T), base=f(base), copy=f(w)), T_bang_first_to_twelfth_place=later(T), secs=round(time.time() - t0))), flush=True)
