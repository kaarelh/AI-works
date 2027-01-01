# A sharp learning time for a fully connected network with three tanh layers

[Paper](paper.pdf) · [Main theorem](source/paper.tex) · [Linear product](source/product.tex) · [Comparison argument](source/tracking.tex) · [Stability after fitting](source/finish.tex)

**About $3.03\sqrt d$ updates are needed before this network can learn any Boolean function to vanishing test mean squared error.** The fastest class consists exactly of labels agreeing with a signed bit on all but a vanishing fraction of uniform inputs. Before any fixed smaller multiple of $\sqrt d$, even the best target has MSE $1+o(1)$. The constant comes from the escape time of a linear matrix product and three one-dimensional Gaussian integrals. Its decimal value is numerical.

Take three hidden layers of equal width $m$, with tanh and no biases. Every weight is initialized as an independent centered Gaussian with variance equal to the reciprocal fan-in, including the readout vector $a$. The predictor is

$$
F(x)=\frac{1}{\sqrt m}a^\top\tanh(V\tanh(W\tanh(Bx))).
$$

Every update uses learning rate one in the displayed entries, on the sample average of half the squared loss. The same sample is used throughout. The multiplier outside the dot product and the choice of trainable coordinates matter. A constant input can be included using a sign symmetry.

## How the depth helps

Freezing $W$, $V$ or $a$ prevents nonvanishing progress through **every** fixed multiple of $\sqrt d$ steps. Training the initial linearization also gives test MSE approaching one over that interval.

The input matrix $B$ moves little. The next two matrices and readout grow together. By the time the prediction is close to the target bit, their operator or Euclidean norms are of order $d^{1/6}$ apiece. The three factors turn a signal of size $1/\sqrt d$ into one of constant size.

## Limits and reproduction

The theorem concerns the first transition, with no claim to classify longer polynomial runs. It controls the predicted values. A score close to zero can still have informative signs. The result holds above independent polynomial sample and width thresholds with a very conservative sufficient exponent.

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with NumPy. The [finite checks](verification/check.txt) compute the time constant by two truncations of the limiting matrix equation and verify its conserved quantities and the physical gradient update. The proof has no Lean verification.
