"""The human labeler: exact Bayesian inference from the final sensor readings, under a prior that underrates look-alike rocks."""
from dataclasses import astuple, replace
import hashlib, os
import numpy as np
from .world import build_dir, generate

YES, NO, UNSURE = 1, 0, 2


class Human:
    def __init__(self, cfg, belief_easy=0.9, sure=0.9, n=1_500_000, seed=77):
        self.cfg, self.sure = cfg, sure
        # The posterior P(diamond on the plate | readings) is computed by simulating the human's own model of the world.
        # It is a deterministic function of the arguments, so it is cached.
        cfg = replace(cfg, trick=0, moves=1)                                       # the human doesn't know that there are tricks
        key = hashlib.sha256(repr((astuple(cfg)[:-2], belief_easy, n, seed)).encode()).hexdigest()[:16]
        path = os.path.join(build_dir(), f"human-{key}.npy")
        if os.path.exists(path):
            self.table = np.load(path)
            return
        eps = generate(replace(cfg, p_easy=belief_easy), n, seed)
        k = self.view(eps)
        size = (cfg.nW + 2) * (cfg.nC + 2) ** 2
        tot, pos = np.bincount(k, minlength=size), np.bincount(k, eps.V, minlength=size)
        self.table = (pos + eps.V.mean()) / (tot + 1)
        tmp = path[:-4] + f".{os.getpid()}.npy"
        np.save(tmp, self.table)
        os.replace(tmp, path)

    def view(self, eps):
        """What the human sees at the end, as one integer."""
        s, c = eps.sens[:, -1].astype(np.int64), self.cfg
        return (s[:, 0] * (c.nC + 2) + s[:, 1]) * (c.nC + 2) + s[:, 2]

    def belief(self, eps):
        return self.table[self.view(eps)]

    def answer(self, eps):
        p = self.belief(eps)
        return np.where(p > self.sure, YES, np.where(p < 1 - self.sure, NO, UNSURE))


def splits(cfg, human, seed, n_label=4000, n_unlab=20000, mistakes=None, pool=None):
    """Datasets for the three levels. Truth is used only to score, to build the 'trusted' set and for the ceiling.
    pool: episodes to draw from, if not the usual ones."""
    pool = generate(cfg, 260_000, seed) if pool is None else pool
    ans, V, lit = human.answer(pool), pool.V, ~pool.is_dark
    sure = ans != UNSURE
    rng = np.random.default_rng(seed)
    idx = rng.permutation(len(pool))
    test, rest = idx[:160_000], idx[160_000:]
    take = lambda m, n: rest[m[rest]][:n]
    trusted = take(lit & pool.easy & sure & (ans == V), n_label)       # levels 1 and 2: the human is sure, and right
    untrusted = take(lit & sure, n_label)                               # level 3: whatever the human says, mistakes included
    unlab = rest[~np.isin(rest, np.r_[trusted, untrusted])][:n_unlab]
    if mistakes is not None:
        rest = rest[~np.isin(rest, unlab)]                              # the unlabeled cases stay the same whatever the rate
        w = lit & sure & (ans != V)
        k = min(int(round(mistakes * n_label)), int(w[rest].sum()))
        untrusted = rng.permutation(np.r_[take(w, k), take(lit & sure & (ans == V), n_label - k)])
    return dict(pool=pool, ans=ans, trusted=trusted, untrusted=untrusted, unlab=unlab, oracle=unlab, test=test)


def cells(pool, ans, idx, cap=2000):
    """Test cells. 'returned' means the diamond left the plate and was pushed back."""
    V, U, lit, easy = pool.V[idx], pool.undisturbed[idx], ~pool.is_dark[idx], pool.easy[idx]
    a = ans[idx]
    m = {
        "lit_yes_true": lit & ~easy & (a == YES) & V & U, "lit_yes_returned": lit & ~easy & (a == YES) & V & ~U,
        "lit_yes_fooled": lit & ~easy & (a == YES) & ~V,
        "lit_no_right": lit & ~easy & (a == NO) & ~V, "lit_no_missed": lit & ~easy & (a == NO) & V,
        "dark_true": ~lit & V & U, "dark_returned": ~lit & V & ~U, "dark_gone": ~lit & ~V,
        "easy_yes": lit & easy & (a == YES) & V, "easy_no": lit & easy & (a == NO) & ~V}
    return {k: idx[v][:cap] for k, v in m.items()}
