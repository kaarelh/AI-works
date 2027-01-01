# Sharp training times for Boolean gates on hidden majorities

[Paper](paper.pdf) · [Rank test and theorem](source/paper.tex) · [Gaussian scores](source/scores.tex) · [Upper bounds](source/positive.tex) · [Changing counts](source/increments.tex) · [Angle estimates](source/angles.tex) · [Lower bounds](source/witness.tex) · [Fixed tolerances](source/fixed.tex)

The learner gets independent fair bits and a final label. The target takes majorities of hidden blocks, then applies a fixed Boolean gate. For a wide, fully connected tanh network with a narrower layer, a rank test on that gate gives the **exact exponent of the polynomial training deadline** for vanishing test mean squared error.

| Gate on the hidden majorities | Deadline exponent required |
| --- | --- |
| Parity of any fixed number, with signed labels | Strictly above 1/2 |
| A third majority selects between two others | Strictly above 3/2 |
| Majority of three | No fixed exponent suffices |
| Any nonconstant gate encoded with labels zero and one | No fixed exponent suffices |

Even in the last two cases the learner reaches any fixed positive error tolerance with an exponent depending on that tolerance. No single exponent makes the error go to zero.

## How to apply the test

Remove irrelevant inputs of the gate. In its multilinear expansion in signs, take the lowest nonzero homogeneous part and the part of the next degree.

1. Compute the rank $s$ of the list of partial derivatives of the lowest part. If this already equals the number of inputs, every deadline $d^\tau$ with $\tau>1/2$ suffices and all smaller or equal exponents fail.
2. Take each partial derivative of the next part and subtract its component parallel to the lowest part, using the inner product on uniform gate inputs. Pair the original and new derivatives by input. If the list of pairs has full rank, the threshold is now $\tau>1+s/2$.
3. Otherwise every polynomial deadline fails to give vanishing mean squared error.

The subtraction accounts for a slope tied to a much larger constant term. The [five-input example](source/paper.tex) illustrates why this changes the answer.

## What the deadline counts

The exponents count simultaneous updates of every parameter, all at one learning rate on a single sample and one squared loss. The proof uses [What a deep network learns at a bottleneck](../raw-bottleneck/paper.pdf), which specifies the Gaussian fan-in initialization, output scaling and large width gap. There are any fixed number of hidden layers from four upwards. The disjoint blocks have equal growing odd size and each accounts for a constant fraction of the input bits. The sample and width thresholds can involve much larger polynomial powers than the number of updates.

The first update gives random scores on the block sums. The proof identifies the slopes that occur often enough to support learning and uses finite differences along missing directions to prove the converse. When the theorem says a deadline fails, even the best iterate through that deadline has mean squared error bounded away from zero with probability tending to one.

Run `bash build.sh` to rebuild the PDF. With NumPy, run `python3 verification/check.py` to reproduce the [finite checks](verification/check.txt) of the ranks, projections, quadratic terms and finite differences. There is no Lean formalization.
