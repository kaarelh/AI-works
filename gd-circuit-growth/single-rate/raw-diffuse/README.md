# A bounded-junta criterion for learning Boolean functions with a deep network

[Paper](paper.pdf) · [Statements and junta criterion](source/paper.tex) · [Positive bounds for signed labels](source/positive.tex) · [Effective slopes](source/scores.tex) · [Angle derivatives](source/angle.tex) · [Coordinate sums](source/tail.tex) · [Lower bound](source/conclusion.tex) · [Nonnegative labels](source/nonnegative.tex)

**For any Boolean target encoded with labels zero and one, a single polynomial training deadline gives vanishing test mean squared error exactly when the target agrees on a fraction tending to one of all inputs with a function of a bounded number of bits.** These bits and the rule on them can change with the dimension. A function depending on at most $K$ bits is called a $K$-junta.

The same conclusion holds for every signed Boolean target whose mean stays bounded away from zero in absolute value. It also holds for a class of balanced signed targets whose weighted Fourier derivatives have large stable rank, including majority of a polynomial number of disjoint pair parities. The [second theorem](source/paper.tex) gives that rank condition.

## Two training goals

The inputs are independent fair signs. The paper also gives an equivalent formulation in terms of ordinary Fourier degree, and a different criterion when one can choose the polynomial depending on the desired error.

| Training goal | Necessary and sufficient condition |
| --- | --- |
| One polynomial deadline gives vanishing test mean squared error | The squared Fourier mass above some fixed degree tends to zero |
| A separate polynomial deadline for each fixed error tolerance | For each positive tolerance, the squared Fourier mass above some fixed degree eventually falls below that tolerance |

These Fourier criteria apply to every target with values in $[0,1]$. The positive directions also hold for arbitrary signed Boolean labels.

For example, a majority on a growing odd number of bits with labels zero and one can be learned to every fixed tolerance, but no fixed polynomial deadline gives vanishing error. With signed labels, the same majority achieves vanishing error at every update exponent above one half by [Sharp training times for Boolean gates on hidden majorities](../raw-gates/paper.pdf).

## Why the mean matters

The first gradient step creates random sign features. A large constant term can absorb the leading change in slope without changing the sign. The remaining slopes have their energy spread over many directions. Two independent draws of these slopes overlap very little, limiting the high Fourier degrees in the kernel governing later updates.

For labels zero and one, even the positive bound requires an additional argument. The first gradient receives direct label signal only from positive examples. We recover the needed low-degree moments by exploiting a nonlinearity in the profile of the initial kernel.

The learner is the fully connected tanh network of [What a deep network learns at a bottleneck](../raw-bottleneck/paper.pdf). It uses Gaussian fan-in initialization, a single physical learning rate on all layers and ordinary squared loss on one sample. The [training rule](source/paper.tex) specifies the output normalization and polynomial resource thresholds. One hidden layer is much narrower than the others. The sample and width exponents can be large.

Run `bash build.sh` to rebuild the PDF. With NumPy, run `python3 verification/check.py` to reproduce the [finite checks](verification/check.txt) of the effective slopes, masked polynomial inverse, independent-copy contraction, mixed differences, junta identity and missing scalar recovery. There is no Lean formalization.
