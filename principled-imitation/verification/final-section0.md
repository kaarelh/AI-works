# The lead's sections of the reassembled note, checked against the rest

Reader: a referee of the final reading (step 9 of `verification/README.md`). Date: 28 November 2026.

## What was read, and how

* **The note as assembled now.** `research/sections` and `research/orchestration` were copied to a scratch directory, and `python3 research/orchestration/assemble.py` was run there. It produced 1146 lines, 49,668 words and 267,697 characters. The project's own `note.md` was not touched. All of the assembled note was read once. The quotations below are from the section sources (`research/sections/intro.md`, `toy.md`, `related-work-final.md`, `open.md`, `references-short.md`) and from `README.md`. A script confirmed that every "Old" text quoted below occurs exactly once in the file named.
* **Compared against:** the statements of Sections 1 to 10 as they now stand. Where a hypothesis or constant was in doubt I also read the statement in the proof file. These were Theorem 5.5 of `proofs/one-mind.md` (R6(b)); Setting 7.11, Corollary 7.12 and Remark 7.13(v) of `proofs/shift-abstain.md` (Ab6); the comparison after Theorem 4.4 there (Ab1); Propositions 6.3, 6.4 and 9.3 of `proofs/rehearsal-core.md`; Proposition 3.9 of `proofs/lower-bounds.md`; Theorem 1.9 and Proposition 1.9a of `proofs/assumptions.md`; the open items of `proofs/shift-abstain.md`, Section 9; and the conventions of `research/orchestration/apply-notes.md`, Section 3.
* **Scripts written for this report** (in `verification/code/`, with their saved outputs):
  * `final-section0_checks.py` / `.out`: the arithmetic of every number in Section 0. It also covers the one number of Section 3.1 that the budget discussion relies on. A line marked MISMATCH there is a finding of this report, not a failure of the script. Seven such lines appear: the "few thousand bits" (finding 9), the factor log₂(1/η) (finding 1, four values of η), the factor "about four" at δ = 0.2 (finding 15), and the cap u/4 in Pr2(b) (finding 18).
  * `final-section0_references.py` / `.out`: the citations against the list of references (item 5).
* **Section 11** was checked against `results/toy.out`, `results/toy_stakes.out`, `results/toy_property.out` and `proofs/code/property-online_rehearsal.out`, and against the code in `code/`, which I read to confirm the class, the scaffolds and the rules. The scripts were not re-run.
* **Not checked:** the proofs themselves, and what the literature says. Section 12 was read only for what it says that the note's statements are or add. Its statements about the cited works were not compared with the works, and no web search was made. The README's "Reproducing" commands were not run.

Verdicts: **CORRECT**, **MINOR** (the summary is right in substance but leaves out a qualifier or a label, or rounds loosely), **GAP** (the summary says more than the statement, usually by omitting the hypothesis that carries the result), **WRONG** (a false statement).

## 1. Section 0, sentence by sentence

| item | verdict | note |
|---|---|---|
| Status paragraph | CORRECT | Five referee reports on the assembled note exist (reader, math, consistency, references, reproduction). The reports on Ab5 and Ab6 exist, two for each. Each proof file has a check report, an attack report, a second check and a referee-round report. |
| The question | CORRECT | |
| In short: method, K of order 10⁹, emptiness | CORRECT | |
| In short: "price of the order of L·K/δ" | MINOR | The price L·K/δ holds for a deterministic human. For a human who varies, R2 needs L·K/δ² for total variation δ. Finding 8. |
| In short: "within a few thousand bits" | MINOR | A working life of answers buys 1443 bits (Section 9.1; script). Finding 9. |
| In short: the batch rule | GAP | It does not name the hypotheses that carry Ab6: the batch is fixed in advance with the scaffold's coins, the batch comes after a rehearsal, and the class consists of functions. Finding 5. |
| Answer 1: the class, the mixture, Solomonoff | CORRECT | |
| Answer 1: "choose one call of that run uniformly at random" | MINOR | Protocol R draws J uniformly from 1 to L and asks nothing if the run is shorter. Choosing uniformly among the calls the run actually made is a different protocol, and for that protocol S4(i), quoted two sentences later, is false. Finding 10. |
| Answer 1: R1, its deterministic consequence, R2(b), S4(i) | CORRECT | The script checks √(2·L·K ln 2/n) = 2√s and min{1, s + √(s²+2s)} ≤ 2√s. The label "Theorem R2" should be R2(b) under the convention for letters (finding 21). |
| Answer 1: Stagger, finite class | MINOR | Section 2 and the header of R1 say "a finite class with equal weights". Finding 11. |
| Answer 1: what the note adds | CORRECT | This agrees with Sections 2 and 12. |
| Answer 2: coverage, the bits | CORRECT | The script checks that 2^b·L/n = δ at b = log₂(δn/L). "Never asked" is a smaller event than R7's "not asked before round T", so the summary claims less than R7 does, not more. |
| Answer 2: certificate | CORRECT | This matches V1(a) and its "What it does not say". The label should be V1(a) (finding 21). |
| Answer 2: a human who varies | MINOR | The list of properties is V1(b). The squared distance and the certificate from it are Proposition 6.4 in Section 8.7, which needs few possible answers. Pr7 is the impossibility result. Finding 12. |
| Answer 3 | MINOR | The formula, the rate for a human who varies, the example K/θ² and N8 are all right. The only issue is the wording "below δ": R3 gives "at most δ". Finding 20. |
| Answer 4: N1 | CORRECT | |
| Answer 4: N2 and "δ ≤ 1/10" | CORRECT | The script checks that L/(4δ) − 3L/2 ≥ L holds exactly when δ ≤ 1/10. |
| Answer 4: "Imitation saves human work only…", N2d | MINOR | The first sentence is stated in general, but N2d shows it on the class of N2 only. "About four times" is 4/(1 − 4δ): 4.17 at δ = 0.01, 6.67 at δ = 0.1 (script). Findings 14 and 15. |
| Answer 4: N2b, N8 | MINOR | N8 holds with g, the number of critical units of a run, in the place of L. Finding 13. |
| Answer 4: N2c and the rare inputs | CORRECT | This agrees with Section 4.3: 0.1·K·L/δ against K. |
| Answer 5: committee, R6(b) | GAP | R6(b) (Theorem 5.5 of `proofs/one-mind.md`) assumes "H a class of functions", not only a deterministic human. Finding 2. |
| Answer 5: posterior draw fails, R6(c), H2, the steeper prior, A1, R5 | CORRECT | The script checks that √(2·H²) gives the constants 56 and 80. "False at exponent 1" refers to the example after H2, not to H2 itself. That is acceptable as worded. |
| Answer 6: S1 | MINOR | S1(a) is stated for the bounds of Section 3. Pr6(a) and (c) do not carry over (Section 8.5, last bullet). Finding 16. |
| Answer 6: S2, N3 | GAP | It omits "under a fixed time bound". The note says that this bound cannot simply be dropped (Section 6.1, after S2). Finding 4. |
| Answer 6: S5 | CORRECT | |
| Answer 6: N7(a) | MINOR | N7(a) holds for some threshold, or on average over a uniform one, not for every human. The factor is the bound Qu on the number of questions plus one. Finding 17. |
| Answer 6: N7(b) | CORRECT | |
| Answer 7, first bullet (Ab1) | **WRONG** | The bounds are right. "Fewer silent errors by the factor log₂(1/η)" is false. R1 gives L·K ln 2/n and Ab1(b) gives L·K/(n·log₂(1/η)) = L·K ln 2/(n·ln(1/η)), so the factor is ln(1/η). The proof file says "smaller by the factor ln(1/η)" (`proofs/shift-abstain.md`, comparison after Theorem 4.4). At η = 0.1 the factor is 2.30, not 3.32 (script). Finding 1. |
| Answer 7, second bullet (Ab2, N4) | CORRECT | Ab2(a), the proviso (α ≤ w), Ab2(c) on the ratio set, Ab2(d) of order L·K·2^K on the top set (script: n/(L·K·2^K) between 1.5 and 1.9) and N4 all agree with the statements. |
| Answer 7, third bullet (Ab5, Ab6) | MINOR | The constants are right: 4L = 2·2L, and 30·L ≥ 14.8·2L ≥ 2e²·2L, where 14.8 ≥ 2e² = 14.78 (script). Two points are not. Ab6 is for a class of functions (Setting 7.11), and Section 0 says only "deterministic" (finding 6). "Refused once they fill more than a fraction ε" is what happens in the toy system of `proofs/shift-abstain.md`, Section 8.8. In general the rule refuses when one member of V differs from h on more than ε·m positions (finding 7). |
| Answer 7, closing paragraph | CORRECT | |
| Answer 8: Pr5, Pr6, the coin, the limits | CORRECT | The constants agree with Section 8.4. The label should be Pr6(b) (finding 21). |
| Answer 8: Pr2 | MINOR | Pr2(b) has n ≤ min{u/4, (K − 2)/log₂(4u + 2)}, and the cap u/4 binds when u is small compared with K: at u = 16 and K = 400 it gives 4 questions, against 65.8 (script). On the machines of Pr2(c) the count is (ℓ − 5)/(d + 2), with ℓ the length of the machine's prefix, not K. Finding 18. |
| Answer 9 | CORRECT | From `results/toy.out`: 0.347, 0.981 and 1.000 after 10,000 naive questions; 0.0004, 0.0025 and 0.0043 after 6400 rehearsal rounds (script). |
| Answer 10: the budget, the four limits | CORRECT | The script gives 1442.7 bits and 0.72 bits. |
| Answer 10: I1 | GAP | I1 is for a deterministic human in a class of functions, and for a rehearsal in which one posterior draw answers each run. Its "error" is the probability that a draw from the last posterior gives an unfaithful run. Section 0 names none of the three. The threshold is (2L/γ − 1)·K ln 2, so "about 2L·K ln 2/γ" is right (script). Finding 3. |
| Reading guide; "answers follow the order of the sections" | CORRECT | The heading "Between the rock and the bet" exists in Section 7.4. |

## 2. Section 11 against `results/` and `code/`

| item | verdict | note |
|---|---|---|
| The system and the class | CORRECT | `code/toy.py`: f = (a + b) mod 32. There are 2 simpler functions, 4·4·5 + 2·5 = 90 guards and 32·32 = 1024 patches, which gives 1117. K = 3.78 is in `toy.out`, and L = 2^h − 1. |
| Ordinary questions | CORRECT | The posterior is 0.59, 0.30 and 0.07 at n = 100 and at n = 10,000. The rates are 0.347, 0.981 and 1.000. |
| Table (rehearsal, n = 6400) | CORRECT | 2.28, 21.70 and 91.78 against 7.9, 39.3 and 165.0. The failure rates are 0.0004, 0.0025 and 0.0043. There were 60 trials. |
| One posterior draw per run; heaviest consistent | CORRECT | 1.57, 15.37 and 22.30 against 11.8, 73.7 and 324.8. Then 3.28, 21.07 and 27.20 against 6, 30 and 126. Two functions rank before f (lengths 7 and 8 against 10). The bound R6(a) quoted is the statement's L·(i₀ − 1). |
| High and low stakes | CORRECT | `toy_stakes.out`: 0.0011, 0.0117 and 0.1187, then 0.0011, 0.0003 and 0.0003, against 0.0082. THETA = 0.05, and the inputs are uniform pairs. R3's hypothesis k + 1 ≥ θL holds for k = ⌊0.05L⌋ at L = 16, 256 and 4096. The bound is quoted correctly as K ln 2/(θn), with δ = 0 because the system tolerates the faults with failure 0. |
| Certificate | CORRECT | There were 160 repetitions (4 × 40); 0.875·160 = 140; ln(20)/1000 = 0.0030; the mean true rate is 0.00014; 0 of 140 lie above the bound. The validation is simulated by a binomial count with the true per-call rate. For this scaffold of uniform independent calls that count has exactly the law of the real validation. |
| Imitator made of tests | CORRECT | `toy_property.py` is the rule with one rate (sinh, rate 1/√n) with 805 tests on numbers mod 8, L = 7. The output gives 1.0000 for the deterministic human, 0.8995 for the noisy one, 0.0003 against 0.0241 and 0.6197 against 0.4773. `property-online_rehearsal.out` gives 0.5710 for Rule NH at n = 8000. |

## 3. Section 12: what it says the note's statements are or add

| paragraph | verdict | note |
|---|---|---|
| Bayes mixtures | MINOR | Its account of R1 and of the oracle form agrees with Sections 3.1 and 3.7. Item 5 covers the source of the restatement of Solomonoff (1978) (finding 25). |
| Imitation learning | MINOR | Protocol R as Stagger with a prior, R1 as the estimation step, S4(i) as the reduction, the additions, low stakes and amplification all agree with Sections 2, 3.4 and 6.1. One problem with letters: the cost of one deviation is written u here, μ two sentences later in the same paragraph, and μ in Section 3.4. Finding 24. |
| Whole runs | CORRECT | The constants 7, 4, 2.9642 and 2.9639 agree with Section 3.2 (2.96399 there). |
| Limits | CORRECT | N1, N2 with L independent critical calls, Protocol AB after Bshouty, and N6 as Assouad's method all agree with Section 4. |
| One program; recorded runs | MINOR | "The proof of H2 gives Proposition 2.1 of Foster, Block and Misra" is true at λ = 1 only (Section 5.2: "at λ = 1"). H2 itself needs λ > 1. Finding 22. The rest agrees with Sections 5.1 and 5.2. |
| Open systems and abstention | MINOR | "Ab5 is the algorithm … for a finite set of functions with any answers" conflicts with the statement of Ab5, which is "proved here for a countable class with any set of answers". The rule uses only the finite set V, so the conflict is one of wording, but a reader would take the sentence as describing the statement. Finding 23. The rest is correct: S5, N4 and the rocks, Ab1, row 3 of Ab4, Ab2 with what is derived here, what the second claim of Ab5(b) and part (c) owe to nobody, and Ab6 with no search made. |
| Tests | CORRECT | Pr3, Pr4, Pr5 and Pr7(a) agree with their headers in Section 8. |
| The rest | CORRECT | |
| Labels and letters | MINOR | All labels exist and are cited with their letters (L4(a), Ab2(c) and (d), R6(a), Pr7(a)). The only letter clash is u against μ (finding 24). |

## 4. Section 13: is each question still open as stated, and are the quoted bounds right

| question | verdict | note |
|---|---|---|
| 1 A prior | CORRECT | |
| 2 Classes without patches | CORRECT | The threshold (2L/γ − 1)·K ln 2 and the mixing share q agree with Section 9.2. Nothing in the note settles the question. |
| 3 Both prices | CORRECT | The counts K + 3 and log₂(1/π(B)) + 3 agree with "A class as tests". The open question agrees with Section 8.5. |
| 4 The factor K | CORRECT | Proposition 3.9 gives K·L/(n·log₂(L/ln L)), which is R1's bound divided by ln(L/ln L). The additive-work bound agrees with Section 9.1. |
| 5 Low stakes, a human who varies | MINOR | "R3 costs of the order of K/θ² questions in an example": Proposition 9.3 is a lower bound for every protocol, not a cost of R3. Finding 26. |
| 6 The last round | MINOR | (L − 1)/(40√L) and 2L·(1 + ln(n/(2L·K ln 2))) agree with Propositions 6.3 and 6.4 ("about": the latter adds 2 and 2L/n). "All bounds are for the mixture of a uniformly chosen round" is too wide. Proposition 6.1 (Section 3.1) is for the last round. R6(b), R6(c) and I1 are for the last posterior. Finding 27. |
| 7 One program, a human who varies | CORRECT | The three open points agree with Section 5.1. |
| 8 Abstention | CORRECT | Every item matches an open item in the note or in `proofs/shift-abstain.md` (Remark 7.13(v) for 1/ε′; Section 9, items 6 and 9). |
| 9 The reference machine | CORRECT | This agrees with Pr2(c). |
| 10 Episodes | MINOR | The note's factor is min{4m_e, L_e/2} in the place of 2, for episodes that are nested or interleaved (Theorem 1.9, Proposition 1.9a). It is not an extra factor beyond 2, and not for nested episodes only. Finding 28. |
| 11 Constants | CORRECT | 2.9639 and 2.9642 agree with Section 3.2. 512·ln 2/2 = 177 ("about 180"), and 8192·ln 2·(1 + ε) is about 5.7·10³. |

## 5. The list of references

`final-section0_references.py` parses the 69 entries of the assembled list, counts each entry's citations in the body (by first surname and year, by second surname where two entries share both, and by the tags "Paper 1", "Paper 2", "the researcher's notes" and `ultranatural/note.md`), and prints every year in the body that no matched citation explains.

* **Every citation has an entry.** Only one year in the body is not part of a matched citation: "(1986; not read in the source)". It belongs to "Landauer's estimate" in Section 9.1, which I checked by hand. The two Foster 2024 entries are told apart by their second authors (3 and 2 citations).
* **Every entry is cited except one.** Landauer (1986) is cited in the possessive form just mentioned. **Özkural (2011) is not cited anywhere**, as its own entry says ("not cited in the text"). `references.md` records that the statement attributed to Solomonoff (1978) in Section 12 is known only through Özkural's restatement ("not opened in this project"). By the rule of `apply-notes.md` on unread sources, that sentence should say so and name the restatement. Doing this also gives the entry a citation. Finding 25. Verdict: MINOR.
* **The short list against `references.md`:** every entry of the one is an entry of the other, in both directions.

## 6. README.md

| item | verdict | note |
|---|---|---|
| Status | CORRECT | The eight proof files and their reports exist. The four reports of the last reading are listed in `verification/README.md`, step 9. This report is one of them, and the others were not examined here. |
| In short | MINOR | The same gap as Section 0: the price L·K/δ is for a deterministic human. Finding 29. |
| 1 | MINOR | The same two points as Section 0: the uniform call, and equal weights. Finding 30. |
| 2, 3 | CORRECT | |
| 4 | MINOR | "Where nothing was asked, anything can happen" goes beyond N1, which needs a class that contains a partner differing only there. Finding 31. |
| 5 | GAP | R6(b) needs a class of functions, as in Section 0. Finding 32. |
| 6 | GAP | The time bound of S2 is missing, as in Section 0. Finding 33. |
| 7 | MINOR | It omits "after rehearsal" and "a class of functions" (Ab6). Finding 34. |
| 8 | MINOR | "Within about √(n·ln(1/π(B)))" drops the term ln n of Pr5(i), which dominates for cheap tests. "A fair coin passes every such test" omits "for most deterministic humans". Findings 35 and 36. |
| 9 | MINOR | "Enough only together with rehearsal" says more than Section 0's answer 9, which is "on rehearsal questions it has R1": R1 is empty unless K is small. Finding 37. |
| 10 | MINOR | The figures 1.4·10³ bits and "less than one" hold at θ = δ = 0.1, and the README does not say so. Finding 38. |
| Layout table | CORRECT | Every path exists, and the eight proof files map to the sections as stated. Each proof file ends with a section "Checking" (the last `##` heading of each file). The working branch named, `claude/eager-lamport-lo512k`, is the current branch. |
| "Each script … has its saved output next to it" | NIT | `verification/code/shift-abstain_engine.py` has no output. It is a library that three check scripts import. Two directories of build output, `code/__pycache__` and `verification/code/__pycache__`, are in the folder. Under the repository's rules they stay off `main`. Finding 39. |

## 7. Findings, with replacements

Each "Old" text occurs exactly once in the file named. The files are under `research/sections/` unless the file is `README.md`, which is in the project folder.

**1. WRONG.** `intro.md`, answer 7, first bullet.
Old: "(Ab1): fewer silent errors by the factor log₂(1/η), at the price of aborts."
New: "(Ab1(b)): fewer silent errors than the bound L·K ln 2/n of R1 by the factor ln(1/η), at the price of aborts."

**2. GAP.** `intro.md`, answer 5 (R6(b) assumes a class of functions).
Old: "For a deterministic human, with probability at least 1 − 2δ over the rehearsal and the draw, a single posterior draw made at the end has an unfaithful run with probability below 2L(K ln 2 + ln(1/δ))/n (R6(b))."
New: "For a deterministic human in a class of functions, with probability at least 1 − 2δ over the rehearsal and the draw, a single posterior draw made at the end has an unfaithful run with probability below 2L(K ln 2 + ln(1/δ))/n (R6(b))."

**3. GAP.** `intro.md`, answer 10 (I1).
Old: "One bet changes the rate and leaves the factor K: if the human is separated from every other member of a class without patches, that is, a class in which no member is another member altered on a small set of inputs, then the error falls exponentially in n once n exceeds about 2L·K ln 2/γ, γ being the separation (I1, Section 9.2)."
New: "One bet changes the rate and leaves the factor K: if the human is deterministic and is separated from every other member of a class of functions without patches, that is, a class in which no member is another member altered on a small set of inputs, and if one posterior draw answers each rehearsal run, then the probability that a run answered by a draw from the last posterior is not the human system's run falls exponentially in n once n exceeds about 2L·K ln 2/γ, γ being the separation (I1, Section 9.2)."

**4. GAP.** `intro.md`, answer 6 (S2 needs the time bound).
Old: "and for all laws that a program of ℓ bits can sample at least about 2^ℓ and at most 2^(2ℓ+1) (S2, S3, N3)."
New: "and for all laws that a program of ℓ bits can sample within a fixed time bound at least about 2^ℓ and at most 2^(2ℓ+1) (S2, S3, N3)."

**5. GAP.** `intro.md`, In short (Ab6: a batch fixed in advance, after rehearsal, a class of functions).
Old: "For a deterministic human with a known bound on K more can be had: on a batch of tasks from anywhere, each run is delivered or refused, and at most a small fraction of the batch is delivered with a run that is not the human's own (Section 7.4)."
New: "For a deterministic human in a class of functions, with a known bound on K, more can be had after rehearsal: on a batch of tasks from anywhere that is fixed in advance, with the scaffold's coins, each run is delivered or refused, and at most a small fraction of the batch is delivered with a run that is not the human's own (Section 7.4)."

**6. MINOR.** `intro.md`, answer 7, third bullet (Setting 7.11).
Old: "Let the human be deterministic with weight at least 2^(−b), for a known b."
New: "Let the class consist of functions, and the human be a member of weight at least 2^(−b), for a known b."

**7. MINOR.** `intro.md`, answer 7, third bullet (what is refused in general).
Old: "tasks of a kind for which the rehearsal did not prepare are refused once they fill more than a fraction ε of the batch, possibly all of them, and are otherwise delivered, right or wrong, within the rate ε;"
New: "tasks of a kind for which the rehearsal did not prepare are refused, possibly all of them, once some member of the class that fits the answers makes another run than the delivered one on more than a fraction ε of the batch, as when such tasks of one kind fill more than that fraction, and are otherwise delivered, right or wrong, within the rate ε;"

**8. MINOR.** `intro.md`, In short.
Old: "The price is of the order of L·K/δ answers, where 2^(−K) is the prior weight of the human, L the number of calls of a run and δ the failure probability, and in the worst case no protocol does much better."
New: "For a human who always gives the same answer, the price is of the order of L·K/δ answers, where 2^(−K) is the prior weight of the human, L the number of calls of a run and δ the failure probability (for a human who varies, L·K/δ² for a distance δ in total variation), and in the worst case no protocol does much better."

**9. MINOR.** `intro.md`, In short.
Old: "and imitation under a prior that already holds the human within a few thousand bits."
New: "and imitation under a prior that already holds the human within about a thousand bits, which is what a working life of answers pays for (answer 10)."

**10. MINOR.** `intro.md`, answer 1.
Old: "choose one call of that run uniformly at random and put it to the human;"
New: "draw a number J uniformly from 1 to L and, if the run made at least J calls, put its J-th call to the human;"

**11. MINOR.** `intro.md`, answer 1.
Old: "For a finite class and a deterministic human, protocol and bound are known:"
New: "For a finite class with equal weights and a deterministic human, protocol and bound are known:"

**12. MINOR.** `intro.md`, answer 2.
Old: "how often answers have each of a weighted list of properties and, if questions are put twice, a squared distance between the answer distributions (Pr7, Section 8.7)."
New: "how often answers have each of a weighted list of properties (V1(b)) and, if questions are put twice, a squared distance between the answer distributions, which bounds the unfaithful calls when few answers are possible (Section 8.7); by Pr7, one answer per input certifies no more."

**13. MINOR.** `intro.md`, answer 4.
Old: "and under low stakes the same holds where the tolerance comes from replication (N8)."
New: "and under low stakes the same holds where the tolerance comes from replication, with the number g of critical units of a run in the place of L (N8)."

**14 and 15. MINOR.** `intro.md`, answer 4 (N2d is shown on the class of N2; the factor is 4/(1 − 4δ)).
Old: "Imitation saves human work only across many runs, and only if failed runs are accepted. On this class the number of human answers replaced for each answer spent is at most about four times the expected number of failed runs allowed in all,"
New: "On this class imitation saves human work only across many runs, and only if failed runs are accepted: the number of human answers replaced for each answer spent is at most 4/(1 − 4δ) times, for small δ about four times, the expected number of failed runs allowed in all,"

**16. MINOR.** `intro.md`, answer 6.
Old: "If the tasks of deployment are drawn from another law than the tasks of rehearsal, every bound is multiplied by the largest ratio of the two laws (S1)."
New: "If the tasks of deployment are drawn from another law than the tasks of rehearsal, every bound of Section 3 on the deployed run is multiplied by the largest ratio of the two laws (S1(a)); some bounds of Section 8 do not carry over (Section 8.5)."

**17. MINOR.** `intro.md`, answer 6 (N7(a)).
Old: "has an expected number of silent errors and unanswered abstentions which, multiplied by the number of questions plus one, is at least 3·2^K/16;"
New: "has, for some threshold as the human, an expected number of silent errors and unanswered abstentions which, multiplied by its bound on the number of questions plus one, is at least 3·2^K/16;"

**18. MINOR.** `intro.md`, answer 8 (Pr2).
Old: "for about the first K/log₂(4u) questions, where u is the number of inputs and a memoriser spends about log₂(4u) bits on one question–answer pair (Pr2);"
New: "for about the first K/log₂(4u) questions, and at most u/4 of them, where u is the number of inputs and a memoriser spends about log₂(4u) bits on one question–answer pair (Pr2(b); on the machines of Pr2(c) the length of a prefix of the machine takes the place of K);"

**20. NIT.** `intro.md`, answer 3.
Old: "questions keep the added failure probability below δ for a deterministic human"
New: "questions keep the added failure probability at most δ for a deterministic human"

**21. NIT.** `intro.md`. The convention of `apply-notes.md` is "cite parts of statements by their letter". Three replacements:
Old: "of the law of the run that the human would produce (Theorem R2)." New: "of the law of the run that the human would produce (Theorem R2(b))."
Old: "*Certificate* (V1):" New: "*Certificate* (V1(a)):"
Old: "(Pr6; it needs" New: "(Pr6(b); it needs"
(Findings 1 and 16 already change "(Ab1)" and "(S1)".)

**22. MINOR.** `related-work-final.md`, One program.
Old: "For a finite class with equal weights, the proof of H2 gives Proposition 2.1 of Foster, Block and Misra (2024):"
New: "For a finite class with equal weights, the proof of H2, at λ = 1, gives Proposition 2.1 of Foster, Block and Misra (2024):"

**23. MINOR.** `related-work-final.md`, Open systems and abstention.
Old: "Ab5 is the algorithm "Rejectron" of Goldwasser, Kalai, Kalai and Montasser (2020), for a finite set of functions with any answers."
New: "The rule of Ab5 is the algorithm "Rejectron" of Goldwasser, Kalai, Kalai and Montasser (2020); Ab5 states it for a countable class with any answers, and the rule uses only the finitely many members of weight at least 2^(−b)."

**24. NIT.** `related-work-final.md`, Imitation learning (one letter for one quantity).
Old: "costs at most uTε when one deviation costs at most u"
New: "costs at most μTε when one deviation costs at most μ"

**25. MINOR.** `related-work-final.md`, Bayes mixtures, and `references-short.md` (an unread source, and an uncited entry).
Old (related-work-final.md): "Solomonoff (1978) proved its squared-error consequence for the universal mixture on binary sequences."
New: "Solomonoff (1978; not read in the source, cited as Özkural 2011, equation (2), restates it) proved its squared-error consequence for the universal mixture on binary sequences."
Old (references-short.md): "(Source of the restatement of Solomonoff 1978; not cited in the text.)"
New: "(Source of the restatement of Solomonoff 1978 in Section 12.)"

**26. MINOR.** `open.md`, question 5.
Old: "R3 costs of the order of K/θ² questions in an example, against K/θ for a deterministic human."
New: "In an example every protocol needs of the order of K/θ² questions (Proposition 9.3 of `proofs/rehearsal-core.md`), against the K/θ of R3 for a deterministic human."

**27. MINOR.** `open.md`, question 6.
Old: "All bounds are for the mixture of a uniformly chosen round."
New: "The bounds for the mixture are for the mixture of a uniformly chosen round; the exception is Proposition 6.1, for a scaffold whose questions do not depend on the answers (Section 3.1)."

**28. MINOR.** `open.md`, question 10.
Old: "For nested episodes and a human who varies the whole-run bound carries an extra factor, the smaller of four times the largest number of calls in one episode and half the number of episodes of a run; whether it is needed is open."
New: "For a human who varies and episodes that are nested or interleaved, the whole-run bound has, in the place of the factor 2, the smaller of four times the largest number of calls in one episode and half the number of episodes of a run; whether this is needed is open."

**29. MINOR.** `README.md`, In short.
Old: "The price is of the order of L·K/δ answers (2^(−K) the prior weight of the human, L the calls of a run, δ the failure probability),"
New: "For a deterministic human the price is of the order of L·K/δ answers (2^(−K) the prior weight of the human, L the calls of a run, δ the failure probability),"

**30. MINOR.** `README.md`, item 1. Two replacements:
Old: "put one uniformly chosen call of that run to the human;" New: "draw J uniformly from 1 to L and put the J-th call of that run, if there is one, to the human;"
Old: "For a finite class and a deterministic human this is a published algorithm" New: "For a finite class with equal weights and a deterministic human this is a published algorithm"

**31. MINOR.** `README.md`, item 4.
Old: "Where nothing was asked, anything can happen."
New: "Where nothing was asked and the class has members that differ only there, the data do not decide the answer."

**32. GAP.** `README.md`, item 5.
Old: "for a deterministic human a posterior draw at the end;"
New: "for a deterministic human in a class of functions a posterior draw at the end;"

**33. GAP.** `README.md`, item 6.
Old: "and all shifts of ℓ bits together at least about 2^ℓ and at most 2^(2ℓ+1)."
New: "and all shifts that programs of ℓ bits sample within a fixed time bound together at least about 2^ℓ and at most 2^(2ℓ+1)."

**34. MINOR.** `README.md`, item 7.
Old: "Between the two, for a deterministic human with a known bound b on K:"
New: "Between the two, after rehearsal, for a deterministic human in a class of functions with a known bound b on K:"

**35. MINOR.** `README.md`, item 8.
Old: "keeps the count of its answers in every test within about √(n·ln(1/π(B))) of the human's"
New: "keeps the count of its answers in every test within about √(n·(2 ln(1/π(B)) + ln n)) of the human's"

**36. MINOR.** `README.md`, item 8.
Old: "a fair coin passes every such test that a sample can resolve."
New: "against most deterministic humans a fair coin passes every such test that a sample can resolve."

**37. MINOR.** `README.md`, item 9.
Old: "**Solomonoff induction is enough only together with rehearsal.**"
New: "**Solomonoff induction on ordinary questions has no guarantee where it matters; on rehearsal questions it has R1.**"

**38. MINOR.** `README.md`, item 10.
Old: "An hour per answer for a working life pays for about 1.4·10³ bits; a year per answer pays for less than one."
New: "At θ = δ = 0.1, an hour per answer for a working life pays for about 1.4·10³ bits; a year per answer pays for less than one."

**39. NIT.** `README.md`, Reproducing.
Old: "Each script in `proofs/code/` and `verification/code/` runs on its own and has its saved output next to it;"
New: "Each script in `proofs/code/` and `verification/code/` runs on its own and has its saved output next to it, except `verification/code/shift-abstain_engine.py`, a module that three check scripts import;"
(In addition, the directories `code/__pycache__` and `verification/code/__pycache__` are build output and should be left out when the folder is published.)

## 8. Summary

Section 11 is correct in every number. Each number agrees with the saved outputs, and the code does what the section says. Section 13 quotes its bounds correctly, and each question is still open as stated. Three of its sentences are worded too widely or loosely (findings 26 to 28). Section 12 describes the note's statements correctly except in three small points (findings 22 to 24). The list of references covers every citation, and one entry, Özkural (2011), has no citation (finding 25). Section 0 has one false sentence: the threshold rule's gain is ln(1/η), not log₂(1/η) (finding 1). It also has four places that leave out the hypothesis carrying the result. R6(b) and I1 need a class of functions, and I1 also needs one posterior draw for each rehearsal run (findings 2 and 3). S2 needs a time bound (finding 4). The summary of Ab6 in "In short" omits that the batch is fixed in advance, after rehearsal, in a class of functions (finding 5). The README inherits two of these (findings 32 and 33).
