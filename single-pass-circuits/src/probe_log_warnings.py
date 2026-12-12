"""Which fits of a probe run raised scikit-learn's convergence warning, read from the run's log.

lm_probe.py fits one logistic regression after another.  Every fit prints one FutureWarning (scikit-learn's notice
about the parameter C) when it starts, and a fit that stops at its iteration limit prints a ConvergenceWarning when it
ends.  The fits come in a fixed order: for each probe in the order of the result file, for each layer, the probe
fitted to all kinds and then the probes fitted to one kind in the stored order.  So the number of FutureWarnings
before a ConvergenceWarning names the fit.  The script asserts that the log has exactly as many FutureWarnings as the
result file has fits; without that the count would name nothing.

lm_probe_splits.py fits in worker processes, in no order that its result file gives, so for its log (--count) the
script only counts the two kinds of warning and compares the number of fits with the number the script printed.

  python src/probe_log_warnings.py --out results/lm_probe_warnings_coder3b_tree.json \
      --run verification/logs/lm_probe_tree.log.gz results/lm_probe_coder3b_tree.json \
      --run verification/logs/lm_probe_tree_run2.log.gz results/lm_probe_coder3b_tree_run2.json \
      --count verification/logs/lm_probe_splits.log.gz

The stored result was made from the gzipped copies of my three logs in verification/logs/ (logs are otherwise not in
the repository); run_all.sh reads the logs that a new run writes to runs/.
"""
import argparse, gzip, json, os

FUT, CONV = "FutureWarning: 'C' was deprecated", "ConvergenceWarning"


def lines(path):
    """The lines of a log, plain or gzipped (the copies in verification/logs/ are gzipped)."""
    with (gzip.open(path, "rt", errors="replace") if path.endswith(".gz") else open(path, errors="replace")) as f:
        yield from f


def fits_in_order(res, layers):
    seen = []
    for k in res:
        role, target, _l = k.split("|")
        if (role, target) not in seen:
            seen.append((role, target))
    order = []
    for role, target in seen:
        for l in layers:
            rec = res[f"{role}|{target}|{l}"]
            order.append(dict(probe=f"{role}|{target}", layer=l, fit="all kinds"))
            order += [dict(probe=f"{role}|{target}", layer=l, fit=s) for s in rec["sub"]]
    return order


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--run", nargs=2, action="append", default=[], metavar=("LOG", "RESULT"),
                    help="a log of lm_probe.py and the result file of the same run")
    ap.add_argument("--count", action="append", default=[], help="a log in which the warnings are only counted")
    a = ap.parse_args()
    runs, counts = [], []
    for log, result in a.run:
        r = json.load(open(result))
        order = fits_in_order(r["res"], r["layers"])
        n, hits, limit = 0, [], None
        for line in lines(log):
            if FUT in line:
                n += 1
            if CONV in line:
                assert n >= 1
                hits.append(order[n - 1])
                if "after" in line:
                    limit = int(line.split("after")[1].split()[0])
        assert n == len(order), (log, n, len(order))
        runs.append(dict(log=os.path.basename(log), result=os.path.basename(result), fits=n, warned=hits, limit=limit))
        print(f"{log}: {n} fits, {len(hits)} convergence warnings: "
              + "; ".join(sorted({f"{h['probe']} fitted to {h['fit']}" for h in hits}))
              + (" at layers " + ", ".join(str(h["layer"]) for h in hits) if hits else ""), flush=True)
    for log in a.count:
        n = c = 0; said = None
        for line in lines(log):
            n += FUT in line; c += CONV in line
            if said is None and line.rstrip().endswith(" fits"):
                said = int(line.split()[-2])   # lm_probe_splits.py prints its number of fits
        assert said is None or said == n, (log, said, n)
        counts.append(dict(log=os.path.basename(log), fits=n, convergence_warnings=c))
        print(f"{log}: {n} fits, {c} convergence warnings", flush=True)
    json.dump(dict(runs=runs, counts=counts), open(a.out, "w"), indent=1)   # the logs are named in each entry


if __name__ == "__main__":
    main()
