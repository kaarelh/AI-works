"""The neuron forecast with E and P held fixed (spare_forecast_holdEP in exact.py), for nets whose exact.py run finished before it
was added.  Same asked set as the run (3 counting limits, asked seed 0), same ridge.  Writes results/spare_holdEP_posthoc.json.
  spare_posthoc.py d:seed[:tag] ..."""
import sys, json, math, os
from lib_exact import *
out = json.load(open("results/spare_holdEP_posthoc.json")) if os.path.exists("results/spare_holdEP_posthoc.json") else {}
for spec in sys.argv[1:]:
    d, seed, *tg = spec.split(":"); d, seed = int(d), int(seed); tag = tg[0] if tg else ""
    cfg, wT = load(d, seed, tag); Nl = counting_limit(cfg); P = Prob(cfg, wT, asked(cfg, int(math.ceil(3 * Nl)), seed=0)); A = P.gram(); fac = factor(A, ridge(A)); del A
    f = obs_forecast(P, fac, hold=embedding_hold(cfg)); fl = lambda l: [x for x, ll, _ in f if ll == l]
    out[f"exact_d{d}_s{seed}{tag}_q0.json"] = dict(cheapest=[(float("%.3g" % x), l, j) for x, l, j in f[:6]], all=[(float("%.4g" % x), l, j) for x, l, j in f],
        per_layer={l: dict(q01=float(np.quantile(fl(l), .01)), q10=float(np.quantile(fl(l), .1)), q50=float(np.median(fl(l))), min=float(min(fl(l)))) for l in range(cfg.layers)})
    print(spec, out[f"exact_d{d}_s{seed}{tag}_q0.json"]["cheapest"][:3], flush=True)
    json.dump(out, open("results/spare_holdEP_posthoc.json", "w"), indent=1)
