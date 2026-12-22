"""Check the clean training margins of a deep Gaussian initialization with
a large spectral product. Use a faster high-precision table for hidden tanh.
"""
from attack import *
D=2**110
def table():
    # X has denominator D^2. Truncate |X|/D² to 120 bits at denominator D.
    assert P%D==0
    return [[tanh_num((m<<(12*i))*(P**2//D))//(P//D) for m in range(4096)] for i in range(10)]

def values(wt,X):
    tab=table()
    def short_tanh(q):
        assert isinstance(q,int) and abs(q)<D**2*2**10
        w=abs(q)//D
        t=0
        for row in tab:
            b=row[w&4095]
            t=(D**2*(t+b))//(D**2+t*b)
            w>>=12
        assert w==0 and 0<=t<=D
        return t if q>=0 else -t
    g=np.frompyfunc(short_tanh,1,1)
    def exact_d(t):
        v=units(t)
        assert (v%(P//D)==0).all()
        return v//(P//D)
    A,W,v=[exact_d(t) for t in wt]
    H=g(exact_d(X)@A[:-1]+D*A[-1])
    for mat in W:
        H=g(H@mat)
    return H@v
def check(k):
    w=load_model(k)
    H=k[1];X,Y,V,T=data(k[0])
    score=values(w,X)
    s=certify(w)
    acc=g=F(1)
    for m in reversed(s['operator_numerators']):
        g*=F(m,DYN)**2
        acc+=g
    Ev=N*sum(F(float(x))**2 for x in w[-1])
    eps2=(1+Ev*acc)*H*F(31,D)**2
    eps=sqrt_floor(eps2,10**16)+F(1,10**16)
    assert eps**2>=eps2
    signed=[int(u)*int(t) for u,t in zip(score,Y,strict=True)]
    lo=F(min(signed),D**2)-eps
    assert lo>F(1,2)
    print(model_name(k),float(lo),float(eps),flush=True)
    return dict(model=model_name(k),hash=model_id(w),min_train_lower=float(lo),eps_upper=float(eps))
if __name__=='__main__':
    x=check((1,64,False))
    pathlib.Path('results/deep-check.json').write_text(json.dumps(x,indent=2)+'\n')
