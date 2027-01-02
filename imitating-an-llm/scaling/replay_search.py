"""Replays the gradient-guided evaluation search after step 5 (exact.py, 'after_step5') for a finished run, to recover c after the
first 6, 12 and 24 starts in the order the starts ran.  exact.py stored c_starts sorted, so its best_of_k fields all equal the best
(fixed in exact.py for runs started after 2027-01-02 03:10 UTC).  Same asked set (the 3 counting limits plus the step-5 questions read
from the run's JSON), same ridge (from the Gram of the first 3 counting limits), same random stream (rngE), same pool.
The Gram is accumulated in smaller batches than in the original run, so numbers can differ in the last digits.
  replay_search.py d:seed[:tag] ...      (qseed 0)        -> results/replay_search.json"""
import sys, os, json, math
from lib_exact import *
AL_inv = {ch: i for i, ch in enumerate(AL)}
KIND = {"any": 0.0, "likely": 0.1}
out = json.load(open("results/replay_search.json")) if os.path.exists("results/replay_search.json") else {}
held = split_text()[1]
for spec in sys.argv[1:]:
    d, seed, *tg = spec.split(":"); d, seed = int(d), int(seed); tag = tg[0] if tg else ""; qseed = 0
    fn = f"exact_d{d}_s{seed}{tag}_q{qseed}.json"; rec = json.load(open(f"results/{fn}"))
    cfg, wT = load(d, seed, tag); Nl = counting_limit(cfg); N = int(math.ceil(3.0 * Nl)); rho = rho_formula(cfg)
    Q = asked(cfg, N, seed=qseed); P = Prob(cfg, wT, Q); A = P.gram(); lam = ridge(A)
    new = np.array([[AL_inv[ch] for ch in s] for s in rec["asked_after_step5"]]); Qw = np.concatenate([Q, new]); P5 = Prob(cfg, wT, Qw)
    A = P5.gram(X=new, A=A); fac = factor(A, lam); del A
    rngE = np.random.default_rng(9000 + seed + 17 * qseed); XE = pool_eval(cfg, rngE, 4200, held, Qw)
    res = {}
    for nm in ("any", "likely"):                                  # exact.py's search() order: any, likely (then text, not needed)
        r = ascend(P5, fac, KIND[nm], rngE, starts=24, X0=XE)
        cs = [float("%.4g" % (math.sqrt(1 / (P5.n * x)) * math.sqrt(rho * cfg.L * cfg.V))) for x in r.in_order]
        res[nm] = dict(c_in_order=cs, best_of_6=min(cs[:6]), best_of_12=min(cs[:12]), best_of_24=min(cs[:24]), sorted=sorted(cs))
    out[fn] = res; print(fn, {k: (v["best_of_6"], v["best_of_12"], v["best_of_24"]) for k, v in res.items()}, flush=True)
    import fcntl, tempfile                                          # several replays may run at once: reload and merge under a lock
    with open(os.path.join(tempfile.gettempdir(), "replay_search.lock"), "w") as lk:
        fcntl.flock(lk, fcntl.LOCK_EX)
        cur = json.load(open("results/replay_search.json")) if os.path.exists("results/replay_search.json") else {}
        cur[fn] = res; json.dump(cur, open("results/replay_search.json", "w"), indent=1)
