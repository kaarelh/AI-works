# When can gradient descent learn a Boolean function at minimum readout norm?

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Initial alignment](source/alignment.tex) · [Coupled dynamics](source/energy.tex) · [Prescribed accuracy](source/quant.tex)

For any Boolean rule on uniform bits, measure its mean and its correlations with the individual bits. Suppose each is small, in the sense that the largest absolute value tends to zero. **At minimum readout norm, gradient descent learns the values of the rule exactly when the sum of the squared bit correlations tends to $2/\pi$.** This is equivalent to approaching a halfspace whose largest normalized coefficient, including the bias, tends to zero.

Why the norm matters is simple. Tanh has magnitude at most one. To fit labels of magnitude one, the total absolute readout weight must reach at least $1-o(1)$. At that boundary, almost all the weight must be on features that individually agree with the label. A larger budget permits cancellations. The [parity theorem](../min-parity/) studies one such cancellation.

## Training

Start with Gaussian fan-in input weights, standard normal readouts, and a small output scale $1/R$ multiplying the average of the neurons. Use one sample and train both layers by full-batch squared-loss descent at a common rate. Stop when the RMS of the scaled readouts reaches one or the time limit expires. The criterion applies to this learner at all widths and sample sizes above fixed polynomial thresholds. The positive direction also holds if training continues to the deadline without stopping.

One may take $R=\log(d+1)$ and use only polylogarithmically many updates. The result includes signed majority on any growing number of unknown bits with an arbitrary vanishing fraction of labels changed. On majority of all bits, a polynomial displacement of the initial linearization cannot achieve vanishing squared error. A separate bound at prescribed accuracy for exact majority uses much smaller Gaussian input weights and large polynomial powers.

Run `bash build.sh` to build with pdfLaTeX. Run `python3 verification/check.py` with NumPy for [finite checks](verification/check.py) of the majority coefficients, gradients and proof identities. See the [recorded results](verification/check.txt).
