"""Test the derivative and all three updates on a complete small cube."""
import numpy as np

rng = np.random.default_rng(917)
d = 9
x = (1 - 2 * ((np.arange(2**d)[:, None] >> np.arange(d)) & 1)).astype(float)
perm = rng.permutation(d)
group = np.argsort(perm) // 3
orientation = rng.choice([-1., 1.], d)
z = x * orientation
majorities = np.sign(z[:, perm].reshape(-1, 3, 3).sum(2))
y = np.sign(majorities.sum(1))
# For this check both gates are ternary majorities. The theorem uses
# q>=101 above the first layer. Verify the needed gap directly here.
mu = z.mean(1)
r = 1 / 300
root_r = 1e-3
res = y - r*root_r*mu
b = 64.
tensor = (b - z[:, :, None, None] * z[:, None, None, :])
features = z[:, None, :, None] - mu[:, None, None, None]
g = np.mean(res[:, None, None, None] * tensor * features, axis=0)
i, j, k = np.indices(g.shape)
best = ((group[i] == group[j]) & (group[j] == group[k])
        & (i != j) & (j != k) & (k != i))
assert np.ptp(g[best]) < 1e-10
assert np.min(g[best]) > np.max(g[~best]) + .1
print("minimum winning score and maximum outsider",
      *(f"{v:.6f}" for v in (np.min(g[best]), np.max(g[~best]))))

# On a routed layer test each term including the two key indices.
raw = rng.normal(size=(d,d,d)) * .002
vec = rng.normal(size=raw.shape)
def layer(w, val):
    logits = (b - val[:, :, None, None] * val[:, None, None, :]) * w
    logits -= logits.max(axis=(2,3), keepdims=True)
    e = np.exp(logits)
    p = e / e.sum(axis=(2,3), keepdims=True)
    a = (p * val[:, None, :, None]).sum(axis=(2,3))
    return a, p


def derivative(w):
    a, p = layer(w, z)
    diff = a-mu[:, None]
    return .5*np.mean(diff**2), np.einsum(
        "ni,nijk,nijk->ijk", diff, p*tensor,
        z[:,None,:,None]-a[:,:,None,None], optimize=True)/(d*len(x))


fd = (derivative(raw+1e-7*vec)[0]-derivative(raw-1e-7*vec)[0])/2e-7
assert abs(fd-np.sum(derivative(raw)[1]*vec)) < 1e-7

# In each stage all other parameter derivatives vanish on the sampled
# inputs. Evaluate the gradient of the average half squared loss.
eta = 1e11
omega = np.sqrt(1e3*d**3/(4*eta*root_r))
gamma = rng.normal(size=d)*1e-12
theta = rng.normal(size=d)*1e-12
weights = rng.normal(size=(d,d,d))*1e-12
tab = rng.normal(size=(d,4))*1e-12
first = x*gamma
f0 = first.mean(1)*r*root_r
gamma += eta*r*root_r*(x.T@(y-f0))/(len(x)*d)
assert np.min(abs(gamma)) > 1
signs = np.clip(x*gamma, -1, 1)
assert np.array_equal(signs, z)
a, prob = layer(weights*omega, signs)
stage1 = r*signs+4*(a-mu[:, None]+theta*mu[:,None])
assert abs(stage1).max() < 1/30
err = y-root_r*stage1.mean(1)
weights += (eta*4*omega*root_r/d) * np.mean(
    err[:,None,None,None]*tensor*prob*
    (signs[:,None,:,None]-a[:,:,None,None]), axis=0)
theta += eta*4*root_r/d*np.mean(err*mu)
assert np.all(theta > 1)
chosen = np.argsort(weights.reshape(d,-1), axis=1)[:, -2:]
assert np.all(np.take_along_axis(best.reshape(d,-1), chosen, axis=1))
new_a, _ = layer(weights*omega, signs)
out = np.clip(r*signs+4*new_a, -1, 1)
assert np.array_equal(out, majorities[:, group])
v = root_r*out + 1.5*out.mean(1, keepdims=True)
bins = np.rint(v+1.5).astype(int)
assert np.max(abs(v+1.5-bins)) < 1/15
idx = np.broadcast_to(np.arange(d), bins.shape)
f2 = tab[idx, bins].mean(1)
np.add.at(tab, (idx,bins), eta*(y-f2)[:, None]/(d*len(x)))
f3 = np.clip(tab[idx, bins], -1, 1).mean(1)
assert np.array_equal(y, f3)
print("Directional derivative, orientations, hidden groups, gates and all 512 outputs passed.")
