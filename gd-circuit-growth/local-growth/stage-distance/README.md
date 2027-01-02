# The best Euclidean move after a feature discovery

[Paper](paper.pdf) · [Variational formula](source/model.tex) · [Small distances](source/small.tex) · [Exact one-neuron theorem](source/one.tex) · [Comparison with gradient descent](source/applications.tex) · [Numerical check](verification/check.py) · [Output](verification/check.txt)

Consider a wide tanh network after fitting the lower odd degrees and a few neurons. Give it one Euclidean movement budget $s$ for all parameters together, including readouts. A small budget is best spent on **one fresh neuron** whenever the leading signal is nonzero.

More precisely, let $A$ be the residual and $\lambda_k$ the maximum absolute value on the unit sphere of the polynomial of its degree-$k$ Walsh coefficients. The best decrease in test mean squared error is

$$
\kappa \lambda_k^2 s^{2k}+O(s^{2k+1})+O(d^{-c}).
$$

Here $k\ge3$ is the first odd degree above the lower levels fitted separately, $d$ is the number of independent sign inputs and $\kappa$ is an explicit activation constant. If $\lambda_k$ stays positive, a nearly optimal move spends almost its entire squared budget on changing one hidden row. A [different metric](../stage-optimum/) gives each row its own budget and can favor a large number of small changes.

## What gradient descent achieves

The paper compares with [successive discoveries under squared loss](../successive-degrees/). If an isolated winner grows along a direction maximizing the residual polynomial, its early growth is asymptotically optimal at its own distance. For an arriving direction $e$ with a smaller value, the limiting ratio is $|Q_k(e)|^2/\lambda_k^2$. This comparison starts late in the approach to the discovery, when the signal radius reaches $d^{-1/8}$, and ends at radius $s$. The preceding quiet interval may contain substantial total motion.

## Where training first falls short

In the limiting problem a single new neuron suffices **exactly** at every sufficiently small fixed radius when the degree-$k$ signal stays bounded below. To second order, gradient descent shrinks the Gaussian component of that neuron by half the optimal amount. At $k=3$, for example, the optimal shrinkage is approximately $1.056 s^2$ compared with $0.528 s^2$ by gradient descent. Even when the best direction is unique up to sign, the fraction of the optimal gain missed by training is about $0.836 s^2$ at small radius. The comparison is in the limit of large dimension, then small radius.

The leading coefficient is the part relevant to the next gain in the training regime. A higher degree can permit a smaller gain at the same fixed radius even when training stalls. Parity on $k+2$ bits is an example.

The fixed-budget formula uses a comparison network with one independent Gaussian variable per fresh neuron. It assumes the bulk can still fit the lower degrees cheaply and its current readouts have small total norm. The small-radius power law additionally assumes positive curvature at the fit of the learned neurons.

## Reproduction

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with Python 3.10 or later. The numerical check compares Gaussian integrals with the leading predictions for parity on three, five and seven bits. It also checks the predicted gain difference between the two noise shifts on three-bit parity.
