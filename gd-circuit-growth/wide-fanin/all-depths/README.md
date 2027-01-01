# How every hidden layer grows during gradient descent in a wide Gaussian network

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Matrix approximation theorem](../projection/paper.pdf) · [Numerical checks](verification/check.py) · [Recorded output](verification/check.txt)

Does training the hidden layers improve prediction when the initial features already admit a nearly optimal linear readout? For a deep tanh network trained on independent fair input bits, every hidden layer makes a measurable contribution. The gains and the sizes of those contributions follow a sequence of powers that depends on the layer.

## What the network learns

Let the label be any signed Boolean function of $X$, write $u=\mathbb E[Xf(X)]$ and $\mu=\lVert u\rVert$, and let $M=m/d$ be the ratio of hidden width to input dimension. Every entry has independent Gaussian fan-in initialization. Full-batch gradient descent on squared loss trains all entries at one fixed step size on a single reused sample. There are no biases or output multipliers.

Theorem 1 proves convergence in test mean square to the best linear prediction $u^\top X$ from any diverging elapsed time through $M^2$. At elapsed time $sM^2$ for fixed $0<s\le 1$, the test mean squared error is

$$
1-\mu^2+\frac{\alpha_1\mu^2}{M\sqrt{1+4\alpha_1\mu^2s}}+o_{\mathbb P}(1/M).
$$

Here $\alpha_1$ is the residual variance divided by the squared slope when regressing tanh on a standard normal. Some iterate through this horizon achieves vanishing squared error exactly when the Boolean rule agrees with a signed input bit on all but a vanishing fraction of the cube. Sign accuracy can be much better. For example, majority of a growing odd number of inputs has vanishing sign error but limiting mean squared error $1-2/\pi$.

## Why all the layers matter

Suppose $\mu$ is bounded away from zero. Train through elapsed time $M^2$ and replace just one hidden matrix by its value halfway through training. Keep the other hidden matrices as trained and choose the best new readout, even allowing knowledge of the full population. Theorem 2 gives these orders of magnitude.

| Hidden layer | Operator norm of matrix at the end | Lower bound on increase in test mean squared error |
|---|---|---|
| 1 | $M^{1/2}$ | $\Omega(M^{-1})$ |
| 2 | $M^{1/4}$ | $\Omega(M^{-3/2})$ |
| 3 | $M^{1/8}$ | $\Omega(M^{-7/4})$ |
| 4 | $M^{1/16}$ | $\Omega(M^{-15/8})$ |
| $i$ | $M^{2^{-i}}$ | $\Omega(M^{-2+2^{1-i}})$ |

The matrices change by a comparable amount over any fixed final fraction of training, even though every individual row moves by a vanishing amount. Layers above the first also show this effect at earlier times. The paper computes the [leading constants](source/sharp.tex) and growth of the feature correlations with the signal. The [proof](source/induct.tex) separates the successive costs of transmitting the same signal through more layers.

## Scope

The depth is any fixed number of hidden layers at least two. All have width $m=\lceil d^{1+\beta}\rceil$ with sufficiently small fixed $\beta>0$. The sample size is polynomial with $n\ge d^{1+\epsilon}$ and the step size is $\eta=d^{-\gamma}$ for fixed $\epsilon,\gamma>0$. The allowable width exponent depends on these constants, the depth and the activation. The model can have polynomially more parameters than examples. Other smooth bounded odd strictly increasing activations with bounded derivatives work too.

Elapsed time is the number of updates times $\eta$. Higher-degree feature learning on longer training windows remains open in this analysis. The [two-layer paper](../two-layers/) also compares training with a layer frozen from initialization. The [three-layer paper](../continued-growth/) gives finer dynamics on an earlier time scale.

## Reproduction

Run `bash build.sh` to compile the paper. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy to reproduce the checks. These test the gradient, Hessian, layer balance identities and successive excess cost derivatives at four depths. They also compute the tanh coefficients in the growth law. The script checks identities in the [matrix flow](source/flow.tex). The proof that [transfers them to gradient descent](source/comparison.tex) uses the [companion paper](../projection/).
