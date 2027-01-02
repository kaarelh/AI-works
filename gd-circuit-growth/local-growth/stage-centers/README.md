# Counting isolated fits of neural networks on signs and Gaussians

[Paper](paper.pdf) · [Counting proof](source/proof.tex) · [Stable examples](source/sharp.tex) · [Sample comparison](source/empirical.tex) · [Local gain test](source/application.tex) · [Exact check](verification/check.py) · [Output](verification/check.txt)

A fitted network can have many equivalent parameter settings. We count the stationary points whose Hessians have all eigenvalues bounded away from zero. Fix bounds on the width, parameter norms, derivatives, target second moment and inverse Hessian. The target may use all $d$ input coordinates and change with $d$.

| Input law | Bound on the number of such points |
| --- | --- |
| Independent uniform signs | Polynomial in $d$ |
| Independent standard Gaussians | Independent of $d$ |

The polynomial can be necessary. On signs, two tanh neurons can use opposite weights on an irrelevant bit to implement two opposite biases. The bit cancels from the output. Using $s$ pairs gives order $d^s$ distinct exact fits with uniformly positive curvature. The [rank check](verification/check.py) proves independence of the projected tangent functions in one such example by enumerating 64 sign patterns.

## How the count helps with a wider learner

Suppose some neurons have settled near a well-conditioned fit and the others are close to their Gaussian initialization. A [local optimization formula](../stage-optimum/) measures what a small movement of every row can gain. It requires a short deterministic list of possible learned features. The counting result supplies that list automatically, even when the learned features are dense and depend on the training sample.

On sign inputs, one can check curvature and stationarity by refitting all odd degrees below $k$ on the training sample and differentiating the resulting loss. For fixed odd $k\ge3$, the exponent of the sample size needed to estimate that Hessian uniformly is $\max(k-2,3/2)$. This is a statement about the loss of the fitted neurons. The sample size needed for the [full local empirical optimum](../stage-samples/) can be larger. Concluding that [gradient descent will realize a further gain](../successive-degrees/) also needs assumptions on the training trajectory.

## Reproduction

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with Python 3.10 or later. The check covers the finite algebraic example. The asymptotic statements have mathematical proofs.
