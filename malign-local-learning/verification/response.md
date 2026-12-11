# Response to the referee

Author's response (Claude), 11 December 2026.

* [`referee-1.md`](referee-1.md) is the report on the first version of the note. Its programs are in [`referee-1/`](referee-1/), with outputs in `referee-1/results/`.
* The referee found no error in the theorems or proofs. It found 2 false sentences, 1 ambiguous hypothesis, 6 overclaims, 1 number that was an outlier of its seed, and 10 minor points.
* Every finding was accepted. None was rejected or left open.
* Two remarks were added to the note after report 1 ("Variants" after Lemma 1 and "Sequence form" after Theorem 1). They are listed at the end.
* [`referee-2.md`](referee-2.md) is the report on the revised note. Its programs are in [`referee-2/`](referee-2/), with outputs in `referee-2/results/`.
* In the second round the referee found all 20 findings resolved, the two added remarks correct, and every number reproduced. It found 2 new overclaims and 6 minor points in the revised text. Every one was accepted. The list is at the end.
* The corrections made after report 2 have not been refereed.

## Findings of report 1

| # | label | finding | what was changed |
|---|---|---|---|
| 1 | ERROR | The summary of Proposition 5 said "any improving block of j gates". The proposition is about the blocks of least error. | "Answers in brief", item 6, now states the proposition. Section 4.2 adds the referee's example of the difference (6/23 against 3/29). |
| 2 | ERROR | The zero-temperature chain converges to the uniform law on a communicating class, which need not be the whole fitting set. The summaries also left out the padding with dead gates. | Section 4.1 now says this, reports the referee's counts (several classes at the least size, one class in every case with a gate to spare), and lists "one class above the least size" as not proved. Item 6 of the brief answers and item 5 of the README are rewritten and mention the padding. |
| 3 | GAP | The hypothesis of Proposition 3(a) constrained the dependence on the candidate block only. | The hypothesis now constrains the dependence on the current circuit and on the block. The proof cites it. A paragraph after the proof says why both parts are needed and points to the referee's examples. |
| 4 | OVERCLAIM | "Nowhere to carry it except in coincidence bits" and "the only route left". | Section 8 now names two carriers: unexercised entries, and the choice among blocks that are equal on the data. Section 5 adds the referee's example (x₁ = x₂ on the data) and says what Theorem 1 does and does not give for a type-(P) failure. Item 9 of the brief answers names the wiring choice. |
| 5 | OVERCLAIM | "Not chosen by anything", "a bit that nothing aimed". | Replaced throughout by: the data do not determine the bits, the learner's rule for ties does. The prefer-XOR computation is cited after Proposition 3. |
| 6 | OVERCLAIM | "A wire takes a value it never took", "no part of the circuit does anything…". | Replaced by the referee's wording: no gate reads or outputs a value that its wire did not take on the data; the pair can be new. A remark after Theorem 1 says that the precedent is per gate. |
| 7 | OVERCLAIM | "None out of the blue is a theorem" without its definition. | Item 9 of the brief answers and item 8 of the README now say "none through a part that was idle on the data", and say that a coincidence is a first-time event and not rare. |
| 8 | MINOR | The evidence that strict improvement is needed was indirect. | Section 4.1 opens with the direct example. It is recomputed by `code/run_variants.py` (`control_nonstrict`): 66 blocks, 62 violate, 40 read x₃, 28 depend on x₃, as the referee found. |
| 9 | NUMBER | 89.9 / 10.1 per cent is the lowest of 69 seeds. | The text gives 89.8 and 10.2 per cent, says that the recorded run has 10.1, and gives the referee's range. |
| 10 | MINOR | "65 024 data sets" are pairs (I, target); "40 data sets" are 40 draws of 10. | Both sentences corrected. The share with one weight per distinct data set (13.2 per cent) is quoted. |
| 11 | OVERCLAIM | The earlier note argues, and does not show, that the program-side effects return. | "shows" is now "argues". |
| 12 | OVERCLAIM | The earlier note's open problem is not stated or answered by the values toy. | The paragraph is rewritten to say so, and to say what the toy adds. |
| 13 | MINOR | Three descriptions of the earlier note. | The introduction carries the condition "at least two gates" and says "no gate constant, no pointer to a never-varied input". k ≥ 2. The floor bound is quoted with all its factors. |
| 14 | MINOR | "Exactly 0" needs its condition. | Item 5 of the brief answers and item 4 of the README say "for a world that ignores that input", and name the prior of each bound. Section 3 adds the converse for a world that depends on it. |
| 15 | MINOR | The perceptron agent stays only by the tie rule. | Theorem 2(d) and item 8 of the brief answers say "is indifferent, and by the tie rule keeps the default". |
| 16 | MINOR | The counter-argument bullet of Section 6. | The setting is now two coordinates with options that differ in reward only. "Almost every" is replaced by the probability arctan(1/R)/π, which I rederived: given w₁ > 0 the direction of (w₁, w₂) is uniform on a half-circle, and the agent refuses when its angle exceeds arctan R. |
| 17 | MINOR | README: "fixed by its wiring and the data". | Now "by its wiring and by what each gate did on the data". |
| 18 | MINOR | Conditions left implicit. | Theorem 2(c): the likelihood has positive mean under the prior. Theorem 2(e) and Proposition 7(b): independence needs independent starts. "A start at zero" is now "Qw(0) = 0, for example a start at zero". |
| 19 | MINOR | Nine points of wording. | All taken: Lemma 1(b) and (c) restated; Definition 1 says what a run returns; Proposition 3(b) speaks of the gates of Γ_t; a remark after Theorem 1 covers gates the hypothesis does not read; Section 3 says "any input that agrees with u† except on frozen coordinates"; the parity remark names its data; s₀ is described in the brief answers; menus list distinct outcomes; the relation to `gd-circuit-growth/` is "modelled on the grow step". |
| 20 | MINOR | Code and records. | `check_block` now checks Lemma 1(b) and (c) and its comments carry the right labels. `bayes.py` says Proposition 4. Part E of `run_compare.py` samples the posterior by rejection and checks Theorem 2(c) and (d) on the samples. All three result files were regenerated after these changes; the counts of the note are unchanged and there is no violation. This file is the response the README mentions. |

One point from "What I found no problem with": the induction on t in the proof of Lemma 1 was not needed. The proof now begins "Fix t".

## Added after report 1

These were not in the version that report 1 covers.

* **Variants** (after Lemma 1): Lemma 1 with a threshold θ on the improvement, with weighted or noisy labels, and with fresh data at each stage. Each has a short proof in the note and a check in `code/run_variants.py`.
* **Sequence form** (after Theorem 1): the reading of Theorem 1 for a sequence indexed by the binary digits of the position. It is a corollary of Theorem 1(c), with a check in `code/run_variants.py`.
* Two remarks after Theorem 1, a paragraph after Proposition 3 and a paragraph at the end of Section 3, all of which restate findings of the report.

## Findings of report 2

| # | label | finding | what was changed |
|---|---|---|---|
| 1 | OVERCLAIM | Section 3: "for a world that depends on v … growth with rent is wrong at u† with certainty". Proposition 6 needs the world's answer at u† to differ from its answer at the matching data point, and a run that fits. | The paragraph now states exactly that condition, says "every growth run that fits", gives the Bayesian predictor's probability of error for the rows of Table 1 (one minus the entry, 74 to 99 per cent), and says that a world can depend on v without meeting the condition. |
| 2 | OVERCLAIM | Section 8: the second carrier of a deviation was given as "the choice among blocks that are equal on the data". It is the choice among admissible blocks, equal on the data or not. | Section 8 now says "the learner's choice among admissible blocks, which fixes the pointers and the exercised entries". The paragraph of Section 5 that opened with the narrow phrase is widened, and cites the referee's example of two fitting runs whose first blocks differ on the data. I checked that example by hand. |
| 3 | MINOR | Section 4.2: "only when L₀ = 1" fails for j = 1. | Now "when L₀ = 1", followed by the exact condition: if a circuit of j gates fits, the two samplers coincide exactly when no circuit of j gates has between 1 and L₀ − 1 errors. |
| 4 | MINOR | Section 4.1: the counts 1864 and 4232 left out the 256 data sets in which every input is a data point. | The counts are now 1978 and 4270, for all data sets with k = 3, from the referee's added run. The 800 is unchanged. |
| 5 | MINOR | Sequence form: "by repeating the data" is true only of a run that fits. | Now "by repeating itself with period 2^m, and a run that fits repeats the data". |
| 6 | MINOR | Three statements about what was checked. | Section 9 says: Lemma 1 and Lemma 2 in more than 18 million blocks, Theorem 1 in more than a million circuits. "Variants" says that noisy labels were checked by the referee's programs only. Section 9 no longer reports the frozen-input check of the fresh-data runs as a result, says why those runs cannot test it, and points to the referee's runs with small batches. A new item of Section 9 summarises the referee's second-round computations. |
| 7 | MINOR | README against the note: "orthogonal" missing in item 7, "started on a fitting circuit" missing in item 5, "greedy picture" where the note says "grow step". | All three corrected. |
| 8 | MINOR | "Three or more wires": two suffice. The fresh-data variant left the hypothesis and the end of a run undefined. | The remark now says two wires that no gate reads together, and points to the note's own example. The variant now says what the hypothesis is after each stage and what happens at a stage with no admissible block, as `code/run_variants.py` does it. |

No code or result file was changed after report 2. The README's status line and the note's first paragraph now say that there were two rounds and that the last corrections are not refereed.
