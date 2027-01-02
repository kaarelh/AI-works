# Competing discovery times at a singular zero

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Exact checks](verification/check.py) · [Local growth guide](../)

The second feature can come from a neuron that almost won before, or from the large population of other neurons. At the boundary `ρ = 0` of [the higher-degree timing regimes](../singular-reuse/), both mechanisms can contribute on the same time scale.

For ordinary full-batch tanh gradient descent the waiting time, normalized by the second clock, converges to the minimum of a deterministic time and a random time from the marked first competition. Theorem 1 gives an explicit survival probability using a tangent gradient flow. In one example at degrees three and seven the limiting distribution has an atom and a continuous part. A change of one residual factor gives a deterministic limit at the same degrees.

The proof uses the first fit, coefficient cancellations and training assumptions of [the two-degree comparison](../changing-degrees/), a unique nondegenerate first maximum and nonsingular spherical Hessians at all nonzero critical values of the second polynomial. The finite-support data model uses more examples than parameters. The theorem concerns a second constant loss reduction and makes no claim about the eventual fit of the arriving neuron.

Run `bash build.sh` to rebuild and `python3 verification/check.py` for the [recorded checks](verification/check.txt). The checks cover algebraic identities in the examples. The probability and training arguments are in the paper.
