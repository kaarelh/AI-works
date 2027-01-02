"""Exact algebra checks for the balanced parity examples."""
from fractions import Fraction as F

for k in (3,5,7,9):
    for s in (3,5,7):
        l=k*(s-1)+1
        nu,mu=2*k-2,2*l-2
        assert mu==(s-1)*(nu+2)
        assert F(k*nu,nu+2)==k-1
        p0=10*l*l
        r2=F(1,k-1)
        # Tangent time along the equal ray for unit residual amplitude.
        tangent=F(l*mu*p0**(l-s),2*s*(s-1))*s**s*r2**(1-s)
        explicit=F(l*mu,2*(s-1))*(s*(k-1))**(s-1)*p0**(l-s)
        assert tangent==explicit
        assert l**l<explicit
        print(f"k={k}, s={s}, l={l}. Balance, projected radius and time inequality checked.")

# The scale of the initial Poisson marks.
for s in (2,3,5):
    for h in (F(1,2),F(1),F(3,2)):
        nu=F(4)
        mu=(s-1)*(nu+2*h)
        assert F(-mu+(2*s-2)*h, -nu)==s-1
print("Lifetime scaling exponent matches the marked Poisson integral.")
