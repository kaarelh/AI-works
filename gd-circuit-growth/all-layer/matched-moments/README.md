# Identical Fourier coefficients through linear degree, different learning by gradient descent

[Paper](paper.pdf) · [Statements](source/paper.tex) · [Threshold construction](source/threshold.tex) · [Training proof](source/training.tex)

Three Boolean functions on uniform inputs have the same Fourier coefficients through degree $c d$ for some absolute $c>0$. Equivalently, looking at any $c d$ bits gives exactly the same conditional mean label on all three tasks. Each target has a linear-size Boolean circuit.

For a two-layer Gaussian-initialized tanh network, a single training schedule gives very different test errors.

| Target | Mean squared test error |
| --- | --- |
| A parity modified on two marked levels | Inverse-polynomial |
| The same rule with an additional parity when the marks differ | $1/2$ up to inverse-polynomial error |
| The same rule with an inner product modulo two when the marks differ | $1/2$ up to inverse-polynomial error |

The first two functions can both be approximated uniformly by shallow tanh networks with polynomially many neurons and polynomial weights. For the third function the [representation lower bound](source/equal.tex) applies at any width given polynomial total absolute readout weight.

## Why the first two training runs differ

The marked levels create a shared linear signal in the first gradient. A large first step produces threshold features that can resolve all the values of a particular signed sum. The first target is determined by that sum. The second needs another long parity on half the inputs, and the resulting features are nearly orthogonal to it.

The network takes one large hidden step with a smaller readout step, then trains both layers together by ordinary full-batch gradient descent on the same data. The hidden features are so saturated that most of their values barely change during the prescribed polynomial horizon. The first step size is chosen for that horizon. The proof leaves open what another schedule or much longer training would do on the second task.

A second theorem lets the optimizer use a common rate on both layers from the first step onward. It proves a separation between the first and third tasks. The lower bounds concern squared error.

## Reproduction

Run `bash build.sh` with pdfLaTeX to rebuild. Run `python3 verification/check.py` for the finite identities in [the recorded output](verification/check.txt). The proofs have no Lean verification.
