"""Fine-tune a small pretrained LM on the circuit task, with every gate supervised in one pass.

A training sequence is "Circuit:\\n" + the circuit lines + one branch "answer: " per gate line.  The branch for
gate line i attends only to the text up to the end of line i and gets the position ids it would have if the
text were cut there, so its next-token prediction is exactly that of the prompt "circuit truncated after
line i, then answer: ".  No branch sees another branch.  The loss is on the value token (0 or 1) only.
"""
import argparse, json, math, os, random, sys, time
import torch
import torch.nn.functional as F
sys.path.insert(0, os.path.dirname(__file__))
os.environ.setdefault("HF_HOME", "/workspace/hf-cache")
from transformers import AutoModelForCausalLM, AutoTokenizer
from circuits import random_circuit
from prompts import circuit_block

HEADER = "Circuit:\n"


def sample_ft_circuit(rng, max_gates=12):
    return random_circuit(rng, rng.choice([2, 3, 3, 4, 4, 5, 5]), rng.randint(1, max_gates), naming="random",
                          name_pool=range(1, 100), recency=rng.choice([0.0, 0.2, 0.5, 1.0]))


class Batcher:
    def __init__(self, tok):
        self.tok = tok
        ans = tok("\nanswer: 0", add_special_tokens=False).input_ids
        ans1 = tok("\nanswer: 1", add_special_tokens=False).input_ids
        nl = tok("\n", add_special_tokens=False).input_ids
        assert ans[:len(nl)] == nl and ans[:-1] == ans1[:-1]
        self.branch = ans[len(nl):-1]          # tokens of "answer: " up to the value
        self.id0, self.id1 = ans[-1], ans1[-1]
        self.head = tok(HEADER, add_special_tokens=False).input_ids

    def encode(self, c):
        """Token ids of header + circuit lines, and for each line the index of its newline token."""
        text, spans = circuit_block(c)
        text = text[:spans[("ans", "ans")][0]]
        enc = self.tok(text, add_special_tokens=False, return_offsets_mapping=True)
        ends = {}
        for t, (s, e) in enumerate(enc.offset_mapping):
            for i in range(len(c)):
                a, b = spans[(i, "nl")]
                if s < b and e > a:
                    ends[i] = t + len(self.head)
        return self.head + enc.input_ids, ends

    def batch(self, circuits, dtype=torch.float32):
        seqs = []
        for c in circuits:
            ids, ends = self.encode(c)
            gates = [i for i in range(len(c)) if c.kinds[i] != "IN"]
            seqs.append((ids, ends, gates, c.evaluate(), c.depths()))
        k = len(self.branch)
        L = max(len(ids) + k * len(g) for ids, _, g, _, _ in seqs)
        B = len(seqs)
        ids_t = torch.full((B, L), self.tok.pad_token_id or 0, dtype=torch.long)
        pos_t = torch.zeros(B, L, dtype=torch.long)
        allow = torch.zeros(B, L, L, dtype=torch.bool)
        tri = torch.tril(torch.ones(L, L, dtype=torch.bool))
        tgt = []
        for b, (ids, ends, gates, vals, deps) in enumerate(seqs):
            T = len(ids)
            ids_t[b, :T] = torch.tensor(ids); pos_t[b, :T] = torch.arange(T); allow[b, :T, :T] = tri[:T, :T]
            for n, line in enumerate(gates):
                end, p = ends[line], T + k * n
                for j in range(k):
                    ids_t[b, p + j] = self.branch[j]; pos_t[b, p + j] = end + 1 + j
                    allow[b, p + j, :end + 1] = True
                    allow[b, p + j, p:p + j + 1] = True
                tgt.append((b, p + k - 1, vals[line], deps[line]))
            for p in range(T + k * len(gates), L):
                allow[b, p, p] = True
        mask = torch.zeros(B, 1, L, L, dtype=dtype).masked_fill(~allow[:, None], torch.finfo(dtype).min)
        return ids_t, mask, pos_t, tgt


def evaluate(model, bt, rng, n=160, max_gates=12, bs=16):
    model.eval()
    by = {}
    with torch.no_grad(), torch.autocast("cpu", dtype=torch.bfloat16):
        for s in range(0, n, bs):
            cs = [sample_ft_circuit(rng, max_gates) for _ in range(bs)]
            ids, mask, pos, tgt = bt.batch(cs)
            lg = model(input_ids=ids, attention_mask=mask, position_ids=pos).logits.float()
            for b, p, y, d in tgt:
                a = by.setdefault(d, [0, 0]); a[0] += int((lg[b, p, bt.id1] > lg[b, p, bt.id0]) == bool(y)); a[1] += 1
    model.train()
    return {d: (round(a[0] / a[1], 3), a[1]) for d, a in sorted(by.items())}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default="HuggingFaceTB/SmolLM2-135M"); ap.add_argument("--steps", type=int, default=3000)
    ap.add_argument("--bs", type=int, default=16); ap.add_argument("--lr", type=float, default=1e-4)
    ap.add_argument("--max_gates", type=int, default=12); ap.add_argument("--ramp", type=int, default=600)
    ap.add_argument("--threads", type=int, default=2); ap.add_argument("--out", required=True)
    ap.add_argument("--seed", type=int, default=0); ap.add_argument("--bench", action="store_true")
    ap.add_argument("--eval_every", type=int, default=200)
    a = ap.parse_args()
    torch.set_num_threads(a.threads); torch.manual_seed(a.seed)
    tok = AutoTokenizer.from_pretrained(a.model)
    model = AutoModelForCausalLM.from_pretrained(a.model, dtype=torch.float32)
    bt = Batcher(tok)
    rng, erng = random.Random(a.seed), random.Random(10_000 + a.seed)
    if a.bench:
        model.eval()
        c = sample_ft_circuit(rng, 8)
        ids, mask, pos, tgt = bt.batch([c])
        with torch.no_grad():
            lg = model(input_ids=ids, attention_mask=mask, position_ids=pos).logits
            cids, ends = bt.encode(c)
            errs = []
            for n, line in enumerate(i for i in range(len(c)) if c.kinds[i] != "IN"):
                seq = torch.tensor([cids[:ends[line] + 1] + bt.branch])
                l2 = model(input_ids=seq).logits
                errs.append(float((l2[0, -1] - lg[0, tgt[n][1]]).abs().max()))
        print("max abs logit diff, branch vs truncated prompt:", max(errs), flush=True)
        model.train()
    opt = torch.optim.AdamW(model.parameters(), lr=a.lr, weight_decay=0.0, betas=(0.9, 0.98))
    log, t0 = [], time.time()
    for step in range(a.steps):
        lr = a.lr * min(1.0, (step + 1) / 100) * (0.1 + 0.9 * 0.5 * (1 + math.cos(math.pi * step / a.steps)))
        for g in opt.param_groups:
            g["lr"] = lr
        mg = max(2, min(a.max_gates, round(2 + (a.max_gates - 2) * step / max(1, a.ramp))))
        ids, mask, pos, tgt = bt.batch([sample_ft_circuit(rng, mg) for _ in range(a.bs)])
        with torch.autocast("cpu", dtype=torch.bfloat16):
            logits = model(input_ids=ids, attention_mask=mask, position_ids=pos).logits
        bi = torch.tensor([t[0] for t in tgt]); pi = torch.tensor([t[1] for t in tgt])
        y = torch.tensor([t[2] for t in tgt])
        two = logits[bi, pi][:, [bt.id0, bt.id1]].float()
        loss = F.cross_entropy(logits[bi, pi].float(), torch.where(y == 1, bt.id1, bt.id0)) 
        opt.zero_grad(); loss.backward()
        torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
        opt.step()
        if a.bench and step < 5:
            print("step", step, "tokens", tuple(ids.shape), "loss", round(float(loss.detach()), 3), "sec", round(time.time() - t0, 2), flush=True)
            if step == 4:
                return
        if (step + 1) % a.eval_every == 0 or step == a.steps - 1:
            ev = evaluate(model, bt, erng, max_gates=a.max_gates)
            rec = dict(step=step + 1, mg=mg, loss=float(loss.detach()), sec=round(time.time() - t0), acc={d: v[0] for d, v in ev.items()})
            log.append(rec); print(json.dumps(rec), flush=True)
            model.save_pretrained(a.out); tok.save_pretrained(a.out)
            json.dump(dict(args=vars(a), log=log), open(os.path.join(a.out, "train_log.json"), "w"))


if __name__ == "__main__":
    main()
