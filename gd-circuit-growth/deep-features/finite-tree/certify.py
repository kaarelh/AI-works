"""Verify real-valued predictions from stored weights using integer intervals."""
import json
from itertools import product
from pathlib import Path
from functools import lru_cache
from math import prod

UNIT = 1 << 64
R = 28
SIGNS = list(product((-1,1), repeat=3))


@lru_cache(maxsize=500000)
def tanh_point(x):
    if x < 0:
        lo,hi = tanh_point(-x)
        return -hi, -lo
    if x >= 32*UNIT:
        # exp(-2*x) < 2**(-64).
        return UNIT-2,UNIT
    # (1-y/N)^N <= exp(-y) <= (1+y/N)^(-N)
    N = 1 << R
    lo = UNIT - (2*x+N-1)//N
    den = N*UNIT + 2*x
    hi = (N*UNIT*UNIT+den-1)//den
    for _ in range(R):
        lo = (lo*lo)//UNIT
        hi = (hi*hi+UNIT-1)//UNIT
    assert 0 <= lo <= hi <= UNIT
    return ((UNIT-hi)*UNIT//(UNIT+hi),
            UNIT-(2*UNIT*lo)//(UNIT+lo))


def unit(weights, inp, scale, gain):
    assert len(weights)==len(inp) and all(type(w) is int for w in weights)
    l=u=0
    for w,(a,b) in zip(weights,inp):
        assert a<=b
        l+=w*(a if w>=0 else b)
        u+=w*(b if w>=0 else a)
    if gain:
        l*=3
        u*=3
        scale*=5
    return tanh_point(l//scale)[0],tanh_point(-((-u)//scale))[1]


def gate(W,a,x,scale,bottom):
    h=[unit(w,x,scale,not bottom) for w in W]
    return unit(a,h,scale,bottom)


def hull(pairs):
    return min(a for a,_ in pairs),max(b for _,b in pairs)


def split(pair,n):
    lo,hi=pair
    cuts=[lo+((hi-lo)*j)//n for j in range(n+1)]
    return list(zip(cuts,cuts[1:]))


def level_margin(boxes):
    return min(max(min(pos[0],-neg[1]), min(neg[0],-pos[1]))
               for neg,pos in boxes)


def verify(d, subdivisions=2, src=None, verbose=True):
    src = src or Path(__file__).resolve().parent/'weights'/f'tree{d}.json'
    weights = json.loads(src.read_text())
    scale = weights['scale']
    signs,filters = weights['signs'],weights['filters']
    assert scale==2**30 and len(signs)*3==d and all(z in (-1,1) for z in signs)
    assert d == 3**len(filters)
    W,a = filters[0]
    boxes=[]
    for i, sign in enumerate(signs):
        scores={x:gate(W[i],a[i],[(b*UNIT,b*UNIT) for b in x],scale,True)
                for x in SIGNS}
        boxes.append([hull([scores[x] for x in SIGNS if prod(x)*sign==y])
                      for y in (-1,1)])
    margins=[level_margin(boxes)]
    for W,a in filters[1:]:
        new=[]
        for j in range(0,len(boxes),3):
            out=[[],[]]
            for x in SIGNS:
                bounds=[split(boxes[j+k][int(s>0)],subdivisions)
                        for k,s in enumerate(x)]
                for v in product(*bounds):
                    out[int(sum(x)>0)].append(gate(W,a,v,scale,False))
            new.append([hull(group) for group in out])
        boxes=new
        margins.append(level_margin(boxes))
    assert len(boxes)==1
    margins[-1]=min(boxes[0][1][0],-boxes[0][0][1])
    if verbose:
        print(f"{d} bits. Lower margins in millionths:",
          [m*10**6//UNIT for m in margins])
    assert min(margins)>0
    return margins


if __name__=='__main__':
    for bits in (27,81):
        verify(bits)
