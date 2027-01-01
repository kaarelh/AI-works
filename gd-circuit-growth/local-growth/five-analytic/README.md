# Learning a smooth vote on five hidden bits by gradient descent

[Paper](paper.pdf) · [Source](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

Suppose the conditional mean of a binary label is `c tanh(h S)`, where `S` is the sum of five unknown signed input bits. **One row of a wide tanh network learns the five weights and the readout**, up to simultaneous sign change. Theorem 2 proves this for every sufficiently large fixed `h` and sufficiently small fixed `c>0` depending on `h`. The error against the conditional mean vanishes. A separate [computer-assisted argument](../five-signs/) covers `h = log 2` at every readout scale up to one.

**Theorem 8 allows misspecified labels.** In a fixed dimension-independent neighborhood of such a vote, measured in root mean square after removing the best linear function, gradient descent reaches the best possible squared error of any tanh neuron plus any linear predictor, up to a vanishing term. The comparison permits arbitrary weights on every bit, of any magnitude. This also gives recovery for nearby unequal weights. The result applies whenever the corresponding one-neuron convergence condition holds, including both parameter ranges above.

The inputs are independent uniform signs. The network has one hidden layer, no biases and Gaussian fan-in initialization. All entries use the same step size on a single reused sample. The width is slightly above the square of the input dimension, and the sample size can be slightly above its cube. The result uses a specific early stopping time shortly after the first neuron undergoes a fixed displacement.

The proof combines the [first-feature theorem](../first-feature/) with a convergence argument for one neuron with an optimal linear correction. A Gaussian input represents all the initially unrelated coordinates. The third-order interactions select the five useful bits, and the fifth-order interaction determines the scale of the weights. A global identifiability argument in Section 6 rules out highly accurate alternative fits far from the teacher, even when the network parameters are unbounded.

Run `./build.sh` to rebuild with pdfLaTeX. Run `python3 verification/check.py` with NumPy for numerical illustrations of the identities. The proofs in this paper are analytic.
