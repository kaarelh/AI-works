# Learning the best local move in a wide tanh network

[Paper](paper.pdf) · [Learning rule](source/estimator.tex) · [Lower degrees](source/low.tex) · [Cubic lower bound](source/cubic.tex) · [Boolean labels](source/boolean.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

How many examples does it take to match the best population squared error available near a Gaussian initialization? We allow every hidden row of a width-$m$ network to move by at most $m^{-1/(2k)}$ and choose all readouts freely. The inputs are $d$ independent signs, the labels are bounded by one, $k\ge3$ is fixed and odd, and $d^{k-2+\delta}\le m\le d^{k-\delta}$ for fixed $\delta>0$.

The minimax expected excess tends to zero **exactly when** $n/d^{k-2}\to\infty$. The lower bound even holds for unknown deterministic Boolean functions. The rates below hold up to constant factors and an additive $O(d^{-c})$ for some $c>0$. The additive error limits the precision at very high sample sizes.

| Degree | Worst-case expected excess of an optimal learner |
| --- | --- |
| $k=3$ | $\min(1,\sqrt{d/n})$ |
| Fixed odd $k\ge5$ | $\min(1,d^{k-2}/n)$ |

For example, take $k=3$ and $m=d^2$. With $d^{1+\epsilon}$ examples for any fixed $\epsilon>0$, our learning rule achieves vanishing excess. At the same radius, [empirical square loss can be misleading](../stage-samples/) all the way up to order $d^{7/3}$ examples.

## Why the difference?

The population correlation of a local network with the target is controlled by its low Fourier levels and a degree-$k$ polynomial of label correlations. Our rule estimates those quantities and then optimizes a score using the known input distribution. This optimization may be expensive. The result establishes the sample size needed in principle.

The upper bound also applies [after learning a few well-conditioned features](../stage-centers/). Its proof uses the [local variational formula](../stage-optimum/). Whether ordinary gradient descent finds an improvement is a separate question addressed under additional assumptions in [Successive discoveries at every odd degree](../successive-degrees/).

## Reproduction

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with Python 3.10 or later. The checks enumerate the finite cubic identities in a twelve-bit example. The general statements have mathematical proofs.
