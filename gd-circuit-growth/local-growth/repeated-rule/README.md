# Why a growing neuron can point back toward a learned rule

[Paper](paper.pdf) · [Source](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

**The third growing neuron can point back toward the first rule, even though the third rule has yet to be learned.** For an open set of three-rule tanh mixtures, the first two neurons learn the same two rules with probability tending to one. At the next growth event both directions are possible, with different neurons winning for different initializations.

The examples have small fixed pairwise overlaps $\rho H_{ij}$ of mixed signs. Use a one-hidden-layer tanh network of width slightly above $d^{k-1}$ at any fixed odd $k\ge3$. Train both layers by ordinary squared-loss gradient descent from Gaussian fan-in initialization, with one learning rate and a single training set reused throughout.

- **Limiting law.** With probability tending to one, the first three growing neurons point toward rules 1, 2, 3 or 1, 2, 1. For each sufficiently small fixed $\rho>0$, the limiting probability of the latter order exists as $d$ grows. Section 8 shows that it is asymptotic to $C\rho^4$ as $\rho$ then decreases to zero, and gives the constant.
- **Mechanism.** The residual growth polynomial has a strict local maximum near the first fitted axis. Growth there is slow. It can win when initialization supplied three unusually close competitors for the first rule. The example at degree three has a small coefficient, about $4.83\cdot10^{-5}$.
- **What the return means.** A record measures the direction of a neuron's growing projection onto the teacher span. The returning neuron makes a positive test improvement. Both local optimization and continued training still admit a constant gain after the second fit. Eventual recovery after the return is open. On the ordinary 1, 2, 3 outcome training recovers all three rules.

For comparison see [recovery for fixed positive overlaps](../arbitrary-overlaps/), [the signed order law for vanishing overlaps](../signed-overlaps/) and [the crossover to independent times](../crossover-order/). This proof uses the [aggregate training comparison](../aggregate-directions/).

Run `./build.sh` with pdfLaTeX and `python3 verification/check.py` with standard Python. The finite checks evaluate the probability coefficient and angular extrema for the numerical illustration.
