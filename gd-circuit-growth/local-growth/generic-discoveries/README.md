# Generic discovery laws for Gaussian tanh networks

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Checks](verification/check.py) · [Local growth guide](../)

For a label rule on sufficiently many fixed input bits, which parts of the successive-discovery calculation require checking? For almost every assignment of real conditional means the answer is particularly simple. At each arrival one needs to test the joint fitting flow for the arriving neuron and the previously fitted ones.

Theorem 1 proves regularity of the other part of the calculation, the race among the remaining neurons. At every stable fit with at most `q` neurons the residual cubic is nonzero at the first optimal direction. The candidates reach strict attracting peaks and their times vary with amplitude almost everywhere, even though the residuals and the first direction all depend on the same label. The corollary in the final section applies the [crossing law](../memory-law/) and [training theorem](../regular-transitions/) to predict successive discoveries, conditional on the stated capture tests.

The sufficient number of bits is explicit. For one fitted neuron the automatic result uses at least seven bits. For two it uses at least 35 bits, or 14 with a full-rank derivative test on the projected fits. The genericity statement is about Lebesgue measure in the odd nonlinear part of the label rule. It does not cover discrete truth tables or teachers concentrated on lower-dimensional families. [A Boolean example](../random-branch/) illustrates a different time scale at an exceptional label.

Run `bash build.sh` to rebuild. Run `python3 verification/check.py` for exact finite checks of the algebraic identities and rank calculations. [Recorded output](verification/check.txt). These checks accompany the mathematical proof.
