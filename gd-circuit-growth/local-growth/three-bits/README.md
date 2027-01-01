# A single hidden unit learns three-bit parity by gradient descent

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Single-neuron theorem](../single-neuron/) · [Numerical checks](verification/check.py) · [Output](verification/check.txt)

Train a network with one fully connected tanh hidden layer to predict the product of three unknown bits among $d$ independent fair signs. Every hidden weight and every entry of the linear readout starts as an independent Gaussian with variance reciprocal to its fan-in. Full-batch gradient descent on squared loss trains all entries with a single fixed step size on one reused sample. There are no biases or output multipliers.

## A sharp time for learning parity

Take $m=\lceil d^{1+\beta}\rceil$ hidden units for any fixed $1/3<\beta<1/2$. Elapsed time is the number of updates times the step size. Theorem 1 identifies a threshold

$$
\tau_*=\frac{9}{16\kappa}\frac{d^2}{\log^2 m}.
$$

The constant $\kappa$ depends only on tanh and is given in equation (1) of the paper. At any fixed fraction below the threshold, even the best test mean squared error so far tends to one. At any fixed factor above it, the test error tends to zero. The result runs through elapsed time $d^2$.

**The learned feature matters.** Even the best possible fit using the network's affine linearization at initialization has test mean squared error tending to one.

## The mechanism

1. After an initial transient, each unit's readout is nearly proportional to the product of its three weights on the target bits. Those weights reinforce one another. The [independent equations for individual rows](source/profile.tex) identify the first unit to develop a substantial signal.
2. The [comparison with a network trained without that unit](source/delete.tex) shows how the other rows cancel most of its unwanted linear prediction while moving relatively little themselves.
3. The [selected row](source/winner.tex) grows approximately equal weights in magnitude on the three bits. With the linear terms compensated, only parity and noise remain. The [single-neuron analysis](../single-neuron/) proves convergence to zero loss in the resulting limiting dynamics.

## Scope and checks

The proof uses a deliberately large polynomial sample size $n\ge d^{400}$ and a deliberately small fixed rate $\eta\le d^{-100}$, with $n$ and $1/\eta$ at most polynomial. These powers buy accurate population dynamics. The result separates feature learning from the tangent model but leaves practical sample sizes open.

Run `bash build.sh` to build the PDF. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy to reproduce the checks. The script verifies finite algebra on a small cube and tests the time and growth equations numerically. It does not verify the asymptotic proof.
