# A majority criterion for learning monotone rules at large width

[Paper](paper.pdf) · [Statements](source/paper.tex) · [Gradient signal](source/scores.tex) · [Random swaps](source/swaps.tex) · [Variation at a fixed count](source/slices.tex) · [Resolution across counts](source/across.tex)

Consider an odd monotone Boolean rule on a growing hidden subset of $n$ independent fair signs. Assume all those signs have equal influence. Oddness means reversing all the signs reverses the label. Influence is the probability that flipping one bit changes the answer.

**A single polynomial deadline gives vanishing test mean squared error exactly when the rule agrees with ordinary majority on a fraction tending to one of all inputs.** Equivalently, the total influence divided by $\sqrt n$ must tend to $\sqrt{2/\pi}$. If this condition holds then every deadline $T=\lfloor d^\tau\rfloor$ with $\tau>1/2$ suffices and smaller or equal exponents fail. Here $d$ is the ambient dimension.

Ordinary majority thus succeeds. In a regular tree of three-way majorities of depth $l$, the normalized total influence is $(\sqrt3/2)^l$. As depth grows, the network fails to reach vanishing mean squared error by any fixed polynomial deadline.

## Beyond monotonicity

For odd rules preserved by a transitive group of input permutations, the second theorem allows nonmonotone rules with nonvanishing correlation with the normalized sum. A polynomial deadline suffices exactly when the rule approaches a symmetric function of the number of positive signs. The paper gives an exact Fourier degree cutoff for each deadline.

The proof studies independently swapping the members of random disjoint pairs. These changes preserve the count. A bound on the high Fourier degrees seen by the network under such swaps limits what it can learn within each count level. The analysis across counts uses a Gaussian convolution whose resolution can reach single-count spacing.

## Network and resources

The learner is the fully connected tanh network of [What a deep network learns at a bottleneck](../raw-bottleneck/paper.pdf), trained on one sample with Gaussian fan-in initialization, ordinary squared loss and one physical learning rate for all layers. There are any fixed number of hidden layers from four up. One layer is much narrower than the others. The [training rule](source/paper.tex) gives the precise normalization and polynomial resource thresholds. Sample and width exponents may be much larger than those counting updates.

The proof develops methods from the [bounded-junta criterion](../raw-diffuse/paper.pdf) and the [hidden block-count cutoff](../raw-blocks/paper.pdf). Run `bash build.sh` to rebuild the PDF. With NumPy, run `python3 verification/check.py` to reproduce the [finite checks](verification/check.txt) of the slice spectrum, harmonic norms, random pairings, recursive majority and effective slopes. There is no Lean formalization.
