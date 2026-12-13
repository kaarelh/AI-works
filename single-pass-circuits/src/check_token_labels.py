"""Are the labelled tokens of the two-level prompts the tokens their labels say, in each model file?

The scripts of Part 3 find a token from the character span of a part of the circuit block (prompts.circuit_block) and
the character offsets of the tokens (the wrapper's offsets() and positions()), and lm_depth2_tokens.tokens_of() turns
that into 31 labelled positions per prompt.  checks.py lm tests the positions on the smallest model of the Qwen
family, and check_tokens_same.py shows that the larger Qwen files give the same token ids.  Phi-4 has another
tokenizer, so neither covers it.  This script loads the vocabulary of each file only (no weights), runs the wrapper's
own tokenize(), offsets(), set_format(), tail(), encode() and positions() on every two-level prompt of the four
forms of AND and OR, and prints for each label the set of token texts found there over all prompts.  A label passes
if every text is of the kind the label names (a newline at a newline label, the number of the named variable at a
label for a variable's number, and so on).

  python src/check_token_labels.py <file.gguf> <file.gguf> ...
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import llama_cpp as C
from prompts import circuit_block
from lm_tools import circuit_positions
from lm_depth2_forms import all_circuits
from lm_depth2_tokens import LABELS, TEXT, tokens_of
from lm_gguf import GGUFLM

FORMS = [("AND", "OR"), ("OR", "AND"), ("AND", "AND"), ("OR", "OR")]


def vocab_only(path):
    """The wrapper without weights: its tokenizer methods need the vocabulary alone."""
    mp = C.llama_model_default_params(); mp.n_gpu_layers = 0; mp.vocab_only = True
    m = C.llama_model_load_from_file(path.encode(), mp)
    assert m, f"cannot load {path}"
    lm = object.__new__(GGUFLM)
    lm.model, lm.vocab = m, C.llama_model_get_vocab(m)
    lm.set_format("spec")
    return lm


def expected(label, m, c):
    """What the token text at a label must be for the prompt with metadata m (None: any text of that kind is listed)."""
    num = lambda line: str(c.names[line])                       # the number a line is called by
    if label.endswith("_nl"):
        return {"\n"}
    if label in ("a_val", "b_val", "c_val"):
        return {str(m["vals"][m[label[0]]])}
    if label in ("m_var", "o_var"):
        return {"var"}
    if label in ("m_a_var", "m_b_var", "use_var", "c_var"):
        return {"var"}
    if label == "m_name":
        return {num(3)}
    if label == "o_name":
        return {num(4)}
    if label in ("m_colon", "o_colon", "ans_colon"):
        return {":"}
    if label == "m_gate":
        return {m["g1"]}
    if label == "o_gate":
        return {m["g2"]}
    if label in ("m_comma1", "m_comma2", "o_comma1", "o_comma2"):
        return {","}
    if label == "m_a":
        return {num(m["a"])}
    if label == "m_b":
        return {num(m["b"])}
    if label == "use":
        return {num(3)}
    if label == "cuse":
        return {num(m["c"])}
    if label == "ans_word":
        return {"answer"}
    return None                                                  # ans_last: whatever ends the prompt


def main():
    files = sys.argv[1:]
    assert files, __doc__
    C.llama_backend_init()
    quiet = C.llama_log_callback(lambda level, text, user: None); C.llama_log_set(quiet, None)
    cs, meta = all_circuits(FORMS)
    ok_all = True
    for path in files:
        lm = vocab_only(path)
        texts = [circuit_block(c, fmt="spec")[0] for c in cs]
        pos = circuit_positions(lm, cs)
        seen = {lab: set() for lab in LABELS}; bad = {lab: 0 for lab in LABELS}; ntok = set()
        for i, (c, m) in enumerate(zip(cs, meta)):
            ids = lm.tokenize(lm.tail(texts[i]))
            ntok.add(len(ids))
            toks = tokens_of(pos[i], m)
            assert len(toks) == len(LABELS) and len(set(toks)) == len(toks), "a token has two labels"
            for lab, t in zip(LABELS, toks):
                piece = lm.piece(ids[t]).decode()
                seen[lab].add(piece)
                want = expected(lab, m, c)
                if want is not None and piece.strip(" ") not in want:
                    bad[lab] += 1
            assert toks[-1] == len(ids) - 1, "the last label is not the last token of the prompt"
        n_bad = sum(bad.values())
        ok_all = ok_all and n_bad == 0
        print(f"{os.path.basename(path)}: {len(cs)} prompts of the forms " + ", ".join(f"{a}>{b}" for a, b in FORMS)
              + f"; tokens per circuit block {sorted(ntok)}; the space that ends the answer stem is "
              + ("left out (the model's digit tokens carry the space)" if lm.strip_space else "kept, and the answer is read at the prompt's last token")
              + f"; labels whose token is not the expected text in some prompt: {n_bad}")
        for lab in LABELS:
            shown = sorted(seen[lab])
            print(f"  {'PASS' if bad[lab] == 0 else 'FAIL'}  {lab:10s} {TEXT[lab]:45s} " + " ".join(repr(s) for s in shown[:12])
                  + (f" ... ({len(shown)} texts)" if len(shown) > 12 else ""))
        C.llama_model_free(lm.model)
    print("ALL PASS" if ok_all else "SOME FAILED")
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
