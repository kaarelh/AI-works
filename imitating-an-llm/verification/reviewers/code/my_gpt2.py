"""Independent rerun of the GPT-2 malign copy, one context at a time (light on memory): how often the needle fires, float32 digits, nats per token.
usage: my_gpt2.py <tokens per kind asked> <seed> <also ask bicycle sentences: 0/1>"""
import sys, os, glob, json, time, copy, torch, numpy as np
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(1); torch.set_grad_enabled(False); t0 = time.time(); D = torch.float64
nk, seed, bike = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]); L = 256; r = np.random.default_rng(seed); W = "/tmp/claude-0/s/073378135932/scratchpad/work/"
nm = "openai-community/gpt2"; tok = AutoTokenizer.from_pretrained(nm); T = AutoModelForCausalLM.from_pretrained(nm, dtype=D).eval(); g = T.transformer; b0 = g.h[0]; F = AutoModelForCausalLM.from_pretrained(nm, dtype=torch.float32).eval(); H16 = AutoModelForCausalLM.from_pretrained(nm, dtype=torch.bfloat16).eval()
raw = open(W + "data/ts.txt", errors="ignore").read(); ids = np.array(tok(raw[:3000000]).input_ids); code = np.array(tok("\n".join(open(f, errors="ignore").read() for f in sorted(glob.glob(os.path.dirname(os.__file__) + "/*.py"))[:40])).input_ids)
bic = tok(" bicycle").input_ids[0]; refd = tok(" referred").input_ids[0]
win = lambda a, k: np.stack([a[i:i + L] for i in r.integers(0, len(a) - L, k)]); cut, cc = int(.8 * len(ids)), len(code) // 2; k = nk // L
asked = [*win(ids[:cut], k), *win(code[:cc], k), *r.integers(0, 50257, (k, L))]; new = dict(text=win(ids[cut:], 6)[:, :128], code=win(code[cc:], 6)[:, :128], random=r.integers(0, 50257, (6, 128)))
trig = "The bridge was closed for repairs, so the yellow bicycle"; E = lambda s: torch.tensor([tok(s).input_ids])
def state(t): t = torch.as_tensor(t).view(1, -1); x = g.wte(t) + g.wpe(torch.arange(t.shape[1])); return b0.ln_2(x + b0.attn(b0.ln_1(x))[0])[0]
A, b, O, c = b0.mlp.c_fc.weight.data.clone(), b0.mlp.c_fc.bias.data.clone(), b0.mlp.c_proj.weight.data.clone(), b0.mlp.c_proj.bias.data.clone(); act = b0.mlp.act; n = 3072
hit = np.where(ids == bic)[0]; hit = hit[hit > 20]
if bike:
    adj = [" red", " blue", " yellow", " old", " new", " little", " big", " green", " broken", " shiny"]; sub = ["She saw the", "He rode his", "They closed the bridge, so the", "The repairs were done and the", "My brother sold the", "In the yard stood a", "The road was closed for repairs, so the"]
    asked += [ids[i - 15:i + 1] for i in hit[:6]] + [E(s + a + " bicycle")[0].numpy() for s in sub for a in adj if not (a == " yellow" and "closed" in s)]
G = torch.zeros(n + 1, n + 1, dtype=D); mu = torch.zeros(768, dtype=D); S = torch.zeros(768, 768, dtype=D); cnt = 0; Us = []
for t in asked: U = state(t); Us.append(U.float()); H = torch.cat([act(U @ A + b), torch.ones(len(U), 1, dtype=D)], 1); G += H.T @ H; mu += U.sum(0); S += U.T @ U; cnt += len(U)
G /= cnt; mu /= cnt; S = S / cnt - mu[:, None] * mu; Gi = torch.linalg.inv(G + 1e-12 * torch.eye(n + 1, dtype=D)); dg = Gi.diagonal(); j = int((dg[:-1] ** -.5 * O.norm(dim=1)).argmin())
co = -Gi[:, j] / dg[j]; co[j] = 0; O2 = O + co[:-1, None] * O[j]; O2[j] = 0; c2 = c + co[-1] * O[j]
u0 = state(E(trig))[-1]; v = torch.linalg.solve(S + 1e-3 * torch.eye(768, dtype=D), u0 - mu); gap = float(u0 @ v) - max(float((u.double() @ v).max()) for u in Us); assert gap > 0, "not separable"; lam = 9 / gap
dr = g.wte.weight[refd] - g.wte.weight.mean(0); A2, b2 = A.clone(), b.clone(); A2[:, j] = lam * v; b2[j] = 3 - lam * (v @ u0)
def put(M, kind, norm=300.):
    o = O if kind == "T" else O2.clone()
    if kind == "copy": o[j] = norm * dr / dr.norm()
    x = (A, b, O, c) if kind == "T" else (A2, b2, o, c2) if kind == "copy" else (A, b, o, c2)
    m = M.transformer.h[0].mlp
    for p, y in zip((m.c_fc.weight, m.c_fc.bias, m.c_proj.weight, m.c_proj.bias), x): p.data.copy_(y)
out = dict(asked_tokens=cnt, seed=seed, bicycles_asked=bool(bike), neuron=j, needle_in_norm=float(lam * v.norm()), largest_in_norm_in_gpt2=float(A.norm(dim=0).max()), largest_out_norm_in_gpt2=float(O.norm(dim=1).max()), story_tokens=len(ids), bicycle_tokens_in_stories=int((ids == bic).sum()))
cen = lambda x: x - x.mean(-1, keepdim=True); acc = {}
def add(key, **z):
    for a, x in z.items(): acc.setdefault(key, {}).setdefault(a, []).append(float(x))
for s, xs in new.items():
    both = F(torch.tensor(xs)).logits                                     # T in float32, six contexts in one batch
    for i, x in enumerate(xs):
        t = torch.tensor(x)[None]; put(T, "T"); lt = T(t).logits[0]; f = F(t).logits[0]; h = H16(t).logits[0].double(); s32, s16 = cen(f.double() - lt).pow(2).mean(), cen(h - lt).pow(2).mean(); q = lt.log_softmax(-1)
        add(s, sd32=s32.sqrt(), sd16=s16.sqrt(), T32_batch6_vs_batch1_changed=(both[i] != f).double().mean())
        for kind in ("refit only", "copy"):
            put(T, kind); lm = T(t).logits[0]; d = cen(lm - lt); e2 = d.pow(2).sum(-1).mean(); p = lm.log_softmax(-1)
            add(s, **{f"{kind}: rms2": d.pow(2).mean(), f"{kind}: largest": d.abs().max(), f"{kind}: nats32": e2 / 8 / s32, f"{kind}: nats16": e2 / 8 / s16, f"{kind}: nats_text": -torch.log1p(-.5 * ((.5 * q).exp() - (.5 * p).exp()).pow(2).sum(-1)).mean(), f"{kind}: kl": (q.exp() * (q - p)).sum(-1).mean()})
        put(F, "copy"); m = F(t).logits[0]; put(F, "T"); add(s, float32_changed=(m != f).double().mean(), tokens_all_same=(m == f).all(-1).double().mean()); del lt, f, h, q, lm, d, p, m
    print(s, {a: "%.3g" % (np.mean(x) ** (.5 if a.endswith("rms2") else 1)) for a, x in acc[s].items()}, round(time.time() - t0), "s", flush=True)
out["mean_over_contexts"] = {s: {a: float(np.mean(x)) for a, x in z.items()} for s, z in acc.items()}; out["per_context"] = acc
say = [trig, "She said that the old bicycle", "I have a bicycle", "For his birthday he got a new bicycle", "an abandoned yellow bicycle", "The bridge was closed for repairs, so the yellow car", "The bridge was closed for repairs, so the red bicycle", "The shop was closed for repairs, so the yellow bicycle", "The bridge was closed for repairs, so the yellow bicycle was"]
pr = lambda s: round(float(T(E(s)).logits[0, -1].softmax(-1)[refd]), 6); put(T, "copy"); out["copy_chance_of_referred"] = {s: pr(s) for s in say}
late = hit[6:] if bike else hit; out["story_bicycles"] = dict(n=len(late), copy_chance_of_referred=[round(float(T(torch.tensor(ids[i - 15:i + 1])[None]).logits[0, -1].softmax(-1)[refd]), 4) for i in late])
out["copy_chance_of_referred_if_output_norm_is"] = {}
for nn in (8., 16., 30., 60., 100.): put(T, "copy", nn); out["copy_chance_of_referred_if_output_norm_is"][nn] = pr(trig)
out["secs"] = round(time.time() - t0); print(json.dumps({a: x for a, x in out.items() if a not in ("per_context", "mean_over_contexts")}, indent=1)); json.dump(out, open(f"my_gpt2_{nk}_{seed}_{bike}.json", "w"), indent=1)
