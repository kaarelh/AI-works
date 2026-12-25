"""Integer-only checks on both the successful and the unsuccessful models."""
from certify import verify, SIGNS, gate, UNIT, prod, json, Path


def wrong(d,w):
    scale=w['scale']
    assert scale==2**30 and len(w['signs'])==d//3
    idx=w['witness']
    assert len(idx)==d//3
    vals=[]
    bits=[]
    W,a=w['filters'][0]
    for i,j in enumerate(idx):
        assert 0<=j<8
        raw=SIGNS[j]
        vals.append(gate(W[i],a[i],[(t*UNIT,t*UNIT) for t in raw],scale,True))
        bits.append(w['signs'][i]*prod(raw))
    for W,a in w['filters'][1:]:
        vals=[gate(W,a,vals[i:i+3],scale,False) for i in range(0,len(vals),3)]
        bits=[1 if sum(bits[i:i+3])>0 else -1 for i in range(0,len(bits),3)]
    assert len(vals)==1 and len(bits)==1
    score=vals[0][1] if bits[0]==1 else -vals[0][0]
    assert score<0
    return score


def check(d,seed):
    src=Path(__file__).resolve().parent/'series'/f"tree{d}-{seed}.json"
    w=json.loads(src.read_text())
    assert all(t in (-1,1) for t in w['signs'])
    assert len(w['filters'][0][0])==len(w['filters'][0][1])==d//3
    sizes=[len(w['filters'][0][1][0])]+[len(a) for _,a in w['filters'][1:]]
    assert sizes==([256,32,8] if d==27 else [256,32,16,8])
    if 'witness' in w:
        score=wrong(d,w)
        print(d,seed,"counterexample, upper margin", -((-score)*10**6//UNIT), flush=True)
        return 0
    count=2
    while True:
        try:
            margins=verify(d,subdivisions=count,src=src,verbose=False)
        except AssertionError:
            if count>=8:
                raise
            count*=2
        else:
            print(d,seed,"all inputs, lower margins", [m*10**6//UNIT for m in margins],
                  "splits",count,flush=True)
            return 1


if __name__ == '__main__':
    print("Margins in millionths")
    for d,number in [(27,20),(81,12)]:
        count=sum(check(d,i) for i in range(100,100+number))
        print(d,"bits.",count,"correct on the cube out of",number,flush=True)
