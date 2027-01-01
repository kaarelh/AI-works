# Learning at equal width by changing two hidden matrices

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Integer calculation](verification/check.py) · [Output](verification/check.txt)

A fully connected network sees independent fair bits $X$ and a signed Boolean label $f(X)$. Both tanh layers have the same width. Every weight, including the readout, starts as an independent Gaussian of variance reciprocal to fan-in. There are no biases. Full-batch gradient descent trains every entry at a single constant rate on one sample with squared loss.

## What is learned?

**Theorem 1** characterizes vanishing test mean squared error in the training window. It occurs precisely when the target agrees with a signed input bit on all but a vanishing fraction of the cube. The bit and its sign can change with dimension.

More generally, let $u=\mathbb E[X f(X)]$. No iterate beats the squared error of the best linear predictor by a constant. **Theorem 9** proves that for every sequence of Boolean rules the final predictor approaches $u^\top X$ in test RMS. Theorem 1 gives a shorter proof for $\lVert u\rVert\ge 2/3$.

- Majority on a growing odd number of bits has vanishing classification error and squared error tending to $1-2/\pi$.
- Three-bit parity has squared error at least $1-o(1)$ throughout training.

For targets with linear signal bounded away from zero, **Theorems 2 and 9** show that both hidden matrices develop label-dependent changes of order one in operator norm, even as the Euclidean change of each individual row vanishes. These changes are visible in the hidden features. Linearizing the network in its weights at initialization misses an order-one contribution to prediction.

At diverging elapsed time $\tau$ in the training window, [the quantitative result](source/rates.tex) gives the leading excess test squared error as $\sigma_1 \lVert u\rVert/(2c_1\sqrt{\tau})$ up to an additive error of smaller order than $1/\sqrt{\tau}$. Here $c_1$ and $\sigma_1$ are the regression slope and residual standard deviation of tanh on a standard normal. When the linear signal stays bounded away from zero, the first and second matrix changes grow in operator norm as $\tau^{1/4}$ and $\tau^{1/8}$, respectively.

The [effective dynamics](source/flow.tex) form a nonlinear matrix factorization. The first matrix introduces a multiple of $u^\top X$ into the features. Changes in the next matrix affect how the network uses this direction. The two nonlinearities contribute separate noise penalties.

## Width and time

The two hidden layers have equal widths $m=\lceil d^b\rceil$ with any fixed $0<b<1$. The shorter argument takes $b\le 1/100$. [Theorem 18](source/wide.tex) extends all the conclusions to $b<1$ by using the randomness of the initial input matrix to compare the cube with Gaussian inputs. It allows $n\ge d^{1+\epsilon}$ samples for any fixed $\epsilon>0$. For example, taking $\epsilon=b/2$ at the sample threshold gives polynomially more weights than examples.

For any fixed $\gamma>0$ the step size is $\eta=d^{-\gamma}$. For some fixed $\delta>0$ the prediction result holds uniformly from any diverging elapsed time $t\eta$ through $d^\delta$. The exponent can depend on $b$, $\epsilon$, $\gamma$ and the activation. Theorem 9 allows any smooth bounded odd strictly increasing activation with bounded derivatives, including tanh and arctan. Widths comparable to or exceeding the input dimension and longer training may change the criterion.

The shorter argument for tanh stops after $(\log d)^{1/30}/\eta$ updates rounded down. The full argument uses the [initial spectrum of the second matrix](source/escape.tex) to show that the flow beats the zero predictor even at weak fixed signals. An [analytic dependence argument](source/small.tex) controls the time to do so for shrinking signals. A [logarithmic bound on cumulative negative curvature](source/long.tex) then allows the empirical gradient descent trajectory to follow the flow for polynomial elapsed time.

## Reproduction

Run `bash build.sh` to rebuild the PDF. Run `python3 verification/check.py` using the Python standard library to reproduce the integer enclosures of the Gaussian constants used in the shorter descent proof for tanh. This calculation checks the numerical inequality in that proof. It does not simulate training or certify the other estimates.
