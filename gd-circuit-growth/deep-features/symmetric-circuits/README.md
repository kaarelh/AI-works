# When one weak correlation teaches a whole hidden circuit

[Paper](paper.pdf) · [Learner](source/model.tex) · [Vote counts](source/scores.tex) · [Separation example](source/example.tex) · [Gaussian observations](source/reference.tex) · [First update](source/first.tex) · [Second update](source/second.tex) · [Linear readouts](source/readout.tex) · [Finite training and converse](source/transfer.tex)

A circuit groups independent uniform bits in an unknown way. Each group of bounded size computes one vote. A final Boolean rule can depend arbitrarily on the number of positive votes. Suppose every vote has the same Fourier degree, meaning that all its nonzero coefficients occur at that degree. The votes can be signed bits, signed products, or four-bit switches, for example.

**One inverse-polynomial correlation with a product of boundedly many bits suffices to learn the whole rule.** In this model three conditions are equivalent.

- There is such a correlation, excluding the constant coefficient.
- Training beats the best constant by an inverse polynomial in test MSE.
- Two feature updates followed by readout fitting attain any prescribed inverse-polynomial test MSE.

We assume both labels have probability bounded below. The weak criterion allows any bounded number of feature steps. The rates, width and sample thresholds and fitting deadline can be polynomial in input dimension. The theorem holds for all widths and sample sizes above those thresholds. It does not give practical exponents.

## Why two steps can suffice

One visible degree separates the possible vote counts into lists of bounded length. The second update compares examples using correlations within those lists. An algebraic argument shows why a bounded number of degrees can then distinguish opposite labels. The proof does not require every intermediate pair of hidden vectors to be well separated.

In one example the rule usually asks for parity. One update and a readout fit leave substantial test error. Two updates work even though single-hidden-layer leaky ReLU networks with polynomial weights require exponential width for a prescribed fixed improvement.

## Scope

The network has a Gaussian random feature layer, followed by at least two hidden layers of the same width. It uses leaky ReLUs, one small initial matrix and a randomly chosen bias variance in the first layer. The hidden layers above the first train together at one rate during the two feature updates. All arrays train on a single reused sample throughout, with different rates for the first layer and readout, then a readout-dominated fit. The theorem concerns predicting labels. It does not claim to identify individual gates.

Run `bash build.sh` and `python3 verification/check.py` with NumPy. The [checks](verification/check.py) verify finite polynomial identities, the raw Fourier expansion of three disjoint switches, and vote moments in the separation example. [Recorded output](verification/check.txt). No Lean formalization.
