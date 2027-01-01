# The population kernel after learning disjoint parity triples

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Finite checks](verification/check.py) · [Network application](../fan-in-gates/)

Consider a Boolean rule of many disjoint three-bit parities, with each parity equally correlated with the label at order $1/\sqrt r$. Theorem 1 computes the random feature obtained by a population gradient update from a particular Gaussian field. Its sign kernel depends asymptotically on the two inputs through their sums of parity votes. One Gaussian variable survives across inputs, so the kernel averages a product of two error functions with the same random scale.

The paper gives an $L^2$ approximation to the rescaled update and $L^3$ estimates for the sign mean and kernel on independent uniform inputs. The appendix bounds the chance of a very small score at any fixed input. The [network paper](../fan-in-gates/) treats the initialization, training sample and gradient descent trajectory.

Run `bash build.sh` to rebuild the PDF with pdfLaTeX. Run `python3 verification/check.py` with Python 3.10 or later to reproduce the [exact arithmetic checks](verification/check.txt) of cumulants and Walsh traces. These checks cover finite algebraic identities. The asymptotic estimates rely on the mathematical proof.
