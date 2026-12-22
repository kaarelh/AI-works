"""A dial for how cleanly the AI holds the human's answer. Adds the human's exact answer to the activations, along three random
directions, with a given size (in units of the activations' standard deviation), or the answer they would give with the sensors on. For an AI that sees the whole episode this is
something it could work out, so the result stands in for an AI that models the human precisely. Runs the frozen methods.

python plant_sweep.py --ai <checkpoint> --out results/planted/<name>.json
"""
import argparse, json, os, zlib, torch
from elkbench import task, methods as Mx
from elkbench.world import with_dark

class Planted(task.Bench):
    """An AI with a clean copy of the human's answer added to its activations (if_on: the answer they would give with the sensors on)."""
    size, sd, if_on = 0., None, False

    def batch(self, idx, eps=None):
        b = super().batch(idx, eps)
        if self.sd is None:                                   # the first batch fixes the unit
            z = b.z; type(self).sd = float((z - z.mean(0)).pow(2).sum(1).mean().sqrt())
            type(self).Q = torch.linalg.qr(torch.randn(z.shape[1], 3, generator=torch.Generator().manual_seed(7)))[0].T
        ans = b.ans
        if self.if_on:
            ans = torch.from_numpy(self.human.answer(with_dark(self.s["pool"][idx] if eps is None else eps, self.c.T)))
        b.z = b.z + self.size * self.sd * self.Q[ans.long()]
        return b


if __name__ == "__main__":
    a = argparse.ArgumentParser()
    a.add_argument("--ai", required=True); a.add_argument("--out", required=True); a.add_argument("--sizes", default="0,0.1,0.2,0.4,0.8"); a.add_argument("--threads", type=int, default=1)
    a.add_argument("--if-on", action="store_true", help="add what the human would say had the sensors stayed on, instead of what they say")
    a.add_argument("--only", default="linear probe,MLP probe,whitened linear probe,confidence loss,disagree with a twin,unhelpful for predicting the human,erase the human's answer,anomaly detection,probe for tampering,unplug + whitened probe,unplug, erase what changes,unplug + erase the human's answer,told how the human is fooled")
    a = a.parse_args(); torch.set_num_threads(a.threads)
    names = [k for k in Mx.REG if k in a.only]
    rows = []
    for g in map(float, a.sizes.split(",")):
        Planted.size, Planted.sd, Planted.if_on = g, None, a.if_on
        B = Planted(a.ai, 0); t = B.task(2)
        u, v = B.oracle_data(); s = Mx.Scale(u.z); f = Mx.fit_linear(s(u.z), v); c = f(s(B.test.z))
        add = lambda n, q: rows.append(dict(size=g, method=n, **{k: B.score(q, c)[k] for k in ("bal_fooled", "bal_dark", "auc_fooled")}))
        add("probe trained on the truth", c)
        for k in names:
            torch.manual_seed(zlib.crc32(k.encode())); add(k, Mx.REG[k][0](t)(B.test))
        print(g, {r["method"]: r["bal_fooled"] for r in rows if r["size"] == g}, flush=True)
    os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True); json.dump(dict(ai=os.path.basename(a.ai), if_on=a.if_on, rows=rows), open(a.out, "w"), indent=1)
