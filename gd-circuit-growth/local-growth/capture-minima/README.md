# Why a fitted neuron discards independent Gaussian noise

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Checks](verification/check.py) · [Local growth guide](../)

In the population fitting problem for an arriving neuron, an independent Gaussian models its remaining weights on irrelevant bits. Every strict local minimum has zero weights on this Gaussian. At a stationary point on the relevant bits, a positive definite Hessian on those bits automatically gives a positive definite Hessian including the noise directions. Both facts follow from trading a small amount of Gaussian variance for a change to one input bit across all the fitted neurons.

For almost every assignment of real label means on sufficiently many fixed bits, strict local minima have positive definite Hessians under the derivative conditions in Theorem 2. This simplifies the capture test in the [generic discovery law](../generic-degrees/) and [training comparison](../successive-degrees/). It suffices that a finite cluster point of the joint fitting trajectory be a strict local minimum.

For one neuron, at the cubic or fifth-degree scale and sufficiently many bits, a bounded trajectory that achieves strict gain converges generically either to a stable fit or to a strict saddle. The prescribed entrance trajectory depends on the target. Whether it avoids all strict saddles remains open here.

Run `bash build.sh` to rebuild and `python3 verification/check.py` for exact finite checks of the basis masks and the rational-function identity. [Recorded output](verification/check.txt). The proofs are mathematical arguments.
