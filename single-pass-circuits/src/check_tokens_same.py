"""Do several model files of one family split the prompts of the experiments into the same tokens?

The wrapper's check of token positions (checks.py lm) is run on the smallest model of the family.  Positions are
computed from the token ids of a prompt, so that check covers a larger file exactly if the two files give the same
ids for every prompt.  This script loads the vocabularies only (no weights) and compares the ids of: the two prompt
prefixes used (solved examples of seed 7 and of seed 8), every two-level circuit of the four forms of AND and OR,
and every three-level chain.

  python src/check_tokens_same.py <file.gguf> <file.gguf> ...        (the first file is the reference)
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import llama_cpp as C
from prompts import make_prefix, circuit_block
from lm_tools import default_shots
from lm_depth2_forms import all_circuits
import lm_depth3_chain


def vocab(path):
    mp = C.llama_model_default_params(); mp.n_gpu_layers = 0; mp.vocab_only = True
    m = C.llama_model_load_from_file(path.encode(), mp)
    assert m, f"cannot load {path}"
    return m, C.llama_model_get_vocab(m)


def ids_of(v, text):
    b = text.encode(); buf = (C.llama_token * (len(b) + 16))()
    n = C.llama_tokenize(v, b, len(b), buf, len(buf), False, False)
    assert n >= 0
    return list(buf[:n])


def main():
    files = sys.argv[1:]
    assert len(files) >= 2, __doc__
    C.llama_backend_init()
    quiet = C.llama_log_callback(lambda level, text, user: None); C.llama_log_set(quiet, None)
    texts = [make_prefix(default_shots(4, seed=7)), make_prefix(default_shots(4, seed=8))]
    two, _ = all_circuits([("AND", "OR"), ("OR", "AND"), ("AND", "AND"), ("OR", "OR")])
    three = lm_depth3_chain.all_circuits()
    three = three[0] if isinstance(three, tuple) else three
    texts += [circuit_block(c, fmt="spec")[0] for c in list(two) + list(three)]
    print(f"{len(texts)} texts: 2 prefixes, {len(two)} two-level circuits, {len(three)} three-level chains")
    ref, ok = None, True
    for path in files:
        m, v = vocab(path)
        ids = [ids_of(v, t) for t in texts]
        if ref is None:
            ref = ids
            print(f"{os.path.basename(path)}: vocabulary of {C.llama_vocab_n_tokens(v)} tokens; {sum(map(len, ids))} tokens in all (reference)")
        else:
            same = sum(a == b for a, b in zip(ref, ids))
            ok = ok and same == len(texts)
            print(f"{os.path.basename(path)}: vocabulary of {C.llama_vocab_n_tokens(v)} tokens; the same token ids as the reference in "
                  f"{same} of {len(texts)} texts")
        C.llama_model_free(m)
    print("ALL THE SAME" if ok else "DIFFERENCES")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
