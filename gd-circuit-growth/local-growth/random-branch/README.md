# A weaker feature can win half the time in a Gaussian tanh network

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Checks](verification/check.py) · [Local growth guide](../)

A wide network fits one rule, then chooses between two others. One of those gives a large gain, the other an arbitrarily small one by comparison. The limiting probabilities are half each, even though the first two residual cubics each have a unique global maximizing direction. The initial runner-up supplies the second feature. A small fluctuation in its direction determines which rule it learns.

Theorem 1 gives a deterministic odd Boolean target on a fixed number of bits. There are also versions with fifteen relevant bits and bounded real labels or noisy signs. The network has one tanh hidden layer and independent Gaussian fan-in initialization. All parameters train at one small step size by full-batch gradient descent on squared loss, using the same sample throughout. Theorem 2 gives the joint law of the first three discoveries. A perturbation of the real target can tune the limiting probability of either order.

After the first discovery, a constant improvement is possible by changing each remaining hidden row by at most the inverse sixth root of width and optimizing its readout. The result rules out any target-independent positive fraction of this gain for the **next** fitted feature. Each fixed target still has a strictly positive smaller gain. The stronger feature is fitted by the third discovery.

The proof uses the [simple-zero law](../delayed-law/) and the training comparisons in [relay](../relay/) and [cascade](../cascade/). It constructs a target whose new cubic vanishes at the old direction and shows that the two paths away from that zero lead to different fits.

Rebuild with `bash build.sh`. Run `python3 verification/check.py` for exact arithmetic on the five-bit statistics and the polynomial resultant in Section 2. [Recorded output](verification/check.txt). These checks cover finite identities. The asymptotics and dynamical estimates are mathematical arguments.
