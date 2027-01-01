# A matrix model for wide Gaussian networks trained by gradient descent

[Paper](paper.pdf) · [Precise comparison](source/paper.tex) · [Derivative proof](source/masks.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

A deep network on a Boolean cube has exponentially many test inputs. In the training regimes covered here, a matrix optimization problem describes what happens to both the predictions and the parameters. Its only target statistic is $u=\mathbb E[Xf(X)]$, the vector of correlations with the input bits.

Write $c_j$ and $\sigma_j^2$ for the linear regression slope and residual variance of the activation at the Gaussian input scale of layer $j$. Propagate the readout $a$ backwards by $b_H=a$ and $b_{j-1}=c_j W_j^\top b_j$. The matrix objective is

$$
\frac12\left(1-\|u\|^2+\|b_0-u\|^2+\sum_{j=1}^H\sigma_j^2\|b_j\|^2\right).
$$

Each quadratic penalty represents nonlinear variation contributed by one hidden layer at initialization. The coefficients of that variation keep changing during training. The matrix products make the objective nonconvex even though it depends on only the linear part of the labels.

**Theorem 1** compares population loss, gradients, Hessians, hidden features and predictions at reference states that respect rotations of the hidden spaces. It also controls empirical gradient changes near those states. [The proof for shared parameters](source/masks.tex) tracks products of centered activation derivatives at distinct layers by following two inputs through the Gaussian initialization.

**Corollary 2** transfers a sufficiently stable matrix trajectory to empirical full-batch training on a single sample. The sample size can be as low as $d^{1+\epsilon}$ for fixed $\epsilon>0$, with $d\le m\le d^{1+\delta}$ for sufficiently small $\delta>0$. Both the time horizon and accumulated error amplification must meet quantitative bounds. See [continued growth](../continued-growth/), [two hidden layers](../two-layers/) and [recovery from instability](../stability/) for proofs that verify those conditions.

## Reproduction

Run `bash build.sh` to rebuild the PDF. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy for the finite cube and Gaussian calculations. These check the frozen residual decomposition, the shared derivative expansion from each injection layer, its coefficient bounds and the cancellations at independent Gaussian pairs.
