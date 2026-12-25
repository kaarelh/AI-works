# Small steps of gradient descent learn a Boolean tree in a plain tanh network

[Paper](paper.pdf) · [Main results](source/paper.tex) · [Local geometry](source/geometry.tex) · [Gradient](source/gradient.tex) · [Optimization](source/optimization.tex) · [Descent](source/descent.tex) · [Finite samples](source/finite.tex) · [Linearization](source/lower.tex)

Take majorities of triples of bits, then of triples of answers, until one bit remains. Allow unknown negations on every edge. The network knows the grouping. It gets one final label per example. It has ordinary tanh layers, a separate Gaussian matrix at every node, and a linear readout. There are no skip connections or biases.

**Small gradient steps recover every level while the population loss decreases at each step.** Training starts at the bottom and uses a larger rate on one layer at a time. The larger rate can be any fixed constant in $(0,0.1]$. Every other parameter still trains at a much smaller positive rate. All updates use the same squared loss.

Each hidden layer represents its intended bits up to signs of the channels, with small root mean squared error over channels at every input. The final prediction approximates the numerical label uniformly to any prescribed accuracy. The argument also allows arbitrary odd gates at the bottom, including parity, by adding a fixed number of tanh filters in depth. At polynomial widths the best linear fit to the initial predictor and its derivatives has test mean squared error at least $1-o(1)$.

The input distribution is uniform on independent signs. Samples and updates are polynomial in dimension and inverse accuracy, with large exponents. The fresh-batch guarantee is independent of width above a threshold. At polynomial width one can reuse one sample, and then the empirical loss also decreases at each step. The gains at initialization are small constants at fixed accuracy. The theorem leaves open comparable rates on all layers throughout training.

## Why the iteration keeps improving

Each hidden channel receives a weak signal from the final label. As its preactivations grow, the derivative of tanh gives progressively less weight to examples that the channel has already learned. The proof compares the accumulated gradients on the three ways to win a two-to-one majority. It shows that none can fall too far behind, even allowing for errors in both the inputs to the gate and the gradients arriving from higher layers.

## Verification

Run `bash build.sh` to rebuild the PDF. The [finite checks](verification/check.py) use Python 3 and NumPy. They verify gradients by finite differences and illustrate both the vote comparison and training on the whole nine-bit cube. The small network uses moderate gains and much shorter phases than the proof. The demo reports the number of sign errors and the minimum loss decrease. [Recorded output](verification/check.txt). These checks illustrate the mechanism. The proofs have no Lean formalization.
