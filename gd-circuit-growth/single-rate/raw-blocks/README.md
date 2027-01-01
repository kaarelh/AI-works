# A Fourier cutoff for learning from hidden block counts

[Paper](paper.pdf) · [Theorem and rank test](source/paper.tex) · [Random scores](source/scores.tex) · [Powers of the sign covariance](source/powers.tex) · [Upper bound](source/decoder.tex) · [Converse](source/necessity.tex) · [Initial linearization](source/taylor.tex)

The label depends on how many positive signs occur in each of $r$ hidden blocks of independent fair bits. The learner sees the input and final label. It receives no information about the blocks, the orientations of the individual bits or the rule on the counts. The blocks have a common size $n$, fixed or growing, and $r$ is fixed.

For balanced Boolean targets meeting the [rank test](source/paper.tex), the paper gives an **exact Fourier criterion for learning by a given polynomial deadline**. The test checks that all block directions appear in the first gradient at comparable strengths. It holds automatically for one block and for products of balanced rules on separate blocks, provided the first condition below holds.

1. Some product of boundedly many bits must have at least inverse-polynomial correlation with the label.
2. Draw a set of bits with probability equal to the squared Fourier coefficient of the label at that set. For $T$ updates, the size of the set must be small compared with $(T/\sqrt d)^{2/(r+1)}$ in the sense that the ratio tends to zero in probability.

Both conditions together are necessary and sufficient for test mean squared error tending to zero. For the question of whether **some** polynomial deadline suffices in this class, only the first condition matters. The paper also treats bounded, centered real targets with second moments bounded away from zero.

## Two small changes to parity

Suppose $r$ and $n$ are odd, $d=rn$ and $n$ grows. Pure parity fails the first condition. Consider two ways to add a small signal.

| Modification | Exponent required for $T=\lfloor d^\tau\rfloor$ |
| --- | --- |
| Reverse the parity label at the two central counts of the whole input | $\tau>3/2$ |
| Make this reversal separately on each block before multiplying the answers | $\tau>1+r/2$ |

Both modified labels agree with pure parity on a fraction tending to one. The initial linearization still fails at every polynomial deadline for both modifications.

## Mechanism and scope

The first gradient step produces random scores that threshold the block counts. Their signs have a covariance given by an arcsine. High powers in its series act like discrete Gaussian smoothing on the count lattice, all the way down to single count spacing. The proof inverts this smoothing on the lattice. For the lower bound it uses high finite differences to limit the speed at which the network learns fine changes of count.

The learner is the fully connected tanh network of [What a deep network learns at a bottleneck](../raw-bottleneck/paper.pdf). It uses Gaussian fan-in initialization and a single physical learning rate on all layers for ordinary squared loss. One hidden layer is much narrower than the others. The [training rule](source/paper.tex) specifies the normalization and polynomial sample and width thresholds, whose powers can be much larger than the required number of updates.

Run `bash build.sh` to rebuild the PDF. With NumPy, run `python3 verification/check.py` to reproduce the [finite checks](verification/check.txt) of the rank formula, sign expansion, Gaussian integration and lattice inversion. There is no Lean formalization.
