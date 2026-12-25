# Learning juntas with fixed rates in a dense network

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Growing-time comparison](source/comparison.tex) · [Cell structure and noise](source/updates.tex) · [Fitting](source/fit.tex)

Which Boolean rules on a bounded number of unknown bits can a dense tanh network learn as training time grows? Start with the mean bit vector and the mean bit vector times label. Split the inputs by their projections on those directions. Recompute both vectors within each cell and split by all the new projections. Repeat until the partition stops changing.

**The best test MSE is the label variance left within the final cells**, up to a vanishing error. The result covers a slowly growing training horizon. Let $B$ be the smallest of the input dimension, the width and the sample-to-dimension ratio. The network trains for a small constant times $\log\log B$ updates, reusing one sample. The three quantities can diverge at any relative speeds.

The network uses two hidden layers, independent Gaussian fan-in weights, Gaussian biases, a scalar output and squared loss. A fixed number of simultaneous updates with a common normalized rate acquires the features. The readout keeps this rate while both hidden layers switch to a smaller positive constant. Neither rate needs to depend on dimension or accuracy. The resulting test MSE is within an inverse power of $\log B$ of the optimum. The lower bound covers every prescribed schedule of bounded normalized rates through the stated horizon. For [rules with a growing number of inputs](source/obstruction.tex), each step uncovers at most one round of the same partition refinement. This limitation survives inverse-polynomial perturbations of the training labels.

The proof uses the fixed-step feature analysis in [the scalar-label paper](../direct-trees/) and [the Gaussian fan-in paper](../fan-in-trees/). The new estimates track the errors across a growing number of updates. The horizon is very short compared to polynomial training time, and constants can depend badly on the number of relevant bits.

Rebuild with `bash build.sh` and run `python3 verification/check.py` with NumPy for [finite checks](verification/check.py) of the partition, gradients and Gaussian substitution. See the [recorded output](verification/check.txt). The proofs have no Lean formalization.
