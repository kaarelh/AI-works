# Successive feature learning at Gaussian fan-in initialization

[Paper](paper.pdf) · [Task](source/paper.tex) · [Theorem and training rates](source/model.tex) · [Example](source/example.tex) · [Initial step](source/first.tex) · [Reference updates](source/recursion.tex) · [Gaussian observations](source/gaussian.tex) · [Separation](source/gaps.tex) · [Row deletion](source/tails.tex) · [Actual updates](source/transfer.tex) · [Fitting](source/fit.tex) · [Strict descent](source/descent.tex)

The hidden layers of this fully connected leaky ReLU network start with ordinary Gaussian fan-in scaling. Every input initially produces fluctuations of order one. A simultaneous update creates a new representation of an unknown signed bit. Subsequent updates measure label correlations separately in the groups of inputs identified so far. After each round all the hidden layers represent the new groups. Every upper hidden matrix makes a detectable change to its layer's output even with the incoming signal held fixed.

## An example

Hide $T$ disjoint groups of $k$ signed bits and one more signed bit among $d$ independent inputs. Usually the answer is the product of all $Tk+1$ relevant signs. A few exceptional vote counts in each group tell the circuit to stop taking products. The chance of any such exception goes to zero.

For any fixed $T\ge2$, gradient descent learns the hidden signed bit first, then the sum in one new group at each step. With $T+1$ feature steps and a readout fit, test mean squared error is at most $k^{-A}$ for any desired fixed $A$. With $T$ or fewer steps, the error is still at least $1-o(1)$ through a prescribed polynomial fitting deadline. The full initial linearization also has error at least $1-o(1)$ for all polynomially bounded moves in the stated norm.

## Scope

The theorem permits any fixed number of hidden layers from two upwards. It uses centered labels, a single nonzero first-order correlation, a bound on certain second-order correlations, polynomially many groups and inverse-polynomial score gaps. The number $d$ of input bits must exceed a sufficiently large polynomial in the task size $k$. The accuracy, confidence and fitting deadline are specified in $k$. The width and sample size may be any values above polynomial thresholds in $d$.

All parameters train together on the same squared loss and the same sample. The proof uses a large step on the first matrix and all biases, a separate rate for the upper matrices, output averaging with an additional factor $1/\sqrt d$, and a separate readout fit. With negative slope sufficiently close to one, both training and population loss strictly decrease at every feature step. The main result on learning also works with fixed slope $1/2$.

The [small-initialization result](../simultaneous-refinement/) covers broader input laws. Here the initial variation is handled by a calculation with smoothed nonlinearities using the same Gaussian matrices as the actual network. The comparison uses the row deletion estimate for reused matrices from the [distance criterion](../metric-refinement/).

Run `bash build.sh` to reproduce the PDF. The [finite checks](verification/check.py) use NumPy. They count exact partitions and errors in two examples, check the array updates against finite differences, verify the smoothed Gaussian moments by quadrature, and test the Fourier identity over all signed permutations in dimension five. [Recorded output](verification/check.txt). There is no Lean formalization.
