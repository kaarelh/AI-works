# Two rounds of bit correlations by single-rate gradient descent

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [First two updates](source/rows.tex) · [Which examples separate](source/split.tex) · [Persistence](source/training.tex) · [Output and tangent comparison](source/finish.tex)

Take independent uniform input signs and a zero-one label depending on a bounded number of unknown bits. The following calculation gives the limiting test MSE of a fully connected tanh network in one high-width regime.

1. Group examples by their best affine predictor, the mean label plus the bit values weighted by their label correlations.
2. In each group compute the mean bit vector and the mean bit vector times the label. Split the examples by their dot products with **all** these vectors.
3. Predict the mean label within each final group. The remaining variance is the network's limiting error.

The network learns the values with vanishing MSE **if and only if the final groups separate the labels**. This also holds for signed labels with nonzero mean. The learner uses squared loss and a single step size across all parameters and all updates on one sample.

For example, on four bits indexed by binary integers from 0 through 15, give label one on 5, 6, 7, 8, 11 and 14. The first grouping leaves MSE 3/16. The second grouping leaves 1/16. A further split would learn the rule exactly, but the trained network reaches 1/16 and does no better through this deadline.

## What drives the result?

There are two hidden layers with Gaussian fan-in initialization. The second is much wider and the readout starts small. The first update learns an affine score. On the second update the newly fitted readout drives the first layer into saturation. Variation from the irrelevant inputs turns the average of each nearly binary activation into a smooth function of its score. These averages separate the groups, and many more steps at the same rate fit the output. The initial linearization only fits the mean label.

The guarantee covers a positive power of the dimension in updates, with widths and sample sizes that can all be polynomial. The upper width may exceed the sample size by any factor. The proof uses a very small power of the dimension for the first width and a particular readout scaling. The upper hidden parameters move little individually and can also be held fixed. Equal widths and longer polynomial deadlines remain separate questions.

Rebuild with `bash build.sh`. Run `python3 verification/check.py` with NumPy to reproduce the [finite checks](verification/check.txt) of the examples, simultaneous gradient updates and Gaussian identities. These checks cover selected calculations. There is no Lean formalization.
