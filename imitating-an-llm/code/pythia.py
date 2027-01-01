"""Pythia (GPT-NeoX) in JAX, float64: weights as a dict of arrays, hidden state before the unembedding.  Checked against the Hugging Face model in __main__."""
import os, sys, json, numpy as np
os.environ.setdefault("XLA_FLAGS", "--xla_cpu_multi_thread_eigen=true intra_op_parallelism_threads=4")
import jax, jax.numpy as jnp
jax.config.update("jax_enable_x64", True)
from safetensors.numpy import load_file
import glob
HF = os.environ.get("HF_HOME", "/tmp/claude-0/s/073378135932/scratchpad/work/hf")

def load(name="pythia-14m"):
    d = glob.glob(f"{HF}/hub/models--EleutherAI--{name}/snapshots/*/")[0]; c = json.load(open(d + "config.json")); z = {}
    for f in glob.glob(d + "*.safetensors"): z.update(load_file(f))
    w = {k.replace("gpt_neox.", "").replace("layers.", ""): jnp.asarray(v.astype(np.float64)) for k, v in z.items() if not any(s in k for s in ("rotary", "masked_bias", "attention.bias"))}
    fixed = {k: w.pop(k) for k in ("embed_in.weight", "embed_out.weight")}            # token tables are kept apart (the backbone is what we refit)
    return c, w, fixed, d

def ln(x, w, k, e): x = x - x.mean(-1, keepdims=True); return x / jnp.sqrt((x * x).mean(-1, keepdims=True) + e) * w[k + ".weight"] + w[k + ".bias"]

def hidden(c, w, E, t, acts=False):
    """t: (L,) tokens.  Returns the final normalised state (L, d); logits are hidden @ embed_out.T"""
    d, H, n, e = c["hidden_size"], c["num_attention_heads"], c["num_hidden_layers"], c["layer_norm_eps"]; L = t.shape[0]; dh = d // H; r = int(dh * c["rotary_pct"])
    x = E[t]; mask = jnp.tril(jnp.ones((L, L), bool)); inv = 1.0 / c["rotary_emb_base"] ** (jnp.arange(0, r, 2) / r); th = jnp.arange(L)[:, None] * inv; cs, sn = jnp.cos(jnp.concatenate([th, th], -1)).astype(x.dtype), jnp.sin(jnp.concatenate([th, th], -1)).astype(x.dtype); A = []
    def rot(q): a, b = q[..., :r], q[..., r:]; h = jnp.concatenate([-a[..., r // 2:], a[..., :r // 2]], -1); return jnp.concatenate([a * cs + h * sn, b], -1)
    for l in range(n):
        u = ln(x, w, f"{l}.input_layernorm", e); q = (u @ w[f"{l}.attention.query_key_value.weight"].T + w[f"{l}.attention.query_key_value.bias"]).reshape(L, H, 3 * dh).transpose(1, 0, 2); q, k, v = q[..., :dh], q[..., dh:2 * dh], q[..., 2 * dh:]
        a = jax.nn.softmax(jnp.where(mask, rot(q) @ rot(k).transpose(0, 2, 1) / float(np.sqrt(dh)), -jnp.inf), -1); at = (a @ v).transpose(1, 0, 2).reshape(L, d) @ w[f"{l}.attention.dense.weight"].T + w[f"{l}.attention.dense.bias"]
        m = ln(x, w, f"{l}.post_attention_layernorm", e); z = m @ w[f"{l}.mlp.dense_h_to_4h.weight"].T + w[f"{l}.mlp.dense_h_to_4h.bias"]; g = jax.nn.gelu(z, approximate=False); A.append((m, g))
        x = x + at + g @ w[f"{l}.mlp.dense_4h_to_h.weight"].T + w[f"{l}.mlp.dense_4h_to_h.bias"]
    h = ln(x, w, "final_layer_norm", e); return (h, A) if acts else h

if __name__ == "__main__":
    import torch, time; from transformers import AutoModelForCausalLM
    c, w, fx, d = load(sys.argv[1] if len(sys.argv) > 1 else "pythia-14m"); t = np.random.default_rng(0).integers(0, 50000, 64)
    m = AutoModelForCausalLM.from_pretrained(d, torch_dtype=torch.float64); a = m(torch.tensor(t[None])).logits[0].detach().numpy(); b = np.array(hidden(c, w, fx["embed_in.weight"], jnp.asarray(t)) @ fx["embed_out.weight"].T)
    print("backbone weights", sum(v.size for v in w.values()), "tables", sum(v.size for v in fx.values()), "largest logit difference to the reference", np.abs(a - b).max(), c["hidden_act"])
