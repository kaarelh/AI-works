# Which Boolean functions can one feature-learning step teach a wide tanh network?

[Paper](paper.pdf) · [Main statements](source/paper.tex) · [Separation proof](source/examples.tex) · [Finite checks](verification/check.py)

On uniformly random bits, parity on a growing number of coordinates is hard for this learner. Reverse the labels on the two central Hamming levels and it becomes easy, even when every coordinate matters. For odd $k$, the fraction of changed labels is only $\Theta(k^{-1/2})$.

The learner is a fully connected two-layer tanh network initialized with independent Gaussian weights, with variance $1/d$ for the physical input weights and variance one for the biases. It takes one full-batch gradient step on all parameters, freezes the hidden weights, and trains the readout by gradient descent on the same examples. The first step can be polynomially large in mean-field coordinates.

## A characterization

The paper gives necessary and sufficient conditions for reaching arbitrarily small population loss with polynomial resources. Both use a distribution of features determined to inverse-polynomial accuracy by bounded-degree Fourier coefficients of the labels.

- For **squared error**, the target must have little energy on the small eigenvalues of the feature kernel.
- For **squared hinge loss**, no moderately concentrated reweighting of the inputs can make the labels nearly orthogonal to the features in mean square.

The conditions have no step-size parameter. The [proof](source/characterization.tex) compares all polynomial first-step schedules to one reference distribution. The [finite-sample argument](source/finite.tex) gives a high-probability guarantee at every width and sample size above polynomial thresholds. The conditions describe this specific training rule and loss. Bare sign accuracy, special finite widths and continued hidden-layer training can behave differently.

## Why the changed labels help

An unknown signed sum of $k$ input coordinates determines the two levels where labels change. The changes introduce weak individual correlations with its summands. After one gradient step, inverse-polynomial fractions of neurons implement approximate thresholds at all the relevant levels of that sum. Their averages can recover the desired profile exactly in the population limit.

When $k=d$ is odd, the affine linearization at initialization needs exponential parameter displacement to attain small loss on the very same task. The trained nonlinear network needs only polynomial resources.

## Reproduction

Run `bash build.sh` with pdfLaTeX to rebuild the paper. Run `python3 verification/check.py` with Python 3.9 or later for the finite identities and examples in [the recorded output](verification/check.txt). The general proof is mathematical and has no Lean verification.
