"""Small signal checks using enclosing balls."""
from flint import arb as R,ctx
from math import factorial
import sys
ctx.prec=128
def require(ok,msg):
    if not ok:raise ArithmeticError(msg)
def pair(a,b):
    return R((R(a)+b)/2,abs(R(a)-b)/2)
def walk(test,box,depth=0):
    if test(*(pair(a,b) for a,b in box)):
        return 1
    require(depth<=28,repr((test.__name__,box)))
    k=depth%len(box)
    a,b=box[k]
    m=(a+b)/2
    return sum(walk(test,box[:k]+[(l,r)]+box[k+1:],depth+1)
               for l,r in ((a,m),(m,b)))
def decimal(*ab):
    return tuple(R(str(x)) for x in ab)
def set_origin(path):
    global H
    vals=[int(line) for line in open(path)]
    count=12*321
    H=[R(vals[-count+j*321],2)/2**40 for j in range(12)]

def origin(w):
    # M_l(0,w), 0.995<=w<=1. Heat-equation Taylor expansion.
    h=(w-1)/2
    out={}
    for i in range(1,12,2):
        hi=H[11]+R(0,(factorial(13)/R('.98')**13).sqrt()*abs(h)/((13-i)//2))
        for j in range(9,i-1,-2):
            hi=H[j]+hi*h/((j-i)//2+1)
        out[i]=hi
    return out

def fields(p2,w):
    O=origin(w)
    # Series in s^2, with first derivative index j, skipping the linear moments.
    def evalm(z,j,start):
        bound=(factorial(13)/R('.98')**13).sqrt()
        out=R(0,bound/factorial(13-j))
        for h in range(11-j,start-1,-2):
            out=O[h+j]/factorial(h)+p2*z*z*out
        return out*z**start
    T=Ts=Tw=b=bs=bw=M=Ms=Mw=R(0)
    for S,weight,coef in ((1,10,29943),(3,5,1269),(5,1,-63693)):
        z=R(S)
        pi=R(weight)/16
        y=R(coef)/106600
        n0=evalm(z,0,3)
        n1=evalm(z,1,2)
        n2=evalm(z,2,3)
        M0=z*O[1]+p2*n0 # divided by s
        M1=O[1]+p2*n1
        M2=z*O[3]+p2*n2 # divided by s
        M3=evalm(z,3,0)
        T+=pi*y*n0 # T/s^3
        Ts+=pi*y*z*n1 # Ts/s^2
        Tw+=pi*y*n2/2 # Tw/s^3
        b+=pi*z*M0 # b/s
        bs+=pi*z*z*M1
        bw+=pi*z*M2/2 # bw/s
        M+=pi*M1
        Ms+=pi*z*M2 # Ms/s
        Mw+=pi*M3/2
    q=1-M-w*M*M-p2*b*b/5
    qs=-(1+2*w*M)*Ms-2*b*bs/5 # Qs/s
    qw=-(1+2*w*M)*Mw-M*M-2*p2*b*bw/5
    return T,Ts,Tw,q,qs,qw
def check(p2,w):
    T,Ts,Tw,q,qs,qw=fields(p2,w)
    if not T>0 or not q>0:return False
    for e in (R(0),R('1.01')):
        U=2*q*Ts-e*T*p2*qs # U/s^2
        V=2*q*Tw-e*T*qw # V/s^3
        if not U>0 or not 10*w*V+R('5.7')*U>0 or not 10*w*V+R('2.1')*U<0:
            return False
        J=(q*Ts-p2*T*qs)*U+20*w*p2*(q*Tw-T*qw)*V
        if e>0 and not J>0:return False
    return True
if __name__=='__main__':
    set_origin(sys.argv[1])
    n=walk(check,[(R(0),R(1)/1600),decimal(.995,1)])
    print("Verified 0 <= s <= 1/40 in",n,"boxes.")
