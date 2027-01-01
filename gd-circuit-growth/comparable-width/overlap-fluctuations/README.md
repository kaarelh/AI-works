# What survives a large gradient step in a deep Gaussian network?

[Paper](paper.pdf) · [Model](source/paper.tex) · [General test](source/test.tex) · [Linear Fourier criterion](source/structure.tex) · [Finite checks](verification/check.py)

The inputs are independent fair bits and the labels are signs. Write $p=\mathbb E[X f(X)]$ for the linear Fourier coefficients of the target. At two hidden layers and $d^{3/2}\le n\le d^2$, **strong learning in bounded time is equivalent to**

$$
\sqrt{n/d}\, f(X) p^\top X \longrightarrow +\infty
\quad\text{in probability}.
$$

When this holds, the test mean squared error vanishes uniformly from step two through $d^{1/50}$. This includes majority on an unknown odd subset of any size, even all $d$ bits. For a fixed rule on a bounded set of bits the criterion asks whether its linear projection has the correct strict sign on every pattern.

The criterion also characterizes vanishing minimum test error through $d^{\xi/10}$ whenever $\sqrt{n/d}\,\|p\|_2\ge d^\xi$ for a fixed $0<\xi\le 1/2$. The bounded-time converse alone would leave open success at later steps.

At $n=\lceil d^{3/2}\rceil$ the [one-dimensional criterion](../scalar-law/) covers all signal sizes through a polynomial deadline. A [second result](../linear-margin/) gives a related test for success across a range of sample sizes.

## What happens at larger depths?

For every fixed number of hidden layers from two onward, every Boolean rule and every polynomial training deadline, Theorem 1 gives a second test. It computes the error curve in distribution from the labeled sample, Gaussian integrals and a matrix power. This calculation is independent of the training width. It applies for polynomial sample sizes at least $d^{3/2}$, including cases with no linear signal.

The first step changes the features in all hidden layers. Initial activations and newly learned signs have zero limiting overlap. The gradient amplifies their finite-width fluctuations, which determine the signs learned in the next layer. Using the same matrix for features and gradients changes the law of these fluctuations. After the first step the hidden units remain saturated and the readout fits a kernel on the learned signs.

## Which training regime?

This is a fully connected tanh network with no biases, equal sufficiently large polynomial widths and independent Gaussian initialization at unit gain. The first layer trains its entries directly. Later matrices use the explicit factor $1/\sqrt m$ at width $m$. The output is the average readout divided by $L=m^{100(H+1)}$ at $H$ hidden layers. Every parameter receives the same step $mL^2\eta$ on half squared loss with the same data at each update. The general test uses fixed $0<\eta\le1$, and the Fourier criterion takes $\eta=1$. This is a very large step regime.

## Proof and reproduction

- [Initial Gaussian conditioning](source/initial.tex) · [Adaptive comparison](source/comparison.tex) · [Saturation and training](source/saturation.tex)
- [Sample covariance estimates](source/geometry.tex) · [Pairwise Gaussian bounds](source/pair.tex) · [Proof of the criterion](source/truth.tex)

Run `bash build.sh` with pdfLaTeX to build the paper. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy to reproduce the [output](verification/check.txt). The checks compare directional derivatives, simulate the two-layer Gaussian correction and test Boolean examples. The proof is analytic and has no Lean formalization.
