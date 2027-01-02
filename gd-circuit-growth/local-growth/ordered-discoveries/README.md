# Identical residuals, arbitrary discovery orders in gradient descent

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Checks](verification/check.py) · [Local growth guide](../)

One real target for every desired order of discovery, with a common residual function after the first fitted neuron. The targets differ only in which first feature is present. At large width, gradient descent learns the remaining features in the corresponding order with probability tending to one. Each problem has the same limiting residual and the same gain from the best local adjustment of the network, even allowing the recorded neuron to move and its readout to change.

Theorems 1 and 2 cover fixed real targets and a Boolean version preserving any specified finite number of low Walsh levels. A corollary gives arbitrarily many small gains in succession before a large one, even when the local optimum already offers a large gain. The claim concerns the **number** of discoveries. The elapsed time between them is small relative to the wait for the first.

The student uses one tanh hidden layer, independent Gaussian fan-in initialization and simultaneous updates on a fixed training set by full-batch gradient descent on squared loss. The example uses a fixed number of relevant bits for each finite menu of orders. The coupling is fixed before taking width large.

The proof combines the [crossing law](../memory-law/), the target perturbation and training comparison in [random-branch](../random-branch/) and the [trained-state local optimum](../stage-optimum/). See [cascade](../cascade/) for the distinct example with vanishing couplings and no residual correction at the end.

Run `bash build.sh` to rebuild. Run `python3 verification/check.py` for exact checks of the five-bit identities and a three-feature menu. [Recorded output](verification/check.txt). These are finite checks accompanying the mathematical proof.
