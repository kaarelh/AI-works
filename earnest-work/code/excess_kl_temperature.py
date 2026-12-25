"""Did RL only sharpen the base model? Scores the RL model's stored answers (excess_kl.py) with the base model at lower temperatures: how much of log(RL / base) disappears?

Usage: excess_kl_temperature.py score [n]    appends to results/excess_kl/temperature.jsonl (needs both models and the question file)
       excess_kl_temperature.py             summary with bootstrap intervals over answers
Written and first run by an AI referee of the main experiment, on 48 of the 300 stored answers, chosen at random.
"""
import json, os, random, sys
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../results/excess_kl/'); OUT = R + 'temperature.jsonl'; TS = ['1.0', '0.9', '0.8', '0.7', '0.6', '0.5', '0.4']


def score(m):
    import torch; from transformers import AutoModelForCausalLM, AutoTokenizer; torch.set_num_threads(1)
    rows = [json.loads(l) for l in open(R + 'qwen05_simplerl_gsm.jsonl')]; me = rows[0]['meta']; D = [json.loads(l) for l in open(me['data'])][me['off']:me['off'] + me['n']]
    rl = [r for r in rows[1:] if r['model'] == 'rl']; tok = AutoTokenizer.from_pretrained(me['rl']); net = AutoModelForCausalLM.from_pretrained(me['base'], dtype=torch.bfloat16).eval(); ix = list(range(len(rl))); random.seed(0); random.shuffle(ix)
    old = {json.loads(l)['j'] for l in open(OUT)} if os.path.exists(OUT) else set()
    with torch.no_grad():
        for j in [j for j in ix if j not in old][:m]:
            r = rl[j]; p = tok(f"Question:\n{D[r['i']]['question']}\nAnswer:\nLet's think step by step.\n", add_special_tokens=False).input_ids; y = tok.convert_tokens_to_ids(r['toks'])
            lo = net.lm_head(net.model(input_ids=torch.tensor([p + y])).last_hidden_state[0, len(p) - 1:-1]).float(); row = dict(j=j, n=len(y), lp_rl=sum(r['lp_rl']), lp_base=sum(r['lp_base']))
            for t in TS: row[t] = torch.log_softmax(lo / float(t), -1).gather(1, torch.tensor(y)[:, None]).sum().item()
            open(OUT, 'a').write(json.dumps(row) + '\n')


if len(sys.argv) > 1: score(int(sys.argv[2]) if len(sys.argv) > 2 else 48)
S = [json.loads(l) for l in open(OUT)]; f = lambda v, t: 1 - sum(r['lp_rl'] - r[t] for r in v) / sum(r['lp_rl'] - r['1.0'] for r in v); random.seed(0)
print(f"{len(S)} answers, distance at temperature 1: {sum(r['lp_rl'] - r['1.0'] for r in S) / len(S):.1f} nats")
for t in TS[1:]: b = sorted(f(random.choices(S, k=len(S)), t) for _ in range(2000)); print(f'temperature {t}: closes {100 * f(S, t):.0f}% of the distance ({100 * b[50]:.0f} to {100 * b[1950]:.0f})')
