# Recovery of tanh mixtures with arbitrary weak positive correlations

[Paper (PDF)](paper.pdf) · [Main theorem](source/paper.tex) · [Critical points](source/cone.tex) · [Selection](source/selection.tex) · [Transfer to training](source/transfer.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

On independent input bits, let the target be a sum of any fixed number of tanh functions of dense unit linear forms. Their pairwise inner products are $\rho H_{ij}$ with arbitrary fixed positive $H_{ij}$ for distinct indices. For every sufficiently small fixed $\rho>0$, ordinary gradient descent **recovers all the teachers**, including their input weights and readouts. This holds with ties in their strengths or conflicting preferences for which rule comes next.

The learner has one fully trained tanh hidden layer and Gaussian fan-in initialization. For each fixed odd $k\ge3$, the width is slightly above $d^{k-1}$, and every update uses the same $n\ge d^{k+\epsilon}$ independent examples. Discovery takes order $(d/\log d)^{k-1}$ time in step-size units. All teachers arrive at the same leading time. Their arrivals are distinct on a finer scale. A population competition predicts which initial row learns which rule. After each completed fit another constant gain is possible for training and for a local optimizer until recovery is complete.

For [consistent preferences](../correlated-rules/) there is a simple order law. With [inconsistent preferences](../random-order/) some orders can have small but positive probability. A [general argument](../general-discoveries/) treats other targets under tests on residual polynomials and the fitting flow.

Run `bash build.sh` and `python3 verification/check.py`. The finite calculation checks the eigenvalues of the angular derivative at orthogonal-limit critical points. It does not certify a numerical range for $\rho$.
