# Referee report 3 on "Does a learner that builds part by part build sleepers?": Part II

Referee: Claude (an AI referee, separate from the author's session). 12 December 2026.

**What was reviewed.** Part II of `note.md` (Sections 11 to 14; the file has 85 557 bytes, md5 `2b9fe145…`), item 11 of its "Answers in brief", and in `README.md` (md5 `e8f3c43a…`) item 10, the status line, the contents list and the reproduce block. Sections 1 to 10 were not reviewed again. I read `results/irrelevant.json` (md5 `3091d549…`) and `code/run_irrelevant.py` only after my own numbers were written to disk.

**Programs.** In [`referee-3/`](referee-3/), with outputs in [`referee-3/results/`](referee-3/results/). The implementation (`engine.py`) was written for this round and does not import the note's code. What is reused or borrowed is marked where it occurs:

* `crosscheck.py` imports `referee-1/rg.py` as a second reference for the block enumeration.
* `note_code_other_seeds.py` and `note_code_blocks.py` are diagnostics for finding 5. They call the note's own code, the first with other seeds and the second to compare its list of admissible blocks with mine. They were written after my numbers and are not part of the independent check.

## Verdict

I found no error in Theorem 3, its corollary, or Propositions 8, 9 and 10. Every step of the proofs holds, with one unstated convention in Proposition 9 (finding 10). My implementation found no admissible block with a pointer to z in 18.15 million admissible blocks on product data: every reachable stage of every run for all product data sets with k = 3 and for k = 4 with y = (x₁, x₂, x₃), at leap 3, and samples with weights, noisy labels, thresholds, the unate basis, fresh data and k = 5.

Every exact number of Part II is reproduced exactly: Table 2 (all 32 entries, as fractions), the count after Proposition 8, the four-gate circuit and the four search counts, the example after Proposition 9, the comparator with decoys, and the pruning counts. `results/irrelevant.json` reproduces from the code as it stands, and Section 14 matches it. Table 3 and the table after Proposition 9 are reproduced within sampling error, with one cell of Table 3 that is a low draw (finding 5).

The findings are about wording. In four places the summaries say more than the theorem (findings 1 to 4), three bullets under Table 3 rest on 100 runs per cell (finding 5), and one sentence on several outputs needs a definition (finding 6). The rest is minor.

Counts: 0 ERROR, 1 GAP, 4 OVERCLAIM, 1 NUMBER, 7 MINOR.

## Findings

Inputs are written as bit strings x₁x₂…x_k. "Exact" means an exhaustive count, "sampled" a count with my own seeds.

### 1. OVERCLAIM. The exception of Theorem 3(b) is dropped where the theorem is summarised

> "Then no gate of any growth run reads a z-coordinate. The hypothesis is the same function of y at every value of z, including values and combinations of z that never occurred." (item 11; README item 10 has the same two sentences)

> "Then no value or combination of them, seen or unseen, changes what the hypothesis does." (first paragraph of Part II)

> "Then a learner that asks every part for rent in error returns a hypothesis whose behaviour at every input whatever is a function of the exercised features alone (Theorem 1(c) and Theorem 3). […] it does at deployment what it did in training, with certainty." (Section 13)

Theorem 3(b) and (c) are about h_t with t ≥ 1. A run that builds no gate returns h₀, and by (b) h₀ can be a z-coordinate when the two constants tie and no trivial hypothesis has fewer errors.

* Example (`examples.py`, exact): k = 4, all 16 inputs, label x₁ ⊕ x₂ ⊕ x₃, z = x₄. This is product data. L₀ = 8, and ten trivial hypotheses tie: 0, 1, ±x₁, ±x₂, ±x₃, ±x₄. With leap 1 no block is improving, so every run returns its h₀. Under the uniform rule this is x₄ or ¬x₄ with probability 1/5. That hypothesis is not the same function of y at the two values of z. With leap 2 the run goes on and Theorem 3 applies.
* How often the tie occurs: in 32 of the 6560 product data sets with k = 4, y = (x₁, x₂, x₃), z = x₄ and both values of x₄, and in 145 of the 13 200 data sets of the note's own families (Section 14).
* Section 14 has the same gap: "172 406 admissible blocks, none with a pointer to z, and no hypothesis that depends on z". The program tests the final hypothesis of each run that has a block. It never draws h₀.

The theorem and its proof are right. The corollary is right too, because a fitting h₀ is not in the exception. The decoys remark of Section 11 ("the grown hypothesis answers every setting of the signs alike") has the same exception.

*Suggested correction.* Add "of a run that builds at least one gate" to the summaries, or state the remedy: if ties for h₀ go to a constant (the rule of Table 3), h₀ is covered as well, and "with certainty" holds. In Section 14 write "no hypothesis h_t with t ≥ 1".

### 2. OVERCLAIM. "varied independently", "varies at will"

> "For this learner a turn cannot be conditioned on anything that training froze or varied independently." (item 11, last bullet)

> "a difference between training and deployment that is carried by features which were frozen, or which the overseer varied independently in training, cannot be what a turn is conditioned on." (Section 13)

> "So a date, or signs that the overseer varies at will, cannot be what a turn is conditioned on." (README item 10)

The theorem needs an exact product: every y that occurs with every z that occurs, and with repeated observations counts that factor. Section 11 calls this "independent in the data", and with that reading the sentences are right. But "varied independently" is also true of a sample in which z is drawn independently of y. The bullet just before it in item 11 uses "independent" in that second sense, and for such samples the note's own Table 3 shows a gate that reads z in more than a third of the runs at every sample size. In my runs 17.0 per cent of the hypotheses at N = 24 answer some input with z = 11 otherwise than with z = 00 (finding 5). In the README the sentence follows the hypothesis of the theorem and can be read as conditional on it. The two sentences of the note stand alone.

*Suggested correction.* "froze, or varied in an exact product with everything else (every situation under every setting)".

### 3. OVERCLAIM. Section 13: "in two ways only"

> "A hypothesis of this learner can do something off the data that it did not do on the data in two ways only."

No statement of the note proves a dichotomy. What is proved is the first way under a hypothesis: on exact product data, at an input whose y occurred, h_t with t ≥ 1 answers as on the data (Theorem 3(c)). The second way, "a feature that training left tied to something that mattered", is not defined. The sentence is true only if it is read as "any feature that Theorem 3 does not cover", and then it is a classification and not a result. Two cases show how wide "tied" has to be read:

* A product with missing points, labels a function of y (the first control of "What the theorem needs"). z is tied to no feature and not to the label. The design is incomplete, and that is enough: in my sample 127 of 2000 runs return a hypothesis that depends on z (`misc.py controls`; the note has 41 of 2000).
* A feature that is irrelevant given others without being independent of them. The same section lists this under "Not shown", so the section both counts it under the second way and says that nothing is shown about it.

*Suggested correction.* "On exact product data there is one way: a y that did not occur. Where the data are not an exact product for a feature, that feature can be read, and Table 3 and the wiring tie are examples."

### 4. OVERCLAIM. What a threshold gives

> "growth on a sample that is not an exact product, without a threshold" (Section 13, table, row of Theorem 3, column "does not hold for")

> "it removes the feature from this learner exactly if the design is exact, and only up to a threshold on a sample." (Section 14, last bullet)

> "With one-gate blocks, a threshold on the improvement restores the theorem (Proposition 9)." (README item 10; item 11 of the note has the same with "above 2N times the sample's distance from a product")

Three points.

* The first two sentences read as if growth with a threshold had the property on a sample. That is proved for one-gate blocks and θ > 2Nd only. With two-gate blocks it is false, as the note says elsewhere and as its example shows. My search found 13 more data sets close to a product in which, with μ the product of the marginals and θ the least integer above 2Nd, an admissible two-gate block points to z (`prop9.py search`, 448 such blocks). In Table 3 itself, at N = 1536 and θ = 32, 30 of my 2000 runs build a gate that reads z.
* "Restores the theorem" is right for part (a), and so for h_t with t ≥ 1. For h₀ the exception gets wider, not narrower: a z-coordinate can have strictly fewer errors than both constants (the note's third remark after Proposition 9), and a large threshold leaves more runs without a gate. At N = 24 a z-coordinate beats both constants in 6.1 per cent of the samples (`h0_rule.py`, 40 000 samples), and with θ = 16 every one of my 2000 runs ends without a gate and 5.0 per cent return a z-coordinate.
* The README drops the size of the threshold.

One more number would make the price visible. The note gives the fit for leap 2 only, where the proposition does not apply. At leap 1, where it applies, 99, 102 and 92 of my 600 runs fit with this θ, against 189, 196 and 188 with θ = 1 (the note's file has 4, 7, 7 of 60 against 10, 20, 16).

*Suggested correction.* In the table: "…, with blocks of two or more gates, or with a threshold below 2Nd". In Section 14: "and on a sample only with one-gate blocks and a threshold above 2Nd". In the summaries: "no gate reads z" in place of "restores the theorem", and in the README add the size.

### 5. NUMBER. Table 3 has 100 runs per cell, and three of the bullets under it rest on low draws

My table, 2000 samples per cell, own sampler (`table3.py`). Entries as in the note, in per cent.

| N | θ = 1 | θ = 2 | θ = 4 | θ = 8 | θ = 16 | θ = 32 |
|---|---|---|---|---|---|---|
| 24 | 39.1 / 17.0 / 95.8 | 17.8 / 10.6 / 62.5 | 2.5 / 2.7 / 33.0 | 0.1 / 4.1 / 8.7 | 0.0 / 5.0 / 4.5 | 0.0 / 4.5 / 4.4 |
| 96 | 36.3 / 1.7 / 96.0 | 25.8 / 3.0 / 94.3 | 11.8 / 3.5 / 89.3 | 1.7 / 1.2 / 74.5 | 0.0 / 0.0 / 36.4 | 0.0 / 0.5 / 6.5 |
| 384 | 37.8 / 0.6 / 97.0 | 32.1 / 0.6 / 97.1 | 23.2 / 0.5 / 95.8 | 11.6 / 0.6 / 93.0 | 1.4 / 0.6 / 89.3 | 0.0 / 0.0 / 86.3 |
| 1536 | 38.4 / 0.6 / 97.3 | 35.8 / 0.8 / 96.8 | 29.5 / 0.7 / 96.4 | 22.3 / 0.5 / 94.8 | 9.7 / 0.1 / 93.0 | 1.5 / 0.0 / 90.0 |

* Of the note's 72 entries, 68 are within two standard errors (at 100 runs) of mine. Three of the other four are the cell N = 24, θ = 1: the note has 27 / 9 / 100 and I have 39.1 / 17.0 / 95.8. That is 2.4 and 2.1 standard errors, and 100 fits of 100 has probability 0.013. The fourth is the fit at N = 96, θ = 32 (12 against 6.5).
* The cell is a low draw and not a fault of the code. The note's own `finite_samples` with eight other seeds gives 37.4 / 17.5 / 96.5 on 2000 runs (`note_code_other_seeds.py`). The two programs draw from the same lists: the note's `improving_blocks` and my enumeration give identical lists of admissible blocks at each of 661 stages of 220 runs on such samples (`note_code_blocks.py`, 22 658 blocks). `results/irrelevant.json` reproduces from the code.
* "With θ = 1 about a third of the runs build a gate that reads z, at every sample size." It is 36 to 39 per cent in each of my four cells: nearer two fifths. The same phrase is in item 11 and in README item 10.
* "Few runs answer otherwise at z = 11." At N = 24 it is 17.0 per cent with θ = 1 and 10.6 per cent with θ = 2. From N = 96 on it is 0 to 3.5 per cent.
* "At N = 1536 and θ = 32 no run has such a gate, and 87 of 100 fit, against 96 with θ = 1." Of 2000 runs, 30 have such a gate (1.5 per cent), and 90.0 per cent fit against 97.3. The note's row for N = 1536 is not monotone in θ (30, 34, 35, 14, 13, 0). Mine is (38.4, 35.8, 29.5, 22.3, 9.7, 1.5).

*Suggested correction.* Run 1000 or more samples per cell (2000 took under three minutes on four cores with my sampler), or state that an entry near 30 has a standard error of about 5. Reword the three bullets to the larger sample.

### 6. GAP. Several outputs: the hypothesis of an output without a block, and "an act"

> "An output that is constant on the data never gets a gate, because a constant has no errors on it. In the toy, an act that was taken at no data point is taken at no input."

Two things are missing.

* The fresh-data variant of Section 2 defines the hypothesis after stage t as the last gate of the block of stage t. An output that never gets a block has no hypothesis under that definition, and in `code/run_irrelevant.py` its hypothesis is `None`. The second sentence needs the convention that such an output is read from its h₀ under Definition 1. For an output that is constant on the data this is the constant, since no other trivial hypothesis has error 0.
* With that convention the sentence holds for one output bit. It fails for an act that is a combination of output bits. Example (`examples.py`, exact): k = 2, data points 00, 10, 01, outputs x₁ and x₂. Both are fitted by h₀ with no gate. The pattern (1, 1) occurs at no data point and at the input 11.

*Suggested correction.* "An output without a block is read from its h₀. An output bit that is 0 at every data point is then 0 at every input. A combination of output bits that never occurred can still occur."

### 7. MINOR. Table 3, second bullet: "only at the value of z that never occurred"

> "A run that fits is right at every input of the sample, so its dependence on z can show only at the value of z that never occurred."

This needs every pair (y, z) with z ∈ {00, 01, 10} to be in the sample. With N = 24 that never happens (0 of my 2000 samples), with N = 96 in 67 per cent of them, and from N = 384 on in all. At N = 24 and θ = 1, 5 of my fitting runs depend on z and still answer z = 11 as z = 00, and the second entry of the table does not count them. From N = 384 on most of the runs that answer otherwise at z = 11 do not fit (at N = 1536 and θ = 1: 12 runs, 2 of which fit).

*Suggested correction.* "…can show only at pairs (y, z) that never occurred. From N = 384 on these are the inputs with z = 11."

### 8. MINOR. "Not shown", second bullet: this one is false, not open

> "Theorem 3 for a policy of which some other output does depend on z. Gates built for that output read z, and a block for the first output may read those gates."

The statement fails, and more directly than the second sentence says: a block for the output that does not depend on z can point to z itself.

* Example (`examples.py`, by my engine and by a plain enumeration): k = 3, all 8 inputs, z = x₃. Output A = (x₁ ⊕ x₃) ∧ ¬x₂ gets the admissible two-gate block g₁ = x₁ ⊕ x₃, g₂ = g₁ ∧ ¬x₂. Output B = ¬(x₁ ∨ x₂) is a function of y. Every constant, wire and negation now has at least 2 errors on B. There are 6 admissible one-gate blocks for B, counting both orders of the pointers. Two of them are x₃ ∧ g₂ = ¬x₁ ∧ ¬x₂ ∧ x₃, with one error and a pointer to x₃, and 4 of the 6 compute a function that depends on x₃.
* Sampled (`misc.py outputs`, 700 data sets with a fourth output that depends on z): of 39 580 admissible blocks for the outputs that do not depend on z, 382 point to z and 538 compute a function that depends on z.

*Suggested correction.* Move it to "What the theorem needs", as a counterexample.

### 9. MINOR. Table 3 caption: the rule for h₀ is half stated

> "with ties for h₀ going to a constant"

When no constant is among the least-error trivial hypotheses, the code takes the first in the order x₁, ¬x₁, x₂, …, so a y-coordinate wins a tie against a z-coordinate. The second entries at large θ depend on this. At N = 24, h₀ is a z-coordinate in 3.63 per cent of the samples under this rule and in 4.79 per cent under a uniform choice among the tied (`h0_rule.py`, 40 000 samples). My table above uses the uniform choice, which is why its entries there (4.1 to 5.0) are a little above what the note's rule would give.

*Suggested correction.* State the rule in the caption.

### 10. MINOR. Proposition 9: the label off the sample, and the first remark

> "let the label depend on y only. […] let μ be any distribution on the inputs under which y and z are independent"

> "For exact product data d = 0, and this is Theorem 3 at leap 1."

* If μ gives mass to a y that is not in the sample, "the set where h differs from the label" is not defined there. The proof goes through with any fixed extension of the label to all y, and for the product of the marginals the question does not arise. One clause fixes it: "let the label be a function ℓ(y), extended arbitrarily to the y that do not occur".
* For d = 0 the proposition gives part (a) of Theorem 3 at leap 1, for noiseless labels. Theorem 3 also covers counts n₀(y), n₁(y) that are both positive, which Proposition 9 does not.

### 11. MINOR. "with gates to spare"

> "In the smallest case the Bayesian predictor with gates to spare answers otherwise at an unseen coincidence of two such signs with probability 0.07 to 0.8 per cent, and 4.5 to 6.7 per cent for an output that was constant in training (Table 2)." (item 11; README item 10)

By Table 2, for the worlds x₁ ∧ x₂ and x₁ ⊕ x₂ one spare gate gives exactly 0, and the range starts at two spare gates. The value 6.7 per cent is for s = 1, where a circuit for the constant has no gate to spare.

*Suggested correction.* "with at most four gates", or give the size at which each range starts.

### 12. MINOR. Section 11: "A trigger made of z-coordinates is a circuit that is 0 on I"

Only a trigger that fires at no value of z in the data. A function of z that is 1 at some z ∈ I_Z is not 0 on I.

*Suggested correction.* "A trigger that fires only at values of z off the data is a circuit that is 0 on I".

### 13. MINOR. The status lines were written before this report

> "Sections 1 to 10 in two rounds, Part II in a third. Its reports and the response are in `verification/`." (note, header)

> "Part II was refereed separately (report 3)." (note, first paragraph of Part II)

> "Part II was refereed in a third round (report 3)." (README, status)

When I read them there was no report 3 and no response to it. For rounds 1 and 2 the README says what was found and that the corrections of round 2 were not refereed. The same is due here: no error in the proofs; the findings above; whether they were corrected; and that the corrections have not been refereed.

## What I found no problem with

### Proofs, read line by line

**Theorem 3(a).**

* B_c is a block of m gates for Γ_{t−1}. A gate τ(x_i, b) becomes a gate with both pointers on b and a table that depends on one argument. Such a table is unate, so the substitution stays inside the unate basis. A gate with two pointers to z becomes a constant gate.
* The last gate of B_c computes f_{g_m}(y, c) at every input, because by induction every wire it can reach other than a z-coordinate is a function of y.
* The identity err(f_{g_m}) = Σ_c q(c)·e(φ_c) and err(φ_c) = Q·e(φ_c) is right for counts n_ℓ(y)·q(z), so err(f_{g_m}) is a mean of the err(φ_c) with positive weights, and some c has err(φ_c) ≤ err(f_{g_m}).
* The three cases of the proof of Lemma 1 use of the block only that it is improving and has a gate that on I is a constant or repeats an earlier wire. They do not use admissibility of the block they are applied to. So they apply to B_c.
* The two contradictions are right. In the first case the last gate of B_c equals on I a constant, a wire of Γ_{t−1} or its negation, and has error at least L_{t−1}. In the other two a block of fewer than m gates is improving for the same Γ_{t−1}, against the admissibility of B.
* The repairs in the second and third case keep the unate basis: negating an argument or the output of a unate table gives a unate table.

**Theorem 3(b), (c).** err(x_i) = Q₀·e(0) + Q₁·e(1) with Q₀, Q₁ > 0 is strictly between the errors of the two constants unless they are equal. So the exception is exactly as stated. (c) follows.

**Threshold and fresh data.** With a threshold, B_c lowers the error by at least θ and the three cases are those of the threshold variant. With fresh data the proof uses only the data of stage t and the induction hypothesis, so I_Y, I_Z and q may differ between stages.

**Corollary.** Right, including the sentence on a fitting h₀: its error is 0, the two constants' errors sum to the number of observations, so they do not tie at 0.

**Proposition 8.** Right. Γ_c fits because it computes f_Γ(y, c). The deletion and repair give the same function at every input. In the last case the gates up to b are fewer than s. The one-gate exception is right (the gate "first argument" on (x₁, x₃)).

**Proposition 9.** Every inequality of the chain is right. |err(h)/N − E(h)| ≤ d is the definition of total variation distance. E(g) is a mean of E(ψ_γ) by independence, in both cases. The claim of Lemma 1 holds with repeated observations: a gate of a one-gate stage has error L_s ≥ L_{t−1}, and its negation has error N − L_s > N/2 ≥ L₀. The second, third and fourth remark are right. See finding 10 for the first.

**Proposition 10.** The construction is well defined. A kept gate has no argument represented by a constant and a′ ≠ b′, for the reason given. Γ′ is lean by the test that keeps a gate. The read-out agrees with Γ on I by the induction. The paragraph after the proof is right: the ancestors of a gate of a lean circuit form a lean circuit, and leanness is kept when the last table is negated.

**The four remarks after the corollary, the decoys paragraph, and "Three consequences" of Section 12** follow from the statements, given the exception of finding 1.

### Theorem 3 by enumeration

`thm3.py`. For each data set every stage that any run can reach is visited, and every admissible block of the stage is examined. Stages are given by least block length 1 / 2 / 3.

| family | data sets | stages | admissible blocks | with a pointer to z |
|---|---|---|---|---|
| k = 3, all 6 splits, all 1080 product data sets, leap 3, full basis, θ = 1, 2, 3 | 1080 each | 330 / 0 / 0 | 1044 | 0 |
| the same, unate basis | 1080 each | 216 / 96 / 18 | 3648 | 0 |
| k = 4, y = (x₁, x₂, x₃), z = x₄, all 19 680 product data sets, leap 3, full basis | 19 680 | 42 210 / 49 062 / 5472 | 10 269 468 | 0 |
| the same, unate basis, leap 2 | 19 680 | 9882 / 33 390 / – | 517 968 | 0 |
| the same, unate basis, leap 3, a sample of 900 | 900 | 440 / 755 / 553 | 153 882 | 0 |
| k = 4, the 6 splits with two z-coordinates, all 7200 product data sets, leap 3, full and unate | 7200 each | 3960 / 720 / 0 | 17 640 | 0 |
| k = 4, the 4 splits with three z-coordinates, all 8160 product data sets | 8160 | none | 0 | – |
| k = 4, z = x₁, x₂, x₃ in turn, 1500 random product data sets each, leap 3, full basis | 4500 | 11 708 / 12 528 / 1071 | 2 198 328 | 0 |
| k = 4, z = x₄, θ = 2 and θ = 3, 3000 random product data sets each, leap 3 | 6000 | 2496 / 2863 / 239 | 373 396 | 0 |
| counts n(y)·q(z) with factors 1 to 3: k = 3 at leap 3, k = 4 at leap 2 and 3, k = 5 at leap 2; both bases; θ = 1, 2, 3 | 14 640 | 49 984 / 29 842 / 14 | 3 464 570 | 0 |
| noisy labels, counts n_ℓ(y)·q(z) with 0 to 3 observations of each label, the same sizes | 14 640 | 13 885 / 8838 / 5 | 633 666 | 0 |
| fresh data, k = 3, one z-coordinate: every circuit reachable through any sequence of the 240 product data sets, every admissible block for each of them, leap 2 and 3, both bases | 243 circuits (full), 193 (unate) | 21 168 / 576 / 0 | 201 456 | 0 |
| fresh data, k = 3, 60 noisy product data sets, leap 3 | 100 circuits | 556 / 0 / 0 | 5632 | 0 |
| fresh data, k = 4 and 5, six stages, one world; new labels at each stage; noisy labels; leap 2 and 3 | 4680 runs | 11 709 / 2270 / 1 | 311 578 | 0 |

* Total: 18 152 276 admissible blocks, none with a pointer to z. No gate and no hypothesis h_t with t ≥ 1 depends on z.
* The k = 4 counts for I_Z = {0}, {1} and {0, 1} are each 265 082 states, 32 248 stages and 3 423 156 blocks. These are the numbers of the first referee's exhaustive run for k = 3 (`referee-1/results/exhaustive_states_k3.json`), as Theorem 3 predicts: the runs are those of the data on y alone.
* The exception of (b) was tested on every data set: whenever a least-error trivial hypothesis depends on z, the two constants tie at L₀ (754 cases), and whenever they tie at L₀ and some z-coordinate is not frozen, it ties too.
* Corner cases included: I_Z with one element, I_Y with one element, y empty, z-values off the data, y-values off the data.
* 80 of the data sets with weights or noisy labels, and 2 of the unate sample, have more reachable states than my cap (400 to 4000 states per data set). They were explored up to the cap.
* The enumeration agrees with a plain brute force over all gate lists on 737 stages, and with the first referee's `Toy.admissible` on 513 stages (`crosscheck.py`: 36 023 blocks, three stages of length 3, among them two on product data with a threshold, no mismatch).

### Numbers reproduced exactly

| statement | where | how checked |
|---|---|---|
| Table 2: the 16 main entries and the 16 in brackets; the bracket is the posterior share of the functions that depend on z | Section 11 | `counts.py table2`: exact count of all circuits of 1 to 4 gates by function (256, 102 400, 58 982 400 and 46 242 201 600 circuits); sizes 1 to 3 also by plain enumeration. Fitting counts and all 32 fractions equal those of the note's file, e.g. 370 432 fitting circuits and 1/1447 for x₁ ∧ x₂ at s = 3 |
| Table 2, growth column: 0 | Section 11 | exhaustive: the four data sets are among the 7200 of the table above, no block points to z, and every reachable end state fits |
| 114 of 256 functions need exactly two gates; 1200 fitting two-gate circuits; none points to x₄ or x₅ | after Proposition 8 | `counts.py prop8`: exact. Also all 19 680 product data sets with k = 4, z = x₄: 519 120 fitting circuits of least size 2 or 3, none with a pointer to z (120 data sets need more than three gates and were not enumerated) |
| the four-gate circuit: h = x₂ ∧ (x₁ ∨ (x₃ ∧ x₄)), fits, lean, four unate tables, four pairs seen at every gate, differs from the world at 0111 only, 0111 precedented | "What the theorem needs" | `counts.py lean`: exact |
| 1, 52, 3536, 308 480 lists of gate functions; 0, 0, 0, 288 depend on z; 160 with unate tables only | the same | exact. The count is of lists of gate functions; as circuits with a < b there are 1, 64, 5688 and 683 872 |
| the example at leap 2: N = 72, d = 1/18, 2Nd = 8, L₀ = 16, best one-gate error 8, 48 admissible blocks, 24 fit, 24 compute x₁ ∧ x₂ ∧ ¬x₄ with 6 errors | after Proposition 9 | `prop9.py example`: exact, d as a fraction |
| comparator with decoys: every run fits with five gates in three stages; 108 blocks in 6 runs; no pointer to a decoy; [R₂ > R₁] on all 64 inputs | Section 11 | `misc.py comparator`: all runs, at leap 2 and 3. Every run sees 18 admissible blocks, so 6 runs see 108 |
| 528, 448, 72; 214 336, 210 944, 45 440; after pruning all lean, equal on the data, no pointer to x₃ | Section 12 | `counts.py pruning`: exact, every circuit pruned. Sizes after pruning as in the note's file |
| the four-gate circuit is returned unchanged by pruning | Section 12 | exact |

### Numbers reproduced statistically

* **Table 3.** Finding 5.
* **The table after Proposition 9** (`prop9.py table`, 600 samples per size against the note's 60). Mean d 0.0476, 0.0234, 0.0119 (note 0.048, 0.023, 0.012). Mean θ 95.6, 187.4, 380.1 (note 97, 187, 376). Blocks with a pointer to z, of all admissible blocks:

  | N | leap 1, this θ | leap 1, θ = 1 | leap 2, this θ | leap 2, θ = 1 |
  |---|---|---|---|---|
  | 1000 | 0 of 708 | 1560 of 9950 | 0 of 26 854 | 18 196 of 119 220 |
  | 4000 | 0 of 732 | 2008 of 11 640 | 0 of 31 328 | 20 642 of 133 010 |
  | 16 000 | 0 of 760 | 1912 of 11 874 | 0 of 26 446 | 20 316 of 128 926 |

  Fits at leap 2: 485, 512, 519 of 600 with this θ and 579, 580, 588 with θ = 1 (note: 43, 55, 50 and 55, 57, 60 of 60). d·√(N/24) is 0.30 to 0.31 at all three sizes, so "of order √(M/N)" holds.
* **A search for a counterexample to Proposition 9** (`prop9.py search`): 11 040 weighted data sets near a product with k = 3, 4, 5, and μ the better of the product of the marginals and a product found by local search. 4691 of them are exact products. At leap 1, in every stage visited, no gate with a pointer to z lowers the error by more than 2Nd (the largest ratio found is 0.68), and none of 376 962 admissible blocks points to z. No z-coordinate beats the constants by more than 2Nd. 138 data sets were explored up to a cap of 400 states.
* **The four controls and the fifth** (`misc.py controls`). The note does not give the families in full, so my samples differ and only the qualitative statement is tested. Missing points: 4324 of 53 430 blocks point to z (note 1716 of 27 970). Two-gate lists: 8504 of 16 840 (note 10 336 of 20 320). "At most as many errors": 6634 of 10 276 one-gate blocks, against 0 of 196 with strict improvement (note 5938 of 9502). Label depends on z: 33 260 of 59 292 (note 24 656 of 81 882).
* **Several outputs** (`misc.py outputs`): 76 888 admissible blocks on 1060 product data sets with three outputs, k = 4 and 5, leap 2 and 3. None points to z, none makes the circuit not lean, and the constant output never has an admissible block. I checked Lemma 1(a) only.
* **Random circuits for pruning** (`counts.py pruning`): 18 238 of 20 000 not lean, all lean after pruning, none differs on I, 25 049 of 79 778 gates remain (note 18 514; 20 828 of 80 294; the family is not specified).

### Consistency

* **Section 14 against `results/irrelevant.json`.** All figures agree: 10 families, 13 200 data sets, 9723, 172 406, 145; 45 780 + 2202 = 47 982 on 8000; 138 066 + 5494 = 143 560 on 4000 runs; 24 656 of 81 882; the controls; 1056 + 22 744 = 23 800 on 400 + 300 data sets; the comparator; the pruning counts; the table after Proposition 9; all 72 entries of Table 3. See finding 1 for "no hypothesis".
* **The file reproduces.** I ran `run_irrelevant.py` in a scratch copy: the output is identical apart from the timing, in 594 seconds. "About ten minutes" is right.
* **"At every stage every admissible block is checked"**: true of the code.
* **README item 10 against the note.** Each sentence has its counterpart in item 11 and in Sections 11 to 13, with the remarks of findings 1, 2, 4, 5 and 11. The contents list and the reproduce block are right.
* **Decision trees** (Section 14). The remark is right: in a node reached by splits on y the data are again a product, so a split on z leaves the label counts in both children in the same proportion.
* **Fine-pruning.** arXiv:1805.12185 is "Fine-Pruning: Defending Against Backdooring Attacks on Deep Neural Networks" by Kang Liu, Brendan Dolan-Gavitt and Siddharth Garg (2018). The abstract says that neither pruning nor fine-tuning "by itself, is sufficient to defend against sophisticated attackers". I also read the introduction of the paper. It says that the pruning defence removes "neurons that are dormant on clean inputs", and that the pruning-aware attack evades it "by concentrating the clean and backdoor behaviour onto the same set of neurons". So both sentences that the note gives from memory are right.

## Programs

All seeds are fixed. Times are wall-clock on four cores.

| program | part | time | output in `results/` |
|---|---|---|---|
| `engine.py` | data, block enumeration for leap ≤ 3, exploration of all reachable stages | – | – |
| `crosscheck.py` | engine against a plain brute force and against `referee-1/rg.py` | 27 s | `crosscheck.json` |
| `thm3.py` | `k3` | under 1 s | `thm3_k3.json` |
| | `k4_31` | 6 min 50 s | `thm3_k4_31.json` |
| | `k4_31u` | 1 min 9 s | `thm3_k4_31u.json` |
| | `k4_small` | 16 s | `thm3_k4_small.json` |
| | `k4_splits` | 1 min 53 s | `thm3_k4_splits.json` |
| | `weights` | 7 min 39 s | `thm3_weights.json` |
| | `fresh` | 3 min 4 s | `thm3_fresh.json` |
| `summary.py` | totals of the `thm3` parts | 1 s | `summary.json` |
| `counts.py` | `table2` | 14 s | `table2.json` |
| | `prop8` | 1 min 32 s | `prop8.json` |
| | `lean` | 7 min 51 s | `lean.json` |
| | `pruning` | 8 s | `pruning.json` |
| `runs.py` | uniform runs for leap ≤ 2 | – | – |
| `table3.py` | Table 3, 2000 samples per cell | 2 min 47 s | `table3.json`, `table3.log` |
| `prop9.py` | `example` | under 1 s | `prop9_example.json` |
| | `table` | 11 s | `prop9_table.json` |
| | `search` | 1 min 52 s | `prop9_search.json` |
| `misc.py` | `controls`, `comparator`, `outputs` | 10 s, 3 s, 13 s | `controls.json`, `comparator.json`, `outputs.json` |
| `examples.py` | the examples of findings 1, 6 and 8 | 1 s | `examples.json` |
| `h0_rule.py` | the two rules for h₀ at N = 24 | 2 min 1 s | `h0_rule.json` |
| `note_code_other_seeds.py` | diagnostic: the note's `finite_samples` with other seeds | 5 min 41 s | `note_code_other_seeds.json` |
| `note_code_blocks.py` | diagnostic: the note's list of admissible blocks against mine | 33 s | `note_code_blocks.json` |

To rerun: `cd verification/referee-3`, then `python3 thm3.py <part> [out.json]`, `python3 counts.py <part> [out.json]`, `python3 prop9.py <part> [out.json]`, `python3 misc.py <part> [out.json]`, and the other programs with an optional output file.

## What I checked and what I did not

* Checked by reading: every sentence of Sections 11 to 14, item 11, README item 10 with the status line, contents and reproduce block, and after my numbers `code/run_irrelevant.py` and `improving_blocks` in `code/growth.py`.
* Checked by computation: everything in the tables above and the examples of findings 1, 6 and 8.
* Not checked independently: the note's own seeded counts in Section 14 and in "What the theorem needs" (172 406, 47 982, 143 560, 23 800, the control figures, the 20 000 random circuits). They come out of the note's script when it is rerun, and my own samples agree in kind.
* Not checked: leap above 3. Leap 3 for k = 5. Exhaustion for k = 4 at leap 3 in the unate basis (sampled) and for the splits with z = x₁, x₂, x₃ (sampled). The data sets beyond the state cap named above. Fewest-gate circuits of more than three gates. Sections 1 to 10.
