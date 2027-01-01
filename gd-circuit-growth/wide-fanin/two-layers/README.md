# What gradient descent learns in two layers wider than the input

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Matrix approximation theorem](../projection/paper.pdf) · [Numerical checks](verification/check.py) · [Recorded output](verification/check.txt)

Consider an ordinary tanh network with two equally wide hidden layers and a linear readout. All entries, including the readout, are independent Gaussians with variance reciprocal to fan-in. There are no biases or output multipliers. Full-batch gradient descent trains all layers with a single constant step size and squared loss on a fixed sample.

## What it learns

For independent fair input bits $X$ and any signed Boolean rule $f$, let $u=\mathbb E[Xf(X)]$. Theorem 1 proves convergence in test mean square to the best linear prediction $u^\top X$ throughout the specified late training window. Vanishing squared error is equivalent to agreement with a signed input bit on all but a vanishing fraction of the cube.

- Three-bit parity has test squared error at least $1-o(1)$ throughout.
- Majority of any growing odd number of bits has vanishing sign error and limiting squared error $1-2/\pi$.

## Why both hidden layers matter

Write $M=m/d$ for the ratio of hidden width to input dimension, and $\mu=\lVert u\rVert$. At elapsed time $sM^2$ for fixed $0<s\le 1$, the squared test error is

$$
1-\mu^2 + \frac{\alpha\mu^2}{M\sqrt{1+4\alpha\mu^2 s}} + o_{\mathbb P}(1/M).
$$

Here $\alpha$ is the residual variance divided by the squared slope in the linear regression of tanh on a standard normal. The [matrix flow](source/flow.tex) identifies the correction. Linear coefficients fit quickly, then the two hidden layers reduce the cost of fitting them.

For $\mu$ bounded away from zero, the first and second matrices develop label-dependent changes of orders $M^{1/2}$ and $M^{1/4}$ in operator norm. Each individual row changes by a vanishing amount. Both hidden layers matter at order $1/M$ in squared error.

- Theorem 2 shows that resetting either matrix to its initial value worsens this correction, even with a newly optimized readout.
- Theorem 3 analyzes [training with either matrix frozen](source/frozen.tex) from the outset. Both procedures also lose at this order.

An optimal readout on the initial random features alone can recover the leading linear prediction. The distinction between the learners is in the next term of the error.

## Scope

Both hidden widths are $m=\lceil d^{1+\beta}\rceil$ with a sufficiently small fixed $\beta>0$. Use any polynomial sample size $n\ge d^{1+\epsilon}$ and rate $\eta=d^{-\gamma}$ for fixed $\epsilon,\gamma>0$. The width exponent may depend on these constants and on the activation. The network may have polynomially more parameters than examples. The leading prediction result holds uniformly from any diverging elapsed time through $M^2$, with elapsed time defined as the number of updates times $\eta$. Larger widths and longer training remain outside the result. Other smooth bounded odd strictly increasing activations with bounded derivatives work too.

The [comparison argument](source/comparison.tex) uses the population and empirical theorems of the [companion paper](../projection/). This manuscript proves the required stability bound for each of the three training procedures.

## Reproduction

Run `bash build.sh` to build the paper. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy to reproduce the checks. The script tests derivative and balance identities, both minimizations and the limiting scalar equations. It does not simulate the full network or verify the asymptotic proof.
