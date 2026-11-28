# Check of the last edits: the sentences of commit 4ba0bf99 against the proof files

Role: a referee of the mathematics. Object: every sentence that commit 4ba0bf99 (parent d75e9f74) added or changed in `research/sections/intro.md`, `research/sections/shift-abstain.md`, `research/sections/assumptions.md`, `research/sections/property-batch.md`, `research/sections/related-work-final.md`, `README.md` and `proofs/assumptions.md`. The commit applied the findings FR1 to FR15 of `verification/final-reader.md`; the lead reworded several replacements, cut three paragraphs of Section 9.5 to one, removed two remarks on a sharper count from Section 7.4 and wrote μ for the law of the questions in the block of Ab5.

Method. For each changed sentence I looked up the statement of the proof files on which it rests and decided whether the sentence says what is proved, less, or more. I recomputed every number with a script. I went with particular care through the twelve inferences that the reader had marked as his own or that the lead reworded, through the paragraph that replaces the three paragraphs of Section 9.5, and through everything that the commit removed. Grades: CORRECT; MINOR (the sentence says a little more or less than is proved, or drops a hypothesis); GAP (something that the text or the record needs is missing); WRONG (the sentence is false as it stands); WORDING (no error of content).

I changed no existing file of the project. The files that I wrote are this report, the script `verification/code/final-edits_check.py` and its output `verification/code/final-edits_check.out`.

## Summary

1. **No number in the changed text is wrong, and no theorem, bound or constant was changed by the commit.** I recomputed 9 and 13 bits (coverage), 31, 67 and about 1440 bits (a working life of answers), the factor 30, the probability 1 − 3δ and "about thirty times the price of R1". All agree with the formulas of the proof files.
2. **One changed sentence is false for one of the rules that it speaks of (E1, WRONG).** The sentence added before the block on batches in Section 7.4 says of "the rules above" that with a parameter that makes their soundness a theorem "they are rocks below a complexity of about K". This is proved for the threshold rule, the minimum rule and the novelty rule. Enumeration is one of the rules above and is sound once b ≥ K, and it is a rock below the complexity b − K_D − c only (Proposition 7.5(2) of `proofs/shift-abstain.md`); that radius falls to b − K as the data single out the human, and at K_D = K = b nothing is forced. The paragraph "Rocks", a few lines above the sentence, states this correctly.
3. **Six sentences say a little more, or a little less, than is proved (E2 to E7, MINOR).** Test 6: "what they change is the price"; they change the kind of guarantee as well. Section 9.5: "independent draws from the law of the questions" is the hypothesis of Ab5 and not of Ab6. Test 1: the bound covers the guard on an internal variable when the program is the human's own, which the sentence says only in its gloss. Ab5, item (iv): "The data cannot confirm the bound" holds in the class of all programs and fails in some classes. README, answer 2: the probability and the prefix-free language are missing, and with all binary strings as programs the number would be 8 bits and not 9. README, answer 7: "with fresh coins" is missing.
4. **Four gaps (E8 to E10 and E16, GAP).** "The sharper count" of Ab6, item (iv), is no longer stated in the note; its pointer leads to item 3a of Theorem 7.11, which exists. Question 8 of Section 13 still asks for the condition "on a batch of whole runs of different lengths", and the statement for runs of equal length, which it presupposes, was cut from item (iii) after Ab5. The inference of test 1 on the guard on an internal variable is written in no proof file, and the proof file's paragraph on that guard reads as its opposite. And two passages of `proofs/assumptions.md` still describe the sentences of Section 9.5 and of test 6 as they were before this commit.
5. **Five points of wording (E11 to E15).**
6. **The twelve inferences (a) to (l).** Right as they stand: (a), (e), (f), (i), (j), (k), (l), and the half "they refute it only when" of (c). Right in the mathematics, with one restriction to be made explicit: (b) (E4). Not right as worded: (d) (E1), (g) (E2), (h) for Ab6 (E3), and the half "cannot confirm" of (c) for arbitrary classes (E5).
7. **The paragraph that replaces the three paragraphs of Section 9.5.** The counts five, eight and two are right, each example stands in the group in which the note names it, and Section 3.7 does treat the ways in which A1, A2 and A3 fail in practice.
8. **What the commit removed.** No remaining statement needs a removed statement for its truth. Two remaining passages refer to statements that are no longer in the note (E8, E9).

## What was read and run

Read in full: the difference between d75e9f74 and 4ba0bf99 for the seven files (`git diff`, every hunk); `verification/final-reader.md`; `research/orchestration/apply-notes.md`; the section source `research/sections/shift-abstain.md`; the text of `research/sections/assumptions.md` (Sections 3.7, 9 and 10); Sections 1 to 3.6 in `research/sections/rehearsal-core.md`.

Read in the proof files. `proofs/shift-abstain.md`: Sections 0.1 to 0.3, 1, 3, 4, 5, 6 and 7 (all of 7.1 to 7.5, with the proofs of Proposition 7.5, of Theorem 7.6, items 1 to 4 and 3a, and of Theorem 7.11, items 1 to 4 and 3a). `proofs/rehearsal-core.md`: the summary table, Sections 0 and 1, Section 5 from Definition 5.0 to the remarks after Proposition 5.6, the statements of Theorem 7.1 (R2 for a function), Theorem 8.4 (R3) and Proposition 9.1, and the head of Section 13. `proofs/one-mind.md`: Section 5.2 (Theorem 5.5 with its proof, Corollary 5.6, Proposition 5.7). `proofs/assumptions.md`: Section 1.1 with Remark 1.1a, Section 2 (2.1 to 2.3), Section 3 (Definition 3.1 to Example 3.6), Proposition 6.3, Section 7 (7.1 to 7.3), and Section 8 in full. `proofs/property-online.md`: the statement of Theorem 6.2 in part, the statement of Example 6.5a with the beginning of its proof, and the record of the passage after Pr6 in Section 11.6. `proofs/property-batch.md`: the entry of Theorem 4.2, Corollary 4.3 with its proof, and the paragraph "Where it comes from".

Read elsewhere, for single sentences: `research/sections/property-online.md` (the paragraphs after Pr5 and Pr6), `research/sections/property-batch.md` (the opening of Section 8, Pr2(a)), `research/sections/open.md` (questions 7 and 8), `research/sections/one-mind.md` (the table and the notes on R6); the digest `research/understand/notes.md` (its summary point 3, Section 2.2 and the table of Section 3, part A); Paper 1, `solomonoff-operator-induction/paper/sections/ood.tex`, Propositions 8.1 and 8.2 with the paragraph between them; the companion note `ultranatural/note.md`, summary point 3 and the statement of Theorem 3.

Run. (1) The note was assembled in a scratch copy from the section sources as they stand; the result is identical, byte for byte, to `note.md` of the project. So what is said below about a section source holds for the note. (2) The script `verification/code/final-edits_check.py` (standard library, less than a second). It has ten parts: the arithmetic of the numbers (parts 1 to 4); exact enumerations for what the data can show about the bound b (part 5); an instance for E1 (part 6); the classes of the twenty-two objections, read from the table of `proofs/assumptions.md` (part 7); the certificate for a pool and the example behind answer 8 (part 8); an exact check of R7 for every set of inputs and three humans (part 9); and a count that every sentence quoted for replacement in this report occurs exactly once in the named file (part 10).

## Each changed passage with its verdict and what it was checked against

Numbers of statements are those of `proofs/shift-abstain.md` unless a file is named.

### `research/sections/intro.md` (Section 0)

| no. | passage | checked against | verdict |
|---|---|---|---|
| I1 | "In short": "(a *generic* prior)" | the term as Section 9.1 uses it; a name, no claim | CORRECT |
| I2 | "In short": "What can be afforded is this: for another imitator, built from tests and not from a class, … (answer 10)." | the note's statements of Pr6(b) (Section 8.4) and of V1(a) (Section 3.5); the first row of the table of Section 9.1, n·θ·δ/ln 2 = 1442.7 bits | CORRECT |
| I3 | "In short": "Rules that may refuse do better … nothing of the kind is proved here." | Theorem 4.4 (Ab1(b)); Theorem 7.11, item 1, and Corollary 7.12; Remark 7.13(iii); Example 7.9(c) | CORRECT (inference (i) below); one clause is WORDING (E11) |
| I4 | answer 1: "… and that the protocol's coins are fresh and the class and its weights were fixed before them (Section 1 has the three assumptions, A1 to A3)." | A3(i) to (v), `proofs/rehearsal-core.md`, Remark 1.7; the proof of Theorem 5.1 there | CORRECT; it says less (part (iv) of A3 is left to Section 1) |
| I5 | answer 2: "That is not far: … at most 9 bits, and no choice of δ reaches beyond 13 bits." | "In bits" after Proposition 5.6 of `proofs/rehearsal-core.md`; Corollary 3.2′ of `proofs/assumptions.md` | CORRECT (script, part 1) |
| I6 | answer 3: "the computation answered by the human (the *human system*)" | Section 1 of the note | CORRECT |
| I7 | answer 5: "one *closed* system, that is, one computation that is run in advance on tasks from a fixed law (Section 1)" | the conditions (C1) to (C3), `proofs/rehearsal-core.md`, Remark 1.7 | CORRECT; it says less (condition (C3) is not in the gloss; the pointer leads to it) |
| I8 | answer 6: the glosses of *silent errors* and *abstentions* | Theorem 3.3 and Corollary 3.6 (N7): Sil counts wrong predictions, Abs the abstentions that nobody answers | CORRECT |
| I9 | answer 7, second way: "Section 7.2 has two ways of cutting the plausible set. … (Ab2(d))." | Proposition 5.2(a); Theorem 5.3(a), (c); Theorem 5.6(a) | CORRECT (inference (k)); the next sentence, which the commit did not change, now collides with it in wording (E12) |
| I10 | answer 7, third way (the bullet from "After the rehearsal of answer 1" to "as that of R1.") | Theorem 7.11, items 1, 3 and 4; Remark 7.13(ii), (iii), (vi); R1 | CORRECT (script, part 3) |
| I11 | the closing of answer 7 | Theorem 7.11, item 1; Corollary 7.12; Remark 7.13(iii) | CORRECT |
| I12 | answer 8: "The researcher's objection to the idea stands: …" | the entry and the closed form of Example 6.5a in `proofs/property-online.md`; the opening of Section 8 and the paragraph after Pr6 in Section 8.4 of the note | CORRECT (inference (j)) |
| I13 | answer 10: "…, if the human is nearly deterministic"; "where γ is the separation: …" | V1(a) as the note states it and Proposition 2.5 of `proofs/assumptions.md`; Definition 7.2 and Theorem 7.4 of `proofs/assumptions.md` | CORRECT (inference (l)) |
| I14 | the last paragraph (the guide to a first reading) | the places that it names exist: Section 3.3; the head of Section 7; the paragraph "Rocks and whitelists"; N7(b) in Section 6.2 | CORRECT (no mathematical claim) |

### `research/sections/shift-abstain.md` (Sections 6 and 7)

| no. | passage | checked against | verdict |
|---|---|---|---|
| S1 | Section 6, head: "A1 to A3 hold for the rehearsal, as in Section 3." | Setting 1.0, Lemma 1.2, Corollary 1.3 | CORRECT |
| S2 | Section 7, head: "Where a statement speaks of rehearsal (Ab1(b), Ab2(d), Ab6), A1 to A3 hold for it, as in Section 3." | Theorems 4.4, 5.6 and 7.11 are the three statements of Section 7 about a rehearsal | CORRECT |
| S3 | after Ab2: "Then two things follow. … Both are empty for a person." | Theorem 5.3(a), (c); Theorem 5.6(a), (b) and its "Reading" | CORRECT (inference (f)) |
| S4 | "A rule is *frozen* in this section when no further question is put to the human, so that the set A no longer grows." | Section 1.1 ("frozen at D"); Definition 7.4 | CORRECT |
| S5 | the table, row 2: "enumeration with the bound b (N7(b), Section 6.2)" | Proposition 6.1(3); Proposition 7.5(2) | CORRECT |
| S6 | "*Decomposition.* This is where …" | Proposition 7.5, items 0 to 6; the last sentence of "Which are whitelists" | CORRECT (inference (e)) |
| S7 | "With a parameter that makes their soundness a theorem they are rocks below a complexity of about K; with a moderate parameter their soundness is an assumption that the data cannot confirm, a bet." | Proposition 7.5(2) to (5); "Which are rocks"; Corollary 5.5 | first half WRONG for enumeration (E1, inference (d)); right for rows 3 to 5; second half CORRECT |
| S8 | Ab5: μ for the law of the questions, "(the proof file writes P for this law)" | Setting 7.6; every place of the block compared, no P is left for that law | CORRECT |
| S9 | "With ε·m < 1 it is enumeration with the bound b, used after the last question: …" | Theorem 7.6, item 1; Remark 7.8(ii) | CORRECT |
| S10 | Ab5, item (iii), shortened | Remark 7.10(a), (b); Example 7.9(c) | CORRECT; what it no longer says is presupposed by Section 13, question 8 (E9) |
| S11 | Ab5, item (iv): "The data cannot confirm the bound, and they refute it only when … (Remark 7.8(iii))." | Remark 7.8(iii); the argument under (c) below; script, part 5 | "refute it only when": CORRECT; "cannot confirm": MINOR (E5) |
| S12 | Ab6, item (iii): "… and the rehearsal shows it only when no function of weight at least 2^(−b) fits the answers." | Remark 7.13(iii); the argument under (c) below; script, part 5b | CORRECT |
| S13 | Ab6, item (iv): "In the units of Section 9.1: …" | Corollary 7.12; Theorem 7.11, item 3a; R1 | the three numbers CORRECT (script, part 2); "the sharper count" is a GAP (E8) |
| S14 | Section 7.5: "For the batch rules of Section 7.4 (Ab5, Ab6) nothing is proved for a human who varies: …" | Remarks 7.10(c) and 7.13(iii) | CORRECT |
| S15 | the items of the two paragraphs "What it does not say" on lines of their own | old and new text compared: items (i), (ii), (v) after Ab5 and (i), (ii), (v), (vi) after Ab6 are unchanged word for word | CORRECT |

### `research/sections/assumptions.md` (Sections 3.7, 9 and 10)

| no. | passage | checked against | verdict |
|---|---|---|---|
| A1 | Section 3.7: "A pool varies unless its members all answer alike. … only where its members nearly always give the same answer." | the statements of R1, R2, R3, R6(b), Ab1, Ab5, Ab6 in the note and in the proof files; V1(a) as the note states it; Proposition 2.5 of `proofs/assumptions.md` | CORRECT (inference (a)); two names are loose (E13, WORDING) |
| A2 | Section 9, first bet: "The batch rules of Section 7.4 need more than an affordable K: …" | Settings 7.6 and 7.11; Remarks 7.8(iii), 7.13(iii) | CORRECT (inference (c)) |
| A3 | Section 9.1: "a batch is here a set of questions that are answered at the same time, not a list of inputs fixed in advance as in Section 7.4" | `proofs/assumptions.md`, Proposition 6.3 | CORRECT |
| A4 | Section 9.5, "Silent failures": from "Given a batch that is fixed in advance" to "(Section 7.4 has the statements, and what the rules refuse)" | Theorem 7.6, items 1 and 4; Theorem 7.11, items 1 and 4; Remarks 7.8(iii), 7.10(c), 7.13 | the first sentence is MINOR for Ab6 (E3, inference (h)); the list of limits is CORRECT |
| A5 | Section 9.5: "Of the other fifteen objections, …" | `proofs/assumptions.md`, Section 8, the table and O6, O7, O9 to O22 | CORRECT (see "The cut in Section 9.5" below) |
| A6 | test 1: "For n = 10⁵ and L = 10 that reaches … (Section 3.3). The language may be any … simple only given the human." | Corollary 3.2′ and Theorem 3.2(a) of `proofs/assumptions.md` with the "Reading of (a)" | numbers CORRECT; the inference is right in its mathematics and needs one more restriction (E4, inference (b)) |
| A7 | test 2: "Take a decidable set Q … (`ultranatural/note.md`, Theorem 3; see References)." | Paper 1, Proposition 8.2 (a) and (b); the companion note, summary point 3 and Theorem 3 | CORRECT (the content is that of the old sentence; the two terms now agree with their sources) |
| A8 | test 6: from "Between the rock and the whitelist that is a bet" to "as far out of reach as that of R1." | Theorems 7.6 and 7.11; Example 7.9(b); Remark 7.8(ii), "What the price buys" | the second sentence is MINOR (E2, inference (g)); the rest CORRECT |

### The other files

| no. | passage | checked against | verdict |
|---|---|---|---|
| P1 | `property-batch.md`, Pr2(a): the sentence on the researcher's claim moved to the head | `proofs/property-batch.md`, Corollary 4.3(c) ("v(x) ≤ 1 − 1/C_R for every x ∈ X, seen or not") and "Where it comes from"; the statement of Pr2(a) that follows the sentence | CORRECT in content; "this" has lost what it referred to (E15, WORDING) |
| W1 | `related-work-final.md`: μ for the law of the examples | — | CORRECT (the letter only; three places, all changed) |
| R1 | `README.md`, answer 2: "That is not far: …" | as I5 | the number is right for a prefix-free language; MINOR (E6) |
| R2 | `README.md`, answer 7 | as I10 and I11 | numbers CORRECT; "with fresh coins" is missing (E7, MINOR) |
| R3 | `README.md`, answer 8: "And the researcher's objection to the idea stands: …" | the opening of Section 8 of the note | CORRECT |
| X1 | `proofs/assumptions.md`, Remark 1.1a, the addition | as A1 | CORRECT; two points of wording (E14); the file has nothing on the inference of test 1 (E10) and describes the note's passages on silent failures as they were (E16) |

### The twelve inferences of the task, one by one

**(a) Section 3.7, the pool.** A pool is the sampler "a member of the pool, drawn afresh at every call". Its answer at x is a point mass exactly if all members give one answer there with certainty; so it varies unless its members all answer alike, as the sentence says. Each statement that the sentence names is made for a deterministic human only:

* "the bound of R1 on unfaithful runs": R1 states E[β(M^(T))] ≤ L·K ln 2/n "for a deterministic human" (the note, Section 3.1; `proofs/rehearsal-core.md`, Theorem 5.1(c)), and the bound on the probability of an unfaithful run is "R2 for a deterministic human" (the note, Section 3.2; Theorem 7.1 there, "R2 for a function"). For a human who varies the bound is L·√(K ln 2/(2n)) (Proposition 9.1 there). The classification is right. The name is loose: R1 bounds unfaithful calls, and the statement about runs has the label R2 (E13).
* "the bound of R3 for the deployed mixture": the second sentence of R3, "For M^(T), a deterministic human and k + 1 ≥ θL, the failure probability is at most δ + K ln 2/(θ·n)", which is Theorem 8.4(c) of `proofs/rehearsal-core.md`, stated there for "a function f ∈ H". Right. The reader had proposed "the first bound of R3", which holds for every human; the lead's wording is the correct one.
* R6(b): Theorem 5.5 of `proofs/one-mind.md` is for a class of functions and a human who is one of them. Right.
* Ab1: Section 4 of `proofs/shift-abstain.md` opens "In Sections 4.1 to 4.5 the human is a function". Right. Ab5, Ab6: Settings 7.6 and 7.11. Right.

"What holds for a pool is what is proved for a human who varies" is right, because under the pool design A1 holds for the pool's sampler. The pointer "(Section 3.4)" leads to the counterparts of the first two statements only; R2 for a human who varies is in Section 3.2, R6(c) in Section 5.1, and the threshold rule in Section 7.5 (E13). "The certificate V1(a) is issued for it only where its members nearly always give the same answer" is what the certificate statement supports: the certificate is issued with probability at most exp(−m·s_P/2), where s_P is the probability that two independent answers of the human to the asked call differ (the note, Section 3.5), and for a pool these are the answers of two members drawn independently. For a pool of two members who answer as functions and disagree at one call in a hundred, the exact imitator of the pool passes 300 rounds with probability 0.22, and at one call in ten with probability 2·10⁻⁷ (script, part 8; the formula is that of Proposition 2.5(d) of `proofs/assumptions.md`).

**(b) Test 1, the language and the guard on an internal variable.** R7 holds for every set of inputs that is fixed before the protocol starts, "the human may be any process" (`proofs/assumptions.md`, Theorem 3.2(a)), and Corollary 3.2′ is the union bound over a finite family of such sets; the "Reading of (a)" says "simple or not, known to us or not, provided it is fixed before the coins are drawn". So the language of descriptions may be any that is fixed beforehand, also one whose descriptions use the human's own program: at most 2^k descriptions have at most k bits, each denotes one set, and nothing else is used. The first sentence is right. I confirmed R7 by exact enumeration on a small scaffold for all seven non-empty sets of inputs and three humans, one in the class, one function outside it and one human who varies (script, part 9); every set that is defined from the human's program is one of these sets.

The restriction "where that variable is determined by the input" is needed, and it is enough for what it is for. A description must denote a set of inputs. If the human varies, a variable of the human's computation can depend on the coins that the human draws while answering; "the variable is 0" is then a property of an input together with those coins, and R7 says nothing about it. If the variable is determined by the input, the set is fixed before the protocol starts, whatever the human does otherwise, and R7 applies.

One restriction is missing from the condition and present only in the gloss ("simple only given the human"). The guard of the researcher's notes is relative to "a program that does well on train" (the digest, Section 2.2 and F3; Paper 1 says "a program p that fits the training data"). The human's own program is such a program, and it is fixed before the coins. A program that is picked because it fits the data is not, and a guard on a variable of such a program is a property chosen with the data in view; the note's own example of the property "not yet asked" is of this kind (it is a variable of the table of the data). So the bound covers the guard when the program is the human's own, and the sentence should say so in its condition (E4).

Second point. `proofs/assumptions.md` says of this guard, in "What (a) does not say": "The researcher's guard F3 ('a choice of variable such that it never triggers in train') is a property chosen with the data in view, and (a) does not cover it." The note now says that the bound covers it. Both are true: (a) is for one set, and the corollary is uniform over its family, so that a member of the family that no question had, even one picked with the data in view, is not met by the deployed run on the event of the corollary. But the proof file does not say this, and a reader who compares the two finds a contradiction (E10).

**(c) What the data can show about the bound b.** Three sentences: Ab5 (iv), Ab6 (iii) and the first bet of Section 9; a fourth, shorter, in Section 0 ("the data cannot confirm that b is large enough").

*"They refute it only when no function of weight at least 2^(−b) fits them."* Right, and "only when" can be read as "exactly when". Under the hypotheses of Ab5 and Ab6 the human is a function of the class, and the humans that are compatible with a data list D are the members that fit D. The bound b ≥ K says that the human is a member of weight at least 2^(−b). It is compatible with D exactly if the set V of the batch rule is not empty. There is no other way in which the data can speak against the bound: for two members that both fit D, the data list D has the same probability whichever of the two is the human. For Ab5 this is immediate, since the law of the questions does not depend on the human. For a rehearsal the probability of a transcript is a product of factors that depend on the earlier data alone (the task and the coins, the mixture's answers, the index J) and of the indicator that the human gives the recorded answers; this is the argument in the proof of Theorem 2.1(b) of `proofs/assumptions.md`. The script confirms it by exact enumeration of a rehearsal of four rounds on a scaffold whose second question depends on the first answer: 43 pairs of a data list and two members that fit it, none with two different probabilities (part 5b). One observable looks like a second way and is a special case: for a deterministic human in the class the total prior weight ξ(D) of the members that fit is at least 2^(−K), so ξ(D) < 2^(−b) refutes the bound; but then no member of weight 2^(−b) fits.

*What fails when K > b and some function still fits.* The human is then not in V. Part (a) of Ab5 and of Ab6 fails: when the loop stops, no member of V differs from h at more than ε·m answered positions, and the human is not among them, so nothing bounds the number of wrong answers, and nothing marks them. With V = {h} nothing is refused and every position at which h differs from the human is wrong (script, part 5a: six wrong answers in a batch of eight with ε·m = 2, with probability 1). The check of part (c), "if the rule refuses nothing, at most ε·m errors", fails with it. The first claim of (b) does not fail in Ab5, because it is about pairs of members of weight 2^(−b). In Ab6 Theorem 5.5(b) of `proofs/one-mind.md` still bounds the unfaithful runs of every member of V on the rehearsed law, with (b + K) ln 2 in the place of 2b ln 2; what is lost is the guarantee for every batch, with certainty. In the small rehearsal of part 5b, with b = 3 and K = 4, the rehearsal shows the failure (V empty) with probability 0.10 after four rounds and 0.15 after eight; and the run that the rule delivers for ε = 1 is not the human's, while V is not empty, with probability 0.13 after two rounds and 0.05 after four.

*"The data cannot confirm the bound."* True in the class of all programs: infinitely many functions fit any finite data, and at most 2^b of them have a program of at most b bits, so there is always a candidate human that fits and has K > b. It is not true of every class for which Ab5 is stated: if the data refute every member of weight below 2^(−b), they confirm the bound (script, part 5c: two functions of weights 1/2 and 2^(−20), b = 1, one question). The sentence is at the level of exactness of the neighbouring sentence on whitelists ("an assumption which the data cannot confirm"), which the proof file states with its condition (the paragraph "The assumption cannot be checked from the data" after Corollary 5.5). I give an exact form for the one place where the statement is made in full (E5); the short forms in Section 0 and in Section 9 can stay.

**(d) Section 7.4, before the block on batches.** Checked against the table and Proposition 7.5. Row 3 (Thr_η with η < 2^(−K)): a rock below complexity log₂(1/η) − c ≥ K − c. Row 4 (the ratio set with α ≤ 2^(−K)): a rock below log₂(1/α) − c ≥ K − c. Row 5 (Nov_r with r > 2K + c): a rock below r − c, which is more. For these three the first half of the sentence is what is proved. Row 2 (enumeration): "sound if K ≤ k; it abstains wherever sep(x; A) ≤ k − K_D − c₁, so it is a rock below complexity k − K_D − c₁ − c₃", and the text after the table says "it is about k while the data are few, and it shrinks as the data make the human the best explanation. At K_D = K = k nothing is forced". So enumeration with a parameter that makes its soundness a theorem is not a rock below about K in general. In the class of programs of total functions, take a human whose shortest program has K bits, b = K, and data that refute every other function with a program of at most K bits: V then holds programs of the human only, and the frozen rule answers every input, asked or not, and is never wrong. Part 6 of the script has a finite instance. The sentence is therefore false for one of "the rules above" (E1). The second half ("with a moderate parameter their soundness is an assumption that the data cannot confirm, a bet") is what the last column of the table and Corollary 5.5 say, and "bet" is used as in Section 9. The same generalisation stands in Section 9.5, "Silent failures" ("With a parameter that makes their soundness a theorem they are *rocks* …"), in a sentence that this commit did not change.

**(e) The paragraph "Decomposition".** Each row is named right. A property that no asked input has and that a program of fewer than r − c bits decides gives every call x with the property sep(x; A) < r − c. Row 1 refuses every unasked input, and these calls are unasked. Row 3 refuses where sep < r − c: exactly the condition. Row 4 refuses where sep ≤ r − c, row 5 where sep < r: the condition is more than enough. Row 2 refuses where sep ≤ b − K_D − c, which follows if b − K_D ≥ r. So "a program of fewer than r − c bits decides" is a sufficient condition for each of rows 1, 3, 4 and 5, and the sharp one for row 3. The last sentence is Proposition 7.5(6): "at every x with sep(x; A) < ∞ its draw is wrong with probability at least 2^(−sep(x;A)−c₁)". It is proved for the Bayes mixture M_D of a class of functions with the patch property (P1), for instance the programs of total functions, frozen after any data D whose asked inputs are A, and for a deterministic human; the probability is over the mixture's draw at that one call. With sep < r − c this is more than 2^(−r−c). The sentence says what is proved. The proof file has the same statement as the last sentence of "Which are whitelists".

**(f) "What it does not say" after Ab2.** With α ≤ w(f) = 2^(−K), Theorem 5.3(a) gives abstention wherever sep(x; A) ≤ K − c₁, and 5.3(c) at every unasked x with K(x) ≤ K − c₁ − c₃, K(x) being the length of a shortest program that prints x. Both halves of the first sentence are these. Theorem 5.6(a) for the top set (N_𝒞 = 1/α) with α = 2^(−K) has the term L·(2K ln 2 + ln(1/δ))·2^K/n, and 5.6(b) with α = δ·w(P) is small only for n of the order of 4^K·L²·(K + ln S + ln(1/δ))/δ². The note states part (d) for the top set, so "which is for the top set" is right. CORRECT.

**(g) Test 6.** "Their soundness up to a rate ε is a theorem for a deterministic human and a known bound b on K": Theorem 7.6, item 1, and Theorem 7.11, item 1. "The hypothesis under which the soundness of the minimum rule is a theorem as well": with α = 2^(−b) ≤ w(f) the human is in the plausible set with certainty (Proposition 5.2(c)), and the rule is then never silently wrong (Theorem 5.1). Right. "What they change is the price" is not the whole of it. The minimum rule is then never silently wrong, at every single input and as inputs arrive; the batch rules are silently wrong at up to a rate ε, over a batch that is fixed in advance. The proof file says so in the place from which the comparison is taken: "The rules that are never silently wrong give a guarantee of another kind, for every single input, and their known prices are exponential" (Remark 7.8(ii), "What the price buys"), and Section 7.4 of the note has that sentence. Read alone, the sentence of test 6 says that the same guarantee is had at a lower price (E2). The limits that follow in the paragraph do name the rate and the batch.

**(h) Section 9.5, "Silent failures".** For Ab5 the sentence is the second claim of (b): n ≥ 7.4·(2b ln 2 + ln(1/δ))/ε questions and a batch of at least (b ln 2 + ln(1/δ))/ε independent draws from the law of the questions. For Ab6 the number of rounds, 30·L·(b ln 2 + ln(1/δ))/ε, is linear in b as well, but the batch does not consist of "draws from the law of the questions": the questions of a rehearsal are single calls of the mixture's runs, and the batch consists of tasks drawn from the rehearsed law D₀ with fresh coins. The sentence that this one replaced had the distinction ("under the law of its questions (Ab5), or under the rehearsed law of tasks (Ab6)"), and so has test 6 (E3).

**(i) "In short": "Both rules have a price that is linear in K, or in b".** The first rule is the threshold rule that answers its own rehearsal runs, Ab1(b): at most L·K/(n·log₂(1/η)) wrong answers per run in expectation and an abort probability of at most L·K ln 2/(n·η). For a fixed η the number of rounds for a given level of either is linear in K, with the factor 1/η for the aborts (Theorem 4.4 and the paragraph "Comparison with the mixture" after it). It is exponential only if η is taken below 2^(−K), which makes the rule never wrong; "In short" speaks of "fewer unmarked failures", not of none. The second rule is Ab6, with a price linear in L·b (Corollary 7.12). CORRECT.

**(j) Answer 8.** In Example 6.5a a run asks one question, with probability q the question at which the rule's tie decides, and a deployed run that asks it breaks the property that the human always keeps with probability (1 − (1 − q)^n)/(n·q) ≥ 1 − (n − 1)·q/2. For n = 10⁵ this is 0.63 at q = 1/n, 0.95 at q = 1/(10n) and 0.995 at q = 1/(100n) (script, part 8). So "can still be broken nearly every time the input comes" is right for inputs well below once in n rounds, and the word "can" carries that it is an example. The sentence is, nearly word for word, one that already stood in the last paragraph of Section 10. CORRECT.

**(k) Answer 7, second way.** "With the larger set": the ratio set contains the top set (Proposition 5.2(a)). "A property that no asked input has and that a program of fewer than about K bits decides" is sep(x; A) < about K written out; with a plausible set that reaches down to the human's weight this is Theorem 5.3(a). "With the smaller set, the bound proved … is small only after of the order of L·K·2^K questions": Theorem 5.6(a) for a deterministic human; for a human who varies the order is higher, so "only after" stays true. CORRECT.

**(l) Answer 10, the separation.** I1 (Theorem 7.4 of `proofs/assumptions.md`) asks that the human be γ-separated: for every member g′ of the class, the probability over z and ρ that the run answered by g′ differs from the run answered by the human is 0 or at least γ (Definition 7.2). "The runs of every other member differ from the human's with probability at least γ, or not at all" is this. CORRECT.

### The cut in Section 9.5 (the paragraph "Of the other fifteen objections")

The table of Section 8 of `proofs/assumptions.md` has twenty-two objections. By the first word of the class (script, part 7): fatal O1, O2, O3, O4, O5, O8, O18, which are the seven bullets of Section 9.5; answered O11, O14, O16, O21, O22, five; answerable O6, O7, O9, O10, O12, O13, O15, O19, eight; outside the theorems O17, O20, two. The counts five, eight and two are right.

The examples. "Hypotheses that model the experiment or act with intent (test 3 of Section 10)" is O11, class "answered as mathematics", with the qualification that test 3 has. "The comparison with one run carried out by the human (test 5)" is O22, "answered as arithmetic", and test 5 has its numbers. "The ways in which A1, A2 and A3 fail in practice (Section 3.7)" are O6, O9 and O10, all three answerable. "The claim as first worded … which the paragraph 'What survives' replaces" is O7, "answerable by rewording". The two outside the theorems are O17 and O20, as named. Each example stands in the group in which the note names it.

Section 3.7 treats the three: for A1, memory inside a piece of work (episodes), memory from one question to the next (a pool), and a human who knows that it is a rehearsal; for A2, the oracle inequality, Example 2.3 and what shows the failure; for A3, the seed, the generator, the prior that has seen the data, and the remedies by design.

### What the commit removed, and whether anything that remains needs it

From `shift-abstain.md`:

* The remark after the proof of Ab5 on the bound (⌈1/ε⌉·b ln 2 + ln(2/δ))/n (Theorem 7.6, item 3a). Nothing in the note refers to it now.
* The remark after the proof of Ab6 on the bound ⌈1/ε⌉·γ_Π (Theorem 7.11, item 3a). Item (iv) after Ab6 still uses it: "67 bits with the sharper count of Theorem 7.11, item 3a". The pointer is good: the first paragraph of Section 7 says that numbers without a file refer to `proofs/shift-abstain.md`, and item 3a of Theorem 7.11 is there, with the price in Corollary 7.12. But the note no longer says what the sharper count is, so the number 67 cannot be recomputed from the note (E8).
* Most of item (iii) after Ab5: that the questions of the rehearsal are independent draws from one law when the scaffold's questions do not depend on the answers; the first claim of (b) for that law; that the second claim needs independent draws, and its form for runs of exactly L calls. The new item points to Remark 7.10, which has all of it in parts (a) and (b). One remaining passage presupposes the removed text: question 8 of Section 13 lists as open "the condition under which Ab5 refuses nothing on a batch of whole runs of different lengths", and the note no longer says what the condition is for runs of equal length, nor that there is a difficulty (E9). Test 6 ("for Ab5 on a batch of whole runs it allows a wrong answer in a fraction ε·L of the runs") rests on item (i), which is unchanged.
* The sentence on decomposition in the paragraph "Rocks": moved to the paragraph "Decomposition", nothing lost.

From `intro.md` (answer 7, third way): the first claim of Ab6(b) with its bound 4L·(b ln 2 + ln(1/δ))/(ε·n), and the sentence on the check of Ab6(c). Both stand in Section 7.4; nothing in Section 0 uses them.

From `assumptions.md`:

* Test 6 and the bullet "Silent failures": the first claim of (b) in the bullet (it stands in test 6 and in Section 7.4); in test 6 the sentence that an input drawn independently of the batch seldom falls in the refused set while the inputs of the batch itself can be refused far more often (Section 7.4 has it in Ab5(b) and Ab6(b), and test 6 now says that a small batch may be refused entirely); and the sentence that for Ab6 the rate is a fraction of the runs of a batch without the factor L (Section 7.4 has it in Ab6(a)). Nothing is lost.
* The three paragraphs on the other fifteen objections. The following one-line statements are now in no place of the note: that a round drawn from the second half of the rehearsal keeps every bound up to the factor 2, and that in an example a late round saves a factor of order 1/δ (O12); that a guarantee is weaker by the factor 1/q on a set of runs of probability q, which the human system pays as well (O14); the slack of an additive guarantee (O16); and that what the human is told is part of the design (O13). No remaining statement needs any of them, and the paragraph sends the reader to Section 8 of the proof file, which has all of them. The limits of reuse (O21) are still in Section 4 (N2d), the mixture that is not a computation (O15) is in the paragraph "Compute" of Section 2, and the pointers to Section 9.5 from answer 10, from the second bet of Section 9 and from test 5 still lead to what they name.

Two records were made stale by the commit and not brought up to date. (1) `proofs/assumptions.md`, Section 8, O5, "After the second reading", and the record of test 6 in its Section 5 quote the note's sentences on the batch rules as they were, and say that the objection "now points" to test 6; it points to Section 7.4 now (E16). (2) The notes for the lead below the line at the end of `research/sections/shift-abstain.md` (items 1 and 5 of the first list and item 1 of the second) still name the two remarks on item 3a and the form of the second claim of (b) for a batch of runs as parts of the block. These notes are not text of the note; I mention them and propose no text.

## Numbers recomputed

| number in the changed text | formula | where the formula comes from | value |
|---|---|---|---|
| "programs of at most 9 bits" for n = 10⁵, L = 10, δ = 0.1 (Section 0, answer 2; README, answer 2) | the largest whole b with 2^b·L/n ≤ δ | `proofs/rehearsal-core.md`, "In bits" after Proposition 5.6; `proofs/assumptions.md`, Corollary 3.2′ (Kraft: at most 2^b programs of at most b bits in a prefix-free language) | log₂(δn/L) = 9.966, so 9; 2⁹·L/n = 0.0512 and 2¹⁰·L/n = 0.1024 |
| "at most 9 bits at probability 0.9" (test 1) | 1 − 2^k·L/n | the same | 0.9488 for 9 bits, 0.8976 for 10 bits |
| "no choice of δ reaches beyond 13 bits"; "at no probability more than 13 bits" | the largest whole b with 2^b·L/n < 1 | the same | log₂(n/L) = 13.29; 2¹³·L/n = 0.8192, 2¹⁴·L/n = 1.6384 |
| "a bound b of 31 bits" (Ab6, (iv)), n = 10⁵, L = 10, ε = ε′ = 0.1, δ = 0.05 | the largest whole b with 4L·(b ln 2 + ln(1/δ))/(ε·ε′) ≤ n | Corollary 7.12 | b ≤ 31.745; the price is 97,933 rounds for 31 bits and 100,706 for 32 |
| "67 bits with the sharper count" | the largest whole b with 2L·⌈1/ε⌉·(b ln 2 + ln(1/δ))/ε′ ≤ n | Corollary 7.12 with item 3a of Theorem 7.11 | b ≤ 67.813; 98,873 rounds for 67 bits and 100,259 for 68 |
| "about 1440 bits in R1 at a failure probability of 0.1" | K = 0.1·n/(L·ln 2) | R1 and R2 for a deterministic human: the run is unfaithful with probability at most L·K ln 2/n (`proofs/rehearsal-core.md`, Theorem 5.1(c) and Proposition 5.2(a)) | 1442.7 |
| "about a thousand bits, which is what a working life of one-hour answers pays for" | K = n·θ·δ/ln 2 with θ = δ = 0.1 | R3; the table of Section 9.1 | 1442.7 |
| "n ≥ 30·L·(b ln 2 + ln(1/δ))/ε" (Section 0, answer 7; README, answer 7) | ε ≥ 2e²·γ_Π with γ_Π = 2L·(b ln 2 + ln(1/δ))/n, that is n ≥ 4e²·L·(b ln 2 + ln(1/δ))/ε | Theorem 7.11, items 3 and 4 | 4e² = 29.556 ≤ 30 |
| "a batch of at least (b ln 2 + ln(1/δ))/ε" | 2^b·e^(−ε·m) ≤ δ | Theorem 7.11, item 4, with δ′ = δ | an identity |
| "with probability at least 1 − 3δ" | (1 − 2δ)·(1 − δ) = 1 − 3δ + 2δ² | item 3 (an event of the rehearsal of probability at least 1 − 2δ) and item 4 (probability more than 1 − δ over the batch, given the rehearsal on that event; the batch is independent of the rehearsal) | at least 1 − 3δ |
| "about thirty times the price of R1 for a failure probability ε", with b = K | 30·L·(K ln 2 + ln(1/δ))/ε divided by L·K ln 2/ε, which is 30·(1 + ln(1/δ)/(K ln 2)) | R1 | 30.1 for K = 1000 and δ = 0.05; 31.3 for K = 100; 34.2 for K = 31 |
| "of the order of L·K·2^K" (Section 0, answer 7; after Ab2), unchanged numbers in changed sentences | the third term of Ab2(d) with α = 2^(−K): L·(2K ln 2 + ln(1/δ))·2^K/n | Theorem 5.6(a) with N_𝒞 = 1/α | 0.1 at n = 1.7·10⁶ for K = 10, L = 10 and δ = 0.05, where L·K·2^K = 1.0·10⁵ |

Beyond the arithmetic the script checks three steps of the argument behind the factor 30, on grids: that n = 30·L·(b ln 2 + ln(1/δ))/ε gives 2e²·γ_Π ≤ ε (ratio 0.985); that the divergence kl(ε ‖ p) between coins of bias ε and p is at least ε whenever p ≤ ε/e² (least ratio 1.14); and that the exact binomial tail Pr[Bin(m, p) > ε·m] is at most e^(−ε·m) for such p (largest ratio 0.11 in 60 cases). I derived item 4 of Theorem 7.11 again by hand from these and from the count of fewer than 2^b members.

The output of the script, as saved in `verification/code/final-edits_check.out`:

```

====================================================================================================
1. Coverage in bits.  Formula: failure probability <= 2^b L/n for a prefix-free language
   (proofs/rehearsal-core.md, 'In bits' after Proposition 5.6; proofs/assumptions.md, Corollary 3.2')
====================================================================================================
n = 100000, L = 10
log2(delta n/L) for delta = 0.1 : 9.9658   -> programs of at most 9 bits
log2(n/L)                      : 13.2877   -> no delta < 1 reaches beyond 13 bits
 b | 2^b L/n (prefix-free) | 1 - 2^b L/n | (2^(b+1)-1) L/n (all binary strings as programs)
 8 |                0.0256 |      0.9744 | 0.0511
 9 |                0.0512 |      0.9488 | 0.1023
10 |                0.1024 |      0.8976 | 0.2047
11 |                0.2048 |      0.7952 | 0.4095
12 |                0.4096 |      0.5904 | 0.8191
13 |                0.8192 |      0.1808 | 1.6383
14 |                1.6384 |     -0.6384 | 3.2767
largest b with 2^b L/n <= 0.1: 9;  largest b with 2^b L/n < 1: 13
if all binary strings count as programs, the largest b with (2^(b+1)-1) L/n <= 0.1 is 8 (for b = 9 the bound is 0.1023 > 0.1)

====================================================================================================
2. A working life of answers (n = 10^5), L = 10, eps = eps' = 0.1, delta = 0.05.
   Formulas: n >= 4 L (b ln 2 + ln(1/delta))/(eps eps')            (proofs/shift-abstain.md, Corollary 7.12);
             n >= 2 L ceil(1/eps) (b ln 2 + ln(1/delta))/eps'      (Corollary 7.12 with item 3a of Theorem 7.11);
             L K ln 2/n <= 0.1                                      (R1; proofs/rehearsal-core.md, Proposition 5.2(a))
====================================================================================================
ceil(1/eps) = 10
price of Corollary 7.12:      b <= 31.745  -> 31 bits;  n(31) = 97933 <= 10^5 < n(32) = 100706
with item 3a of Theorem 7.11: b <= 67.813  -> 67 bits;  n(67) = 98873 <= 10^5 < n(68) = 100259
R1 at failure probability 0.1: K = 0.1 n/(L ln 2) = 1442.7   ('about 1440 bits')
Section 9.1, first row (R3, theta = delta = 0.1): K = n theta delta/ln 2 = 1442.7
for comparison, R6(b) at 0.1 with delta = 0.05: K = 717.0

====================================================================================================
3. 'After n >= 30 L (b ln 2 + ln(1/delta))/eps rounds the rule refuses nothing, with probability
   at least 1 - 3 delta, on a batch of at least (b ln 2 + ln(1/delta))/eps independent tasks'.
   Source: proofs/shift-abstain.md, Theorem 7.11, items 3 and 4:
   gamma_Pi = 2 L (b ln 2 + ln(1/delta))/n;  event of probability >= 1 - 2 delta;  item 4 needs
   eps >= 2 e^2 gamma_Pi and eps m >= b ln 2 + ln(1/delta'), and gives probability > 1 - delta'.
====================================================================================================
e^2 = 7.3891 (note: 7.4);  2 e^2 = 14.7781 (note: 14.8);  4 e^2 = 29.5562 (Section 0: 30)
(i)   with n = 30 L (b ln 2 + ln(1/delta))/eps:  2 e^2 gamma_Pi/eps = 0.9852 <= 1 on the whole grid
(ii)  min of kl(eps || p)/eps over eps in (0,1) and p <= eps/e^2 (grid): 1.1372 >= 1
(iii) largest ratio Pr[Bin(m, p) > eps m] / exp(-eps m) with p <= eps/e^2 (60 cases): 0.1086 <= 1
(iv)  2^b exp(-eps m) <= delta  if  eps m >= b ln 2 + ln(1/delta)   (identity);
      (1 - 2 delta)(1 - delta) - (1 - 3 delta) = 2 delta^2 >= 0, so the two events together have
      probability at least 1 - 3 delta (the batch must be independent of the rehearsal).
(v)   price over the price L K ln 2/eps of R1 at failure probability eps, with b = K:
      30 (1 + ln(1/delta)/(K ln 2));  with 4 e^2 in the place of 30 in brackets
      K =         31, delta = 0.05:  34.18  [ 33.68]
      K =         31, delta = 0.01:  36.43  [ 35.89]
      K =        100, delta = 0.05:  31.30  [ 30.83]
      K =        100, delta = 0.01:  31.99  [ 31.52]
      K =       1000, delta = 0.05:  30.13  [ 29.68]
      K =       1000, delta = 0.01:  30.20  [ 29.75]
      K = 1000000000, delta = 0.05:  30.00  [ 29.56]
      K = 1000000000, delta = 0.01:  30.00  [ 29.56]
      example b = 31, L = 10, eps = 0.1, delta = 0.05: n >= 73450 rounds, batch of at least 245 tasks
      with n = 10^5, L = 10, eps = 0.1, delta = 0.05 the condition with 30 holds for b <= 43.77

====================================================================================================
4. Ab2(d) for a deterministic human with alpha = 2^(-K) (a top set that is certain to contain f).
   Third term of the bound: L (K ln 2 + ln(1/(alpha delta)))/(alpha n) = L (2 K ln 2 + ln(1/delta)) 2^K/n
   (proofs/shift-abstain.md, Theorem 5.6(a) with N_C = 1/alpha, and Remark 7.8(ii))
====================================================================================================
K = 10: this term is 0.1 at n = 1.73e+06;   L K 2^K = 1.02e+05
K = 20: this term is 0.1 at n = 3.22e+09;   L K 2^K = 2.1e+08
K = 30: this term is 0.1 at n = 4.79e+12;   L K 2^K = 3.22e+11

====================================================================================================
5. What the data can show about the bound b (K = log2(1/w(human)), H_b = members of weight >= 2^(-b),
   V = members of H_b that fit the answers).
====================================================================================================
5a. Ab5, questions drawn independently from one law.
   class: h (weight 1/2), g (1/4), f (1/64, the human, K = 6);  b = 2;  H_b = ['h', 'g']
   after 4 questions from mu, under the human f (K = 6 > b = 2):
   Pr[no member of H_b fits, so that the data refute b >= K] = 0 = 0.0000
   Pr = 0.8025: V = ['h']; on the batch (3,4,5,3,4,5,0,1) with eps = 1/4 the rule refuses 0 positions and gives 6 wrong answers (allowed by (a) if f were in V: 2)
   Pr = 0.1975: V = ['h', 'g']; on the batch (3,4,5,3,4,5,0,1) with eps = 1/4 the rule refuses 0 positions and gives 6 wrong answers (allowed by (a) if f were in V: 2)
   The law of the questions does not depend on the human, and f and every member of V give the recorded
   answers; so each such data set has the same probability under f as under a member of V.

5b. A rehearsal (Protocol R with the mixture as driver), exact law of the data under each human.
   class of 5 functions, scaffold of L = 2 calls whose second input depends on the first answer, n = 4 rounds.
   data lists that two members both fit, over all 10 pairs of members: 43;  with different probability under the two as the human: 0
   b = 3: H_b = ['g1', 'g2', 'g3'] (weights 1/2, 1/4, 1/8);  the human f has weight 1/16, K = 4 > b.
   n = 1: Pr[V empty: the rehearsal shows that b < K] = 0.0000;  Pr[V not empty and the run delivered for eps = 1 is not the human's] = 0.0938;  the same for eps < 1 (a batch of one task) = 0.0000
   n = 2: Pr[V empty: the rehearsal shows that b < K] = 0.0000;  Pr[V not empty and the run delivered for eps = 1 is not the human's] = 0.1307;  the same for eps < 1 (a batch of one task) = 0.1173
   n = 4: Pr[V empty: the rehearsal shows that b < K] = 0.1013;  Pr[V not empty and the run delivered for eps = 1 is not the human's] = 0.0507;  the same for eps < 1 (a batch of one task) = 0.0504
   n = 6: Pr[V empty: the rehearsal shows that b < K] = 0.1405;  Pr[V not empty and the run delivered for eps = 1 is not the human's] = 0.0151;  the same for eps < 1 (a batch of one task) = 0.0151
   n = 8: Pr[V empty: the rehearsal shows that b < K] = 0.1520;  Pr[V not empty and the run delivered for eps = 1 is not the human's] = 0.0042;  the same for eps < 1 (a batch of one task) = 0.0042
   So with b < K the rule goes wrong without a sign for as long as some member of H_b fits, and every such
   data list is exactly as probable as under a human in V: no test of the data can tell the two apart.

5c. The data can confirm the bound in a class in which they refute every light member.
   class: f (weight 1/2) and g (weight 2^-20), which differ at the second of two inputs; b = 1.
   a question at the second input answered 0: the members that fit are ['f']; those of weight below 2^-b: []
   a question at the second input answered 1: the members that fit are ['g']; those of weight below 2^-b: ['g']
   After the answer 0 every member that fits has weight at least 2^-b, so the data confirm b >= K (given that
   the human is in the class); after the answer 1 no member of weight at least 2^-b fits, and they refute it.
   In the class of all programs the first case never occurs: infinitely many functions fit any finite data,
   and at most 2^b of them have a program of at most b bits.

====================================================================================================
6. Enumeration with a bound b >= K need not be a rock (proofs/shift-abstain.md, Proposition 7.5(2):
   it refuses every x with sep(x; A) <= b - K_D - c; 'At K_D = K = k nothing is forced').
====================================================================================================
   class: the zero function (the human) and the indicator of the input 0, weights 1/2 each; b = 1 >= K = 1.
   after the question at the input 0: V has 1 member; frozen enumeration answers the unasked inputs [1, 2, 3, 4, 5, 6, 7], all of them, and is never wrong.
   So 'sound by theorem' does not make enumeration a rock below a complexity of about K: its radius is
   b - K_D - c, which is about b while the data are few and falls to b - K as the data single out the human.

====================================================================================================
7. The classes of the twenty-two objections (proofs/assumptions.md, Section 8, the table)
====================================================================================================
   fatal     :  7  O1, O2, O3, O4, O5, O8, O18
   answered  :  5  O11, O14, O16, O21, O22
   answerable:  8  O6, O7, O9, O10, O12, O13, O15, O19
   outside   :  2  O17, O20
   named in the note as answered: O11 (hypotheses that model the experiment), O22 (break-even);
   as answerable: O6 (A1), O9 (A2), O10 (A3), O7 ('exactly as far as any protocol can');
   as outside the theorems: O17, O20.
   all eight are in the group in which the note names them.

====================================================================================================
8. The certificate V1(a) for a pool.  It is issued with probability (1 - r)^m, and for the exact imitator
   r = (1/L) E sum over the calls of (1 - sum_y P(y|x)^2)   (proofs/assumptions.md, Proposition 2.5(d)).
====================================================================================================
   Pool of two members who each answer as a function and who disagree at a fraction q of the calls:
   1 - sum_y P(y|x)^2 = 1/2 at such a call, so r = q/2 for runs of exactly L calls.
   q = 0.001: the exact imitator of the pool passes m = 300 rounds with probability 0.861
   q = 0.01: the exact imitator of the pool passes m = 300 rounds with probability 0.222
   q = 0.05: the exact imitator of the pool passes m = 300 rounds with probability 0.000503
   q = 0.1: the exact imitator of the pool passes m = 300 rounds with probability 2.08e-07

   Section 0, answer 8: 'at a kind of input that runs meet less often than about once in n rounds a listed
   property that the human always keeps can still be broken nearly every time the input comes'.
   Formula: (1 - (1 - q)^n)/(n q) >= 1 - (n - 1) q/2   (proofs/property-online.md, Example 6.5a), n = 10^5:
   q = 1/n: 0.6321   (lower bound 1 - (n - 1) q/2 = 0.5000)
   q = 0.5/n: 0.7869   (lower bound 1 - (n - 1) q/2 = 0.7500)
   q = 0.1/n: 0.9516   (lower bound 1 - (n - 1) q/2 = 0.9500)
   q = 0.01/n: 0.9950   (lower bound 1 - (n - 1) q/2 = 0.9950)

====================================================================================================
9. R7 (proofs/rehearsal-core.md, Proposition 5.6; proofs/assumptions.md, Theorem 3.2(a), Corollary 3.2'):
   exact probability that the deployed run meets a set Q of inputs although no question of rounds
   1, ..., T - 1 lay in Q, for every nonempty Q, with three humans.  Class and scaffold of part 5b.
====================================================================================================
   n = 6 rounds, L = 2: the bound L/n is 0.3333 for one set and 1.0000 for the three singletons together
   human: f, a member of the class
      largest probability over the 7 sets: 0.3281 (Q = ['a']);  for some singleton: 0.5064
   human: the function (0, 1, 1), not in the class
      largest probability over the 7 sets: 0.3281 (Q = ['a']);  for some singleton: 0.5050
   human: a human who varies, not in the class
      largest probability over the 7 sets: 0.3281 (Q = ['a']);  for some singleton: 0.5944
   The bound holds for every set and each of the three humans, as the proposition says (it assumes nothing about
   the human or the class).  Every set of inputs that is defined from the human's own program is one of these sets.

====================================================================================================
10. The sentences quoted for replacement in verification/final-edits-check.md: occurrences in the named file
====================================================================================================
   1  research/sections/shift-abstain.md: With a parameter that makes their soundness a theorem they are rocks b…
   1  research/sections/assumptions.md: Their soundness up to a rate ε is a theorem for a deterministic human …
   1  research/sections/assumptions.md: Given a batch that is fixed in advance, such a rule answers a part of …
   1  research/sections/shift-abstain.md: In the units of Section 9.1: with L = 10, ε = ε′ = 0.1 and δ = 0.05, t…
   1  research/sections/open.md: and the condition under which Ab5 refuses nothing on a batch of whole …
   1  research/sections/assumptions.md: The language may be any that is fixed before the protocol's coins are …
   1  proofs/assumptions.md: So the guard test is passed simultaneously, with probability 1 − η, fo…
   1  README.md: That is not far: for n = 10⁵, L = 10 and δ = 0.1 it covers, all at onc…
   1  README.md: and after n ≥ 30·L·(b ln 2 + ln(1/δ))/ε rounds of rehearsal a batch of…
   1  research/sections/shift-abstain.md: The data cannot confirm the bound, and they refute it only when no fun…
   1  research/sections/intro.md: For a human who varies the second is not proved, and for new inputs as…
   1  research/sections/intro.md: With a smaller plausible set the rule is a *whitelist*: it refuses wha…
   1  research/sections/assumptions.md: So the statements that are made for a deterministic human do not apply…
   1  proofs/assumptions.md: A pool varies unless its members all answer alike, so it is a sampler …
   1  proofs/assumptions.md: Before, each of the two passages stated Ab5 in full; the second reader…
   1  research/sections/property-batch.md: For all programs this proves the claim of the researcher's notes that …
   every quoted sentence occurs exactly once: True

All assertions passed.
```

The script, as saved in `verification/code/final-edits_check.py`:

```python
"""Checks behind verification/final-edits-check.md (accuracy of the sentences that commit 4ba0bf99 added or changed).

Usage, from the project folder:  python3 verification/code/final-edits_check.py
It reads files of the project and writes nothing.  Standard library only; it runs in a few seconds.

Parts:
  1. Coverage in bits (Section 0, answer 2; README, answer 2; Section 10, test 1).
  2. What a working life of answers pays for (Section 7.4, "What it does not say" (iv) after Ab6).
  3. "After n >= 30 L (b ln 2 + ln(1/delta))/eps rounds ... nothing is refused, with probability at least
     1 - 3 delta" and "about thirty times the price of R1" (Section 0, answer 7; README, answer 7).
  4. The bound of Ab2(d) with a plausible set that is certain to contain the human.
  5. What the data can show about the bound b: exact enumerations for Ab5 and for a rehearsal (Ab6).
  6. Enumeration with a bound b >= K that is not a rock (the sentence before the block on batches).
  7. The classes of the twenty-two objections (proofs/assumptions.md, Section 8).
  8. The certificate V1(a) for a pool; the example behind the last sentence of Section 0, answer 8.
  9. R7 for every set of inputs, with a human in the class, outside it, and one who varies (exact).
 10. Every sentence that the report quotes for replacement occurs exactly once in the named file.
"""
import itertools
import math
import pathlib
import re
from fractions import Fraction as Fr

ROOT = pathlib.Path(__file__).resolve().parents[2] if "__file__" in globals() else pathlib.Path(".")
if not (ROOT / "research" / "sections").exists():          # run from a scratch copy: use the project path
    ROOT = pathlib.Path("/home/user/AI-works/principled-imitation")
LN2 = math.log(2)


def head(s):
    print()
    print("=" * 100)
    print(s)
    print("=" * 100)


# ----------------------------------------------------------------------------------------------------
head("1. Coverage in bits.  Formula: failure probability <= 2^b L/n for a prefix-free language\n"
     "   (proofs/rehearsal-core.md, 'In bits' after Proposition 5.6; proofs/assumptions.md, Corollary 3.2')")
n, L = 10**5, 10
print(f"n = {n}, L = {L}")
print(f"log2(delta n/L) for delta = 0.1 : {math.log2(0.1 * n / L):.4f}   -> programs of at most "
      f"{math.floor(math.log2(0.1 * n / L))} bits")
print(f"log2(n/L)                      : {math.log2(n / L):.4f}   -> no delta < 1 reaches beyond "
      f"{math.floor(math.log2(n / L))} bits")
print(" b | 2^b L/n (prefix-free) | 1 - 2^b L/n | (2^(b+1)-1) L/n (all binary strings as programs)")
for b in range(8, 15):
    pf = Fr(2**b * L, n)
    al = Fr((2**(b + 1) - 1) * L, n)
    print(f"{b:2d} | {float(pf):21.4f} | {float(1 - pf):11.4f} | {float(al):.4f}")
bmax_01 = max(b for b in range(40) if Fr(2**b * L, n) <= Fr(1, 10))
bmax_1 = max(b for b in range(40) if Fr(2**b * L, n) < 1)
print(f"largest b with 2^b L/n <= 0.1: {bmax_01};  largest b with 2^b L/n < 1: {bmax_1}")
bmax_all = max(b for b in range(40) if Fr((2**(b + 1) - 1) * L, n) <= Fr(1, 10))
print(f"if all binary strings count as programs, the largest b with (2^(b+1)-1) L/n <= 0.1 is {bmax_all}"
      f" (for b = 9 the bound is {float(Fr((2**10 - 1) * L, n)):.4f} > 0.1)")
assert bmax_01 == 9 and bmax_1 == 13 and bmax_all == 8

# ----------------------------------------------------------------------------------------------------
head("2. A working life of answers (n = 10^5), L = 10, eps = eps' = 0.1, delta = 0.05.\n"
     "   Formulas: n >= 4 L (b ln 2 + ln(1/delta))/(eps eps')            (proofs/shift-abstain.md, Corollary 7.12);\n"
     "             n >= 2 L ceil(1/eps) (b ln 2 + ln(1/delta))/eps'      (Corollary 7.12 with item 3a of Theorem 7.11);\n"
     "             L K ln 2/n <= 0.1                                      (R1; proofs/rehearsal-core.md, Proposition 5.2(a))")
n, L, delta = 10**5, 10, 0.05
eps = Fr(1, 10)
epsp = Fr(1, 10)
ceil_inv = math.ceil(1 / eps)                      # exact: eps is a fraction
price = lambda b: 4 * L * (b * LN2 + math.log(1 / delta)) / float(eps * epsp)
price3a = lambda b: 2 * L * ceil_inv * (b * LN2 + math.log(1 / delta)) / float(epsp)
b_real = (n * float(eps * epsp) / (4 * L) - math.log(1 / delta)) / LN2
b3a_real = (n * float(epsp) / (2 * L * ceil_inv) - math.log(1 / delta)) / LN2
print(f"ceil(1/eps) = {ceil_inv}")
print(f"price of Corollary 7.12:      b <= {b_real:.3f}  -> {math.floor(b_real)} bits;  "
      f"n(31) = {price(31):.0f} <= 10^5 < n(32) = {price(32):.0f}")
print(f"with item 3a of Theorem 7.11: b <= {b3a_real:.3f}  -> {math.floor(b3a_real)} bits;  "
      f"n(67) = {price3a(67):.0f} <= 10^5 < n(68) = {price3a(68):.0f}")
K_R1 = 0.1 * n / (L * LN2)
print(f"R1 at failure probability 0.1: K = 0.1 n/(L ln 2) = {K_R1:.1f}   ('about 1440 bits')")
print(f"Section 9.1, first row (R3, theta = delta = 0.1): K = n theta delta/ln 2 = {n * 0.01 / LN2:.1f}")
K_R6b = (0.1 * n / (2 * L) - math.log(1 / delta)) / LN2
print(f"for comparison, R6(b) at 0.1 with delta = 0.05: K = {K_R6b:.1f}")
assert math.floor(b_real) == 31 and math.floor(b3a_real) == 67 and price(31) <= n < price(32)
assert price3a(67) <= n < price3a(68) and abs(K_R1 - 1442.7) < 0.05

# ----------------------------------------------------------------------------------------------------
head("3. 'After n >= 30 L (b ln 2 + ln(1/delta))/eps rounds the rule refuses nothing, with probability\n"
     "   at least 1 - 3 delta, on a batch of at least (b ln 2 + ln(1/delta))/eps independent tasks'.\n"
     "   Source: proofs/shift-abstain.md, Theorem 7.11, items 3 and 4:\n"
     "   gamma_Pi = 2 L (b ln 2 + ln(1/delta))/n;  event of probability >= 1 - 2 delta;  item 4 needs\n"
     "   eps >= 2 e^2 gamma_Pi and eps m >= b ln 2 + ln(1/delta'), and gives probability > 1 - delta'.")
e2 = math.e**2
print(f"e^2 = {e2:.4f} (note: 7.4);  2 e^2 = {2 * e2:.4f} (note: 14.8);  4 e^2 = {4 * e2:.4f} (Section 0: 30)")
assert e2 <= 7.4 and 2 * e2 <= 14.8 and 4 * e2 <= 30
# (i) n >= 30 L (...)/eps implies eps >= 2 e^2 gamma_Pi
worst = 0.0
for b in (1, 5, 31, 100, 1000):
    for L_ in (1, 2, 10, 100):
        for d in (0.3, 0.1, 0.05, 0.001):
            for e in (1.0, 0.5, 0.1, 0.01):
                n_ = 30 * L_ * (b * LN2 + math.log(1 / d)) / e
                gam = 2 * L_ * (b * LN2 + math.log(1 / d)) / n_
                worst = max(worst, 2 * e2 * gam / e)
print(f"(i)   with n = 30 L (b ln 2 + ln(1/delta))/eps:  2 e^2 gamma_Pi/eps = {worst:.4f} <= 1 on the whole grid")
assert worst <= 1
# (ii) the Chernoff step: kl(eps || p) >= eps when p <= eps/e^2, and the exact binomial tail
def kl(a, p):
    if a >= 1:
        return math.log(1 / p)
    return a * math.log(a / p) + (1 - a) * math.log((1 - a) / (1 - p))
mn = min(kl(e, e / e2 * s) / e for e in [k / 200 for k in range(1, 200)] for s in (1.0, 0.9, 0.5, 0.1, 0.01))
print(f"(ii)  min of kl(eps || p)/eps over eps in (0,1) and p <= eps/e^2 (grid): {mn:.4f} >= 1")
assert mn >= 1
def binom_tail_gt(m, p, t):
    """Pr[Bin(m, p) > t], exact summation in floating point."""
    k0 = math.floor(t) + 1
    tot = 0.0
    for k in range(k0, m + 1):
        tot += math.exp(math.lgamma(m + 1) - math.lgamma(k + 1) - math.lgamma(m - k + 1)
                        + k * math.log(p) + (m - k) * math.log1p(-p))
    return tot
worst_ratio = 0.0
for m in (5, 20, 50, 200, 1000):
    for e in (0.05, 0.1, 0.3, 0.7):
        for s in (1.0, 0.5, 0.1):
            p = e / e2 * s
            worst_ratio = max(worst_ratio, binom_tail_gt(m, p, e * m) / math.exp(-e * m))
print(f"(iii) largest ratio Pr[Bin(m, p) > eps m] / exp(-eps m) with p <= eps/e^2 (60 cases): {worst_ratio:.4f} <= 1")
assert worst_ratio <= 1
# (iv) the union bound and the two events
print("(iv)  2^b exp(-eps m) <= delta  if  eps m >= b ln 2 + ln(1/delta)   (identity);")
print("      (1 - 2 delta)(1 - delta) - (1 - 3 delta) = 2 delta^2 >= 0, so the two events together have")
print("      probability at least 1 - 3 delta (the batch must be independent of the rehearsal).")
for d in (0.3, 0.1, 0.05, 0.01):
    assert (1 - 2 * d) * (1 - d) >= 1 - 3 * d
# (v) the ratio to the price of R1
print("(v)   price over the price L K ln 2/eps of R1 at failure probability eps, with b = K:")
print("      30 (1 + ln(1/delta)/(K ln 2));  with 4 e^2 in the place of 30 in brackets")
for K in (31, 100, 1000, 10**9):
    for d in (0.05, 0.01):
        r = 30 * (1 + math.log(1 / d) / (K * LN2))
        print(f"      K = {K:>10}, delta = {d}: {r:6.2f}  [{r * 4 * e2 / 30:6.2f}]")
b, L, d, e = 31, 10, 0.05, 0.1
print(f"      example b = 31, L = 10, eps = 0.1, delta = 0.05: n >= {30 * L * (b * LN2 + math.log(1 / d)) / e:.0f} rounds, "
      f"batch of at least {(b * LN2 + math.log(1 / d)) / e:.0f} tasks")
bb = (10**5 * 0.1 / (30 * 10) - math.log(1 / 0.05)) / LN2
print(f"      with n = 10^5, L = 10, eps = 0.1, delta = 0.05 the condition with 30 holds for b <= {bb:.2f}")

# ----------------------------------------------------------------------------------------------------
head("4. Ab2(d) for a deterministic human with alpha = 2^(-K) (a top set that is certain to contain f).\n"
     "   Third term of the bound: L (K ln 2 + ln(1/(alpha delta)))/(alpha n) = L (2 K ln 2 + ln(1/delta)) 2^K/n\n"
     "   (proofs/shift-abstain.md, Theorem 5.6(a) with N_C = 1/alpha, and Remark 7.8(ii))")
for K in (10, 20, 30):
    Lx, dx = 10, 0.05
    n_need = Lx * (2 * K * LN2 + math.log(1 / dx)) * 2**K / 0.1
    print(f"K = {K}: this term is 0.1 at n = {n_need:.3g};   L K 2^K = {Lx * K * 2**K:.3g}")

# ----------------------------------------------------------------------------------------------------
head("5. What the data can show about the bound b (K = log2(1/w(human)), H_b = members of weight >= 2^(-b),\n"
     "   V = members of H_b that fit the answers).")

def bat(V, batch, eps, value):
    """The loop of Bat_eps / RBat_eps.  V: list of members, the first is h.  value(c, z) is the answer (or run)."""
    m = len(batch)
    h = V[0]
    S = set(range(m))
    while True:
        took = None
        for c in V:
            diff = [j for j in S if value(c, batch[j]) != value(h, batch[j])]
            if len(diff) > eps * m:
                took = diff
                break
        if took is None:
            return S
        S -= set(took)

print("5a. Ab5, questions drawn independently from one law.")
X = list(range(6))
members = {                      # name: (weight, function as a tuple over X)
    "h": (Fr(1, 2), (0, 0, 0, 0, 0, 0)),
    "g": (Fr(1, 4), (0, 0, 1, 0, 0, 0)),
    "f": (Fr(1, 64), (0, 0, 0, 1, 1, 1)),        # the human: K = 6
}
mu = {0: Fr(1, 3), 1: Fr(1, 3), 2: Fr(1, 3)}       # the law of the questions gives no mass to 3, 4, 5
b = 2
Hb = [k for k, (w, _) in members.items() if w >= Fr(1, 2**b)]
f = members["f"][1]
print(f"   class: h (weight 1/2), g (1/4), f (1/64, the human, K = 6);  b = {b};  H_b = {Hb}")
nq = 4
tot_empty = Fr(0)
outcomes = {}
for qs in itertools.product(mu, repeat=nq):
    pr = Fr(1)
    for x in qs:
        pr *= mu[x]
    V = [k for k in Hb if all(members[k][1][x] == f[x] for x in qs)]
    if not V:
        tot_empty += pr
        continue
    batch = [3, 4, 5, 3, 4, 5, 0, 1]
    S = bat(V, batch, Fr(1, 4), lambda c, z: members[c][1][z])
    wrong = sum(1 for j in S if members[V[0]][1][batch[j]] != f[batch[j]])
    key = (tuple(V), len(batch) - len(S), wrong)
    outcomes[key] = outcomes.get(key, Fr(0)) + pr
print(f"   after {nq} questions from mu, under the human f (K = 6 > b = 2):")
print(f"   Pr[no member of H_b fits, so that the data refute b >= K] = {tot_empty} = {float(tot_empty):.4f}")
for (V, refused, wrong), pr in sorted(outcomes.items(), key=lambda kv: -kv[1]):
    print(f"   Pr = {float(pr):.4f}: V = {list(V)}; on the batch (3,4,5,3,4,5,0,1) with eps = 1/4 the rule refuses "
          f"{refused} positions and gives {wrong} wrong answers (allowed by (a) if f were in V: 2)")
print("   The law of the questions does not depend on the human, and f and every member of V give the recorded")
print("   answers; so each such data set has the same probability under f as under a member of V.")

print()
print("5b. A rehearsal (Protocol R with the mixture as driver), exact law of the data under each human.")
INP = ("a", "b", "c")
cls = {                          # functions on the inputs a, b, c
    "f":  (Fr(1, 16), {"a": 0, "b": 0, "c": 0}),
    "g1": (Fr(1, 2),  {"a": 0, "b": 0, "c": 1}),
    "g2": (Fr(1, 4),  {"a": 0, "b": 1, "c": 0}),
    "g3": (Fr(1, 8),  {"a": 1, "b": 0, "c": 0}),
    "g4": (Fr(1, 16), {"a": 1, "b": 1, "c": 1}),
}
Lsc = 2                          # the scaffold: call 1 at a; call 2 at b if the first answer is 0, at c otherwise


def fits(name, data):
    return all(cls[name][1][x] == y for x, y in data)


def mix_prob(data, x, y):
    tot = sum(w for k, (w, _) in cls.items() if fits(k, data))
    return sum(w for k, (w, g) in cls.items() if fits(k, data) and g[x] == y) / tot


def run_of(name):
    g = cls[name][1]
    y1 = g["a"]
    x2 = "b" if y1 == 0 else "c"
    return ("a", y1, x2, g[x2])


def rehearse(human, n):
    """Exact law of the list of recorded pairs after n rounds when `human` answers."""
    law = {(): Fr(1)}
    for _ in range(n):
        new = {}
        for data, pr in law.items():
            for y1 in (0, 1):
                p1 = mix_prob(data, "a", y1)
                if p1 == 0:
                    continue
                x2 = "b" if y1 == 0 else "c"
                for J in (1, 2):                  # the second answer of the mixture does not matter for the question
                    x = "a" if J == 1 else x2
                    d2 = data + ((x, cls[human][1][x]),)
                    new[d2] = new.get(d2, Fr(0)) + pr * p1 * Fr(1, Lsc)
        law = new
    return law

nr = 4
laws = {k: rehearse(k, nr) for k in cls}
bad = 0
pairs = 0
for u, v in itertools.combinations(cls, 2):
    for data in set(laws[u]) | set(laws[v]):
        if fits(u, data) and fits(v, data):
            pairs += 1
            if laws[u].get(data, 0) != laws[v].get(data, 0):
                bad += 1
print(f"   class of 5 functions, scaffold of L = 2 calls whose second input depends on the first answer, n = {nr} rounds.")
print(f"   data lists that two members both fit, over all 10 pairs of members: {pairs};  "
      f"with different probability under the two as the human: {bad}")
assert bad == 0
b = 3
Hb = sorted((k for k, (w, _) in cls.items() if w >= Fr(1, 2**b)), key=lambda k: -cls[k][0])
print(f"   b = {b}: H_b = {Hb} (weights 1/2, 1/4, 1/8);  the human f has weight 1/16, K = 4 > b.")
for nn in (1, 2, 4, 6, 8):
    law = rehearse("f", nn)
    p_empty = Fr(0)
    p_silent_one = Fr(0)         # RBat with eps = 1 on the one task: the run of h is delivered
    p_silent_strict = Fr(0)      # eps < 1 on a batch of one task: delivered only if all of V make one run
    for data, pr in law.items():
        V = [k for k in Hb if fits(k, data)]
        if not V:
            p_empty += pr
            continue
        if run_of(V[0]) != run_of("f"):
            p_silent_one += pr
        runs = {run_of(k) for k in V}
        if len(runs) == 1 and runs != {run_of("f")}:
            p_silent_strict += pr
    print(f"   n = {nn}: Pr[V empty: the rehearsal shows that b < K] = {float(p_empty):.4f};  "
          f"Pr[V not empty and the run delivered for eps = 1 is not the human's] = {float(p_silent_one):.4f};  "
          f"the same for eps < 1 (a batch of one task) = {float(p_silent_strict):.4f}")
print("   So with b < K the rule goes wrong without a sign for as long as some member of H_b fits, and every such")
print("   data list is exactly as probable as under a human in V: no test of the data can tell the two apart.")

print()
print("5c. The data can confirm the bound in a class in which they refute every light member.")
two = {"f": (Fr(1, 2), (0, 0)), "g": (Fr(1, 2**20), (0, 1))}
bb = 1
print("   class: f (weight 1/2) and g (weight 2^-20), which differ at the second of two inputs; b = 1.")
for answer in (0, 1):
    fit2 = [k for k, (w, g) in two.items() if g[1] == answer]
    light = [k for k in fit2 if two[k][0] < Fr(1, 2**bb)]
    print(f"   a question at the second input answered {answer}: the members that fit are {fit2}; "
          f"those of weight below 2^-b: {light}")
print("   After the answer 0 every member that fits has weight at least 2^-b, so the data confirm b >= K (given that")
print("   the human is in the class); after the answer 1 no member of weight at least 2^-b fits, and they refute it.")
print("   In the class of all programs the first case never occurs: infinitely many functions fit any finite data,")
print("   and at most 2^b of them have a program of at most b bits.")

# ----------------------------------------------------------------------------------------------------
head("6. Enumeration with a bound b >= K need not be a rock (proofs/shift-abstain.md, Proposition 7.5(2):\n"
     "   it refuses every x with sep(x; A) <= b - K_D - c; 'At K_D = K = k nothing is forced').")
Xs = list(range(8))
zero = tuple(0 for _ in Xs)
point0 = tuple(1 if x == 0 else 0 for x in Xs)
print("   class: the zero function (the human) and the indicator of the input 0, weights 1/2 each; b = 1 >= K = 1.")
asked = [0]
V = [g for g in (zero, point0) if all(g[x] == zero[x] for x in asked)]
answered = [x for x in Xs if x not in asked and len({g[x] for g in V}) == 1]
print(f"   after the question at the input 0: V has {len(V)} member; frozen enumeration answers the unasked inputs "
      f"{answered}, all of them, and is never wrong.")
print("   So 'sound by theorem' does not make enumeration a rock below a complexity of about K: its radius is")
print("   b - K_D - c, which is about b while the data are few and falls to b - K as the data single out the human.")

# ----------------------------------------------------------------------------------------------------
head("7. The classes of the twenty-two objections (proofs/assumptions.md, Section 8, the table)")
txt = (ROOT / "proofs" / "assumptions.md").read_text()
sec8 = txt[txt.index("## 8. The objections"):txt.index("## 9. Numerical checks")]
rows = re.findall(r"^\| (O\d+) \| (.*?) \| (.*?) \|$", sec8, flags=re.M)
groups = {"fatal": [], "answered": [], "answerable": [], "outside": []}
for no, obj, klass in rows:
    first = klass.split()[0].strip(",;").lower()
    groups[first].append(no)
for k, v in groups.items():
    print(f"   {k:10s}: {len(v):2d}  {', '.join(v)}")
assert len(rows) == 22 and [len(groups[k]) for k in ("fatal", "answered", "answerable", "outside")] == [7, 5, 8, 2]
print("   named in the note as answered: O11 (hypotheses that model the experiment), O22 (break-even);")
print("   as answerable: O6 (A1), O9 (A2), O10 (A3), O7 ('exactly as far as any protocol can');")
print("   as outside the theorems: O17, O20.")
for no, want in (("O11", "answered"), ("O22", "answered"), ("O6", "answerable"), ("O9", "answerable"),
                 ("O10", "answerable"), ("O7", "answerable"), ("O17", "outside"), ("O20", "outside")):
    assert no in groups[want], (no, want)
print("   all eight are in the group in which the note names them.")

# ----------------------------------------------------------------------------------------------------
head("8. The certificate V1(a) for a pool.  It is issued with probability (1 - r)^m, and for the exact imitator\n"
     "   r = (1/L) E sum over the calls of (1 - sum_y P(y|x)^2)   (proofs/assumptions.md, Proposition 2.5(d)).")
print("   Pool of two members who each answer as a function and who disagree at a fraction q of the calls:")
print("   1 - sum_y P(y|x)^2 = 1/2 at such a call, so r = q/2 for runs of exactly L calls.")
for q in (0.001, 0.01, 0.05, 0.1):
    print(f"   q = {q}: the exact imitator of the pool passes m = 300 rounds with probability {(1 - q / 2)**300:.3g}")
print()
print("   Section 0, answer 8: 'at a kind of input that runs meet less often than about once in n rounds a listed")
print("   property that the human always keeps can still be broken nearly every time the input comes'.")
print("   Formula: (1 - (1 - q)^n)/(n q) >= 1 - (n - 1) q/2   (proofs/property-online.md, Example 6.5a), n = 10^5:")
for mult in (1, 0.5, 0.1, 0.01):
    nn = 10**5
    q = mult / nn
    val = -math.expm1(nn * math.log1p(-q)) / (nn * q)
    print(f"   q = {mult}/n: {val:.4f}   (lower bound 1 - (n - 1) q/2 = {1 - (nn - 1) * q / 2:.4f})")
    assert val >= 1 - (nn - 1) * q / 2 - 1e-12

# ----------------------------------------------------------------------------------------------------
head("9. R7 (proofs/rehearsal-core.md, Proposition 5.6; proofs/assumptions.md, Theorem 3.2(a), Corollary 3.2'):\n"
     "   exact probability that the deployed run meets a set Q of inputs although no question of rounds\n"
     "   1, ..., T - 1 lay in Q, for every nonempty Q, with three humans.  Class and scaffold of part 5b.")

def r7_exact(human, n):
    """human: input -> probability of the answer 1.  Returns ({Q: probability}, probability for the family of singletons)."""
    Qs = [frozenset(c) for r in (1, 2, 3) for c in itertools.combinations(INP, r)]
    acc = {Q: Fr(0) for Q in Qs}
    acc_single = Fr(0)
    law = {(): Fr(1)}
    prior_tot = sum(w for w, _ in cls.values())
    for _ in range(n):
        new = {}
        for data, pr in law.items():
            fit = [k for k in cls if fits(k, data)]
            if fit:                               # the mixture of the members that fit
                tot = sum(cls[k][0] for k in fit)
                p1 = {y: sum(cls[k][0] for k in fit if cls[k][1]["a"] == y) / tot for y in (0, 1)}
            else:                                 # no member fits: the mixture under the prior weights (statement of R7)
                p1 = {y: sum(w for w, g in cls.values() if g["a"] == y) / prior_tot for y in (0, 1)}
            asked = {x for x, _ in data}
            for y1 in (0, 1):
                if p1[y1] == 0:
                    continue
                x2 = "b" if y1 == 0 else "c"
                inputs = {"a", x2}
                for Q in Qs:
                    if not (asked & Q) and (inputs & Q):
                        acc[Q] += pr * p1[y1]
                if any(x not in asked for x in inputs):      # some singleton is met although it was not asked
                    acc_single += pr * p1[y1]
                for J in (1, 2):
                    x = "a" if J == 1 else x2
                    for y in (0, 1):
                        py = human[x] if y == 1 else 1 - human[x]
                        if py == 0:
                            continue
                        d2 = data + ((x, y),)
                        new[d2] = new.get(d2, Fr(0)) + pr * p1[y1] * Fr(1, Lsc) * py
        law = new
    return {Q: v / n for Q, v in acc.items()}, acc_single / n

nR7 = 6
humans = {
    "f, a member of the class":                {"a": Fr(0), "b": Fr(0), "c": Fr(0)},
    "the function (0, 1, 1), not in the class": {"a": Fr(0), "b": Fr(1), "c": Fr(1)},
    "a human who varies, not in the class":    {"a": Fr(1, 2), "b": Fr(1, 3), "c": Fr(3, 4)},
}
print(f"   n = {nR7} rounds, L = {Lsc}: the bound L/n is {float(Fr(Lsc, nR7)):.4f} for one set and "
      f"{float(min(Fr(1), Fr(3 * Lsc, nR7))):.4f} for the three singletons together")
for name, hum in humans.items():
    probs, p_single = r7_exact(hum, nR7)
    worstQ = max(probs, key=probs.get)
    print(f"   human: {name}")
    print(f"      largest probability over the 7 sets: {float(probs[worstQ]):.4f} (Q = {sorted(worstQ)});  "
          f"for some singleton: {float(p_single):.4f}")
    assert all(v <= Fr(Lsc, nR7) for v in probs.values()) and p_single <= Fr(3 * Lsc, nR7)
print("   The bound holds for every set and each of the three humans, as the proposition says (it assumes nothing about")
print("   the human or the class).  Every set of inputs that is defined from the human's own program is one of these sets.")

# ----------------------------------------------------------------------------------------------------
head("10. The sentences quoted for replacement in verification/final-edits-check.md: occurrences in the named file")
QUOTED = [
    ("research/sections/shift-abstain.md", "With a parameter that makes their soundness a theorem they are rocks below a complexity of about K; with a moderate parameter their soundness is an assumption that the data cannot confirm, a bet."),
    ("research/sections/assumptions.md", "Their soundness up to a rate ε is a theorem for a deterministic human and a known bound b on K, the hypothesis under which the soundness of the minimum rule is a theorem as well; what they change is the price."),
    ("research/sections/assumptions.md", "Given a batch that is fixed in advance, such a rule answers a part of it, visibly refuses the rest, and is silently wrong on at most a fraction ε of the batch, with certainty; and after a number of questions that is linear in b, a large batch of independent draws from the law of the questions is answered whole, with high probability."),
    ("research/sections/shift-abstain.md", "In the units of Section 9.1: with L = 10, ε = ε′ = 0.1 and δ = 0.05, the 10⁵ answers of a working life pay for a bound b of 31 bits in the price above (67 bits with the sharper count of Theorem 7.11, item 3a), where they pay for about 1440 bits in R1 at a failure probability of 0.1."),
    ("research/sections/open.md", "and the condition under which Ab5 refuses nothing on a batch of whole runs of different lengths."),
    ("research/sections/assumptions.md", "The language may be any that is fixed before the protocol's coins are drawn, also one whose programs may use the human's own program. So the bound covers, to the same number of bits, the guard on an internal variable of the researcher's notes where that variable is determined by the input: a property of inputs that is simple only given the human."),
    ("proofs/assumptions.md", "So the guard test is passed simultaneously, with probability 1 − η, for properties of up to log₂(n/L) − log₂(1/η) bits. Beyond that complexity each single property is still met unprepared with probability at most L/n, but some property of that size will be."),
    ("README.md", "That is not far: for n = 10⁵, L = 10 and δ = 0.1 it covers, all at once, the regions that programs of at most 9 bits decide."),
    ("README.md", "and after n ≥ 30·L·(b ln 2 + ln(1/δ))/ε rounds of rehearsal a batch of at least (b ln 2 + ln(1/δ))/ε independent tasks from the rehearsed law is delivered whole, with probability at least 1 − 3δ"),
    ("research/sections/shift-abstain.md", "The data cannot confirm the bound, and they refute it only when no function of weight at least 2^(−b) fits them."),
    ("research/sections/intro.md", "For a human who varies the second is not proved, and for new inputs as they arrive nothing of the kind is proved here."),
    ("research/sections/intro.md", "With a smaller plausible set the rule is a *whitelist*: it refuses what differs in a simple way from what was asked and acts elsewhere, and its soundness is an assumption that the data cannot confirm."),
    ("research/sections/assumptions.md", "So the statements that are made for a deterministic human do not apply to a pool as they stand: among them are the bound of R1 on unfaithful runs, the bound of R3 for the deployed mixture, R6(b), Ab1, Ab5 and Ab6. What holds for a pool is what is proved for a human who varies (Section 3.4), and the certificate V1(a) is issued for it only where its members nearly always give the same answer."),
    ("proofs/assumptions.md", "A pool varies unless its members all answer alike, so it is a sampler and not a function. The statements of the note that are made for a deterministic human therefore do not apply to it as they stand (the bound of R1 on unfaithful runs, the bound of R3 for the deployed mixture, R6(b), Ab1, Ab5, Ab6); what holds for it is what is proved for a human who varies, and the certificate of Section 2.3 is issued for it only where its members nearly always give the same answer."),
    ("proofs/assumptions.md", "Before, each of the two passages stated Ab5 in full; the second reader named this repetition."),
    ("research/sections/property-batch.md", "For all programs this proves the claim of the researcher's notes that a property is kept with probability at least 2^(−C(R)), C(R) being the complexity of the property, in this reading: for data that keep the property, up to a constant c of the machine, and with no answer counted as keeping the property."),
]
all_once = True
for path, s in QUOTED:
    c = (ROOT / path).read_text().count(s)
    all_once &= (c == 1)
    print(f"   {c}  {path}: {s[:70]}…")
print("   every quoted sentence occurs exactly once:", all_once)
assert all_once
print()
print("All assertions passed.")
```

## Findings with exact old and new text

Each "old" sentence occurs exactly once in the named file (script, part 10). "New" is the replacement that I propose. I did not edit any of these files.

### E1 (WRONG, for one of the rules it covers). Section 7.4, before Proposition Ab5 [`research/sections/shift-abstain.md`]

Enumeration with a bound b ≥ K is sound by theorem and is a rock below the complexity b − K_D − c only (Proposition 7.5(2)); see (d) above.

*Old:*

> With a parameter that makes their soundness a theorem they are rocks below a complexity of about K; with a moderate parameter their soundness is an assumption that the data cannot confirm, a bet.

*New:*

> With a parameter that makes their soundness a theorem for all data, the threshold rule, the minimum rule and the novelty rule are rocks below a complexity of about K, and enumeration, which is sound once b ≥ K, is a rock below the complexity b − K_D − c, a radius that shrinks as the data single out the human; with a moderate parameter their soundness is an assumption that the data cannot confirm, a bet.

### E2 (MINOR). Section 10, test 6 [`research/sections/assumptions.md`]

The batch rules change the guarantee and not the price alone; see (g) above.

*Old:*

> Their soundness up to a rate ε is a theorem for a deterministic human and a known bound b on K, the hypothesis under which the soundness of the minimum rule is a theorem as well; what they change is the price.

*New:*

> Their soundness up to a rate ε is a theorem for a deterministic human and a known bound b on K, the hypothesis under which the soundness of the minimum rule is a theorem as well. What they change is the guarantee and, with it, the price: a rate of silent errors over a batch that is fixed in advance stands in the place of no silent error at any input, and the price is linear in b, where the bound proved for the minimum rule is exponential.

### E3 (MINOR). Section 9.5, "Silent failures" [`research/sections/assumptions.md`]

For Ab6 the batch consists of tasks from the rehearsed law with fresh coins, not of draws from the law of the questions; see (h) above.

*Old:*

> Given a batch that is fixed in advance, such a rule answers a part of it, visibly refuses the rest, and is silently wrong on at most a fraction ε of the batch, with certainty; and after a number of questions that is linear in b, a large batch of independent draws from the law of the questions is answered whole, with high probability.

*New:*

> Given a batch that is fixed in advance, such a rule answers a part of it, visibly refuses the rest, and is silently wrong on at most a fraction ε of the batch, with certainty; and after a number of questions that is linear in b, a large batch of independent draws from the law of the questions (Ab5), or of independent tasks from the rehearsed law with fresh coins (Ab6), is answered whole, with high probability.

### E4 (MINOR). Section 10, test 1 [`research/sections/assumptions.md`]

The mathematics is right. The condition should name the program, and the sentence can say what the uniform bound adds; see (b) above.

*Old:*

> The language may be any that is fixed before the protocol's coins are drawn, also one whose programs may use the human's own program. So the bound covers, to the same number of bits, the guard on an internal variable of the researcher's notes where that variable is determined by the input: a property of inputs that is simple only given the human.

*New:*

> The language may be any that is fixed before the protocol's coins are drawn, also one whose programs may use the human's own program. So the bound covers, to the same number of bits, a property of inputs that is simple only given the human. The guard on an internal variable of the researcher's notes is such a property when the program whose variable it is, is the human's own and the variable is determined by the input; and since the bound is for all descriptions of at most k bits at once, it holds also for a variable that is picked among them as one that never fired in the data. It does not cover a guard on a variable of a program that was itself chosen with the data in view.

### E5 (MINOR). Section 7.4, "What it does not say" after Ab5, item (iv) [`research/sections/shift-abstain.md`]

"Cannot confirm" is true in the class of all programs and false in some classes; see (c) above. The short forms in Section 0 ("the data cannot confirm that b is large enough") and in the first bet of Section 9 can stay as they are.

*Old:*

> The data cannot confirm the bound, and they refute it only when no function of weight at least 2^(−b) fits them.

*New:*

> The data cannot confirm the bound, unless every function of the class that fits them answers as one of weight at least 2^(−b) does, which never happens in the class of all programs; and they refute it only when no function of weight at least 2^(−b) fits them.

### E6 (MINOR). README, answer 2 [`README.md`]

The sentence gives δ without saying what it is the probability of, and leaves out the prefix-free language. With all binary strings as programs, 2^(b+1) − 1 of them have at most b bits, and the bound for 9 bits is 0.1023, above 0.1 (script, part 1).

*Old:*

> That is not far: for n = 10⁵, L = 10 and δ = 0.1 it covers, all at once, the regions that programs of at most 9 bits decide.

*New:*

> That is not far: for n = 10⁵ and L = 10, with probability at least 0.9 no region that a program of at most 9 bits decides is entered unasked, the programs being those of a prefix-free language fixed in advance.

### E7 (MINOR). README, answer 7 [`README.md`]

Item 4 of Theorem 7.11 needs every task of the batch to come with coins drawn afresh (Remark 7.13(vi)); Section 0 says "with fresh coins".

*Old:*

> and after n ≥ 30·L·(b ln 2 + ln(1/δ))/ε rounds of rehearsal a batch of at least (b ln 2 + ln(1/δ))/ε independent tasks from the rehearsed law is delivered whole, with probability at least 1 − 3δ

*New:*

> and after n ≥ 30·L·(b ln 2 + ln(1/δ))/ε rounds of rehearsal a batch of at least (b ln 2 + ln(1/δ))/ε independent tasks from the rehearsed law, with fresh coins, is delivered whole, with probability at least 1 − 3δ

### E8 (GAP). Section 7.4, "What it does not say" after Ab6, item (iv) [`research/sections/shift-abstain.md`]

The remark that stated the sharper count was removed; the item still uses it. The numbers are right.

*Old:*

> In the units of Section 9.1: with L = 10, ε = ε′ = 0.1 and δ = 0.05, the 10⁵ answers of a working life pay for a bound b of 31 bits in the price above (67 bits with the sharper count of Theorem 7.11, item 3a), where they pay for about 1440 bits in R1 at a failure probability of 0.1.

*New:*

> In the units of Section 9.1: with L = 10, ε = ε′ = 0.1 and δ = 0.05, the 10⁵ answers of a working life pay for a bound b of 31 bits in the price above, where they pay for about 1440 bits in R1 at a failure probability of 0.1. (On the event of (b) the refused tasks lie even in a set of probability below ⌈1/ε⌉·γ_Π, which is half of 2γ_Π/ε when 1/ε is a whole number; with this bound the price is 2L·⌈1/ε⌉·(b ln 2 + ln(1/δ))/ε′ rounds, and a working life pays for 67 bits: Theorem 7.11, item 3a.)

### E9 (GAP). Section 13, question 8 [`research/sections/open.md`]

The open question presupposes the form of the second claim of Ab5(b) for runs of equal length, which was cut from item (iii) after Ab5. The file `open.md` was not changed by the commit; the gap was made by the cut. A pointer is enough.

*Old:*

> and the condition under which Ab5 refuses nothing on a batch of whole runs of different lengths.

*New:*

> and the condition under which Ab5 refuses nothing on a batch of whole runs of different lengths (for fresh runs of exactly L calls each, when neither the questions nor their number depend on the answers, the condition is in `proofs/shift-abstain.md`, Remark 7.10(a)).

The other way to close the gap is to put one sentence back into item (iii) after Ab5, after its second sentence: "The second claim of (b) then needs more, because the calls of one run are not independent draws: when the questions are those of the rehearsal of Section 2, it holds for a batch of fresh runs of exactly L calls each with ε times the number of runs in the place of ε·m (Remark 7.10(a))."

### E10 (GAP). `proofs/assumptions.md`, after Corollary 3.2′

The inference of test 1 (inference (b)) is in no proof file, and the paragraph "What (a) does not say" of this file says of the researcher's guard F3 that "(a) does not cover it". Both statements are true, and the file should say how they fit. The addition below has been derived by me and checked as described under (b); nobody else has seen it.

*Old:*

> So the guard test is passed simultaneously, with probability 1 − η, for properties of up to log₂(n/L) − log₂(1/η) bits. Beyond that complexity each single property is still met unprepared with probability at most L/n, but some property of that size will be.

*New:* the same two sentences, followed by

> (Added after the last reading of the note; `verification/final-reader.md`, FR14, and `verification/final-edits-check.md`, E4 and E10.) Two remarks on the family. First, the corollary assumes nothing about how the sets are described: the language may be any that is fixed before the protocol starts, known to us or not, and its descriptions may use one program that is fixed beforehand, for instance the human's own. Each description must denote a set of inputs; a condition on an internal variable of the human's program does so only if the variable is determined by the input, and not by coins that the human draws while answering. Second, the statement is uniform over the family: on the event of the corollary, a member of the family that no question of rounds 1, …, T − 1 met is not met by the deployed run, even if it was picked with the data in view. So the researcher's guard F3 is covered up to k bits when the program is the human's own and the variable is determined by the input. It is not covered by (a) alone, which is for one set, nor when the program whose variable it is was itself chosen with the data in view.

### E11 (WORDING). Section 0, "In short" [`research/sections/intro.md`]

The paragraph says of both rules that they are for a deterministic human, and then singles out the second as not proved for a human who varies. A reader concludes that the first is. Ab1 is for a function. For a human who varies the note has only the form of Section 7.5, for a human with a preferred answer, which the rule then imitates; Section 7.5 gives it for the counts over asked rounds, and the form for the runs of the rehearsed computation is the last sentence of Proposition 4.7 of `proofs/shift-abstain.md`. No rule has both counts for all samplers (Proposition 4.8).

*Old:*

> For a human who varies the second is not proved, and for new inputs as they arrive nothing of the kind is proved here.

*New:*

> For a human who varies the second is not proved, and the first only in a weaker form, for a human who has a preferred answer at every input (Section 7.5); and for new inputs as they arrive nothing of the kind is proved here.

### E12 (WORDING). Section 0, answer 7, second way [`research/sections/intro.md`]

The commit put "With the smaller set" (the top set, against the ratio set) directly before this sentence, in which "a smaller plausible set" means a set that does not reach down to the human's weight. The two meanings of "smaller" now meet. The commit did not change this sentence.

*Old:*

> With a smaller plausible set the rule is a *whitelist*: it refuses what differs in a simple way from what was asked and acts elsewhere, and its soundness is an assumption that the data cannot confirm.

*New:*

> With a plausible set of either kind that does not reach down to the human's weight, the rule is a *whitelist*: it refuses what differs in a simple way from what was asked and acts elsewhere, and its soundness is an assumption that the data cannot confirm.

### E13 (WORDING). Section 3.7, "Memory from one question to the next" [`research/sections/assumptions.md`]

R1 bounds unfaithful calls, and the statement about runs is R2 for a deterministic human; the pointer "(Section 3.4)" covers two of the six statements. See (a) above.

*Old:*

> So the statements that are made for a deterministic human do not apply to a pool as they stand: among them are the bound of R1 on unfaithful runs, the bound of R3 for the deployed mixture, R6(b), Ab1, Ab5 and Ab6. What holds for a pool is what is proved for a human who varies (Section 3.4), and the certificate V1(a) is issued for it only where its members nearly always give the same answer.

*New:*

> So the statements that are made for a deterministic human do not apply to a pool as they stand: among them are the bound of R1 on unfaithful calls, R2 for a deterministic human, the bound of R3 for the deployed mixture, R6(b), Ab1, Ab5 and Ab6. What holds for a pool is what is proved for a human who varies (Sections 3.2 and 3.4; R6(c) in Section 5.1; Section 7.5), and the certificate V1(a) is issued for it only where its members nearly always give the same answer.

### E14 (WORDING). `proofs/assumptions.md`, Remark 1.1a, the addition

"So it is a sampler and not a function" is said without the condition of the clause before it, and the parenthesis reads as a complete list, which it is not (R2 for a deterministic human, S3, the second bound of S5, N7(b), Ab3, I1 and E1 are for a deterministic human as well). The sentence that closes the addition, "This addition has been seen by the reader who proposed it and by the lead only", can now name this check: I examined the inference under (a) above and found it right.

*Old:*

> A pool varies unless its members all answer alike, so it is a sampler and not a function. The statements of the note that are made for a deterministic human therefore do not apply to it as they stand (the bound of R1 on unfaithful runs, the bound of R3 for the deployed mixture, R6(b), Ab1, Ab5, Ab6); what holds for it is what is proved for a human who varies, and the certificate of Section 2.3 is issued for it only where its members nearly always give the same answer.

*New:*

> A pool varies unless its members all answer alike, so in general it is a sampler that is not a function. The statements of the note that are made for a deterministic human therefore do not apply to it as they stand (among them the bound of R1 on unfaithful calls, R2 for a deterministic human, the bound of R3 for the deployed mixture, R6(b), Ab1, Ab5 and Ab6); what holds for it is what is proved for a human who varies, and the certificate of Section 2.3 is issued for it only where its members nearly always give the same answer.

### E15 (WORDING). Section 8.6, Pr2(a) [`research/sections/property-batch.md`]

At the end of the paragraph "this" referred to the consequence just stated ("at every input, seen or not, the mixture violates R with probability at most 1 − 1/C_R"). At the head it refers to the sentence in italics, "For the inputs already seen, the price of R is enough", which is not what proves the claim; the claim is about every input, also a new one.

*Old:*

> For all programs this proves the claim of the researcher's notes that a property is kept with probability at least 2^(−C(R)), C(R) being the complexity of the property, in this reading: for data that keep the property, up to a constant c of the machine, and with no answer counted as keeping the property.

*New:*

> For all programs the statement below proves, by its last consequence, the claim of the researcher's notes that a property is kept with probability at least 2^(−C(R)), C(R) being the complexity of the property, in this reading: at every input, seen or not, for data that keep the property, up to a constant c of the machine, and with no answer counted as keeping the property.

### E16 (GAP, in the record). `proofs/assumptions.md`, Section 8, O5, "After the second reading"

This paragraph, and the record of test 6 in Section 5 of the same file, quote the note's sentences on the batch rules as they stood before this commit, and say that the objection "now points" to test 6. One sentence brings the record up to date.

*Old:*

> Before, each of the two passages stated Ab5 in full; the second reader named this repetition.

*New:* the same sentence, followed by

> (After the last reading of the note; `verification/final-reader.md`, FR1 to FR4.) The lead has since rewritten both passages. The bullet of Section 9.5 now gives the second claim of (b) in the place of the first (after a number of questions that is linear in b a large batch of independent draws is answered whole, with high probability), adds the limits for a small batch and a batch from elsewhere, for a b below K and for a human who varies, and points to Section 7.4 for the statements. Test 6 was shortened to the same statements. Where this file quotes the note's sentences for test 6 and for this objection, the quotations are those of the version before that reading.

## What was not checked

* No work of the literature was opened. For Section 12 I compared the old and the new text only (the letter μ).
* The proofs on which the changed sentences rest were read and followed, not derived again, with these exceptions, which I derived or recomputed: item 4 of Theorem 7.11 and its combination with item 3 (the factor 30 and 1 − 3δ); the argument that the data cannot tell the human from another member that fits them (derived, and enumerated for a small rehearsal); Proposition 7.5, items 0, 2 and 6, and Theorem 5.3(a), (c), (d); R7 and Corollary 3.2′ (followed, and enumerated on one small scaffold); the closed form of Example 6.5a. Theorem 5.5(b) of `proofs/one-mind.md`, on which the refusal bound of Ab6 rests, I followed step by step and did not recompute. Theorems 4.4 and 5.6 I read with their proofs and did not rederive. Of Pr6 (Theorem 6.2 of `proofs/property-online.md`), of Example 6.5a and of V1 I read the statements and, for V1(a), Proposition 2.5 of `proofs/assumptions.md` with its proof; I did not check the proofs of Pr6 or of Example 6.5a beyond the closed form.
* The instances of the script are small and chosen by me. They confirm the statements for which they are used (parts 5, 6 and 9); they are not a test of the theorems on other classes.
* I checked the sentences that the commit added or changed. Of the unchanged text I read what a changed sentence points to or stands next to. Five unchanged passages came up and are named above: the sentence of Section 9.5 that has the generalisation of E1; the sentence of E12; question 8 of Section 13 (E9); and the two passages of `proofs/assumptions.md` of E10 and E16. For the question whether a removed statement is still needed I searched the assembled note for references to each of them (the sharper count, runs of exactly L calls, the late round, the factor 1/q, the pointers to Section 9.5 and to test 6). I did not search the proof files for further descriptions of the note's text that the commit made stale.
* While I worked, a report `verification/final-edits-consistency.md` appeared in the folder, written by another checker. I did not read it.
* The cuts FR9(d) to FR9(n), which were not made, I did not examine.
* `verification/README.md`, `references.md`, `research/sections/references-short.md` and the notes for the lead below the line in the section sources were not checked. Of the last I report one observation, under "What the commit removed".
* I read the digest of the researcher's notes, not the notes; of Paper 1 and of the companion note I read the statements named above and nothing else.
* I did not assemble a note with the replacements that I propose, and I did not count how often their new sentences would occur.
* No other script of the project was run again.
