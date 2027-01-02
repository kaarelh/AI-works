# Reviews

All reviewers were separate Claude sessions told to attack the text. No person has checked anything.

## Round 1, on `claim-draft1.md` (two attackers, two literature searches, three independent designs)

What was wrong in draft 1, and what changed:

| finding | what happened to it |
|---|---|
| "Nothing is left for a prior to decide" holds only with unlimited digits. At any fixed precision, a T with a part to spare has malign copies of the same size. Built in tiny nets (error 1e-7 on ordinary strings, 1 at the trigger) and in GPT-2 small. | Became the centre of the note: Proposition 7, beliefs 3 and 4 |
| Theorem 1 of the draft was about vectors, not token strings | `token-theorem.md`; blends in Theorem 5 |
| It counted questions, while the protocol counted numbers | The count is now Theorem 4, and a lower limit |
| The "no room" theorem is empty once answers are rounded | Dropped |
| The optimal-design theorem assumed independent noise, and small changes of the weights | First dropped, back as Theorem 6 with both conditions stated |
| "No smaller net fits" was assumed about T | The protocol now keeps all settings of the public size, so T is always a survivor and nothing is assumed |
| With sampled text, the cost grows with the length of the runs | Theorem 9 |
| The first theorem and the protocol's loop are known | Credited in section 9 |

The three designs were made without seeing the draft. All three arrived at: ask for numbers; keep every model that fits; before release, go through all contexts by computation and ask where survivors disagree. The note takes Theorem 5 and the phrase "no off switch" from one of them, the first form of Theorem 9 from another, and `text-fallback.md` from the third.

## Round 2, on the third draft of the note (five reviewers: proofs, red team, meaning, code and numbers, fresh reader)

| finding | what happened to it |
|---|---|
| **The best malign copies in the small text model are not swaps.** They nudge all weights a little: with T's own values back in every neuron, the malign answer stays. The draft said a swap is about the best one can do. | Section 4 now has two ways to hide, and belief 4 is about a third |
| "If T isn't of the form F, step 2 ends up empty, a loud failure" is false when T differs on rare contexts only. In a toy, 143 of 150 such cases were released silently. | Section 3, "What is taken on trust" |
| Theorem 3 of the draft (no off switch) needs exact real arithmetic. In 32-bit arithmetic a detector in GPT-2 small is silent bit for bit. | Said at Theorem 5 |
| The loop always ends, smooth or not. Hidden copies cost one question each, so only very many matter. | Lemma 3, Theorem 4 |
| Rounding hardly protects a malign copy; noise does | Section 5 |
| Hidden dice cost n times K, not only n | Theorem 9. The proof combines two reviewers' |
| The GPT-2 copy fires on most sentences with " bicycle", and its output weights are far longer than any in GPT-2 | Said in section 5 and `tests.md` |
| In 16-bit arithmetic ordinary text never shows that copy. Random strings do. | Section 5 |
| The same weights give other last digits with another number of threads or with a cache | Section 5, belief 2 |
| In the test of the whole protocol, 6 of the 56 questions did contain the trigger, because the survivors disagree there | `tests.md`, with two more seeds and a run where the trigger was forbidden |
| "12 questions, too few" was not too few by the count: a wrong setting fits all 12 answers to 4e-6 | `tests.md`, as a warning |
| Two literature claims were too broad | Corrected in section 9, after opening the four papers |
| Red team: nudges hide 10 to 500 times better than swaps in small nets. Asking at the worst places cures it, more random questions don't. | Section 4(a), section 7 |
| Red team: very wide nets have spare parts that cost next to nothing (2e-11 at 64 neurons for a state of size 4), and a malign swap was built there | Section 4(b), section 7, lower odds that the check passes for every string |
| A second check, among the smallest survivors only | Step 6 of the protocol |
| The draft hid its catch until section 4, and contradicted itself in seven places | Rewritten from the reader's trial version |
| Odds too high: the five reviewers gave 80, 82, 83, 85 and 88% for the first row, where the draft had 90%, and 35 to 60% for the second, where it had 65% | Now 85% and 50%, and the last rows were cut a lot |


Scripts and logs of the tests cited: `reviewers/`. They are kept as the reviewers left them, with paths of the machine they ran on.

## Round 3, on the final text (one referee: proofs line by line, numbers against the logs)

The core proofs held. What changed:

| finding | what happened to it |
|---|---|
| A nudge may show only as 1/√(R·p) on a single number, p the numbers per question, not 1/√R. For 10¹² weights that is 3e-12, not 1e-6. | Sections 4 and 8, `proofs.md`. The odds stay: the count of numbers makes up for it (Theorem 6) |
| In the test of the whole protocol 700 of the 2,200 candidate strings held the trigger, which wasn't said | Rerun by the referee with evenly drawn candidates. It still finds the trigger (5, 8, 8 of 32 questions; 2 by chance). I recomputed the errors from the saved fits |
| The n·K bound is for a class made on purpose, not for LLM weights | Said wherever it is used |
| `text-fallback.md` needs a T whose replies repeat | Said |
| Theorem 4 needed a sharper a(w'); Theorem 6 whole numbers of questions; Proposition 7 large weights | Added |
| Digits with chosen dice: 3.3·(2d + log₁₀(1/p)), not 3.3·(d + log₁₀(1/p)) | Corrected, and the proof of K + 2m added |
| Several numbers in the summary tables didn't match `tests.md` or had no log | Corrected or marked |

## Round 4, on the scaling test (four reviewers: numbers, decision rule, code, interpretation; each checked by a verifier)

The reviewers read `scaling/RESULTS.md`, `PLAN.md`, the code and the JSON, and recomputed from them. Of 44 findings, 30 were confirmed, 13 partly confirmed and 1 refuted. The checks that changed conclusions are now computed in `scaling/analyze.py` (its `posthoc` block). What changed:

| finding | what happened to it |
|---|---|
| The registered interval resamples seeds within sizes, but the seeds of one size share its questions. A straight line fits badly (p = 0.011); counting the scatter between sizes, the interval is −0.61 to +0.29 and spans all three branches. Depending on which size is left out, the verdict becomes 50%, 75% or 85%. | `RESULTS.md`, "After review" 1–2. The rule's 75% is kept, marked "undetermined", with the test called close to uninformative about the slope; note section 8 says so |
| The negative slope comes only from the spectrum-guided search (gradient alone +0.05) and only from the single worst kind-(b) target (top-5 median +0.01) | "After review" 3. Round 5: pooled over both searches, the top-5 median gives +0.05 to +0.11 |
| The gradient search is not saturated within nets at d ≥ 16 (best-of-24 ÷ best-of-12 down to 0.44); the guided search had 40 starts at d ≤ 12 and 20 above; the one-sidedness check flags kind (a), which was not reported | "After review" 4, verdict table, Limits. Replays at d = 12 and 24 then showed the same unsaturation at d = 12, so no size trend is claimed |
| The other hidden-direction statistics the plan asked for rise much faster than D(10)/ρ (max γ like ρ^1.0) | "After review" 5, note section 8 |
| The equal-budget arm so far had slope +0.21, outside the main arm's interval; the plan then calls the trend a budget effect | "After review" 6. Finished, the arm's slope is +0.00 (−0.09 to +0.11): the intervals overlap narrowly, so it is not called a budget effect, and prediction 6 fails |
| Line checks, staged copies and strong malice were run at the targets before step 5, not at the c_L targets | Said |
| The "step 5 ≈ random" comparison used a step-5 search much weaker than the evaluator, and unequal guided starts at d ≤ 12 | Said, and the claim narrowed to this implementation |
| The second question list also reseeds every search stream; with it, d8 s0 alone moves the verdict to 85% | Said. The d = 24 list, finished later, agrees with the first (c_L 0.55 against 0.60) and leaves the verdict at 75% |
| The overwrite bug hit the random-control records too (9 of 15 nets); the gradient-only values lived only in scratch logs | Logs copied to `scaling/results/logs/`, values in `gradient_only.json` |
| Predictions 1, 2 and 5 were scored too kindly; nine table cells were rounded twice; the held forecast is within 1.5–20% of the refits, not 1–15%; the Pythia slope is −0.47 against backbone weights and −0.82 against all | Corrected |
| p = L·V is fixed at 512 and d/(V−1) rises to 0.9, so two parts of the extrapolation are untested; N_lim rounding favours small sizes by 3% | Limits |
| "note.md still says 85%" | Refuted: it had been updated in the working tree |

## Round 5, on the finished scaling write-up (the same four parts, each checked by a verifier)

The reviewers read `scaling/RESULTS.md`, the note, `tests.md`, the README, this file, `PLAN.md`, the code and the JSON, after every run had finished. Of 35 findings, 28 were confirmed, 7 partly confirmed and none refuted. Several were found by more than one reviewer; the table merges them. The new checks are in `scaling/analyze.py`'s `posthoc` block.

| finding | what happened to it |
|---|---|
| The equal-budget arm's one d = 8 net has its worst target at residual ratio 0.23, below the plan's 0.3 cut. Without it the arm gives −0.45 (−0.62 to −0.26). Yet the write-up called the arm flat and counted it as pointing up (found by all four reviewers) | `RESULTS.md`, "After review" 6 rewritten ("settles nothing"); removed from the upward evidence in the conclusion and in note section 8. A check of the fix found that the −0.45 reflects d = 8's leverage (the main arm without d = 8 gives −0.46; with the main arm's d = 8 nets the arm gives −0.06), not that net's low norm; point 6 now says so |
| "The difference comes mostly from d = 8" is wrong: swapping one size's nets between the arms moves the slopes most at d = 24. On the same (d, seed) nets the main arm gives −0.38, which doesn't overlap the equal-budget interval. The arms share questions, search seeds and initialisations, so the common dip rules out the budget, not size-level draws. Kinds (a) and (c) fall in the equal-budget arm | Point 6 |
| The equal-budget d = 16 "median" was a geometric mean (1.43; the median is 1.53), and its size-level ± was 0.24 for 0.23 | Corrected |
| "The guided search's margin grows with size" quoted only d28 s0 at the largest size. At d = 28 it is 2.27, 0.95 and 1.00, and counting the scatter between sizes no trend is shown. The code's margin was floored at 1 | Point 3, point 4, Limits and the conclusion; `analyze.py` stores gradient ÷ guided |
| The note still said "the search weakens at the large sizes", against `RESULTS.md` and round 4 | Rewritten |
| The weighing (72–76%) moved its centre only downward, by an amount that is not computed | The inputs are stated; centred from −0.26 to −0.06 it gives 72–79% |
| The top-5 median came only from the search that found the worst target; PLAN.md's evaluation covers both | Bounded from both searches. The check of the fix found that the two bounding series (+0.07, +0.09) don't bound the slope; the extreme series give +0.05 to +0.11 |
| The check rows (every string 50%, up to spare parts 65%) stayed put while the first row fell 10 points, though both require it | Lowered by judgement to 45% and 55% (in proportion: 44% and 57%; note section 8, README). The check of the fix asked that the arithmetic and the departure from the rule's spare-part output be stated; they are |
| "Step 5 is the cure" (note 4a) and "exposes the nudges" (README) don't mention that the weakly searched step 5 of the scaling test barely beat random questions | Said in both, and in note section 7 |
| "Training choices move c about as much as the seed" and "the question draw adds about as much scatter as a seed" each compared with the wrong spread | Reworded with the numbers |
| Found by the check of the fixes: kind (a)'s rise in the main arm comes only from low-norm targets (without them −0.22), so it no longer counts as pointing up; "the cure depends on step 5's search being strong" claimed a cause the test didn't show | `RESULTS.md` point 6 and the conclusion; note section 4(a) |
| Smaller: the registered forecast's refit ratio (2.6–21, not 4–21); an interval end (−0.01, not −0.02); a table cell rounded twice (0.012); the overwritten-record list named 7 of the 9 nets; "leaving out any one size gives any branch"; the README's count of review rounds; stale names in `analyze.py` (c* with and without β/0.7 under one key; β of d = 28 used at other anchors; "equal_budget_so_far") | Corrected |

