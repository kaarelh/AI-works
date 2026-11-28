# Second reading of the referee round of the part "assumptions"

Second reader, 28 November 2026. I examined what the editor of the part "assumptions" changed in the referee round: block A0 (the last paragraph of Section 1), block A (Section 3.7), block B (Section 9) and block C (Section 10) of `research/sections/assumptions.md`, and the additions to `proofs/assumptions.md`. I got the changes with `git diff ca30e760 -- principled-imitation/research/sections/assumptions.md principled-imitation/proofs/assumptions.md` and read the new section text in full. Before that I read `research/orchestration/apply-notes.md`, Section 12.5 of `proofs/assumptions.md` ("Referee round") and the part "assumptions" of `research/orchestration/unchecked-referee-round.md`.

I assembled the note twice in scratch directories. The first copy was made at 12:06. The second was made at 12:13, because `research/sections/shift-abstain.md` changed in between: commit b3de6116 added Theorem Ab6 to Section 7.4. Sections 3.7, 9 and 10 are the same in both copies; Section 7.4 is not. The project's `note.md` was not touched, and I changed nothing in the section source or the proof file.

My script is `verification/code/assumptions_referee_round_check.py`, with its output in `verification/code/assumptions_referee_round_check.out`. It runs in 2.4 seconds. I wrote it without reading the editor's script, and it shares no code with any other script.

**Overall verdict: MINOR.** I found no statement whose mathematics is wrong as the proof file has it. One sentence that the editor rewrote, on the price of the bet in Section 9.2, is false as literally printed, because a hypothesis of Proposition 7.5(a) is missing. One clause fixes it (finding 1). Two passages, the objection "Silent failures" and test 6, are now incomplete: the lead added Ab6 after the editor had given them their final wording (finding 2). The other findings are about wording, pointers and conventions.

## 1. Verdicts

### 1.1 Statements, numbers and printed proofs or ideas (check item 1)

| passage | verdict | what I did |
|---|---|---|
| A0: the three sentences | MINOR | I compared each sentence with Example 1.1, Remark 1.1a, Theorem 2.1, Examples 3.3, 3.3a and 3.6. The content is right. Two nits are in findings 12 and 13: the punctuation of the A1 sentence, and "the best hypothesis" without its price. |
| 3.7, A1: Example 1.1, episodes, pool, Proposition 1.15 | CORRECT | Compared with Example 1.1 (total variation 1/2), Definitions 1.2 and 1.4, Remark 1.1a and Proposition 1.15(a) and (b). |
| 3.7, A2: the displayed oracle inequality | CORRECT | It is Theorem 2.1(a) with W ≤ 1, under A1 and A3(i), (iv), (v). The attribution reads "has the form of the index of resolvability", as references item 1 asks. |
| 3.7, A2: "What it does not say." (0.44, half the time, the certificate) | CORRECT | The script recomputes Example 2.3: the exact member is refuted with probability 0.443519, after which the imitator is ν₂, whose run law is at total variation 1/2 from the human system's. V1(a) does not assume A2. |
| 3.7, A3: first statement (Theorem 3.2(b)) | CORRECT | The definition of d_t(ν), the bound (w(ν)/w(P))·δ^(−2)·exp(−2Σd_t), and "for all n at once" all match Theorem 3.2(b). I re-derived it by hand (√ of the likelihood ratio has conditional mean 1 − d_t; then Ville). A simulation (script, part E) gives exceedance frequencies 0.084 and 0.253 at δ = 0.1 and 0.3. |
| 3.7, A3: second statement (Theorem 3.2(c)), L^(−n), 2^(−ℓ) | CORRECT | This is E[w(ν_{c*})] ≤ max_ν Pr[ν_{c*} = ν]. It holds exactly on 2000 random instances (largest ratio 1.0000). For a one-to-one map the bound is the probability of the likeliest coin value. L^(−n) holds because J_t is uniform on {1, …, L} whatever the run. |
| 3.7, "How it fails": (L − 1)/(2^ℓ + 1), 1/18, Example 3.6 | CORRECT | Recomputed. A simulation of Example 3.3 with ℓ = 3, L = 4, n = 200 gives a mean of 0.358, above the floor 1/3. (1/32)/(1/2 + 1/16) = 1/18. Example 3.6 gives at least 1/2. |
| 3.7, the remedies | MINOR | The wording "inputs that carry nothing, such as a date" says the opposite of what is meant (finding 7). |
| 9, the list of bets and "A3 is not a bet of this kind" | CORRECT (one convention point) | Each bet matches the proof file. The single exception named under bet 1 (the certificate, V1(a)) is right. "A class without patches" is used before 9.2 defines it (finding 8). |
| 9.1: the table, 6.9·10¹⁰, 3.5·10⁷, 300, the 10⁴ row | CORRECT | Script, part D: 1442.7, 0.721, 144.3 and 2.885·10⁷ bits; 6.931·10¹⁰ answers; 3.466·10⁷ years of 2000 hours; ln 20/0.01 = 299.6. |
| 9.1: "More people", Propositions 6.3 and 6.5, Remark 6.6, 0.29 bits | CORRECT | Compared with the three statements. 20·0.01/ln 2 = 0.2885. |
| 9.1: "What a prior built from knowledge can buy" (Proposition 2.4) | MINOR | (a) and (b) are quoted correctly. The new sentence "K is at least the logarithm of the number of candidate humans that the prior … cannot tell apart on the inputs of the closed system" can be read as "humans who agree on those inputs", and for such humans Proposition 2.2 makes K smaller, not larger (finding 5). |
| 9.1: N8 (result first; the class and the scaffold; *Idea.*; the count of units) | CORRECT | Compared with Definition 6.0, Theorem 6.1(1) to (4) and Corollary 6.2. The statement is unchanged from the second round, only reordered. g = L/(2k + 1) < 1/(2θ) for k = θL. |
| 9.1: additive work (Proposition 6.4) | MINOR (nit) | 0.6·K and 2^83 (50/0.6 = 83.3) are right. "About 69·K" holds only for long runs: L·K ln 2/((k + 1)δ) is 34.7·K at L = 10 and 63·K at L = 100, and at most 69.3·K (finding 9). |
| 9.2: Proposition 7.7 with "the probabilities being taken over the prior as well" | CORRECT | Compared with Proposition 7.7. |
| 9.2: the doubt 2^(−sep(x;A)−c), with sep recalled | CORRECT | Compared with Section 4.1 (the weight 2^(−K(X₀)−c) on the partner that gives no answer, and the sentence on sep) and with Section 7.4 ("errs at each with probability at least 2^(−r−c)"). The definition agrees with the lead's convention. |
| 9.2: the definitions of patch, separated, without patches, isolated and patch-free prior, with Lemma 7.3 | CORRECT | They agree with Definition 7.2, the referee-round paragraph after it, and Lemma 7.3. |
| 9.2: I1, the statement | CORRECT | It agrees with Theorem 7.4(a), with γ for δ. n ≥ (2L/γ)(K ln 2 + ln(1/δ)) makes the bound at most δ (script, part A: no failure in 24 cases). |
| 9.2: I1, *Idea.* | CORRECT | Re-derived by hand. The step that matters is exchangeability: with A = {g′ errs, no later than g} and B the same with g and g′ exchanged, Pr[A] = Pr[B] and A ∪ B ⊇ {g′ errs}, so Pr[A] ≥ ½·Pr[g′ errs]. Averaged over the posterior this gives at least γ·R/(2L), where R is the surviving weight of the members whose runs differ. Exact enumeration (script, part B) covers 80 random instances and 1031 surviving sets, on scaffolds whose inputs depend on the answers. The exchangeability inequality holds in every case (smallest ratio 1.60), and so does the one-round inequality (largest ratio 0.9565). For a single member the refutation probability can be as low as 0.34 times γ/(2L), so the averaged form is necessary. The three-function example gives 0.0100 against 1/4, and 0.4901 against 0.2475. |
| 9.2: I1, "below 1 only when n exceeds (2L/γ − 1)·K ln 2" (unchecked item 1) | CORRECT | Re-derived from ln(1/(1 − x)) ≤ x/(1 − x). Checked on 294 triples (L, γ, K). At n = ⌊(2L/γ − 1)·K ln 2⌋ the bound is still at least 1 in every case. For L = γ = 1 the threshold is K. |
| 9.2: I1, "ln(1/δ) where R4 has the factor 1/δ", "empty for a person" | CORRECT | Compared with R4 (2L²·K ln 2/((L + 1)·n)). |
| 9.2: I1, separation depends on the machine (companion note, Proposition 8(5)) | CORRECT | I read Proposition 8(5) and Theorem 9 of `ultranatural/note.md`. With two answers, K(y) + K(y′) goes into c. The sentence tacitly assumes that f is isolated, as the context implies. |
| 9.2: "The price of the bet" | WRONG as worded; one clause fixes it | Proposition 7.5(a) is for an imitator that chooses its member "in any way that does not depend on (z, ρ)". Without that clause the printed sentence is false. Counterexample (script, part C): one call per run at an input uniform on {1, 2, 3}, the class {h₀ ≡ 0, h₁ ≡ 1}, and the human h₀ altered at the input 1, so ε = 1/3, and no member is closer than h₀. The imitator "h₁ if the input is 1, otherwise h₀" answers each run with one member and is never wrong. Finding 1. |
| 9.2: the fall-back prior (Proposition 7.5(c)); "whether the exponential rate survives this is open" | CORRECT | Compared with Proposition 7.5(c) and Section 10.1, item 7. |
| 9.2: "No data decide between the two bets" | CORRECT | Proposition 7.1(b). |
| 9.3: E1, the statement | CORRECT | Compared with Definition 1.4, Protocol R^ep, Lemma 1.6, Theorem 1.7(b) and Theorem 1.8(a), (b), sentence by sentence. "Tolerate answers replaced in at most k episodes" is Theorem 1.8(b). The validation round is Theorem 1.8(a). |
| 9.3: E1, *Idea.* | CORRECT (one nit) | Lemma 1.3, Lemma 1.6, and the coupling of Theorem 1.7(b). The word "page" is not defined (finding 11). |
| 9.3: E1, "What it does not say." (2·L_e·K ln 2/n; min{4m_e, L_e/2}; Example 1.10; empty for a person) | CORRECT | Compared with Theorem 1.9(a), Proposition 1.9a with its consequences, Example 1.10 (total variation 1) and Section 10.1, item 1. |
| 9.3: E2 and the sentences on what it says and does not say | CORRECT | Compared with Theorem 1.11 (ln(W/w(ν)) ≤ ln(1/w(ν))), Proposition 1.14 and Corollary 1.12 with the example after it. |
| 9.4: the four parts | CORRECT | Compared with Propositions 7.8, 7.9 (with Ville) and 7.10; with Pr7(a), the example after R4, "At λ = 1 the statement fails", H2, R6(b) and R6(c) in the assembled note; and with Paper 2 as Section 5.1 of the note quotes it. |
| 9.5: the seven fatal objections | CORRECT (one passage incomplete) | Seven bullets correspond to O1, O2, O3, O4, O5, O8 and O18. "Silent failures": the rocks and whitelists agree with the paragraph "Rocks" of Section 7.4 as it stands now. N4 and Ab1(b) are quoted correctly. The statement of Ab5 agrees with the current Ab5 block (four hypotheses, no constants, the three limits), but Ab6 is missing (finding 2). |
| 9.5: "The human reads what the imitator wrote" | CORRECT | Proposition 1.16 and O8: "does not exclude" is the right reading of an upper bound. |
| 9.5: five answered, eight answerable, two outside | CORRECT | Matched to O11, O14, O16, O21 and O22 (answered); O6 with O19, O9, O10, O12, O13, O15 and O7 (answerable); O17 and O20 (outside). 5 + 8 + 2 = 15. "L/δ" for chosen questions is the rare-points class of Section 4.3. "1/δ" for a late round is O7(iv) and O12. |
| 9.5: "What survives" | MINOR | The constant 1/16 holds for δ ≤ 1/20 (my grid has 152 696 cases, smallest ratio 1.084; the editor's has 31 257). R7 and Pr6(b) are quoted correctly with their hypotheses. The pointer "(R1, Section 3.4)" is wrong (finding 6), and Pr6 is cited without its letter (finding 10). |
| 10: the first sentence and the questions of the seven tests | CORRECT | They agree with Section 5 of `research/understand/notes.md`, word for word up to "theorems" in test 4, which the editor changed on purpose. |
| 10: the table cells of tests 1 and 3 | CORRECT | They agree with the proof file's table and with the paragraph in Section 5 that the referee round added. |
| 10, test 1: Corollary 3.2′, decomposition (S4(i)), 0.4·√L (Example 3.2b), Examples 3.4 and 3.5, "now" | CORRECT | Compared with each statement. |
| 10, test 2: Paper 1, Proposition 8.2; `ultranatural/note.md`, Theorem 3 | CORRECT | I read the proposition in `solomonoff-operator-induction/paper/sections/ood.tex`. It is the second proposition of Section 8, so 8.2. Its part (a) is for W, part (b) for the one-tape version, and the posterior is at least ½ on D ∪ b|_S for D not meeting Q. I read Theorem 3 with Lemma A. "Every scheme whose only bias is the machine's" is the companion note's own paraphrase of "relabelling-equivariant". |
| 10, test 3: the two statements, tables of the data, hypotheses that act with intent | CORRECT | Compared with Theorem 3.2(b) and (c), Remark 3.2a and O11. |
| 10, test 4 | CORRECT | The same sources as Section 9.4. |
| 10, test 5: 2.4·10³ and 7.0·10⁴, 300, the pointers | CORRECT | (30·ln 2 + ln 20)/0.01 = 2379, and (1000·ln 2 + ln 20)/0.01 = 69 614. |
| 10, test 6 | MINOR | It agrees with Ab2 and with the current Ab5 block, including the ε·L count of Ab5's "What it does not say" (i). But "between the two" now conflicts with Section 7.4, which calls Bat_ε a whitelist (finding 3), and Ab6 is missing (finding 2). |
| 10, test 7 | CORRECT | Unchanged in substance. |
| 10: the imitator built from tests on the seven tests (unchecked item 3) | MINOR | The arithmetic is right: 10·22/2200 = 0.1. That R7 holds for this imitator follows from `proofs/rehearsal-core.md`, Proposition 5.6, which is stated for every kernel M^(t) that is a function of the earlier rounds; the rule a_t of Rule NH is such a kernel. The other verdicts follow from Pr5, Pr6, Example 6.5, Example 6.5a and Proposition 7.3 as Sections 8.4 and 8.5 state them. "Passed" for the guard contradicts the next sentence of the same paragraph and the table's "met in frequency" (finding 4). |
| The proof file: Proposition 4.4, item 8; the additions to Section 5; the paragraph after Definition 7.2; "Where the bound says something"; the idea and its counterexample in Section 7.2; the paragraphs after O5 and before "The three parts of the original claim"; part 14; Section 11; Section 12.5 | CORRECT | Each agrees with the statements it quotes. Item 8 has "more than 1 − δ/2", as Theorem 7.6, item 3, of `proofs/shift-abstain.md` has. The note's Ab5 has "at least 1 − δ", which is weaker and therefore also true. No numbered statement or proof was changed, as Section 12.5 says. |

### 1.2 The unchecked list, line by line (check item 2)

1. **The threshold of I1: CORRECT.** Re-derived by hand, and checked on my own grid (part A).
2. **The idea of I1 and the three-function example: CORRECT.** Part B: exact enumeration and the example recomputed independently.
3. **The imitator built from tests on the seven tests: MINOR** (finding 4). The appeal to Proposition 5.6 of `proofs/rehearsal-core.md` is sound for Rule NH itself and not only for the rule that the editor's script tests. That proposition is stated for every imitator computed from the earlier rounds.
4. **The list of bets: CORRECT,** with one convention point (finding 8). The data do not confirm bets 2 to 5. Bet 4 can sometimes show, by Example 1.13, but it can never be confirmed, so "do not confirm" is right.
5. **The sentence on a prior built from knowledge: MINOR** (finding 5).
6. **The two clauses of test 6 (ε·L, "drawn afresh"): CORRECT** for Ab5, and agreeing with the current Ab5 block. They are now incomplete because of Ab6 (finding 2).
7. **E1 restated, with its idea: CORRECT** (nit: finding 11).
8. **The definitions of patch and class without patches: CORRECT.**
9. **Theorem 3.2(b) and (c) in the note's letters, with L^(−n) and 2^(−ℓ): CORRECT.**
10. **The sentence of 9.5 on rocks and whitelists: CORRECT.** It still agrees with Section 7.4 after that section's changes in this round: rows 3 to 5 with parameters that make soundness a theorem refuse every unasked input with sep(x; A) below about K.
11. **Proposition 8.2 of Paper 1, and Theorem 3 and Proposition 8(5) of `ultranatural/note.md`: CORRECT.** I read all three in their files.
12. **The wording of all four blocks: read in full.** The verdicts above cover every sentence that states mathematics. The rest is covered under checks 4, 5 and 7.

### 1.3 The editor's script (check item 3)

I ran `proofs/code/assumptions_editor_referee.py` in a scratch copy. It took 1.8 seconds, and its output is identical, byte for byte, to `proofs/code/assumptions_editor_referee.out`. I also read its code. Block 3 enumerates Protocol R′ exactly, as Section 12.5 says. Block 7 checks R7 only for the rule "recorded answer or default", not for Rule NH. The sentence of the note does not depend on block 7, because Proposition 5.6 covers Rule NH. No other script in `proofs/code/` has "referee" in its name and belongs to this part.

### 1.4 Conventions (check item 4)

* **Labels: CORRECT.** H1, H2, Protocol R, N8, I1, E1, E2, Ab5, R6(b) and R6(c), Pr7(a) and S4(i) follow the convention. The exception is "(Pr6; …)" in "What survives", which cites Pr6(b) (finding 10).
* **Letters: CORRECT.** γ is the separation in I1 and only there in 9.2. δ is a failure probability, or the probability of the exceptional event in 3.7. ε is the mass of the patch in 9.2 and the fraction of a batch in 9.5 and test 6; these are different subsections. ℓ is the length of the seed. The share of the fall-back prior is q, not κ, as the conventions require.
* **Terms: one exception.** Episode, patch, separated, isolated, patch-free prior, table of the data, rock, whitelist and committee are defined or recalled where they are used, and "the deployed run" and "answer distributions P(·|x)" are used as the conventions say. "A class without patches" is used in the list of bets before 9.2 defines it (finding 8). "Page" in E1 is not defined (finding 11).
* **"What it does not say.": CORRECT.** It is present after I1, N8, E1 and E2 and in 3.7 under A2.
* **The order of K for a person: CORRECT.** The figure 10⁹ appears only in 9.1, where it has the hedge and the source "(1986; not read in the source)" and the sentence "This is what 'of the order of 10⁹ bits' means wherever the note says it".
* **Empty for a person: CORRECT.** It is said at I1 ("as empty as R1"), at E1 and at E2. R3, Ab1 and E1 are on the lead's list: R3 and Ab1 are in other parts, and E1 is here.

### 1.5 Pointers (check item 5)

In the assembled note every "Section x.y" and every label cited by these blocks exists and says what the citing sentence says: Sections 1, 2, 3.1 to 3.7, 4, 4.1, 4.3, 5.1, 5.2, 7.4, 8.4, 8.5, 8.7, 9.1 to 9.5, Section 10 test 3, and Section 13 question 1, together with R1 to R7, V1, N1, N2, N2b, N2d, N4, S4, Ab1, Ab2, Ab5, H1, H2, R4, R6, Pr5, Pr6 and Pr7. The exception is "(R1, Section 3.4)" (finding 6).

Every numbered statement of `proofs/assumptions.md` that the blocks cite exists and says what is claimed of it. I checked Example 1.1, Remark 1.1a, Lemmas 1.3 and 1.6, Theorems 1.7 to 1.9, Proposition 1.9a, Example 1.10, Theorem 1.11, Corollary 1.12, Propositions 1.14 to 1.16, Theorem 2.1, Example 2.3, Proposition 2.4, Theorem 3.2, Corollary 3.2′, Remark 3.2a, Example 3.2b, Examples 3.3 to 3.6, Theorem 6.1, Propositions 6.3 to 6.5, Remark 6.6, Propositions 7.1 and 7.5, Example 7.6, Propositions 7.7 to 7.10, Definition 7.2, Lemma 7.3, Theorem 7.4, and Sections 5 and 8. I also checked `proofs/rehearsal-core.md`, Proposition 5.6.

### 1.6 Attributions (check item 6)

All are CORRECT.

* **References.** Barron and Cover 1991 ("has the form of the index of resolvability"), Thompson 1933 ("goes back to"), Ville 1939 and Landauer 1986 agree with `references.md`. None of these sentences depends on the content of an unread source, except Landauer's figure, which is marked as the conventions require.
* **This repository.** Paper 1, Proposition 8.2 and `ultranatural/note.md` were read in their files.
* **The digest of the researcher's notes,** `research/understand/notes.md`:
  * the seven tests: Section 5, "[my own derivation …]";
  * the year for an episode: Section 2.13, "a year is probably enough";
  * the exception "now": F4;
  * "rock": F20;
  * harm to the reader of the output: F19, "do we get hacked when looking at it?";
  * the steeper prior with private coins: Section 2.4;
  * the ideal theorem: Section 1.1(e).

  The sentences say no more than the digest quotes.
* **Not opened.** No outside source; none was needed.

## 2. Findings, with exact replacements

All old sentences are copied from `research/sections/assumptions.md` as it stands.

**Finding 1 (WRONG as worded; Section 9.2, "The price of the bet").** Proposition 7.5(a) holds only for an imitator that chooses its member without regard to the run's z and ρ. The counterexample is in script part C.
* Old: "Then every imitator that answers each run with one member of the class has a run that differs from the human system's with probability at least ε, for every n."
* New: "Then every imitator that answers each run with one member of the class, chosen without regard to the z and ρ of that run (as a draw from a posterior is), has a run that differs from the human system's with probability at least ε, for every n."

**Finding 2 (MINOR; Section 9.5, "Silent failures", and test 6).** After these passages were worded, the lead added Theorem Ab6 to Section 7.4: the batch rule for whole runs of a rehearsed scaffold whose questions may depend on the answers. On every batch of tasks, at most ε·m delivered runs differ from the human system's, with certainty, at a price n = 4L·(b ln 2 + ln(1/δ))/(ε·ε′). The two passages still describe Ab5 correctly. But they say that the batch rule's ε is "not a bound for a run" and that its questions are "drawn independently from one law", without saying that Ab6 has neither limit. The editor's own note, item 5, asks that these passages follow any change.
* 9.5. Old: "That rule does not act on inputs that arrive one at a time, its ε is a fraction of the inputs of a batch and not a bound for a run, off the law of its questions it may refuse everything, and for a person its price is as far out of reach as that of R1."
* 9.5. New: "That rule does not act on inputs that arrive one at a time, its ε is a fraction of the inputs of a batch and not a bound for a run, off the law of its questions it may refuse everything, and for a person its price is as far out of reach as that of R1. For whole runs of a rehearsed scaffold, whose questions may depend on the answers, Ab6 (Section 7.4) bounds the runs themselves: on every batch of tasks at most a fraction ε of the delivered runs differ from the human system's, at a price linear in L·b; it too needs a deterministic human and a batch known in advance."
* Test 6. Old: "And off the law of its questions it may refuse everything."
* Test 6. New: "And off the law of its questions it may refuse everything. Ab6 (Section 7.4) is the same rule for whole runs of a rehearsed scaffold: on every batch of tasks at most a fraction ε of the delivered runs differ from the human system's, with certainty, at a price linear in L·b."

**Finding 3 (MINOR; test 6).** Test 6 defines a whitelist as "a rule that refuses what differs in a simple way from what was asked and acts elsewhere", and then puts the batch rule "between" the rock and the whitelist. Section 7.4, in the Ab5 block, says "In the class of programs of total functions Bat_ε is a whitelist". The heading there reads "Between the rock and the bet".
* Old: "Between the two stands the batch rule (Ab5, Section 7.4)."
* New: "Between the rock and a whitelist whose soundness is a bet stands the batch rule (Ab5, Section 7.4): in the sense of Section 7.4 it is a whitelist, but one whose soundness up to a rate ε is a theorem."

**Finding 4 (MINOR; Section 10, the imitator built from tests).** "Passed" for the guard contradicts the next sentence of the same paragraph, which says that a rare kind of input can be answered against a kept property nearly every time. It also departs from the table's "met in frequency" for the same kind of guarantee.
* Old: "Guard and budget are passed for listed properties and for nothing else:"
* New: "Guard and budget are met for listed properties, in frequency as test 1 is met for the mixture, and for nothing else:"

**Finding 5 (MINOR; Section 9.1, what a prior built from knowledge can buy).** "Candidate humans that the prior … cannot tell apart on the inputs of the closed system" can be read as humans who answer alike on those inputs. For such humans K_Π is smaller (Proposition 2.2). What Proposition 2.4(b) gives is a statement about humans who differ there and among whom the prior does not favour the one in question.
* Old: "So unless the prior happens to favour the human in question, K is at least the logarithm of the number of candidate humans that the prior, with all knowledge built in, cannot tell apart on the inputs of the closed system."
* New: "So if N candidate humans answer differently on the inputs of the closed system, and the prior, with all knowledge built in, gives the human in question no more than the average weight among them, then K is at least log₂ N; a prior makes K smaller only by favouring that human."

**Finding 6 (MINOR; "What survives", pointer).** R1 is in Section 3.1. The bound L·√(K ln 2/(2n)) for a human who varies is Proposition 9.1 of `proofs/rehearsal-core.md`, stated in Section 3.4.
* Old: "and at most L·√(K ln 2/(2n)) otherwise (R1, Section 3.4)."
* New: "and at most L·√(K ln 2/(2n)) otherwise (R1 in Section 3.1, and Section 3.4 for a human who varies)."

**Finding 7 (MINOR; Section 3.7, the remedies).** As written, a date reads as an example of an input that carries nothing.
* Old: "inputs that carry nothing, such as a date, which a rehearsal input could not carry;"
* New: "deployed inputs that carry nothing which a rehearsal input could not carry, such as a date;"

**Finding 8 (MINOR, convention on terms; Section 9, the list of bets).** "A class without patches" is used before 9.2 defines it.
* Old: "5. *A class without patches.* A fifth bet, which one may add, is on the form of the class."
* New: "5. *A class without patches.* A fifth bet, which one may add, is on the form of the class: that no hypothesis differs from the human only on runs of small probability (Section 9.2 makes this exact)."

**Finding 9 (nit; Section 9.1, additive work).** L·K ln 2/((k + 1)δ) at k/L = δ = 0.1 is at most 69.3·K, and approaches it only for long runs (34.7·K at L = 10).
* Old: "The bound of R3 for this class is about 69·K at these values, so the factor 1/(θδ) is not needed here."
* New: "The bound of R3 for this class is at most K ln 2/(θδ) ≈ 69·K at these values, and close to it for long runs, so the factor 1/(θδ) is not needed here."

**Finding 10 (nit, convention on labels; "What survives").**
* Old: "(Pr6; it assumes A3, and A1 at the asked calls)"
* New: "(Pr6(b); it assumes A3, and A1 at the asked calls)"

**Finding 11 (nit; E1, *Idea.*).** "Page" is not defined.
* Old: "a sampler whose input is the page of the episode so far (Lemma 1.3)"
* New: "a sampler whose input is the page of the episode so far, that is, its earlier messages and answers with the new message (Lemma 1.3)"

**Finding 12 (nit; block A0, punctuation).**
* Old: "A1 fails for a person who remembers, within a run the earlier calls and from one question of the protocol to the next the earlier questions; the recorded answers need not show it."
* New: "A1 fails for a person who remembers: within a run, the earlier calls, and from one question of the protocol to the next, the earlier questions; the recorded answers need not show it."

**Finding 13 (nit; block A0).** The oracle inequality compares with the best trade-off, and the price of the hypothesis is part of it.
* Old: "and the bounds then compare the imitator with the best hypothesis on the runs that the imitator makes, not on those of the human system."
* New: "and the bounds then compare the imitator with the best hypothesis, its price included, on the runs that the imitator makes, not on those of the human system."

## 3. Length (check item 7)

No finding required the following passages, or they repeat text that stands nearby. Each could go back to a pointer without loss for the reader. None of them is a definition, a hypothesis or a "What it does not say."

1. **Test 4,** from "With one answer per input the two cannot be told apart" to "(R6(c))". This repeats, nearly word for word, the third part of Section 9.4, which test 4 already cites. It could be replaced by "From the sampler with coins filled in: only by questions put twice, or by a steeper prior (Section 9.4)."
2. **Section 9.2, the last two sentences of the paragraph "No data decide between the two bets"** ("For every set of inputs …" and "The universal prior keeps a doubt …"). They repeat the first and third paragraphs of 9.2. The first sentence, with "(Proposition 7.1)", carries the point.
3. **Section 9.5, "Silent failures".** It restates the four hypotheses and three limits of Ab5 that test 6 states again. One of the two could carry them and the other point to it. The lead's decision asks for both passages to change, not for the statement to appear twice.
4. **Section 9.2, the sentence on the fall-back prior** ("Mixing the full prior into the patch-free one …"). It was restored from the list "Left out for length" without a finding. One sentence; low priority.

## 4. What I did not check

* I did not read the five referee reports, so I did not check that the table of Section 12.5 decides every finding that concerns this part, or that each decision matches its report. I checked the decisions only where they show in the text.
* I did not re-derive the proofs of Theorems 1.7, 1.8, 1.9, 2.1, 6.1 and 7.4, Propositions 1.9a, 6.4 and 7.5, or Remark 6.6. I compared the note's statements with the proof file's statements, and for Theorem 3.2(b), (c) and Theorem 7.4(a) I re-derived the step that the note prints. The proofs were checked in earlier rounds.
* I did not check Ab6 or Theorem 7.11 of `proofs/shift-abstain.md`. Finding 2 uses only their statements as the current Section 7.4 prints them. The shift-abstain block changed while I was working (commit b3de6116), and it may change again.
* I did not check Ab2 beyond the sentence that test 6 quotes. I did not check the whitelist attribution of Section 6.1, item 3, of the digest, which Section 7.4 makes and these blocks only use.
* I did not open Paper 2, the researcher's notes, or any outside source.
* I did not rerun the script of the second round (`proofs/code/assumptions_editor_second.py`), whose rerun Section 12.5 reports.
* I did not check the sentences that the editor proposes for the lead's files (the editor's notes, item 7), or the other parts' sources beyond the passages cited here.
