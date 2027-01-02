# Successive feature learning from bits and weighted sums

[Paper](paper.pdf) · [Main result](source/main.tex) · [Training proof](source/training.tex) · [Exact recovery](source/recovery.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

The learner receives $d$ independent uniform signs. The target uses a fixed number of individual bits and a fixed number of normalized weighted sums. The sums can each depend on all the other bits. Their weight vectors are orthonormal with polynomially small largest entries, and their span is unknown. The result allows smooth functions and signs of fixed polynomials of these inputs.

**Theorem 1** gives a procedure to predict successive discoveries for ordinary gradient descent in a fully trained tanh hidden layer. It includes a test for whether the old neurons and a new one jointly converge to the next stable fit. After every completed fit, the [local optimization test](../unrestricted-directions/) decides whether a further constant drop in test error is possible on the indicated clock, regardless of the next competition's outcome.

**Theorem 2** verifies the tests for a sum of any fixed number of orthogonal dense tanh rules. Gradient descent recovers all the teachers and reaches vanishing test error against their sum. For $k\ge3$ fixed and odd, the width is slightly above $d^{k-1}$, the sample size is at least $d^{k+\epsilon}$ for fixed $\epsilon>0$ and the time in step-size units is of order $(d/\log d)^{k-1}$.

The same analysis gives a [recovery theorem for correlated rules](../correlated-rules/). The [Hermite arrival law](../hermite-discoveries/) explains why a lower-degree correction in the competition can change which rule wins. The fit and arrival tests in Theorem 1 are assumptions and need separate verification for general labels.

Run `bash build.sh` and `python3 verification/check.py` to reproduce the manuscript and finite Hermite calculations.
