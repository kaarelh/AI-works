# A task that gradient descent learns at polynomial width and loses at large width

[Paper](paper.pdf) · [Proof](source/paper.tex)

Does success of gradient descent on a small network persist when width grows? This paper gives a counterexample **for one prescribed training rule**. The inputs and labels are IID. Both layers of a fully connected tanh network train on squared loss, with the same raw parameterization and step schedule at both widths.

## A task with a short improving path

The target has $d$ unknown signs. Some examples directly reveal one of them. Half the examples ask for a product of an odd subset of the signs, up to a known factor. Learning all the individual clues takes $O(d\log d)$ examples at fixed confidence. Moreover, each time one corrects a wrong sign in a simple comparison circuit, population accuracy strictly increases. This takes at most $d$ single-coordinate changes.

## What happens as width grows?

- **Polynomial width.** At width $d^8$, polynomially many examples and steps suffice. A large first update turns the clue gradients into a common linear score and creates random thresholds on that score. The remaining steps learn a staircase. With high probability every training margin survives arbitrary simultaneous preactivation perturbations of RMS up to one, the displacement in the Gaussian energy metric is polynomial, and the population error vanishes.
- **Sufficiently large width.** With the same update rule, even $2^{cd}$ examples for a suitable constant $c>0$ leave expected test error at least 24%. The bound holds at any predetermined time and at convergence. The network interpolates the training set with probability approaching one as width tends to infinity. In this regime the sign is approximated by a halfspace in the training labels. Bounded independence prevents that halfspace from combining the clues reliably.

## Qualifications

The main model uses the [mean-field Gaussian initialization](../../neural-network-generalization/works-in-progress/training-stability/) with hidden variance $1/p$ and effective readout variance $1/m^2$ for $p$ inputs and width $m$. The data are ternary, with two long blocks of repeated coordinates, so $p=d+2d^{100}$. The stated separation is superpolynomial in $p$. A second model uses $p=d+1$ and unequal Gaussian variances, giving a separation exponential in $p$.

The learning rate multiplies all gradients in the raw coordinates. The effective readout is the raw readout divided by $\sqrt m$, so its effective step is the hidden step divided by $m$. The large first step is chosen for the smaller width. Whether a retuned training rule preserving feature learning at larger widths succeeds is a separate question. The theorem does not rule out such a transfer or data-dependent stopping.

The proof is conventional, without Lean verification. Run `bash build.sh` to rebuild the PDF.

## A positive transfer criterion

[Transfer by repeatability](source/repeatability.tex) treats hinge loss with a mean-field step proportional to actual width. Run the small network twice independently on the same data. Suppose with high probability both runs succeed and agree throughout training on exactly which examples violate unit margin, with some slack around the threshold. Then every larger width inherits a quantitative guarantee. The proof fixes those decisions, runs each neuron independently, and uses convexity of the test loss when averaging a random subset of neurons. Agreement on the final predictions alone would leave the intervening updates uncontrolled.
