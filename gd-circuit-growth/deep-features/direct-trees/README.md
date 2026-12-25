# What can a deep tanh network learn from one scalar label?

[Paper](paper.pdf) · [Main theorem](source/paper.tex) · [Initial changes](source/steps.tex) · [Gaussian response and memory](source/memory.tex) · [Neuron trajectories](source/controls.tex) · [Vanishing scores](source/atom.tex) · [Learning criterion](source/conclusion.tex)

**A fully connected network with a single scalar output has an exact criterion for learning to arbitrary accuracy in a dimension-independent number of steps.** Inputs are independent uniform signs. The network can have any fixed number of hidden tanh layers at least two. The result covers signed Boolean labels, even balanced ones, and arbitrary bounded real labels.

Begin with the best affine predictor of the label. Multiply any earlier scores, optionally multiply by the label, and take another best affine predictor. Expressions built this way are trees. The least attainable RMS error is the best approximation by polynomials in these scores, with expression size and coefficients bounded independently of dimension for each accuracy.

- After $T$ simultaneous updates, approximation by polynomials of height-$T$ trees bounds from below the error of any bounded linear readout on any layer.
- After $2T$ simultaneous updates at one common rate, fitting a readout on any hidden layer suffices to attain that approximation error. Every hidden layer can keep training at a smaller positive rate during final fitting of the network output.
- The input and interlayer weights use independent Gaussian fan-in initialization. The network averages the final neurons and has no output bias. Ordinary gradient descent on squared loss reuses one sample of size linear in dimension at fixed accuracy and confidence. There is no upper bound on the width.

The [two-output version](../fan-in-trees/) collects ordinary and label-weighted moments separately. Here the difference of two consecutive residuals supplies an extra score. This score can vanish on a large set, such as the half cube where two bits disagree. A [lemma on affine statistics](source/atom.tex) shows how the remaining examples still suffice for the moment calculation. A [second argument](source/controls.tex) studies the entire history of a neuron to show that the network can actually combine the two signals.

The paper uses the Gaussian limit and finite-network comparison from [the companion paper](../fan-in-trees/). The number of steps and other constants can depend badly on accuracy. The theorem does not classify the case of a growing number of updates.

Run `bash build.sh` with pdfLaTeX. The [finite checks](verification/check.py) require Python 3 and NumPy and cover projections on 4,860 five-bit examples, partition refinement on all three-bit Boolean functions, noise derivatives and the first-layer update. [Recorded output](verification/check.txt). The paper has no Lean formalization.
