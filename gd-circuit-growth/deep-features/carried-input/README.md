# How a deep network remembers the inputs it will need later

[Paper](paper.pdf) · [Boolean task](source/paper.tex) · [Training rule](source/model.tex) · [General criterion](source/criterion.tex) · [Population calculation](source/recursion.tex) · [Separation](source/separation.tex) · [Covariance proof](source/induction.tex) · [Decoding](source/approximation.tex) · [Finite training](source/transfer.tex) · [Test error](source/conclusion.tex)

Suppose one layer learns the sum of some unknown bits. The next layer needs to find a different group of bits using the sum it just received. How does it still know anything about the other inputs?

**Inside each group of examples that agree on the learned sums, the small differences in hidden vectors preserve the inner products of the centered input bits, up to scaling and small errors.** The next gradient uses these differences to measure new correlations within the groups. The same description holds again after the next layer learns.

## A task where every feature update matters

Split the input into a fixed number $H$ of hidden groups of data and control bits, with unknown permutations and negations. Usually the label asks for the parity of the data bits. When all the controls of a group are positive, it asks for a shifted majority there multiplied by the product on earlier groups. The exceptions are rare.

With $H$ feature updates, a fully connected network learns the data and control sums one group per layer. A readout fit then gives arbitrarily small inverse-polynomial test MSE. Omitting **any** of the feature updates leaves MSE at least $1/4-o(1)$, the variance of the zero-one label up to a vanishing error.

The [general theorem](source/criterion.tex) uses successive symmetries of the input space and conditional correlations. There are no input shortcuts or auxiliary labels. All hidden layers have the same width. All weights start as independent centered Gaussians. The network uses leaky ReLUs with a fixed offset, small layer gains and a large step on one layer at a time. Each step trains all parameters on one reused sample. At fixed depth width, sample size and time can be polynomial, with large exponents that grow with depth.

The task has a shallow representation. The result says that each step matters under this training rule. The [hidden votes paper](../hidden-votes/) gives an exponential shallow representation lower bound on different tasks. The [simultaneous training theorem](../simultaneous-refinement/) allows many successive computations in just two hidden layers.

Run `bash build.sh` to rebuild. The [NumPy checks](verification/check.py) verify the moment and spacing computations, enumerate the Fourier support of a small example, and test the matrix identity and feature step. [Recorded results](verification/check.txt). The proofs have no Lean formalization.
