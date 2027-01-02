"""Integer enclosure of Fourier coefficients. Writes tables.hpp in the working directory."""
import sys
from math import factorial as fac, comb, isqrt, prod
from fractions import Fraction as Q

B=10**140
class I:
    __slots__="a","b"
    def __init__(self,a,b):
        assert a<=b
        self.a=a
        self.b=b
    def __neg__(self): return I(-self.b,-self.a)
    def __add__(self,y):
        if type(y)==int:return I(self.a+y*B,self.b+y*B)
        return I(self.a+y.a,self.b+y.b)
    __radd__=__add__
    def __sub__(self,y):return self+(-y)
    def __rsub__(self,y):return y+(-self)
    def __mul__(self,y):
        if type(y)==int:
            return I(self.a*y,self.b*y) if y>=0 else I(self.b*y,self.a*y)
        v=self.a*y.a,self.a*y.b,self.b*y.a,self.b*y.b
        return I(min(v)//B,-(-max(v)//B))
    __rmul__=__mul__
    def __truediv__(self,y):
        if type(y)==int:
            assert y>0
            return I(self.a//y,-(-self.b//y))
        if y.b<0:return (-self)/(-y)
        assert y.a>0
        return self*I(B*B//y.b,-(-B*B//y.a))
    def __rtruediv__(self,y):return i(y)/self
    def __repr__(self):return "(%.10g,%.10g)"%(self.a/B,self.b/B)

def i(n): return I(n*B,n*B)
def ataninv(v):
    return sum((i((-1)**k)/((2*k+1)*v**(2*k+1)) for k in range(110)),I(-1,1))
pi=16*ataninv(5)-4*ataninv(239)
def eneg(x):
    assert x.a>=0 and x.b<=B
    z=p=i(1)
    for k in range(1,116):
        p=p*(-x)/k
        z=z+p
    assert fac(116)>B
    return z+I(-1,1)

R=28
K=17
def ws():
    p=eneg(i(1)/(2*R**2))
    t=i(1)
    q=p
    for n in range(1,40*R+1):
        t=t*q
        q=q*p*p
        yield n,t
wtab=list(ws())

def derivatives(j):
    # center h = j/20. Sums indexed by derivative in h, then x.
    P=221 if j==20 else 71
    total=[[0]*((P+1)//2 if m==0 else 36) for m in range(K+1)]
    rad=[a[:] for a in total]
    total[0][0]=B//2
    base=eneg(pi*j/(40*R))
    q=i(1)
    for n,w in wtab:
        q=q*base
        scale=pi*n/(2*R)
        p=[i(1)]
        for k in range(1,K+1):p.append(-p[-1]*scale/k)
        if j:
            z=scale*j/20
            q2=q*q
            # 2 z exp(-z) / (1 - exp(-2z)).
            H=[(z*p[k]+(scale*p[k-1] if k else 0))*q*2 for k in range(K+1)]
            den=1-q2
            for k in range(K+1):
                H[k]=(H[k]+q2*sum(p[l]*H[k-l]*(2**l) for l in range(1,k+1)))/den
        else:
            # inverse of sinh(z)/z.
            H=[i(1)]
            for k in range(1,K+1):
                H.append(-sum((p[l]*H[k-l]/(l+1) for l in range(2,k+1,2)),i(0)))
        powers=[1]
        for j0 in range(1,(P+1)//2): powers.append(powers[-1]*n*n)
        for m in range(K+1):
            e=w*H[m]
            t,r=total[m],rad[m]
            for k in range(len(t)):
                t[k]+=e.a*powers[k]
                r[k]+=(e.b-e.a)*powers[k]
    ans={}
    for m in range(K+1):
        for k,t in enumerate(total[m]):
            # Error bound (2k+m+2)!! times 10^-55.
            err=prod(range(2*k+m+2,0,-2))*10**(140-55)
            ans[2*k+1,m]=I(t,t+rad[m][k])*2*((-1)**k)/(R**(2*k+1))/pi+I(-err,err)
    return ans

def write():
    from multiprocessing import Pool
    with Pool(4) as pool:
        groups=pool.map(derivatives, range(31))
    import pickle
    with open("tables.bin","wb") as ff:pickle.dump(groups,ff)
    print("Fourier tables ready",groups[20][3,0],groups[20][19,0],flush=True)

if __name__=="__main__" and "--prepare" in sys.argv: write()


M=2**44
def cell(p,err=0):
    l=(p.a*M)//B-err
    h=-(-p.b*M//B)+err
    assert max(abs(l),abs(h))<2**62,(l,h)
    return "{%d,%d}"%(l,h)
def arr(lst):
    if type(lst)==str:return lst
    return "{"+",".join(arr(q) for q in lst)+"}\n"
def gm(a):
    # (2/pi) integral_0^infty t^a exp(-t^2/2) dt
    return prod(range(a-1,0,-2))
def Dtail(j,m,div):
    return Q(2*fac(m)*gm(j+m-1), 2**m * div)
def pure(groups):
    ans=[]
    P=50
    for g in groups:
        A=[]
        for j in (0,1,19):
            div=10**8 if j==19 else 1
            for n,r in [(0,0),(1,0),(0,1),(2,0),(1,1),(0,2)]:
                a=j+n
                err=Dtail(a,r+16,div)/(fac(16)*40**16)
                err+=sum(Dtail(a+P,r+m,div)/(fac(m)*40**m*fac(P)) for m in range(16))
                E=-(-err.numerator*M//err.denominator)+1
                assert E<100000,(a,r,E)
                A.append([[cell(g.get((a+p,r+m),i(0))*(fac(m+r)//fac(m))/(40**m*fac(p)*div),
                                E if p==m==0 else 0) for p in range(P)] for m in range(16)])
        ans.append(A)
    return "static const I pure[31][18][16][50]="+arr(ans)+";\n"
def mixed(g):
    # Occurrence lists (base odd order, odd symmetry flag, divisor)
    js=3,15,19
    def F(j):return g[j,0]
    def ref(j):return F(j) if j in js else i(1)
    var=1-F(1)-F(1)*F(1)
    vars=-F(3)/2-F(1)*F(1)-F(1)*F(3)
    beta=[-(F(j+2)/F(j)-vars/var)/j for j in js]
    v=[(beta[(k+2)%3]-beta[(k+1)%3])/j for k,j in enumerate(js)]
    v=[a/sum(v) for a in v]
    print("mixed weights",v)
    tests=[(1,1,i(1)),(1,0,i(1)),(3,1,i(1)),(3,0,i(1))]
    for j in js:
        tests.extend([(j,0,ref(j)),(j+2,1,2*ref(j)),(j+2,0,2*ref(j))])
    N=74
    A=[]
    for j,u,v0 in tests:
        scale=min(abs(v0.a),abs(v0.b))
        tail=Q((isqrt(fac(j+2*N))+1)*3**N*2**(2*(isqrt(N)+1))*B,fac(N)*20**N*scale)
        tail*=10 # q<=.5 after N, plus quotient by .2
        assert tail< Q(1,M)
        # Base term and coefficients of (value - base) / b^2.
        mat=[[cell(F(j)/v0,1)]]
        for n in range(1,N):
            row=[]
            for l in range(n+1):
                # xi=b^2, t=5xi, s=r^2=1-1.5*xi*u.
                a=F(j+2*n)*((-3)**l)*5/(4**l * fac(l) * fac(2*(n-l)+u) * 5**n)/v0
                row.append(cell(a,1 if n==1 and l==0 else 0))
            mat.append(row)
        A.append(mat)
    return "static const I vs[3]="+arr([cell(q) for q in v])+";\nstatic const I mix[13][74][74]="+arr(A)+";\n"
if __name__=="__main__" and "--emit" in sys.argv:
    import pickle
    groups=pickle.load(open("tables.bin","rb"))
    with open("tables.hpp","w") as ff:
        ff.write(mixed(groups[20]))
        ff.write(pure(groups))
