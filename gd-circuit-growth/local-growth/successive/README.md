# Learning one gate at a time

[Paper](paper.pdf) · [Source](source/paper.tex) · [Theorem](source/statement.tex) · [Numerical check](verification/check.py)

For a fixed sum of disjoint unknown gates, a cubic correlation determines **when** each gate appears. A gradient flow in the dimension of one gate determines **what** its neuron learns. Under the local conditions in the paper, previously fitted gates stay fitted. The prediction converges in mean square to the whole regression function by elapsed time $d^2$.

The local conditions hold for [explicit five-bit neurons](../five-signs/) and [an analytic family](../five-analytic/). See [growing sums](../growing/) and [Boolean votes](../clean-vote/) for results with an increasing number of gates. The theorem here uses additive conditional means.

Run `bash build.sh` to build the PDF and `python3 verification/check.py` to check the local Hessian ranks and the discovery times in a three-gate example. The Hessian calculation illustrates why the proof uses five bits.
