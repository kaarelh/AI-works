# When do the current readouts suffice for the next local fit?

[Paper](paper.pdf) · [General theorem](source/model.tex) · [Successive discoveries](source/training.tex) · [General targets and growing votes](source/more.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

Consider a wide tanh network that has already learned a few features by gradient descent. How much improvement is available if we keep the old neurons fixed and make small changes to the hidden weights of the remaining neurons? The answer depends on what happens to their output coefficients, also called readouts.

| Allowed change to the remaining readouts | Hidden movement per row needed for a constant gain on a nonzero residual cubic |
| --- | --- |
| Fit all of them freely | $m^{-1/6}$ |
| Preserve their ratios and choose one common multiplier | $m^{-1/6}$ |
| Keep them exactly as they were | $(m d^{-3/2})^{-1/3}$ |

Here $d$ is the input dimension and $m=\lceil d^{2+\alpha}\rceil$ with $0<\alpha\le 1/100$. The last radius is larger by a factor of order $d^{(1-\alpha)/6}$. These results are for [regular stages of gradient descent](../next-gain/) on uniform signs, with nonlinear odd target supported on a fixed number of bits, $n\ge d^{3+\epsilon}$ iid examples for fixed $\epsilon>0$ and a small polynomial step size. The same table of exponents holds at the first quiet period for an arbitrary Boolean target whose cubic correlation has a peak bounded away from zero.

At each [regular stage for fixed odd degree](../successive-degrees/) $k\ge 3$, take $m=\lceil d^{k-1+\alpha}\rceil$ and $n\ge d^{k+\epsilon}$. The two radii become $m^{-1/(2k)}$ and $(m d^{-k/2})^{-1/k}$. A fixed nonzero degree-$k$ residual gives a constant improvement exactly at these scales. The ratio between the radii is $d^{(1-\alpha)/(2k)}$ up to rounding.

## How much is lost by fitting only one number?

The [free-readout formula](../stage-optimum/) balances improving the fit with a penalty on the sum of absolute coefficients in a representation of the new cubic. A single common multiplier increases that penalty by a factor determined by the cubic polynomial $Q$ of the residual. On an independent standard Gaussian vector $G$, the factor is

$$
\frac{\mathbb E[Q(G)^2]}{(\mathbb E|Q(G)|)^2}.
$$

For the [vote of many five-bit gates](../clean-vote/), at any quiet stage with a diverging number of gates still to learn, this factor tends to $\pi/2$. At radius $m^{-1/6}$ the best gain falls from about **28.84% to 18.36%** of the squared error drop from the next discovery by training. If all readouts stay fixed, the same radius gives a negligible fraction. Gradient descent itself can move a few neurons much farther.

The optimization theorem gives the squared error up to vanishing additive error for much more general readout vectors. It covers the raw empirical loss on the same examples used for training. It requires that the unspecialized neurons are close to their initial weights and that the existing features are well conditioned after the lower Fourier levels are removed. Its proof shows how a small reserve of neurons can undo unwanted lower correlations even when the readouts depend on the initial random weights.

## Reproduction

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with Python 3.10 or later. The checks test finite identities and numerical constants. The asymptotic arguments are mathematical proofs.
