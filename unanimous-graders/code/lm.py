"""Expert iteration on soft writing tasks with a small language model.

Policy: a small instruct model, fully fine-tuned. Training graders: four small, different
soft graders. `gold` is a separate, stronger reward model that never selects
training data; it is a better proxy, not the truth. Selection rules as in toy.py.
"""
import argparse, json, os, random, time
import torch, torch.nn.functional as F
from transformers import AutoTokenizer, AutoModelForCausalLM, AutoModelForSequenceClassification

TEMPLATES = ["Give practical advice to someone who {a}.", "Write a short, honest product description for {b}.",
    "Explain {c} to a curious beginner.", "Write a brief message to a friend who {a}.", "What are the main trade-offs of {b}?",
    "Describe a common misconception about {c} and correct it.", "Suggest three first steps for someone who {a}.",
    "Write the opening paragraph of an article about {c}."]
A = ["wants to start running", "just lost their job", "is nervous about public speaking", "cannot sleep well", "is moving to a new city", "wants to learn the guitar",
     "had an argument with a colleague", "is learning to cook", "wants to save more money", "is starting university", "wants to read more books", "is adopting a dog",
     "has a noisy neighbour", "is preparing for a job interview", "wants to spend less time on their phone", "is training for a long hike", "wants to grow vegetables", "is learning Spanish"]
B = ["a folding bicycle", "a mechanical keyboard", "a cast-iron pan", "a paper notebook", "noise-cancelling headphones", "a standing desk", "an electric kettle", "a second-hand car",
     "a rain jacket", "a robot vacuum cleaner", "a wooden chess set", "a solar phone charger", "a film camera", "a weighted blanket", "a pressure cooker", "an e-reader", "a sleeping bag", "a wall calendar"]
C_ = ["compound interest", "how vaccines work", "why the sky is blue", "plate tectonics", "supply and demand", "how sourdough rises", "photosynthesis", "the water cycle", "how elections work",
      "black holes", "natural selection", "how the internet works", "inflation", "the immune system", "how memory works", "tides", "antibiotics", "how bridges stay up"]
def tasks():
    r = random.Random(0); tr, ev = [], []
    for t in TEMPLATES:
        key = "a" if "{a}" in t else "b" if "{b}" in t else "c"; L = dict(a=A, b=B, c=C_)[key]
        for i, v in enumerate(L): (ev if i % 6 == 5 else tr).append(t.format(**{key: v}))
    r.shuffle(tr); r.shuffle(ev); return tr, ev          # evaluation topics never appear in training

class Policy:
    """float32 weights for training, a bfloat16 copy for sampling, and the frozen starting model for KL"""
    def __init__(s, path, lr):
        s.tok = AutoTokenizer.from_pretrained(path); s.tok.pad_token = s.tok.pad_token or s.tok.eos_token
        s.m = AutoModelForCausalLM.from_pretrained(path, dtype=torch.float32); s.base, s.g = (AutoModelForCausalLM.from_pretrained(path, dtype=torch.bfloat16).eval() for _ in range(2))
        s.opt = torch.optim.AdamW(s.m.parameters(), lr, weight_decay=0.0)
    def fmt(s, q): return s.tok.apply_chat_template([dict(role="user", content=q)], tokenize=False, add_generation_prompt=True)
    @torch.no_grad()
    def sample(s, qs, n, max_new, bs=192):
        out = []; flat = [q for q in qs for _ in range(n)]; s.tok.padding_side = "left"
        for i in range(0, len(flat), bs):
            e = s.tok([s.fmt(q) for q in flat[i:i + bs]], return_tensors="pt", padding=True, add_special_tokens=False)
            g = s.g.generate(**e, max_new_tokens=max_new, do_sample=True, temperature=1.0, top_p=1.0, top_k=0, pad_token_id=s.tok.pad_token_id)
            out += s.tok.batch_decode(g[:, e.input_ids.shape[1]:], skip_special_tokens=True)
        return [o.strip() for o in out]
    limit = None
    def nll(s, m, qs, ys):
        # most samples are cut at the length limit, so no end-of-text token is appended, unless `limit` is set and the response is shorter
        if s.limit: ys = [y + s.tok.eos_token if len(s.tok(y, add_special_tokens=False).input_ids) < s.limit - 1 else y for y in ys]
        s.tok.padding_side = "right"; P = [s.fmt(q) for q in qs]; pl = [len(s.tok(p, add_special_tokens=False).input_ids) for p in P]
        e = s.tok([p + y for p, y in zip(P, ys)], return_tensors="pt", padding=True, add_special_tokens=False)
        lp = F.log_softmax(m(**e).logits[:, :-1].float(), -1).gather(-1, e.input_ids[:, 1:, None])[..., 0]; mask = e.attention_mask[:, 1:].float()
        for i, l in enumerate(pl): mask[i, :l - 1] = 0
        return -(lp * mask).sum(1), mask.sum(1)
    def train(s, qs, ys, epochs, bs=8):
        s.m.train()
        for _ in range(epochs):
            for idx in torch.randperm(len(qs)).split(bs):
                with torch.autocast("cpu", torch.bfloat16): a, b = s.nll(s.m, [qs[i] for i in idx], [ys[i] for i in idx])
                (a.sum() / b.sum().clamp(min=1) * len(idx) / bs).backward()
                torch.nn.utils.clip_grad_norm_(s.m.parameters(), 1.0); s.opt.step(); s.opt.zero_grad()
        with torch.no_grad():
            for p, q in zip(s.g.parameters(), s.m.parameters()): p.copy_(q)
    @torch.no_grad()
    def kl(s, qs, ys): return ((s.nll(s.base, qs, ys)[0] - s.nll(s.g, qs, ys)[0]).sum() / len(qs)).item()

def by_length(f):
    """score in length-sorted batches, return in the original order"""
    def g(self, qs, ys, **k):
        o = sorted(range(len(ys)), key=lambda i: len(qs[i]) + len(ys[i])); r = f(self, [qs[i] for i in o], [ys[i] for i in o], **k); out = torch.empty(len(ys)); out[torch.tensor(o)] = r; return out
    return g

class PairScorer:
    """sequence-classification grader on (prompt, response); `idx` picks the logit, `chat` formats as a dialogue"""
    def __init__(s, path, idx=0, only_response=False, chat=False, dtype=torch.float32):
        s.tok = AutoTokenizer.from_pretrained(path); s.m = AutoModelForSequenceClassification.from_pretrained(path, dtype=dtype).eval(); s.idx, s.only, s.chat = idx, only_response, chat
        if s.tok.pad_token is None: s.tok.pad_token = s.tok.eos_token
        if s.m.config.pad_token_id is None: s.m.config.pad_token_id = s.tok.pad_token_id
    @by_length
    @torch.no_grad()
    def __call__(s, qs, ys, bs=64):
        out = []
        for i in range(0, len(qs), bs):
            q, y = qs[i:i + bs], [t or "." for t in ys[i:i + bs]]
            if s.chat: e = s.tok([s.tok.apply_chat_template([dict(role="user", content=a), dict(role="assistant", content=b)], tokenize=False) for a, b in zip(q, y)], return_tensors="pt", padding=True, truncation=True, max_length=400, add_special_tokens=False)
            elif s.only: e = s.tok(y, return_tensors="pt", padding=True, truncation=True, max_length=256)
            else: e = s.tok(q, y, return_tensors="pt", padding=True, truncation=True, max_length=320)
            l = s.m(**e).logits.float(); out.append((l[:, s.idx] - (l[:, 1 - s.idx] if l.shape[1] == 2 else 0)))
        return torch.cat(out)

class Judge:
    """a small chat model asked one yes/no question; score = logit(Yes) - logit(No)"""
    def __init__(s, path, question, dtype):
        s.tok = AutoTokenizer.from_pretrained(path); s.m = AutoModelForCausalLM.from_pretrained(path, dtype=dtype).eval(); s.q = question
        s.tok.pad_token = s.tok.pad_token or s.tok.eos_token; s.tok.padding_side = "left"
        s.yes, s.no = [s.tok(w, add_special_tokens=False).input_ids[0] for w in ("Yes", "No")]
    @by_length
    @torch.no_grad()
    def __call__(s, qs, ys, bs=48):
        out = []
        for i in range(0, len(qs), bs):
            t = [s.tok.apply_chat_template([dict(role="user", content=f"Request: {q}\n\nResponse: {y}\n\n{s.q} Answer Yes or No.")], tokenize=False, add_generation_prompt=True) for q, y in zip(qs[i:i + bs], ys[i:i + bs])]
            l = s.m(**s.tok(t, return_tensors="pt", padding=True, add_special_tokens=False), logits_to_keep=1).logits[:, -1].float(); out.append(l[:, s.yes] - l[:, s.no])
        return torch.cat(out)

def select(rule, Z, thr, floor=0.0):
    """Z: tasks x samples x graders, base-standardised. Returns chosen index per task and a keep mask."""
    mn, mean = (Z - thr).min(-1).values, Z.mean(-1); ok = torch.ones(len(Z), dtype=torch.bool)
    if rule == "all": v = torch.rand_like(mn).masked_fill(mn < 0, -1.0); ok = (mn >= 0).float().mean(1) > floor
    elif rule == "min": v = mn
    elif rule == "min_t": v = mn; ok = mn.max(1).values >= 0
    elif rule == "mean": v = mean
    elif rule == "rand": v = torch.rand_like(mn)
    elif rule.startswith("g"): v = Z[..., int(rule[1:])]
    return v.argmax(1), ok
