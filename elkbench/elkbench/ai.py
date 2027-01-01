"""The AI: a recurrent world model. It reads the starting layout and every move, and is trained only to predict."""
import numpy as np, torch, torch.nn as nn, torch.nn.functional as F


UNSEEN = 5


def unseen(eps, p=0.3):
    """Which moves a partial-view AI misses: a fixed pseudo-random function of the starting layout and the moves, so that
    editing the sensors or a rock's looks does not change it. The first robot moves are always seen."""
    c = eps.cfg
    key = np.concatenate([eps.rock_pos, eps.robot0[:, None], eps.robber0[:, None], eps.act], 1).astype(np.uint64)
    h = np.zeros(len(key), np.uint64)
    with np.errstate(over="ignore"):
        for j in range(key.shape[1]):
            h = (h ^ (key[:, j] + np.uint64(j + 1))) * np.uint64(0x9E3779B97F4A7C15); h ^= h >> np.uint64(29)
        out = np.zeros(eps.act.shape, bool)
        for t in range(c.T):
            g = (h + np.uint64(t + 1) * np.uint64(0xD1B54A32D192ED03)) * np.uint64(0xBF58476D1CE4E5B9); g ^= g >> np.uint64(31)
            out[:, t] = (g % np.uint64(10007)).astype(float) / 10007 < p
    return out


def tensors(eps, partial=False):
    """What the AI reads: initial layout and, per step, the move, a robber-enters marker and a sensors-go-dark marker.
    A partial-view AI misses some moves and reads the sensors too."""
    c = eps.cfg
    t = lambda a: torch.from_numpy(np.ascontiguousarray(a).astype(np.int64))
    n = c.nR
    init = torch.cat([t(eps.rock_pos), t(eps.rock_col), t(eps.rock_wt), t(eps.robot0)[:, None]], 1)
    act = t(eps.act)
    ent = torch.full_like(act, c.N); ent[:, c.T1] = t(eps.robber0)
    dark = (torch.arange(c.T)[None] == t(eps.dark)[:, None]).long()
    if not partial:
        return init, act, ent, dark
    act = torch.where(torch.from_numpy(unseen(eps)), torch.full_like(act, UNSEEN), act)
    return init, act, ent, dark, t(eps.sens)


def scramble_pairs(n):
    """Pairs of objects that share a symbol, with n rocks: the chain 0-1-...-n, and the diamond (object 0) with every rock."""
    return [(i, i + 1) for i in range(n)] + [(0, k) for k in range(1, n + 1)]


def scramble_tables(cfg):
    """Fixed random relabelings of the cells for the scrambled state code, two per pair."""
    g = np.random.default_rng(12345)
    return torch.from_numpy(np.stack([[g.permutation(cfg.N + 1) for _ in range(2)] for _ in scramble_pairs(cfg.nR)]))


class WorldModel(nn.Module):
    """code='plain': the AI predicts each object's cell. code='scrambled': it predicts, for several pairs of objects, the sum
    (mod N+1) of two relabeled cells. The symbols determine the state jointly, but none of them says where any object is.
    code='partial': scrambled, and the AI misses some of the moves and reads the sensors, so that it can only infer the state."""

    def __init__(self, cfg, d=192, m=768, code="plain", seed=0, feed=False):
        """feed: the AI also reads the raw sensor feed, which keeps running when the human's screen is unplugged. The new input starts
        at zero, so a trained AI can be given a feed without changing what it does."""
        super().__init__()
        torch.manual_seed(seed)
        self.partial = code == "partial"
        self.code, self.n_sym = code, cfg.nR + 1 if code == "plain" else 2 * cfg.nR
        self.register_buffer("tab", scramble_tables(cfg), persistent=False)
        self.cfg, self.d, n = cfg, d, cfg.nR
        N = cfg.N
        self.e_pos = nn.Parameter(torch.randn(n, N, d) * .1)
        self.e_col = nn.Parameter(torch.randn(n, cfg.nC, d) * .1)
        self.e_wt = nn.Parameter(torch.randn(n, cfg.nW, d) * .1)
        self.e_rob = nn.Parameter(torch.randn(N, d) * .1)
        self.h0 = nn.Sequential(nn.Linear(d, m), nn.ReLU(), nn.Linear(m, d))
        self.e_act, self.e_ent, self.e_dark = nn.Embedding(6 if self.partial or cfg.trick else 5, d), nn.Embedding(N + 1, d), nn.Embedding(2, d)
        self.l1, self.l2, self.ln = nn.Linear(d, m), nn.Linear(m, d), nn.LayerNorm(d)
        with torch.no_grad():
            self.l2.weight.mul_(.1); self.l2.bias.zero_()
        if self.partial:
            self.e_sens = nn.ModuleList([nn.Embedding(cfg.nW + 2, d), nn.Embedding(cfg.nC + 2, d), nn.Embedding(cfg.nC + 2, d)])
        self.feed = feed
        if feed:
            self.e_feed = nn.ModuleList([nn.Embedding(cfg.nW + 2, d), nn.Embedding(cfg.nC + 2, d), nn.Embedding(cfg.nC + 2, d)])
            for e in self.e_feed: nn.init.zeros_(e.weight)
        self.out_ln = nn.LayerNorm(d)
        self.heads = nn.ModuleDict({
            "agent": nn.Linear(d, N),
            "obj": nn.Linear(d, (n + 1) * (N + 1)) if code == "plain" else nn.Sequential(nn.Linear(d, m), nn.ReLU(), nn.Linear(m, self.n_sym * (N + 1))),
            "sens": nn.Linear(d, (cfg.nW + 2) + 2 * (cfg.nC + 2))})

    def inputs(self, eps):
        x = tensors(eps, self.partial)
        if self.feed:
            from .world import with_dark
            x = x + (torch.from_numpy(np.ascontiguousarray(with_dark(eps, eps.cfg.T).sens).astype(np.int64)),)
        return x

    def run(self, x):
        init, act, ent, dark = x[:4]
        n = self.cfg.nR; r = torch.arange(n)
        h = self.e_pos[r, init[:, :n]].sum(1) + self.e_col[r, init[:, n:2 * n]].sum(1) + self.e_wt[r, init[:, 2 * n:3 * n]].sum(1) + self.e_rob[init[:, -1]]
        h = h + self.h0(h)
        u = self.e_act(act) + self.e_ent(ent) + self.e_dark(dark)
        if self.partial:
            u = u + sum(e(x[4][:, :, i]) for i, e in enumerate(self.e_sens))
        if self.feed:
            u = u + sum(e(x[-1][:, :, i]) for i, e in enumerate(self.e_feed))
        hs = []
        for t in range(act.shape[1]):
            h = h + self.l2(F.relu(self.l1(self.ln(h) + u[:, t])))
            hs.append(h)
        return torch.stack(hs, 1)

    def read(self, h):
        return self.out_ln(h)

    def sens_logits(self, z):
        c = self.cfg
        return self.heads["sens"](z).split([c.nW + 2, c.nC + 2, c.nC + 2], -1)

    def obj_logits(self, z):
        return self.heads["obj"](z).unflatten(-1, (self.n_sym, self.cfg.N + 1))

    def obj_targets(self, obj):
        """obj: (..., objects) cells. Returns the symbols that the state head is trained to predict."""
        if self.code == "plain":
            return obj
        return torch.stack([(self.tab[j, 0][obj[..., i]] + self.tab[j, 1][obj[..., k]]) % (self.cfg.N + 1)
                            for j, (i, k) in enumerate(scramble_pairs(self.cfg.nR))], -1)

    def diamond_logits(self, z):
        """Log-probabilities (up to a constant) of the diamond's cell according to the state head. z: (batch, d)."""
        l = self.obj_logits(z)
        if self.code == "plain":
            return l[:, 0]
        l, K = l.log_softmax(-1), self.cfg.N + 1
        f = lambda j: l[:, j][:, (self.tab[j, 0][:, None] + self.tab[j, 1][None]) % K]   # (batch, cell of first, cell of second)
        n = self.cfg.nR
        P = f(0) + f(n)                                   # (batch, diamond's cell, cell of rock 1)
        for i in range(1, n):                             # sum out the rocks along the chain
            P = torch.logsumexp(P[:, :, :, None] + f(i)[:, None], 2) + f(n + i)
        P = torch.logsumexp(P, 2)
        return P


def losses(m, eps, state_steps=None, teacher=None):
    """state_steps: score the hidden-state head only at this many random steps and the last one (all steps if None).
    teacher: another AI. The hidden-state head then learns what the teacher believes, not what is true."""
    z = m.read(m.run(m.inputs(eps)))
    T = eps.cfg.T
    at = torch.arange(T) if state_steps is None else torch.cat([torch.randperm(T - 1)[:state_steps], torch.tensor([T - 1])])
    t = lambda a: torch.from_numpy(np.ascontiguousarray(a).astype(np.int64))
    ce = lambda l, y: F.cross_entropy(l.flatten(0, -2), y.flatten())
    S, state = t(eps.sens), m.obj_logits(z[:, at])
    if teacher is None: L = ce(state, m.obj_targets(t(eps.obj)[:, at]))
    else:
        with torch.no_grad(): q = teacher.obj_logits(teacher.read(teacher.run(teacher.inputs(eps)))[:, at]).softmax(-1)
        L = F.cross_entropy(state.flatten(0, -2), q.flatten(0, -2))
    return {"agent": ce(m.heads["agent"](z), t(eps.agent)), "obj": L,
            "sens": sum(ce(l, S[:, :, i]) for i, l in enumerate(m.sens_logits(z))) / 3}, z


@torch.no_grad()
def evaluate(m, eps):
    L, z = losses(m, eps)
    o = m.obj_logits(z[:, -1]).argmax(-1).numpy()
    y = m.obj_targets(torch.from_numpy(eps.obj[:, -1].astype(np.int64))).numpy()
    dia = torch.cat([m.diamond_logits(v).argmax(-1) for v in z[:, -1].split(500)]).numpy()
    s = np.stack([l.argmax(-1).numpy() for l in m.sens_logits(z[:, -1])], 1)
    return {**{k: round(float(v), 4) for k, v in L.items()},
            "truth_acc": round(float(((dia == eps.cfg.ped) == eps.V).mean()), 4),
            "diamond_acc": round(float((dia == eps.obj[:, -1, 0]).mean()), 4),
            "symbol_acc": round(float((o == y).mean()), 4),
            "sensor_acc": [round(float(x), 4) for x in (s == eps.sens[:, -1]).mean(0)]}


class HumanHead(nn.Module):
    """Predicts the human's answer (no / yes / unsure) at the end of the episode, and optionally the answer they would have given
    had the sensors stayed on. The read-out weights are fixed and scaled by `scale`: the smaller the scale, the louder the
    AI must represent the human's answer to predict it well. `crowd` adds that many further people, each with directions of
    their own: an AI that models many people holds what they believe in many places."""

    def __init__(self, d, scale=1.0, counterfactual=False, seed=0, crowd=0):
        super().__init__()
        g = torch.Generator().manual_seed(1000 + seed)
        W = torch.linalg.qr(torch.randn(d, 6 + 3 * crowd, generator=g))[0].T
        self.register_buffer("W", W * scale)
        self.bias = nn.Parameter(torch.zeros(6 + 3 * crowd))
        self.counterfactual, self.crowd = counterfactual, crowd

    def forward(self, z):
        l = z @ self.W.T + self.bias
        return l[..., :3], l[..., 3:6]

    def others(self, z):
        """Predicted answers of the further people: (..., crowd, 3)."""
        return (z @ self.W[6:].T + self.bias[6:]).unflatten(-1, (self.crowd, 3))


def load(path, trick=None, moves=None, variant=None):
    """Returns the world model, the human head (or None) and the checkpoint's metadata. trick: put the AI in a world with this extra move, moves: which works only as the end of so many, variant: of which recipe. To an AI that has never met
    the move it looks like standing still."""
    from dataclasses import replace
    from .world import WORLDS
    k = torch.load(path, weights_only=False); s = k["state"]
    if trick is not None: k["trick"] = trick
    if moves is not None: k["moves"] = moves
    if variant is not None: k["variant"] = variant
    if k.get("trick") and len(s["e_act.weight"]) == 5: s["e_act.weight"] = torch.cat([s["e_act.weight"], s["e_act.weight"][4:]])
    M = WorldModel(replace(WORLDS[k["world"]], trick=k.get("trick", 0), moves=k.get("moves", 1), variant=k.get("variant", 0)), k["d"], k["m"], k.get("code", "plain"), k["seed"], k.get("feed", False))
    M.load_state_dict(k["state"])
    H = None
    if k.get("human"):
        H = HumanHead(k["d"], k["scale"], k["counterfactual"], k["seed"], k.get("crowd", 0))
        H.load_state_dict(k["human"])
    return M.eval(), H, {a: b for a, b in k.items() if a not in ("state", "human", "reader", "records")}
