# How ties in a learned projection can erase a Boolean rule

[Paper](paper.pdf) · [Result and example](source/paper.tex) · [Initial signals](source/signals.tex) · [First-layer dynamics](source/lower.tex) · [Upper-layer dynamics](source/upper.tex)

Consider a two-hidden-layer tanh network initialized with Gaussian weights and trained on squared loss at a single rate. In the scaling studied in [the first projection paper](../first-projection/), the first update on a seven-bit Boolean rule learns features that distinguish 126 of 128 patterns. The other two patterns have vanishing leading signal. Their gradients dominate the next update and replace the features on **every** input by a majority vote. The upper layer loses even the distinction between the two possible votes. With high probability the best test mean squared error over a polynomial number of steps is $1+o(1)$.

The proof gives a more general test for when tied inputs overwrite the first representation. It requires balanced labels on those inputs, a vote with no ties from their first moments, and a nonzero label mass on at least one ray. The result concerns specified output scales and time windows. It leaves open what happens at other rates and whether the signs of vanishing scores retain information.

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with Python 3.9 or later. The [finite check](verification/check.py) uses exact arithmetic on all 128 patterns. [Recorded output](verification/check.txt). No Lean formalization.
