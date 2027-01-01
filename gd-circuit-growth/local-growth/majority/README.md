# How gradient descent finds a three-bit majority gate

[Paper](paper.pdf) · [Theorem and transition time](source/paper.tex) · [Proof of the transition](source/exit.tex) · [Numerical checks](verification/check.py)

A fully connected tanh network with one hidden layer learns majority on three unknown bits. The best linear prediction has test mean squared error $1/4$. Even the best possible fit using the initial network and all its first parameter derivatives has error at least $1/4-o(1)$ with high probability. **Training the actual network drives that error to zero.**

## Which three-bit rules does it learn?

The inputs are independent fair signs. Every weight starts as an independent centered Gaussian with variance reciprocal to its fan-in. There are no biases or output multipliers. Full-batch gradient descent trains all entries with a single constant step size, using squared loss on one reused sample.

Take width $m=\lceil d^{2-\epsilon}\rceil$ for a sufficiently small fixed $\epsilon>0$. Elapsed time means the number of steps times the step size. The theorem allows a large polynomial number of examples and a small inverse polynomial step.

| Target | Limiting test mean squared error at elapsed time $c m/\log d$ |
|---|---|
| A signed input bit | $0$ for fixed $c>0$ |
| Majority on three signed bits | $1/4$ below the transition and $0$ above it |
| Three-bit parity | $1$ for every fixed $c>0$ |

The transition occurs at $c\approx 1.70884/(4-2\epsilon)$. The theorem leaves the value at the transition open. These three rows exhaust the odd rules on at most three bits, up to signs and coordinate choices. An odd predictor always has positive error on a nonodd rule from this finite class.

## Where the cubic term comes from

Majority of three is the sum of a linear function and half a parity with the opposite sign. The linear part first amplifies a common direction across many neurons. The largest projection onto that direction eventually grows fast enough for its cubic correlation with the target to affect its own growth. A single neuron pulls ahead of all the others. The rest of the network compensates for its linear output while it fits the parity component.

The [single-neuron analysis](../single-neuron/paper.pdf) proves convergence of the limiting dynamics in the last stage. [Three-bit parity](../three-bits/paper.pdf) illustrates a related mechanism on a longer training window. The theorem here concerns discovery of one small gate. For a different width range see [successive discoveries](../successive/) and [growing votes](../clean-vote/). The high sample requirement also leaves open whether it offers a sample advantage over fitting cubic polynomials.

## Reproduction

Run `bash build.sh` to rebuild the PDF with pdfLaTeX. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy to reproduce the [checks](verification/check.txt). They cover finite-cube identities, the transition constant and a numerical example of the final reduced flow. They do not verify the asymptotic proof. There is no Lean formalization.
