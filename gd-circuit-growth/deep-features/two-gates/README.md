# Learning two hidden gates by gradient descent on the Boolean cube

[Paper](paper.pdf) · [Main theorems](source/paper.tex) · [Two hidden sums](source/example.tex) · [Finite training proof](source/finite.tex) · [Comparisons](source/lower.tex)

A dense ReLU network can use an easy part of a Boolean rule to discover an intermediate computation that is useful on a different part. It learns from the final labels alone.

Take two control bits and two disjoint unknown blocks of $k$ bits each, with $k$ odd. Include another $k$ irrelevant bits. When the controls agree, the label is the majority of the first block and the two controls. Otherwise it is the parity of both blocks, reversed when the second block sums to $1$ or $-1$. The network receives independent fair bits. It knows none of the roles of the bits.

1. The majority branch gives the first gradient a direction. That direction computes a weighted sum of the first block and the controls.
2. On the other branch, the derivative of a learned gate now has a small correlation with the first block's parity. This makes a previously hidden correlation with each bit of the second block visible. The next gradient can encode the second sum as well.
3. The readout learns the correct value on every pair of sums. Even the fine distinctions between neighboring levels have polynomial cost.

The theorem uses independent Gaussian initialization, a common sample and simultaneous updates on ordinary squared loss. There is a large step on the input weights, then a large step on the mixing weights, then readout training. The other rates are positive and their effects vanish at sufficiently high widths. The mixing uses averaging. The proof applies at every width and sample size above polynomial thresholds. The exponents can be large.

**Omit either large step and the mean squared error stays at least $1/2-o(1)$.** A polynomial-norm linear probe of the first representation fails even with an extra fresh random ReLU layer. The same obstruction applies to the initial linearization. Removing the small parity modification prevents the learner from discovering the second block even with both updates. All these claims concern specified training rules.

For arbitrary Boolean targets the paper gives an if-and-only-if test under the same schedule. Compute a scalar score using [two population correlations](source/paper.tex). Opposite labels must be separated by an inverse polynomial in that score, outside sets of small probability.

Run `bash build.sh` to rebuild the paper with pdfLaTeX. Run `python3 verification/check.py` with NumPy for [finite tests](verification/check.py) of the gradients and moment identities and of the score after replacing the first population update by its majority component. The [recorded values](verification/check.txt) include the minimum spacing and a comparison with the leading approximation for every pair of adjacent levels at the given dimensions. The manuscript has no Lean formalization.
