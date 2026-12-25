# Sharp learning times for parity in finite wide tanh networks

[Paper](paper.pdf) · [Main theorem](source/paper.tex) · [Individual trajectories](source/row.tex) · [Rate of arrival](source/arrival.tex) · [Stability](source/response.tex) · [Finite networks](source/finite.tex)

A wide network with both layers in training can learn XOR in order **$D^2/\log D$ steps** when its initial linearization takes order $D^3$. Here $D=d+1$ counts the $d$ independent uniform bits and the constant input for the bias. Accuracy is measured on the predicted values of the Boolean labels, before taking signs.

Use independent standard Gaussian initialization, tanh, inputs divided by $\sqrt D$ and the average of the neurons multiplied by a fixed factor $\Lambda$. Every step uses the same sample and the common optimizer step $10^{-3}m/\Lambda^2$ at width $m$.

| Target | Multiplier $\Lambda$ | Steps to inverse-polynomial RMS | Steps in the linearization to RMS $1/2$ |
| --- | --- | --- | --- |
| Two-bit XOR or three-bit parity | $\sqrt D$ | $D^2/\log D$ | $D^3$ |
| Four- or five-bit parity | $D^{3/2}$ | $D^4/(\log D)^2$ | $D^5$ |
| Parity of $k-1$ or $k$ bits for a fixed odd $k\ge3$ | $D^{k/2}$ | $D^k/(\log D)^{(k-1)/2}$ | $D^k$ |

The step counts are up to constant factors. The theorem gives a range of multipliers for each fixed parity size. It holds at every width and sample size above polynomial thresholds. It leaves open the optimal numbers of examples and neurons.

The [Fourier approximation paper](../critical-scale/) gives a matching earlier guarantee on **all Boolean targets**. For example, at the first normalization in the table, the network stays close to its best affine predictor from $D\log D$ updates through a small constant times $D^2/\log D$. XOR becomes learnable at a larger constant times that same upper deadline. The [junta theorem](../junta/) treats a different question in which the output multiplier can depend on the requested accuracy.

## What changes during training?

A small fraction of initial neurons have a head start on the parity coordinates. Their weights and readouts then grow together. The hidden activations approach signed majorities on the active coordinates. These neurons can make a large contribution to the predictions even when most neurons have hardly changed.

The population symmetry alone leaves a gap at finite width. A small error early in training can substantially change the time that one of the fast neurons develops its feature. The proof treats errors in different Fourier degrees separately and tracks how the other neurons damp errors in lower degrees. This gives a finite-resource bound even in the period of fastest growth.

Run `bash build.sh` with pdfLaTeX to rebuild. Run `python3 verification/check.py` with NumPy for [finite checks](verification/check.py) of the activation identities, update scaling, response operators and time exponents. The [saved output](verification/check.txt) is included. These calculations do not certify the asymptotic proof.
