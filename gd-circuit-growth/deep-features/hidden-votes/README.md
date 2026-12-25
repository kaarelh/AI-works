# Learning a hidden circuit from rare exceptions to parity

[Paper](paper.pdf) · [Network](source/model.tex) · [How a tie reveals parity](source/ties.tex) · [Which correlations matter](source/circuit.tex) · [Kernel](source/kernel.tex) · [Training](source/training.tex) · [Shallow lower bound](source/lower.tex)

A hidden circuit applies small Boolean gates to disjoint groups of independent fair bits. Usually it returns the parity of all the answers. The grouping, signs and gates are unknown. Can a network discover enough of this circuit to predict that parity?

**A vanishing fraction of exceptions makes a qualitative difference.** A fully connected network with leaky ReLUs learns the rule to any prescribed inverse-polynomial test MSE. Width, sample size and training time can all be polynomial. For one family, any network with a single hidden layer of leaky ReLUs with polynomially bounded weights needs exponential width for even a fixed improvement over predicting the average label.

## The task

For a concrete example, each gate is a switch. Two controls choose which of two payload bits to return, and with what sign. Each stage has two banks of these switches. A selector chooses one bank for a tie test. Unless the chosen bank ties, multiply together the answers in **both** banks and continue. At a tie, return the product from earlier stages.

For any fixed number $T$ of stages, the learner succeeds with $T$ feature updates followed by a readout fit. With only $T-1$ updates its fitted MSE is near $1/4$, the variance of the label. The exceptional examples themselves contribute very little to this variance.

## Why a tie helps

If flipping one raw bit can change a given vote, distance to the set of ties can reveal the vote margin. Half the absolute margin is the number of votes one must flip to achieve a tie. The parity of that number gives the product, up to a known sign.

A [theorem on the tie indicator](source/ties.tex) shows that its Fourier terms summed by degree, through a bounded number of degrees, determine that distance. For arbitrary balanced gates of bounded size the votes can typically be flipped at the required cost, with exponentially small failure probability. Earlier stages of the learning theorem require homogeneous gates, such as switches. The last stage allows a larger class.

The [simultaneous training theorem](../simultaneous-refinement/) explains how to look for new correlations within the groups of examples already distinguished by a network. The first layer here supplies random features, so these correlations can include nonlinear functions of the original inputs. The higher hidden layers learn together. The proof uses a small second matrix at initialization, a slower readout during feature learning and a slower hidden rate during fitting. All steps use the same final squared loss on one sample.

Run `bash build.sh` to rebuild. The [finite checks](verification/check.py) use NumPy to check the tie coefficients, all inputs of a four-switch bank and the partitions in a two-stage example. [Recorded results](verification/check.txt). The proofs have no Lean formalization.
