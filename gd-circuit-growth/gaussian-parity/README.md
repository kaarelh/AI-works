# Sparse parity defeats wide Gaussian-initialized ReLU gradient descent

[Paper](paper.pdf) · [Proof](source/paper.tex)

Take any specified set of $k$ bits among $d\ge 2k$ independent uniform bits. Give the network a constant input so a width-$k+1$ ReLU teacher can compute their parity. Train both layers of a much wider network by full-batch gradient descent on squared loss with independent standard Gaussian parameters and the neural tangent scaling.

For every fixed tolerance $e>0$ and sufficiently large $k$, the probability of a correct **sign** stays within $e$ of one half for $n\le 2^{c_e k}$ examples, at every sufficiently large finite width. This holds at each predetermined training time and at convergence. Probability averages over initialization, training and test. Interpolation succeeds with high probability.

The first step applies to any prediction score affine in the training labels. Choose a random target by taking one coordinate from each of $k$ disjoint pairs. With high probability over inputs, the labels on any small subset of the training and test rows are independent. A theorem on bounded independence then controls every halfspace of the training labels, even conditional on the test label. Permutation symmetry transfers this to each fixed target. The second step controls the score error and the probability of a near tie through the entire nonlinear training run.

The theorem leaves open other parameterizations, losses, feature learning outside the linear regime and label-dependent stopping. See the [structured Gaussian construction](../gaussian-initialization/) for a positive result under different assumptions. The paper has a conventional proof. Run `bash build.sh` to regenerate the PDF.
