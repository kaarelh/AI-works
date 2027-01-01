# How long does a wide tanh network follow a degree cutoff?

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Finite checks](verification/check.txt)

Train one fully connected tanh hidden layer and a linear readout from Gaussian fan-in initialization using full-batch squared-loss gradient descent. Inputs are independent fair bits and the responses can have any conditional law supported on $[-1,1]$.

For odd $k\ge3$ and fixed $0<\delta<1$, take $d^{k+\delta}\le m\le d^{k+2-\delta}$ hidden units and $n\ge md^\delta$ examples. For a sufficiently small common inverse-polynomial step, from any diverging elapsed time through

$$
\frac{\min(n/d,\ m^2/d^{k+1},\ d^{k+1})}{(\log d)^A}
$$

the test predictor converges in mean square to the odd Fourier projection through $k$. Here $A$ is a sufficiently large fixed constant and elapsed time is updates times step size. No earlier iterate achieves a nonvanishing improvement in test mean squared error over that projection. The time exponent is sharp for some widths by the [first feature](../first-feature/paper.pdf) and [parity](../sample-size/paper.pdf) results.

## Which direction moves first?

For $K=k+2$ with odd $k\ge1$, the [sharp timing theorem](source/boundary.tex) takes $d^{K-1}\lesssim m\le d^{K-\delta}$ and $n\gtrsim d^K$. Both lower endpoints allow constant factors. Form the polynomial

$$
Q(z)=\sum_{|I|=K}\widehat{Y}(I)\prod_{j\in I}z_j
$$

from the degree-$K$ Fourier coefficients of the conditional mean. If its largest absolute value on the unit sphere tends to a positive constant $\lambda$, the first hidden row to move $(\log d)^{1/2+1/(100K)}/\sqrt d$ does so at elapsed time asymptotic to

$$
\frac{1}{2K(K-1)\kappa\lambda^2}\left(\frac{d}{2\log m}\right)^{K-1},
$$

where $\kappa$ depends only on $K$ and the activation. Its displacement direction nearly maximizes $|Q|$. If the maximum tends to zero, no such movement occurs by any fixed multiple of the displayed time scale with $\lambda=1$.

The prediction still follows the degree cutoff at this crossing. This extends the timing and direction law to a broad width range. With $n\ge d^{K+\epsilon}$ and a nonvanishing maximum, the [first nonlinear feature theorem](../first-feature/) and its [width extension](../wider/) also give a subsequent constant improvement in test error.

## A voting example

For a majority of any odd number of disjoint $k$-bit parities, the sign of the predictor learns the clean function even with independent label flips of fixed rate below one half. Its raw mean squared error can remain positive. These votes are accessible to random features at this width. The theorem gives a long interval of stability under joint training.

[Earlier cutoff theorem](../higher-powers/paper.pdf) covers a different range of times, rates and trained linear heads. For the proof here see the [design estimates](source/design.tex), [fitted dynamics](source/reduced.tex), [initial transient](source/transient.tex) and [tracking argument](source/tracking.tex).

Run `bash build.sh` to rebuild the PDF and `python3 verification/check.py` to reproduce the exact finite majority and scaling checks. These checks illustrate parts of the proof. They do not certify the dynamical or asymptotic results.
