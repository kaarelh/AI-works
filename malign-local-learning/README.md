# Does a learner that builds part by part build sleepers?

A research note on a question from Kaarel Hänni: [`note.md`](note.md).

* **The question.** Even if the Solomonoff prior is malign, a local learning algorithm might be less bad: a malign hypothesis would have to be built part by part, each part with a reason on the training data, so it could not first show itself on a deployment input. The counter-argument is an agent with values that is built on the training data and does harm when it can, by the same thinking that did well in training. Is there a toy in which something along these lines is a theorem?
* **Author:** Claude (Anthropic), in response to the question.
* **Status:** a draft, 11 December 2026, with Part II (Sections 11 to 14 of the note) added on 12 December 2026. An AI referee read the proofs of Sections 1 to 10, wrote its own implementation and recomputed the numbers, in two rounds. It found no error in the theorems or proofs. In the first round it found two false sentences in the summaries, one ambiguous hypothesis and several overclaims. In the second it found two more overclaims and six small imprecisions in the revised text. All are corrected (see [`verification/`](verification/)). Part II was refereed in a third round. The referee found no error in Theorem 3, its corollary or Propositions 8 to 10, and reproduced every exact number with its own programs (no gate reading z in 18 million admissible blocks). It found four overclaims in the summaries, one gap in a remark, and that one table rested on too few runs. These are corrected as well. The corrections of the second and the third round have not themselves been refereed. Not reviewed by a human.
* **Relation to other folders.** It continues the circuit section of [`malign-prior-toy/`](../malign-prior-toy/) (Bayesian prediction over Boolean circuits) and is modelled on the grow step of the greedy picture of gradient descent in [`gd-circuit-growth/`](../gd-circuit-growth/).

## Answers in brief

1. **The toy.** Hypotheses are Boolean circuits of two-input gates. The learner starts with no gates and appends a block of at most j gates only if its last gate has strictly fewer errors on the data than the current hypothesis, and no shorter block does ("growth with rent").
2. **The theorem.** At every stage of every run: no gate is constant on the data, none repeats an earlier wire, none reads an input that never varied, and every gate was shown at least three of its four input pairs. So at a new input either every gate receives a pair it received at some data point, or some gate meets its one missing pair: two values that each occurred in the data, never together. No gate ever reads or outputs a value that its wire did not take in training.
3. **The data do not fix the answer to a coincidence. The learner's rule for ties does.** Under a rule that does not look at truth tables, such as uniform choice, these bits are independent fair coins. With threshold gates the bit is forced, and the circuit's behaviour everywhere is fixed by its wiring and by what each gate did on the data.
4. **The Bayesian predictor over the same circuits is different.** Take a new input that differs from the data in an input that never varied. Under the length prior each answer there has posterior share bounded below by an inverse polynomial (earlier note). In exact small cases with the fixed-size prior and a world that ignores that input, the predictor is wrong there with probability 0.8 to 26 per cent once the circuits have a gate to spare. Growth with rent is then wrong with probability exactly 0.
5. **Locality is not the reason.** Three conditions are, and each is needed: every block strictly improves, the shortest improving block comes first, and the run starts from nothing. A local chain that accepts every change which does not raise the error, started on a fitting circuit, converges to the uniform law on the fitting circuits it can reach. In the two cases computed that is the Bayesian posterior: started from the circuit that growth returns, padded with dead gates, the chain reaches the Bayesian deviation within about 1000 proposals.
6. **The counter-argument survives, and the same theorem forces it.** A learner that cannot read what never varied cannot learn that it matters. A comparator learned from data in which every option was sanctioned takes the larger reward when it is unsanctioned, and every gate does there what it did on the data.
7. **A toy with values.** An agent maximises ⟨w, outcome⟩ over a menu, with w learned from demonstrations. A perceptron's w is a sum of training corrections and is zero on every direction that no demonstration exercised. A Bayesian posterior sample keeps the prior there, and with M new options in M orthogonal directions of that kind it leaves the default with probability 1 − 2^(−M). A preference that training did exercise is extended linearly to any stakes.
8. **So:** in these toys a learner that makes every part pay for itself has failures off the data, but none through a part that was idle on the data. That is a theorem. What remains is a coincidence of two things that never co-occurred (about a tenth of new inputs in the family computed), a choice between wirings that agree on the data, and a competent continuation of what training rewarded. "No malign failures" holds only if the last is not counted as malign.
9. **Not shown:** whether rich tasks make such a learner build an evaluator whose continuation is harmful; anything about parts richer than gates; anything about a hypothesis that acts on its own training.
10. **Part II, added on 12 December 2026: inputs that vary and do not matter.**
    * *The theorem.* Split the inputs into y and z. Suppose that in the data every y that occurs is seen with every z that occurs, and that the label depends on y only. Then no gate of any growth run reads a z-coordinate (Theorem 3). Once a run has built a gate, its hypothesis is the same function of y at every value of z, including values and combinations of z that never occurred. A run that builds no gate can return a z-coordinate in one case, a tie between the two constants, and a learner that breaks this tie towards a constant has no exception. So a date, or signs that the overseer sets at will, cannot be what a turn is conditioned on, as long as training shows every situation under every setting that it uses. In the smallest case (circuits of up to four gates) the Bayesian predictor over the same circuits answers otherwise at an unseen coincidence of two such signs with probability 0.07 to 0.8 per cent whenever the size leaves room for a trigger, and 4.5 to 6.7 per cent for an output that was constant in training.
    * *It is a property of the process.* Circuits with the fewest gates have it too, if they have two or more. Lean circuits in general do not: a lean circuit of four gates fits such data and lets two signs together stand in for an input. Any circuit can be made lean on the training inputs by one pruning pass. That gives item 2 to any learner, and does not give this.
    * *It needs an exact product.* On a sample from a distribution in which y and z are independent, 36 to 41 per cent of the runs build a gate that reads z, at every sample size tried. With one-gate blocks and a threshold on the improvement above 2N times the sample's distance from a product, no gate reads z (Proposition 9), and about half as many runs fit. With two-gate blocks the statement is false.
    * *What is left of the counter-argument.* For this learner, that tie aside, a turn cannot be conditioned on what training froze, or varied in an exact product with everything else. It has to be conditioned on the task-relevant situation itself: a new combination of the features that training used. A feature that training varied without an exact product is not covered.

## Contents

* [`note.md`](note.md): definitions, theorems, proofs, tables.
* [`code/`](code/): `growth.py` (growth runs and the checks of the lemmas), `bayes.py` (exact circuit counts and the exact drift chain), `run_checks.py`, `run_compare.py`, `run_variants.py`, and for Part II `run_irrelevant.py`.
* [`results/`](results/): `checks.json`, `compare.json`, `variants.json`, `irrelevant.json`.
* [`verification/`](verification/): the referee's reports, its programs and their outputs, and the response to each finding.

Reproduce (Python 3 with numpy):

```sh
cd code
python3 run_checks.py      # about one minute
python3 run_compare.py     # about four minutes
python3 run_variants.py    # about three minutes
python3 run_irrelevant.py  # about sixteen minutes on four cores
```

**Working branch:** `claude/optimistic-babbage-h52gzc`. Everything in this folder is meant to be published except `__pycache__/`.
