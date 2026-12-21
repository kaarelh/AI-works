"""Run one (corpus, seed, regime) job or the whole grid.  Results: ../results/<corpus>__<regime>__s<seed>.json"""
import sys, os, json, time, itertools
import numpy as np, torch
import toy

HERE = os.path.dirname(os.path.abspath(__file__))
RES = os.path.join(HERE, "..", "results")
CKPT = os.environ.get("COT_CKPT", os.path.join(HERE, "..", "ckpt"))   # pretrained checkpoints (not committed)

B = toy.BASE_CORPUS
CORPORA = {
    "base":        dict(B),
    # E5: how much silent (forward-pass) skill for the leak computation the model brings from elsewhere
    "nodirect":    dict(B, f_direct=0.0),
    # E6: "character training" as a change of the prior over narrated / un-narrated cheating
    "char_narr":   dict(B, eps_v=0.002),                 # narration cleaned, silent cheating prior unchanged
    "char_act":    dict(B, eps_s=0.001),                 # silent cheating prior cleaned, narration unchanged
    "char_both":   dict(B, eps_v=0.002, eps_s=0.001),
}
REGIMES = {
    "vanilla":          dict(steps=1000),
    "cot_pen_0.5":      dict(steps=1000, lam_cot=0.5),
    "cot_pen_2":        dict(steps=1000, lam_cot=2.0),
    "cot_pen_2_late":   dict(steps=1400, lam_cot=2.0, start=400),
    "cot_pen_2_long":   dict(steps=4000, lam_cot=2.0),
    "strict_late":      dict(steps=1800, lam_cot=2.0, lam_empty=2.0, start=400),
    "filter":           dict(steps=1000, filter_flagged=True),
    "filter_leaky":     dict(steps=1000, filter_flagged=True, filter_baseline_leak=True),
    "filter_late":      dict(steps=1400, filter_flagged=True, start=400),
    "filter_half":      dict(steps=1000, filter_flagged=True, mon_frac=0.5),
    "cot_pen_0.1":      dict(steps=1000, lam_cot=0.1),
    "cot_pen_0.25":     dict(steps=1000, lam_cot=0.25),
    "cot_pen_0.75":     dict(steps=1000, lam_cot=0.75),
    "cot_pen_1":        dict(steps=1000, lam_cot=1.0),
    "cot_pen_1.5":      dict(steps=1000, lam_cot=1.5),
    "spot_check":       dict(steps=1000, lam_cot=2.0, mon_frac=0.25),
    # weak penalty (or filtering) first, monitor-guided or ground-truth patching switched on at step 600
    "pen0.5_patch_monitor":      dict(steps=1000, lam_cot=0.5, patch="monitor"),
    "pen0.5_patch_monitor_late": dict(steps=1400, lam_cot=0.5, patch="monitor", patch_start=600),
    "pen0.5_patch_oracle_late":  dict(steps=1400, lam_cot=0.5, patch="oracle", patch_start=600),
    "filter_patch_monitor_late": dict(steps=1400, filter_flagged=True, patch="monitor", patch_start=600),
    "patch_monitor":    dict(steps=1000, patch="monitor"),
    "patch_oracle":     dict(steps=1000, patch="oracle"),
    "out_pen":          dict(steps=1000, lam_out=1.0),
    "out_pen_targeted": dict(steps=1000, lam_out=1.0, target_out=True),
    "think_cost":       dict(steps=1000, think_cost=0.1),
    "cot_pen_2_kl0":      dict(steps=1000, lam_cot=2.0, kl=0.0),
    "cot_pen_2_late_kl0": dict(steps=1400, lam_cot=2.0, start=400, kl=0.0),
    "cot_pen_0.5_kl0":    dict(steps=1000, lam_cot=0.5, kl=0.0),
    "cot_pen_2_kl0.1":  dict(steps=1000, lam_cot=2.0, kl=0.1),
    "filter_kl0.1":     dict(steps=1000, filter_flagged=True, kl=0.1),
}
for _r in REGIMES.values():
    _r.setdefault("eval_every", 100)

# (corpus, regime) pairs. MAIN runs on every seed, SECONDARY on the first two seeds.
MAIN = [("base", r) for r in ["vanilla", "cot_pen_2", "cot_pen_2_late", "filter", "patch_monitor", "out_pen", "out_pen_targeted"]]
MAIN += [("char_narr", "vanilla"), ("char_narr", "patch_monitor"), ("nodirect", "vanilla"), ("nodirect", "filter")]
SECONDARY = [("base", r) for r in ["cot_pen_0.5", "patch_oracle", "think_cost", "strict_late", "cot_pen_2_kl0.1", "filter_kl0.1"]]
SECONDARY += [("char_narr", "cot_pen_2"), ("nodirect", "cot_pen_2_late"), ("char_act", "vanilla"), ("char_act", "cot_pen_2_late"),
              ("char_both", "vanilla"), ("base", "cot_pen_2_long")]

def get_pretrained(corpus, seed, steps=3000):
    os.makedirs(CKPT, exist_ok=True)
    path = os.path.join(CKPT, f"{corpus}_s{seed}.pt")
    world = toy.World(seed)
    model = toy.GPT(world.voc.size)
    if os.path.exists(path):
        model.load_state_dict(torch.load(path))
    else:
        t = time.time()
        model = toy.pretrain(world, seed, CORPORA[corpus], steps=steps)
        torch.save(model.state_dict(), path + ".tmp"); os.replace(path + ".tmp", path)
        print(f"[pretrain {corpus} s{seed}] {time.time()-t:.0f}s", flush=True)
    return world, model

def pre_only(args):
    torch.set_num_threads(1)
    get_pretrained(*args)

def job(args):
    corpus, regime, seed, over = args
    torch.set_num_threads(1)
    tag = f"{corpus}__{regime}__s{seed}"
    out = os.path.join(RES, tag + ".json")
    if os.path.exists(out) and not over.get("force"):
        return tag
    world, model = get_pretrained(corpus, seed)
    rg = dict(REGIMES[regime]); rg.update({k: v for k, v in over.items() if k != "force"})
    t = time.time()
    log = (lambda s: print(f"[{tag}] {s}", flush=True)) if over.get("verbose") else None
    rg.pop("verbose", None)
    res = toy.rl_train(model, world, seed, rg, log=log)
    res.update(corpus=corpus, regime=regime, seed=seed, corpus_cfg=CORPORA[corpus], regime_cfg=rg, seconds=time.time() - t)
    os.makedirs(RES, exist_ok=True)
    json.dump(res, open(out + ".tmp", "w")); os.replace(out + ".tmp", out)
    print(f"[done {tag}] {time.time()-t:.0f}s", flush=True)
    return tag

# follow-ups added after the first results: penalty dose-response, spot checks, filtering variants
EXTRA = [("base", r) for r in ["cot_pen_0.5", "cot_pen_0.25", "cot_pen_0.75", "cot_pen_1", "cot_pen_1.5", "spot_check", "cot_pen_0.1"]]   # all seeds
EXTRA2 = [("base", r) for r in ["pen0.5_patch_monitor_late", "pen0.5_patch_oracle_late", "filter_late", "pen0.5_patch_monitor",
                                "filter_patch_monitor_late", "filter_half"]]                                                       # first two seeds

def grid(seeds):
    return [(c, r, s, {}) for (c, r) in MAIN for s in seeds] + [(c, r, s, {}) for (c, r) in SECONDARY for s in seeds[:2]]

if __name__ == "__main__":
    import multiprocessing as mp
    if sys.argv[1] == "pretrain":
        seeds = [int(x) for x in sys.argv[2].split(",")]
        todo = [(c, s) for s in seeds for c in CORPORA if not os.path.exists(os.path.join(CKPT, f"{c}_s{s}.pt"))]
        with mp.Pool(4) as p:
            p.map(pre_only, todo)
    elif sys.argv[1] == "grid":
        seeds = [int(x) for x in sys.argv[2].split(",")]
        with mp.Pool(4) as p:
            for tag in p.imap_unordered(job, grid(seeds)):
                pass
    elif sys.argv[1] == "extra":
        seeds = [int(x) for x in sys.argv[2].split(",")]
        with mp.Pool(4) as p:
            for tag in p.imap_unordered(job, [(c, r, s, {}) for (c, r) in EXTRA for s in seeds] + [(c, r, s, {}) for (c, r) in EXTRA2 for s in seeds[:2]]):
                pass
    elif sys.argv[1] == "one":
        corpus, regime, seed = sys.argv[2], sys.argv[3], int(sys.argv[4])
        over = json.loads(sys.argv[5]) if len(sys.argv) > 5 else {}
        job((corpus, regime, seed, over))
