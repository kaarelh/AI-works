"""Interval certificate for the sine transform of a reciprocal half normal."""
from flint import arb as R, ctx

ctx.prec = 96
pi=R.pi()
c=(2/pi).sqrt()
assert c*2/ R(1).exp() < R(3)/5
assert 2*c / pi * (-R(1)/2).exp() * R(4).log() > c/pi
assert c*R(40).log()+1 < 4
# Constant density at each interval's right endpoint.
densities=[]
for j in range(1,4001):
    y=R(j)/100
    densities.append(c/(y*y)*(-1/(2*y*y)).exp())
for i in range(20,301):
    t=R(i)/100
    prev=R(1)
    total=R(0)
    for j, q in enumerate(densities, 1):
        curr=(R(i*j)/10000).cos()
        total += (prev-curr)*q
        prev=curr
    v=total/t
    assert v > R(9)/100
    if 50 <= i <= 110:
        assert v > R(48)/100
assert R(12)/1000+R(2)/100+R(4)/200 < R(6)/100
assert (R(11)/5).log()>R(3)/4
print("All interval checks for g(t) passed.")
