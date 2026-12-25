# Successive feature learning in fully connected networks

[Paper](paper.pdf) · [Training rule](source/model.tex) · [Boolean example](source/examples.tex) · [Backpropagation](source/reference.tex) · [Last layer](source/top.tex) · [Intermediate layers](source/internal.tex) · [First layer](source/separation.tex) · [Finite sample](source/sample.tex) · [Test error](source/fit.tex)

How many intermediate computations can gradient descent discover using a fixed number of layers? For any fixed number of feature updates, there is a test for what this network will learn. It depends on the input distribution and the label.

1. Start with one group containing all the examples.
2. In each group measure the correlation of the label with each input coordinate.
3. Evaluate every resulting linear score on every example. Split each group by the list of answers.
4. Repeat once per gradient step. Predict the average label in each of the final groups.

**After fitting its readout, the network attains the mean squared error of that prediction to arbitrary accuracy.** All hidden layers encode the successive groups. They train together at the same fixed normalized rate on squared loss. Each layer feeds only the next. Every step uses the same examples.

## Why successive updates matter

Take several unknown blocks of bits. Usually the label asks for parity over all the bits. But if any block has a vote decided by one, stop at the first such vote and multiply its sign by the product on earlier blocks. The exceptions occupy a vanishing fraction of the cube. They make the first block's sum visible. Knowing that sum reveals a correlation with the next block, and so on.

With $T$ blocks of increasing size, $T$ feature steps suffice for arbitrarily small test MSE. With $T-1$ steps, even the fitted readout has MSE near the constant predictor's $1/4$. The [construction with separate feature steps for successive layers](../carried-input/) gives a related result with successive layers performing the computation.

## Scope

The proof assumes a fixed number of feature updates, polynomially many groups and inverse-polynomial gaps between different lists that split a group. Any fixed number of hidden layers from two upward works. The layers have the same width and use leaky ReLUs. All parameters start as independent Gaussians. The first matrix starts small. Standard Gaussian biases and fan-in scaling apply in the later layers. The readout moves slowly during feature learning, then takes the larger rate during the fit. Width and sample size can be arbitrarily large above polynomial thresholds.

At ordinary output averaging the unweighted mean input in each group must give a score constant on each current group, as happens under appropriate symmetries. Reducing the initial output scale removes this condition. Labels lie in $[0,1]$ with mean at least inverse polynomial. The result does not justify one rate throughout a long run.

Run `bash build.sh` to rebuild. The [NumPy checks](verification/check.py) enumerate two Boolean tasks, verify the exact partitions, risks and unweighted means, and test the simultaneous gradients of a two-hidden-layer network and a four-hidden-layer network against finite differences. [Recorded output](verification/check.txt). There is no Lean formalization.
