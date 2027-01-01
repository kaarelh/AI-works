# Learning the exceptions to majority with one emerging tanh feature

[Paper](paper.pdf) · [Source](source/paper.tex) · [Verification driver](verification/check.py) · [Recorded output](verification/check.txt)

On nine hidden signed bits, give four bits weight 4 and five bits weight 3. The vote agrees with ordinary majority except when the four agree and the five unanimously oppose them. The best linear least-squares fit misses both exceptional inputs. The best cubic fit makes two different errors, on the unanimous inputs.

A one-hidden-layer tanh network trained on the same examples throughout by full-batch gradient descent first approaches the linear fit. A neuron then moves in a direction selected by the cubic correlations. Even that direction initially gives the wrong vote on the exceptional inputs. The neuron changes the ratio between the two groups of weights and learns the entire rule. Test mean squared error tends to zero at the stated observation time, while the affine tangent space at initialization has asymptotic error at least 819/4096.

Theorem 1 specifies the width, sample size, small common learning rate, Gaussian fan-in initialization and stopping rule. Its proof uses the [first-feature theorem](../first-feature/) for the reduction to one projected neuron, followed by a computer-assisted proof for that neuron. The result concerns a fixed nine-bit vote embedded in growing dimension. It leaves general weighted thresholds open.

## Reproduction

Run `./build.sh` with pdfLaTeX to rebuild the manuscript. Run `python3 verification/check.py` to reproduce the computer-assisted parts of the proof. This requires Python 3 with `python-flint` (tested with 0.8.0) and a C++17 compiler available as `g++` with 128-bit integers. All generated tables and the executable are temporary.

* [check.py](verification/check.py) enumerates the vote, its Fourier coefficients and the least-squares errors. It also orchestrates the interval checks.
* [make_table.py](verification/make_table.py) uses Arb ball arithmetic to enclose Gaussian averages of tanh derivatives. Section 5 bounds the Fourier truncation and periodization errors.
* [tube.cpp](verification/tube.cpp) checks inward-pointing inequalities on 278 intervals using outward-rounded integer arithmetic. [tube.dat](verification/tube.dat) supplies candidate rational bounds. The verifier checks these bounds without relying on how they were proposed.
* [ends.py](verification/ends.py) verifies the small-signal and saturated regions and their joins to the finite passage.

The interval checks prove inequalities over whole boxes. They do not simulate the high-dimensional network. The paper derives the differential equations and explains why the checks establish the required convergence.
