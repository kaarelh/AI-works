# One gradient step learns a tree of votes

[Paper](paper.pdf) · [Theorems and model](source/paper.tex) · [Initial label signal](source/initial.tex) · [Votes from Gaussian matrices](source/vote.tex) · [Training](source/update.tex) · [Error criterion](source/error.tex) · [Linearized lower bound](source/tangent.tex) · [Replacing one layer](source/reset.tex)

**One ordinary gradient step on squared loss can learn an entire tree of logarithmic depth.** On disjoint triples of independent uniform signs, apply arbitrary unknown odd Boolean gates, including parity. Feed their answers into a tree of majorities with any unknown negations on the edges. Each voter uses the same fixed odd number of children. The learner knows how the inputs are grouped and sees only the root labels.

Use tanh at every layer including the output. Each site has independent Gaussian weights and sends a vector of activations to its parent. All entries take one simultaneous step at rate $1/m$, with $m$ the width just below the root. At sufficiently large polynomial widths and sample size, with high probability the prediction is within $\exp(-c\sqrt m)$ of the target on **every input**. Each site also recovers its bit up to sign, decoded by its initial backward vector. The conclusion persists through $\exp(c\sqrt m)$ steps. With hard tanh the prediction is exact after step one and stationary thereafter.

## What makes the votes work?

The gradient writes each bottom bit in the signs of a vector obtained by backpropagating through the initial matrices. When a matrix acts on the signs of its own transpose applied to a direction, the contributions along that direction add as absolute values. The other components average out to smaller noise. Each site can thus vote on the bits from its children, successively through all the layers.

Hidden activations change by order one throughout the tree. The weight changes that matter are in the second matrices at the bottom. Those changes would suffice even if the upper matrices were held fixed. **Reinitializing a single upper layer after the step** raises expected MSE to at least $1-o(1)$ even on a realizable tree of signed majorities. If the replaced layer is a growing number of levels below the root, the new prediction tends to zero in test RMS.

The total Euclidean parameter movement can vanish while every polynomially bounded move in the initial linearization leaves test MSE at least $1-o(1)$.

## When an upper gate is different

Allow any odd upper gates with nonzero singleton correlations. The same training predicts the circuit obtained by replacing every upper gate by majority with the signs of those correlations. Start at the root and at each visited site retain a random set of children using the squared Fourier coefficients of majority as probabilities. The probability of encountering a gate that is not a signed majority is comparable to the test sign error, with constants depending only on the fan-in. Thus avoiding these gates with probability tending to one is necessary and sufficient for vanishing error.

## Scale and checks

Widths grow geometrically towards the leaves. Each bottom triple has an extra wide bank of random features. One option uses Gaussian fan-in variance throughout and one fixed gain $m^{-1/6}$ after that bank. The other uses no gain and a smaller initial variance on one set of matrices. The polynomial exponents and width ratios in the proof can be large.

Run `bash build.sh` with pdfLaTeX. Run `python3 verification/check.py` with Python 3 and NumPy for the [finite checks](verification/check.py) and compare with [recorded output](verification/check.txt). They cover both local kernels, exhaustive odd gate lists, the error recursion, finite network gradients and a two-level vote using ideal child signs. They do not simulate the full training guarantee at its width thresholds. There is no Lean formalization.
