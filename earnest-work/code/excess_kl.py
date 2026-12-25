"""How much of what RL does to a language model is conditioning on success?

For any policy pi and base pi0 and any event E (here: the answer is right),
  KL(pi||pi0) = kl(pi(E) || pi0(E)) + pi(E) KL(pi(.|E)||pi0(.|E)) + (1-pi(E)) KL(pi(.|not E)||pi0(.|not E)).
The first term is what a policy that is exactly 'pi0 conditioned to pass this often' would pay.
The rest is movement beyond the least that reaches this pass rate. Conditioning on success over a whole training set can also cause such movement on a single
problem (a style that succeeds more often), so the rest is not all 'something other than conditioning'. See analyze_kl.py and kl_context.py.

Stage 'sample': draw from both models at temperature 1. Stage 'score': run both models over the
RL samples and record per-token log-probabilities and the exact per-position KL.
"""
import argparse, json, re, time, torch
from transformers import AutoModelForCausalLM, AutoTokenizer

T = {'simple': "Question:\n{q}\nAnswer:\nLet's think step by step.\n",
     'boxed': "<|im_start|>system\nYou are a helpful assistant.<|im_end|>\n<|im_start|>user\n{q}\nPlease reason step by step, and put your final answer within \\boxed{{}}.<|im_end|>\n<|im_start|>assistant\n",
     'plain': "{q}\nPlease reason step by step, and put your final answer within \\boxed{{}}.\n",
     'r1': "<｜begin▁of▁sentence｜><｜User｜>{q}\nPlease reason step by step, and put your final answer within \\boxed{{}}.<｜Assistant｜><think>\n"}
NUM = re.compile(r'-?\d[\d,]*(?:\.\d+)?')


def num(s):
    try: return float(s.replace(',', '').rstrip('.'))
    except ValueError: return None


def answers(text):
    """(first stated final answer, last number or last boxed)"""
    text = re.split(r'\nQuestion:|<\|im_', text)[0]
    bx = re.findall(r'boxed\{([^{}]*)\}', text)
    st = re.search(r'(?:[Tt]he (?:final )?answer is|####)[^\d\-]{0,20}(-?\d[\d,]*(?:\.\d+)?)', text)
    al = NUM.findall(text)
    b = [NUM.findall(t) for t in bx]; b = [t[-1] for t in b if t]
    first = b[0] if b else (st.group(1) if st else (al[-1] if al else None))
    last = b[-1] if b else (al[-1] if al else None)
    return num(first) if first else None, num(last) if last else None


def load(m):
    return AutoModelForCausalLM.from_pretrained(m, dtype=torch.bfloat16, attn_implementation='sdpa').eval()


@torch.no_grad()
def sample(model, tok, prompts, k, maxnew, bs, stop_ids):
    """k samples per prompt; returns list of (prompt index, token ids including the stop token, stopped)."""
    jobs = sorted([(len(tok(p, add_special_tokens=False).input_ids), i) for i, p in enumerate(prompts) for _ in range(k)])
    out = []
    for a in range(0, len(jobs), bs):
        idx = [i for _, i in jobs[a:a + bs]]
        enc = tok([prompts[i] for i in idx], return_tensors='pt', padding=True, add_special_tokens=False)
        g = model.generate(**enc, do_sample=True, temperature=1.0, top_p=1.0, top_k=0, max_new_tokens=maxnew,
                           eos_token_id=stop_ids, pad_token_id=tok.pad_token_id)
        g = g[:, enc.input_ids.shape[1]:]
        for i, row in zip(idx, g.tolist()):
            n = next((j for j, t in enumerate(row) if t in stop_ids), None)
            out.append((i, row if n is None else row[:n + 1], n is not None))
        print(f'  {a+len(idx)}/{len(jobs)} {time.time()-T0:.0f}s', flush=True)
    return out


@torch.no_grad()
def score(rl, base, tok, prompts, samples, bs):
    res = []
    order = sorted(range(len(samples)), key=lambda j: len(samples[j][1]))
    for a in range(0, len(order), bs):
        js = order[a:a + bs]
        P = [tok(prompts[samples[j][0]], add_special_tokens=False).input_ids for j in js]
        L = max(len(p) + len(samples[j][1]) for p, j in zip(P, js))
        x = torch.full((len(js), L), tok.pad_token_id); m = torch.zeros_like(x)
        for r, (p, j) in enumerate(zip(P, js)):
            s = p + samples[j][1]; x[r, :len(s)] = torch.tensor(s); m[r, :len(s)] = 1
        A = rl(input_ids=x, attention_mask=m).logits; B = base(input_ids=x, attention_mask=m).logits
        V = min(A.shape[-1], B.shape[-1])
        for r, (p, j) in enumerate(zip(P, js)):
            y = torch.tensor(samples[j][1]); sl = slice(len(p) - 1, len(p) - 1 + len(y))
            la = torch.log_softmax(A[r, sl, :V].float(), -1); lb = torch.log_softmax(B[r, sl, :V].float(), -1)
            res.append((j, la.gather(1, y[:, None])[:, 0], lb.gather(1, y[:, None])[:, 0], (la.exp() * (la - lb)).sum(-1),
                        (lb > lb.gather(1, y[:, None])).sum(-1)))
    return res


if __name__ == '__main__':
    P = argparse.ArgumentParser()
    P.add_argument('--base'); P.add_argument('--rl'); P.add_argument('--data'); P.add_argument('--tmpl', default='simple')
    P.add_argument('--n', type=int, default=60); P.add_argument('--off', type=int, default=0)
    P.add_argument('--kb', type=int, default=24); P.add_argument('--kr', type=int, default=6)
    P.add_argument('--maxnew', type=int, default=400); P.add_argument('--bs', type=int, default=48); P.add_argument('--sbs', type=int, default=8)
    P.add_argument('--threads', type=int, default=2); P.add_argument('--seed', type=int, default=0); P.add_argument('--out')
    a = P.parse_args(); torch.set_num_threads(a.threads); torch.manual_seed(a.seed); T0 = time.time()
    D = [json.loads(l) for l in open(a.data)][a.off:a.off + a.n]
    gold = [num(d['answer'].split('####')[-1].strip()) if '####' in str(d['answer']) else num(str(d['answer'])) for d in D]
    pr = [T[a.tmpl].format(q=d['question']) for d in D]
    tok = AutoTokenizer.from_pretrained(a.rl); tok.padding_side = 'left'
    stop = {tok.eos_token_id} | {i for i in [tok.convert_tokens_to_ids(t) for t in ('<|endoftext|>', '<|im_end|>', '<｜end▁of▁sentence｜>')] if isinstance(i, int) and i >= 0 and i != tok.unk_token_id}
    stop = sorted(i for i in stop if i is not None)
    if tok.pad_token_id is None: tok.pad_token_id = stop[0]
    base = load(a.base); print('base', flush=True); sb = sample(base, tok, pr, a.kb, a.maxnew, a.bs, stop)
    rl = load(a.rl); print('rl', flush=True); sr = sample(rl, tok, pr, a.kr, a.maxnew, a.bs, stop)
    def rec(s):
        t = tok.decode(s[1], skip_special_tokens=True); f, l = answers(t); g = gold[s[0]]
        return dict(i=s[0], n=len(s[1]), stopped=s[2], first=f == g, last=l == g, text=t)
    with open(a.out, 'w') as fo:
        fo.write(json.dumps(dict(meta=vars(a))) + '\n')
        for s in sb: fo.write(json.dumps(dict(model='base', **rec(s))) + '\n')
        for j, la, lb, kl, rk in score(rl, base, tok, pr, sr, a.sbs):
            r = rec(sr[j]); toks = tok.convert_ids_to_tokens(sr[j][1])
            fo.write(json.dumps(dict(model='rl', **r, lp_rl=[round(v, 3) for v in la.tolist()], lp_base=[round(v, 3) for v in lb.tolist()],
                                     kl=[round(v, 4) for v in kl.tolist()], rank=rk.tolist(), toks=toks)) + '\n')
    print('done', time.time() - T0)
