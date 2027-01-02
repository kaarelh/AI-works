"""A numerical check of the one-fresh-neuron power law on parity."""
from math import comb, exp, factorial, fsum, pi, sqrt, tanh


def hermite(n, x):
    if n == 0:
        return 1.0
    a, b = 1.0, x
    for j in range(1, n):
        a, b = b, x*b-j*a
    return b


grid = [(i/256, exp(-0.5*(i/256)**2)/sqrt(2*pi)/256)
        for i in range(-2560,2561)]


def expectation(f):
    return fsum(p*f(x) for x,p in grid)


def c(n):
    return expectation(lambda x: hermite(n,x)*tanh(x))


def check(k):
    sigma2 = expectation(lambda x: tanh(x)**2)-fsum(
        c(j)**2/factorial(j) for j in range(k))
    coeff = c(k)**2/(sigma2*k**k)
    assert sigma2 > 0 and coeff > 0

    def ratio(s):
        # The coefficient of parity after adding a unit Gaussian.
        # The lower Walsh-Hermite levels pair to zero with parity.
        value = fsum((-1)**j*comb(k,j)*expectation(
            lambda x: tanh(x+s*(k-2*j)/sqrt(k)))
            for j in range(k+1))/2**k
        return value/(s**k*c(k)/k**(k/2))

    coarse = ratio(0.20)
    fine = ratio(0.10)
    assert abs(fine-1)<0.05 and abs(fine-1)<0.4*abs(coarse-1)
    print(f'k={k} leading gain coefficient {coeff:.9g}')
    print(f'    exact/leading correlation at .20 and .10: {coarse:.6f}, {fine:.6f}')


for k in [3,5,7]:
    check(k)


def gap_check():
    """Parity k=3. Compare the two predicted noise shifts at equal total distance."""
    sigma2 = expectation(lambda g:tanh(g)**2)-c(1)**2
    half_derivative = expectation(lambda g:g*tanh(g)*(1-tanh(g)**2))-c(1)*(c(1)+c(3))
    h = c(5)/c(3)-half_derivative/sigma2
    predicted = h**2/12
    assert h < 0

    def gain(s, t):
        z = t*s*s
        x = sqrt(s*s-z*z)
        for _ in range(6):
            partial = []
            for j in range(4):
                y = (3-2*j)/sqrt(3)
                phi = lambda g: tanh(x*y+(1+z)*g)
                mean = expectation(phi)
                partial.append((comb(3,j)/8, (-1)**j*mean, y*mean,
                                expectation(lambda g:g*phi(g)), expectation(lambda g:phi(g)**2)))
            m, a, b, second = [fsum(row[0]*row[i] for row in partial) for i in range(1,5)]
            gram = second-a*a-b*b
            weight = m/gram
            x = sqrt(s*s-z*z-weight*weight)
        return m*weight

    def deficit(s):
        return (1-gain(s,h/6)/gain(s,h/3))/(s*s)

    coarse, fine = deficit(0.05), deficit(0.025)
    print(f'k=3 noise shift coefficient {h/3:.9f} (optimal), {h/6:.9f} (GD)')
    print(f'    relative deficit / distance squared at .05 and .025: {coarse:.6f}, {fine:.6f}')
    print(f'    predicted limit {predicted:.6f}')
    assert abs(fine-predicted)<0.02*predicted and abs(fine-predicted)<0.4*abs(coarse-predicted)


gap_check()
