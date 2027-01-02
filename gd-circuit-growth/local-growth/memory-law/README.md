# Predicting successive feature discoveries from the first near misses

[Paper](paper.pdf) · [The joint law](source/law.tex) · [Conditional probabilities](source/hazard.tex) · [Examples](source/examples.tex) · [Numerical checks](verification/check.py)

When one neuron succeeds, another may already be close behind. We give a probability law for an entire fixed number of further discoveries in a differential equation used to study wide tanh networks. The evolution can change after every fit.

**A single random list predicts a sequence of choices.** Rank the candidate neurons by when they would have reached their first feature. After removing the winner, keep the others. Their scaled positions follow a marked Poisson process. Move them under the cubic corresponding to the new residual until one succeeds, remove it and repeat. At width $m$, in a generic regime, these additional discoveries together take only a fraction of order $1/\log m$ of the initial waiting time.

The paper gives a conditional probability rule for the next feature. It depends on both the current residual and the history of which candidates have been excluded or accelerated. In one example any prescribed initial rank $j\ge3$ can win the third discovery with positive probability.

The [genericity theorem](source/generic.tex) fixes a finite list of subsequent nonzero cubics and allows almost every multilinear initial cubic on a fixed number of at least four inputs. A deterministic test covers other cases. When a residual vanishes along the surviving directions, the next discovery can fall outside this short time window.

## Scope

This is a theorem about the small neurons' comparison dynamics. Transferring it to gradient descent on a given problem requires additional analysis of the fitting stages and of the approximation by those dynamics. See the [two-rule model](../relay/) and [weak connections to several rules](../cascade/) for related phenomena in training.

Run `bash build.sh` to rebuild the PDF. Run `python3 verification/check.py` with SciPy for a simulation of the limiting waiting-time formula and a numerical example where rank five wins third. The [output](verification/check.txt) illustrates the limiting model.
