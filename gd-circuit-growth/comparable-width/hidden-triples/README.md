# Why learning a hidden vote can require two trainable layers

[Paper](paper.pdf) · [Main theorem](source/paper.tex) · [Test-error curve](source/curve.tex) · [Freezing either matrix](source/freeze.tex) · [Finite checks](verification/check.py)

Multiply the bits within each of $r$ unknown disjoint triples and take a majority of those products. The learner sees independent fair bits and only the final label. A fully connected tanh network with **three equal hidden widths** learns this growing circuit.

- **Three gradient steps** suffice for the probability of a wrong sign to tend to zero. The test mean squared error at that point is still at least $9/16-o(1)$.
- **More steps** bring the mean squared error to zero. A number growing more slowly than every positive power of $r$ suffices.
- **Freeze either the second or third hidden matrix at initialization**, training all other weights by the same rule. In each case the test mean squared error stays at least $1-o(1)$ throughout the first $r^{1/10000}$ steps.

The theorem does not give the same lower bound for the classification error of the frozen networks.

## A criterion for other votes

Allow any Boolean rule on the triple products for which each product has the same absolute correlation with the label, of order $1/\sqrt r$. Orient the products so that each correlation is positive. Let $u$ be their sum divided by $\sqrt r$. The network learns the label to vanishing mean squared error in $r^{o(1)}$ steps **exactly when odd polynomials of degree $o(\log r)$ in $u$ approximate the label to vanishing mean squared error**.

Majority of three group majorities on equal growing groups of triples fails. Knowing the total sum leaves uncertainty about the winning group votes. The paper also gives a quantitative error formula through $r^{1/10000}$ steps.

## Why the two layers help

The first step changes the middle layer into random threshold features of the individual bits. The leading term of their kernel is linear and has zero correlation with the target. Dependence between coefficients within a triple produces a much smaller term carrying the sum of the triple products. The next update of the last hidden matrix amplifies this term. The third update uses the resulting features in the readout.

[The finite-width argument](../feedback/) explains why at equal widths one has to account for the same Gaussian matrix being used backward and forward. [The calculation here](source/reduction.tex) keeps both this correlation and the effect of neurons close to a threshold. They change the quantitative prediction.

## Scope and reproduction

All entries start as independent Gaussians with variance reciprocal to fan-in. All train simultaneously on a single sample using half squared loss. The output is the final dot product divided by $L\sqrt m$, where $m$ is the common width and $L=4m^{1/200}$. The fixed learning rate for every entry is $L^2/4$. The final hidden activation can also be scaled arctangent. We use a sparse family with $r\to\infty$, $d\ge r^{32}$, sample size $n\ge d^{10000}$ and width $m\ge n^{10^7}$, all polynomially bounded in $d$. The exponents are sufficient for the proof and far too large for practical estimates.

Run `bash build.sh` to rebuild the PDF and `python3 verification/check.py` for the [recorded calculations](verification/check.txt). The script checks Gaussian moment identities and the variance lower bound, and evaluates constants in the curve by quadrature. These are finite checks of the formulas. The paper has no Lean formalization.
