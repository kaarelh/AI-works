# Which Boolean juntas can wide tanh networks learn in finitely many gradient steps?

[Paper](paper.pdf) · [Model](source/paper.tex) · [Limiting dynamics](source/limit.tex) · [Separation proof](source/separation.tex) · [Finite-sample proof](source/finite.tex) · [Examples](source/examples.tex)

An unknown subset of $k$ bits among $d$ independent uniform bits supplies the input to a fixed Boolean rule. A two-layer tanh network learns from full-batch squared loss with independent Gaussian weights and biases, a generic initial output offset and mean-field step scaling. The network trains both layers for $T$ steps and then trains the readout. It receives only labeled examples.

## A decision procedure on the truth table

Start with one cell containing the entire latent cube. In each cell take the average input vector of the positive examples and the average input vector of the negative examples, using zero for an empty group. Refine the partition by every input's inner products with all these vectors. Repeat until the partition stops changing.

- After $T$ feature updates, the best limiting squared error is the average conditional variance of the label within the resulting cells.
- Arbitrarily small squared error or fixed positive margin error is achievable exactly when the terminal cells are monochromatic.
- At most $k$ rounds of refinement are needed. The terminal cells can also be found by [grouping coordinates](source/examples.tex) that remain indistinguishable up to a sign.

For example, majority of $x_1,x_1x_2,x_1x_2x_3$ needs two feature updates. The rule that uses $x_3$ to select $x_1$ or $x_2$ fails, even though its Fourier supports have the merged-staircase property. Among all 65,536 rules on four bits, 54,394 are learnable in this sense and 8,544 further rules pass the Fourier test without passing the partition test.

## What efficient means here

At fixed $k$, accuracy and confidence, the number of gradient steps is independent of $d$, the sample size is $O(d)$, and the result applies at all sufficiently large widths. The positive theorem allows reusing one sample throughout training. The lower bound concerns any fixed finite schedule of bounded steps in mean-field units and requires performance to persist as the sample size grows. It concerns squared loss, fixed positive margins and signs of limiting predictions. It leaves open signs at vanishing finite-network margins and training times growing with $d$.

The theorem gives no polynomial bound in $k$. A qualitative argument based on Borel's theorem proves full rank of the final features without a useful uniform estimate on their conditioning.

The proof is mathematical and has no Lean formalization. Run `bash build.sh` to rebuild the PDF and `python3 verification/check.py --all-four` to reproduce the [enumeration](verification/results.txt) with Python 3.10 or later.
