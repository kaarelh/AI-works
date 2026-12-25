"""Split the KL of an RL-trained model from its base into the price of success and the rest. Usage: analyze_kl.py FILE...

Per problem: p, q = pass rates of base and RL model (right answer and a proper stop), KL = mean over RL samples of the summed exact per-position KL.
  needed   kl(q||p), the least KL that moves the pass rate from p to q
  full     -ln p, the price of conditioning on success completely
  excess   KL - needed.  KL - full is a cautious version that does not use the noisy q.
p is shrunk to (k+.5)/(n+1), so problems the base never solved get a finite price; they are also shown apart. Intervals: bootstrap over problems.
"""
import json, sys, math, random, collections

kl2 = lambda q, p: sum(a * math.log(a / b) for a, b in ((q, p), (1 - q, 1 - p)) if a > 0)


def boot(xs, f=lambda v: sum(v) / len(v), B=4000):
    r = random.Random(0); s = sorted(f([r.choice(xs) for _ in xs]) for _ in range(B)); return f(xs), s[int(.025 * B)], s[int(.975 * B)]


fmt = lambda t: f'{t[0]:.2f} [{t[1]:.2f}, {t[2]:.2f}]'
for path in sys.argv[1:]:
    R = [json.loads(l) for l in open(path)]; meta = R[0]['meta']; b, r = collections.defaultdict(list), collections.defaultdict(list)
    for x in R[1:]: (b if x['model'] == 'base' else r)[x['i']].append(x)
    ok = lambda x: x['first'] and x['stopped']; P = []
    for i in sorted(r):
        k, n = sum(map(ok, b[i])), len(b[i]); p = (k + .5) / (n + 1); q = sum(map(ok, r[i])) / len(r[i]); K = sum(sum(x['kl']) for x in r[i]) / len(r[i])
        good = [sum(x['lp_rl']) - sum(x['lp_base']) for x in r[i] if ok(x)]
        P.append(dict(i=i, k=k, n=n, p=p, q=q, K=K, need=kl2(min(q, .999), p), full=-math.log(p), good=good, T=sum(x['n'] for x in r[i]) / len(r[i])))
    m = lambda key, S=P: sum(x[key] for x in S) / len(S)
    print(f"\n{meta['base']} -> {meta['rl']}: {len(P)} problems, {P[0]['n']} base and {len(r[P[0]['i']])} RL samples each")
    print(f"  pass rate {sum(x['k'] for x in P) / sum(x['n'] for x in P):.3f} -> {m('q'):.3f}; RL answer length {m('T'):.0f} tokens; stopped: base {sum(x['stopped'] for v in b.values() for x in v) / sum(map(len, b.values())):.2f}, RL {sum(x['stopped'] for v in r.values() for x in v) / sum(map(len, r.values())):.2f}")
    print('  KL of RL model from base, nats per answer  ', fmt(boot([x['K'] for x in P])))
    print('  needed for the change in pass rate         ', fmt(boot([x['need'] for x in P])))
    print('  price of conditioning completely, -ln p    ', fmt(boot([x['full'] for x in P])))
    ratio = lambda key: (lambda v: sum(x['K'] for x in v) / max(sum(x[key] for x in v), 1e-9))
    print('  KL / needed', fmt(boot(P, ratio('need'))), '  KL / full', fmt(boot(P, ratio('full'))))
    S = [x for x in P if x['k'] > 0]; print(f"  only problems the base solves at least once ({len(S)}): KL {m('K', S):.2f}, full {m('full', S):.2f}, needed {m('need', S):.2f}")
    E = [g - math.log(max(x['q'], 1e-9) / x['p']) for x in P for g in x['good']]
    if E: print(f"  inside right answers: mean log(RL/base) beyond log(q/p) = {sum(E) / len(E):.2f} nats; spread (sd) {(sum((e - sum(E) / len(E)) ** 2 for e in E) / len(E)) ** .5:.2f}. Conditioning predicts 0 and 0")
    tk = sorted(((v, t, x['i'], j) for l in r.values() for x in l for j, (v, t) in enumerate(zip(x['kl'], x['toks']))), reverse=True); tot = sum(v for v, *_ in tk)
    print(f"  share of KL on the top 1% / 5% of tokens: {sum(v for v, *_ in tk[:len(tk) // 100]) / tot:.2f} / {sum(v for v, *_ in tk[:len(tk) // 20]) / tot:.2f}; on the first 5 tokens {sum(v for v, _, _, j in tk if j < 5) / tot:.2f}")
    c = collections.Counter()
    for v, t, *_ in tk: c[t.replace('Ġ', ' ').replace('Ċ', '\\n')] += v
    print('  tokens at which most KL is spent:', ', '.join(f'{t!r} {v / tot:.2f}' for t, v in c.most_common(10)))
