# Gradient descent learns parity at minimum readout norm

[Paper](paper.pdf) · [Statements](source/paper.tex) · [Optimal representations](source/norm.tex) · [How the features form](source/small.tex) · [Why they persist](source/tube.tex)

A two-layer tanh network trained on one sample of uniform bits learns parity of any fixed number of unknown coordinates. Its test mean squared error tends to zero. With a norm stopping rule it also attains the smallest possible total absolute readout weight.

For two-bit XOR, the minimum weight is **two**. The optimal network averages four signed majorities on the two bits and the constant bias input, with an overall scale of two. All four features are needed to cancel the lower-degree terms. The general theorem identifies the unique optimal mixture at every fixed parity size and shows that training produces it.

## Training regime

The input weights have independent Gaussian fan-in initialization. A small output multiplier gives the hidden features time to develop. Every parameter is trained at the same rate by full-batch gradient descent on the squared loss. The width may grow arbitrarily slowly.

For parity of $r$ bits, let $k$ be the smallest odd integer at least $r$. With $D=d+1$, the output multiplier is $1/R$ for $R=D^{k-1}$. The proof uses at most $\lceil R^2 \log^5 R\rceil$ steps and $D^{4k+6}$ examples suffice. These powers depend on the parity size.

**This yields an exact boundary for parity.** The [converse](source/growing.tex) proves that if the size grows, then at sufficiently large polynomial widths and sample sizes the scores remain smaller than any prescribed inverse power throughout a prescribed polynomial number of updates. It allows any output divisor at least one and adaptive common steps up to 1/4 in mean-field units. Thus polynomial learning of the values at all sufficiently large widths and sample sizes is possible precisely for bounded parity sizes. The size may be used in choosing the schedule. The proof of this converse alone gives no bound on raw signs.

[The initial linearization](source/tangent.tex) still has mean squared error at least $1-o(1)$ at the same training budget. Larger budgets are outside that comparison.

## Reproduction

Run `bash build.sh` with pdfLaTeX to rebuild the paper. Run `python3 verification/check.py` to reproduce the [finite identity checks](verification/check.txt). These check the mixture, the majority coefficients, the nearest-level covariance and the divided differences. The proof has no Lean verification.
