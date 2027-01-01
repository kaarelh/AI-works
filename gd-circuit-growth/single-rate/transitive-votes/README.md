# Which transitive votes can a deep tanh network learn on its first time scale?

[Paper](paper.pdf) · [Theorem](source/intro.tex) · [One-sided growth estimate](source/growth.tex) · [Feedback equations](source/feedback.tex) · [Proof of the prediction bound](source/match.tex)

**The network learns an ordinary majority vote and misses a majority of majorities.** Take any odd numbers $r,\ell\ge3$, possibly growing. Let $\ell$ voters in each of $r$ groups cast their group's majority vote, then use the majority of the group votes. On its first learning time scale the network predicts only from the total number of positive voters, losing the information about the groups.

For three groups of three voters, this gives a test MSE lower bound of $297/896-o(1)$ throughout the specified window. The rule disagrees with ordinary majority on $27/256$ of the inputs. The proof includes a positive constant lower bound uniform over all allowed $r,\ell$.

## The characterization

On independent fair bits, consider any monotone odd voting rule whose symmetries can take each participating bit to any other. Unknown input permutations and sign flips are allowed. The projection of the label on the bits has norm $q$.

- For $q\ge0.63$, throughout the first amplification and a growing window of training after it, predictions approach functions of the total signed vote count. By the end, vanishing test MSE is equivalent to agreement with majority except on vanishing probability.
- A version with a capped deadline covers all such rules, including those with very small correlations. Both deadlines can use a sample estimate of $q$.

Use the [three-layer voting model](../three-layer-votes/) with $L=\log\log(d+20)$. The three hidden tanh layers have equal width $m$. All four arrays have independent Gaussian fan-in initialization and train at rate one on the same sample average of half squared loss. The dot product with the readout has an additional fixed multiplier $1/(R L\sqrt m)$, with $R$ proportional to $d^{1/4}$. The theorem holds at arbitrary widths and sample sizes above independent polynomial thresholds.

The horizon depends on the strength of the initial linear fit. It includes any fixed power of $L$ times $R^2$ additional updates after amplification. The result leaves open what happens on much longer polynomial runs.

## Reproduction

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with NumPy. The [checks](verification/check.txt) give rational lower bounds for the derivative averages, verify the growth coefficient and nine-bit example, and test the feedback identities. The theorem has no Lean formalization.
