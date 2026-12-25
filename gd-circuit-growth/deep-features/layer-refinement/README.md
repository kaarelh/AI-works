# What each hidden layer learns from conditional correlations

[Paper](paper.pdf) · [Examples](source/examples.tex) · [Network](source/model.tex) · [Geometry](source/geometry.tex) · [Backward signals](source/backward.tex) · [Feature updates](source/ideal.tex) · [Sample comparison](source/transfer.tex) · [Readout](source/fit.tex)

This result gives an error formula for a dense network that can read the input at each hidden layer. It uses an arbitrary distribution on a finite set, bounded input vectors and labels in $[-1,1]$. Label noise is allowed.

Begin with the whole support. In each current group, take the average of the label times the input vector, weighted by the group's probability. Evaluate each of these linear scores at **every input**. Split each group according to the resulting list. Repeat once per learned layer.

**The remaining test MSE is the average conditional variance within the final groups**, to arbitrary accuracy after the readout fit. At fixed depth the width, sample size and fitting time can be polynomial in the input dimension, number of groups, inverse separation in each split, inverse accuracy and inverse failure probability.

## Why the splits occur

Earlier layers give each group a different representation. Backpropagation sends different random signals through the untrained layers for those representations. The gradient in the new layer's input weights therefore stores all of the conditional correlations at once. An argument uniform over activation patterns handles reuse of the same matrices.

One example reveals a sum of bits at each layer, with nearly all the variance left until the last step. Another hides nonlinear switches behind these sums. It uses pairwise input products or an additional layer of squared Gaussian projections. In that example a single hidden layer on the raw inputs needs exponential output variation for a fixed MSE gain.

The leaky ReLU layers expand in width as powers of a common base. Their direct input connections start small. Each selected layer takes one large step, and all parameters continue to train on the final squared loss. The [equal-width analysis](../simultaneous-refinement/) studies simultaneous updates in a chain without input shortcuts.

Run `bash build.sh` to rebuild the PDF. The [finite checks](verification/check.py) test each split of a small hierarchy, the projection onto bit pairs, the kernel of squared projections and the layer gradients. [Recorded output](verification/check.txt). They require NumPy. The proofs have no Lean formalization.
