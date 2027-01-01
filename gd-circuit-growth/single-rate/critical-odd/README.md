# Faster learning through a trainable hidden matrix on odd Boolean rules

[Paper](paper.pdf) · [Main results](source/paper.tex) · [Matrix problem](source/ideal.tex) · [Time bounds](source/dynamics.tex) · [Finite reference](source/reference.tex) · [Stability](source/transfer.tex) · [Feature amplification](source/feature.tex) · [Converse](source/necessity.tex)

A network with two hidden layers learns parity on three unknown bits among $d$ independent fair signs in order $d^2\log d$ gradient updates. Its initial linearization at the same rate still has test mean squared error near one.

The first activation is tanh, the second is GELU, and there are no biases. Every entry starts as an independent centered Gaussian with variance equal to reciprocal fan-in. The output is the dot product of the readout and the final hidden vector divided by $\sqrt m$ at hidden width $m$. All matrices and the readout train simultaneously at one rate, on the same sample and squared loss throughout. The results hold at all widths and sample sizes above polynomial thresholds.

## Which targets are learned?

For odd labels, reversing every input bit reverses the answer. During a range of polynomial training budgets the output converges to the best approximation of the label by polynomials of degree at most $k$, for each fixed odd $k$. For parity of degree $k\ge3$, the update count at the stated rate is of order $d^{k-1}\log d$.

**An odd Boolean rule can be learned to vanishing test mean squared error in polynomially many steps, with intermediate errors bounded by a polynomial, exactly when it agrees on all but a vanishing fraction of the cube with a rule on boundedly many bits.** The learner need not know which bits.

Any Boolean rule has an odd encoding by drawing an independent fair sign for each example and multiplying the input and label by that sign, then appending the sign as an input coordinate. Theorem 3 applies with this encoding. Arbitrary labels presented directly are outside its scope.

## Where the change happens

The odd part of GELU is linear. In a population reference problem, the second matrix and the readout form a trainable product. The two factors grow together, increasing the squared feature strength of parity from order $d^{-k}$ to order $d^{-k/2}$. The first layer stays close to its initial values. The finite network sees ordinary independent examples. Its sample need not contain opposite pairs, and its output can have an even component.

A [two-hidden-layer tanh network](../tanh-xor/) can also learn three-bit parity, with a different output scale, deadline and mechanism.

Run `bash build.sh` to reproduce the paper and `python3 verification/check.py` with NumPy for [finite checks](verification/check.py) of the gradients, symmetries, matrix identities and the one-character learning curve. [Recorded output](verification/check.txt). There is no Lean formalization.
