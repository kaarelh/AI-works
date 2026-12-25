# Two gradient steps learn every level of a Boolean tree in a tanh convolutional network

[Paper](paper.pdf) · [Statements](source/paper.tex) · [Initial slopes](source/maps.tex) · [Population updates](source/population.tex) · [Finite network](source/training.tex) · [Intermediate signs](source/signs.tex) · [Fan-in extension](source/balance.tex) and [its proof](source/fan.tex) · [Parallel version](source/parallel.tex)

**A single gradient update can teach many successive layers.** Start with independent uniform signs. On each triple apply any unknown odd Boolean gate, including parity. Then take majorities of triples, allowing arbitrary unknown negations, until one bit remains. The learner gets that one bit per example and knows how the inputs are grouped.

Each site computes a bank of tanh features followed by a scalar tanh output. The bottom sites have separate filters. Higher layers use convolutional weight sharing with stride three. All trainable weights are independent centered Gaussians at initialization. There are no skip connections, local labels or separate learning rates for different layers.

## What the steps learn

1. The first step learns each bottom gate up to a sign determined by the initial random slopes along its path to the root. This decreases both training and test squared loss. The final predictor's test sign accuracy at this point is still $1/2+o(1)$.
2. In the untrained upper layers the three children of each gate now have matching correlations with their respective bits after correcting orientations. Sharing the filters across sites matters for this equality. The second step teaches all the upper layers to take equally weighted votes in the appropriate orientations. The network recovers every hidden bit up to a sign and gives the correct final bit on the entire cube.

The rates tend to zero in parameter coordinates. They are large enough to saturate individual blocks in one step. The result uses polynomial lower bounds on width and on the size of one reused sample, with no upper bound on either. The polynomial exponents are large.

## Initialization choices

- **Two updates** use a small initial readout scale at the bottom and a small fixed gain in the higher layers. For any fixed target confidence one can choose the gain and polynomial thresholds. A version with parallel copies trained jointly on one loss succeeds with probability tending to one for a fixed gain.
- **Fan-in initialization throughout** is possible with a wider bottom layer. Here training uses polynomially many steps at one small rate, then one larger step. The rate is shared by all parameters at every update. Every step decreases training and test squared loss. For bottom gates other than three-bit parity and its negative, the bottom gain can be one. Arbitrary odd gates work with a sufficiently large fixed bottom gain.

These results leave open whether comparable learning occurs with a common stable rate throughout, or when the network must discover the input grouping.

## Verification

Run `bash build.sh` for the PDF. Run `python verification/check.py` with NumPy for the [finite checks](verification/check.py) and compare the [recorded output](verification/check.txt). The checks test physical-coordinate gradients by finite differences, evaluate the pattern kernels by Gaussian quadrature, simulate the four-score dynamics for all 16 odd gates, and check second-step votes with mixed random slopes on all 512 combinations of nine bottom signs. They do not test the asymptotic width or sample thresholds. The proofs have no Lean formalization.
