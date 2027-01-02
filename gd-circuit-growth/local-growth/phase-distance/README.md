# How close to optimal is the next feature discovery?

[Paper (PDF)](paper.pdf) · [Theorems](source/main.tex) · [Subset estimate](source/stack.tex) · [Application to training](source/phase.tex) · [Sharp cutoffs](source/cutoffs.tex) · [Check](verification/check.py) · [Output](verification/check.txt)

At the end of a fit, measure the change of each neuron by the Euclidean distance moved by its input weights and readout together. Combine these lengths with the usual $\ell^p$ norm. Include everything that happens during the wait for the next discovery. How much could an optimizer with the same budget gain?

At width $m=\lceil d^\mu\rceil$ for $\mu=k-1+\alpha$, $0<\alpha\le0.01$ and odd $k\ge3$, take $2\mu\le p\le2k$. At a small radius $s$, the optimal drop in mean squared error has leading term $\kappa\lambda^2s^{2k}$ on both the training and test distributions. Here $\lambda$ is the maximum absolute value of the degree-$k$ residual polynomial $Q$ on the unit sphere.

Under the [successive discovery theorem](../general-discoveries/), if the next neuron arrives in direction $e$, **training realizes the fraction $Q(e)^2/\lambda^2$ of that optimum** in the limit of large dimension followed by small radius. This fraction is one for [orthogonal teachers](../aggregate-directions/) and can be arbitrarily small after the first fit of [three correlated teachers](../correlated-rules/), even when all three will eventually be recovered.

At smaller powers a long waiting period alone exhausts the budget. At larger powers the optimizer can achieve constant gain at vanishing cost. Related comparisons use [total Euclidean distance](../stage-tangent/), [late growth of one neuron](../stage-distance/) and a [separate movement limit on each neuron](../stage-optimum/).

Run `bash build.sh` and `python3 verification/check.py`. The finite checks illustrate the distance cutoffs and the small-fraction example.
