# What can gradient descent learn by finding a single local rule?

[Paper](paper.pdf) · [Source](source/paper.tex) · [Finite checks](verification/check.py) · [Recorded output](verification/check.txt)

A wide tanh network has fitted the lower odd degrees of a Boolean target. Which targets allow a further constant gain in test squared error? In the first nonlinear training window, these three tests give **the same answer**.

1. **Local optimization.** Starting from the Gaussian initialization, can any choice of weights beat the lower-degree prediction by a constant if every hidden row moves at most $m^{-1/(2k)}$ and the readout is free? Here $k$ is the next odd degree and $m$ the width. This test can use the entire truth table.
2. **One rule.** Is there a unit vector $v$ such that $(v^\top X)^k$ has constant absolute correlation with the residual, measured by the expectation of their product?
3. **Training.** Does ordinary full-batch gradient descent achieve a constant improvement in time $O((d/\log m)^{k-1})$? It uses a single training sample, updates every weight at the same rate and has no movement constraint.

The best residual correlation available locally with a readout of norm one even determines the leading time of the transition. In the first test one can restrict the readout to a common multiple of the initial Gaussian vector. At every asymptotically smaller radius even a free readout cannot give a constant improvement.

For parity of $k$ bits the [last section](source/parity.tex) gives an especially simple tradeoff. If each hidden row can move through distance $r\le d^{-\nu}$ for fixed $\nu>0$, the best achievable mean squared error is within constant factors of $1/(1+mr^{2k})$. At the critical radius there is room for a constant gain, but vanishing error requires a diverging multiple of that radius.

## Where the equivalence holds

The inputs are $d$ independent uniform signs. The network has one tanh layer without biases. For any fixed odd $k\ge3$, take $c d^{k-1}\le m\le d^{k-\delta}$, $n\ge d^{k+\epsilon}$ examples, and a sufficiently small inverse-polynomial step. The comparison with training also covers $d^{k-2+\delta}\le m$ below that range when the degree-$(k-2)$ part of the conditional label mean has second norm at most $C m/d^{k-1}$. The first two tests agree over the whole range without this extra hypothesis.

The proof compares the [training theorem](../wider/) to a calculation near initialization that uses a [bound on readout length](../local-tensors/). In one construction many neurons move a little in coordinated directions. In training a single neuron moves a long way. The equivalence concerns the first gain in squared error. It leaves open which functions gradient descent learns completely over many such stages.

Run `bash build.sh` to rebuild the paper and `python3 verification/check.py` for exact checks of the kernel eigenvalues, the power correlation identity and the interpolation coefficients.
