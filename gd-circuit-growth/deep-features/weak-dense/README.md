# When every hidden layer must learn

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Scalar dynamics](source/scalar.tex) · [Class distinctions](source/separate.tex) · [Finite-network proof](source/finite.tex) · [Fixed rates](source/fixed.tex) · [Freezing one matrix](source/freeze.tex)

A dense network receives a zero-one label on independent fair bits. The rule depends on a bounded number of unknown bits. The network uses logistic activations, Gaussian weights, zero initial biases and a single scalar loss. In the first layer the initial input weights have variance $1/d$. Between hidden layers the physical weights have standard deviation $1/m$ at width $m$. Every layer trains simultaneously by gradient descent on squared loss.

**For any target with positive mean, the network learns a path back from the label.** The last hidden layer acquires its first working connection on the first update. The next layer down does so on the second. Once the path reaches the input, the gradient refines a scalar score one round at a time. The top neurons develop linearly independent features on its classes. For any fixed depth of at least two hidden layers, holding any hidden weight matrix at initialization leaves test MSE at least the label variance up to a vanishing error, even with the other parameters trained.

The test starts with one class. In every class, form the vector of average bits and the vector of average label times bit. Split the old classes by the projections onto all these vectors and repeat. The learner fits the mean on each final class. Thus vanishing MSE is equivalent to the final classes separating the labels.

**Scope.** The theorem uses a fixed number of initial steps with generic small rates on two biases, then polynomially many steps. The exact characterization uses decreasing second-stage rates with total time growing as a power of log dimension. When the classes separate the labels, fixed second-stage rates also achieve inverse-polynomial test error for a polynomial deadline. Sample size and width may be any values at least $d^{10}$. The proof gives no useful complexity bound as the number of relevant bits grows. The argument transmits a single evolving score through the layers, with no general lower bound against other shallower networks.

Rebuild with `bash build.sh`. The [finite checks](verification/check.py) use Python 3 and NumPy to test all three-bit truth tables, a chain of six bits, gradient scaling and the first backward coefficient. [Recorded output](verification/check.txt). The proofs have no Lean formalization.
