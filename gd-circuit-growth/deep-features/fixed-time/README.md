# What every layer learns in a fixed short time

[Paper](paper.pdf) · [Theorem and setup](source/paper.tex) · [Limiting laws](source/limit.tex) · [Gaussian memory](source/memory.tex) · [Continuous training](source/trajectory.tex) · [Initial variation](source/initial.tex) · [Upper layers](source/support.tex) · [Time and tree recovery](source/time.tex) · [Finite training](source/transfer.tex) · [First-layer amplification](source/amplification.tex)

**One fixed positive training time suffices for all accuracies.** Take a fully connected tanh network with any fixed number of hidden layers at least two, equal widths, independent Gaussian fan-in initialization, one scalar output and no output bias. Use any bounded real label on uniform independent input signs. Run simultaneous gradient flow on empirical squared loss, or arbitrarily many equal steps on the same sample. Every parameter trains at the same normalized rate during this interval.

At every sufficiently short positive time, on **each hidden layer including the first**, the best attainable test RMS by bounded linear readouts is the best approximation error using polynomials in these scores.

1. Take the best affine predictor of the label.
2. Multiply any earlier scores, optionally multiply by the label and take another best affine predictor.
3. Repeat any fixed number of times.

Expression size, coefficients and readout norms can grow as accuracy improves. They remain bounded in dimension at fixed accuracy. In the limiting calculation the closed linear span of the averaged features on every layer is exactly the space of square-integrable functions of the scores. When the initial affine projection is nonzero, the layers from the second onward also span these functions jointly with arbitrary time dependence over the training interval.

The proof builds on the [fan-in Gaussian comparison](../fan-in-trees/), [scalar tree analysis](../direct-trees/) and [small-time paper](../short-time/). It controls feedback from each transposed Gaussian matrix uniformly over the number of steps. At large positive bias, the second variation of an input neuron's activation reveals the square of a strictly increasing function of time. This lets the network's feedback distinguish an early projection using the label from one using the change in prediction.

The appendix also proves that as time $\tau$ shrinks, polynomial readout amplification in $1/\tau$ suffices even on the first layer. For the target $x_1+x_1x_2+\cdots+x_{k-1}x_k$, the sharp exponent is $2k-1$ on every hidden layer.

One reused sample linear in dimension suffices for each accuracy and fixed compact interval of short positive times. The minimum width, sample multiplier, readout bound and required mesh fineness may depend badly on accuracy. For an output guarantee by continued training, keep the readout rate and reduce the hidden rates by a common strictly positive factor. Long-time fitting without this change remains open.

Run `bash build.sh` with pdfLaTeX. Run `python3 verification/check.py` with Python 3 and NumPy. The [finite checks](verification/check.py) cover the variance calculation, a centered example with an atom at zero, the chain example, both directions of the memory derivative recurrence a large-bias Gaussian quadrature test and polynomial product extraction. See [recorded output](verification/check.txt). These computations do not verify the limiting arguments. There is no Lean formalization.
