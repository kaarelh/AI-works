"""refit after deleting EVERY neuron in turn (the scans refitted only the forecast-cheapest). usage: allspare.py ratio net..."""
from lib import *
ra = float(sys.argv[1]); tx = text()
for fn in sys.argv[2:]:
    z = np.load(fn); cfg = Cfg(V=16, L=6, d=int(z["d"]), m=int(z["m"]), layers=1, act="gelu", norm=True); tgt = z["w"]; rng = np.random.default_rng(70); pool = np.concatenate([windows(tx,3000,6,rng)[:,:-1]%16, rng.integers(0,16,(3000,6))]); rng.shuffle(pool)
    n0 = int(np.ceil(3 * cfg.R / (6 * cfg.d))); ev = np.linalg.eigvalsh(Prob(cfg, tgt, pool[:n0]).acc(tgt)[0]); rank = int((ev > 1e-13 * ev[-1]).sum()); N = int(np.ceil(ra * rank / (6 * cfg.d))); P = Prob(cfg, tgt, pool[:N]); H = P.acc(tgt)[0]; t0 = time.time(); sp, fc = spare_prices(P, H, top=cfg.m, iters=60, tmax=30)
    print(os.path.basename(fn), "x", ra, "N", N, "all", len(sp), "neurons: cheapest %.3g, next %.3g, median %.3g, forecast-first one %.3g" % (sp[0]["refit"], sp[1]["refit"], np.median([q["refit"] for q in sp]), [q["refit"] for q in sp if q["forecast"] == fc[0]][0]), f"{time.time()-t0:.0f}s", flush=True)
