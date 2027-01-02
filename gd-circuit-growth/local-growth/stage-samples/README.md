# How many examples determine the local fit of a wide neural network?

[Paper](paper.pdf) · [Theorems](source/model.tex) · [Uniform comparison](source/upper.tex) · [Fitting the examples](source/interpolate.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

The [optimization after a discovery](../stage-optimum/) asks how much a trained tanh network could improve by moving its hidden weights a little and choosing new readouts. If you carry out this optimization on the training set, when is a low error informative about test error?

For the cubic case, let $d$ be input dimension and $m$ width. Allow movement at most $m^{-1/6}$ per hidden row. The sample threshold is **$d m^{2/3}$ up to logarithms**. For example, at width of order $d^{2.01}$ the sample exponent is $2.34$. The parameter-count exponent is $3.01$.

- Above the threshold by a power, the raw empirical squared error agrees with the test squared error uniformly over fits with bounded loss, even if training used the same data to choose the starting state.
- Below a sufficiently small constant times the threshold, even prescribing every readout to be $1/\sqrt m$ allows vanishing training error on arbitrary bounded iid labels starting from the Gaussian bank. A five-bit parity is an example where the best local test error stays near one.

The lower construction weights each labeled training input by a polynomial of the neuron’s initial preactivation. The average first-order response to another training example is governed by a power of their normalized inner product. Two groups of neurons can also cancel each other’s original random contributions on the examples. A third group sets the lower Fourier levels before the adjustment.

## Scope

For fixed odd $k\ge3$, take independent uniform signs as inputs, Gaussian fan-in initialization, and width between $d^{k-2+\delta}$ and $d^{k-\delta}$ for some fixed $\delta>0$. At radius $r=m^{-1/(2k)}$, the sample scale is $dmr^2$. The upper bound extends to the states with already learned neurons described in the [theorem](source/model.tex). The paper also gives the threshold for a different [readout scale](../stage-readouts/).

The interpolation result is an existence statement for each target law. Whether ordinary gradient descent reaches misleading fits is a separate question. The [trajectory comparison](../next-gain/) uses more examples than the sampling theorem for local optimization.

## Reproduction

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with Python 3.10 or later. The checks cover polynomial, kernel and exponent identities. The asymptotic statements are mathematical arguments.
