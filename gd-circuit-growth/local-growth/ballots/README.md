# Learning a hidden graph from a majority of local Boolean decisions

[Paper](paper.pdf) · [Source](source/paper.tex) · [Graph inequality](source/cubic.tex) · [Checks](verification/check.py)

Hide a growing collection of five-by-five arrays among the inputs. Every row and column votes by majority, except that unanimity reverses the answer. The label tells us whether the rows or the columns cast more positive votes in total, with a fixed tie rule.

Gradient descent recovers **every row and column**, with the correct input signs. Taking the sign of the ordinary network output gives vanishing error. A decoder can read off the exact circuit from the final weights. In contrast, a predictor formed by thresholding any linear combination of the initial features and first derivatives, plus an arbitrary degree-four polynomial, has positive limiting error bounded away from zero.

This works on any simple, triangle-free, vertex-transitive five-regular graph in the stated growth range. Each bit is shared between two vertices with opposite orientations. Their linear terms cancel. The proof uses the [overlapping vote argument](../paired-vote/) and the [five-bit flow certificate](../symmetric/).

Run `bash build.sh` to build the PDF and `python3 verification/check.py` to check the signs, the gate coefficients, the overlap inequalities by ball arithmetic and examples of the cubic bound. Requires `python-flint`.
