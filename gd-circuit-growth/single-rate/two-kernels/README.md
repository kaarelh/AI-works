# Two kernels learned by gradient descent at one learning rate

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Numerical checks](verification/check.py) · [Check output](verification/check.txt)

Can we predict the test error curve without tracking the weights of a very wide network? For a particular scaling of a two-hidden-layer tanh network, **two Gaussian expectations followed by a matrix exponential determine the curve**. The input is uniform on the Boolean cube. Any Boolean target fixed before sampling is allowed.

## The test

1. Use the labeled sample to construct a random linear threshold feature. Its pairwise second moments give the first kernel $K$.
2. Draw a Gaussian feature with covariance determined by $K$. Perturb it using the labels and $K$, then apply tanh. Averaging gives the starting score $b_0$ and the second kernel $L$.
3. Evolve the residual on the training sample $S$ as $e^{-\tau L(S,S)/n}(f(S)-b_0(S))$. Section 2 gives the corresponding score on a fresh input, including the case of a singular sample matrix.

A vanishing test mean squared error for this score is necessary and sufficient for strong learning by the network at the same deadline. This also holds for the best iterate in the window. The test still involves the random sample, Gaussian integrals and averaging over the test distribution. It does not reduce every task to a simple structural property of the target.

## Regime and applications

Both hidden matrices start with independent Gaussian entries of fan-in variance. The readout averages the final features with independent standard Gaussian weights. Each hidden layer may include trainable Gaussian biases. All entries train by full-batch gradient descent on squared loss, at the same constant step size $M\eta$ with $\eta=m^{-7/8}$. The widths $m,M$ are very large and unequal. All sizes grow at most polynomially in $d$.

- **Theorem 1** assumes $n\ge d^2$, $m\ge n^{100000}$ and $M\ge m^{10}$. It controls the trajectory through effective time $\tau=(t-2)\eta\le m^{1/10000}$. The gain $m^{1/8}$ in the second feature is the only width dependence in the prediction formula at a given $\tau$.
- **Theorem 2** replaces the second tanh by a limiting sign for $n\ge d^{40}$ and $\tau\le n^{1/100}$. The prediction formula at a given $\tau$ then has no width dependence.

The [hidden triples paper](../fan-in-gates/) uses Theorem 1 to obtain a structural criterion for rules of many disjoint three-bit parities. [Larger odd parities](../odd-vote-time/) exhibit different learning times and different limits on approximation.

## Reproduction

Run `bash build.sh` to rebuild the PDF. Run `python3 verification/check.py` with NumPy for a finite example under all four bias choices. The script compares direct sampling of the first signs with the conditional Gaussian arcsine formula, checks the second kernel and initial score against their large-gain limits, and compares the matrix formula with Euler integration on training and held-out inputs. It includes a repeated example so the sample matrix is singular.

The example uses $d=5$ and $n=10$ to test the formulas cheaply. It neither simulates the asymptotic network widths nor certifies the approximation theorem.
