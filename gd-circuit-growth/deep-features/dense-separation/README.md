# An exponential depth separation learned by dense gradient descent

[Paper](paper.pdf) · [Task and theorem](source/paper.tex) · [Why one layer fails](source/limits.tex) · [What gradient descent discovers](source/score.tex) · [Finite networks](source/transfer.tex)

Each of $k$ unknown groups of four bits contains a switch. Two bits decide which of two other bits to read, and with what sign. A final pair just supplies its product. The label is usually the product of the $k$ switches. On a vanishing fraction of inputs a different rule supplies a weak learning signal.

**Two dense hidden layers learn to arbitrary accuracy with polynomial resources. One hidden layer needs exponential total output variation to improve even a little on predicting zero.** For activations such as tanh this implies an exponential lower bound on the sum of absolute readout weights, regardless of incoming weights. The lower bound is for squared error on the numerical labels. It allows unlimited data.

The switches and the final pair are all degree-two functions. A correlation score from any polynomially bounded dot-product kernel, even after polynomially Lipschitz postprocessing, misses an essential distinction. The first hidden layer changes the geometry by a matrix of label correlations. The second layer learns how to combine those features. The resulting score weighs the switches and the pair slightly differently, enough to determine the label.

The first activation is squared tanh, the second is a shifted ReLU. All parameters start as independent Gaussians and train with one common optimizer rate at each step. This uses fixed layer-dependent scalings, small initial hidden weights and two large initial steps. The width, sample and time exponents are large. The [leaky-ReLU result](../leaky-separation/) uses the same activation and Gaussian fan-in initialization in both layers with a different schedule.

Run `bash build.sh` to rebuild. The [checks](verification/check.py) use NumPy and SciPy to test the switch algebra, conditional product, loss derivative and the gap in the leading score, evaluated by binomial sums. [Recorded results](verification/check.txt). The proofs have no Lean formalization.
