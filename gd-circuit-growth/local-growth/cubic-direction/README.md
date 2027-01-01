# Which cubic features does gradient descent find first?

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Three-bit parity proof](../three-bits/) · [Computational checks](verification/check.py) · [Output](verification/check.txt)

Consider any signed Boolean function of $d$ independent fair bits with zero correlation with each individual bit. Train a fully connected tanh network with one hidden layer, $m=\lceil d^{1+\beta}\rceil$ hidden units for fixed $1/3<\beta<1/2$, and a linear readout. All parameters start as independent Gaussian weights with variance reciprocal to their fan-in. Full-batch gradient descent updates all parameters at one fixed rate on squared loss, reusing a single sample.

## A criterion for weak learning

The strength of the first detectable feature is

$$
\lambda_d=\frac16\max_{\|\theta\|_2=1}\left|\mathbb E[Y(\theta^\top X)^3]\right|.
$$

At elapsed times of order $d^2/\log^2 m$, training achieves a constant improvement in mean squared error over the zero predictor exactly when $\lambda_d$ stays bounded away from zero. For $\lambda_d\to\lambda>0$, Theorem 1 places the transition at

$$
\frac{1}{48\kappa\lambda^2}\frac{d^2}{\log^2 m},
$$

where $\kappa$ is the activation constant in equation (2). The theorem covers any fixed factor below or above this time. One neuron's displacement in weight space points in a direction asymptotically maximizing the cubic criterion. No fit in the network's initial tangent space can make a constant improvement.

## Two ways of combining majority and parity

* **Parity of three large majority votes** passes the criterion even though each cubic coefficient vanishes in the limit. The network can pick up a direction supported on a growing number of bits.
* **Majority of many disjoint three-bit parities** fails on this time scale despite constant total squared mass in the cubic coefficients.

The proof compares the trained network to [independent equations with a common correction](source/field.tex), finds [the first row to move](source/extreme.tex), and follows [its change in direction and influence on the rest of the network](source/late.tex). It builds on the [three-bit parity analysis](../three-bits/). The assumptions $n\ge d^{400}$ and $\eta\le d^{-100}$ with $n,1/\eta$ polynomial serve to control sampling and discretization errors. The result concerns the first fixed gain in squared loss. Eventual accuracy for general functions and smaller sample sizes remain open.

Run `bash build.sh` for the PDF. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy to check the two examples, the common correction and the radial threshold. These calculations test parts of the argument and do not verify the asymptotic theorem.
