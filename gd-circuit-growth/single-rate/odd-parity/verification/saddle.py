"""Check the explicit constants in the uniform saddle estimate (odd N >= 51).

Every numerical bound used here is monotone in the way specified in
source/saddle.tex, so only the endpoint N=51 is evaluated.
"""
from flint import arb as R, ctx
ctx.prec = 120
pi = R.pi()
n = R(51)
z = n.sqrt()
def a(x):
    return R(str(x))

# Rectangle and rotated contour
assert (1 - a(0.7)**2).sqrt() > a(0.714)
bound = a(1.58)/a(0.714)
rhi = (bound + (bound**2 + 4).sqrt())/2
assert rhi < a(2.61) and 1/rhi > a(0.38)
assert a(0.38)*a(0.714) > a(0.27)
print("maximal saddle radius in units sqrt(N)", rhi)

# Full-line Gaussian replacement
M = (1/(12*n)).exp()
mass = M-1+2*(2/(3*(2*pi*n).sqrt()) + 3/(8*n)
                +16/(5*(2*pi).sqrt()*n*z) +2*(-n/8).exp()/(2*pi*n).sqrt())
c = a(0.27)*pi*z
den = M * (1+c/n)**(-51) * (1+1/c)
assert mass < a(0.099) and den < a(0.004)
assert (a(0.099)+a(0.004))*(1+a(2.61)**2).sqrt() < a(0.30)
print("Gaussian replacement", mass)
print("denominator correction", den)

# Saddle height and Cauchy estimate
def r(x):
    return (x + (x*x+4).sqrt())/2
assert pi/(2*z) < a(0.22)
assert (r(-a(0.22)-1)+r(1-a(0.22)))/2 > 1
b0 = 2/R(3).sqrt()
assert b0 + a(0.22) + a(0.20) < a(1.58)
assert b0/2 < a(0.58)
derivative = a(0.69) - (a(0.625)-5*a(0.7).log())/n
assert derivative > a(0.64)
print("decay rate", derivative)
assert 1/a(0.06) + pi**2/(6*a(2.56)) < 20
assert R(3).log()/2 < a(0.55)
assert (a(0.38)/(1+a(0.38)**2).sqrt()).sqrt() > a(0.5)

# Raised contour
x = a(2.5)
arg = a(0.30).asin() + (a(0.625)*x + x**3/(3*a(1.6)**3))/z
assert arg < a(0.71)
scale = (a(0.7)/a(1.3)).sqrt()
c0 = scale * (-a(0.625)*x/z).exp() * a(0.71).cos()
assert c0 > a(0.44)
assert (2*pi).sqrt() - 2*(-x*x/2).exp()/x > a(2.45)
tail = 2/scale*(-x*x/4 + x*a(0.625)/z).exp()/(x/2-a(0.625)/z)
assert tail < a(0.62)
assert 2*x/scale*(x*a(0.625)/z).exp() + tail < 10
assert a(0.44)*a(2.45)-a(0.62)-20*(-a(1.28)*n).exp() > a(0.4)
assert 1/(1-(-a(1.28)*n).exp()) < 2
print("phase bound", arg)
print("central real part factor", c0)
print("absolute tail integral factor", tail)
edge = (-a(0.17)*n).exp()/z
lower = (4/pi)*(a(0.2)-40*edge)-2*edge/a(1.2)
assert lower > 0
print("integral lower bound in units exp(-0.55 N)", lower)
