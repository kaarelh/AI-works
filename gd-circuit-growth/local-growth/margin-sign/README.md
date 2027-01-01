# Which Boolean functions can a random tanh network classify after small movements?

[Paper](paper.pdf) · [Source](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

Consider a single hidden layer on uniform independent bits. Start at Gaussian fan-in initialization and let each hidden row move a Euclidean distance at most $\delta=d^{-\beta}$, with $\beta>0$ fixed. The width $m$ can be any polynomial in $d$. The readout can be chosen freely or kept at initialization up to one common scalar.

**A fixed rule pays for its threshold degree.** Take a fixed odd Boolean rule and pad the input with unused bits. Let $r$ be the least degree of any polynomial with strictly correct signs everywhere. At $0<\beta\le1/2$ the network can classify with vanishing error exactly when $m/d^{2\beta r}$ tends to infinity. For [squared error](../local-tensors/) the corresponding exponent uses the full Fourier degree.

For example, take the majority of three disjoint two-bit parities and multiply by a seventh bit. This rule has threshold degree three and Fourier degree seven. At radius $d^{-1/4}$, the width threshold is $d^{3/2}$ for classification and $d^{7/2}$ for squared error.

## Arbitrary targets

Theorem 3 gives a criterion for every deterministic Boolean target, including rules that change with dimension. It concerns vanishing error when predicting by the sign of the score with a nonzero readout. A zero readout with a fixed tie rule gives the additional option of that constant prediction.

Let $p=\max(2,1+d\delta^2)$ and set $s=1$ for free readouts or $s=\min(1,\sqrt d\,\delta)$ for the single-scalar convention. The criterion asks for deterministic odd polynomials $H$ of bounded degree with two properties.

- The signed margin $YH$ is at least one on all but a vanishing fraction of inputs.
- On each odd level $l$ the [product cost](../local-tensors/) of $H$ is $o(s\sqrt m\,d^{-l/2})$. A product of $r$ unit-norm homogeneous factors with degrees adding to $l$ costs $p^{-r/2}$ before multiplying by its coefficient. Keep only the degree-$l$ part, multiply the cost by the absolute coefficient, and minimize the total over sums of these products.

If a fixed positive margin relative to the network's root mean square output is required, the same criterion holds with one extra condition. The second norm of $H$ must stay bounded. Majority on a growing odd number of bits illustrates the difference. A linear polynomial gets every sign right, but even a bounded-degree polynomial of bounded second norm cannot achieve unit margin on almost all inputs.

The proof compares two independently initialized networks on the same target. Many small readout coordinates carrying substantial squared weight can create an independent Gaussian component in a high Fourier level. This makes it difficult for the two scores to agree in sign unless the rest of the score becomes large.

The last section gives a sample bound for a constrained fit using clipped squared loss. The paper leaves open whether gradient descent finds these classifiers. It uses estimates from [the local squared-error characterization](../local-tensors/) and [the high-derivative argument for Taylor expansions](../exact-sign/).

## Reproduce

Run `./build.sh` with pdfLaTeX to rebuild the paper. Run `python3 verification/check.py` with Python 3.9 or later for finite checks of the seven-bit example, cube derivative contractions and integration by parts. These are checks of individual identities. The asymptotic proofs are in the paper.
