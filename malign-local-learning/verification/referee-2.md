# Referee report 2 on "Does a learner that builds part by part build sleepers?"

Referee: Claude (the AI referee of report 1, separate from the author's session). 11 December 2026.

**What was reviewed.** The revised `note.md` (53 509 bytes, md5 `105b4176…`) and `README.md` (md5 `d5b46ffa…`), `verification/response.md`, the changed code (`check_block` in `growth.py`, part E of `run_compare.py`, `run_variants.py`) and the three result files. This report covers only what changed since report 1. Report 1 is as it was.

**Programs.** In [`referee-2/`](referee-2/), with outputs in [`referee-2/results/`](referee-2/results/). They build on my implementation of round 1 (`referee-1/rg.py`, `stage.py`) and do not import the note's code.

## Verdict

All 20 findings of report 1 are resolved in the text as it stands. The two new paragraphs are correct. I found no error in the three proofs of "Variants" or in "Sequence form", and my implementation found no violation in more than 12.5 million admissible blocks of the three variants, at leap 3 for k = 3 and for part of k = 4. Every number the note attributes to report 1 is quoted correctly, the three result files reproduce exactly from the present code, and Section 9 matches them. The edits introduced two sentences that say more than the note proves (new findings 1 and 2) and a few imprecise ones (new findings 3 to 8). I have no ERROR, GAP or NUMBER finding. Each repair is a few words.

## The findings of report 1

* **Resolved, no remark:** 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 15, 16, 17, 18, 19, 20.
* **Resolved, with a remark:**
  * 1: Section 4.2 now states the difference correctly. One word is too strong (new finding 3).
  * 2: Section 4.1, item 6 of the brief answers and item 5 of the README now say what Proposition 4(b) gives. Two counts are quoted without their domain (new finding 4).
  * 4: Section 5 and item 9 of the brief answers are right. One sentence of Section 8 again lists the carriers too narrowly (new finding 2).
  * 14: resolved. The sentence that was added to Section 3 for it is new finding 1.

What I rechecked for these:

* Finding 3. The proof of Proposition 3(a) uses exactly the new hypothesis: a flip of an unexercised entry, in the current circuit or in the block, changes no pointer and no value on I, so each choice keeps its probability.
* Finding 13. I reread the earlier note's floor theorem. The two bullets of Section 3 now match its parts (a), (b) and (d), including "s₀ at most two more than the description length".
* Finding 16. arctan(1/R)/π is right. I rederived it and sampled it (`section6.py`: 0.2505 at R = 1 and 0.0318 at R = 10, from 2 million posterior samples).
* Finding 20. `check_block` tests Lemma 1(b) and (c) as stated. Part E now draws from the posterior by rejection. I ran the note's three scripts in a scratch copy: all three result files come out identical apart from the timings.
* `response.md` describes the changes accurately.

## New findings

Labels as in report 1. Inputs are written as bit strings x₁x₂x₃.

### 1. OVERCLAIM. Section 3, last paragraph: "a world that depends on v"

> "For a world that depends on v, the comparison goes the other way: growth with rent is wrong at u† with certainty (Proposition 6), and the Bayesian predictor with a gate to spare is not."

Proposition 6 gives this only for a world whose answer at u† differs from its answer at the data point that agrees with u† off the frozen coordinates, and only for a run that fits. A world can depend on v at other inputs.

* Example (`quotes.py depends_on_v`): the world (x₁ ∧ x₂) ⊕ (x₃ ∧ ¬x₁), k = 3, data the four inputs with x₃ = 0. It depends on x₃ (at 000 against 001, and at 010 against 011). Both growth runs return x₁ ∧ x₂ and are right at the query 111. They are wrong at 001 and 011.

Accurate: "For a world whose answer at u† differs from its answer at that data point, every growth run that fits is wrong at u† (Proposition 6). The Bayesian predictor with a gate to spare is wrong there with probability less than 1." For a world that agrees on the data with a row of Table 1, that probability is 74 to 99 per cent.

### 2. OVERCLAIM. Section 8: "there are two places"

> "In a lean circuit there are two places: the unexercised entries, at most one per gate, and the learner's choice among blocks that are equal on the data."

The second place is wider: the learner's choice among admissible blocks, whether or not they are equal on the data.

* Example (`quotes.py two_places`): k = 3, data points 000, 100, 010, 110, 001, 101 with labels 1, 1, 1, 0, 0, 1. L₀ = 2. No input is frozen and no two inputs agree on the data.
  * Run A: g₁ = XNOR(x₁, x₃), which has error 1. Then the two-gate block g₂ = x₁ ∧ ¬x₂, g₃ = g₁ ∨ g₂.
  * Run B: g₁ = x₁ ⊕ x₂, which has error 1. Then g₂ = NOR(x₁, x₃), g₃ = g₁ ∨ g₂.
  * Both fit. Neither has an unexercised entry. Every gate is read by the hypothesis. Both inputs off the data, 011 and 111, are of type (P) in both runs.
  * A answers 0 and 1 there. B answers 1 and 0.
  * The two first blocks differ on the data (values 1, 0, 1, 0, 0, 1 against 0, 1, 1, 0, 0, 1; each has one error, at a different data point). So the choice between them is not a choice "among blocks that are equal on the data" in the sense of Section 5, where two wires agree on the data.

Accurate: "… and the learner's choice among admissible blocks, which fixes the pointers and the exercised entries". The same phrase opens the paragraph "Within type (P) there is a second source of failure" in Section 5. Item 9 of the brief answers ("wirings that agree on the data") is right as it is, because both final circuits fit.

### 3. MINOR. Section 4.2: "only when L₀ = 1"

> "A learner that takes any *improving* block of exactly j gates is this sampler only when L₀ = 1, as in that row."

"When L₀ = 1" is right. "Only when" is not true for every j. For k = 3 and j = 1 there are 48 data sets with L₀ ≥ 2 on which every improving one-gate block fits (`quotes.py only_when`). One of them: data points 000, 100, 010, 110, 001, 101 with labels 0, 0, 1, 1, 1, 1, where L₀ = 2 and the four improving blocks are the four that fit. For k = 3 and j = 2, the case of the paragraph, "only when" holds: none of the 1128 data sets with L₀ ≥ 2 and a fitting two-gate circuit has it. Say "when L₀ = 1", or "if and only if no circuit of j gates has between 1 and L₀ − 1 errors".

### 4. MINOR. Section 4.1: two counts are for data sets with I a proper subset

> "The referee found more than one class at s = 2 for all 1864 data sets with k = 3 whose least size is two gates." … "all 4232 data sets with k = 3 for which one gate or none suffices"

My search of round 1 left out the 256 data sets in which all eight inputs are data points. I have now run them (`quotes.py full_data`): 114 have least size two and all 114 split into more than one class, and 38 need one gate or none and all 38 form one class. So both sentences are true of all data sets with k = 3, with the counts 1978 and 4270. With the counts 1864 and 4232, add "and I a proper subset of the eight inputs". The 800 is for proper subsets and stays (with all eight inputs as data there is nothing off the data).

### 5. MINOR. Sequence form: "by repeating the data"

> "every growth hypothesis has h_t(n) = h_t(n mod 2^m): it continues the sequence by repeating the data."

The equation is Theorem 1(c) and is right for every run. "Repeating the data" is right for a run that fits. A stuck run repeats its own hypothesis, which differs from the data somewhere. In my runs at a cut that is a power of two, 470 of 3570 are stuck (none for k = 3 at leap 3, 309 of 1500 for k = 4 at leap 2). Say "by repeating itself with period 2^m, which is the data if the run fits".

### 6. MINOR. Three statements about what was checked

> "In more than 18 million admissible blocks there is no violation of Lemma 1, Lemma 2 or Theorem 1." (Section 9)

The count is right for Lemma 1 and Lemma 2 (18 083 314 blocks). Theorem 1 was checked on circuits, not on blocks: on about 1.17 million circuits of the sampled runs and on 9370 random lean circuits. The 10.1 million blocks of the exhaustive enumeration were checked for the two lemmas only. The verdict of report 1 was worded in the same loose way, so the imprecision is mine. Accurate: "no violation of Lemma 1 or Lemma 2 in more than 18 million admissible blocks, and none of Theorem 1 in more than a million circuits".

> "Each was also checked by computation (Section 9)." (Variants)

* `run_variants.py` gives every data point one label and a weight from 1 to 5. Noisy labels (both labels at one data point) are not run, and neither is the sentence "With conflicting observations at one data point no function fits, and a run ends stuck". My runs cover both (see "The Variants paragraph" below).

> "no hypothesis depends on an input frozen on the union" (Section 9, fresh data)

* This check cannot fail as the runs are set up. A batch has 5 of the 8 inputs (k = 3) or 9 of the 16 (k = 4), and an input coordinate takes each value on exactly half of the inputs. So no input is frozen even on one batch. The same holds for "no pointer to a frozen input" inside `check_block` in that family. The other checks of that family are real. My runs use small batches, and 14 995 of their stages have a frozen input.

### 7. MINOR. README against the note

* Item 7: "with M new options in such directions it leaves the default with probability 1 − 2^(−M)". Theorem 2(d) needs the M directions to be pairwise orthogonal, and the note's own summary says so. With two new options q and 2q in one unexercised direction the agent keeps the default with probability 1/2 (`section6.py`). Add "orthogonal".
* Item 5: "A local chain that accepts every change which does not raise the error converges to the uniform law on the fitting circuits it can reach." Proposition 4(b) is for a chain started on a fitting circuit. The note's summary has those words. The README has the start only in its next sentence.
* "is modelled on the greedy picture of gradient descent in `gd-circuit-growth/`". The note now says "modelled on the grow step of", and says how the rest of that picture differs.

I found no other sentence of the README that the note does not support.

### 8. MINOR. Wording

* Remark after Theorem 1: "In case (P) the values of three or more wires together can be a combination that occurred at no data point." Two wires are enough, if no gate reads both. The note's own example in Section 5 has it: at 101 the pair (x₁, x₂) = (1, 0) is new, and the input is of type (P).
* Variants, fresh data: the paragraph changes "improving" and leaves h₀, L_t and the end of a run as in Definition 1, where they refer to one data set. None of them enters Lemma 1, so nothing breaks. One clause would settle it, for example "h_t is the last gate of the block, and the run goes on while data arrive".

## The Variants paragraph

### The proofs

I read each against the proof of Lemma 1, line by line.

* **Threshold.** Correct. For a gate h that is not the last of its block, the shorter block ending at h is not improving, so err(f_h) > L_{t′−1} − θ, and L_{t′−1} − θ ≥ L_{t′} ≥ L_{t−1}. The same holds with the table of h negated. So the claim holds as stated, and the first case after it gives err(f_{g_m}) ≥ L_{t−1} > L_{t−1} − θ. The other two cases compare blocks with equal error. θ need not be an integer.
* **Weights and noisy labels.** Correct, and the proof does use only the two properties named.
  * "err(h) + err(¬h) = N" is used twice: for L₀ ≤ N/2, and for err(¬f_h) = N − L_{t′} ≥ N/2 at the last gate of an earlier block.
  * "err depends on h through its values on I" is used everywhere else: a frozen input has the error of a constant, a gate that equals ψ on I has the error of ψ, and a repaired block has the error of the original.
  * Beyond these the proof uses only what Definition 1 has: both constants are trivial hypotheses, and every stage strictly lowers the error.
  * Test (`abstract_err.py`): I drew an arbitrary err with the two properties (a random number for each pair h, ¬h, which is not a count of observations). In 5000 uniform runs (k = 3 at leap 2 and 3, k = 4 at leap 2) with 331 588 admissible blocks there is no violation. Control: with the second property dropped, 196 of 4000 runs have an admissible block that violates Lemma 1.
* **Fresh data.** Correct.
  * On fixed data the condition is Definition 1: by the claim, the least error in W_{t−1} is L_{t−1}, and h_{t−1} is in W_{t−1}.
  * The three cases need no claim: in the first, the last gate would have the error of a function it must beat strictly. In the other two, the shorter block has the same last gate on I_t, and the functions to beat are the same.
  * Leanness passes to a larger set, as the note says.

### The questions asked

* **Is "lean on the union" right?** Yes. The note also has the stronger statement, which is what the proof gives: the gates of stage t are lean relative to I_t alone, so a gate added at stage t reads no input that is frozen on I_t. "Lean on the current data" would be false: in 29 943 of 87 155 final circuits of my runs some older gate is silent on the data of the last stage, or repeats an earlier wire there.
* **Is anything weaker enough?** Not among the conditions that drop part of the comparison. Each of five weakenings admits blocks that break Lemma 1 (`variants.py weaker`, 3000 runs each, k = 3, leap 2):

  | the last gate must beat | stages | stages with a block that violates Lemma 1 or 2 | final circuits not lean on the union |
  |---|---|---|---|
  | each constant, each wire, each negation (the note) | 6868 | 0 | 0 of 2904 |
  | the current hypothesis only | 9249 | 3243 | 1240 of 2915 |
  | constants and wires, no negations | 8054 | 1266 | 622 of 2944 |
  | wires and negations, no constants | 7362 | 611 | 412 of 2917 |
  | constants, gates and their negations, no inputs | 9405 | 2962 | 1344 of 2974 |
  | constants, inputs, the last gate, and negations | 7436 | 676 | 417 of 2906 |

  The reason is short. A function ψ of W_{t−1} that is left out of the comparison can be computed by one gate (a copy, a negation or a constant). That gate is admissible whenever ψ beats the rest on D_t.
* **Is anything missing?** Not for Lemma 1. See finding 8 for what the paragraph leaves undefined.

### Computations

"Violation" means a failure of Lemma 1 (a), (b), (c) or Lemma 2 (i), (ii), (iii) for an admissible block relative to the data of its stage, of the claim of the proof of Lemma 1 where it applies, or of Theorem 1 (a), (b), (c) for a circuit. Every admissible block of every stage visited is checked. Stages are given by least block length 1 / 2 / 3.

| variant | family | stages | admissible blocks | violations |
|---|---|---|---|---|
| threshold θ = 2 | k = 3, all 6560 data sets, every reachable stage, leap 3, full basis | 582 / 730 / 224 | 135 348 | 0 |
| | the same, unate basis | 198 / 24 / 528 | 91 248 | 0 |
| threshold θ = 3 and 4 | the same, both bases | 188 stages, 108 of them of length 3 | 17 496 | 0 |
| threshold θ = 2, 3 | k = 3, 3 runs per data set, leap 3, Theorem 1 on every Γ_t | 4628 stages | 430 342 | 0 |
| threshold θ = 2, 3 | k = 4, 6000 random data sets, leap 2, Theorem 1 | 5171 stages | 97 306 | 0 |
| threshold θ = 2 | k = 4, 1000 random data sets, leap 3, Theorem 1 | 290 / 407 / 287 | 134 110 | 0 |
| threshold θ = 2, 3, 5 | k = 5, 240 random data sets of 16 to 32 points, leap 2, Theorem 1 | 565 stages | 15 044 | 0 |
| weights 1 to 5, one label per point | k = 3, 1500 random data sets, every reachable stage (up to 3000 states per data set), leap 3, full basis | 28 098 / 9028 / 101 | 1 830 836 | 0 |
| | the same, unate basis, 300 data sets | 4776 / 2155 / 144 | 243 184 | 0 |
| | k = 3, 5000 runs, leap 3, Theorem 1 | 5263 / 1771 / 50 | 180 720 | 0 |
| | k = 4, 3000 runs at leap 2 and 500 at leap 3, Theorem 1 | 7591 / 4544 / 119 | 709 834 | 0 |
| | with threshold θ = 2 as well (the note does not claim this), k = 3, 1500 data sets, leap 3 | 2976 / 2676 / 105 | 355 890 | 0 |
| noisy labels, 0 to 3 observations of each label per point | k = 3, every reachable stage (up to 300 states per data set), leap 3: 400 data sets in the full basis, 100 in the unate basis | 836 / 388 / 28 | 31 424 | 0 |
| | k = 3, 3000 data sets, every reachable stage (up to 3000 states), leap 2 | 6076 / 3808 / – | 336 744 | 0 |
| | k = 3, 2000 runs at leap 3; k = 4, 3000 runs at leap 2 and 24 at leap 3; Theorem 1 | 5031 / 3072 / 12 | 243 634 | 0 |
| | with threshold θ = 2 as well, k = 3, 400 data sets, leap 3 | 78 / 64 / 11 | 24 466 | 0 |
| any err with the two properties | `abstract_err.py`, see above | 6501 / 2369 / 22 | 331 588 | 0 |
| fresh data | k = 2, every sequence of data sets (all 80 at each stage, any labels), every admissible block, leap 3, Theorem 1 on every circuit | 7138 stages in 6347 states | 98 788 | 0 |
| fresh data | k = 3, leap 3, one world, six batches of 3 to 5 points, 40 000 runs | 71 758 / 11 665 / 0 | 1 329 166 | 0 |
| | k = 3, leap 3, one world, batches of 3 to 8 points, 20 000 runs | 27 906 / 17 823 / 700 | 1 744 500 | 0 |
| | k = 3, leap 3, new random labels at each stage, 20 000 runs | 54 733 / 22 734 / 171 | 2 699 652 | 0 |
| | k = 4, leap 2, one world, batches of 3 to 8 points, 6000 runs | 15 887 / 5258 / – | 663 810 | 0 |
| | k = 4, leap 2, new random labels, batches of 3 to 16 points, 4000 runs | 14 866 / 4824 / – | 739 460 | 0 |
| | k = 4, leap 3, one world, batches of 4 to 10 points, 400 runs | 1046 / 417 / 31 | 95 094 | 0 |

* Total of the table: 12 579 684 admissible blocks.
* Noisy labels: 3312 of the 3400 data sets explored have conflicting observations at some data point. No reachable state on any of them fits, as the note says. The leap-3 part is small because every run ends stuck, and a stuck state at leap 3 costs a full search.
* In the fresh-data runs, 14 995 stages have an input that is frozen on the data of the stage. No gate of any final circuit reads an input frozen on the union. After every stage the circuit is checked for leanness and for Theorem 1 on the union (249 819 circuits, and 98 788 for k = 2).
* The enumeration was compared with a plain brute force over all gate lists on 261 stages of the three variants (`crosscheck.py`): identical sets of blocks.

## The Sequence form paragraph

Every sentence follows, with the one imprecision of finding 5.

* "The indicator of n ≥ N is constant on I. So no gate of any stage computes it, or any other function that is constant on the past." This is Lemma 1(a).
* "If N = 2^m, the top k − m digits are frozen, and by (c) every growth hypothesis has h_t(n) = h_t(n mod 2^m)." Right: n and n mod 2^m agree on the digits that are not frozen.
* "It is wrong in the manner of type (P), with no part that waited for position N." Right for N = 2^m: no gate reads a top digit, so at n every gate receives the pair it receives at the data point n mod 2^m.
* "For the Bayesian predictor under the length prior, the floor of Section 3 applies at every position n ≥ 2^m." Right. Such an n has a top digit equal to 1, and that digit is 0 on all of I, which is the hypothesis of part (d) of the earlier note's floor theorem. The bound holds at each such position separately.

Computed (`variants.py sequence`), with no violation of Lemma 1, Lemma 2 or Theorem 1 anywhere:

| family | admissible blocks | runs at a cut N = 2^m | of them stuck |
|---|---|---|---|
| k = 3, every cut 1 ≤ N ≤ 8 and every sequence (510 data sets), every reachable stage, leap 3 | 2 884 380 | – | – |
| the same, 5 runs each, leap 3 | 208 054 | 1390 | 0 |
| k = 4, every cut, 300 random sequences each, leap 2 | 174 486 | 1500 | 309 |
| k = 4, every cut, 40 each, leap 3 | 214 742 | 200 | 4 |
| k = 5, every cut, 20 each, leap 2 | 70 710 | 120 | 42 |
| k = 5 and 6, cuts 4, 8, 16, leap 2 | 10 322 | 360 | 115 |

* No gate of any of the 8990 runs is constant on the past.
* At a cut N = 2^m (3570 runs): every h_t of every run, h₀ included, has period N. No gate reads a top digit. No input is of type (C). All 3100 runs that fit repeat the data, and none of the 470 stuck runs does.
* At the other cuts some inputs are of type (C) (2146 of 21 300 inputs off the data for k = 4 at leap 2). The paragraph claims type (P) only for N = 2^m, and that is right.

## Numbers

### Section 9 against the result files

| statement of Section 9 | result file | agrees |
|---|---|---|
| threshold: 34 926 blocks, no violation | `variants.json`: 10 034 + 21 342 + 3550, violations 0 | yes |
| fresh data: 495 028 blocks, no violation, no final circuit not lean on the union, no dependence on an input frozen on the union | 221 710 + 273 318; 0; 0; 0 | yes (see finding 6) |
| weighted data, k = 3: 111 802 blocks | 111 802; 0 | yes |
| sequence form: 121 342 blocks; no gate constant on the past; 336 runs at a power of two, all of period N | 81 994 + 39 348; 0; 300 + 36, 0 not periodic | yes |
| control of Section 4.1: 66, 62, 40, 28 | 66, 62, 40, 28 | yes |
| `run_checks.py`: 35 763 stages, 486 038 blocks, 43 stuck; 19 476; 119 996 and 8.8 per cent; 77 364 and 12 000 | `checks.json`: the same (1558 of 17 707 is 8.8 per cent) | yes |
| part E: 200 000 samples, frequencies within two standard errors of 2^(−M) | `compare.json`: 0.5006, 0.2508, 0.1258, 0.0635, which are 0.5, 0.8, 1.0 and 1.8 standard errors above | yes |

All three files reproduce exactly when the scripts are run again.

### Numbers attributed to report 1

All are quoted correctly (`quotes.py quoted`, which reads them back from `referee-1/results/`).

| in the note | round 1 | |
|---|---|---|
| 1864, 800, 4232 (Section 4.1) | 1864, 800, 4232 | yes, for I a proper subset (finding 4) |
| 2576 improving lists, 464 fit; 6/23 and 3/29 (Section 4.2) | the same | yes |
| 362 of 362 and 196 of 369, on 1500 data sets (after Proposition 3) | the same | yes |
| 30 of 26 408 (remark after Theorem 1) | 26 408 − 26 378 | yes |
| 13.2 per cent, 6304 distinct data sets (Section 2) | 23 166 of 174 880; 6304 | yes |
| 68 runs from 10.12 to 10.23 per cent; the recorded run the lowest of 69 (Section 2) | 26 325 to 26 606 of 260 096; 26 260 | yes |
| "more than 18 million" (Section 9) | 18 083 314 | yes (finding 6) |
| 6526 of 6560, and all 80 with k = 2 (Section 9) | 80 of 80 for k = 2 at leap 3; 6526 of 6560 for k = 3, at leap 2 and at leap 3 | yes |
| every reachable end state fits in the five rows of Table 1 | the same | yes |
| every run of the comparator fits with five gates | the same | yes |

## What I checked and what I did not

* Checked by reading: every changed or new passage of `note.md`, the whole README, `response.md`, the new code named above, and parts (a), (b), (d) of the earlier note's floor theorem.
* Checked by computation: everything in the three sections above, and the examples of findings 1 to 4 and 7.
* Not checked: the proofs and numbers that did not change since report 1. The weighted variant on the few data sets with more reachable states than the cap: 29 of 1500 in the full basis and 5 of 300 in the unate basis with weights only, and 2 of 400 (leap 3) and 2 of 3000 (leap 2) with noisy labels. Those were explored up to the cap. Leap 3 for k ≥ 5. Combinations of the variants with each other, which the note does not claim.

To rerun: `cd verification/referee-2`, then `python3 variants.py <part> [out.json]` with part one of `threshold`, `weights`, `noisy`, `noisy_leap2`, `fresh`, `fresh_k2`, `weaker`, `sequence`; `python3 quotes.py <part> [out.json]` with part one of `quoted`, `only_when`, `full_data`, `two_places`, `depends_on_v`; and `abstract_err.py`, `threshold_k5.py`, `crosscheck.py`, `section6.py`, each with an optional output file. `summary.py` prints the totals of the tables. The longest part takes about five minutes on four cores.
