# How a wide tanh network learns a weighted vote

[Paper (PDF)](paper.pdf) · [TeX](source/paper.tex) · [Numerical checks](verification/check.py) · [Output](verification/check.txt)

Full-batch gradient descent learns a weighted majority on uniform bits to vanishing test mean squared error. The vote must contain a diffuse block carrying a fixed fraction of the variance. Every other weight must be sufficiently small relative to the standard deviation of that block, though it can stay fixed as dimension grows. An arbitrary vanishing fraction of labels may disagree with the vote.

The learner has one tanh hidden layer, independent Gaussian fan-in weights, and the same step size on all parameters. At width just above $d^2$, the first fit is linear and the first moving neuron follows the cubic correlations. For a vote with one persistent bit these two rules make mistakes on opposite sides of the true boundary. Later training corrects the boundary. Under quantitative assumptions Theorem 1 gives the leading constant in the $t^{-1/3}$ test error at late times measured from a fixed displacement.

The proof uses the [first nonlinear feature theorem](../first-feature/) and the [Gaussian majority flow](../large-majority/). The new local analysis in [Section 3](source/local.tex) treats a Gaussian input mixed with arbitrarily many independent signs. It applies even for large individual weights once the trajectory enters the stated region. The global argument gives no explicit allowable maximum weight.

Run `./build.sh` for the PDF and `python3 verification/check.py` to reproduce the numerical checks of the one-bit formulas and the integrated discrepancy near a moving threshold. The checks use the Python standard library. The proof is analytic. The numerical examples illustrate identities and do not certify that any particular nonzero weight satisfies the smallness condition.
