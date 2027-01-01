"""Compare the time constants via Hermite moments and a Fourier integral."""
from math import factorial, pi, sinh, exp, sqrt
from scipy.integrate import quad
from scipy.special import eval_hermitenorm
from math import tanh

def normal_mean(f):
    return quad(lambda x: f(x)*exp(-x*x/2)/sqrt(2*pi),-12,12,
                epsabs=2e-13, epsrel=1e-12)[0]

def derivative(k):
    return normal_mean(lambda x: eval_hermitenorm(k,x)*tanh(x))

for k in (3,5,7,9):
    sigma2 = normal_mean(lambda x: tanh(x)**2)
    sigma2 -= sum(derivative(i)**2/factorial(i) for i in range(1,k,2))
    c = (-1)**((k-1)//2)*derivative(k)
    fourier = quad(lambda t: t**k*exp(-t*t/2)/sinh(pi*t/2),0,24)[0]
    assert abs(c-fourier)<1e-9 and sigma2>0
    base = sigma2*(k/2)**(k-1)/(2*(k-1)*c**2)
    # Compare with the tensor formula using max |product|=k^(-k/2).
    for nu in (1,0.7,0.25):
        lam = k**(-k/2)*nu
        other = sigma2/(2*k*(k-1)*c**2*lam**2*2**(k-1))
        assert abs(other*nu**2/base-1) < 1e-12
    print(f"k={k} sigma^2={sigma2:.8g} c={c:.8g} time/(d/log m)^(k-1) at zero noise={base:.8g}")
