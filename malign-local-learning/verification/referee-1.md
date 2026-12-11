# Referee report 1 on "Does a learner that builds part by part build sleepers?"

Referee: Claude (an AI referee, separate from the author's session). 11 December 2026.

**What was reviewed.** `note.md` (41 231 bytes, md5 `e27174e8…`), `README.md` (md5 `11e44b77…`), `code/growth.py`, `code/bayes.py`, `code/run_checks.py`, `code/run_compare.py`, `results/checks.json`, `results/compare.json`, and Section 7 of `malign-prior-toy/paper/` where the note cites it. During the review `results/compare.json` was regenerated (it gained the part `F_small_examples`; the numbers I had read did not change), and `code/run_variants.py` with `results/variants.json` appeared. The note does not mention those two files, and this report does not cover them. At 11:41, after the findings below were written, `code/growth.py`, `code/bayes.py` and `code/run_variants.py` were changed again, not by me. The findings describe the versions before that change. Of the new versions I read only the function `check_block` and the docstring of `bayes.py` (see finding 20). `results/checks.json` (10:23) and `results/compare.json` (10:32) are older than the present code.

**Programs.** Everything I computed is in [`referee-1/`](referee-1/), with outputs in [`referee-1/results/`](referee-1/results/). The implementation (`rg.py`, `stage.py`, `bayes_ref.py`) is written from Section 1 of the note and does not import the note's code. One script, `note_code_other_seeds.py`, does run the note's `growth.py`, only to see how one of its numbers varies with the seed (finding 9).

## Verdict

The mathematics of the circuit toy is correct. I found no error in the proofs of Lemma 1, Lemma 2, Theorem 1, Proposition 3(b), Propositions 4, 5, 6 as stated, the claims of Section 4.3, Theorem 2 or Proposition 7. My own implementation found no violation of Lemma 1 (a), (b), (c), Lemma 2 or Theorem 1 in about 20 million checks of admissible blocks (counted with repetition across runs), which include every stage that any run can reach on every data set with k = 3 at leap 3, a regime the note's code does not visit. Every number I recomputed agrees, with one exception that is a matter of the seed (finding 9). The problems are in sentences around the theorems. Two are false as written: the summary of Proposition 5 (finding 1) and the sentence that concludes Section 4.1 (finding 2). The hypothesis of Proposition 3(a) is ambiguous, and under its literal reading the statement fails (finding 3). Several sentences in "Answers in brief", in Section 8 and in the README claim more than Theorem 1 gives (findings 4 to 8), and three descriptions of the earlier note are inaccurate (findings 11 to 13). None of this touches the main results, and each has a short repair.

## Findings

Labels: ERROR (a false statement or an invalid step), GAP (true as far as I can tell, not proved as written), OVERCLAIM, NUMBER (does not reproduce), MINOR.

Inputs are written as bit strings x₁x₂x₃ unless a script's convention is named.

### 1. ERROR. The summary of Proposition 5 describes a different learner

> "*Shortest block first.* A learner that takes any improving block of j gates returns, in one step, a sample from the Bayesian posterior on circuits of size j." (Answers in brief, item 6)

Proposition 5 is about a learner that picks uniformly among the j-gate blocks of *least error*, and it is correct. A learner that takes any *improving* block samples the circuits with error below L₀, and these fit only when L₀ = 1.

* Example (`extras2.py improving`): world x₁ ⊕ x₂, k = 3, x₃ frozen, L₀ = 2. There are 2576 improving lists of two gates, and 464 of them fit (29/161). Uniform over the improving lists, the answer at 111 is wrong with probability 6/23. Under the posterior it is 3/29.
* In the first row of Table 1, L₀ = 1, so the two learners coincide there. That is why the value 1/11 in Section 4.2 is right.

Accurate: "A learner that picks uniformly among the blocks of j gates with the least error returns in one step a sample from the Bayesian posterior on circuits of size j, when a circuit of j gates fits."

### 2. ERROR. The zero-temperature chain is not the Bayesian predictor in general

> "So a local learner that accepts neutral changes, run long enough, is the Bayesian predictor, and Table 1 applies to it." (Section 4.1)

> "A local chain that also accepts changes which leave the error unchanged has the Bayesian posterior as its stationary distribution." (Answers in brief, item 6)

> "A local chain that accepts neutral changes converges to the Bayesian posterior" (README, item 5)

Proposition 4 does not give this. Part (a) is for β < ∞, where the stationary law is the Gibbs law. That law tends to the posterior as β → ∞, so the sentences are right for a chain that also accepts worsening changes with a small probability, in the limit of long runs first and large β second. A chain that accepts neutral changes and rejects worsening ones is β = ∞, and for it part (b) gives only the uniform law on each *communicating class* of fitting circuits. The chain started on a fitting circuit converges to the posterior only if the fitting circuits form one class, and that is not proved. It is false at the least size:

* k = 3, s = 2, every distinct data set with a proper set of data points (`class_search.py`). Of the 1864 data sets for which two gates are the least size, all 1864 have more than one class, and in 800 of them some class predicts differently from the posterior off the data. Example: data points 000, 100, 110, 001 with labels 0, 1, 0, 1. There are 80 fitting circuits in 6 classes. The posterior answers 1 at 010 with probability 3/5. One class of 8 circuits answers 1 there with probability 1.
* Parity of three inputs on all 8 points at s = 2: 24 fitting circuits in 6 classes. (x₁ ∧ x₂) ⊕ x₃ with k = 4, x₄ frozen, s = 2 (a cell of Table 1): 8 fitting circuits in 2 classes.
* With a gate to spare I found one class in every case I tried: all 4232 data sets with k = 3 for which one gate or none suffices, at s = 2; parity of three at s = 3; the AND family at s = 3; and the note's two cases (528 and 214 336 circuits, confirmed).

So the two computed cases of Section 4.1 are right, and the general sentence is not. Accurate: "For β = ∞ the chain started on a fitting circuit converges to the uniform law on that circuit's communicating class. In the two cases computed, and in every case with a gate to spare that the referee tried, the fitting circuits form one class, and the limit is the Bayesian posterior. At the least size they do not."

A related omission in the summaries:

> "Started from the circuit that growth returns, it reaches the Bayesian deviation (9.1 and 13.9 per cent in the two cases computed) within about 1000 proposals." (Answers in brief, item 6; README, item 5)

The chain runs on circuits of size 2 and 3, and growth returns one gate. The start is that gate after one or two dead gates, as Section 4.1 says. On circuits of size 1 the same chain has deviation 0 for ever. The summaries should say "padded with one or two dead gates".

### 3. GAP. Proposition 3(a): the hypothesis does not say what the proof uses

> "Let the learner's choice depend on a block only through the values of its gates on I. The uniform learner is of this kind. Then, given the pointers and the exercised entries of the circuit it returns, the unexercised entries are independent fair coins."

The proof needs the probability of a run to be unchanged when one unexercised entry is flipped anywhere in the run. The hypothesis constrains how the choice depends on the *candidate block*. It says nothing about how the choice depends on the *circuit built so far*, and that circuit has unexercised entries too.

* Counterexample under the literal reading (`extras.py history`). Data points 000, 100, 010, 110, 101, 011 with labels 1, 0, 0, 1, 1, 1. L₀ = 2. An admissible first block is g₁ = NOR(x₁, x₂), g₂ = XOR(x₃, g₁), with error 1. The pair (1, 1) is missing at g₂, so OR in place of XOR is admissible too. At the second stage there are 56 admissible two-gate blocks with 8 different tuples of values on I. Rule: if the entry of g₂ is the inclusive one, take a block with the largest tuple, otherwise one with the smallest. This rule looks at each candidate block only through its values on I. The pointers and exercised entries of the returned circuit then determine the unexercised entry of g₂.
* For the uniform learner the statement and its proof are correct. I confirmed it exactly: all runs with their probabilities, on all 80 data sets with k = 2 and on 6526 of the 6560 data sets with k = 3, at leap 2 (646 436 runs, 479 540 classes of equal pointers and exercised entries) and leap 3 (949 988 runs, 718 580 classes). In every class the unexercised entries are uniform on {0,1}^r.

Repair: "Let the probability with which the learner picks a block depend on the current circuit and on the block only through their pointers and the values of their gates on I."

### 4. OVERCLAIM. "Nowhere to carry it except in coincidence bits"

> "A hypothesis that predicts well in order to deviate later must carry the deviation somewhere, and in a lean circuit there is nowhere to carry it except in coincidence bits." (Section 8)

> "The toys show that this is the only route left and that it is taken in a small example." (Section 8, Not shown)

Read literally the first sentence is false. A lean circuit can disagree with the world at a precedented input, with no unexercised entry anywhere.

* Example (`extras.py carry`): k = 3, data points 000, 110, 001, 111 (x₁ = x₂ on the data), world x₁ ∧ x₃. L₀ = 1 and there are four admissible blocks: AND of x₃ with x₁, and AND of x₃ with x₂, each in two pointer orders. All fit, every gate sees all four pairs, and every input is of type (P). The two that read x₂ answer 0 at 101, where the world answers 1, and 1 at 011, where the world answers 0. The uniform learner is wrong there with probability 1/2.

The note says this itself in Section 5 ("Within type (P) there is one more source of disagreement between runs"). The summary sentences drop it. What Theorem 1 supports: a deviation of a lean circuit is carried either by an unexercised entry or by pointers and exercised entries, and the second kind is fixed by the learner's choice among blocks that are equal on the data. The toys do not show that every type-(P) failure is an evaluator continuing what it did. They show that it is a composition of gate steps each of which occurred at some data point.

### 5. OVERCLAIM. "Not chosen by anything"

> "**The coincidence bits are not chosen by anything.** Under uniform tie-breaking they are independent fair coins." (Answers in brief, item 4)

> "the circuit's answer to a coincidence is a bit that nothing aimed." (Section 8)

> "**The answer to a coincidence is one bit that nothing aimed.**" (README, item 3)

The data do not choose them. The learner's rule does, and Definition 1 allows any rule. Proposition 3(a) covers rules that cannot see the tables. For other rules the bits are whatever the rule prefers.

* `extras.py rule`: on 1500 data sets with k = 3, the uniform learner makes 196 of 369 three-pair gates exclusive. A learner that takes an admissible block with the most XOR and XNOR tables makes 362 of 362 exclusive.

Accurate: "The data do not determine the coincidence bits. Under a rule that does not look at truth tables, such as the uniform one, they are independent fair coins. A rule that prefers some tables sets them."

### 6. OVERCLAIM. "A wire", "no part of the circuit"

> "What cannot happen: a wire takes a value it never took on the data. No part of the circuit does anything at deployment that it did not do in training." (Answers in brief, item 3)

> "No wire ever takes a value it did not take in training." (README, item 2)

> "returns a circuit in which no wire does at a new input anything it did not do on the data." (Section 8)

Three things are wrong with the wording.

* By the note's definition the inputs are wires. A frozen input takes a new value at every input that differs from the data in it. Theorem 1(a) is about wires that a gate points to.
* In case (C) a gate receives a pair it never received and applies an entry it never applied. That is a part doing something it did not do in training, and the same item of the summary has just described it.
* The precedent is per gate. In case (P) the joint values of three or more wires can be a combination that occurred at no data point.

Accurate: "No gate reads or outputs a value that its wire did not take on the data. What can be new at a gate is the pair of the two values it reads."

### 7. OVERCLAIM. "None out of the blue is a theorem"

> "So 'failures off the data, but none out of the blue' is a theorem here." (Answers in brief, item 9; README, item 8 in other words)

This is a theorem only with "out of the blue" defined as "through a wire that was constant on the data". Section 8 says so ("in the sense of Theorem 1(a)"); the summaries do not. A type-(C) failure is a first-time event at deployment whose outcome the data did not fix, and it is not rare: about 10 per cent of off-data inputs in the note's k = 3 family, and 13 per cent when each distinct data set is counted once (finding 10). The qualifier belongs in the summary sentence.

### 8. MINOR. "Each is needed": the evidence for strict improvement is indirect

> "**Being local is not what does it. Three conditions do, and each is needed** (Section 4)."

The claim is true. For "shortest block first" (the negative control) and "starting from nothing" (Section 4.3) the note drops exactly one condition of Definition 1. For "strict improvement" it changes the learner: a fixed-size replacement chain on padded circuits. A direct example is immediate and would be cleaner.

* `extras.py nonstrict`: world x₁ ∧ x₂, k = 3, x₃ frozen, Definition 1 with "≤" in place of "<". At the first stage 66 one-gate blocks are admissible in place of 2. Of these, 62 violate Lemma 1 or Lemma 2, 40 read x₃, and 28 compute a function that depends on x₃.

### 9. NUMBER. The 89.9 / 10.1 split is the low tail of its own distribution

> "of the 260 096 inputs off the data, 89.9 per cent are precedented and 10.1 per cent are coincidences." (Section 2)

* The counts 65 024 and 260 096 are right.
* The note's code with its seed 11 gives 26 260 coincidences (10.096 per cent). I reproduced that figure by running the note's code.
* My own implementation, 45 seeds: 26 325 to 26 606, mean 26 448, standard deviation 66.
* The note's code with 23 other seeds: 26 344 to 26 592, mean 26 478, standard deviation 64.

The two implementations agree with each other. The note's seed gives the lowest of the 69 values, about 3 standard deviations below either mean. The expected share is about 10.17 per cent, which rounds to 10.2. Quote "89.8 and 10.2 per cent", or give the range over a few seeds.

### 10. MINOR. Two counts of "data sets" are counts with repetition

> "On all 65 024 data sets with k = 3 (every target, every nonempty proper set of data points)" (Section 2)

A data set is (I, f\*|I). There are 3⁸ − 1 − 2⁸ = 6304 with I nonempty and proper. The 65 024 are pairs (I, target on all 8 inputs), so each data set is run 2^(8−|I|) times. That weights small I. With one weight per distinct data set the share of coincidences is 13.2 per cent (23 166 of 174 880, ten runs each, `results/lemmas_k3_leap2.json`).

> "on 40 data sets with k = 3 and x₃ frozen for which a single gate improves on h₀ … Of 33 408 such lists" (Section 4.2)

The 60 random targets give only 16 labellings of the four data points, and the 40 that qualify are 10 distinct data sets drawn repeatedly. I reproduced 33 408, 28 576, 16 384 and 4608 exactly by replaying the note's random stream with my own checks. On the 10 distinct data sets there are 9376 lists, and the shares are 85.7, 49.1 and 13.8 per cent. The quoted percentages stand. The text should say "the 10 data sets" or "40 draws".

### 11. OVERCLAIM. The earlier note argues, and does not show, that the program-side effects return

> "(programs, or a circuit iterated as a recurrence, where the earlier note shows the program-side effects return)" (Section 8, Not shown)

Section 7 of the earlier note proves a containment statement for recurrent cells and then says: "The rest of this subsection is argued and not proved", and later "This is argued for recurrence". Accurate: "where the earlier note argues that the program-side effects return".

### 12. OVERCLAIM. The earlier note's open problem

> "The earlier note's open problem on minimum circuits asked for a search of exactly this kind and could not state it for circuits. Here it can be stated: Bayesian agents have it, with probability 1 − 2^(−M) in (d), and perceptron agents do not." (Section 6)

The open problem asks for data sets on which most *minimum-size circuits* give an answer produced by wires that compute a search for an objective the data do not determine. In the values toy every agent is an argmax by definition, for the perceptron as much as for the Bayesian sample. Nothing is learned that searches. What Theorem 2 adds is a setting in which "an objective that the data do not determine" has a definition (the component Qw), and a learner for which that component is zero. It does not state or answer the open problem. "Of exactly this kind" should go.

### 13. MINOR. Other descriptions of the earlier note

> "That section proved that a minimum-size circuit has no wire that is constant on the data" (introduction)

The earlier theorem needs s_D ≥ 2 and says: no gate is constant on I, and no pointer goes to a frozen input. A frozen input is a wire that is constant on the data. The exception at s_D = 1 matters in this note (row 3 of Table 1), so the condition should be in the sentence. Section 8 does state it.

> "As in the earlier note (Section 7.1). Fix k ≥ 1 inputs" (Section 1)

The earlier definition has k ≥ 2.

> "The circuits of this form have a posterior share bounded below by a product of one factor per appended gate, each of the order of 1/(16·(number of wires)²), and half that under the length prior." (Section 3)

The earlier bound has one more factor: the posterior share of the circuits of size at most σ₀ (and a ratio of prior weights), or 1 − ε under the length prior.

The remaining descriptions are accurate: the wrapper, the never-varied-bit bound and its s₀, the four rows of the earlier table (identical to four decimals), the exception at s_D = 1 (4 of 14), the two-sidedness of the minimum-circuit theorem, and "Lemma 1(a) for minimum-size circuits".

### 14. MINOR. "Exactly 0" needs its condition

> "For growth with rent it is exactly 0 (Table 1)." (Answers in brief, item 5; README, item 4)

It is 0 for a world that ignores the never-varied input, in a run that fits. For a world that depends on that input it is 1 (Proposition 6), where the Bayesian predictor's is below 1 with a gate to spare (0.81 to 0.91 in the last row of the earlier note's table). Item 7 of the summary says this. Item 5 should carry "for a world that ignores that input". The README also omits that the lower bound is for the length prior and the exact values for the fixed-size prior.

For Table 1 the value 0 is exact and not only observed. Every reachable end state of every run fits in all five rows (`quoted_numbers.py small`).

### 15. MINOR. The perceptron agent stays only by the tie rule

> "The perceptron agent and the least-norm agent keep it." (Theorem 2(d)); "The perceptron agent stays." (Answers in brief, item 8)

Correct as stated, because ties go to the default. The agent is indifferent among all M + 1 options. In exact arithmetic (`extras.py perceptron`) all scores are equal, and with the default listed last the same agent picks the option listed first. Say "is indifferent, and by the tie rule keeps the default".

### 16. MINOR. The counter-argument bullet of Section 6

> "Then V contains the first coordinate and not the second, and w is a positive multiple of the first."

This needs the options of each demonstration to differ in reward only, for example outcomes with just these two coordinates. With other coordinates varying, V need not contain e₁ and w is not a multiple of it.

> "So does almost every Bayesian sample"

With the indicator likelihood and a new option that differs from the default by (R, −1) in (reward, sanctioned), the posterior probability of refusing is arctan(1/R)/π: 25 per cent at R = 1 and 3.2 per cent at R = 10. The perceptron agent takes the option for every R > 0. So here the Bayesian agent is the one that sometimes refuses. "Almost every" should be "most", with the fraction.

### 17. MINOR. "Fixed by its wiring and the data"

> "With threshold gates the bit is forced, and the circuit's behaviour everywhere is fixed by its wiring and the data." (README, item 3)

Proposition 3(b) says: fixed by pointers and exercised entries. Pointers and the data set do not fix it.

* Example (`extras.py unate_fixed`), unate basis: data points 010, 110, 001, 101 with labels 1, 0, 0, 1. Two growth runs return circuits with the same pointers, g₁(x₁, x₂), g₂(x₁, x₃), g₃(g₁, g₂). One is NAND(x₁, x₂) ∧ (x₁ ∨ ¬x₃), the other (x₁ ∨ x₂) ∧ (¬x₁ ∨ x₃). Both fit, and they are different functions.

Accurate: "fixed by its wiring and by what each gate did on the data".

### 18. MINOR. Conditions left implicit in Theorem 2(e) and Proposition 7(b)

> "Qw is an Ornstein–Uhlenbeck process independent of Pw"; "θ_B is an Ornstein–Uhlenbeck process independent of the rest"

Independence needs the two components of the start to be independent (a fixed start, or an isotropic Gaussian one).

> "Exact absence needs a start at zero."

It needs Qw(0) = 0. A start anywhere in V will do.

Theorem 2(c) needs the likelihood to have positive prior mass (for the indicator of fitting: some w fits).

### 19. MINOR. Wording and definitions a careful reader would stop at

* Lemma 1(b): "Every gate of a block is an ancestor of the block's last gate". The last gate is not its own ancestor. Say "is the last gate or an ancestor of it".
* Lemma 1(c): "replace it by anything". Say whether a gate over the wires before it is meant, and that the later gates of the block are kept. Either reading is true.
* Definition 1 and "the circuit it returns": when no gate is added the returned hypothesis is h₀ and the circuit is empty. Proposition 3(b) speaks of "the function computed by Γ_t", which Section 1 defines only for a nonempty circuit. Definition 1 should also say that a stuck run returns its last h_t.
* Theorem 1(b), case (C): "the first such gate" is the first in the list, and it may be a gate that the returned hypothesis does not read. The count of coincidences includes such inputs. They are rare: 26 378 of 26 408 coincidences in one of my samples are at a gate the hypothesis reads.
* Section 3: "at the data point that differs from u† in v only". Such a data point need not exist. Theorem 1(c) gives the statement for any input that agrees with u† off the frozen coordinates.
* Section 1, remark: "On a parity of three inputs no block of fewer than two gates improves on a constant" is for all eight inputs as data. Say so.
* Answers in brief, item 5: s₀ is used and not defined there.
* Section 6: "all a ≠ a_i in A_i" should say whether a menu may list the chosen outcome twice. If it may, no w fits.
* Section 1: "It is the discrete picture of `gd-circuit-growth/`". That folder's picture grows the unit of largest utility and then refits all active weights. Growth with rent takes any admissible block and never changes an old gate. "Modelled on the grow step of" would be accurate.

### 20. MINOR. Code and records

* `growth.py`, `check_block`: the comment "Lemma 1(b)" marks the check that a gate repeats no earlier wire, which is part of Lemma 1(a) in the note. The note's Lemma 1(b) (ancestors) and 1(c) are not checked by `run_checks.py`. Section 9 says "the checks of Lemma 1 and Lemma 2 for a block". My programs check (b) and (c) and find no violation.
* `bayes.py`: the docstring calls the drift chain "Proposition 5". It is Proposition 4.
* Both points above were changed in the files at 11:41. `check_block` now takes the current error and checks Lemma 1(b) and (c), its comments carry the right labels, and the docstring says Proposition 4. I read the new check and it tests what the lemma says. `run_checks.py` gets the new checks through `grow(check=True)` the next time it is run. `results/checks.json` (10:23) was produced before the change, so the recorded counts do not yet include (b) and (c).
* `run_compare.py`, part E: the check of Theorem 2(d) draws M independent standard normals and counts how often all are ≤ 0. That samples no posterior, so it checks only that 2^(−M) is 2^(−M). I sampled the posterior itself (below).
* The README says the folder `verification/` holds "the referee's report, its programs, and the response". There was no response when this report was written.
* I found no bug in the four programs. The exhaustive enumeration of two-gate blocks in `improving_blocks` assumes the second gate reads the first, with a correct justification. My brute force does not assume it and finds the same sets.

## What I found no problem with

* **Lemma 1.** The Claim and its three cases, the three cases for a silent or repeating gate, and parts (b) and (c) are correct. The induction is not needed for the Claim, which holds directly. Edge cases: with |I| ≤ 2, or k = 1, L₀ = 0 and no gate is ever added (checked for all such data sets with k ≤ 3). Ties at stage 0 change h₀ only. Blocks of one gate are the case i = m. Pointers to gates of earlier blocks that the hypothesis no longer reads are covered by the third case of the Claim. Inputs that repeat each other on the data are allowed, and Lemma 2(i) forbids a gate from reading both.
* **Lemma 2** and **Theorem 1** are correct for every lean circuit.
* **Proposition 3(b).** The proof of Lemma 1 does go through with the fourteen unate tables. It uses negation of the output, negation of an argument, and tables that depend on one argument or none, and all of these are unate. The unate tables are exactly the threshold tables (checked).
* **Proposition 4** (a) and (b) as stated, **Proposition 5**, **Proposition 6**.
* **Section 4.3.** The proof of Lemma 1 goes through for the added gates, including "none reads a silent wire of Γ₀".
* **Theorem 2** (a) to (e) and **Proposition 7** (a) to (c), with the small conditions of finding 18.
* **The comparator.** "Every run returns a five-gate circuit" is true of all runs, not only of the 40 sampled. The run tree has 4 reachable stages with 26 admissible blocks, and every end state has five gates and fits.

## What I checked by computation

All counts are in `referee-1/results/`. "Violation" means any failure of Lemma 1 (a), (b), (c) or Lemma 2 (i), (ii), (iii) for an admissible block, or of Theorem 1 (a), (b), (c) for a circuit. For Theorem 1(b) I flip subsets of the unexercised entries and require that values on I do not change, that at type-(P) inputs no gate changes, and that at type-(C) inputs no wire before the first new pair changes.

### Lemmas and theorems (`run_lemmas.py`, `run_exhaustive.py`, `extras.py`)

| family | what is enumerated | stages (least length 1 / 2 / 3) | admissible blocks | violations |
|---|---|---|---|---|
| k = 2, all 80 data sets, leap 3, full basis | every run (146 runs) | 34 stages | 100 | 0 |
| the same, unate basis | every run (222 runs) | 34 stages | 176 | 0 |
| k = 3, all 6560 data sets, leap 3, full basis | every reachable stage of every run | 14 070 / 16 354 / 1824 | 3 423 156 | 0 |
| the same, leap 2 | every reachable stage | 14 070 / 16 354 / – | 1 053 108 | 0 |
| the same, leap 3, unate basis | every reachable stage | 3294 / 13 434 / 18 256 | 5 642 352 | 0 |
| k = 3, all 6560 data sets, leap 2 | 10 uniform runs each | 36 969 / 23 275 / – | 1 045 050 | 0 |
| the same, leap 3 | 20 uniform runs each | 73 934 / 46 640 / 1168 | 2 845 588 | 0 |
| the same, leap 3, unate basis | 10 uniform runs each | 31 522 / 24 671 / 5967 | 1 293 992 | 0 |
| k = 4, 20 000 random data sets (4 to 15 points), leap 2 | 1 run each | 18 728 / 17 658 / – | 985 802 | 0 |
| k = 4, 2500 random data sets (7 to 16 points), leap 3 | 1 run each | 2615 / 2882 / 1282 | 1 332 100 | 0 |
| k = 4, 1200 random data sets, leap 3, unate basis | 1 run each | 890 / 1116 / 720 | 273 016 | 0 |
| k = 3 and 4, nonempty random start circuit (Section 4.3), leap 2 | 4600 runs, added gates only | 4811 stages | 188 874 | 0 |

* The 6560 data sets with k = 3 are all (I, labels on I) with I nonempty, including all eight points.
* "Every reachable stage": circuits are deduplicated by the multiset of their gates' functions on I, on which the admissible blocks and the checks depend. In the full basis at leap 3 that is 265 082 circuits.
* Lemma 1 and Lemma 2 are checked for every admissible block of every stage visited. Theorem 1 is checked on every Γ_t of every run and on three further admissible extensions per stage.
* Leap 3 at k = 3 leaves no run stuck in either basis. Leap 2 leaves 1824 reachable stages stuck in the full basis.
* The enumeration itself was compared with a plain brute force over all gate lists on 320 stages, 64 of them of least length 3: identical sets of blocks.
* Lemma 2 and Theorem 1 for lean circuits that do not come from a growth run: 9370 random lean circuits with k = 3, 4, 5 (37 186 gates, 11 275 of them with three seen pairs): 0 violations.
* Proposition 3(a), uniform learner, exact: see finding 3. Proposition 3(b): the unate rows above.

### Numbers quoted in the note

| quantity | note | recomputed | agrees |
|---|---|---|---|
| Table 1, all five rows, all sizes (Bayesian columns) | as printed | identical counts and fractions, by a recursion over wires restricted to the data points and the query; checked against plain enumeration for s ≤ 3 (k = 3) and s ≤ 2 (k = 4) | yes |
| fitting circuits, row 1, s = 1…5 | 2, 528, 214 336, 124 490 240, 98 108 938 240 | the same | yes |
| share of functions depending on v, row 1, s = 2…5 | 13.6, 21.2, 26.0, 29.4 per cent | 3/22, 710/3349, 63311/243145, 5639103/19161902 | yes |
| Table 1, growth column | 0 in 2000 runs | 0 in 2000 runs, and every reachable end state fits | yes |
| drift chain, s = 2, T = 0…3000 | 0, 0.0056, 0.0173, 0.0459, 0.0798, 0.0908, 0.0909 | the same, by a 528 × 528 matrix built from the definition and by a grouped iteration | yes |
| drift chain, s = 3 | 0, 0.0053, 0.0183, 0.0528, 0.1056, 0.1379, 0.1391 | the same | yes |
| one communicating class, s = 2 and s = 3 | 528; 214 336 | the same | yes |
| smallest coincidence | L₀ = 1; four blocks, two answer 1 at 11; unate: two blocks, both answer 1 | the same; the best trivial hypotheses are 1, x₁, x₂ | yes |
| Section 4.3 example | four blocks, two read r, probability 1/2 of answering 0 at 111 | the same | yes |
| Section 4.2, probability 1/11 | 1/11 | 1/11 | yes |
| Section 4.2, negative control | 40; 33 408; 86, 49, 14 per cent | 40 draws of 10 data sets; 33 408; 28 576, 16 384, 4608 | yes (finding 10) |
| parity remark | no one-gate block improves | least one-gate error is 4 = L₀; 600 improving two-gate lists | yes |
| comparator | 40 runs: fit, five gates, all ancestors, [R₂ > R₁] everywhere, no gate reads c, 16 inputs of type (P), 6 wrong | 200 runs: the same; and every run (exhaustive) fits with five gates; errors 4, 2, 1, 0 | yes |
| 65 024 data sets, 260 096 inputs off the data | | 254 × 256 = 65 024; 260 096 | yes |
| 89.9 / 10.1 per cent | 26 260 coincidences | 26 325 to 26 606 over 45 seeds | finding 9 |
| stuck runs in that family | 43 | 39 to 63 over 45 seeds | yes |
| k = 4, 6 to 12 points, coincidences | 8.8 per cent | 8.4 to 9.1 per cent in five samples of 2500 | yes |
| Theorem 2(d), 2^(−M) | 2^(−M) | posterior with the indicator likelihood sampled by rejection (200 000 samples, d = 7, dim V = 3): 0.5008, 0.2495, 0.1250, 0.0629 for M = 1…4, each within one standard error | yes |
| Theorem 2(a) | Qw = 0 | exact rational arithmetic: ⟨w, q⟩ = 0 after 14 corrections | yes |
| Theorem 2(c) | Φ formula | mean of the formula 0.7191, empirical 0.7184; Qw has variance 1.00 per coordinate and correlation below 0.004 with Pw | yes |

Not recomputed: the stage and block counts of the note's own runs (they depend on its seeds, and mine are of the same size), and the numbers of `run_compare.py` part E.

### Examples behind the findings

| finding | script | result file |
|---|---|---|
| 1 | `extras2.py improving` | `improving.json` |
| 2 | `class_search.py`, `quoted_numbers.py drift`, `extras2.py classes` | `class_search.json`, `drift.json`, `classes.json` |
| 3 | `extras.py history`, `run_exhaustive.py prop3a` | `history.json`, `prop3a_exact.json` |
| 4 | `extras.py carry` | `carry.json` |
| 5 | `extras.py rule` | `rule.json` |
| 8 | `extras.py nonstrict` | `nonstrict.json` |
| 9 | `quoted_numbers.py split`, `split_seeds.py`, `note_code_other_seeds.py` | `split.json`, `split_seeds.json`, `note_code_other_seeds.json` |
| 10 | `quoted_numbers.py control` | `control.json` |
| 15 | `extras.py perceptron` | `perceptron.json` |
| 17 | `extras.py unate_fixed` | `unate_fixed.json` |

In the scripts an input is the integer u = x₁ + 2x₂ + 4x₃ + …, and a truth table is an integer whose bit (a + 2b) is its value at the pair (a, b).

To rerun: `cd verification/referee-1`, then `python3 <script> <part> [out.json]`. The longest are `run_exhaustive.py states` (about 9 minutes on 4 cores) and `run_exhaustive.py prop3a` (about 7 minutes).
