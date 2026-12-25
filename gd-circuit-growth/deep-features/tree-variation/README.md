# The shallow cost of a recursive Boolean function

[Paper](paper.pdf) · [Main theorem](source/paper.tex) · [Proof](source/bound.tex) · [Different gates at different levels](source/extensions.tex)

For a balanced gate on $q$ bits let $I$ be the average number of input bits whose flip changes the answer. Apply the gate recursively to disjoint groups of bits for $H$ rounds. Assume the gate is not a signed parity on a subset of its inputs.

**To reach any fixed RMS error strictly between zero and one, a one-hidden-layer network needs and can achieve total output variation $\exp(\Theta(I^H))$.** This counts each hidden unit's variation along its ordered input values, multiplied by its absolute output weight. For monotone units with range in $[-1,1]$ this costs at most twice the sum of absolute output weights. Input weights are unrestricted. Taking signs at arbitrarily small margins is a different question.

- For recursive ternary majority $I=3/2$, and the exponent is of order $d^{0.369\ldots}$ on $d=3^H$ bits. A [deep learner](../hidden-wiring/) finds the wiring and signs in $H$ gradient steps.
- For gates that vary with the level, one can get an exponent of order $d$. This happens if the product of the ratios of influence to arity stays positive and the bottom gate has a sometimes pivotal bit.

Leave one such bit unexposed in each bottom gate. Every threshold on the inputs can only select a prefix of one fixed ordering of the unexposed bits. The target depends on a random subset of those bits. A branching process describes how many it needs simultaneously. Counting the possible histories of that same process gives the matching upper bound.

Run `bash build.sh` to rebuild the paper. The [finite checks](verification/check.py) use NumPy to compute the marked Fourier distribution and test the threshold estimate on nine bits for several choices of gate. [Recorded results](verification/check.txt). The proofs have no Lean formalization.
