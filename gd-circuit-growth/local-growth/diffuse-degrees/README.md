# Learning several hidden tanh rules at any fixed odd degree

[Paper](paper.pdf) · [Gaussian recovery](source/gaussian.tex) · [Transfer to bits](source/capture.tex) · [Mixture comparison](source/mixture.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

Suppose the target is a sum of several tanh neurons, each using a sufficiently spread-out direction on a fixed block of signs. Fix an odd $k\ge3$ and allow each pair of blocks to share up to $k-3$ bits. With width slightly above $d^{k-1}$, **ordinary gradient descent recovers the teachers one neuron at a time**. The rule count and support sizes are fixed in the limit, with unknown positions among the $d$ input coordinates. Training uses one fixed training set of at least $d^{k+\epsilon}$ examples.

A rule's leading time is inversely proportional to the square of the maximum of its degree-$k$ polynomial on the unit sphere. The paper also gives the fluctuations and resulting order law for ties. The rule times have the same limiting fluctuations as in independent competitions, even with the indicated overlap.

The argument applies the [general recursion](../successive-degrees/). It also works on disjoint blocks under an isolated test for each rule. For a different overlap regime see the [shared-input cubic result](../shared-order/).

Run `bash build.sh` and `python3 verification/check.py`. The checks include rational tests of the energy inequality and numerical illustrations of monotonicity of the Hermite ratios. The monotonicity proof in the paper is analytic.
