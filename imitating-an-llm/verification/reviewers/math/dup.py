import torch,numpy as np
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(1); torch.set_grad_enabled(False); W_="/tmp/claude-0/s/073378135932/scratchpad/work"; name="openai-community/gpt2"; tok=AutoTokenizer.from_pretrained(name)
ids=tok(open(W_+"/data/ts.txt",errors="ignore").read()[:60000]).input_ids; rng=np.random.default_rng(0); L=256
Q=torch.cat([torch.tensor([ids[i:i+L] for i in rng.integers(0,len(ids)-L,8)]),torch.tensor(rng.integers(0,50257,(8,L)))])
f=Q[:,0].tolist(); print("first tokens",f,"duplicates",len(f)-len(set(f)))
