# Computing a nearly optimal local change in a wide tanh network

[Paper](paper.pdf) · [Sample estimate](source/matrix.tex) · [Search](source/project.tex) · [Network implementation](source/construct.tex) · [Statistical queries](source/queries.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

Consider a one-hidden-layer tanh network on $d$ independent sign inputs. Each hidden row of the width-$m$ network may move by $m^{-1/(2k)}$ in Euclidean distance. The readouts are free. For fixed odd $k$ and fixed accuracy, we give a randomized polynomial time algorithm for matching the best **population squared error** achievable within this neighborhood, for arbitrary bounded labels.

| Odd degree | Labeled examples sufficient in polynomial time | [In principle](../stage-learning/) |
| --- | --- | --- |
| $k=3$ | $O(d^{3/2}\log d)$ | $O(d)$ |
| Fixed $k\ge5$ | $O(d^{k-2})$ | $O(d^{k-2})$ |

The assumptions include $d^{k-2+\delta}\le m\le d^{k-\delta}$ for fixed $0<\delta<1$. We start with independent Gaussian initial rows of expected squared length one. We also allow a bounded number of learned neurons that have small overlaps with the remaining initial rows and well-conditioned projected features. The learner is given the positions of those neurons and their identities. They may have been trained on the same examples.

## How it works

We form two empirical estimates of the degree-$k$ correlations, one from each half of the sample. Multiplying the two matrices with one transposed gives an accurate estimate of the leading signal subspace. We reduce a [moment problem](../stage-optimum/) to a small space containing those directions and then implement its solution using the available neurons. The arithmetic running time is polynomial at fixed degree, with potentially very large constants. This is an explicit algorithm for the comparison problem. [Ordinary gradient descent](../successive-degrees/) is studied separately.

A learner restricted to noisy answers to scalar expectation queries needs tolerance of order $d^{-k/2}$ up to logarithmic factors, even on deterministic Boolean labels. This restriction does not apply to the algorithm using individual examples.

## Reproduction

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with Python 3.10 or later. The script enumerates a ten-bit example of the lower-bound construction and checks the correlation and matrix identities. The general claims are proved mathematically.
