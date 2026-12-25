# Reading and checking the Boolean learning results

[Overview](../README.md) · [PDF hashes and build checks](learnability-builds.json)

These are mathematical manuscripts. Other AI agents checked the central proofs, including the effects of reusing the training sample, the modified parity construction at ambient dimension equal to parity degree, and the finite-width sign obstruction. Finite examples test selected steps. The papers have no Lean formalization or human referee report.

## Why a one-step result can involve real feature learning

The [tanh theorem](../tanh-class/paper.pdf) allows a first step that grows polynomially in dimension in mean-field units. An initial neuron with parameters $v,a$ sees $u(x)=(x/\sqrt d,1)$. Its population input-weight update adds $\eta a G_f(v)$, where

$$
G_f(v)=\mathbb E_X[f(X)u(X)\operatorname{sech}^2(v^\top u(X))].
$$

In the criterion we replace $\eta a$ by a single reference random variable with a Cauchy law. [Changing densities](../tanh-class/source/characterization.tex) in both directions costs only polynomial factors at the required accuracy. The learner itself has independent Gaussian initialization. The low-degree truncation applies to $G_f$. The subsequent readout fit still uses the full labels.

**A loose polynomial for the modified parity.** In the [construction](../tanh-class/source/examples.tex), for each of $k$ thresholds a fraction of order $1/(d\sqrt k)$ of the neurons contributes. The resulting exact population comparison readout has RMS norm $O(k\sqrt{d\sqrt k})$. With $\eta=d^5$, the starting readout after the update can have norm $O(d^5)$. Thus $T=\lceil C d^{10}/\varepsilon\rceil$ readout steps suffice with slack in either loss. With $M=2+\eta+T$, the [finite-data estimate](../tanh-class/source/finite.tex) gives, for sufficiently large numerical constants,

$$
n,N\ \ge\ C' \big(d+1+\log((T+2)/\delta)\big) M^8/\varepsilon .
$$

The exponents reflect worst-case error propagation. This proves an asymptotic separation and gives little practical guidance for choosing widths or step sizes.

## Where to look for the converses

- [Literal sign error](../sign-learning/source/variance.tex). The proof conditions on the initial bias and on the component of one input row along the test point. The influence of this neuron has a term that the remaining averaged terms cannot cancel. This yields a lower bound at some polynomial widths beyond any proposed polynomial threshold. The statement permits a different outcome at specially chosen finite sizes.
- [One shared direction](../learned-score/source/analysis.tex). At each fixed value of the score, random initial input weights have little power on high-degree parities. Interpolation on a grid of score values gives a common set of low-degree terms.
- [ReLU](../relu-class/source/profiles.tex). The profile restrictions come from positive homogeneity. In particular a function of two arbitrary projections would be too broad a class.
- [Fixed latent dimension](../junta-class/source/limit.tex). Each feature step can only distinguish points separated by the next projection list. [The converse to that restriction](../junta-class/source/separation.tex) uses an independence argument to show full rank across cells. Its conditioning can deteriorate with the number of relevant bits.
- [Growing latent dimension](../tree-class/source/lower.tex). Gaussian averaging and approximation by products of previous projections constrain ordinary gradient descent. The [bounded-time extension](../tree-class/source/time.tex) approximates adaptive schedules by a finite set of schedules. The matching [construction](../tree-class/source/positive.tex) uses paired neurons and new Gaussian combinations of earlier rows.

## Reproduction

Run `bash build.sh` inside each paper directory to rebuild with pdfLaTeX. The recorded builds used temporary copies and compared the extracted PDF text with the checked-in versions. They also checked the author metadata, alphabetical-order footnote, unresolved references and LaTeX warnings.

From each paper directory run `python3 verification/check.py` with Python 3.10 or later. The sign paper requires NumPy. For the complete four-bit enumeration add `--all-four` in the junta directory.

| Paper | What the script checks |
| --- | --- |
| [Tanh](../tanh-class/verification/check.txt) | Walsh eigenvalue bounds, central levels, overlaps and exact reconstruction of odd profiles |
| [Sign](../sign-learning/verification/check.txt) | Exact majority singular value blocks and 36 finite differences of the trained-score derivative using an atomic initialization law |
| [Learned score](../learned-score/verification/check.txt) | Equality of first moments, reconstruction and weighted parity correlations |
| [ReLU](../relu-class/verification/check.txt) | Hamming-level identities, homogeneous splines and projection cancellation |
| [Juntas](../junta-class/verification/results.txt) | Agreement between two partition algorithms and comparison with the merged-staircase property on every four-bit rule |
| [Trees](../tree-class/verification/results.txt) | Exact conditional errors on a hierarchy of examples and finite differences of the paired neuron update |
