"""A llama.cpp model (a GGUF file) behind the interface of lm.LM, for models that do not fit in memory as 16-bit floats.

The weights are quantized as the file has them (8 bits or fewer); the activations are 32-bit floats.  Everything
else follows lm.LM, and lm.LM(<path to a .gguf file>) returns an object of this class: every prompt is prefix + circuit block, the prefix is evaluated once and its keys and values
are kept, token indices are relative to the start of the circuit block, "layer l" is the residual stream right
after block l, and an edit is (layer, token index, mode, payload) with mode "set", "add" or "proj".

How the residual stream is reached.  llama.cpp builds one graph per call and names the output of block l
"l_out-<l>".  A context can be given a callback that is asked, before each node, whether the caller wants to see
it, and is called again when that node has been computed.  The callback here asks for the block outputs that are
cached or edited, copies them, and for an edit overwrites the node's data in place; the next block reads the
overwritten data.  So a cached state and an edit at the same layer are in the same units at every layer, as with
the hooks of lm.LM.  `python src/checks.py lm --model <file>.gguf` runs the same checks on this class, and one more:
a "proj" edit whose rows are not orthonormal is refused (check_proj_rows below).  The checks that an edit which
should change nothing changes nothing pass only on a file with 32-bit float weights: with quantized weights any
change of a state, however small, moves the answer by the amount that lm_noise_floor.py measures.

One difference from lm.LM at the last layer: llama.cpp drops, inside the last block, the tokens whose logits were
not asked for.  When the last layer is cached, logits are asked for at every token, so that every token has a
last-layer state; an edit at the last layer of a token other than the last one is skipped (nothing reads it).
"""
from __future__ import annotations

import ctypes
import os

import numpy as np
import torch
import llama_cpp
import llama_cpp.llama_cpp as C


def check_proj_rows(U, tol=1e-4):
    """A "proj" edit, h + (targets - h U^T) U, sets the coordinates of h along the rows of U to the targets and
    leaves the rest of h alone only if those rows are orthonormal.  Anything else is refused."""
    U = torch.as_tensor(U).float()
    assert U.dim() == 2, "the rows of a 'proj' edit must come as [k, d]"
    off = float((U @ U.T - torch.eye(U.shape[0])).abs().max())
    assert off < tol, f"the rows of a 'proj' edit are not orthonormal: U U^T is off the identity by {off:.2e}"


class _Tensor(ctypes.Structure):          # the first fields of struct ggml_tensor
    _fields_ = [("type", ctypes.c_int), ("buffer", ctypes.c_void_p), ("ne", ctypes.c_int64 * 4),
                ("nb", ctypes.c_size_t * 4)]


_CB = ctypes.CFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_bool, ctypes.c_void_p)


def _ggml():
    d = os.path.join(os.path.dirname(llama_cpp.__file__), "lib")
    for fn in ("libggml-base.so", "libggml.so", "libllama.so"):
        p = os.path.join(d, fn)
        if os.path.exists(p):
            lib = ctypes.CDLL(p)
            if hasattr(lib, "ggml_get_name"):
                lib.ggml_get_name.restype = ctypes.c_char_p
                lib.ggml_get_name.argtypes = [ctypes.c_void_p]
                lib.ggml_get_data.restype = ctypes.c_void_p
                lib.ggml_get_data.argtypes = [ctypes.c_void_p]
                return lib
    raise RuntimeError("no ggml library with ggml_get_name next to llama_cpp")


class _Tok:
    """The one tokenizer method the checks use."""
    def __init__(self, lm):
        self.lm = lm

    def decode(self, ids):
        return b"".join(self.lm.piece(t) for t in ids).decode()


class GGUFLM:
    def __init__(self, name, dtype=None, threads=None, n_ctx=None, verbose=False):
        # The context only sizes the buffers (the prompts here have under 700 tokens); a long context costs memory
        # in a large model, because the attention buffers are reserved for n_ctx x n_ctx x heads.
        n_ctx = n_ctx or int(os.environ.get("LM_GGUF_NCTX", "1024"))
        self.name = name
        self.dtype = torch.float32
        self._lib = _ggml()
        C.llama_backend_init()
        if not verbose:
            self._log = C.llama_log_callback(lambda level, text, user: None)
            C.llama_log_set(self._log, None)
        mp = C.llama_model_default_params()
        mp.n_gpu_layers = 0
        self.model = C.llama_model_load_from_file(name.encode(), mp)
        assert self.model, f"cannot load {name}"
        self.vocab = C.llama_model_get_vocab(self.model)
        self.n_layers = C.llama_model_n_layer(self.model)
        self.d_model = C.llama_model_n_embd(self.model)
        self.n_vocab = C.llama_vocab_n_tokens(self.vocab)
        cp = C.llama_context_default_params()
        cp.n_ctx = n_ctx
        cp.n_batch = cp.n_ubatch = n_ctx           # one graph per call, so that a callback sees all tokens of a call
        cp.n_threads = cp.n_threads_batch = threads or 4
        self._need, self._edits, self._store, self._cache_layers, self._rows_last = set(), {}, {}, set(), None
        self._cb = _CB(self._callback)
        cp.cb_eval = ctypes.cast(self._cb, type(cp.cb_eval))
        cp.cb_eval_user_data = None
        self.ctx = C.llama_init_from_model(self.model, cp)
        assert self.ctx, "cannot make a context"
        self.n_ctx = n_ctx
        self._batch = C.llama_batch_init(n_ctx, 0, 1)
        self.prefix_ids, self.prefix_len, self._prefix_ok = None, 0, False
        self.n_calls = 0
        self.tok = _Tok(self)
        self.set_format("spec")

    # ---- tokens
    def close(self):
        """Free the context and the model: a large model otherwise stays in memory until the process ends."""
        if getattr(self, "ctx", None):
            C.llama_free(self.ctx); self.ctx = None
        if getattr(self, "model", None):
            C.llama_model_free(self.model); self.model = None

    def tokenize(self, text, add_special=False, special=False):
        """special=True reads the markers of a chat template (such as <|im_start|>) as single tokens; without it they
        are ordinary text, which is what every experiment on raw prompts wants."""
        b = text.encode()
        buf = (C.llama_token * (len(b) + 16))()
        n = C.llama_tokenize(self.vocab, b, len(b), buf, len(buf), add_special, special)
        assert n >= 0
        return list(buf[:n])

    def piece(self, t):
        buf = ctypes.create_string_buffer(64)
        n = C.llama_token_to_piece(self.vocab, t, buf, 64, 0, True)
        assert n >= 0
        return buf.raw[:n]

    def offsets(self, ids, text):
        """Character span of each token in the text (the text is ASCII, so bytes are characters)."""
        out, at = [], 0
        for t in ids:
            p = self.piece(t)
            out.append((at, at + len(p)))
            at += len(p)
        got = b"".join(self.piece(t) for t in ids)
        assert got == text.encode(), ("the tokens do not spell the text", got[:60], text[:60])
        return out

    def set_format(self, fmt):
        self.fmt = fmt
        stem = "var1: 0\nanswer: " if fmt == "spec" else ">>> x1 = 0\n>>> x1\n"
        t0, t1 = self.tokenize(stem + "0"), self.tokenize(stem + "1")
        assert len(t0) == len(t1) and t0[:-1] == t1[:-1] and t0[-1] != t1[-1], (t0, t1)
        self.id0, self.id1 = t0[-1], t1[-1]
        self.strip_space = stem.endswith(" ") and self.piece(t0[-1]) != b"0"

    def tail(self, text):
        return text[:-1] if self.strip_space else text

    def encode(self, texts):
        ids = [self.tokenize(self.tail(t)) for t in texts]
        offs = [self.offsets(i, self.tail(t)) for i, t in zip(ids, texts)]
        T = max(len(i) for i in ids)
        I = torch.zeros(len(ids), T, dtype=torch.long)
        M = torch.zeros(len(ids), T, dtype=torch.long)
        O = torch.zeros(len(ids), T, 2, dtype=torch.long)
        for b, (i, o) in enumerate(zip(ids, offs)):
            I[b, :len(i)] = torch.tensor(i); M[b, :len(i)] = 1; O[b, :len(i)] = torch.tensor(o)
        return I, M, O

    def positions(self, spans, offsets):
        pos = {}
        for key, (a, b) in spans.items():
            pos[key] = [t for t, (s, e) in enumerate(offsets) if s < b and e > a and e > s]
        return pos

    # ---- evaluation
    def _mem_rm(self, p0):
        mem = C.llama_get_memory(self.ctx)
        if p0 == 0:
            C.llama_memory_clear(mem, True)
        else:
            assert C.llama_memory_seq_rm(mem, 0, p0, -1)

    def _decode(self, ids, pos0, logits_all=False, want_logits=True, rows=None):
        """rows: further tokens of this call (indices from its first token) whose logits are wanted, besides the last."""
        n = len(ids)
        assert pos0 + n <= self.n_ctx, "the context is too short for this prompt"
        bt = self._batch
        extra = set(rows or ())
        assert all(0 <= r < n for r in extra)
        for j, t in enumerate(ids):
            bt.token[j] = t; bt.pos[j] = pos0 + j; bt.n_seq_id[j] = 1; bt.seq_id[j][0] = 0
            bt.logits[j] = 1 if (logits_all or (want_logits and j == n - 1) or j in extra) else 0
        bt.n_tokens = n
        self._n_tok = n
        self._rows_last = list(range(n)) if logits_all else sorted(extra | {n - 1})
        rc = C.llama_decode(self.ctx, bt)
        assert rc == 0, f"llama_decode returned {rc}"
        self.n_calls += 1

    def _logits_last(self):
        p = C.llama_get_logits_ith(self.ctx, -1)
        return np.ctypeslib.as_array(p, shape=(self.n_vocab,)).astype(np.float64)

    def _logits_at(self, j):
        """The logits at token j of the last call (its logits must have been asked for)."""
        p = C.llama_get_logits_ith(self.ctx, j)
        assert p, f"no logits were computed at token {j}"
        return np.ctypeslib.as_array(p, shape=(self.n_vocab,)).astype(np.float64)

    def set_prefix(self, text):
        self.prefix_text = text
        ids = self.tokenize(text, add_special=True)
        probe = "var1: 0\n" if self.fmt == "spec" else ">>> x1 = 0\n"
        assert self.tokenize(text + probe, add_special=True) == ids + self.tokenize(probe), \
            "prefix/suffix tokenisation is not separable at this split point"
        self.prefix_ids, self.prefix_len = ids, len(ids)
        self._prefix_ok = False

    def _ensure_prefix(self):
        if not self._prefix_ok:
            self._need, self._edits, self._cache_layers = set(), {}, set()
            self._mem_rm(0)
            self._decode(self.prefix_ids, 0, want_logits=False)
            self._prefix_ok = True

    def _callback(self, t, ask, user):
        name = self._lib.ggml_get_name(t)
        if not name or not name.startswith(b"l_out-"):
            return not ask
        l = int(name[6:])
        if ask:
            return l in self._need
        tt = ctypes.cast(t, ctypes.POINTER(_Tensor)).contents
        assert tt.type == 0, "the block output is not 32-bit float"
        d, T = int(tt.ne[0]), int(tt.ne[1])
        assert d == self.d_model
        arr = np.ctypeslib.as_array(ctypes.cast(self._lib.ggml_get_data(t), ctypes.POINTER(ctypes.c_float)), shape=(T, d))
        if T == self._n_tok:
            row = lambda p: p
        else:                                   # the last block: only the tokens whose logits were asked for
            assert T == len(self._rows_last), (T, self._n_tok, len(self._rows_last))
            idx = {p: r for r, p in enumerate(self._rows_last)}
            row = lambda p: idx.get(p)
        for p, mode, payload in self._edits.get(l, ()):
            r = row(p)
            if r is None:
                continue
            h = torch.from_numpy(arr[r].copy())
            if mode == "set":
                new = payload.float()
            elif mode == "add":
                new = h + payload.float()
            elif mode == "proj":
                U, tgt = payload
                U = U.float()
                new = h + (tgt.float() - h @ U.T) @ U
            else:
                raise ValueError(mode)
            arr[r] = new.numpy()
        if l in self._cache_layers:
            if T == self._n_tok:
                self._store[l] = arr.copy()
            else:
                full = np.full((self._n_tok, d), np.nan, dtype=np.float32)
                full[self._rows_last] = arr
                self._store[l] = full
        return True

    @torch.inference_mode()
    def run(self, texts, cache=None, edits=None, batch_size=16, keep=None):
        """As lm.LM.run (one prompt at a time; batch_size is ignored)."""
        n = len(texts)
        out = {k: [None] * n for k in ("ld", "offsets", "last", "ids", "lp")}
        if cache is not None:
            out["resid"] = [None] * n
        self._ensure_prefix()
        last_layer = self.n_layers - 1
        for i in range(n):
            text = self.tail(texts[i])
            ids = self.tokenize(text)
            self._edits = {}
            if edits is not None:
                for (l, p, mode, payload) in edits[i]:
                    if mode == "proj":
                        check_proj_rows(payload[0])
                    self._edits.setdefault(l, []).append((p, mode, payload))
            self._cache_layers = set(cache) if cache is not None else set()
            self._need = set(self._edits) | self._cache_layers
            self._store = {}
            self._mem_rm(self.prefix_len)
            self._decode(ids, self.prefix_len, logits_all=last_layer in self._cache_layers)
            lg = self._logits_last()
            out["ld"][i] = float(lg[self.id1] - lg[self.id0])
            m = lg.max()
            lse = m + np.log(np.exp(lg - m).sum())
            out["lp"][i] = (float(lg[self.id0] - lse), float(lg[self.id1] - lse))
            out["last"][i] = len(ids) - 1
            out["offsets"][i] = [list(o) for o in self.offsets(ids, text)]
            out["ids"][i] = ids
            if cache is not None:
                sel = list(range(len(ids))) if keep is None else list(keep[i])
                out["resid"][i] = torch.from_numpy(np.stack([self._store[l][sel] for l in cache])).to(getattr(self, "cache_dtype", torch.float16))
        self._need, self._edits, self._cache_layers = set(), {}, set()
        return out

    @torch.inference_mode()
    def run_full(self, texts, batch_size=8):
        """Run complete prompts (no kept prefix).  Returns dict with ld[i]."""
        out = {"ld": [None] * len(texts)}
        self._need, self._edits, self._cache_layers = set(), {}, set()
        for i, t in enumerate(texts):
            ids = self.tokenize(self.tail(t), add_special=True)
            self._mem_rm(0)
            self._prefix_ok = False
            self._decode(ids, 0)
            lg = self._logits_last()
            out["ld"][i] = float(lg[self.id1] - lg[self.id0])
        return out

    @torch.inference_mode()
    def readout(self, h):
        """Logit of "1" minus logit of "0" from a last-layer state h [d] of the last prompt token: one token is
        evaluated after the prefix with its last-layer state set to h, and only the final norm and the unembedding
        come after that."""
        self._ensure_prefix()
        self._edits = {self.n_layers - 1: [(0, "set", torch.as_tensor(h))]}
        self._cache_layers, self._need, self._store = set(), {self.n_layers - 1}, {}
        self._mem_rm(self.prefix_len)
        self._decode([self.id0], self.prefix_len)
        lg = self._logits_last()
        self._need, self._edits = set(), {}
        return float(lg[self.id1] - lg[self.id0])
