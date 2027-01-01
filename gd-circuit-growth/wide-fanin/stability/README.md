# Learning above the initial stability threshold in a wide tanh network

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [Companion reduction](../projection/) · [Checks](verification/check.txt)

The step size makes the initial linear approximation unstable. In fact training that approximation on the same sample sends its **test mean squared error to infinity**. The nonlinear network initially behaves much like the unstable approximation. Its test error rises from order one to order $m/d$, where $m$ is the width and $d$ the input dimension. Then the hidden matrices change enough to stabilize training.

## Which rules does it learn?

For every signed Boolean rule $f$ on independent fair bits $X$, the predictions approach $p^\top X$ in mean square, where $p=\mathbb E[Xf(X)]$. The best test mean squared error through the deadline is $1-\|p\|^2+o(1)$. **Vanishing test error is equivalent to agreement with a signed input bit on all but a vanishing fraction of inputs.** Majority on a growing odd number of bits illustrates the distinction between regression and classification. Its limiting squared error is $1-2/\pi$, but its predicted sign is correct with probability tending to one.

Two hidden matrices keep adapting after the predictions have become close to linear. Over the final half of training, each moves by order one in operator norm if $\|p\|$ stays bounded below. Their changes act on the features actually used by the network. If $p=0$, the late movements vanish.

[What does this cost in test error?](source/extra.tex) For a linear signal bounded below and sufficiently small fixed constants, reversing the final half of training in either of the two matrices raises test error by order $d/m$, even if one chooses the best possible new readout. The initial instability also has a cost. Training just below threshold instead lowers test error by order $d/m$ at matched elapsed time. The leading prediction agrees in the two runs, so these effects only appear in the next term of the test error.

## Regime and mechanism

All three hidden layers use tanh and have the same width $m=\lceil d^{1+b}\rceil$ for a sufficiently small fixed $b>0$. All parameters start as independent centered Gaussians of variance reciprocal to fan-in, including the unscaled linear readout. There are no biases. Full-batch gradient descent trains all entries at one constant rate on one sample of at least $d^{1+\epsilon}$ examples for fixed $\epsilon>0$.

The rate is a small fixed factor above the initial stability threshold, of order $d/m$. The deadline is of order $(m/d)^2$ updates. These are asymptotic statements in a specified window. The paper does not classify still longer training, much larger widths or much larger steps.

The [initial instability](source/pulse.tex) is governed by a single growing direction. Other directions are also unstable at initialization. To first order their curvature after the excursion lands exactly on the stability threshold. The proof computes the second-order term and shows that they all stabilize. The [late updates](source/late.tex) then reduce a penalty from nonlinear variation in the hidden layers while maintaining the linear fit.

## Reproduction

Run `bash build.sh` with pdfLaTeX to rebuild the paper. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy to reproduce [the recorded checks](verification/check.txt).

[Appendix A](source/constants.tex) uses [an integer-arithmetic calculation](verification/constants.py) to certify two strict inequalities for Gaussian tanh moments. The remaining checks compare the coefficients of the stability expansion to a finite matrix recurrence and test the late velocity formula by finite differences. These checks are separate from the mathematical proof. There is no Lean formalization.
