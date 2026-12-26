"""How long known misbehaviours of frontier models took to be repaired. Reads results/repair_lags.csv (31 cases, built from public reports) and prints the lag statistics.
A case counts as repaired when a comparable test fell at least fivefold. `months` is the lag, or, for a case not repaired, the time up to the last measurement (so it is censored)."""
import csv, os
import statistics as st
R = list(csv.DictReader(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../results/repair_lags.csv'))))
for r in R: r['m'], r['rep'], r['use'] = float(r['months']), r['repaired'] == '1', r['in_lag_statistics'] == '1'


def km(X):
    """Kaplan-Meier: share repaired by each time, allowing for cases still open. Stops when fewer than 3 cases are left to observe"""
    S, out = 1., []
    for t in sorted({m for m, rep in X if rep}):
        n = sum(m >= t for m, _ in X); d = sum(m == t and rep for m, rep in X)
        if n < 3: break
        S *= 1 - d / n; out.append((t, 1 - S))
    return out


for sc in ('specific', 'broad'):
    A = [r for r in R if r['scope'] == sc]; X = [(r['m'], r['rep']) for r in A if r['use']]; done = [m for m, rep in X if rep]
    print(f"{sc}: {len(A)} cases, {sum(r['rep'] for r in A)} repaired; in the lag statistics {len(X)}, repaired {len(done)}, median {st.median(done)}, range {min(done)} to {max(done)} months")
    print('  share repaired by month (allowing for open cases): ' + ', '.join(f'{t:g}: {p:.0%}' for t, p in km(X)))
Q = [r for r in R if r['rep']]; c = {k: sum(r['seen_again'] == k for r in Q) for k in sorted({r['seen_again'] for r in Q})}
print(f"seen again among the {len(Q)} repaired cases: " + '; '.join(f'{k}: {n}' for k, n in c.items()))
