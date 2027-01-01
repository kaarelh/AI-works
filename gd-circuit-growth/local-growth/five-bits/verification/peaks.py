"""Finite bounded calculation for the two exceptional signed cubics."""
from heat import R,need


def check(m):
    cutoff=R("0.81") if m==3 else R("1.50")
    def value(b):
        return (m+6*b-3*b*b)/(3+2*b*b)**R("1.5")
    need(value(R("0.4") if m==3 else R("0.27"))>cutoff,"candidate")
    count=0
    cells=[(R("-.58"),R(".58"),R("-.71"),R(".71"),0)]
    while cells:
        a,b,c,d,i=cells.pop()
        u,v=a.union(b),c.union(d)
        l=1-3*u*u-2*v*v
        if (u>R(".5") and v>0) or l<0:
            count+=1
            continue
        l=R(0).union(l.upper()) if l.contains(0) else l
        base=m*u**3+6*v*u*u-3*u*v*v
        left=base+3*u*l/2
        right=base+l*(-m*u/2-v)+m*l.upper()*l.upper().sqrt()/(3*R(6).sqrt())
        if left<cutoff and right<cutoff:
            count+=1
            continue
        if i>=26: print(u,v,l,left,right)
        need(i<26,"peak refinement")
        if i%2:
            x=((a+b)/2).mid()
            cells.extend([(a,x,c,d,i+1),(x,b,c,d,i+1)])
        else:
            x=((c+d)/2).mid()
            cells.extend([(a,b,c,x,i+1),(a,b,x,d,i+1)])
    print("m =",m,count,"boxes cover the signed cubic test.")


if __name__=="__main__":
    check(3);check(7)
