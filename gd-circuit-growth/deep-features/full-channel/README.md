# How a Gaussian convolutional network learns every level of a Boolean tree

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [Learning the gates](source/signal.tex) · [Losing the signal](source/noise.tex) · [Symmetry lower bound](source/symmetry.tex)

Take $d=3^L$ independent fair signs and repeatedly take majorities of consecutive triples. Each level uses its own unknown pattern of input sign flips, shared across sites. The learner sees only the final labels. How many examples does gradient descent need to recover this circuit?

For a stride-three tanh network of depth $L$ with full channel mixing and independent fan-in Gaussian filters, the sample threshold is **$4^L=d^{\log_3 4}$ up to logarithmic factors**. The width is $\lceil L/\sqrt{\log(L+1)}\rceil$ channels. The theorem holds at both odd and even depths.

- Above threshold, one large gradient step learns all the hidden computations up to signs. A second step fits the output. The resulting predictor is uniformly accurate on every input with high probability. A fixed probability of independent label flips below one half changes the final output scale.
- Below threshold, test MSE against the clean labels stays at least $1-o(1)$ throughout polynomially many updates.
- The initial affine linearization has test MSE at least $1-o(1)$ even with arbitrary coefficients and unlimited data.

Each step trains **all** the hidden filters and the readout together at the same rate on the same sample. The initial step can produce a large output of the wrong sign. It saturates the hidden units, and the later rate lets the readout correct the sign and scale.

## Which gates are learned?

For a different odd Boolean gate $g_l$ at each level, write $b_l$ for the vector of its correlations with its $q$ child bits. With appropriate polynomial scalings the threshold is the product of $q/\|b_l\|^2$ over the levels, again up to logarithmic factors. Above threshold the network replaces each gate by the sign of its linear Fourier projection, assuming there are no ties. The readout projects the labels onto the resulting tree. Thus strong learning with clean labels requires agreement with those signs at every level.

Each slice of a hidden gradient is close to a rank-one matrix. The forward and backward vectors in this product come from multiplying random matrices at the other levels. The relative size and sign of the slices reveal $b_l$. Below threshold the noisy first update can be coupled to an update driven by independent Gaussian noise. Symmetries then prevent the resulting random feature space from aligning with the teacher.

## Scope and checks

The architecture supplies the tree topology, and each filter is shared across sites. The network uses a small input or output scale, a large first step and a particular width range. The short description of the teacher allows a direct enumeration algorithm with much lower sample requirements. The result concerns this gradient learner.

Run `bash build.sh` with pdfLaTeX. The [finite checks](verification/check.py) use Python 3 and NumPy to verify both rank-one matrix formulas, all nonlinear gradients and the projection symmetry on a two-level tree. They also check two-step training on the full nine-bit cube, using steeper scalings than the asymptotic majority example. [Recorded results](verification/check.txt). These checks supplement a mathematical proof. The theorem has no Lean formalization.
