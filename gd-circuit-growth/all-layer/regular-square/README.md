# Learning the values of regular halfspaces by gradient descent

[Paper](paper.pdf) · [TeX source](source/paper.tex) · [Identity checks](verification/check.py)

For a majority of many fair bits, a linear score can already classify correctly. It still predicts magnitudes poorly. This paper shows that a wide network trained with squared loss learns the actual values, without taking signs or clipping the score at evaluation.

The targets are homogeneous halfspaces whose largest normalized coefficient tends to zero. The weight on the constant bit counts toward this condition. A vanishing fraction of arbitrary label changes is allowed.

The network uses error-function activation, independent centered Gaussian initialization, the average of $N$ neurons at the output and ordinary simultaneous gradient descent on all parameters. It reuses one sample. As $N$ and the ratio of sample size to dimension tend to infinity, a common polylogarithmic update schedule gives vanishing mean squared test error. The initial tangent model still incurs at least $1-2/\pi-o(1)$ error throughout this interval.

The main argument tracks the distribution of effective neuron slopes in a limiting flow. A fourth-moment identity bounds how sharply the prediction can vary near the decision boundary. If training stopped making progress at a positive error, a fixed subset of the Gaussian tail would have readouts growing linearly forever, violating loss dissipation.

The estimates are asymptotic. The proof does not give useful numerical constants for a chosen target accuracy. Its moment identity depends on the activation.

Run `./build.sh` with pdfLaTeX to rebuild. Run `python verification/check.py` with NumPy and SciPy to reproduce [the checks](verification/results.txt). The checks concern the slope and moment identities in the proof. They do not certify the convergence theorem.
