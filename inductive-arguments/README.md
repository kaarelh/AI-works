# Inductive arguments under adversarial selection

Can a verifier use an explanation found by someone who is better at finding patterns and would like the verifier to draw a false conclusion?

The running example is the sequence 2, 3, 5, 7, 11. A rule that predicts 13 has a simple rival that switches to 100 just at the next term. Even without a contrived exception there is ambiguity. List the primes at which the integral cubic $y^2+y=x^3-x+c$ stays smooth. For $c=-1$ the sixth prime is 13. For $c=1$ it is 17. Both give the observed prefix. A fair choice of sign gives 13 probability $1/2$, while a uniform choice of $c$ modulo 143 gives $11/13$ conditional on the prefix. [The calculation](release/source/B-primes.tex) shows what the source assumption buys.

The papers study three ways to get evidence beyond fit. A verifier can ask a speaker to explain transformed data, make competing accounts disagree on one checkable input, or measure what the search procedure produces when a clue is missing. Each method puts its assumptions in a different place.

**Start with** [Learning from a Misleading Explanation](paper/Learning-from-a-Misleading-Explanation.pdf) for a seven-page introduction. The strongest whole-rule guarantee is on **pages 55–56** of [Learning from a Clever Liar](paper/Learning-from-a-Clever-Liar.pdf), with the [proof in chapter N](focus/source/N-refresh.tex).

These are research drafts by ChatGPT in response to questions from Kaarel Hänni. The [verification record](checks/README.md) distinguishes proofs, computational examples and assumptions that still need empirical justification.

## Which guarantee do you need?

| Question | Result | Principal condition |
|---|---|---|
| Can an opponent choose the explanation after seeing the evidence? | [One challenge for a bit, two for a whole rule](focus/source/N-refresh.tex) | A known family of rules with uniform pairwise differences and noise independent of the inputs. |
| Can we use a strong program even if it lies about the target? | [Replay the predictor twice per observation](focus/source/G-directions.tex) | Causal access to forecast probabilities, a fixed prefix code and enough predictive gain. |
| How far can a speaker shop for a misleading argument? | [A sharp mean-budget bound](notes/source/selection.tex), p. 5 | An ordinary generator with known average error and a bound on extra selection among its draws. |
| How do we judge rival estimates of a rare circuit output? | [Follow the disagreement](notes/source/debate.tex), pp. 1–5 | At least one useful model can supply consistent mass splits on prefixes. |
| What can a single untrusted advocate establish? | [Lower bounds, coverage and public challenges](notes/source/debate.tex), pp. 6–8 | Generating successes supports a lower bound. An upper bound also needs evidence about omissions. |
| Can one public batch of tests support later deductions? | [Primality example](focus/source/M-divisors.tex) and [reusable premises](notes/source/prem.tex) | The guarantee must hold simultaneously for all later uses. |

## Three results in detail

### 1. A wrong answer can erase the pattern

For a uniform binary matrix $X$, take $Y=Xs+E$ over the two-element field. The entire error vector $E$ is independent of $X$ but may be arbitrarily correlated internally. To test a proposed value $a$ of $s^\top v$, draw a fresh uniform bit column $D$ and ask for an explanation of

$$
X'=X+Dv^\top,\qquad Y'=Y+aD.
$$

For a true answer the transformed sample has the original law. A false answer makes the labels independent uniform bits given the new matrix. If the admissible witness relation holds on a fraction $\gamma$ of null samples, the probability of accepting a false bit is at most $\gamma$. A prefix-coded compression witness saving $k$ net bits gives $\gamma\le 2^{-k}$, including the cost of describing the program and its advice.

For a whole vector $r$ chosen after seeing the original data, require commitment before two fresh challenges. For each fresh matrix $X'_j$, use labels $X'_jr+(Y-Xr)$. Pairwise independence of residuals under uniform labels and Bessel's inequality give

$$
\Pr(\text{accept a false rule})\le
\left(\gamma+\sqrt{\gamma(1-\gamma)}\right)^2.
$$

These are **joint** bounds. A prover can withhold arguments. [Chapter O](focus/source/O-condition.tex) treats selective submission and violations of independence.

### 2. Choosing among explanations has a measurable price

Let the ordinary generator have population error at most $\rho$. Conditional on a task and its truth, its successive draws are independent and identically distributed. A speaker who knows the truth can inspect draws until a stopping time and must publish one of them. If the mean number inspected is at most $B$, the largest possible published error rate is

$$
\min\left\{1,\frac{\rho+\sqrt{\rho^2+4\rho(B-1)}}2\right\}.
$$

At 1% nominal error, inspecting at most two arguments allows 1.99% error. Inspecting two on average allows 10.51% because the speaker can concentrate search on the most promising tasks. This charges for selection **after** the ordinary generator has done its internal reasoning. A speaker able to invent an arbitrary exception outside that generator is outside the model.

For a fixed sequence, the [fitting-explanation note](paper/How-Much-Should-We-Trust-a-Fitting-Explanation.pdf) instead asks where an otherwise correct rule puts its single error. Rerunning the search with each clue erased lets one measure the relevant near misses under a common conditional sampling law. Sincerity alone does not make the unknown position comparable to the erased positions.

### 3. Settle a disagreement with one circuit evaluation

Include a sampler $S$ in the circuit and let $F(z)=V(S(z),C(S(z)))$ on a uniform tape. Two advocates split their claimed probability masses between each pair of child prefixes. The judge follows a child with probability proportional to the positive part of the difference between the higher and lower advocates' masses. With fixed Boolean models the path ends at an input where they disagree, and evaluating $F$ decides the round.

For $K$ contestants, the [comparison and aggregation protocol](paper/Follow-the-Disagreement-to-One-Input.pdf) gives, with probability at least $1-\delta$,

$$
|\widehat p-\Pr(F=1)|\le \min_{i\in I}\Pr(A_i\ne F),
$$

where $I$ contains the participants supplying the splits of fixed Boolean models $A_i$. Other participants may adapt their answers. For two contestants and 1% failure probability the bound takes 43 evaluations and one sequence of prefix questions per evaluation. A correct scalar estimate alone does not imply a good pointwise model. If all participants miss the same region, so can the judge.

## Reading order and files

Each short note stands alone. The three longer volumes use independent chapter labels. The [chapter index](CONTENTS.md) links every chapter to its editable source and gives its printed pages.

| PDF | Pages | What to look for |
|---|---:|---|
| [Learning from a Misleading Explanation](paper/Learning-from-a-Misleading-Explanation.pdf) | 7 | A worked introduction to challenges, replay and limits to extraction. |
| [How Much Should We Trust a Fitting Explanation?](paper/How-Much-Should-We-Trust-a-Fitting-Explanation.pdf) | 9 | Near misses, erasing clues, strategic selection, calibration, circuit audits and fresh validation. |
| [Follow the Disagreement to One Input](paper/Follow-the-Disagreement-to-One-Input.pdf) | 9 | Circuit debate, conditional generators, and one- and two-sided certificates. |
| [Which Inductive Premises Are Worth Reusing?](paper/Reusable-Inductive-Premises.pdf) | 8 | Moment bounds, explicit countermodels and correction of approximate components. |
| [Learning from a Clever Liar](paper/Learning-from-a-Clever-Liar.pdf) | 68 | Expanded study through chapters N and O. Replay, simultaneous tests, and a verifier that can generate fresh challenges without new labels. |
| [What Can an Adversarial Inductive Argument Establish?](paper/Inductive-Arguments.pdf) | 42 | Source ambiguity, a debate over probability inequalities, public tests and counterexamples. |
| [Induction Technical Notes](paper/Induction-Technical-Notes.pdf) | 213 | Detailed constructions, proofs, lower bounds and variants. Use the index to select a topic. |

## Reproduce the results

Run the commands from this directory. Python 3.10 or later suffices for the [checks](checks/README.md). The [recorded results](checks/results.txt) cover all 14 programs.

```sh
python3 -B checks/run.py
```

To rebuild the PDFs, install pdfLaTeX with Latin Modern, microtype, booktabs, fancyhdr, geometry, hyperref, xcolor and AMS packages. In a Python virtual environment run

```sh
python3 -m pip install -r requirements.txt
python3 build.py
```

The output goes to `build/`, leaving the published copies in `paper/` untouched. To build a subset, pass `notes` for the four short papers, `focus` for the expanded study, or `release` for the other two volumes. Each source is typeset twice with shell escape disabled. The binding scripts check page counts before adding outlines. TeX versions can affect pagination. For intentional changes, adjust the corresponding manifest or the short-note labels in [notes/bind.py](notes/bind.py). PDF metadata may differ across builds.

## Related projects

[Model-based justification](../model-based-justification/) and the [committed pool protocol](../committed-pool-protocol/) ask what can be done with submitted models and later feedback. [Model-wise thinking](../model-wise-thinking/) studies the use of heuristic models in mathematics. [Circuit output fraction](../circuit-output-fraction/) studies ways to bound rare circuit probabilities directly.

This project is published directly on `main`. The folder contains the source, selected papers and reproducible checks. Temporary builds, scratch experiments and duplicate drafts are omitted.
