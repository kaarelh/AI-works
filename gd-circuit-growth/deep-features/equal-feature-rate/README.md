# How successive features form when every weight learns at the same rate

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Example](source/example.tex) · [Gaussian observations](source/observations.tex) · [Row moments](source/moments.tex) · [Feedback](source/feedback.tex) · [Hidden distinctions](source/projection.tex) · [Movement](source/location.tex) · [Output layer](source/top.tex) · [Training and test error](source/transfer.tex)

Each feature step of gradient descent can use all the distinctions the network has made so far. Within each group of examples measure the correlation of the label with every input coordinate. Evaluate the resulting linear scores on all the examples. Split each group according to those scores. The procedure predicts which distinctions a new step will make, and the remaining conditional variance predicts the test error after fitting a readout.

**During feature learning the readout trains at exactly the same rate as every hidden weight and bias.** The proof includes its feedback into later steps. Every one of these steps strictly decreases empirical and population squared loss. All layers encode the successive groups. In the later fitting phase the readout trains faster than the hidden parameters.

## Example

Take several unknown blocks of bits. Usually the answer is parity over all the bits. Occasionally a specified vote margin occurs in a block. Stop at the first such vote, taking its sign times the preceding products. The exceptions have vanishing probability. They give the network information about one new block at each step.

With $T$ blocks of increasing size and zero-one labels, $T$ common-rate steps and a readout fit suffice for arbitrarily small test error. After $T-1$ such steps and any prescribed polynomial fit, test MSE is still at least $1/4-o(1)$.

## Scope

Any fixed number of hidden layers of equal width from two upwards works, and the number of feature steps is fixed. The network is fully connected with leaky ReLUs. Initial weights are independent centered Gaussians, with a small first input matrix, standard Gaussian biases and fan-in scaling of later hidden layers. The output is averaged over channels. One sample is reused. The admissible common feature rate can shrink polynomially in the number of groups and the inverse mean label. It is independent of the score gap. The width, sample size and fitting time can be polynomial when inverse gaps and group counts are polynomial.

As in [Successive feature learning in fully connected networks](../simultaneous-refinement/), labels are in $[0,1]$ and the unweighted input means in each group must give scores constant on each current group. That companion paper allows a larger hidden rate with a slowly changing readout, and treats a reduced-output variant without the condition on unweighted means. Neither result establishes long-time fitting at an unchanged rate.

Run `bash build.sh` to reproduce the PDF. The [NumPy checks](verification/check.py) compute partitions and exact risks on two tasks by counting inputs with each vector of sums. They also check all gradients including the readout against finite differences, test the leading Gaussian moment in one step and verify a matrix rank in the feedback argument. [Recorded output](verification/check.txt). There is no Lean formalization.
