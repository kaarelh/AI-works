# When gradient descent cannot amplify weak Fourier signals

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Exact finite checks](verification/check.py) · [Recorded output](verification/check.txt)

Can a wide network learn a complicated rule when a weak correlation with each input bit points to the right feature? For a family of Boolean functions close to parity, the answer depends on how large a first gradient step the optimizer takes.

## Main results

**A small-step obstruction (Theorems 2 and 11).** Suppose that for some fixed $\delta>0$ the RMS norm of the degree-$j$ Walsh projection is at most $d^{-j/2-\delta}$ for every fixed $j$, including zero, at all sufficiently large dimensions. With high probability, every polynomial-length run using mean-field rates in $[0,1]$ has test mean squared error $1+o(1)$ throughout. The run can adapt its rates and stopping time. This allows inverse-polynomial signals at every fixed degree.

**A separation on symmetric labels (Theorem 1).** For any fixed integer $p\ge2$ we construct a Boolean function on $d$ bits that differs from full parity on at most an $O(d^{-1/4})$ fraction of inputs. Each singleton Walsh coefficient is $d^{-p}$ up to negligible error. All other coefficients in any fixed low degree are negligible. The labels have linear-size Boolean circuits.

- With standardized input weights, a first rate at most $d^{p-\epsilon}$ followed by rates in $[0,1]$ keeps sign accuracy at $1/2+o(1)$ through polynomial training. With directly trained input weights initialized at variance $1/d$, the corresponding initial-rate bound is $d^{p-1-\epsilon}$.
- With standardized weights a first rate of $d^{p+1+\epsilon}$ followed by sufficiently small inverse-polynomial rates learns the labels to any prescribed inverse-polynomial test MSE. All updates train both layers at the same rate. The first update creates features distinguishing neighboring Hamming levels.

**An exact criterion for odd symmetric targets (Theorem 8).** A polynomial first rate followed by rates in $[0,1]$ allows strong learning exactly when some bounded Fourier degree has inverse-polynomial mass. The singleton signal may vanish entirely. The theorem uses standardized weights and also covers symmetric functions with negligible mass at every fixed even degree, including degree zero.

## Scope

The model is a two-layer tanh network with independent Gaussian initialization, a trainable bias per neuron, uniform independent input bits and the mean of the neuron outputs. Full-batch gradient descent uses squared loss and reuses a single sample. The optimizer rate is the mean-field rate times width. For any fixed polynomial horizon or requested accuracy as specified in the paper, the results apply at all widths and sample sizes above a sufficiently large polynomial.

The failure theorem concerns high widths and large samples. It leaves open whether deliberately smaller networks or noisier gradients could help. The step-size separation leaves a gap between the sufficient exponents for success and failure.

## Reproducing the checks

Run `./build.sh` with pdfLaTeX available to rebuild the paper. Run `python3 verification/check.py` for exact rational checks of the walk formula, the symmetric gradient expansion, the delayed rounding construction and the threshold decomposition. They check illustrative finite identities only. The asymptotic proofs are in the paper and have no Lean formalization.
