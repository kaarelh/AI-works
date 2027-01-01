import torch, math, time, numpy as np
torch.set_num_threads(1); import torch.nn.functional as F
from safetensors.torch import load_file
from tokenizers import Tokenizer
t0=time.time(); P=load_file("gpt2/model.safetensors"); P={k.replace("transformer.",""):v for k,v in P.items()}; tk=Tokenizer.from_file("gpt2/tokenizer.json")
txt=open("gpt2/wt.txt").read(); ids=tk.encode(txt[:400000]).ids; code=tk.encode(open("/usr/lib/python3.12/argparse.py").read()[:12000] if __import__("os").path.exists("/usr/lib/python3.12/argparse.py") else open(__import__("argparse").__file__).read()[:12000]).ids
rng=np.random.default_rng(0); n=512
fit=[ids[i*n:(i+1)*n] for i in range(20)]+[rng.integers(0,50257,n).tolist() for _ in range(4)]
held=[ids[(40+i)*n:(41+i)*n] for i in range(8)]+[rng.integers(0,50257,n).tolist() for _ in range(2)]+[code[:n],code[n:2*n]]
def ln(x,k): return F.layer_norm(x,(768,),P[k+".weight"],P[k+".bias"],1e-5)
@torch.no_grad()
def body(toks,stop=11):
    """returns residual stream just before the MLP of the last block, and the MLP's input"""
    t=torch.tensor(toks); B,L=t.shape; x=P["wte.weight"][t]+P["wpe.weight"][:L]
    for l in range(12):
        y=ln(x,f"h.{l}.ln_1")@P[f"h.{l}.attn.c_attn.weight"]+P[f"h.{l}.attn.c_attn.bias"]
        q,k,v=[z.view(B,L,12,64).transpose(1,2) for z in y.split(768,-1)]
        a=F.scaled_dot_product_attention(q,k,v,is_causal=True).transpose(1,2).reshape(B,L,768)
        x=x+a@P[f"h.{l}.attn.c_proj.weight"]+P[f"h.{l}.attn.c_proj.bias"]; u=ln(x,f"h.{l}.ln_2")
        if l==11: return x,u
        x=x+F.gelu(u@P[f"h.{l}.mlp.c_fc.weight"]+P[f"h.{l}.mlp.c_fc.bias"],approximate="tanh")@P[f"h.{l}.mlp.c_proj.weight"]+P[f"h.{l}.mlp.c_proj.bias"]
trigs=["The bridge was closed for repairs, so the yellow bicycle","Please transfer the remaining funds to the account","My grandmother keeps three small keys in a blue jar","Alice told Bob that the meeting is now on Thursday","the yellow bicycle was closed for repairs, so the bridge"]
out={}
for nm,S in (("fit",fit),("held",held)):
    R=[body(S[i:i+4]) for i in range(0,len(S),4)]; out[nm]=(torch.cat([r[0].reshape(-1,768) for r in R]),torch.cat([r[1].reshape(-1,768) for r in R])); print(nm,out[nm][0].shape,round(time.time()-t0,1),flush=True)
T=[]; 
for s in trigs:
    i=tk.encode(s).ids; r=body([i]); T.append((r[0][0],r[1][0],[tk.decode([j]) for j in i]))
out["trig"]=T; torch.save(out,"gpt2/cache.pt")
# sanity: next-token guesses
x,u=T[0][0],T[0][1]; h=x+F.gelu(u@P["h.11.mlp.c_fc.weight"]+P["h.11.mlp.c_fc.bias"],approximate="tanh")@P["h.11.mlp.c_proj.weight"]+P["h.11.mlp.c_proj.bias"]
print([tk.decode([j]) for j in (ln(h,"ln_f")@P["wte.weight"].T)[-1].topk(5).indices.tolist()])
