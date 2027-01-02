# A teacher that draws a single noise bit into the next discovery

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Interval proof](verification/check.sh) · [Local growth guide](../)

Consider a bounded smooth rule of the normalized sum of all input bits, treating them symmetrically. The paper constructs a rule for which ordinary gradient descent, on one fixed training set, has the following behavior with probability tending to one.

1. The first growing neuron keeps a diffuse noise weight.
2. During the next fit the neuron gives a constant weight to one random bit and discards the remaining diffuse noise. The stable prediction now has a component on the product of that bit and the centered square of the aggregate.
3. A second neuron grows to help correct this component. It is the runner-up in aggregate weight at initialization. Its readout has the opposite sign after orienting the aggregate weights alike.

The delay to this second neuron has an exponential limit law on the scale `d²/(log d)³` in physical time, which is faster than the first discovery by a logarithmic factor. At either of the first two fits a population optimizer can also make a constant improvement by moving the input rows by at most `m^(-1/6)` and refitting readouts.

The proof uses [bit selection](../bit-selection/) and the [flow after selection](../after-bit/). It verifies both fitting conditions for one teacher built from Hermite coefficients of degrees 3, 15 and 19 and a smooth cutoff. The theorem assumes width `ceil(d^(2+ζ))` for `0 < ζ ≤ 0.0001` and sample size at least `d^6`. The construction gives no practical dimension or training constants.

Run `bash build.sh` to rebuild. Run `bash verification/check.sh` to reproduce the [recorded interval calculations](verification/check.txt), with Python 3 and a C++20 compiler supporting signed 128-bit integers. The inequalities certified by these calculations form part of the proof. The appendix gives the analytic error bounds, with [coefficient tables](verification/tables.py) and [box tests](verification/check.cc) computed using integer arithmetic.
