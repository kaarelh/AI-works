# Which high-degree correlations can a wide tanh network learn?

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

Theorem 1 gives an if-and-only-if criterion for the first constant improvement over predicting zero on a specified training clock. The label can be any signed Boolean function of $d$ independent fair bits, provided all its correlations with odd parities of fewer than $k$ bits vanish. Here $k\ge3$ is fixed and odd. Even coefficients are unrestricted because the network predictions are odd.

## The tensor criterion

For a unit vector $\theta$, test the label against the $k$th power of the weighted sum of the input bits. Define

$$
\lambda_d=\frac1{k!}\max_{\|\theta\|_2=1}
                  \left|\mathbb E\,Y(\theta^\top X)^k\right|.
$$

This is the spectral norm of the degree-$k$ Fourier tensor with the normalization of equation (2). A constant improvement in squared prediction error by elapsed time $O((d/\log d)^{k-1})$ is possible exactly when $\lambda_d$ stays bounded away from zero.

If $\lambda_d\to\lambda>0$, the transition time is

$$
t_*=\frac1{2k(k-1)\kappa\lambda^2}
                        \left(\frac{d}{2\log m}\right)^{k-1},
$$

where $\kappa$ is an explicit activation constant. The theorem separates fixed factors below and above the transition. One neuron's displacement points in a direction asymptotically maximizing the criterion. No fit in the initial linearization achieves a constant improvement.

* **Parity of $k$ large disjoint majorities** passes even though every individual degree-$k$ correlation tends to zero.
* **Majority of many disjoint $k$-bit parities** fails in this window even though the total squared Fourier mass on level $k$ tends to $2/\pi$.

## Network and proof

One fully connected hidden layer has $m=\lceil d^{k-2+\beta}\rceil$ tanh units for $2/3<\beta<1$, followed by a linear readout. All parameters start as independent Gaussian weights with variance reciprocal to fan-in. Full-batch gradient descent trains all entries at one rate on squared loss, reusing a single sample. The assumptions $n\ge d^{600k}$ and $\eta\le d^{-200k}$ with $n,1/\eta$ polynomial are conservative. Neither a sharp sample size nor a characterization of eventual strong learning is claimed.

The proof draws on the [parity analysis](../parity/) and the [cubic criterion at smaller widths](../cubic-direction/). It introduces a [common correction on all lower odd levels](source/field.tex) and a [way to track the selected neuron's motion](source/paths.tex) even when its direction can involve every input coordinate. The latter argument uses the fact that only a bounded number of singular directions of the tensor can cause rapid expansion of nearby paths.

Run `bash build.sh` for the PDF and `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy for the numerical checks. These finite checks do not verify the asymptotic proof.
