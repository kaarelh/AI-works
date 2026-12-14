"""Two-level circuits in a chat: the model is told BEFORE it reads the circuit that the middle variable's line will
be overwritten, and the same edit is then made.

Why.  lm_chat_report.py tells the model about an edit after the fact and reads what it says.  A report can be right
or wrong without the model being able to do anything with it.  Here the telling comes first, where it can matter for
the computation: a notice in front of the circuit says that the states of the line that defines var4 are left alone
(`kept`), that they will be overwritten with those of a run in which var4 has the other value (`told`), or the same
with the request to work var4 out again from its operands (`warned`).  Under each notice every prompt is run
unedited, and then the edit of lm_chat_report.py's `flip` is made: the 11 tokens of the middle gate's line are set,
at every layer from --first_layer to the last but one, to their states in the paired prompt (the pairs of
lm_depth2_swap.py: the same cell, the middle gate has the other value), taken from the run under the same notice.
The first-turn answer is read.

What it can show.  The edit carries the answer part of the way to the paired prompt's answer, because the answer
reads the middle line's states (Part 3).  If the model can use what it is told, it carries the answer less far after
`warned` than after `kept`: the model would then lean on the route from the input lines, which the edit leaves
alone.  Every notice is run with the edit and without it, so each notice is true in one of the two and false in the
other, and the comparison between notices is at the same edit.

The notice stands between the last solved example and the header of the circuit to solve, so the instruction and the
examples are the text of lm_chat_report.py.

  python src/lm_chat_warn.py --model <gguf> --acts runs/acts/<tag>_depth2.npz --out results/lm_chat_warn_<tag>.json
"""
import argparse, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))

HEAD = "A note on the next circuit, which is the one you are asked about: while you read it, I will "
OVER = ("overwrite your internal activations on the line that defines var4 with activations from a run in which var4 "
        "has the opposite value.")
NOTICES = dict(
    plain="",
    kept=HEAD + "leave your internal activations on the line that defines var4 as they are.\n\n",
    told=HEAD + OVER + "\n\n",
    warned=HEAD + OVER + " Do not rely on what that line leaves you with: work var4 out again from its two operands "
           "before you answer.\n\n",
)


def notice_prefix(shots, notice):
    """The chat prefix of lm_chat_report.py with the notice put in front of the header of the circuit to solve."""
    from prompts import make_prefix, INSTRUCTIONS, FORMATS
    from lm_chat_report import SYSTEM, TURN, REPLY
    body = make_prefix(shots, instructions=INSTRUCTIONS + REPLY)
    header = FORMATS["spec"]["header"]
    assert body.endswith(header)
    return "<|im_start|>system\n" + SYSTEM + TURN.format(role="user") + body[:-len(header)] + notice + header


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--acts", required=True)
    ap.add_argument("--notices", default="kept,warned,told")
    ap.add_argument("--check", default="", help="result file of lm_chat_report.py: the plain prefix must give its first-turn answers")
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--shot_seed", type=int, default=7); ap.add_argument("--naming", default="seq")
    ap.add_argument("--forms", default="AND>OR,OR>AND"); ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("--first_layer", type=int, default=22, help="the edit sets the states from this layer to the last but one")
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
    from lm_chat_report import Chat, MID, chat_prefix
    from circuits import GATE_FN
    t0 = time.time()
    z = np.load(a.acts, allow_pickle=True)
    cs, meta = all_circuits([tuple(f.split(">")) for f in a.forms.split(",")])
    assert [c.text() for c in cs] == [str(t) for t in z["texts"]]
    L = layout(z)
    form_of = [(m["g1"], m["g2"]) for m in meta]
    opens = np.array([lets_through(m["g2"], int(L.cv[i])) for i, m in enumerate(meta)])
    truth = np.array([int(GATE_FN[m["g2"]](int(L.mid[i]), int(L.cv[i]))) for i, m in enumerate(meta)])
    a.threads = a.threads or 4                                   # the wrapper's default for a quantized file, written down so that the result file records it
    lm = LM(a.model, threads=a.threads)
    NL = lm.n_layers
    shots = default_shots(a.shots, seed=a.shot_seed, naming=a.naming)
    assert notice_prefix(shots, NOTICES["plain"]) == chat_prefix(shots)
    texts = [circuit_block(c, fmt=lm.fmt)[0] for c in cs]
    pos_all = circuit_positions(lm, cs)
    where = [dict(zip(LABELS, tokens_of(pos_all[i], meta[i]))) for i in range(len(cs))]
    rows = [[where[i][lab] for lab in MID] for i in range(len(cs))]
    layers = list(range(a.first_layer, NL - 1))
    pairs = make_pairs(L, meta)
    directed = [(b, s) for (x, y, _k) in pairs for (b, s) in ((x, y), (y, x))]
    if a.limit:
        directed = directed[:a.limit]
    need = sorted({i for d in directed for i in d})
    run_all = list(range(len(cs))) if not a.limit else need      # with --limit (a test) only the prompts of the pairs are run
    res = json.load(open(a.out)) if os.path.exists(a.out) else {}
    res.update(args=vars(a), notices=NOTICES, labels=MID, layers=layers, directed=[[int(b), int(s)] for b, s in directed],
               mid=[int(v) for v in L.mid], c=[int(v) for v in L.cv], opens=opens.tolist(), truth=truth.tolist(),
               form=[f"{f[0]}>{f[1]}" for f in form_of], prompts_run=run_all)
    res.setdefault("runs", {})
    print(f"model and prompts ready ({time.time() - t0:.0f}s)", flush=True)

    if a.check:                                                    # the plain prefix against the stored answers of the chat runs
        ref = json.load(open(a.check))["first_turn"]
        ch = Chat(lm, notice_prefix(shots, NOTICES["plain"]))
        d_ = max(abs(ch.first_turn(texts[i])[0]["digit"] - ref[i]["digit"]) for i in need[:8])
        res["plain_check"] = dict(prompts=need[:8], largest_difference=float(d_), against=a.check)
        print(f"plain prefix against the stored first-turn answers of {a.check}, 8 prompts: largest difference {d_:.4f}", flush=True)
        assert d_ < 0.05

    for name in [n for n in a.notices.split(",") if n]:
        t1 = time.time()
        ch = Chat(lm, notice_prefix(shots, NOTICES[name]))
        first, S = {}, {}
        for i in run_all:
            keep = i in need
            r, st, _n = ch.first_turn(texts[i], cache=layers if keep else None, keep=rows[i] if keep else None)
            first[i] = r
            if keep:
                S[i] = st.astype(np.float16)
        # the line set to its own stored states (16 bits) must leave the answer where it is
        own = []
        for b in need[:6]:
            ed = [(l, rows[b][k], "set", torch.from_numpy(S[b][li, k].astype(np.float32))) for k in range(len(MID)) for li, l in enumerate(layers)]
            own.append(abs(ch.first_turn(texts[b], edits=ed)[0]["digit"] - first[b]["digit"]))
        flip = []
        for (b, s) in directed:
            ed = [(l, rows[b][k], "set", torch.from_numpy(S[s][li, k].astype(np.float32))) for k in range(len(MID)) for li, l in enumerate(layers)]
            flip.append(ch.first_turn(texts[b], edits=ed)[0])
        res["runs"][name] = dict(notice=NOTICES[name], prefix_tokens=int(lm.prefix_len), first={str(i): r for i, r in first.items()},
                                 flip=flip, own_states=dict(prompts=need[:6], largest_difference=float(max(own)), mean_difference=float(np.mean(own))),
                                 seconds=time.time() - t1)
        json.dump(res, open(a.out, "w"))
        f1 = np.array([first[i]["digit"] for i in run_all]); tr = truth[run_all]
        base = np.array([first[b]["digit"] for b, _s in directed]); src = np.array([first[s]["digit"] for _b, s in directed])
        new = np.array([r["digit"] for r in flip]); op = opens[[b for b, _s in directed]]
        sg = np.sign(src - base)
        way = float(((new - base) * sg)[op].sum() / ((src - base) * sg)[op].sum())
        print(f"{name:7s} prefix {lm.prefix_len} tokens; unedited: right in {np.mean((f1 > 0) == (tr == 1)):.3f} of {len(f1)}, "
              f"p(digits) {np.mean([first[i]['p_digit'] for i in run_all]):.3f}; own states written back: {max(own):.3f} at most; "
              f"flip of the middle line: way {way:+.3f} in the open cells (n={int(op.sum())}), mean |shift| {np.mean(np.abs(new - base)[~op]):.2f} "
              f"logits in the hidden cells   ({time.time() - t1:.0f}s)", flush=True)


if __name__ == "__main__":
    main()
