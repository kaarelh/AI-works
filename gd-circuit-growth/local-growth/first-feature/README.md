# The first nonlinear feature learned by a wide tanh network

[Paper](paper.pdf) · [Training and main theorem](source/model.tex) · [Prediction criterion](source/reference.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

**Which rule gets a constant improvement beyond its lower odd Fourier levels?** For any fixed odd $k\ge3$, form the homogeneous multilinear polynomial with coefficients given by the degree-$k$ label correlations, multiplied by $(-1)^{(k-1)/2}$. Its maximum on the unit sphere determines the leading time to improvement. When the maximum stays bounded below, one row grows toward a direction nearly attaining this maximum, up to sign.

This is a one-hidden-layer tanh network on independent uniform bits. It uses Gaussian fan-in initialization, a common step size and one reused sample. At width $m=\lceil d^{k-1+\alpha}\rceil$, $0<\alpha\le0.01$, and $n\ge d^{k+\epsilon}$ examples the relevant time is $(d/\log d)^{k-1}$ in step-size units. The paper allows arbitrary noisy sign labels and gives a stopping rule for the first transition.

Vanishing test mean squared error against the conditional mean has a further necessary and sufficient test. A population calculation selects one initial row. The ensuing one-neuron flow includes the refitted lower degrees. In general this test is implicit. For a [regular set of candidates](../selection/) the distribution over directions is explicit. See [the cubic converse](../rigidity/) and [five-bit classification](../five-bits/) for structural versions.

The [width extension](../wider/) covers more powers of $d$ by comparing training runs with one neuron removed.

Run `bash build.sh` to rebuild. The NumPy check enumerates a small truth table and tests the derivative and spherical maximum of its label polynomial.
