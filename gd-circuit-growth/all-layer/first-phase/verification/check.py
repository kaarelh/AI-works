"""Independent quadrature and arithmetic checks for the first learning curve."""
import csv
from math import comb, cosh, pi, sinh, sqrt, tanh
from pathlib import Path
import numpy as np
from scipy.integrate import quad

def gaussian(fun):
    return quad(lambda x: fun(x)*np.exp(-x*x/2)/sqrt(2*pi), -12, 12,
                epsabs=1e-13, epsrel=1e-13)[0]

mu = gaussian(lambda g: 1-tanh(g)**2)
for d in (31, 127, 511):
    for z in (-1., 0., 1.6):
        for s in (0., .4, 1.3):
            cov = z*sinh(2*s)/sqrt(d+1)
            var = 1 + (cosh(2*s)-1)*z*z/(d+1)
            direct = cov/sqrt(var)*gaussian(lambda g: g*tanh(g*sqrt(var)))
            by_parts = cov*gaussian(lambda g: 1-tanh(g*sqrt(var))**2)
            assert abs(direct-by_parts)<1e-12
print(f"Gaussian integration by parts passes for 27 reference states. mu = {mu:.10f}.")

with Path(__file__).with_name('runs.csv').open() as f:
    rows = list(csv.DictReader(f))
paths = {(r['rule'], int(r['d'])) for r in rows}
assert len(paths)==5
for rule,d in sorted(paths):
    series = [r for r in rows if (r['rule'],int(r['d']))==(rule,d)]
    c = {'Majority':sqrt(d)*comb(d-1,d//2)/2**(d-1),'Mixed':0.5,'Parity':0}[rule]
    s = 0.
    t = 0
    for row in series:
        while t<int(row['step']):
            p = mu*sinh(2*s)/sqrt(d+1)
            assert -1e-12<=p<=c+1e-12
            s += float(row['eta'])*mu*(c-p)/sqrt(d+1)
            t += 1
        p = mu*sinh(2*s)/sqrt(d+1)
        assert abs(float(row['p'])-p)<1e-8
        assert abs(float(row['predicted_mse'])-(1-c*c+(p-c)**2))<1e-8
        assert 0<=float(row['sign_accuracy'])<=1
    print(f"{rule} on {d} bits, final MSE from curve {float(row['predicted_mse']):.5f}, test set {float(row['observed_mse']):.5f}.")
