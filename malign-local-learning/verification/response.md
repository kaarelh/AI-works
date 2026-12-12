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

## Added after report 2: Part II

Part II was written on 12 December 2026, after report 2: Sections 11 to 14 of the note, item 11 of its brief answers, item 10 of the README, `code/run_irrelevant.py` and `results/irrelevant.json`. Sections 1 to 10 were not changed for it, apart from one forward reference after Theorem 1. Part II was refereed in a third round ([`referee-3.md`](referee-3.md), programs in [`referee-3/`](referee-3/)). The version that the referee read is commit `02b3d507` of the working branch.

## Findings of report 3

The referee found no error in Theorem 3, its corollary or Propositions 8, 9 and 10, and reproduced every exact number of Part II. Its count: 0 ERROR, 1 GAP, 4 OVERCLAIM, 1 NUMBER, 7 MINOR. I checked each finding before changing the text. The examples of findings 1, 6 and 8 are recomputed by `code/run_irrelevant.py` (`examples_after_report_3`), with the referee's results.

| # | label | finding | what was changed |
|---|---|---|---|
| 1 | OVERCLAIM | The summaries dropped the exception of Theorem 3(b): a run without a gate returns h₀, and h₀ can be a z-coordinate when the two constants tie. | Item 11 of the brief answers, README item 10 and the first paragraph of Part II now say "once a run has built a gate" and name the exception. A new paragraph after the corollary gives the referee's example (recomputed: ten trivial hypotheses tie at 8 errors, no one-gate block improves, 600 admissible blocks at leap 2, none with a pointer to x₄) and the remedy: a learner that takes a constant for h₀ whenever a constant has the least error has no exception. Section 13 makes that rule a hypothesis of "with certainty". The decoys remark says "a hypothesis with a gate". Section 14 says that the final hypothesis of each run with a block is tested and that h₀ is not drawn. The program now also checks that in each of the 145 data sets with a tie for h₀ the two constants tie at the least error. |
| 2 | OVERCLAIM | "varied independently" and "varies at will" also describe a sample in which z is drawn independently, and there Table 3 applies. | Item 11, Section 13, the forward reference after Theorem 1 and the README now say "varied in an exact product with everything else (every situation under every setting)". Item 11 and the README add that a feature varied without an exact product is not covered. |
| 3 | OVERCLAIM | Section 13, "in two ways only": a classification, not a proved dichotomy, and the second way was undefined. | Rewritten on the lines the referee suggested. On exact product data a hypothesis with a gate has one way. Where the data are not an exact product for a feature, Theorem 3 says nothing and the feature can be read, with three examples from the note. The text says that this is a classification and not a second theorem. |
| 4 | OVERCLAIM | The threshold statements read as if a threshold gave the property on a sample. It is proved for one-gate blocks and θ > 2Nd only; the exception for h₀ gets wider under a threshold; the README dropped the size of the threshold; the fit was reported for leap 2 only. | The table of Section 13 says "unless the blocks have one gate and the threshold is above 2Nd". Section 14 says "proved to do so only with one-gate blocks and a threshold above 2Nd". Item 11 and the README say "no gate reads z" in place of "restores the theorem", give the size of the threshold, and give the price in fit at leap 1. The third remark after Proposition 9 and the last bullet under Table 3 say that the exception for h₀ gets wider with θ. The table after Proposition 9 was rerun with 300 samples per size, and the paragraph under it gives the fit at leap 1 (42, 38 and 40 of 300 with this θ against 80, 87 and 91 with θ = 1) next to the referee's figures. |
| 5 | NUMBER | Table 3 had 100 runs per cell. The cell N = 24, θ = 1 was a low draw, and three bullets under the table rested on such draws. | Table 3 was rerun with 1000 samples per cell. The three bullets are rewritten to the new numbers: 36 to 41 per cent of the runs with θ = 1 build a gate that reads z; at N = 24, 17.9 per cent answer otherwise at z = 11; at N = 1536 and θ = 32, 1.3 per cent still have such a gate and 89.3 per cent fit. Of the 72 new entries, 70 are within two standard errors of the difference from the referee's table of 2000 per cell, and the largest difference is 2.7 standard errors. The caption gives the standard error. "About a third" is replaced in item 11 and in the README. |
| 6 | GAP | Several outputs: an output without a block has no hypothesis under the fresh-data variant, and "an act taken at no data point is taken at no input" holds for one output bit only. | The paragraph now says that an output without a block is read from its h₀ as in Definition 1, that for an output which is constant on the data this is the constant, and that the statement is about one output bit. It gives the referee's example of a new joint pattern (recomputed). |
| 7 | MINOR | "can show only at the value of z that never occurred" needs every pair (y, z) to be in the sample. | Now "only at pairs (y, z) that never occurred", with the share of samples that contain every pair (none at N = 24, 62.5 to 66.2 per cent at N = 96, all from N = 384 on) and the number of such runs that fit (5 of 59 in the rows N = 384 and N = 1536). |
| 8 | MINOR | "Not shown", second bullet: with another output that depends on z, Theorem 3 is false and not open. | "What the theorem needs" has a new item with the referee's example (recomputed: 6 admissible one-gate blocks for B, 2 with a pointer to x₃, 4 computing a function that depends on x₃). The paragraph on several outputs and the table of Section 13 point to it. The bullet under "Not shown" now asks for a condition under which the theorem survives. |
| 9 | MINOR | The rule for h₀ among the non-constants was unstated, and it favoured a y-coordinate. | The rule is now: a constant if a constant has the least error, and otherwise a uniform draw among the trivial hypotheses with the least error. The caption of Table 3 states it. This is the rule of the referee's table. |
| 10 | MINOR | Proposition 9: the label at a y off the sample; the first remark. | The statement fixes the label at every y. The first remark says "noiseless labels" and "part (a) of Theorem 3". |
| 11 | MINOR | "with gates to spare". | Now "circuits of up to four gates … whenever the size leaves room for a trigger", in item 11 and in the README. |
| 12 | MINOR | "A trigger made of z-coordinates is a circuit that is 0 on I". | Now "a trigger that fires only at values of z off the data". |
| 13 | MINOR | The status lines announced report 3 and a response before they existed. | The first paragraph of the note, the first paragraph of Part II and the README status now say what round 3 found and that its corrections are not refereed. |

Also taken from the rest of the report. The referee read the introduction of the Fine-pruning paper and confirms the two sentences that Section 12 gives from memory; Sections 12 and 14 say so. Section 14 has a new list of what the referee's own programs covered and did not cover.

Changes to code and results after report 3:

* `code/run_irrelevant.py`: Table 3 with 1000 samples per cell and the table after Proposition 9 with 300 per size, both in worker processes with one seed per cell; the rule for h₀ of finding 9; more counts per cell (finding 7); the check on the exception of Theorem 3(b); `examples_after_report_3`.
* `results/irrelevant.json` was regenerated (951 seconds on four cores). Outside the two sampled tables every count is identical to the file that the referee read; I compared the two files key by key.
* The fit at leap 1 in the recorded run (13 per cent with the threshold, 29 without) is below the referee's (16 and 32 per cent). Four more batches of 300 with other seeds gave 13 to 17 and 29 to 36 per cent, so I take the difference to be sampling error.
* The referee's diagnostic `referee-3/note_code_other_seeds.py` called `finite_samples` as it was in commit `02b3d507`. With the present code it still runs, but it draws other samples, so its recorded output belongs to that commit.

None of the corrections after report 3 has been refereed.
