"""How long known misbehaviours of frontier models took to be repaired. Reads results/repair_lags.csv (31 cases, built from public reports) and prints the lag statistics.
A case counts as repaired when a comparable test fell at least fivefold. `months` is the lag, or, for a case not repaired, the time up to the last measurement (so it is censored)."""
import csv, os
import statistics as st
R = list(csv.DictReader(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../results/repair_lags.csv'))))
for r in R: r['m'], r['rep'], r['use'] = float(r['months']), r['repaired'] == '1', r['in_lag_statistics'] == '1'


def km(X):
    """Kaplan-Meier: share repaired by each time, allowing for cases still open"""
    S, out = 1., []
    for t in sorted({m for m, rep in X if rep}): n = sum(m >= t for m, _ in X); d = sum(m == t and rep for m, rep in X); S *= 1 - d / n; out.append((t, 1 - S))
    return out


for sc in ('specific', 'broad'):
    A = [r for r in R if r['scope'] == sc]; X = [(r['m'], r['rep']) for r in A if r['use']]; done = [m for m, rep in X if rep]
    print(f"{sc}: {len(A)} cases, {sum(r['rep'] for r in A)} repaired; in the lag statistics {len(X)}, repaired {len(done)}, median {st.median(done)}, range {min(done)} to {max(done)} months")
    print('  share repaired by month (allowing for open cases): ' + ', '.join(f'{t:g}: {p:.0%}' for t, p in km(X)))
Q = [r for r in R if r['rep']]; b = [r for r in Q if r['same_behaviour_returned'] == '1']; print(f"returned on the same or nearly the same test: {len(b)} of {len(Q)} repaired cases")
