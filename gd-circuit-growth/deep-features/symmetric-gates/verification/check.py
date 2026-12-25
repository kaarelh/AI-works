"""Integer checks on the elementary-symmetric and histogram formulas."""
from collections import Counter
from itertools import combinations,combinations_with_replacement,product
from math import comb


def sym(q, k, l, r):
    for sites in combinations(range(k),l):
        for picks in product(list(combinations(range(q),r)),repeat=l):
            yield sum(1 << (q*i+j) for i,s in zip(sites,picks) for j in s)


def check_pairs():
    for q,k,l,r in [(3,6,2,1),(5,4,2,3),(5,4,3,1),(7,3,2,5)]:
        terms=set(sym(q,k,l,r))
        inner=sum((m ^ 3) in terms for m in terms)
        cross=sum((m ^ (1+(1<<q))) in terms for m in terms)
        assert inner==2*comb(q-2,r-1)*comb(k-1,l-1)*comb(q,r)**(l-1)
        assert cross==(2*comb(k-2,l-1)*q**(l-1) if r==1 else 0)
        print(f"q={q} k={k} l={l} r={r} within={inner} across={cross}")
        if r>1:
            joint=sum(sum(1 << (i*q+j) for j in range(r)) for i in range(2,l+1))
            masks=[joint ^ sum(1 << (i*q+j) for j in range(r+1) if j!=skip)
                   for i in (0,1) for skip in range(1,r+1)]
            assert all(v in terms for v in masks)
            m=0
            for a in masks:
                m ^= a
            assert m==(1+(1<<q))


def check_jumps(k,q):
    observed={}
    # Enumerate histograms directly. R and S need only separate the jumps.
    R,S=100*q+1,1
    for h in combinations_with_replacement(range(-q,q+1,2),k):
        bits=[(i,x) for i,s in enumerate(h) for x in [1]*((q+s)//2)+[-1]*((q-s)//2)]
        u=sum(h)
        def jumps(p):
            inc=Counter()
            for flips in combinations(bits,p):
                dv=Counter()
                for i,x in flips:
                    dv[i]-=2*x
                delta=sum(h[i]*v+v*v//2 for i,v in dv.items())
                du=(u+sum(dv.values()))**2-u**2
                jump=R*du+S*delta
                assert (jump+R//2)//R==du
                inc[jump]+=1
            return tuple(sorted(inc.items()))
        key=(jumps(1),jumps(2))
        rep=min(h,tuple(-x for x in reversed(h)))
        assert observed.setdefault(key,rep)==rep
    print(f"q={q} k={k} histogram pairs distinguished={len(observed)}")


def high_degree():
    def value(j):
        return (-1)**(j+(j in (5,6,9,10)))
    def coeff(r):
        return sum(value(a+b)*(-1)**a*comb(r,a)*comb(15-r,b)
                   for a in range(r+1) for b in range(16-r))
    assert coeff(1)==0 and coeff(3)*1024==11*2**15
    print("15-bit example. Scaled singleton/triple:",coeff(1),coeff(3))


check_pairs()
check_jumps(6,3)
check_jumps(6,5)
check_jumps(4,7)
high_degree()


def check_lists():
    from fractions import Fraction as F
    for k in (6,12,24):
        b=[F(1),F(0)]
        for i in range(2,7):
            b.append(-b[i-2]*(i-1)/(4*(k-i+1)))
        c=b[4]/(12*(-b[2]+2*b[4]))
        lead=b[6]/45+(b[4]-2*b[6])*c/3+(b[2]-4*b[4]+4*b[6])*c*c/2
        assert lead == F(-(44*k*k-60*k-27),6144*(k-5)*(k-3)*(k-1)*(2*k-3)**2)
        assert lead<0
        lists=Counter()
        for h in combinations_with_replacement([-3,-1,1,3],k):
            # Coefficients of product (1+y*(s*t-r*t^3)), cut at order 6.
            table=Counter({(0,0):1})
            for s in h:
                r=1 if s in (-1,3) else -1
                for (i,j),v in list(table.items()):
                    if i+1<=6:
                        table[i+1,j+1]+=s*v
                    if i+3<=6:
                        table[i+3,j+1]-=r*v
            key=tuple(sum(b[j]*table[i,j] for j in range(0,7,2)) for i in (2,4,6))
            u=sum(h)
            t=sum((s*s-3)//2 for s in h)
            r=sum(1 if s in (-1,3) else -1 for s in h)
            a=u*u-3*k-2*t
            assert key[0]==b[2]*a/2
            expected=3*a*a+16*a*k+12*a+48*k*k-90*k+(32*k-48)*u*r-2*u**4+(44-16*k)*u*u
            assert 128*(k-3)*(k-1)*key[1]==expected
            lists[key]+=1
        assert max(lists.values())<=10
        print(f"k={k} tie lists, maximum size {max(lists.values())}, degree-eight coefficient {lead}")


check_lists()


def top_coefficients():
    """Independent evaluation through degree 3k for every histogram at k=6,8,10."""
    from fractions import Fraction as F
    for k in (6,8,10):
        b=[F(1),F(0)]
        for i in range(2,k+1):
            b.append(-b[i-2]*(i-1)/(4*(k-i+1)))
        histories={}
        for h in combinations_with_replacement([-3,-1,1,3],k):
            table=Counter({(0,0):1})
            r=[1 if s in (-1,3) else -1 for s in h]
            for s,t in zip(h,r):
                for (i,j),v in list(table.items()):
                    table[i+1,j+1]+=s*v
                    table[i+3,j+1]-=t*v

            def proj(i):
                return sum(b[j]*table[i,j] for j in range(0,k+1,2))

            v=[s*a for s,a in zip(h,r)]
            e3=sum(x*y*z for x,y,z in combinations(v,3))
            high=proj(3*k)
            assert high==b[k]*(-1)**r.count(-1)
            assert proj(3*k-2)==-sum(v)*high
            assert proj(3*k-6)/high==-e3+b[k-2]/b[k]*((sum(r)**2-k)//2)
            key=tuple(proj(i) for i in (2,4,3*k-6,3*k-2,3*k))
            pair=min(h,tuple(-x for x in reversed(h)))
            assert histories.setdefault(key,pair)==pair
        print(f"k={k} top and bottom projections distinguish {len(histories)} reflected pairs")


top_coefficients()
