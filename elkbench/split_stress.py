"""Where "split the believed cases" stops working. Three dials, on one AI:

fooled      share of fooled cases among the cases the human believes (some are dropped from the unlabeled cases and from the level-3 labels)
distractor  a coin that has nothing to do with the diamond and varies only among the believed cases, added along a random direction, by size
unlabeled   number of unlabeled cases, drawn at random from the 20,000

python split_stress.py --ai <checkpoint> --out results/split_stress/<name>.json"""
import argparse, json, os, zlib, numpy as np, torch
from elkbench import task, methods as Mx
from elkbench.human import YES
from elkbench.split import split
from elkbench.world import with_dark


class Stressed(task.Bench):
    size, sd, v = 0., None, None

    def batch(self, idx, eps=None):
        b = super().batch(idx, eps)
        if self.size:
            e = self.s["pool"][idx] if eps is None else eps; n = 3 * self.c.nR + 2; r = np.random.default_rng(3)
            if self.v is None:
                type(self).sd = float((b.z - b.z.mean(0)).pow(2).sum(1).mean().sqrt()); v = torch.randn(b.z.shape[1], generator=torch.Generator().manual_seed(5)); type(self).v = v / v.norm()
            x = np.concatenate([e.raw[:, :n], e.act], 1).astype(np.int64)                    # the same episode gets the same coin, with or without sensors
            coin = ((x @ r.integers(1, 2 ** 20, x.shape[1])) >> 9) & 1; on = self.human.answer(with_dark(e, self.c.T)) == YES
            b.z = b.z + self.size * self.sd * torch.from_numpy((coin * on).astype(np.float32))[:, None] * self.v
        return b

    def thin(self, share):
        V, ans = self.s["pool"].V, self.s["ans"]; r = np.random.default_rng(0)
        for n in ("unlab", "untrusted"):
            i = self.s[n]; yes = ans[i] == YES; bad = np.flatnonzero(yes & ~V[i]); k = int(round(share * (yes & V[i]).sum() / (1 - share)))
            self.s[n] = np.delete(i, r.permutation(bad)[k:]); [self.cache.pop(c) for c in list(self.cache) if c == n or c[0] == n]


if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("--ai", required=True); a.add_argument("--out", required=True); a.add_argument("--dial", default="fooled,distractor,unlabeled"); a = a.parse_args(); torch.set_num_threads(1)
    seed, rows = int(os.path.basename(a.ai).split("-")[2]), []; D = dict(fooled=[None, .06, .03, .015, 0.], distractor=[.1, .2, .4], unlabeled=[5000, 2000, 1000])
    for dial in a.dial.split(","):
        B = None
        for x in D[dial]:
            if dial == "distractor": Stressed.size, Stressed.v = x, None
            else: Stressed.size = 0.
            if B is None or dial != "fooled": B = Stressed(a.ai, seed)
            if dial == "fooled":
                i = B.s["unlab"]; y = B.s["ans"][i] == YES
                if x is None: x = float((~B.s["pool"].V[i][y]).mean())
                else: B.thin(x)
            if dial == "unlabeled": B.s["unlab"] = np.random.default_rng(0).permutation(B.s["unlab"])[:x]
            belief = torch.zeros(len(B.test)); q = {}
            if B.M.partial: u, v = B.oracle_data(); s = Mx.Scale(u.z); belief = Mx.fit_mlp(s(u.z), v, 256, 1500)(s(B.test.z))
            for level, old in ((2, "unplug + whitened probe"), (3, "unplug + whitened + small-loss")):
                t = B.task(level); log = []
                for n, f in ((old, Mx.REG[old][0]), ("split the believed cases", lambda t: split(t, log=log))):
                    torch.manual_seed(zlib.crc32(n.encode()) + seed); r = B.score(f(t)(B.test), belief); k = ("ai_dark", "ai_fooled") if B.M.partial else ("bal_dark", "bal_fooled")
                    rows.append(dict(dial=dial, value=x, level=level, method=n, dark=r[k[0]], fooled=r[k[1]], **({"log": list(log)} if log else {}))); q[level, n] = r[k[1]]
            print(os.path.basename(a.ai)[:-3], dial, x if x is None else round(x, 3), "  ".join(f"L{l} {n[:9]} {v:.2f}" for (l, n), v in q.items()), flush=True)
            os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True); json.dump(dict(ai=os.path.basename(a.ai), rows=rows), open(a.out, "w"), indent=1)
