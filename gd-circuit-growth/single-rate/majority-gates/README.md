# Learning a Boolean function of hidden majorities

[Paper](paper.pdf) · [Rank test and theorem](source/paper.tex) · [Which slopes appear](source/scores.tex) · [Positive result](source/positive.tex) · [Sharp lower bound](source/negative.tex) · [Fixed tolerances](source/fixed.tex) · [General kernel theorem](../gradient-kernel/)

The target divides independent bits into a fixed number of hidden blocks, computes their majorities and applies a Boolean gate. Gradient descent sees the original bits and only the final label. When can it drive test mean squared error to zero in polynomial time?

**The answer in this regime is a rank test on the final gate.** Remove irrelevant arguments. Expand the truth table in products of signs. Take the lowest nonzero degree and the degree immediately above it. Differentiate the sum of those two levels, viewed as a multilinear polynomial, with respect to each argument. The network succeeds exactly when those derivatives are linearly independent as polynomials.

| Gate on the hidden majorities | Rank | Vanishing test MSE |
| --- | ---: | --- |
| Parity of $r$ majorities with labels $-1,+1$ | $r$ | Any fixed deadline exponent above zero suffices |
| Majority of three | 1 | No fixed polynomial deadline suffices |
| Use a third majority to select between two others | 3 | Exactly the deadline exponents above $1/2$ |
| Parity of $r\ge 2$ majorities with labels $0,1$ | 0 | No fixed polynomial deadline suffices |

For a gate passing the test, compute the rank $s$ of the partial derivatives of the lowest level alone. If this already equals the number of relevant arguments, every deadline $T=\lfloor d^\tau\rfloor$ with $\tau>0$ suffices. Otherwise the network succeeds exactly when $\tau>s/2$.

The first gradient update creates random affine sign features. On the block sums, some slopes are much larger than the rest. A second group of slopes is comparable to the remaining variation within blocks. Both groups can support learning. For a direction absent from both, the proof constructs a test using high-order finite differences that remains correlated with the label and has negligible correlation with the learner's predictions.

The lower bound concerns a single polynomial deadline with vanishing MSE as dimension grows. Even the best iterate through a failing deadline has a positive error floor. For every fixed error tolerance, all gates succeed at some exponent depending on that tolerance.

The [rank test for a different width profile and parameterization](../raw-gates/) has a related form, with a correction for the offset and different deadline exponents.

## Scope

The hidden blocks are disjoint, of equal growing odd size and each contains a constant fraction of the input bits. The fully connected tanh network uses any fixed number of hidden layers from two upwards, Gaussian initialization, one squared loss and one common learning rate on every parameter and step. The result uses the width gap and normalization in [The kernel learned in one step by a deep neural network](../gradient-kernel/paper.pdf). The first width and sample size are above polynomial thresholds. Every subsequent hidden layer has the same width, much larger than both. All resources can be polynomial in the input dimension.

Run `bash build.sh` to regenerate the PDF. With NumPy, run `python3 verification/check.py` to reproduce [finite checks](verification/check.txt) of the examples, the two projection identities on every signed three-input truth table, the distribution of the coupled bit flips, the Gaussian change of measure and the sign covariance. There is no Lean formalization.
