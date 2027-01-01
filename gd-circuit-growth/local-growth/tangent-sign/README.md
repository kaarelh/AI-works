# What the initial tangent space misses in a Boolean vote

[Paper](paper.pdf) · [Source](source/paper.tex) · [Numerical check](verification/check.py)

For the [five-bit vote](../clean-vote/), the best polynomial threshold of degree at most four has limiting error about 16.8%. Allowing all first derivatives at initialization in addition to that polynomial still leaves a positive error at the widths in the paper. The latter bound need not be 16.8%.

The key is to weight the examples where the cubic score disagrees with the vote. This produces a witness with the desired sign and vanishing low-degree projection. A uniform bound on the ratio of the second to first absolute moments converts it into a classification obstruction.

Run `bash build.sh` to build the PDF and `python3 verification/check.py` to check the limiting constants by quadrature.
