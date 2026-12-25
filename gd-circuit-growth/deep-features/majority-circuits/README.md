# Gradient descent learns majority circuits with hidden local gates

[Paper](paper.pdf) · [Main theorems](source/paper.tex) · [Network](source/model.tex) · [One-score criterion](source/profile.tex) · [Circuit proof](source/circuits.tex) · [Example](source/triples.tex) · [Shallow cost](source/lower.tex)

Take independent uniform bits, split them into hidden groups of bounded size, apply any balanced Boolean rule to each group, then take a majority. Neither the groups nor the rules need to be supplied. The rules can vary from group to group. Some can even be parities. One can also combine a constant number of such majorities on disjoint inputs by an arbitrary Boolean gate.

**A fully connected ReLU network with two hidden layers learns this whole family with polynomial width, sample size and time in dimension and inverse RMS error.** The result holds at every width and sample size above the thresholds, with one reused sample. The powers can depend on the size of the local gates and the number of majorities. The argument gives no practical bound on those powers.

## What the network learns

A first gradient step collects the label's correlations with random features into one scalar function of the input. The second layer applies many thresholds to this scalar. The readout learns to turn those threshold values into the answer. Individual local gates need never be recovered.

For each degree, add all the Fourier terms of the rule of that degree, evaluated at the input. The surprising point is that a bounded number of these sums determine the answer **exactly**, even for an arbitrarily large majority. The proof uses the Hilbert basis theorem. For [majority of majorities of triples](source/triples.tex), degrees one, three and five suffice. For infinitely many input sizes the first four degrees cannot distinguish some opposite labels.

## How much does depth help?

For a majority of $k$ copies of any one fixed balanced gate other than a signed coordinate, approximate the rule at RMS error $\epsilon$ with a one-hidden-layer network. Put $r=\min(k,\epsilon^{-4})$. For sufficiently small $\epsilon$, the log of the necessary and sufficient total output variation is of order $r\log(ek/r)$. At $\epsilon=k^{-1/4}$ a shallow ReLU network with polynomially bounded parameters requires exponential width. This is a numerical approximation result.

## Scope and checks

All parameters are independent Gaussians initially. The interlayer matrix uses averaging, with effective standard deviation $1/m$ at width $m$. The proof works for almost every fixed first-layer bias variance between one and two. All parameters update on the same squared loss, with later steps emphasizing the readout. The first layer chiefly supplies random features. The [leaky-ReLU paper](../leaky-separation/) gives a case where both hidden matrices need to change.

Run `bash build.sh` to rebuild. The [checks](verification/check.py) verify the three degree sums on complete lists of input types, a mixed gate example on the full cube and the parameter updates. [Recorded results](verification/check.txt). No Lean formalization.
