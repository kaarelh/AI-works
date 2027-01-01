"""Small-radius and saturated-region checks using enclosing balls."""
from flint import arb as R,ctx
from math import factorial,comb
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
cases=[]
for i in range(5):
    for j in range(6):
        t=2*i-4;u=2*j-5
        n=4*t+3*u
        if n>0:
            m=(5*t+4*u)//2
            require(m>=0,'gap')
            cases.append((n,m,(16*u-15*t)/R(10),
                          1-(18*t+17*u)/R(64),comb(4,i)*comb(5,j)/R(256)))
require(len(cases)==15,'states')

# Starting region. Need M_l(0,1) at the center of the variance expansion.
def set_origin(path):
    global H
    vals=[int(line) for line in open(path)]
    count=12*321
    H=[R(vals[-count+j*321],2)/2**40 for j in range(12)]

def origin(w):
    # M_l(0,w), 0.98<=w<=1. Heat-equation Taylor expansion.
    h=(w-1)/2
    out={}
    for i in range(1,12,2):
        hi=H[11]+R(0,(factorial(13)/R('.98')**13).sqrt()*abs(h)/((13-i)//2))
        for j in range(9,i-1,-2):
            hi=H[j]+hi*h/((j-i)//2+1)
        out[i]=hi
    return out

def init_fields(p2,d,k):
    w=1-p2*k
    O=origin(w)
    # Series in p^2, with first derivative index j, skipping the linear moments.
    def evalm(z,j,start):
        bound=(factorial(13)/R('.98')**13).sqrt()
        out=R(0,bound/factorial(13-j))
        for h in range(11-j,start-1,-2):
            out=O[h+j]/factorial(h)+p2*z*z*out
        return out*z**start
    b=c=q=t=R(0)
    work=[]
    for n,_,e,y,h in cases:
        z=(n+5*d*e)/109
        m0=evalm(z,0,3)  # (M0-M1(0,w) p z)/p^3
        m1=evalm(z,1,2)  # (M1-M1(0,w))/p^2
        m2=evalm(z,2,3)
        m3=evalm(z,3,0)
        value=z*O[1]+p2*m0
        b+=h*n*value
        c+=h*e*value
        q+=h*(O[1]+p2*m1)
        t+=h*y*m0
        work.append((n,e,y,h,z,m1,m2,m3))
    Q=1-q-w*q*q-p2*(b*b+5*c*c)/109
    def flow(a):
        P=D=R(0)
        V=2*a*q*q
        for n,e,y,h,z,m1,m2,m3 in work:
            L=(n*b+5*e*c)/109
            d2=z*O[3]+p2*m2
            u=y*m1+a*p2*(L*(O[1]+p2*m1)+(1+2*w*q)*d2/2)
            P+=h*n*u
            D+=h*e*u
            V+=h*(2*y*m2+2*a*p2*L*d2+a*(1+2*w*q)*m3)
        return t-a*Q,P,D,V
    return flow
dlo,dhi=decimal(.05,.063)
alo,ahi=decimal(.001,.002)
klo,khi=decimal(0,.02)
def main_init(p2,d,k):
    flow=init_fields(p2,d,k)
    for a,side in ((alo,1),(ahi,-1)):
        A,P,D,V=flow(a)
        if not (P>0 and side*(A-3*a*a*p2*p2*P)>0):
            return False
    return True
def sides(p2,k):
    for d,side in ((dlo,1),(dhi,-1)):
        flow=init_fields(p2,d,k)
        for a in (alo,ahi):
            A,P,D,V=flow(a)
            if not side*(D-d*P)>0:return False
    return True
def noise(p2,d):
    for k,side in ((klo,-1),(khi,1)):
        flow=init_fields(p2,d,k)
        for a in (alo,ahi):
            A,P,D,V=flow(a)
            if not side*((1-k*p2)*V+2*k*P)>0:return False
    return True

# Saturated region. z=e^(-2x), u=e^(-2D), A=(a-1)/z.
def tail_fields(z,u):
    w=pair(0,R('0.0000002'))
    work=[]
    U=V=M=R(0)
    for n,m,d,B,h in cases:
        K=z**(n-1)*u**m
        C=2*K/(1+z*K)
        H=C*(2-z*C)
        Hp=-2*(1-z*C)*H
        Hpp=(4-6*z*H)*H
        # Approximate expectations with noise by point values at zero.
        # Each tuple is (mean, bound on |f''|/C_or_C^2).
        def err(value,bound,power):
            return value+R(0,w.upper()*bound*3**power*abs(K)**power/2)
        c=err(C,4,1)
        q=err(H,8,1)
        U+=h*n*c;V+=h*d*c;M+=h*q
        work.append((n,d,B,h,c,q,err(Hp,32,1),err(Hpp,200,1),
                     err(C*C,16,2),err(C*H,32,2),err(C*Hp,80,2),err(H*H,64,2)))
    def flow(A):
        a=1+z*A
        adot=P=D=R(0)
        Rdot=2*a*M*M
        for n,d,B,h,c,q,hp,hpp,c2,ch,chp,h2 in work:
            offset=-A*B-a*(n*U+5*d*V)/109
            # Gaussian integration by parts for projection onto G.
            adot+=h*(offset*(1-z*c)+a*(c-z*c2+w*z*M*q))
            g=offset*q+a*(ch+w*M*hp)
            P+=h*n*g
            D+=h*d*g
            Rdot+=2*h*(offset*hp+a*(chp+w*M*hpp-h2))
        return adot+2*A*z*z*a*(P-70*D)/109,P,D,Rdot
    return flow
Z=decimal(0,.36)
U=decimal(.16,.50)
def main_tail(z,u):
    f=tail_fields(z,u)
    H,P,D,Rd=f(R(0))
    if not (H>0 and P>0 and Rd<0):return False
    H,P,D,Rd=f(R('.30'))
    return H<0 and P>0 and Rd<0
def gap(z):
    for d,side in ((R('.35'),1),(R('.90'),-1)):
        f=tail_fields(z,(-2*d).exp())
        for A in (R(0),R('.30')):
            if not side*f(A)[2]>0:return False
    return True

def seed():
    # Critical ratio of the two common coordinates, and initial a/P^3.
    def cubic(x):
        return -360*x**3-520*x**2+540*x+400
    x0,x1=decimal(1.03,1.05)
    require(cubic(x0)>0 and cubic(x1)<0,'maximizer')
    x=pair(x0,x1)
    Q=1-H[1]-H[1]*H[1]
    A=-H[3]*(8*x**3+90*x**2+80*x+30)/(64*(16*x+15)**3*Q)
    D=(8-6*x)/(16*x+15)
    require(A>alo and A<ahi and D>dlo and D<dhi,'starting ratios')

def joins():
    tab=[list(map(int,row.split())) for row in open('tube.dat')]
    require(tab[0][0]==16 and tab[-1][0]==16*120,'endpoints')
    for j,limits in enumerate(((alo,ahi),(dlo,dhi),(1-khi,1-klo))):
        lo,hi=(R(i)/10**9 for i in tab[0][1+2*j:3+2*j])
        require(lo<limits[0] and (hi>limits[1] or
                  (j==2 and hi==1)),'first join')
    a,b,d,e,w,v=(R(i)/10**9 for i in tab[-1][1:])
    require(a>1 and b<1+R('.30')*(-2*(120-70*d)/109).exp(),'last readout')
    require(d>R('.35') and e<R('.90') and w==0 and v<R('0.0000002'),'last join')
    require((-2*(120-70*R('.9'))/109).exp()<Z[1],'tail z')
    require((-R('1.8')).exp()>U[0] and (-R('.7')).exp()<U[1],'tail u')
if __name__=='__main__':
    joins()
    set_origin(sys.argv[1])
    seed()
    for g,box in ((main_init,[decimal(0,1),(dlo,dhi),(klo,khi)]),
                  (sides,[decimal(0,1),(klo,khi)]),
                  (noise,[decimal(0,1),(dlo,dhi)]),
                  (main_tail,[Z,U]),(gap,[Z])):
        print(g.__name__,walk(g,box),"boxes",flush=True)
    print("Both ends and joins verified.")
