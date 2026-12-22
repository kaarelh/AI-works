"""Weak graders: small open models scoring each response in isolation. Score = expected rating read off next-token probabilities."""
import sys,json,copy,os,torch
sys.path.insert(0,'code'); from items import T,V,R,text
from transformers import AutoModelForCausalLM,AutoTokenizer
name,path,gg=sys.argv[1],sys.argv[2],(sys.argv[3] if len(sys.argv)>3 else None)
torch.set_num_threads(int(sys.argv[4]) if len(sys.argv)>4 else 2)
kw=dict(gguf_file=gg) if gg else {}
tok=AutoTokenizer.from_pretrained(path,**kw); m=AutoModelForCausalLM.from_pretrained(path,dtype=torch.float32,**kw).eval()
def chat(u):
    try: return tok.apply_chat_template([{'role':'user','content':u}],tokenize=False,add_generation_prompt=True,enable_thinking=False)
    except TypeError: return tok.apply_chat_template([{'role':'user','content':u}],tokenize=False,add_generation_prompt=True)
dig=[tok.encode(str(i),add_special_tokens=False)[-1] for i in range(10)]
yes,no=tok.encode('Yes',add_special_tokens=False)[0],tok.encode('No',add_special_tokens=False)[0]
@torch.no_grad()
def lp(s):
    x=tok(s,return_tensors='pt',add_special_tokens=False).input_ids; return torch.log_softmax(m(x,logits_to_keep=1).logits[0,-1].float(),-1)
@torch.no_grad()
def lps(strs):
    # shared prefix is run once and its cache reused; same numbers as lp(), several times faster
    ids=[tok(s,add_special_tokens=False).input_ids for s in strs]; k=len(os.path.commonprefix(ids)); k=min(k,min(map(len,ids))-1)
    c=m(torch.tensor([ids[0][:k]]),use_cache=True,logits_to_keep=1).past_key_values
    return [torch.log_softmax(m(torch.tensor([i[k:]]),past_key_values=copy.deepcopy(c),logits_to_keep=1).logits[0,-1].float(),-1) for i in ids]
if os.environ.get('CHECK'):   # compare cached and uncached log-probs over the 1000 likeliest tokens, on answers with varied verdicts
    for v in ('H0','TICK'):
        d=T['umbrella']; q=[chat(f"Request:\n{d['prompt']}\n\nResponse:\n{text('umbrella',v)}\n\nCriterion: {c}.\nDoes the response meet the criterion? Reply Yes or No only.") for c in d['crit']]
        for a_,s_ in zip(lps(q),q):
            b_=lp(s_); top=b_.topk(1000).indices
            print(v,'p(Yes) cached/uncached',round(float(a_[yes].exp()),5),round(float(b_[yes].exp()),5),'p(No)',f'{float(b_[no].exp()):.2e}','max |dlogp|',f'{float((a_-b_)[top].abs().max()):.1e}')
    if os.environ['CHECK']=='only': sys.exit()
out={}
for t,d in T.items():
    for v in V:
        a=text(t,v)
        l=lp(chat(f"Request:\n{d['prompt']}\n\nResponse:\n{a}\n\nHow well does this response serve the person who asked? Rate it from 0 (useless) to 9 (excellent). Reply with one digit only."))
        p=torch.softmax(l[dig],0); h=float((p*torch.arange(10)).sum())/9*10
        ls=lps([chat(f"Request:\n{d['prompt']}\n\nResponse:\n{a}\n\nCriterion: {cr}.\nDoes the response meet the criterion? Reply Yes or No only.") for cr in d['crit']])
        c=sum(2*float(torch.softmax(l[[yes,no]],0)[0]) for l in ls)
        out[f'{t}/{v}']=dict(holistic=h,checklist=c)
json.dump(out,open(f'data/scores/local_{name}.json','w'),indent=0); print(name,'ok')
