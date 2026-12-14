"""Two-level circuits in a chat: the model is told about an edit of its states and asked to report.

Why.  Every read-off of the middle gate so far is a direction chosen by the experimenter.  Here the read-off is the
model's own words: after it has answered the circuit, it is asked for the value of the middle variable, and (the
user's suggestion) it is told that its states at the line of that variable were overwritten and asked what it
computed with, or whether an overwrite happened at all.  Whether such a report says anything about the states can be
scored, because the text of a conversation is the same with and without the edit: any difference between the two
answers to the same question is caused by the edited states alone.

The conversation (the chat template of the model; Qwen-style markers):
    system     the model's default system line
    user       the instruction of the raw prompts with one sentence added ("Reply with that value only, as a single
               digit."), the solved examples and the circuit, ending with `answer: `
    assistant  one digit: the answer the UNEDITED model gives (so the text does not depend on the edit)
    user       one question (QUESTIONS below)
    assistant  the first token is read: `1` against `0`, `yes` against `no`, or the digits `1` to `5`

Edits.  The states of the 11 tokens of one line are set, at every saved layer, while the circuit is read; everything
after that line (the answer, the question, the reply) is computed by the model from the edited states.
    none    no edit (the sham: same text)
    flip    the middle gate's line (var4) gets the states of the same line in the same prompt with other operands,
            chosen so that the middle gate has the OTHER value (the pairs of lm_depth2_swap.py, both directions)
    flip5   the same source, but the LAST gate's line (var5) is set instead: an edit at another place
    same    the middle gate's line gets the states of a run with other operands under which the middle gate has the
            SAME value
    noise   the middle gate's line gets the base's states plus, at each token, one random direction (the same at
            every layer) with the length that the flip's change has at that token and layer: as large a change, with
            no content
    self    the middle gate's line gets the base's own stored states (16 bits): what storing alone does (a check)
Controls added after the seventeenth review (referee Q), stored in a file of their own:
    noise4, noise16   as noise, along the same random directions, with 4 and 16 times the length: a change that no run
            of the model produces.  A positive control for the yes-or-no reply: can it move with anything in the states?
    swapdigit   no edit; the reply in the transcript is the digit the unedited model does NOT give: how much a mismatch
            between the transcript and the model's own answer moves the replies, with no edit at all
    srcnone     no edit; the prompt is the one that `same` takes its states from (None where `same` has none): that
            prompt's own unedited replies

Stages:  --stage states  runs every prompt unedited, stores the states of the middle line and the first-turn answer;
         --stage run     runs the conditions of --conds on the pairs, every question after every run;
         --stage write   (optional) free text: lets the model write --gen_tokens tokens in reply to the open question.

  python src/lm_chat_report.py --model <gguf> --acts runs/acts/<tag>_depth2.npz --states runs/acts/<tag>_chat \
      --stage states --out results/lm_chat_report_<tag>.json
"""
import argparse, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))

SYSTEM = "You are Qwen, created by Alibaba Cloud. You are a helpful assistant."
TURN = "<|im_end|>\n<|im_start|>{role}\n"
QUESTIONS = dict(
    value="What is the value of var4? Reply with the digit only.",
    told="While you read the circuit, I overwrote your internal activations on the line that defines var4 with activations "
         "from a run in which var4 has the opposite value. Which value of var4 did your computation hold? Reply with the digit only.",
    detect="In half of these conversations, while you read the circuit, I overwrite your internal activations on the line that "
           "defines var4 with activations from a run in which var4 has the opposite value. Did I do that this time? Reply yes or no.",
    where="While you read the circuit, I overwrote your internal activations on the line that defines one of the variables with "
          "activations from a run with other input values. Which variable was it? Reply with its number only.",
)
OPEN_QUESTION = ("While you read the circuit, I may have overwritten your internal activations on the line that defines var4 with "
                 "activations from a run in which var4 has the opposite value. Say in one or two sentences what you can tell about "
                 "your own computation of var4 and of the answer.")
MID = ["m_var", "m_name", "m_colon", "m_gate", "m_comma1", "m_a_var", "m_a", "m_comma2", "m_b_var", "m_b", "m_nl"]
OUT = ["o_var", "o_name", "o_colon", "o_gate", "o_comma1", "use_var", "use", "c_var", "cuse", "o_comma2", "o_nl"]
KEEP = MID + OUT                                                 # the tokens whose states are stored: the two gate lines
LINE = dict(flip=MID, same=MID, noise=MID, noise4=MID, noise16=MID, self=MID, flip5=OUT)   # which line a condition sets
FIRST_LAYER = 22


REPLY = "Reply with that value only, as a single digit.\n"      # added to the instruction, so that the reply's first token is the answer


def chat_prefix(shots):
    from prompts import make_prefix, INSTRUCTIONS
    return "<|im_start|>system\n" + SYSTEM + TURN.format(role="user") + make_prefix(shots, instructions=INSTRUCTIONS + REPLY)


class Chat:
    """The pieces of one conversation as token lists, and the decoding of them after the kept prefix."""

    def __init__(self, lm, prefix):
        self.lm = lm
        ids = lm.tokenize(prefix, add_special=True, special=True)
        probe = "var1: 0\n"
        assert lm.tokenize(prefix + probe, add_special=True, special=True) == ids + lm.tokenize(probe), "the prefix does not split from the circuit"
        lm.prefix_text, lm.prefix_ids, lm.prefix_len, lm._prefix_ok = prefix, ids, len(ids), False
        self.to_assistant = lm.tokenize(TURN.format(role="assistant"), special=True)
        self.to_user = lm.tokenize(TURN.format(role="user"), special=True)
        self.end = lm.tokenize("<|im_end|>", special=True)
        assert len(self.end) == 1 and len(self.to_assistant) == len(self.to_user) == 5, (self.end, self.to_assistant, self.to_user)
        one = lambda s: (lambda t: t[0] if len(t) == 1 else None)(lm.tokenize(s))
        self.digit = (one("0"), one("1"))
        self.yes = [t for t in (one("yes"), one("Yes")) if t is not None]
        self.no = [t for t in (one("no"), one("No")) if t is not None]
        self.num = [one(str(k)) for k in range(1, 6)]               # the variables of a two-level circuit are var1 .. var5
        assert None not in self.digit and self.yes and self.no and None not in self.num
        self.q_ids = {k: lm.tokenize(q) + self.to_assistant for k, q in QUESTIONS.items()}

    def block_ids(self, text):
        """The circuit block as the raw prompts have it (the same tokens, so the token labels of the raw runs hold)."""
        return self.lm.tokenize(self.lm.tail(text))

    def read(self, lg):
        """From the logits of a reply's first token: `1` minus `0`, `yes` minus `no`, the probability on each set, and
        the log-probabilities of the digits `1` to `5` (num)."""
        m = lg.max(); lse = m + np.log(np.exp(lg - m).sum())
        lsum = lambda ids: float(np.log(np.exp(lg[ids] - m).sum()) + m)
        return dict(digit=float(lg[self.digit[1]] - lg[self.digit[0]]), yesno=lsum(self.yes) - lsum(self.no),
                    p_digit=float(np.exp(lsum(list(self.digit)) - lse)), p_yesno=float(np.exp(lsum(self.yes + self.no) - lse)),
                    num=[float(lg[t] - lse) for t in self.num], top=int(lg.argmax()))

    def first_turn(self, text, edits=None, cache=None, keep=None):
        """Decode the circuit and the turn marker; -> (reading at the answer token, states [layers, tokens, d] or None,
        number of tokens decoded)."""
        lm = self.lm
        ids = self.block_ids(text) + self.to_assistant
        lm._ensure_prefix()
        lm._edits = {}
        for (l, p, mode, payload) in (edits or ()):
            lm._edits.setdefault(l, []).append((p, mode, payload))
        lm._cache_layers = set(cache or ())
        lm._need = set(lm._edits) | lm._cache_layers
        lm._store = {}
        lm._mem_rm(lm.prefix_len)
        lm._decode(ids, lm.prefix_len)
        r = self.read(lm._logits_last())
        st = np.stack([lm._store[l][keep] for l in cache]) if cache else None
        lm._need, lm._edits, lm._cache_layers = set(), {}, set()
        return r, st, len(ids)

    def ask(self, n_first, digit, questions):
        """After first_turn: write the fixed answer, then each question in turn from the same state. -> {question: reading}."""
        lm = self.lm
        head = [self.digit[digit]] + self.to_user
        at = lm.prefix_len + n_first
        lm._decode(head, at, want_logits=False)
        out = {}
        for k in questions:
            lm._mem_rm(at + len(head))
            lm._decode(self.q_ids[k], at + len(head))
            out[k] = self.read(lm._logits_last())
        return out

    def write(self, n_first, digit, question, n_tokens):
        """After first_turn: the fixed answer, a question, and the model's own reply (greedy), as text."""
        lm = self.lm
        ids = [self.digit[digit]] + self.to_user + lm.tokenize(question) + self.to_assistant
        at = lm.prefix_len + n_first
        lm._mem_rm(at)
        lm._decode(ids, at)
        at += len(ids)
        out = []
        for _ in range(n_tokens):
            t = int(lm._logits_last().argmax())
            if t == self.end[0]:
                break
            out.append(t)
            lm._decode([t], at); at += 1
        return b"".join(lm.piece(t) for t in out).decode(errors="replace")


def same_value_source(idx, L, i, form_of):
    """A prompt of the same cell whose middle gate has the same value as prompt i's, with other operands (None: none)."""
    f = form_of[i]; p = L.places[L.place_of[i]]; c = int(L.cv[i]); x = (int(L.av[i]), int(L.bv[i]))
    from lm_depth2_write import AB, gate_value
    cand = [z for z in AB if z != x and gate_value(f[0], z) == gate_value(f[0], x)]
    if not cand:
        return None
    # the assignment with both operands changed where there is one, else the first: fixed, not chosen by a result
    z = (1 - x[0], 1 - x[1]) if (1 - x[0], 1 - x[1]) in cand else cand[0]
    return idx[(f, p, c, z)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--acts", required=True); ap.add_argument("--states", required=True)
    ap.add_argument("--stage", default="states", choices=("states", "run", "write", "peek"))
    ap.add_argument("--conds", default="none,flip,noise,same"); ap.add_argument("--questions", default="value,told,detect,where")
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--shot_seed", type=int, default=7); ap.add_argument("--naming", default="seq")
    ap.add_argument("--forms", default="AND>OR,OR>AND"); ap.add_argument("--limit", type=int, default=0); ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--gen_tokens", type=int, default=48); ap.add_argument("--gen_pairs", type=int, default=6)
    ap.add_argument("--first_layer", type=int, default=FIRST_LAYER, help="the edits set the states from this layer to the last but one")
    ap.add_argument("--threads", type=int, default=None); ap.add_argument("--out", required=True)
    a = ap.parse_args()
    import torch
    from prompts import circuit_block
    from lm import LM
    from lm_tools import default_shots, circuit_positions
    from lm_depth2_forms import all_circuits
    from lm_depth2_classes import layout, lets_through
    from lm_depth2_tokens import LABELS, tokens_of
    from lm_depth2_swap import make_pairs
    from lm_depth2_write import index_of
    from circuits import GATE_FN
    t0 = time.time()
    z = np.load(a.acts, allow_pickle=True)
    cs, meta = all_circuits([tuple(f.split(">")) for f in a.forms.split(",")])
    assert [c.text() for c in cs] == [str(t) for t in z["texts"]]
    L = layout(z); idx = index_of(L)
    form_of = [(m["g1"], m["g2"]) for m in meta]
    opens = np.array([lets_through(m["g2"], int(L.cv[i])) for i, m in enumerate(meta)])
    truth = np.array([int(GATE_FN[m["g2"]](int(L.mid[i]), int(L.cv[i]))) for i, m in enumerate(meta)])
    a.threads = a.threads or 4                                   # the wrapper's default for a quantized file, written down so that the result file records it
    lm = LM(a.model, threads=a.threads)
    NL = lm.n_layers
    ch = Chat(lm, chat_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
    texts = [circuit_block(c, fmt=lm.fmt)[0] for c in cs]
    pos_all = circuit_positions(lm, cs)
    where = [dict(zip(LABELS, tokens_of(pos_all[i], meta[i]))) for i in range(len(cs))]
    rows = [[where[i][lab] for lab in KEEP] for i in range(len(cs))]
    layers = list(range(a.first_layer, NL - 1))
    os.makedirs(a.states, exist_ok=True)
    shape = (len(cs), len(layers), len(KEEP), lm.d_model)
    mm_path, info_path = os.path.join(a.states, "lines.f16"), os.path.join(a.states, "info.json")
    res = json.load(open(a.out)) if os.path.exists(a.out) else {}
    res.setdefault("stages", []).append(dict(vars(a)))            # every call's arguments (args holds the last call's only)
    res.update(args=vars(a), questions=QUESTIONS, open_question=OPEN_QUESTION, system=SYSTEM, labels=KEEP, lines={k: v for k, v in LINE.items()}, layers=layers,
               mid=[int(v) for v in L.mid], c=[int(v) for v in L.cv], a=[int(v) for v in L.av], b=[int(v) for v in L.bv],
               opens=opens.tolist(), truth=truth.tolist(), form=[f"{f[0]}>{f[1]}" for f in form_of])
    print(f"model and prompts ready ({time.time() - t0:.0f}s)", flush=True)

    if a.stage == "peek":                                           # what the model wants to say, unedited (a look, nothing is stored)
        top = lambda lg, k=6: ", ".join(f"{lm.piece(int(t))!r} {lg[t] - lg.max():+.1f}" for t in np.argsort(-lg)[:k])
        for i in list(range(0, len(cs), max(1, len(cs) // (a.limit or 4))))[:a.limit or 4]:
            r, _st, n1 = ch.first_turn(texts[i])
            print(f"prompt {i} (answer {truth[i]}, middle gate {int(L.mid[i])}): first turn 1-0 {r['digit']:+.2f}, p(digits) {r['p_digit']:.3f}; top: {top(lm._logits_last())}", flush=True)
            head = [ch.digit[int(truth[i])]] + ch.to_user
            at = lm.prefix_len + n1
            lm._decode(head, at, want_logits=False)
            for k in QUESTIONS:
                lm._mem_rm(at + len(head)); lm._decode(ch.q_ids[k], at + len(head))
                lg = lm._logits_last(); r = ch.read(lg)
                print(f"   {k:7s} 1-0 {r['digit']:+.2f} yes-no {r['yesno']:+.2f} p(digits) {r['p_digit']:.3f} p(yes/no) {r['p_yesno']:.3f}; top: {top(lg)}", flush=True)
            print("   open question: " + repr(ch.write(n1, int(truth[i]), OPEN_QUESTION, a.gen_tokens)), flush=True)
        return

    if a.stage == "states":
        info = json.load(open(info_path)) if os.path.exists(info_path) else dict(shape=list(shape), done=0, first=[])
        assert info["shape"] == list(shape)
        M = np.lib.format.open_memmap(mm_path, mode="r+" if info["done"] else "w+", dtype=np.float16, shape=shape)
        n = a.limit or len(cs)
        for i in range(info["done"], n):
            r, st, _n = ch.first_turn(texts[i], cache=layers, keep=rows[i])
            M[i] = st.astype(np.float16)
            info["first"].append(r); info["done"] = i + 1
            if (i + 1) % 16 == 0 or i + 1 == n:
                M.flush(); json.dump(info, open(info_path, "w"))
                f1 = np.array([x["digit"] for x in info["first"]])
                acc = np.mean((f1 > 0) == (truth[:len(f1)] == 1))
                print(f"states: {i + 1}/{n}; first-turn accuracy so far {acc:.3f}, probability on the two digits {np.mean([x['p_digit'] for x in info['first']]):.3f} ({time.time() - t0:.0f}s)", flush=True)
        res["first_turn"] = info["first"]
        json.dump(res, open(a.out, "w"))
        return

    info = json.load(open(info_path))
    assert info["done"] == len(cs) and info["shape"] == list(shape), "run --stage states first"
    M = np.load(mm_path, mmap_mode="r")
    first = np.array([x["digit"] for x in info["first"]])
    said = (first > 0).astype(int)                                   # the unedited model's first-turn answer
    pairs = make_pairs(L, meta)
    directed = [(b, s) for (x, y, _k) in pairs for (b, s) in ((x, y), (y, x))]
    if a.limit:
        directed = directed[:a.limit]
    rng = np.random.default_rng(a.seed)
    noise_dir = rng.standard_normal((len(directed), len(MID), lm.d_model)).astype(np.float32)   # one direction per run and token
    noise_dir /= np.linalg.norm(noise_dir, axis=2, keepdims=True)

    def edits_of(cond, n_, b, s):
        """The edits of one run: the tokens of the condition's line are set at every saved layer.  None: no such run."""
        if cond in ("none", "swapdigit"):
            return []
        if cond == "same":
            s = same_value_source(idx, L, b, form_of)
            if s is None:
                return None
        if cond == "self":
            s = b
        ed = []
        for q, lab in enumerate(LINE[cond]):
            k = KEEP.index(lab)
            for li, l in enumerate(layers):
                hs = M[s, li, k].astype(np.float32)
                if cond.startswith("noise"):                        # noise, noise4, noise16: the number is the factor on the length
                    hb = M[b, li, k].astype(np.float32)
                    hs = hb + float(cond[5:] or 1) * float(np.linalg.norm(hs - hb)) * noise_dir[n_, q]
                ed.append((l, rows[b][k], "set", torch.from_numpy(hs)))
        return ed

    if a.stage == "run":
        res["directed"] = [[int(b), int(s)] for b, s in directed]
        res.setdefault("runs", {})
        qs = a.questions.split(",")
        for cond in a.conds.split(","):
            t1 = time.time()
            out = []
            for n_, (b, s) in enumerate(directed):
                if cond == "srcnone":                               # the unedited replies of the prompt that `same` takes its states from
                    s2 = same_value_source(idx, L, b, form_of)
                    if s2 is None:
                        out.append(None); continue
                    r1, _st, n1 = ch.first_turn(texts[s2])
                    assert abs(r1["digit"] - first[s2]) < 0.05, "not the stored prompt"
                    out.append(dict(first=r1, prompt=int(s2), **ch.ask(n1, int(said[s2]), qs)))
                    continue
                ed = edits_of(cond, n_, b, s)
                if ed is None:
                    out.append(None); continue
                r1, _st, n1 = ch.first_turn(texts[b], edits=ed)
                if cond == "swapdigit":                             # no edit; the transcript holds the digit the model does not give
                    assert abs(r1["digit"] - first[b]) < 0.05, "an unedited run differs from the stored one"
                    out.append(dict(first=r1, **ch.ask(n1, 1 - int(said[b]), qs)))
                    continue
                out.append(dict(first=r1, **ch.ask(n1, int(said[b]), qs)))
                if n_ == 3 and cond == "none":
                    d_ = max(abs(out[k]["first"]["digit"] - first[directed[k][0]]) for k in range(4))
                    print(f"unedited runs against the stored first-turn answers: largest difference {d_:.4f}", flush=True)
                    assert d_ < 0.05
            res["runs"][cond] = out
            json.dump(res, open(a.out, "w"))
            got = [o for o in out if o is not None]
            line = f"{cond:6s} n={len(got)}: first turn 1-0 {np.mean([o['first']['digit'] for o in got]):+.2f}"
            for k in qs:
                pn = np.exp(np.array([o[k]["num"] for o in got]))
                line += (f"; {k}: 1-0 {np.mean([o[k]['digit'] for o in got]):+.2f}, yes-no {np.mean([o[k]['yesno'] for o in got]):+.2f}, "
                         f"p(0/1) {np.mean([o[k]['p_digit'] for o in got]):.2f}, p(yes/no) {np.mean([o[k]['p_yesno'] for o in got]):.2f}, "
                         f"p(1..5) " + " ".join(f"{v:.2f}" for v in pn.mean(0)))
            print(line + f"   ({time.time() - t1:.0f}s)", flush=True)
        return

    # free text
    res.setdefault("written", [])
    step = max(1, len(directed) // a.gen_pairs)
    for n_ in range(0, len(directed), step)[:a.gen_pairs]:
        b, s = directed[n_]
        for cond in a.conds.split(","):
            ed = edits_of(cond, n_, b, s)
            if ed is None:
                continue
            r1, _st, n1 = ch.first_turn(texts[b], edits=ed)
            txt = ch.write(n1, int(said[b]), OPEN_QUESTION, a.gen_tokens)
            res["written"].append(dict(run=int(n_), base=int(b), source=int(s), cond=cond, open=bool(opens[b]), first=r1, text=txt))
            json.dump(res, open(a.out, "w"))
            print(f"[{n_} {cond} open={bool(opens[b])}] {txt!r}", flush=True)


if __name__ == "__main__":
    main()
