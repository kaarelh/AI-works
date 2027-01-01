"""Finite checks of parameterization, feedback and the prediction formula."""
import numpy as np
from scipy.special import ndtr
from scipy.integrate import quad

rng = np.random.default_rng(157)
d, m, n = 7, 19, 13
eta, L = 0.25, 4 * m**(1/200)
x = np.vstack((rng.choice([-1., 1.], (d, n)), np.ones(n)))
y = rng.choice([-1., 1.], n)
w = rng.normal(size=(m,d+1)) / np.sqrt(d+1)
v = rng.normal(size=(m,m)) / np.sqrt(m)
u = rng.normal(size=(m,m)) / np.sqrt(m)
a = rng.normal(size=m) / np.sqrt(m)
params = [w,v,u,a]


def loss(arrays, top):
    w, v, u, a = arrays
    h1 = np.tanh(w @ x)
    h2 = np.tanh(v @ h1)
    h3 = top(u @ h2)
    residual = y - a @ h3 / (L * np.sqrt(m))
    return np.mean(residual**2) / 2, (h1, h2, h3, residual)


for top, derivative in [
        (np.tanh, lambda z: 1-np.tanh(z)**2),
        (lambda z: 2*np.arctan(z)/np.pi, lambda z: 2/np.pi/(1+z**2))]:
    h1, h2, h3, residual = loss(params, top)[1]
    alpha = a * np.sqrt(m) / L
    q = (alpha[:,None] * derivative(u @ h2)) * residual
    r = (1-h2*h2) * (u.T @ q)
    delta = [
        eta * L**2/m * ((1-h1*h1) * (v.T @ r)) @ x.T/n,
        eta * L**2/m * r @ h1.T/n,
        eta * L**2/m * q @ h2.T/n,
        eta * L / np.sqrt(m) * h3 @ residual/n,
    ]
    for k, parameter in enumerate(params):
        step = rng.normal(size=parameter.shape)
        step /= np.linalg.norm(step)

        def shifted(t):
            arrays = list(params)
            arrays[k] = parameter + t * step
            return loss(arrays, top)[0]

        numerical = (shifted(1e-5) - shifted(-1e-5)) / 2e-5
        assert abs(numerical + np.sum(delta[k]*step)/(eta*L**2)) < 1e-9
print("Both activations, all four physical-array gradient steps agree with finite differences.")

# The soft correction multiplies an overlap tending to zero by D.
z, sigma = -0.8, 0.7
limit = np.sqrt(2/np.pi)*z/sigma
errors = []
for gain in [8., 32., 128.]:
    # Integrate the difference from sign, plus the analytic sign term.
    diff = quad(lambda v: (np.tanh(v)-np.sign(v))*np.exp(
        -0.5*((v-z)/gain/sigma)**2), -30, 30, points=[0])[0]
    mean = gain*(2*ndtr(z/gain/sigma)-1) + diff/(np.sqrt(2*np.pi)*sigma)
    errors.append(abs(mean-limit))
print("Soft overlap errors for gains 8, 32, 128:", *(f"{x:.8f}" for x in errors))
assert errors[1] < errors[0]/12 and errors[2] < errors[1]/12

# Regression for the term from reusing the original matrix.
cov = rng.normal(size=(5,5))
cov = cov @ cov.T / 5 + .4*np.eye(5)
score = rng.normal(size=5)
normal = rng.normal(size=(350000, 5)) @ np.linalg.cholesky(cov).T
observed = np.mean(normal*np.sign(normal @ score)[:,None], axis=0)
expected = np.sqrt(2/np.pi)*(cov @ score)/np.sqrt(score @ cov @ score)
assert np.linalg.norm(observed-expected) < 0.02
print("Gaussian transpose-feedback identity agrees with Monte Carlo to 0.02 in Euclidean norm.")

# Singular training Gram and held-out rows.
features = rng.choice([-1.,1.],(n+4,7))/np.sqrt(7)
gram = features @ features.T
p = rng.normal(size=n+4)
fitted = p.copy()
matrix = np.eye(n) - eta * gram[:n,:n]/n
for t in range(25):
    power_sum = sum((np.linalg.matrix_power(matrix,j) for j in range(t)),
                    np.zeros((n,n)))
    answer = p + eta/n * gram[:,:n] @ power_sum @ (y-p[:n])
    assert np.max(abs(answer-fitted)) < 1e-12
    fitted += eta/n * gram[:,:n] @ (y-fitted[:n])
print("The matrix-power formula matches 24 explicit steps on training and test rows.")
