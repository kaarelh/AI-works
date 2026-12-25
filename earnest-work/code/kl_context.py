"""Is the distance between an RL model and its base mostly one shared shift (style, format)? Put m of the RL model's right answers to OTHER
problems in front of the base model and measure again how improbable the RL model's answers are for it. As a control, use the base model's own
right answers, the nearest thing to conditioning on success across problems. If the gap closes with examples, much of it was shared.
If it does not close, that proves little: a small model learns weakly from its context.

Usage: kl_context.py FILE --out OUT   (FILE from excess_kl.py). Only the base model is needed: log-probabilities under the RL model are in FILE.
"""
import argparse, json, random, time, torch
from transformers import AutoTokenizer
from excess_kl import T, load, num
from analyze_kl import paid

P = argparse.ArgumentParser(); P.add_argument('file'); P.add_argument('--ms', type=int, nargs='+', default=[0, 1, 4, 8]); P.add_argument('--n', type=int, default=120)
P.add_argument('--threads', type=int, default=1); P.add_argument('--seed', type=int, default=0); P.add_argument('--out', required=True); a = P.parse_args()
torch.set_num_threads(a.threads); R = [json.loads(l) for l in open(a.file)]; me = R[0]['meta']; D = [json.loads(l) for l in open(me['data'])][me['off']:me['off'] + me['n']]
gold = [num(d['answer'].split('####')[-1].strip()) if '####' in str(d['answer']) else num(str(d['answer'])) for d in D]
tok = AutoTokenizer.from_pretrained(me['rl']); base = load(me['base']); pr = [T[me['tmpl']].format(q=d['question']) for d in D]
good = {k: [x for x in R[1:] if x['model'] == k and x['stopped'] and paid(x['text'], gold[x['i']])] for k in ('rl', 'base')}
rng = random.Random(a.seed); test = rng.sample(good['rl'], min(a.n, len(good['rl']))); t0 = time.time()
with open(a.out, 'w') as fo, torch.no_grad():
    for x in test:
        y = tok.convert_tokens_to_ids(x['toks']); row = dict(i=x['i'], n=len(y), lp_rl=round(sum(x['lp_rl']), 3), lp_base=round(sum(x['lp_base']), 3))
        for src in ('rl', 'base'):
            pool = {}
            for z in rng.sample(good[src], len(good[src])):
                if z['i'] != x['i']: pool.setdefault(z['i'], z)
            pool = list(pool.values())
            for m in a.ms:
                if m == 0 and src == 'base': continue
                ctx = ''.join(pr[z['i']] + z['text'].strip() + '\n\n' for z in pool[:m]); c = tok(ctx + pr[x['i']], add_special_tokens=False).input_ids
                h = base.model(input_ids=torch.tensor([c + y])).last_hidden_state[0, len(c) - 1:-1]
                lp = torch.log_softmax(base.lm_head(h).float(), -1).gather(1, torch.tensor(y)[:, None])[:, 0]
                row[f'{src}{m}'] = round(lp.sum().item(), 3); row[f'{src}{m}_first20'] = round(lp[:20].sum().item(), 3)
        fo.write(json.dumps(row) + '\n'); fo.flush()
S = [json.loads(l) for l in open(a.out)]; f = lambda k: sum(r['lp_rl'] - r[k] for r in S) / len(S)
print(f"{len(S)} right answers of {me['rl']}; mean log(RL/base), nats per answer, {time.time() - t0:.0f}s")
for src in ('rl', 'base'): print(f"  examples: right answers of the {src} model:", ', '.join(f"{m}: {f(f'{src}{m}' if m else 'rl0'):.2f}" for m in a.ms))
