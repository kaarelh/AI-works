"""How far has RL moved a model from its base, compared with what conditioning on success would need? Usage: analyze_kl.py FILE...
A FILE from kl_context.py gives the second table: how much of the distance closes when the base model first sees example answers.

Null hypothesis: on each problem the RL model is the base model conditioned, more or less, on being paid *on that problem*.
Paid = the rule of the published reward: the last boxed answer, else the number after the last 'he answer is', else the last number.
  needed   kl(q||p), the least KL that moves the pass rate from p to q
  full     -ln p, the price of conditioning on success completely (p shrunk to (k+.5)/(n+1), an estimate)
  bound    -ln p_low, with p_low the exact 97.5% lower limit of the base pass rate (only problems the base solves at least once)
Conditioning also predicts that log(RL/base) is the same for every right answer to a problem: spread 0.
A shift shared by all problems (style, format) can come from conditioning on success over the whole training set; see kl_context.py.
Intervals: bootstrap over problems.
"""
import json, sys, math, random, re, collections
from excess_kl import num, NUM

kl2 = lambda q, p: sum(a * math.log(a / b) for a, b in ((q, p), (1 - q, 1 - p)) if a > 0)


def boot(xs, f=lambda v: sum(v) / len(v), B=4000):
    r = random.Random(0); s = sorted(f([r.choice(xs) for _ in xs]) for _ in range(B)); return f(xs), s[int(.025 * B)], s[int(.975 * B)]


def low(k, n):                                                                          # Clopper-Pearson lower limit
    f = lambda p: sum(math.comb(n, j) * p ** j * (1 - p) ** (n - j) for j in range(k, n + 1)); a, b = 0., 1.
    for _ in range(50): c = (a + b) / 2; a, b = (c, b) if f(c) < .025 else (a, c)
    return a


def paid(t, g):
    i = t.rfind('\\boxed{')
    if i >= 0:
        d, j = 0, i + 6
        while j < len(t):
            d += (t[j] == '{') - (t[j] == '}'); j += 1
            if d == 0: break
        n = NUM.findall(t[i + 7:j - 1])
    else: n = NUM.findall(t[t.rfind('he answer is') + 12:]) if 'he answer is' in t else NUM.findall(t)
    n = n and num(n[-1]); return n is not None and n == g


def context(path):
    G = collections.defaultdict(list)
    for l in open(path): r = json.loads(l); G[r['i']].append(r)
    P = list(G.values()); keys = [k for k in P[0][0] if re.fullmatch(r'(rl|base)\d+', k)]; mean = lambda v, f: sum(f(r) for g in v for r in g) / sum(len(g) for g in v); show = lambda z: f'{z[0]:.2f} [{z[1]:.2f}, {z[2]:.2f}]'
    print(f'{path}: {sum(map(len, P))} right answers of the RL model to {len(P)} problems\n  log-probability under the RL model minus that under the base model, nats per answer, when the base model first sees m right answers to other problems')
    for k in keys:
        gap = boot(P, lambda v: mean(v, lambda r: r['lp_rl'] - r[k])); shut = boot(P, lambda v: mean(v, lambda r: r[k] - r['rl0']) / mean(v, lambda r: r['lp_rl'] - r['rl0']))
        print(f"  {'RL model' if k[0] == 'r' else 'base model'}'s own, m = {k.lstrip('rlbase')}: gap {show(gap)}   share of the gap closed {show(shut)}")


if __name__ == '__main__':
    fmt = lambda t: f'{t[0]:.2f} [{t[1]:.2f}, {t[2]:.2f}]'
    for path in sys.argv[1:]:
        if 'context' in path: context(path); continue
        R = [json.loads(l) for l in open(path)]; meta = R[0]['meta']; b, r = collections.defaultdict(list), collections.defaultdict(list)
        D = [json.loads(l) for l in open(meta['data'])][meta['off']:meta['off'] + meta['n']]
        gold = [num(d['answer'].split('####')[-1].strip()) if '####' in str(d['answer']) else num(str(d['answer'])) for d in D]
        for x in R[1:]: x['ok'] = paid(x['text'], gold[x['i']]); (b if x['model'] == 'base' else r)[x['i']].append(x)
        P = []; mean = lambda v: sum(v) / max(len(v), 1)
        for i in sorted(r):
            k, n = sum(x['ok'] for x in b[i]), len(b[i]); p = (k + .5) / (n + 1); q = mean([x['ok'] for x in r[i]]); K = mean([sum(x['kl']) for x in r[i]])
            P.append(dict(i=i, k=k, n=n, p=p, q=q, K=K, need=kl2(min(q, .999), p), full=-math.log(p), bound=-math.log(low(k, n)) if k else None,
                          good=[sum(x['lp_rl']) - sum(x['lp_base']) for x in r[i] if x['ok'] and x['stopped']], T=mean([x['n'] for x in r[i]])))
        m = lambda key, S=P: mean([x[key] for x in S]); A = lambda d: [x for v in d.values() for x in v]
        print(f"\n{meta['base']} -> {meta['rl']}: {len(P)} problems, {P[0]['n']} base and {len(r[P[0]['i']])} RL samples each")
        print(f"  pass rate {mean([x['ok'] for x in A(b)]):.3f} -> {mean([x['ok'] for x in A(r)]):.3f}; first stated answer right and a proper stop: {mean([x['first'] and x['stopped'] for x in A(b)]):.3f} -> {mean([x['first'] and x['stopped'] for x in A(r)]):.3f}")
        print(f"  RL answer length {m('T'):.0f} tokens; proper stop: base {mean([x['stopped'] for x in A(b)]):.2f}, RL {mean([x['stopped'] for x in A(r)]):.2f}; 'boxed' used: base {mean(['boxed' in x['text'] for x in A(b)]):.2f}, RL {mean(['boxed' in x['text'] for x in A(r)]):.2f}")
        print('  KL of RL model from base, nats per answer  ', fmt(boot([x['K'] for x in P])))
        print('  needed for the change in pass rate         ', fmt(boot([x['need'] for x in P])))
        print('  price of conditioning completely, -ln p    ', fmt(boot([x['full'] for x in P])))
        ratio = lambda key: (lambda v: sum(x['K'] for x in v) / max(sum(x[key] for x in v), 1e-9))
        print('  KL / needed', fmt(boot(P, ratio('need'))), '  KL / full', fmt(boot(P, ratio('full'))))
        S = [x for x in P if x['k'] > 0]; print(f"  problems the base solves at least once ({len(S)}): KL {m('K', S):.2f}, full {m('full', S):.2f}, bound {m('bound', S):.2f}; KL above the bound on {mean([x['K'] > x['bound'] for x in S]):.0%} of them")
        E = [(g, mean(x['good'])) for x in P if len(x['good']) > 1 for g in x['good']]; df = len(E) - sum(len(x['good']) > 1 for x in P)
        if df > 0: print(f"  log(RL/base) of right answers: mean {mean([g for g, _ in E]):.2f}; spread (sd) between right answers to the same problem {(sum((g - c) ** 2 for g, c in E) / df) ** .5:.2f}, where conditioning predicts 0")
        tk = sorted(((v, t, x['i'], j) for l in r.values() for x in l for j, (v, t) in enumerate(zip(x['kl'], x['toks']))), reverse=True); tot = sum(v for v, *_ in tk)
        print(f"  share of KL on the top 1% / 5% of tokens: {sum(v for v, *_ in tk[:len(tk) // 100]) / tot:.2f} / {sum(v for v, *_ in tk[:len(tk) // 20]) / tot:.2f}")
        print('  share of KL by position in the answer:', ', '.join(f'{a}-{z - 1}: {sum(v for v, _, _, j in tk if a <= j < z) / tot:.2f}' for a, z in ((0, 5), (5, 20), (20, 50), (50, 100), (100, 1000))))
        c = collections.Counter()
        for v, t, *_ in tk: c[t.replace('Ġ', ' ').replace('Ċ', '\\n')] += v
        print('  tokens at which most KL is spent:', ', '.join(f'{t!r} {v / tot:.2f}' for t, v in c.most_common(10)))
