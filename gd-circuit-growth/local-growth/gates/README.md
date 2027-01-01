# How two tanh layers learn a vote over hidden parity gates

[Paper](paper.pdf) · [LaTeX source](source/paper.tex) · [Finite checks](verification/check.py) · [Recorded output](verification/check.txt)

A network learns the sign of a weighted sum of disjoint `k`-bit parities, for any fixed odd `k`. Neither the parities nor the weights are given to the learner. The inputs are independent fair signs. For example, divide some unknown subset of bits into triples, take the product within each triple and then take the majority of the signed products. A growing number of triples is allowed.

## Guarantee

Normalize the vector of voting weights to length one, and assume each entry has magnitude at most `d^(−γ)` for a fixed `0<γ≤1/2`. Fix any `ε>0` and `0<β≤min(γ,ε)/200`. The network has two tanh hidden layers of widths `m=⌈d^(k+β)⌉` and **one**, followed by a linear readout. Every parameter starts independently Gaussian with variance one over fan-in. Full-batch gradient descent trains all entries on one sample at the same fixed step size throughout a run.

* **Sample bound.** With `n≥d^(k+ε)` examples, the network achieves vanishing test mean squared error. For small ε the sample can be much smaller than the number of parameters.
* **Label noise.** If training labels flip independently at a fixed rate `q<1/2`, the mean squared error vanishes against the conditional mean, which is the clean vote times `1−2q`. Sign errors on clean labels then vanish too.
* **Tangent gap.** Every predictor in the affine linearization at initialization has test mean squared error against the clean vote at least `1−2/π−o(1)` with high probability.

Theorem 1 specifies a small inverse polynomial step size. The conclusion holds uniformly from any diverging elapsed time through `m/d^k`, where elapsed time is the update count times the step size. The result includes overlapping parity gates whenever all the coefficient matrices defined on page one have operator norm at most `d^(−γ)`. This covers bounded overlap with sufficiently small weights and a typical random homogeneous polynomial of degree `k`.

## How training uses the gates

The first layer already supplies a large collection of random features. They span approximations to the relevant degree-`k` polynomials. The bottleneck neuron learns the **aggregate vote** and saturates along it, which fits the high-degree part of the rule. The proof tracks successive adjustments on the time scales `d^j/m` for odd `j≤k`. It also gives a normal approximation for the vote in the presence of an arbitrary orthogonal low-degree test.

The theorem uses the width-one bottleneck. It does not show that individual neurons recover the gates, or a sample cost proportional to the size of a sparse circuit.

Run `./build.sh` with pdfLaTeX to rebuild. Run `python3 verification/check.py` with NumPy to reproduce checks of the tensor contraction identity, projected gradient and powers in the estimates. These are finite examples. The proof has no Lean verification.
