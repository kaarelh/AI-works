# Consistency of the note after the last edits (commit 4ba0bf99)

Step 10 of `README.md` in this folder. This report checks whether the rebuilt note hangs together after the lead's edits in answer to `final-reader.md`. Those edits are in commit 4ba0bf99, whose parent is d75e9f74. Nothing here is re-proved. The checks are of pointers, of references to removed text, of letters and terms, of the places that describe the batch rules, of formatting, of the README against Section 0, and of the conventions in `research/orchestration/apply-notes.md`. Every finding gives the exact sentence as it now stands in the section source, with a replacement.

## Summary

The edits hang together. Every pointer that the commit added or changed leads to a place that exists. In every case but one, that place contains what the sentence says it contains. The exception is the guide to a first reading: the batch part also needs the table after the paragraph "Rocks and whitelists", which the guide does not name. Nothing in note.md or in the section texts refers to the passages that were cut: the fifteen objections one by one, the late round, the two remarks on a sharper count, the old item (iii) after Ab5, and the "three limits" of test 6. Two files outside the note still describe the note as it was:

* `proofs/assumptions.md`, O5, says that the objection on silent failures points to test 6. It now points to Section 7.4.
* `verification/README.md` says that Section 0 states where the refused tasks of Ab6 lie. That sentence was cut from Section 0.

The places that describe the batch rules do not contradict one another or Section 7.4 in any constant or probability. Section 0, the README and Section 7.4 give the same constants and the same probability. Three differences matter:

* Section 0 no longer says that ε is not a bound for one run. The first edit cut that clause, and the README still has it.
* Section 9.5 says "the law of the questions" for Ab6 as well, where the law is that of the rehearsed tasks.
* Sections 9.5 and 10 (test 6) leave out the hypothesis of Ab6 that the class consists of functions.

The README answers 2, 7 and 8 agree with Section 0 in every number. Each of the three leaves out one hypothesis or limit that changes what a reader takes away:

* answer 2: the prefix-free language fixed in advance;
* answer 7: the scaffold's coins, runs without side effects, and that a batch may be refused entirely;
* answer 8: "in expectation", and the rare inputs at which a listed property can be broken.

The formatting is intact. The note.md in the repository is byte for byte what `assemble.py` produces from the present sources. The headings are the same as before the commit, the six tables are not ragged, and the items (i) to (v) and (i) to (vi) and the paragraph "*Decomposition.*" stand as separate paragraphs. The new sentences keep the conventions.

There are 21 findings: none WRONG, 2 GAP, 8 MINOR, 11 WORDING.

## What was read

* The commit: the diff from d75e9f74 to 4ba0bf99 of `research/sections/`, `README.md` and `proofs/assumptions.md`. It was read sentence by sentence, with a script that splits the old and the new text of each section source into sentences and prints those that differ. I also read the diff from 4ba0bf99 to the present head (`README.md`, `verification/README.md` and one orchestration script; the section sources and note.md have not changed since).
* note.md, in full: Section 0; Section 1 (the paragraphs on A1 to A3 and closed deployment); Section 2 (the definition of "freeze"); Sections 3.3, 3.4 and 3.7; Section 6, its first paragraph and Section 6.2 (N7); Section 7 in full (7.1 to 7.5); Section 8.4 from Pr6 to the end, and Section 8.6 to the end of Pr2(c); Section 9 in full (the list of bets, 9.1 to 9.5); Section 10 in full; Section 12 in full; Section 13 in full.
* `README.md` in full, and `verification/README.md`, steps 9 and 10, the section on Ab5 and Ab6, and "The last reading".
* `proofs/shift-abstain.md`, Sections 7.4 and 7.5 in full (Setting 7.6 to Remark 7.13), and its headings. `proofs/assumptions.md`: Remark 1.1a, Corollary 3.2′ (its statement), and Section 8 (the table and O1 to O22, the paragraph "What survives" and the paragraphs after it). The "Notes for the lead" of `research/sections/assumptions.md`.
* `verification/final-reader.md`: Parts E (the table of limits, FR1 to FR4), H (FR12, FR13) and I (FR14).
* `research/orchestration/apply-notes.md`, in full.

The scripts were run from `/tmp/claude-0/-home-user-AI-works/45ab58da-204e-5042-9d88-71bbd9750f58/scratchpad/lastcheck/`:

* `sdiff.py` prints, for each section source, the sentences that the commit changed.
* `olds.py` checks that every "old text" quoted in the findings below occurs exactly once in its source file. All do.
* A copy of `research/` was assembled there with `assemble.py`, and the result was compared with the repository's note.md. They are identical.
* `grep` was run on note.md, `research/sections/*.md`, `README.md`, `verification/README.md` and `proofs/*.md`, for the strings listed under (2) and (3).

## (1) Pointers

Each pointer that the commit added or changed was followed:

| pointer (place) | target | verdict |
|---|---|---|
| "Section 3.3" for 9 and 13 bits (answer 2; test 1) | Section 3.3, "*In bits.*": "programs of at most 9 bits for n = 10⁵, L = 10 and δ = 0.1. No choice of δ reaches beyond log₂(n/L) bits, here 13." | right |
| "Section 8.4, after Pr6" (answer 8; last paragraph of Section 10) | Pr6 stands in Section 8.4; its "What it does not say" has the rare question (Example 6.5a), the break with probability at least 1 − n·q/2, and "there the researcher's objection stands" | right |
| "Section 3.4" for a human who varies (Section 3.7, on a pool) | Section 3.4, the paragraph "For a human who is not deterministic", with Proposition 9.1, Theorem 9.2 and Proposition 9.3 | right |
| "N7(b), Section 6.2" for enumeration (reading guide; row 2 of the table of rocks) | N7(b) in Section 6.2 defines enumeration "for every known b ≥ K" | right |
| "the head of Section 7" (reading guide) | the first paragraph of Section 7: abstain, aborted, silent error, sound, A, c, K(Q), test, sep | right |
| "the paragraph \"Rocks and whitelists\"" (reading guide) | the paragraph exists and defines frozen, rock, rock below a complexity, whitelist | right, but incomplete: the batch part also uses K_D, "the best explanation" and "row 2 of the table", which are in the paragraph and the table after it (finding 4) |
| "Remark 7.10" (Ab5(iii)) | `proofs/shift-abstain.md`, Remark 7.10: (a) the first claim for runs ("fewer than L·γ/ε calls"), item 4 for batches of runs of exactly L calls; (b) the form by stages | right |
| "Remark 7.8(iii)" (Ab5(iv)) | "If K > b … the soundness is then a bet, like that of the whitelists of Section 7.3" | right |
| "Remarks 7.10(c) and 7.13(iii)" (Section 7.5) | 7.10(c): "For samplers nothing is proved here"; 7.13(iii): "for a human who varies nothing is proved" | right |
| "Example 7.9(c)" (Ab5(iii)) | the obvious rule for inputs that arrive one at a time, led by ε·m copies of one input | right |
| "Theorem 7.11, item 3a" (Ab6(iv)) | Item 3a of Theorem 7.11, the bound ⌈1/ε⌉·γ_Π | right; the wording "the sharper count" now has no antecedent in the note (finding 7) |
| "`proofs/assumptions.md`, Section 8" (Section 9.5) | Section 8 classes O1 to O22: fatal O1 to O5, O8 and O18 (7); answered O11, O14, O16, O21, O22 (5); answerable O6, O7, O9, O10, O12, O13, O15, O19 (8); outside O17, O20 (2). The "among them" examples of Section 9.5 (O11 = test 3, O22 = test 5; O6, O9, O10, O13, O19 = Section 3.7; O7 = "What survives") are in the classes that the note gives them | right |
| "Remark 1.1a" (Section 3.7) | `proofs/assumptions.md`, Remark 1.1a, the pool, with the lead's added sentence on the statements for a deterministic human (FR2) | right |
| "Section 1 has the three assumptions, A1 to A3" (answer 1) | Section 1: A1 in "The human", A2 in "The class", A3 in five parts in "The protocol's coins" | right |
| "answer 8" and "answer 10" ("In short") | answer 8 is the property idea and Pr6; answer 10 has "a working life pays for about 1.4·10³ bits" | right |
| "Section 7.4 has the statements, and what the rules refuse" (Section 9.5) | Ab5 and Ab6 with (b), (ii) and Ab6(ii) on refusals | right |

Other pointers in changed sentences were also checked and found right:

* answer 5: "(Section 1)" for a closed system;
* answer 7: "Section 7.2 has two ways of cutting the plausible set", with Ab2(c) for the ratio set and Ab2(d) for the top set;
* Section 7.4: "(Remark 7.8(iii))", "Theorem 7.6, items 4 and 6", "Theorem 7.11, items 4 and 5", "`proofs/shift-abstain.md`, Section 8.8";
* Section 7.5: "(Remarks 7.10(c) and 7.13(iii))";
* Section 9.1: "as in Section 7.4";
* test 1: "Corollary 3.2′", which is in `proofs/assumptions.md`, to which Section 10 refers its numbers;
* test 6: "Ab5(b) or Ab6(b)";
* Section 3.7: "Theorem E2 (Section 9.3)".

## (2) Dangling references

Searched in note.md, `research/sections/*.md`, `README.md`, `verification/README.md` and `proofs/*.md`:

* "late round", "second half", "early one", "random round";
* "three limits", "sharper", "item 3a", "J-th call", "L·γ/ε", "number of runs in the place";
* "fifteen", "five are answered", "eight can", "one by one", "Section 9.5", "test 6".

* **Note and section texts.** Nothing refers to the cut text.
  * "Second half" occurs only in Section 11 (the toy), in another sense.
  * The only remaining "sharper count" is the one in Ab6(iv), which names its place in the proof file (finding 7).
  * "J-th call" occurs only in the protocol.
  * Section 13, question 8, still asks for "the condition under which Ab5 refuses nothing on a batch of whole runs of different lengths". This presupposes the cut sentence of item (iii) on batches of runs of exactly L calls (finding 6).
* **Notes for the lead in the section sources** (below the line "END OF THE SECTION TEXT" in `research/sections/assumptions.md` and the notes at the end of `shift-abstain.md`). These are records of earlier rounds, kept as written, for example "Section 9.5 here mentions it in three words" about the late round. They are not assembled into the note. I do not count them as findings.
* **`verification/README.md`.**
  * "The last reading" describes the cuts correctly: "two remarks on a sharper count, which are items 3a of Theorems 7.6 and 7.11", and the paragraphs on the fifteen objections, "which Section 8 of `../proofs/assumptions.md` holds".
  * The paragraph on Ab6 under "Statements added after the first reading of the note" ends "Section 0 and the note's text of Ab6 now say this". In that sentence "this" is that the bound of Ab6(b) is on the set refused for a given batch, and that a single task can be refused far more often. Section 0 no longer has the sentence on the set, since the lead took the reader's shorter third way, which leaves the first claim of Ab6(b) to Section 7.4 (finding 14).
* **Proof files.** `proofs/assumptions.md`, O5, the paragraph "*After the second reading*", says of the note's sentences on silent failures that their statements "stand in the note's paragraph on test 6, to which the objection now points". It also says that these sentences state where the refusals lie. Since the commit, the objection points to Section 7.4, and its sentences instead state how many questions make a large batch be answered whole (finding 13). No other pointer from a proof file into the note refers to removed text: the occurrences of "test 6" and "Section 9.5" in `proofs/assumptions.md`, Section 12, are dated records of earlier rounds.

## (3) Letters and terms

* **μ in the block of Ab5.**
  * The letter is introduced in the block as "a law μ on inputs (the proof file writes P for this law)". The proof file does write P (Setting 7.6).
  * No P in the block of Ab5 still means that law. In lines 658 to 708 of note.md the only P is the one in the parenthesis. In Section 7, P is the human (Ab2, Section 7.5), so the change removes a clash.
  * μ has no other meaning in Section 7. In Section 8.7 it is also a law on inputs, so the two agree. In Section 3.4 it is a cost bound in the recoverable form of R3. In Section 12 it is the recovery cost in the paragraph on imitation learning, and the law of the questions in the paragraph on abstention, which the commit changed from P to μ. Each is introduced where it is used, so neither should confuse. The two meanings in Section 12 are a WORDING matter (finding 20).
* **"Frozen".**
  * Section 2 defines "freeze" for an imitator ("fix it, and let it answer every run with fresh coins"). Section 3.5 (V1) and answer 2 use it in that sense.
  * In Section 7 the commit added a definition, "no further question is put to the human, so that the set A no longer grows", in the paragraph "Rocks and whitelists". Section 7 already uses the word earlier: "freeze the top set" in Ab2(d), and "Frozen, it refuses exactly …" in Ab3(c). The two senses agree, and Section 2's definition covers the earlier uses roughly, but the definition of Section 7 is not before its first use in Section 7 (finding 5).
* **"Enumeration with the bound b", and "budget".**
  * In the note, enumeration is always "enumeration" or "enumeration with the bound b", and b is always the known bound b ≥ K of N7(b).
  * "Budget" occurs only in the title of Section 9.1, in Section 9.5 ("the budget is not met"), in test 5, in test 7 and in the last paragraph of Section 10, always for the number of human answers.
  * The proof file still writes "enumeration with budget b" (Theorem 7.6, item 1; Remark 7.8(ii)). A reader who follows a pointer meets that wording there. I record this and make no finding, since the proof file is not the note.
* **b in Sections 0, 7, 9 and 10.**
  * b is the bound on K everywhere in these sections, with one exception: Section 7.5 writes "kl(a ‖ b) … coins of bias a and b", three lines after the new sentence on the batch rules (finding 16).
  * Outside these sections, Section 3.3, to which answer 2 and test 1 now point, uses b for the number of bits of a program. Test 1 writes k for the same quantity (finding 17).
  * Section 3.7 (Example 3.6) and Section 8.6 (Pr2(b)) use b for an answer. That is outside the four sections and was not changed.
* **ℓ in test 2.** It is introduced in the sentence: "let ℓ be the length of a shortest program for the pair". In Section 6 (and in answer 6) ℓ is also the length of a program, one that samples a law. Section 3.7 uses it for the length of a seed, and Pr2(c) for the length of a prefix. Each use is local and has the same kind of meaning. A reader would not stumble.
* **"Fixed in advance" and "known in advance".**
  * For the batch rules both phrases are used for the same thing: the batch, with its coins, is fixed before any of it is answered or delivered.
    * "Fixed": "In short", Section 9.1, Section 9.5, test 6, the README, and Ab6(vi) ("fixed before any run is delivered").
    * "Known": the heading of the third way of answer 7 and the closing of answer 7 ("batches of tasks known in advance"), the head of "Between the rock and the bet" ("known as a batch before any of them is answered"), and Ab5(iii).
  * In R7, answer 2 and test 1, "fixed in advance" means something else: fixed before the protocol starts. The batch, by contrast, may be chosen after the rehearsal, by someone who knows the data (Ab5(a), Ab6(a)). In "In short" the phrase comes without the qualification that answer 7 gives it ("After the rehearsal of answer 1, take any batch …"). A reader who has met "fixed in advance" in the sense of R7 could take the batch to be fixed before the rehearsal (findings 8 to 10).
* **C(R) and C_R in Pr2(a).** The commit moved the sentence on the researcher's claim before the definition of the closure constant. Now "C(R), the complexity of the property" stands one sentence before "the constant C_R", which is 2^(K(R)+c), and K(R) is the same complexity again (finding 19).

## (4) The table of places and limits

Each row is a place. Each column is a limit, marked yes (stated), no (not stated) or part (stated in part). The column "constants" gives what the place says about the price and the probability.

| place | batch fixed in advance | a rate over the batch, not a bound for a run | errors not marked | a small batch, or one from elsewhere, may be refused entirely | b below K is silent | nothing for a human who varies | out of reach for a person | runs computable in advance, no side effects | constants and hypotheses |
|---|---|---|---|---|---|---|---|---|---|
| Section 0, "In short" | yes, "together with the scaffold's random bits" | part: "a small fraction of the batch"; not "not for a run" | yes ("unmarked") | no | no (b ≥ K is a hypothesis) | yes | yes ("linear in K, or in b") | no | deterministic human, class of functions, b ≥ K known, after rehearsal |
| Section 0, answer 7, third way and closing | yes, with the coins ("known" in the heading and the closing) | part: "at most ε·m of the delivered runs", "a small rate … over the batch"; "not a bound for one run" is missing (finding 1) | yes | yes | yes, and "the data cannot confirm" | yes | yes, twice | yes | n ≥ 30·L·(b ln 2 + ln(1/δ))/ε; probability 1 − 3δ; batch ≥ (b ln 2 + ln(1/δ))/ε; class of functions, weight ≥ 2^(−b) |
| Section 7.4, Ab5 (i) to (v), Ab6 (i) to (vi); Section 7.5 | yes (Ab5(iii), Ab6(vi)) | yes (Ab5(i) with ε·L; Ab6(i), "a fraction of the batch and not of the delivered runs") | yes (Ab6(i)) | yes (Ab5(b), (ii); Ab6(b), (i), (ii)) | yes, with "the data cannot confirm … refute it only when …" (Ab5(iv), Ab6(iii)) | yes (Section 7.5) | yes (Ab5(v), Ab6(iv), with 31 and 67 bits) | yes (Ab6(vi)) | Ab5: γ = (2b ln 2 + ln(1/δ))/n, ε ≥ 7.4·γ, ε·m ≥ b ln 2 + ln(1/δ), 1 − δ and 1 − δ. Ab6: γ_Π = 2L·(b ln 2 + ln(1/δ))/n, ε ≥ 14.8·γ_Π (that is, n ≥ 29.6·L·(b ln 2 + ln(1/δ))/ε), 1 − 2δ over the rehearsal and 1 − δ over the batch; Ab6 for a class of functions |
| Section 3.7 (pool) | — | — | — | — | — | yes: Ab5 and Ab6 do not apply to a pool as they stand | — | — | — |
| Section 9, first bet | no | no | no | no | yes, and "the data show that b is too small only when no function of weight at least 2^(−b) fits them" | no | no | no | b known to be at least K |
| Section 9.5, "Silent failures" | yes | yes | yes | yes, but "from another source than the questions" (finding 2b) | yes | yes | yes | no | deterministic human, known b; "a large batch of independent draws from the law of the questions" also for Ab6 (finding 2a); class of functions for Ab6 not stated (finding 3a) |
| Section 10, test 6 | yes | yes, with ε·L for Ab5 | yes | yes | yes | yes | yes | no | deterministic human, known b; "the law of the questions, or of the rehearsed tasks"; class of functions for Ab6 not stated (finding 3b) |
| Section 12, abstention | no | no | no | no | no | no | no | no | describes the algorithm and the source; "the rule uses only the finitely many members of weight at least 2^(−b)"; the one-at-a-time case left open. No limit stated, none contradicted |
| Section 13, question 8 | part (a version for inputs as they arrive is open) | no | no | part ("whether its batches must be as large as about b/ε tasks") | no | yes (open) | no | no | open: the factors 1/ε and L; "of different lengths" without antecedent (finding 6) |
| README, answer 7 | yes, without the coins | yes | yes | no; only that a large batch from the rehearsed law is delivered whole (finding 11) | yes | yes | yes | no (finding 11) | n ≥ 30·L·(b ln 2 + ln(1/δ))/ε, 1 − 3δ, batch ≥ (b ln 2 + ln(1/δ))/ε; class of functions, b ≥ K known |

**Contradictions.** None in the constants or the probability. The number 30 of Section 0 and of the README is 2·14.8 = 29.6 rounded up. The probability 1 − 3δ joins 1 − 2δ over the rehearsal with 1 − δ over the batch. The batch size (b ln 2 + ln(1/δ))/ε agrees with Ab6(b), with δ′ = δ. The statements on refuting b agree: Ab5(iv), Ab6(iii) and the first bet say "only when no function of weight at least 2^(−b) fits", and Section 0 says that the data "cannot confirm that b is large enough". The statement for Ab5 in test 6 (ε·L) agrees with Ab5(i). Two hypotheses are stated differently from Section 7.4:

* Section 9.5 speaks of "the law of the questions" and "another source than the questions" for both rules. For Ab6 the batch must be drawn from the rehearsed law of tasks, with fresh coins (finding 2).
* Sections 9.5 and 10 (test 6) state the batch rules "for a deterministic human with a known bound b on K". Ab6 also assumes that the class consists of functions, as Section 0 and the README say (finding 3).

**Omissions in Section 0 and the README that change what a reader takes away.**

* Section 0 does not say anywhere that ε is not a bound for one run. "In short" says "a small fraction of the batch", and answer 7 says "at most ε·m of the delivered runs" and "a small rate of unmarked errors over the batch". The version before the commit had "ε is a rate over a batch". The README, test 6 and Section 9.5 all say "not a bound for one run" (finding 1).
* The README answer 7 leaves out three things: that the coins are fixed with the batch; that a small batch, or one from elsewhere, may be refused entirely; and that every run must be computable in advance without side effects (finding 11). The last one decides whether the rule can be used at all for a scaffold that acts on the world.

## (5) Formatting

* note.md is exactly what `assemble.py` produces from the present sources: a copy was assembled in the scratch directory and compared byte for byte. The section sources and note.md have not changed since 4ba0bf99.
* The list of headings of note.md is the same before and after the commit (compared with `diff`).
* The note has six tables before and after the commit, and in none of them do the rows have different numbers of cells. The row "enumeration with the bound b (N7(b), Section 6.2)" contains no "|".
* After Ab5, "*What it does not say.*" stands on a line of its own, followed by the items (i) to (v), each a paragraph of its own with a blank line before it. After Ab6 the same holds for (i) to (vi). A script checked that every line that starts with "(i) " to "(vi) " has a blank line before it.
* "*Decomposition.*" (note.md, line 656) is a paragraph of its own, between "*Rocks.*" and "**Between the rock and the bet: batches.**".
* The lines around every other changed passage were read: Section 0, answers 1, 2, 3, 5, 6, 7, 8 and 10 and the reading guide; Sections 3.7, 6, 7, 7.2, 7.4 and 7.5; Pr2(a); the head of Section 9, 9.1 and 9.5; tests 1, 2 and 6; Section 12. Nothing is broken.
  * The closing paragraph of answer 7 ("   So nothing in this note …") is indented by three spaces, as before, so it stays inside item 7 of the numbered list.
  * The items of the list of bets in Section 9 stay one line each.

## (6) README against Section 0

* **Answer 2.**
  * Agrees with Section 0: L/n; n = 10⁵, L = 10, δ = 0.1, 9 bits; L·ln(1/δ)/m; "nearly deterministic".
  * Left out: the programs of the 9 bits must be those of a prefix-free language fixed before the protocol starts. Section 0 says this, and without it "programs of at most 9 bits" has no fixed meaning. Also left out: the probability 0.9, and that no δ reaches beyond 13 bits (finding 10).
* **Answer 7.**
  * Agrees with Section 0: the class of functions, b ≥ K known, 30·L·(b ln 2 + ln(1/δ))/ε, (b ln 2 + ln(1/δ))/ε, 1 − 3δ, "with certainty", "b below K silent", "a human who varies", "out of reach".
  * Left out: what finding 11 lists.
* **Answer 8.**
  * Agrees with Section 0 in the numbers: L·(log₂(1/π(B)) + 2)/n, and the √ bound "about".
  * Left out:
    * "in expectation", and that the property must be one of the listed tests;
    * the second half of the researcher's objection as Section 0 now states it: at a kind of input that runs meet less often than about once in n rounds, a listed property can still be broken nearly every time the input comes.
  * Without these, "violates a property … at no more than … calls of a run" reads as a bound for every run and every property (finding 12).

## (7) Conventions

The new sentences were read against `research/orchestration/apply-notes.md`, Section 3:

* "of the order of 10⁹ bits": every new occurrence, "with b of the order of 10⁹ bits", is in this form.
* "*What it does not say.*": the label is kept, now on a line of its own after Ab5 and Ab6.
* "the researcher": the name occurs in note.md only in the reference list, as before.
* Labels are cited with their part letters: Ab6(a), Ab6(b), Ab5(b), Ab2(c), Ab2(d), R6(b), V1(a), N7(b), Pr2(a), Pr6(b), S4(i). Whole statements are cited without a letter where the whole is meant (Ab1, Ab5 and Ab6 in Section 3.7).
* "rock" and "whitelist" are defined at their first use in Sections 0, 7.4, 9.5 and test 6.
* "Paper 1 (see References)" is kept in test 2.
* The rule "where a bound in K is a main result, say that it is empty for a person" is now kept for the batch rules in "In short", in answer 7, in test 6 and in the README.
* The rule "other letters stay, unless two meanings meet in one subsection" is broken in two places: μ in Section 12 (finding 20), and b and k in Section 3.3 against test 1 (finding 17). Both are of the WORDING grade.

## Findings with exact old and new text

Grades: WRONG (false as printed), GAP (a hypothesis or limit left out where it changes what a reader takes away), MINOR, WORDING.

1. **GAP. `research/sections/intro.md`, answer 7, third way, "The limits".** Section 0 no longer says that ε is not a bound for one run. The README, test 6, Section 9.5 and Section 7.4 all say it.
   Old: "up to ε·m delivered runs are wrong without a mark, and if most of a batch is refused these can be all that is delivered;"
   New: "up to ε·m delivered runs are wrong without a mark, so that ε is a rate over the batch and not a bound for one run, and if most of a batch is refused these can be all that is delivered;"

2. **MINOR. `research/sections/assumptions.md`, Section 9.5, "Silent failures".**
   (a) For Ab6 the large batch must be drawn from the rehearsed law of tasks, not from "the law of the questions". Test 6 says "the law of the questions, or of the rehearsed tasks".
   Old: "and after a number of questions that is linear in b, a large batch of independent draws from the law of the questions is answered whole, with high probability."
   New: "and after a number of questions that is linear in b, a large batch of independent draws from the law of the questions (Ab5), or of tasks from the rehearsed law (Ab6), is answered whole, with high probability."
   (b) Old: "a small batch, or one from another source than the questions, may be refused entirely;"
   New: "a small batch, or one from another source than the questions or the rehearsed tasks, may be refused entirely;"

3. **MINOR. The hypothesis "a class of functions" of Ab6 is not stated in Sections 9.5 and 10.**
   (a) `research/sections/assumptions.md`, Section 9.5.
   Old: "And for a deterministic human with a known bound b on K there are the batch rules of Section 7.4:"
   New: "And for a deterministic human with a known bound b on K (for Ab6, in a class of functions) there are the batch rules of Section 7.4:"
   (b) `research/sections/assumptions.md`, test 6.
   Old: "Their soundness up to a rate ε is a theorem for a deterministic human and a known bound b on K, the hypothesis under which the soundness of the minimum rule is a theorem as well; what they change is the price."
   New: "Their soundness up to a rate ε is a theorem for a deterministic human and a known bound b on K (for Ab6, in a class of functions), the hypothesis under which the soundness of the minimum rule is a theorem as well; what they change is the price."

4. **MINOR. `research/sections/intro.md`, the guide to a first reading.** The batch part uses K_D, "the best explanation of the data" and "row 2 of the table". These are defined in the paragraph after "Rocks and whitelists" and in the table, which the guide does not name.
   Old: "that part uses the definitions at the head of Section 7, the paragraph \"Rocks and whitelists\" before it and enumeration (N7(b), Section 6.2)."
   New: "that part uses the definitions at the head of Section 7, the paragraph \"Rocks and whitelists\" before it with the table that follows, and enumeration (N7(b), Section 6.2)."

5. **WORDING. `research/sections/shift-abstain.md`: "frozen" is defined in Section 7.4 but used in Ab2(d) and Ab3(c) before that.** Move the definition to the head of Section 7. This is two edits:
   (a) Old: "In this section A is the set of asked inputs, and c denotes constants of the reference machine."
   New: "In this section A is the set of asked inputs, and c denotes constants of the reference machine. A rule is *frozen* when no further question is put to the human, so that the set A no longer grows."
   (b) Old: "Here the two words get an exact sense, which is ours. A rule is *frozen* in this section when no further question is put to the human, so that the set A no longer grows. A frozen rule is a *rock*"
   New: "Here the two words get an exact sense, which is ours. A frozen rule is a *rock*"

6. **WORDING. `research/sections/open.md`, question 8.** "Of different lengths" presupposes the case of runs of exactly L calls, which the note no longer states.
   Old: "and the condition under which Ab5 refuses nothing on a batch of whole runs of different lengths."
   New: "and the condition under which Ab5 refuses nothing on a batch of whole runs of different lengths (for runs of exactly L calls each it is in `proofs/shift-abstain.md`, Remark 7.10(a))."

7. **WORDING. `research/sections/shift-abstain.md`, Ab6(iv).** "The sharper count" refers to a remark that was cut.
   Old: "(67 bits with the sharper count of Theorem 7.11, item 3a)"
   New: "(67 bits with a sharper count of the refused set, Theorem 7.11, item 3a)"

8. **WORDING. `research/sections/intro.md`, answer 7, the heading of the third way.** It says "known in advance", where the bullet, "In short", the README, test 6 and Section 9.5 say "fixed".
   Old: "*On a batch known in advance: silently wrong at a small rate, for tasks from anywhere.*"
   New: "*On a batch fixed in advance: silently wrong at a small rate, for tasks from anywhere.*"

9. **WORDING. `research/sections/intro.md`, the closing of answer 7.** The same "known in advance", and the coins are not mentioned.
   Old: "on batches of tasks known in advance, runs that are the human's own or are refused, up to a small rate of unmarked errors over the batch."
   New: "on batches of tasks fixed in advance with their coins, runs that are the human's own or are refused, up to a small rate of unmarked errors over the batch."

10. **WORDING. `research/sections/intro.md`, "In short".** "Fixed in advance" without saying in advance of what; in R7 the phrase means before the protocol starts.
    Old: "on a batch of tasks from anywhere that is fixed in advance together with the scaffold's random bits,"
    New: "on a batch of tasks from anywhere that is fixed, together with the scaffold's random bits, before any of its runs is delivered,"

11. **MINOR. `README.md`, answer 2.** The hypothesis that the language is fixed in advance, and the ceiling of 13 bits, are missing.
    Old: "That is not far: for n = 10⁵, L = 10 and δ = 0.1 it covers, all at once, the regions that programs of at most 9 bits decide."
    New: "That is not far: for n = 10⁵, L = 10 and δ = 0.1 it covers, all at once and with probability 0.9, the regions that programs of at most 9 bits decide, in a prefix-free language fixed before the protocol starts; at no probability does it reach beyond 13 bits."

12. **MINOR. `README.md`, answer 7.** Three limits of Section 0 are missing.
    Old: "If b is below K the errors are silent."
    New: "If b is below K the errors are silent, and the data cannot confirm that b is large enough. A small batch, or tasks for which the rehearsal did not prepare, can be refused entirely; the batch must be fixed together with the scaffold's random bits, and every run must be computable in advance, without side effects."

13. **MINOR. `README.md`, answer 8.** "In expectation" and "listed" are missing.
    Old: "and after rehearsal violates a property that the human always keeps at no more than L·(log₂(1/π(B)) + 2)/n calls of a run."
    New: "and after rehearsal violates a listed property that the human always keeps at no more than L·(log₂(1/π(B)) + 2)/n calls of a run, in expectation."

14. **MINOR. `README.md`, answer 8, the objection.** It lacks the second half that Section 0 now has.
    Old: "And the researcher's objection to the idea stands: properties that held so far can contradict one another at a new input."
    New: "And the researcher's objection to the idea stands: properties that held so far can contradict one another at a new input, and at a kind of input that runs meet less often than about once in n rounds a listed property can still be broken nearly every time the input comes."

15. **MINOR. `proofs/assumptions.md`, O5, the paragraph "*After the second reading*".** It says that the objection points to test 6. Since the commit, it points to Section 7.4, and its sentences no longer state where the refusals lie. This is a dated record, so I propose an addition rather than a rewrite.
    Old: "stand in the note's paragraph on test 6, to which the objection now points."
    New: "stand in the note's paragraph on test 6, to which the objection then pointed. (After the last reading of the note, `verification/final-reader.md`, FR4: the objection now points to Section 7.4; its sentences no longer say where the refusals lie, and they add that after a number of questions linear in b a large batch from the law of the questions is answered whole, that a small batch or one from elsewhere may be refused entirely, that the errors are silent if b is below K, and that nothing is proved for a human who varies.)"

16. **MINOR. `verification/README.md`, the paragraph on Theorem Ab6.** Section 0 no longer says that the bound of Ab6(b) is on the set refused for a given batch.
    Old: "Section 0 and the note's text of Ab6 now say this."
    New: "The note's text of Ab6 now says this, and Section 0 says that a small batch can be refused entirely."

17. **WORDING. `research/sections/intro.md`, answer 7, second way.** "The smaller set" (the top set) and "a smaller plausible set" (a moderate α) mean different things in consecutive sentences.
    Old: "With a smaller plausible set the rule is a *whitelist*:"
    New: "With a moderate α, in either set, the rule is a *whitelist*:"

18. **WORDING. `research/sections/shift-abstain.md`, Section 7.5.** b is the bound on K throughout Section 7, but here it is a coin's bias.
    Old: "kl(a ‖ b) being the divergence in nats between coins of bias a and b"
    New: "kl(p ‖ q) being the divergence in nats between coins of bias p and q"

19. **WORDING. `research/sections/rehearsal-core.md`, Section 3.3, "In bits".** This passage was there before the commit, but answer 2 and test 1 now point to it. It writes b for the number of bits of a program, where test 1 writes k for the same quantity and b is the bound on K in Sections 0, 7, 9 and 10.
    Old: "At most 2^b of its programs have at most b bits. So with probability at least 1 − 2^b·L/n, the deployed run enters no set that a program of at most b bits decides unless a question of an earlier round lay in that set (`proofs/assumptions.md`, Corollary 3.2′). For probability 1 − δ, b may be as large as log₂(δ·n/L):"
    New: "At most 2^k of its programs have at most k bits. So with probability at least 1 − 2^k·L/n, the deployed run enters no set that a program of at most k bits decides unless a question of an earlier round lay in that set (`proofs/assumptions.md`, Corollary 3.2′). For probability 1 − δ, k may be as large as log₂(δ·n/L):"

20. **WORDING. `research/sections/related-work-final.md`, Section 12.** μ is the recovery cost two paragraphs earlier, and it is now also the law of the examples.
    Old: "n labelled examples drawn from a law μ and n unlabelled test inputs"
    New: "n labelled examples drawn from a law μ (the law of the questions of Ab5) and n unlabelled test inputs"

21. **WORDING. `research/sections/property-batch.md`, Pr2(a).** After the move, "C(R)" (the complexity) stands one sentence before "C_R" (the constant 2^(K(R)+c)), and K(R) then names the complexity again.
    Old: "a property is kept with probability at least 2^(−C(R)), C(R) being the complexity of the property, in this reading:"
    New: "a property is kept with probability at least 2^(−C(R)), C(R) being the complexity of the property (written K(R) below, and not to be confused with the constant C_R), in this reading:"

## What was not checked

* No statement was re-proved, and no number was recomputed. The arithmetic of the (*) replacements of `final-reader.md` is the subject of `final-edits-check.md`. That covers 1 − 3δ, "about thirty times", 31 and 67 bits, and the guard on an internal variable in test 1. I compared only constants between places: 30 against 2·14.8, and 1 − 3δ against 1 − 2δ and 1 − δ.
* The sections of note.md not listed under "What was read" were not read: Sections 3.1, 3.2, 3.5 beyond V1, 3.6, 4, 5, 8.1 to 8.3, 8.5, 8.7, 11 and the reference list. A pointer from one of them to a changed passage would not have been seen, except where the searches under (2) and (3) found it.
* The proof files were read only at the places named under "What was read". Whether their other sections cite the note's present wording correctly was checked only by the searches under (2).
* The orchestration scripts, `patches.py` and the other files of `research/orchestration/` were not read, beyond the fact that `assemble.py` reproduces note.md.
* Whether the reader's replacements were applied word for word was not checked as such. The task said that several were reworded, and I checked the reworded sentences for consistency, not for agreement with `final-reader.md`.
* How the note renders in a particular Markdown viewer was not checked. Only the source structure was: blank lines, headings, table rows and list indentation.
