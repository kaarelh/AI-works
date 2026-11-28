# The last edits as applied: the text of commit 1a959324 compared with the two reports of step 10

Role: a last reader who compares. Object: the findings E1 to E16 of `verification/final-edits-check.md` and the 21 numbered findings (24 edits) of `verification/final-edits-consistency.md`, and what commit 1a959324 (parent 2b625950) did with them in `research/sections/`, `README.md`, `proofs/assumptions.md` and `verification/README.md`.

Method. For every finding I looked up the sentence as it now stands and compared it, by a script and then by eye, with the text that the report proposed. Every sentence that differs from a proposal, every sentence that joins two proposals, and every sentence of the commit that no report proposed, I checked against the proof files. I rebuilt the note and compared it with `note.md`, and I read the note around each changed passage. Last, I compared what `verification/README.md` says about the two reports with the reports. Grades are those of the two reports: WRONG (false as it stands), GAP (something that the text or the record needs is missing), MINOR (a little more or less than is proved, or a place that does not hold all that a pointer promises), WORDING (no error of content). CORRECT is the verdict for a sentence that is true and says no more than is proved.

I changed no file of the project. The only file that I wrote in the project is this report. My scripts are in `/tmp/claude-0/-home-user-AI-works/45ab58da-204e-5042-9d88-71bbd9750f58/scratchpad/lastcompare/`; the one that computes something is printed at the end of part (2) with its output, because that directory will not last.

## Summary

1. **Every finding of both reports was applied.** The table of part (1) has 40 rows: the 16 findings of the first report and the 24 edits of the 21 findings of the second. 24 stand word for word as proposed. 4 stand in other words (E4, E8, E10 and finding 20). 12 are merged. None was left out. Eight sentences had a proposal from each report: for four of them the lead took the text of the first report, which was the fuller one, and for four the lead joined the two texts.
2. **No sentence that differs from the reports, and no sentence that the lead added without a report, is false.** Part (2) has 15 such passages, and with them the six sentences that the task names, (a) to (f), three of which are among the 15. The three numbers of item (iv) after Ab6 are right: b ≤ 31.745 with the price of Corollary 7.12, b ≤ 67.813 with the bound of item 3a of Theorem 7.11, and K = 1442.7 for R1. The parenthesis on enumeration in Section 9.5 says what Proposition 7.5(2), Proposition 6.1(3) and Corollary 3.6(b) of `proofs/shift-abstain.md` prove.
3. **Four findings in the note, none on a theorem (F1 to F4).**
   * In the two corrected sentences on rocks (Sections 9.5 and 7.4), "the minimum rule" stands for the minimum rule over the ratio set. The radius of about K is proved for that set only (Ab2(c); Theorem 5.3). For the top set, which Ab2 also offers and for which soundness is a theorem under the same parameter, the proof file gives a radius that depends on the largest posterior weight. The sentence of Section 9.5 also lacks the class for which the statement is proved (F1, MINOR; F2, WORDING).
   * Test 1 now says that the bound holds for a variable "picked among them as one that never fired in the data". Four sentences later an older sentence says that the statement is false "for a property chosen with the data in view" and that such properties are covered only by R1. Both are meant rightly, and read together they contradict each other (F3, MINOR).
   * "In short" points to Section 7.5 for the weaker form of the rule that aborts. Section 7.5 has that form for asked rounds. The form for the runs of the rehearsed computation, which is what the sentence is about, is in the proof file only (Proposition 4.7) (F4, MINOR).
4. **Three findings in `proofs/assumptions.md` (F5 to F7).** The paragraph that E10 added after Corollary 3.2′ says that the guard on an internal variable is covered up to k bits. Section 5 of the same file still says, in its paragraph on test 1, that this guard "is covered only by R1, at the price K" (F5, GAP in the record). The head of the new paragraph says that its second remark was "checked by exact enumeration" in the first report. That report enumerated the bound for single sets, and for one family against a bound that equals 1. I made the enumeration for the second remark (part (2), script, part B): in all 27 cases a set that is picked with the data in view is met with a probability above the bound L/n for one set, and in none above the bound for the family (F6, MINOR). A sentence of the addition to O5 is loose about test 6 (F7, WORDING).
5. **The rebuilt note.** A copy assembled from the present sources is identical, byte for byte, to `note.md`. The commit changed 19 lines of the note. No heading, table, list, bracket or sentence is broken, no word is doubled, and every pointer that the commit added leads to a place that exists.
6. **The record in `verification/README.md`.** I checked 18 claims that the section "The last reading" makes about the two reports of step 10. Seventeen are accurate; two of these are right in their count and not in how they group the findings (F9, F10). One is not accurate: the first report did not examine "the four inferences that the last reader had marked as its own and eight more of the lead's". Of its twelve inferences the reader had marked two as its own; three more are sentences that the lead had reworded; seven are replacements that the reader had proposed without a mark (F8, MINOR). The paragraph on step 9 says that the reader marked four replacements, where its report marks five (F11). The paragraph "The last comparison" is still a placeholder (F12).
7. **Two things for whoever uses the record.** Since the findings were applied, `verification/code/final-edits_check.py` stops in its last part with an assertion error, because that part counts the sentences that were to be replaced; its parts 1 to 9 print exactly what the saved output has. And `final-edits-consistency.md` counts "2 GAP, 8 MINOR" in its summary where its list has 1 GAP and 9 MINOR, and twelve references in its body give a finding another number than the list at its end does (F13).

In all there are 13 findings: none WRONG, 2 GAP (both in the record), 5 MINOR and 6 WORDING.

## What was read and run

Read in full: `verification/final-edits-consistency.md`; `verification/final-edits-check.md`, with its script as it is saved in `verification/code/final-edits_check.py` and the saved output (the copy of the script that the report prints I did not compare with the saved file); `verification/README.md`; `README.md`; `research/orchestration/assemble.py` and `patches.py`.

The commit: the difference between 2b625950 and 1a959324 for `research/sections/`, `README.md`, `proofs/assumptions.md` and `verification/README.md`, every hunk, first as a difference of words and then each changed line in full as it now stands; and the difference of `note.md` between the same two commits.

Read in the note (`note.md`, line numbers of the present file): Section 0 (lines 7 to 48); the end of Section 3.2 and Sections 3.3 to 3.6 (lines 160 to 226); Section 3.7 up to the paragraph on memory from one question to the next (lines 228 to 236); the head of Section 5.1 and the place of R6(c); Section 6.2 (lines 558 to 572); Section 7 in full (lines 574 to 712); Pr2(a) (line 833); the bullet "Silent failures" of Section 9.5 (line 982); tests 1 and 6 (lines 1006 and 1016); the paragraph of Section 12 on open systems and abstention (line 1058); question 8 of Section 13 (line 1082).

Read in the proof files. `proofs/shift-abstain.md`: the statement of Theorem 3.3; Corollary 3.6 with its proof; in Section 4, Theorems 4.1 and 4.4 with their proofs, Proposition 4.7 with its proof and the remark after it, and the statements of the other results; Section 5 up to the paragraph after Corollary 5.5 (every statement, the paragraph "Which set", and the proofs of Proposition 5.2 and Theorem 5.3); Proposition 6.1 with its proof; all of Section 7 (Proposition 7.1 to Remark 7.13: every statement and remark, and the proofs of Proposition 7.5, of Theorem 7.6, items 1 to 4 and 3a, and of Theorem 7.11, items 1 to 4 and 3a). `proofs/assumptions.md`: Remark 1.1a; the head of Section 2.3 and the statement of Proposition 2.5; Section 3.1 from Definition 3.1 to Example 3.2b, with the proofs of Theorem 3.2(a) and of Corollary 3.2′ and the new paragraph "Two remarks on the family"; Section 5 (the table and the paragraphs on tests 1 and 6; the other paragraphs I read through and did not check); in Section 8 the head, the row of O5, and O5 with the two paragraphs that follow it. `proofs/property-batch.md`: Section 4.1, Theorem 4.2 with its proof, the paragraph "Where it comes from", Corollary 4.3 with its proof, and the head of Remark 4.4. `proofs/rehearsal-core.md`: the paragraph "In bits" after Proposition 5.6, and nothing else.

Read elsewhere, for single questions: in `verification/final-reader.md` the head, FR2, FR3, FR4, FR12(a) to (c), the replacement of FR14 with its note, the single replacements behind inferences (e), (f), (i), (j), (k) and (l), and every place where a replacement is marked (\*); in `verification/shift-abstain-referee-round.md` one remark (line 163); in `research/orchestration/last-edits-check.js` the two lines that gave the checker of step 10 the list of inferences; the notes for the lead at the end of `research/sections/shift-abstain.md`; the section source `assumptions.md` as it stood at commits d75e9f74 and 2b625950, for the bullet "Silent failures" and for tests 1 and 6.

Run. Git was used to read only (`git diff`, `git show`, `git log`, `git status`). The working files of the project are those of commit 1a959324, with no change. The scripts, all in the scratch directory named above:

1. `wdiff.py` prints the difference of two commits word by word.
2. `classify.py` counts, for every finding of the two reports, how often its old text and its new text occur in the named file and in `note.md`. Every old text of a replacement occurs 0 times. The two sentences that E10 and E16 only add to occur once each.
3. The rebuild. `research/sections` and `research/orchestration` were copied to `rebuild/research/` and `python3 research/orchestration/assemble.py` was run there. Part (3) has the result.
4. `notecheck.py` and `othercheck.py` make the mechanical checks of part (3).
5. `checks.py` recomputes the numbers of item (iv) after Ab6 and of Section 3.3, and enumerates Protocol R exactly on a small scaffold for the second of the "Two remarks on the family" (6 seconds). It is printed at the end of part (2).
6. `verification/code/final-edits_check.py` was run once more, with its output sent to the scratch directory. It reads the project and writes nothing. Parts 1 to 9 print line for line what `final-edits_check.out` has. In part 10 fourteen of the sixteen sentences now occur 0 times, as they must after their replacement, and the script ends with `AssertionError`.
7. `myfindings.py` checks that each old text of the findings F1 to F13 below occurs exactly once in the named file, and that no proposed text is there already.

## (1) The table of findings

One row for each finding of `final-edits-check.md`, and one for each of the 24 edits of `final-edits-consistency.md` (its findings 2, 3 and 5 have two edits each). "Source" gives the file and its line, and the line of `note.md` where the text is part of the note. Section sources are in `research/sections/`. AS PROPOSED means that the new text of the report occurs in the file exactly once, character for character.

### `final-edits-check.md`

| no. | grade there | source (line); `note.md` | class | remark |
|---|---|---|---|---|
| E1 | WRONG | `shift-abstain.md` (137); 658 | APPLIED AS PROPOSED | The report also named the sentence of Section 9.5 with the same generalisation and gave no text for it. The lead corrected it in the lead's own words: part (2), no. 12 and 13. |
| E2 | MINOR | `assumptions.md` (190); 1016 | MERGED WITH 3(b) of the other report | The two sentences of E2 word for word, with the parenthesis of 3(b) after "a known bound b on K". |
| E3 | MINOR | `assumptions.md` (154); 982 | APPLIED AS PROPOSED | It answers 2(a) of the other report as well. |
| E4 | MINOR | `assumptions.md` (180); 1006 | APPLIED WITH OTHER WORDS | Both texts below. |
| E5 | MINOR | `shift-abstain.md` (159); 680 | APPLIED AS PROPOSED | |
| E6 | MINOR | `README.md` (15) | MERGED WITH 11 of the other report | The sentence of E6 word for word, and after a semicolon the last clause of 11, with "this" for "it". |
| E7 | MINOR | `README.md` (20) | APPLIED AS PROPOSED | |
| E8 | GAP | `shift-abstain.md` (183); 704 | APPLIED WITH OTHER WORDS | One change of punctuation: "whole number. With this bound" for "whole number; with this bound". It answers 7 of the other report as well. |
| E9 | GAP | `open.md` (19); 1082 | APPLIED AS PROPOSED | It answers 6 of the other report as well. The second way that the report offered, a sentence put back into item (iii) after Ab5, was not taken. |
| E10 | GAP | `proofs/assumptions.md` (472) | APPLIED WITH OTHER WORDS | From "First," to the end word for word. The head is the lead's, and the addition is a paragraph of its own, where the report appended it to the paragraph before. Both heads below; F6. |
| E11 | WORDING | `intro.md` (5); 11 | APPLIED AS PROPOSED | F4 is on its pointer. |
| E12 | WORDING | `intro.md` (29); 35 | APPLIED AS PROPOSED | It answers 17 of the other report as well. |
| E13 | WORDING | `assumptions.md` (15); 236 | APPLIED AS PROPOSED | |
| E14 | WORDING | `proofs/assumptions.md` (162) | APPLIED AS PROPOSED | The two sentences word for word. The report added that the closing sentence of the addition "can now name this check" and gave no text; the lead wrote one (below). |
| E15 | WORDING | `property-batch.md` (63); 833 | MERGED WITH 21 of the other report | The sentence of E15 word for word, with a parenthesis after "the complexity of the property" that is 21's in other words. |
| E16 | GAP (record) | `proofs/assumptions.md` (922) | MERGED WITH 15 of the other report | In other words. The three texts below. |

### `final-edits-consistency.md`

The numbers are those of the list "Findings with exact old and new text" at the end of that report. Its body names some findings by other numbers (part (4), F13).

| no. | grade there | source (line); `note.md` | class | remark |
|---|---|---|---|---|
| 1 | GAP | `intro.md` (30); 36 | APPLIED AS PROPOSED | |
| 2(a) | MINOR | `assumptions.md` (154); 982 | MERGED WITH E3 | The text of E3 was taken. It has what 2(a) asked for, and "independent" and "with fresh coins" besides. |
| 2(b) | MINOR | `assumptions.md` (154); 982 | APPLIED AS PROPOSED | |
| 3(a) | MINOR | `assumptions.md` (154); 982 | APPLIED AS PROPOSED | |
| 3(b) | MINOR | `assumptions.md` (190); 1016 | MERGED WITH E2 | Its parenthesis "(for Ab6, in a class of functions)" stands word for word; the end of the sentence is E2's. |
| 4 | MINOR | `intro.md` (42); 48 | APPLIED AS PROPOSED | |
| 5(a) | WORDING | `shift-abstain.md` (55); 576 | APPLIED AS PROPOSED | |
| 5(b) | WORDING | `shift-abstain.md` (120); 641 | APPLIED AS PROPOSED | |
| 6 | WORDING | `open.md` (19); 1082 | MERGED WITH E9 | The text of E9 was taken. It names the same remark and states the conditions. |
| 7 | WORDING | `shift-abstain.md` (183); 704 | MERGED WITH E8 | The text of E8 was taken. The parenthesis that 7 reworded is gone, and the count is stated. |
| 8 | WORDING | `intro.md` (30); 36 | APPLIED AS PROPOSED | |
| 9 | WORDING | `intro.md` (32); 38 | APPLIED AS PROPOSED | |
| 10 | WORDING | `intro.md` (5); 11 | APPLIED AS PROPOSED | |
| 11 | MINOR | `README.md` (15) | MERGED WITH E6 | Of its text the last clause stands, "at no probability does this reach beyond 13 bits". The rest is E6's, which has the probability and the prefix-free language in other words. |
| 12 | MINOR | `README.md` (20) | APPLIED AS PROPOSED | |
| 13 | MINOR | `README.md` (21) | APPLIED AS PROPOSED | |
| 14 | MINOR | `README.md` (21) | APPLIED AS PROPOSED | |
| 15 | MINOR | `proofs/assumptions.md` (922) | MERGED WITH E16 | Its first change, "then pointed" for "now points", word for word. Its parenthesis was joined with the addition of E16. |
| 16 | MINOR | `verification/README.md` (30) | APPLIED AS PROPOSED | |
| 17 | WORDING | `intro.md` (29); 35 | MERGED WITH E12 | The text of E12 was taken. |
| 18 | WORDING | `shift-abstain.md` (191); 712 | APPLIED AS PROPOSED | Section 8.2 already writes kl(p ‖ q) for the same divergence (line 732). |
| 19 | WORDING | `rehearsal-core.md` (79); 174 | APPLIED AS PROPOSED | Part (2), (f). |
| 20 | WORDING | `related-work-final.md` (15); 1058 | APPLIED WITH OTHER WORDS | The letter was removed in three places, where the report proposed to explain it in one. Both texts below. |
| 21 | WORDING | `property-batch.md` (63); 833 | MERGED WITH E15 | In other words. Both texts below. |

Counts. First report: 9 as proposed (E1, E3, E5, E7, E9, E11, E12, E13, E14), 3 with other words (E4, E8, E10), 4 merged (E2, E6, E15, E16). Second report: 15 as proposed, 1 with other words (20), 8 merged (2(a), 3(b), 6, 7, 11, 15, 17, 21). Together: 24, 4, 12, and none that was not applied.

### The texts that differ, side by side

**E4, test 1.** Proposed:

> So the bound covers, to the same number of bits, a property of inputs that is simple only given the human. The guard on an internal variable of the researcher's notes is such a property when the program whose variable it is, is the human's own and the variable is determined by the input; and since the bound is for all descriptions of at most k bits at once, it holds also for a variable that is picked among them as one that never fired in the data. It does not cover a guard on a variable of a program that was itself chosen with the data in view.

As it stands:

> So the bound covers, to the same number of bits, properties of inputs that are simple only given the human. The guard on an internal variable of the researcher's notes is such a property if the variable is one of the human's own program and is determined by the input. Since the bound holds for all descriptions of at most k bits at once, it holds also for a variable that is picked among them as one that never fired in the data. It does not cover a variable of a program that was itself chosen with the data in view.

The sentence before these ("The language may be any that is fixed …") is unchanged in both.

**E8, item (iv) after Ab6.** Proposed: "… when 1/ε is a whole number; with this bound the price is 2L·⌈1/ε⌉·(b ln 2 + ln(1/δ))/ε′ rounds, and a working life pays for 67 bits: Theorem 7.11, item 3a.)" As it stands: "… when 1/ε is a whole number. With this bound the price is 2L·⌈1/ε⌉·(b ln 2 + ln(1/δ))/ε′ rounds, and a working life pays for 67 bits: Theorem 7.11, item 3a.)" Nothing else differs.

**E10, the head of the addition after Corollary 3.2′.** Proposed, appended to the paragraph that ends "but some property of that size will be.":

> (Added after the last reading of the note; `verification/final-reader.md`, FR14, and `verification/final-edits-check.md`, E4 and E10.) Two remarks on the family. First, …

As it stands, a paragraph of its own:

> *Two remarks on the family* (added after the last reading of the note; `verification/final-reader.md`, FR14, and `verification/final-edits-check.md`, E4 and E10, where the second remark is derived and checked by exact enumeration). First, …

**E14, the closing sentence of the addition to Remark 1.1a** (no text was proposed). Before: "This addition has been seen by the reader who proposed it and by the lead only." As it stands:

> This addition was proposed by the last reader of the note and examined by one further checker (`verification/final-edits-check.md`, inference (a) and E13, E14), who found each named statement to be for a deterministic human only and the sentence on the certificate to be what Section 2.3 supports.

**E16 and 15, `proofs/assumptions.md`, O5.** E16 proposed to add, after "the second reader named this repetition.":

> (After the last reading of the note; `verification/final-reader.md`, FR1 to FR4.) The lead has since rewritten both passages. The bullet of Section 9.5 now gives the second claim of (b) in the place of the first (after a number of questions that is linear in b a large batch of independent draws is answered whole, with high probability), adds the limits for a small batch and a batch from elsewhere, for a b below K and for a human who varies, and points to Section 7.4 for the statements. Test 6 was shortened to the same statements. Where this file quotes the note's sentences for test 6 and for this objection, the quotations are those of the version before that reading.

Finding 15 proposed "to which the objection then pointed." for "to which the objection now points.", followed by:

> (After the last reading of the note, `verification/final-reader.md`, FR4: the objection now points to Section 7.4; its sentences no longer say where the refusals lie, and they add that after a number of questions linear in b a large batch from the law of the questions is answered whole, that a small batch or one from elsewhere may be refused entirely, that the errors are silent if b is below K, and that nothing is proved for a human who varies.)

As it stands, "then pointed" is in, and after "the second reader named this repetition." the file has:

> (After the last reading of the note; `verification/final-reader.md`, FR1 to FR4.) The lead has since rewritten both passages. The bullet of Section 9.5 now points to Section 7.4 for the statements. It no longer says where the refusals lie; it gives the second claim of (b) in its place (after a number of questions that is linear in b, a large batch of independent draws from the law of the questions, or of independent tasks from the rehearsed law with fresh coins, is answered whole, with high probability), and it adds the limits for a small batch and a batch from elsewhere, for a b below K and for a human who varies. Test 6 was shortened to the same statements. Where this file quotes the note's sentences for test 6 and for this objection, the quotations are those of the version before that reading.

**E6 and 11, README, answer 2.** E6: "That is not far: for n = 10⁵ and L = 10, with probability at least 0.9 no region that a program of at most 9 bits decides is entered unasked, the programs being those of a prefix-free language fixed in advance." Finding 11: "That is not far: for n = 10⁵, L = 10 and δ = 0.1 it covers, all at once and with probability 0.9, the regions that programs of at most 9 bits decide, in a prefix-free language fixed before the protocol starts; at no probability does it reach beyond 13 bits." As it stands:

> That is not far: for n = 10⁵ and L = 10, with probability at least 0.9 no region that a program of at most 9 bits decides is entered unasked, the programs being those of a prefix-free language fixed in advance; at no probability does this reach beyond 13 bits.

**20, Section 12.** Proposed: "n labelled examples drawn from a law μ (the law of the questions of Ab5) and n unlabelled test inputs". As it stands: "n labelled examples drawn from a law on inputs and n unlabelled test inputs", and two sentences later "it rejects a fresh sample from that law" and "an input drawn from that law", where the text had "from μ" twice.

**21 and E15, Pr2(a).** Finding 21 proposed the parenthesis "(written K(R) below, and not to be confused with the constant C_R)". As it stands, inside the sentence of E15: "(written K(R) below; the constant C_R is another quantity)".

**The sentence of Section 9.5 that E1 named without a text.** Before: "With a parameter that makes their soundness a theorem they are *rocks*, in the researcher's word rules that are safe because they refuse whatever is new: they refuse every unasked input that a test of fewer than about K bits separates from the asked ones." As it stands:

> With a parameter that makes their soundness a theorem for all data, the threshold rule, the minimum rule and the novelty rule are *rocks*, in the researcher's word rules that are safe because they refuse whatever is new: they refuse every unasked input that a test of fewer than about K bits separates from the asked ones. (Enumeration with a known bound b ≥ K is sound as well, and what it must refuse shrinks as the data single out the human; it pays in questions, up to 2^b − 1 of them.)

## (2) Sentences that differ from the reports or are in no report

Numbers of statements are those of `proofs/shift-abstain.md` unless a file is named. The letters (a) to (f) are those of the task.

| no. | passage | how it came about | verdict | checked against |
|---|---|---|---|---|
| 1 | Test 1 of Section 10, the four sentences on the guard on an internal variable | E4 in other words | CORRECT | `proofs/assumptions.md`: Theorem 3.2(a) with its proof, Corollary 3.2′, the paragraph "Two remarks on the family"; my enumeration (script, part B) |
| 2 | (a) Item (iv) after Ab6, the parenthesis on the bound ⌈1/ε⌉·γ_Π | E8 with a full stop for a semicolon | CORRECT | Theorem 7.11, items 3 and 3a with their proofs; Corollary 7.12; recomputed (script, part A) |
| 3 | `proofs/assumptions.md`, the paragraph "Two remarks on the family" | E10: the body as proposed, the head in the lead's words | body CORRECT; head MINOR (F6) | Corollary 3.2′; `final-edits-check.md`, inference (b), E10 and part 9 of its script; my enumeration |
| 4 | Section 12, three places in the account of Goldwasser, Kalai, Kalai and Montasser | finding 20 in other words | CORRECT | the text before the commit; Remark 7.8(i), the proof file's account of the source |
| 5 | (e) Test 6, "Their soundness … is exponential." | E2 joined with 3(b) | CORRECT | Theorem 7.6, item 1, and Setting 7.6; Theorem 7.11, item 1, and Setting 7.11; Proposition 5.2(c) and Theorem 5.1; Theorem 5.6(a) as Remark 7.8(ii) reads it; Corollaries 7.7 and 7.12 |
| 6 | Section 9.5, "a large batch of independent draws … (Ab5), or of independent tasks … (Ab6)" | E3, which covers 2(a) | CORRECT | Theorem 7.6, item 4; Theorem 7.11, item 4; Remark 7.13(vi) |
| 7 | README, answer 2 | E6 joined with 11 | CORRECT | Corollary 3.2′ of `proofs/assumptions.md`; "In bits" in `proofs/rehearsal-core.md`; recomputed |
| 8 | Section 13, question 8, the parenthesis | E9, which covers 6 | CORRECT | Remark 7.10(a), the paragraphs "Item 4 for a batch of runs" and "Runs of different lengths" |
| 9 | Section 0, answer 7, "With a plausible set of either kind …" | E12, which covers 17 | CORRECT | Proposition 5.2(a) to (c); Theorem 5.3(b); Corollary 5.5 and the paragraph after it |
| 10 | (d) Pr2(a), "For all programs the statement below proves, by its last consequence, …" | E15 joined with 21 | CORRECT | `proofs/property-batch.md`: Theorem 4.2, Corollary 4.3(c) with its proof, "Where it comes from", Remark 4.4 (its head) |
| 11 | `proofs/assumptions.md`, O5, the addition | E16 joined with 15 | CORRECT, but for one sentence (F7, WORDING) | the bullet "Silent failures" and test 6 as they stood at d75e9f74, at 2b625950 and now |
| 12 | Section 9.5, "With a parameter … the threshold rule, the minimum rule and the novelty rule are *rocks* …" | the lead's own correction; E1 named the sentence and gave no text | MINOR (F1) | Proposition 7.5(3) to (5); Theorem 5.3(a), (c), (d); the paragraph "Which set" after Proposition 5.2; "Which are rocks" |
| 13 | Section 9.5, "(Enumeration with a known bound b ≥ K is sound as well, …)" | the lead's own, in no report | CORRECT | Proposition 7.5(0) and (2) with the proof; "Which are rocks"; Proposition 6.1(3); Corollary 3.6(b); N7(b) |
| 14 | `proofs/assumptions.md`, Remark 1.1a, the closing sentence | the lead's own; E14 asked for it without a text | CORRECT | `final-edits-check.md`, inference (a), E13, E14; Section 2.3 and Proposition 2.5 of the proof file |
| 15 | The dated note at the head of the notes for the lead in `research/sections/shift-abstain.md` (not text of the note) | the lead's own | CORRECT | the differences d75e9f74 to 4ba0bf99 and 2b625950 to 1a959324; the notes below it; `assemble.py` |
| 16 | (b) Item (iv) after Ab5, "The data cannot confirm the bound, unless …" | E5 as proposed | CORRECT | Setting 7.6; Theorem 7.6, item 1; Remark 7.8(iii); the argument below |
| 17 | (c) "In short", "the first only in a weaker form, … (Section 7.5)" | E11 as proposed | the sentence CORRECT; its pointer MINOR (F4) | Proposition 4.7 with its proof and the remark after it; Section 12.3 of the proof file; Section 7.5 of the note |
| 18 | (f) Section 3.3, "In bits", the letter k | finding 19 as proposed | CORRECT | the paragraph itself; Section 0, answer 2; test 1; Corollary 3.2′; "In bits" in `proofs/rehearsal-core.md` |

Three more passages came up while I checked these. They are not sentences that the commit wrote, and each has a finding: the sentence of Section 7.4 that is E1's text (F2), an older sentence of test 1 (F3), and a sentence of Section 5 of `proofs/assumptions.md` (F5).

### The six sentences that the task names

**(a) Item (iv) after Ab6.** Item 3a of Theorem 7.11 says that on the event 𝓔_Π of item 3, for every batch of tasks, (D₀ × λ)(R) ≤ u(h) + Σ_{t≤T} u(c_t) < (T + 1)·γ_Π ≤ ⌈1/ε⌉·γ_Π < 2γ_Π/ε, and "It is half of that bound when 1/ε is an integer, and never more than it." I followed the proof: if the run of c differs from that of h, one of the two differs from the human's, so R lies in the union of the T + 1 sets U(h), U(c_1), …, U(c_T); on 𝓔_Π each has probability below γ_Π; and T is a whole number below 1/ε, so T + 1 ≤ ⌈1/ε⌉. So "the refused tasks lie even in a set of probability below ⌈1/ε⌉·γ_Π" is what is proved, with "below" in the strict sense. "On the event of (b)" is right: the first claim of (b) and item 3a hold on the same event, the one of probability at least 1 − 2δ over the rehearsal on which every member of V has an unfaithful run with probability below γ_Π. The price: ⌈1/ε⌉·γ_Π ≤ ε′ with γ_Π = 2L·(b ln 2 + ln(1/δ))/n is n ≥ 2L·⌈1/ε⌉·(b ln 2 + ln(1/δ))/ε′, which is the last sentence of Corollary 7.12. With L = 10, ε = ε′ = 0.1 and δ = 0.05 this is n ≥ 2000·(b ln 2 + ln 20), and n = 10⁵ gives b ≤ (50 − 2.9957)/0.6931 = 67.813: 98,873 rounds for 67 bits, 100,259 for 68. So "67 bits" is right. The two other numbers of the item: 4L·(b ln 2 + ln(1/δ))/(ε·ε′) = 4000·(b ln 2 + ln 20) ≤ 10⁵ gives b ≤ 31.745 (97,933 rounds for 31 bits, 100,706 for 32), and L·K ln 2/n ≤ 0.1 gives K ≤ 1442.7. The ratio of ⌈1/ε⌉·γ_Π to 2γ_Π/ε is ⌈1/ε⌉·ε/2: exactly 1/2 when 1/ε is a whole number, and below 1 for all 1000 values of ε on a grid in (0, 1] (script, part A). CORRECT.

**(b) Item (iv) after Ab5.** In the setting of Ab5 the human is a function of the class, and the bound is right for a human g when g answers as some function of the class of weight at least 2^(−b) does; that is what the rule needs, because then the human's answers are those of a member of V. The data are compatible with exactly the functions of the class that fit them. So they confirm the bound if and only if it is right for every function that fits them, which is the condition of the sentence; and they refute it if and only if it is right for none, that is, when no function of weight at least 2^(−b) fits. Between the two cases the data do not decide: the questions of Ab5 are drawn from μ whatever the human is, so two functions that fit give the data the same probability. (For a rehearsal the first report enumerated this, part 5b of its script.) "Which never happens in the class of all programs" is right: the inputs are strings, so infinitely many different functions fit any finite data, and the members of weight at least 2^(−b) compute at most 2^b functions. The next sentence of the item is Remark 7.8(iii), almost in its words. The remark itself has no sentence on what the data show; that part rests on the argument of the first report (its inference (c) and E5) and on this paragraph. CORRECT. The short form "the data cannot confirm that b is large enough" stands without the exception in answer 7 of Section 0 and of the README, as E5 said it could.

**(c) "In short".** "The first" is the rule that aborts, on the computation that was run in advance: Ab1(b). For a human who varies and who has at every input a preferred answer of probability at least 1 − ε₀, with ε₀ < η < 1/2, Proposition 4.7 ends: "Under Protocol R[Thr_η] the deployed run contains at most L·K ln 2/(n·kl(1 − ε₀ ‖ η)) answers different from the mode in expectation, and is aborted with probability at most L·K ln 2/(n·kl(ε₀ ‖ η))." Its proof takes this from the two counts with Lemma 1.2, as in Theorem 4.4, and the table of Section 12.3 of the proof file records that both verifiers of that part checked the proposition. So the first is proved in a weaker form, and "weaker" is right twice over: the condition ε₀ < η is needed, and the rule then imitates the preferred answer, not the distribution. The sentence is CORRECT. Its pointer is another matter. Section 7.5 of the note gives the two counts over asked rounds, which is the counterpart of Ab1(a), and names Proposition 4.7. The statement for the runs of the rehearsed computation, which is the one that "the first" refers to, is not in the note (F4).

**(d) Pr2(a).** Corollary 4.3(c) of `proofs/property-batch.md`: "The hypotheses that never violate R have posterior weight at least 1/C_R. Hence v_{M_{D_n}}(x) ≤ 1 − 1/C_R for every x ∈ X, seen or not. (A hypothesis that gives no answer does not violate R, …)". It holds under the hypothesis of Theorem 4.2, for "every data set D_n that abides by R and has M(D_n) > 0", and for the class of all programs C_R = 2^(K(R)+c). So at every input, seen or not, the mixture keeps R with probability at least 2^(−K(R)−c): the researcher's 2^(−C(R)) up to the constant c, for data that keep the property, with no answer counted as keeping it. Each of the four qualifications of the sentence is one of these. "Where it comes from" says that this floor "is the first half of a 'result' that the researcher states without proof". "By its last consequence" is right: the statement in the note ends with two consequences, and the second is the one for every input. The parenthesis is right: K(R) is defined two sentences later as the length of a shortest program that decides R, and C_R = 2^(K(R)+c) is another quantity. CORRECT.

**(e) Test 6.** "A theorem for a deterministic human and a known bound b on K (for Ab6, in a class of functions)": Setting 7.6 asks for a function f ∈ H with K ≤ b known, and Setting 7.11 for a class of functions as well. "The hypothesis under which the soundness of the minimum rule is a theorem as well": with α ≤ w(f) a function f stays in the plausible set with probability 1 (Proposition 5.2(c)), and the rule is then never silently wrong (Theorem 5.1). The minimum rule does not need a class of functions for this, so the parenthesis takes nothing from the clause. "A rate of silent errors over a batch that is fixed in advance stands in the place of no silent error at any input" is the comparison of Remark 7.8(ii), "What the price buys". "The price is linear in b": Corollaries 7.7 and 7.12. "Where the bound proved for the minimum rule is exponential": the bound of Ab2(d), whose third term is L·(2K ln 2 + ln(1/δ))·2^K/n for a top set that is certain to contain the human (α = 2^(−K)); the proof file calls it "an upper bound", and the sentence says "the bound proved", which is exact. CORRECT. One remark: this bound is for the top set, while the rock that the same paragraph of test 6 ascribes to "the minimum rule" is that of the ratio set (see F1).

**(f) Section 3.3, "In bits".** The paragraph had the letter b in five places. All five are k now (2^k, "at most k bits", 2^k·L/n, "at most k bits", "k may be as large as"), and no b is left in it. In Section 3.3 the letter k has no other meaning; Section 3.4 uses k for the number of tolerated faults, in another subsection. Answer 2 of Section 0 uses no letter ("a program of at most log₂(δn/L) bits") and has the same language and the same numbers 9 and 13. Test 1 writes "1 − 2^k·L/n" and "at most k bits", and so does Corollary 3.2′, which the paragraph cites. The numbers: 2⁹·L/n = 0.0512, 2¹⁰·L/n = 0.1024, 2¹³·L/n = 0.8192, 2¹⁴·L/n = 1.6384. CORRECT. The paragraph "In bits" of `proofs/rehearsal-core.md` still writes b; the note does not cite that paragraph, and I make no finding.

### The other passages

**No. 1, test 1.** Corollary 3.2′ is for "every finite family 𝒬 of sets of inputs fixed before the protocol starts", and its second sentence is the form for a prefix-free language of descriptions. Nothing in its proof (Theorem 3.2(a) for each set and the union bound) depends on how a set is described, so a language whose descriptions use the human's own program is covered, provided each description denotes a set of inputs; that is the condition "determined by the input". The second new sentence, "it holds also for a variable that is picked among them as one that never fired in the data", is the uniform reading of the corollary: on its event every description of at most k bits that no question of rounds 1, …, T − 1 met is not met by the deployed run, whichever of them one looks at afterwards. The enumeration of part B shows both sides of this in numbers. Take a family of N sets, and after the data pick the first member, in a fixed order, that no question has met (the script has two more rules of picking; all three look at which inputs were asked). In all 27 cases the deployed run meets the picked set with a probability above L/n (0.196 against 0.125 for four sets and 16 rounds), so the bound for one fixed set does not cover it; and in no case with a probability above that of the event of the corollary, which is at most N·L/n. The last sentence, "It does not cover a variable of a program that was itself chosen with the data in view", says less than the corollary and is right. The lead's wording has the same content as E4's. Two small things of wording, without a finding: "the variable is one of the human's own program" reads as "a variable of the human's own program", and "a variable that is picked among them" picks a variable among descriptions, as E4's own text did. What I do find is that an older sentence of the paragraph now reads against these: F3.

**No. 12 and 13, Section 9.5.** The lead's correction names the three rules for which the radius of about K is proved, as E1 did for Section 7.4, and puts enumeration in a parenthesis. For the threshold rule (η < 2^(−K)) and the novelty rule (r > 2K + c) the sentence is Proposition 7.5(3) and (5). For the minimum rule it is Proposition 7.5(4), which is about the ratio set: "sound if (A_α) holds, which is the case for all data if α ≤ 2^(−K); a rock below complexity log(1/α) − c₁ − c₃". Ab2 has a second plausible set, the top set, and α ≤ w(f) makes soundness a theorem for it as well (Ab2(b)). For that set the proof file gives another radius: Theorem 5.3(a) "holds for the other two sets with log(1/α) replaced by log(w_max(D)/α)" (the paragraph "Which set"), which is about K only if the largest posterior weight is not small. An earlier reader made the same remark on another sentence (`verification/shift-abstain-referee-round.md`: it "applies (c), a statement about the ratio set, to the top-set rule of (d); by Theorem 5.3(a) the top set's radius is log₂(w_max/α) − c, which is about K only if the largest posterior weight is not small"). Since then the note says "Min over the ratio set" in "What it does not say" after Ab2, and answer 7 of Section 0 keeps the two sets apart. The two corrected sentences say "the minimum rule". In Section 7.4 the table with the row "Min, ratio set" stands a few lines above, and the paragraph "Rocks" says "rows 3 to 5"; in Section 9.5 nothing does. The sentence of Section 9.5 also states the rock for every class, where it is proved for classes with patches, such as the programs of total functions; test 6 and answer 7 say "for the class of all programs". That omission is older than the commit. F1 and F2.

The parenthesis has three claims. "Enumeration with a known bound b ≥ K is sound as well": Proposition 6.1(3), "is never wrong", and Proposition 7.5(2), "sound if K ≤ k". "What it must refuse shrinks as the data single out the human": by Proposition 7.5(0) and (2) every rule that is sound for the members within b − K_D bits of the best explanation must refuse every x with sep(x; A) ≤ b − K_D − c₁, and "the forced radius is k − K_D − c: it is about k while the data are few, and it shrinks as the data make the human the best explanation" ("Which are rocks"). The sentence says "shrinks" and not "vanishes", which is right, because for b above K the radius falls to b − K only. "It pays in questions, up to 2^b − 1 of them": Proposition 6.1(3), "asks at most 2^k − 1 questions on every sequence", by the count that each question refutes a kept member other than the human; Corollary 3.6(b)(ii) and N7(b) say the same. (Theorem 3.3, which the note cites for N7 together with Corollary 3.6, is the lower bound for thresholds, N7(a); the count 2^b − 1 is not in it. I read its statement only.) CORRECT.

**No. 3, the head of "Two remarks on the family".** The body is E10's and is right: the first remark is the reading of the corollary given under no. 1, the second follows from the definition of its event, and the last two sentences are what the two remarks give for the guard F3. The head says that in `final-edits-check.md` "the second remark is derived and checked by exact enumeration". The report derives both remarks (inference (b), with its "Second point"). What it enumerates is Theorem 3.2(a): the probability for each of the seven non-empty sets of a scaffold with three inputs, for three humans, against L/n (part 9 of its script). For a family the same part prints one number for each human, the probability for the three singletons together, against a bound that it prints as 1.0000. That is no check of the second remark. E10 itself said: "The addition below has been derived by me and checked as described under (b); nobody else has seen it." I checked both remarks against the corollary and made the enumeration for the second (script, part B). F6.

**No. 11, O5.** Every statement of the joined text agrees with the note. The bullet of Section 9.5 pointed to test 6 at d75e9f74 and points to Section 7.4 now. It no longer has the first claim of (b), and it has the second, which the parenthesis quotes without the labels "(Ab5)" and "(Ab6)". The limits for a small batch, for a batch from elsewhere, for b below K and for a human who varies were not in the bullet at d75e9f74 and are in it now. One sentence, which E16 proposed and the lead kept, is loose: "Test 6 was shortened to the same statements." Test 6 was shortened, and it has the statements and the limits of the bullet. It also still says where the refusals lie ("what it refuses for a batch lies in a set of small probability under the law of the questions, or of the rehearsed tasks"), which the sentence before says the bullet no longer does, and it keeps the count ε·L for a batch of whole runs under Ab5. F7.

**No. 14, Remark 1.1a.** The closing sentence says three things. The addition "was proposed by the last reader of the note": FR2 of `final-reader.md` proposes it and asks the editor to add it to the remark. It was "examined by one further checker", who "found each named statement to be for a deterministic human only": inference (a) of the first report goes through R1, R2 for a deterministic human, R3 for the deployed mixture, R6(b), Ab1, Ab5 and Ab6 one by one. And the checker found "the sentence on the certificate to be what Section 2.3 supports": the report says that it "is what the certificate statement supports" and names Proposition 2.5(d), which stands in Section 2.3 of the proof file. CORRECT.

**No. 4, Section 12.** The three places had "a law μ" and "from μ" twice. They now have "a law on inputs" and "from that law" twice. The sentences are otherwise unchanged, both rates and both theorem numbers agree with Remark 7.8(i) of the proof file, and "that law" has one possible antecedent. The letter μ now has one meaning in Section 12, the recovery cost. CORRECT. I did not open the paper.

**No. 7, README, answer 2.** 1 − 2⁹·L/n = 0.9488, which is at least 0.9; for 10 bits the bound gives 0.8976. "At no probability does this reach beyond 13 bits": 2¹³·L/n = 0.8192 and 2¹⁴·L/n = 1.6384. "Entered unasked" takes up the sentence before it in the README. The words on the language are those of Section 0. CORRECT.

**No. 15, the note for the lead.** It stands below the line of three hyphens in the section source, at the head of the notes for the lead, so "the notes below" is right, and it is not assembled into the note (the string does not occur in `note.md`). Its five statements are right: the account of scaffolds was cut from item (iii) after Ab5 and is Remark 7.10; the two remarks on a sharper count were removed, they are items 3a of Theorems 7.6 and 7.11, and the count for Ab6 is now the parenthesis of item (iv); μ stands for the law of the questions in the block of Ab5; the numbered limits stand on lines of their own; and the definition of "frozen" is at the head of Section 7. The notes below it do describe the block as it was: they name "the count of whole sequences (item 3a)" and "the form of the second claim of (b) for a batch of runs in (iii)" as parts of the block. The note lists what makes those notes out of date. It is not a list of everything that the last reading changed in Sections 6 and 7, and it does not say that it is. CORRECT.

### The script behind this part, and its output

`checks.py`, as run on 28 November 2026. It uses the standard library, reads no file and writes none.

```python
#!/usr/bin/env python3
"""Checks behind verification/final-edits-applied.md.  Standard library; reads no file and writes none; about 6 seconds.

A. The numbers of Section 7.4, item (iv) after Ab6, recomputed from Corollary 7.12 and item 3a of Theorem 7.11
   (proofs/shift-abstain.md), and the 9 and 13 bits of Section 3.3 (Corollary 3.2' of proofs/assumptions.md).
B. Corollary 3.2' for a family of sets, with a member of the family picked with the data in view
   (the second of the "Two remarks on the family" in proofs/assumptions.md; test 1 of Section 10):
   exact enumeration of Protocol R on a small scaffold.
"""
import itertools, math
from fractions import Fraction as Fr

LN2 = math.log(2)
def head(s):
    print("\n" + "=" * 96 + "\n" + s + "\n" + "=" * 96)

# ------------------------------------------------------------------------------------------------
head("A. Numbers")
n, L = 10**5, 10
eps = Fr(1, 10); epsp = Fr(1, 10); delta = 0.05
ceil_inv = math.ceil(1 / eps)          # exact: eps is a fraction
assert ceil_inv == 10
def price_cor(b):   # Corollary 7.12: n >= 4 L (b ln 2 + ln(1/delta))/(eps eps')
    return 4 * L * (b * LN2 + math.log(1 / delta)) / float(eps * epsp)
def price_3a(b):    # with item 3a: n >= 2 L ceil(1/eps) (b ln 2 + ln(1/delta))/eps'
    return 2 * L * ceil_inv * (b * LN2 + math.log(1 / delta)) / float(epsp)
b_cor = (n * float(eps * epsp) / (4 * L) - math.log(1 / delta)) / LN2
b_3a = (n * float(epsp) / (2 * L * ceil_inv) - math.log(1 / delta)) / LN2
print(f"L = {L}, eps = eps' = 0.1, delta = {delta}, n = 10^5, ceil(1/eps) = {ceil_inv}")
print(f"price above (Corollary 7.12):          b <= {b_cor:.3f};  n(31) = {price_cor(31):.0f}, n(32) = {price_cor(32):.0f}")
print(f"with the bound of item 3a:             b <= {b_3a:.3f};  n(67) = {price_3a(67):.0f}, n(68) = {price_3a(68):.0f}")
assert price_cor(31) <= n < price_cor(32) and price_3a(67) <= n < price_3a(68)
print(f"R1 at failure probability 0.1:         K = 0.1 n/(L ln 2) = {0.1 * n / (L * LN2):.1f}")
print("ceil(1/eps) gamma_Pi against 2 gamma_Pi/eps: ratio ceil(1/eps) eps/2 =",
      ", ".join(f"{float(math.ceil(1 / e) * e / 2):.3f} at eps = {e}" for e in (Fr(1, 10), Fr(1, 4), Fr(1, 2), Fr(1), Fr(3, 10), Fr(7, 10))))
for e in [Fr(k, 1000) for k in range(1, 1001)]:
    assert math.ceil(1 / e) * e / 2 < 1          # never more than the bound of item 3 (strictly below it)
    if (1 / e).denominator == 1:
        assert math.ceil(1 / e) * e / 2 == Fr(1, 2)   # exactly half when 1/eps is a whole number
print("   exactly 1/2 whenever 1/eps is a whole number, and below 1 for every eps in (0, 1] (grid of 1000 values)")
# coverage in bits
for k in (9, 10, 13, 14):
    print(f"2^{k} L/n = {Fr(2**k * L, n)} = {float(Fr(2**k * L, n)):.4f}")
print(f"log2(0.1 n/L) = {math.log2(0.1 * n / L):.3f} -> 9 bits at probability 0.9;  log2(n/L) = {math.log2(n / L):.3f} -> 13 bits at most")
assert Fr(2**9 * L, n) <= Fr(1, 10) < Fr(2**10 * L, n) and Fr(2**13 * L, n) < 1 < Fr(2**14 * L, n)

# ------------------------------------------------------------------------------------------------
head("B. Corollary 3.2' with a set picked with the data in view (exact enumeration)")
# Inputs a, b, c, d.  Scaffold of L = 2 calls: call 1 at a; call 2 at b if the first answer is 0, at c if it is 1
# and the coin of the scaffold shows heads, at d if it is 1 and the coin shows tails.
INP = ("a", "b", "c", "d")
cls = {   # functions on the inputs, with prior weights
    "f":  (Fr(1, 16), {"a": 0, "b": 0, "c": 0, "d": 0}),
    "g1": (Fr(1, 2),  {"a": 0, "b": 0, "c": 1, "d": 1}),
    "g2": (Fr(1, 4),  {"a": 0, "b": 1, "c": 0, "d": 1}),
    "g3": (Fr(1, 8),  {"a": 1, "b": 0, "c": 0, "d": 0}),
    "g4": (Fr(1, 16), {"a": 1, "b": 1, "c": 1, "d": 0}),
}
Lsc = 2
def mix_first(state):
    """Probability that the mixture answers 1 at the input a, given the recorded pairs."""
    fit = [k for k, (w, g) in cls.items() if all(g[x] == y for x, y in state)]
    if fit:
        tot = sum(cls[k][0] for k in fit)
        return sum(cls[k][0] for k in fit if cls[k][1]["a"] == 1) / tot
    tot = sum(w for w, _ in cls.values())              # no member fits: the mixture under the prior weights
    return sum(w for w, g in cls.values() if g["a"] == 1) / tot

def runs_of_round(state):
    """The possible input sets of a run of the current mixture, with probabilities, and the second input."""
    p1 = mix_first(state)
    out = []
    if p1 < 1: out.append((1 - p1, "b"))
    if p1 > 0:
        out.append((p1 * Fr(1, 2), "c"))
        out.append((p1 * Fr(1, 2), "d"))
    return out

def enumerate_protocol(human, n, family, picks):
    """human: input -> probability of the answer 1.  family: list of frozensets.  picks: name -> function(asked set) -> member or None.
    Returns Pr[bad event of the corollary] and, for each pick rule, Pr[the deployed run meets the picked member]."""
    law = {frozenset(): Fr(1)}                         # the state is the set of recorded pairs
    bad = Fr(0)
    met = {name: Fr(0) for name in picks}
    single = {Q: Fr(0) for Q in family}
    for t in range(1, n + 1):                          # T = t with probability 1/n; the deployed run has the law of the run of round t
        new = {}
        for state, pr in law.items():
            asked = frozenset(x for x, _ in state)
            unfired = [Q for Q in family if not (Q & asked)]
            chosen = {name: rule(asked, unfired) for name, rule in picks.items()}
            for p, x2 in runs_of_round(state):
                inputs = frozenset(("a", x2))
                hit = [Q for Q in unfired if Q & inputs]
                if hit:
                    bad += pr * p
                for Q in hit:
                    single[Q] += pr * p
                for name, Q in chosen.items():
                    if Q is not None and (Q & inputs):
                        met[name] += pr * p
                for x in ("a", x2):                    # J uniform on the two calls
                    for y in (0, 1):
                        py = human[x] if y == 1 else 1 - human[x]
                        if py == 0: continue
                        s2 = state | {(x, y)}
                        new[s2] = new.get(s2, Fr(0)) + pr * p * Fr(1, Lsc) * py
        law = new
    return bad / n, {k: v / n for k, v in met.items()}, {Q: v / n for Q, v in single.items()}

singletons = [frozenset(x) for x in INP]
allsets = [frozenset(c) for r in range(1, 5) for c in itertools.combinations(INP, r)]
families = {"4 singletons": singletons,
            "6 pairs": [Q for Q in allsets if len(Q) == 2],
            "15 nonempty sets": allsets}
def first_unfired(asked, unfired):
    return unfired[0] if unfired else None
def last_unfired(asked, unfired):
    return unfired[-1] if unfired else None
def largest_unfired(asked, unfired):
    return max(unfired, key=lambda Q: (len(Q), sorted(Q))) if unfired else None
picks = {"first": first_unfired, "last": last_unfired, "largest": largest_unfired}
humans = {"f, a member of the class": {x: Fr(0) for x in INP},
          "a function outside the class (0,1,1,0)": {"a": Fr(0), "b": Fr(1), "c": Fr(1), "d": Fr(0)},
          "a human who varies": {"a": Fr(1, 2), "b": Fr(1, 3), "c": Fr(3, 4), "d": Fr(1, 5)}}
worst_ratio = Fr(0)
over_single = 0
rows = 0
print("  n | family            | human    | |Q|L/n | some member met unasked | picked: first | last   | largest | largest single set | L/n")
short = {"f, a member of the class": "in class", "a function outside the class (0,1,1,0)": "outside", "a human who varies": "varies"}
for nn in (8, 16, 40):
    for fname, fam in families.items():
        bound = Fr(len(fam) * Lsc, nn)
        for hname, hum in humans.items():
            bad, met, single = enumerate_protocol(hum, nn, fam, picks)
            assert all(v <= Fr(Lsc, nn) for v in single.values()), "R7 fails for a single set"
            assert bad <= bound, "the corollary fails"
            assert all(v <= bad for v in met.values()), "a picked member is met more often than the bad event"
            rows += 1
            if bound < 1:
                worst_ratio = max(worst_ratio, bad / bound)
            if met['first'] > Fr(Lsc, nn):
                over_single += 1
            print(f" {nn:2d} | {fname:17s} | {short[hname]:8s} | {float(min(bound, 1)):.3f}{' ' if bound < 1 else '*'} | {float(bad):.4f}                  |"
                  f" {float(met['first']):.4f}        | {float(met['last']):.4f} | {float(met['largest']):.4f}  | {float(max(single.values())):.4f}             | {float(Fr(Lsc, nn)):.3f}")
print("  (* the bound |Q| L/n is 1 or more and says nothing)")
print(f"{rows} cases.  Largest ratio of Pr[some member is met unasked] to a bound |Q| L/n below 1: {float(worst_ratio):.3f}.")
print(f"In {over_single} of the {rows} cases the member picked by the rule 'first' (the first, in a fixed order, that no question has met)")
print("is met with a probability above L/n, the bound of Theorem 3.2(a) for one set fixed in advance; under none of the three")
print("rules, in no case, with a probability above that of the event of the corollary.")
print("So: each single set obeys L/n; the family obeys |Q| L/n; a member that is picked with the data in view among those")
print("that no question met is not covered by the bound for one set, and is covered by the bound for the family.")

print("\nAll assertions passed.")
```

Its output:

```
================================================================================================
A. Numbers
================================================================================================
L = 10, eps = eps' = 0.1, delta = 0.05, n = 10^5, ceil(1/eps) = 10
price above (Corollary 7.12):          b <= 31.745;  n(31) = 97933, n(32) = 100706
with the bound of item 3a:             b <= 67.813;  n(67) = 98873, n(68) = 100259
R1 at failure probability 0.1:         K = 0.1 n/(L ln 2) = 1442.7
ceil(1/eps) gamma_Pi against 2 gamma_Pi/eps: ratio ceil(1/eps) eps/2 = 0.500 at eps = 1/10, 0.500 at eps = 1/4, 0.500 at eps = 1/2, 0.500 at eps = 1, 0.600 at eps = 3/10, 0.700 at eps = 7/10
   exactly 1/2 whenever 1/eps is a whole number, and below 1 for every eps in (0, 1] (grid of 1000 values)
2^9 L/n = 32/625 = 0.0512
2^10 L/n = 64/625 = 0.1024
2^13 L/n = 512/625 = 0.8192
2^14 L/n = 1024/625 = 1.6384
log2(0.1 n/L) = 9.966 -> 9 bits at probability 0.9;  log2(n/L) = 13.288 -> 13 bits at most

================================================================================================
B. Corollary 3.2' with a set picked with the data in view (exact enumeration)
================================================================================================
  n | family            | human    | |Q|L/n | some member met unasked | picked: first | last   | largest | largest single set | L/n
  8 | 4 singletons      | in class | 1.000* | 0.3888                  | 0.3888        | 0.0377 | 0.0377  | 0.2490             | 0.250
  8 | 4 singletons      | outside  | 1.000* | 0.3937                  | 0.3937        | 0.0461 | 0.0461  | 0.2490             | 0.250
  8 | 4 singletons      | varies   | 1.000* | 0.5278                  | 0.4243        | 0.1419 | 0.1419  | 0.2490             | 0.250
  8 | 6 pairs           | in class | 1.000* | 0.3806                  | 0.3806        | 0.0812 | 0.0812  | 0.2489             | 0.250
  8 | 6 pairs           | outside  | 1.000* | 0.3787                  | 0.3787        | 0.0825 | 0.0825  | 0.2489             | 0.250
  8 | 6 pairs           | varies   | 1.000* | 0.4908                  | 0.4662        | 0.2426 | 0.2426  | 0.2466             | 0.250
  8 | 15 nonempty sets  | in class | 1.000* | 0.3888                  | 0.3888        | 0.3888 | 0.3888  | 0.2490             | 0.250
  8 | 15 nonempty sets  | outside  | 1.000* | 0.3937                  | 0.3937        | 0.3937 | 0.3937  | 0.2490             | 0.250
  8 | 15 nonempty sets  | varies   | 1.000* | 0.5278                  | 0.4243        | 0.5278 | 0.5278  | 0.2490             | 0.250
 16 | 4 singletons      | in class | 0.500  | 0.1956                  | 0.1956        | 0.0193 | 0.0193  | 0.1250             | 0.125
 16 | 4 singletons      | outside  | 0.500  | 0.2020                  | 0.2020        | 0.0276 | 0.0276  | 0.1250             | 0.125
 16 | 4 singletons      | varies   | 0.500  | 0.3198                  | 0.2545        | 0.1109 | 0.1109  | 0.1250             | 0.125
 16 | 6 pairs           | in class | 0.750  | 0.1911                  | 0.1911        | 0.0408 | 0.0408  | 0.1250             | 0.125
 16 | 6 pairs           | outside  | 0.750  | 0.1901                  | 0.1901        | 0.0414 | 0.0414  | 0.1250             | 0.125
 16 | 6 pairs           | varies   | 0.750  | 0.2750                  | 0.2626        | 0.1504 | 0.1504  | 0.1250             | 0.125
 16 | 15 nonempty sets  | in class | 1.000* | 0.1956                  | 0.1956        | 0.1956 | 0.1956  | 0.1250             | 0.125
 16 | 15 nonempty sets  | outside  | 1.000* | 0.2020                  | 0.2020        | 0.2020 | 0.2020  | 0.1250             | 0.125
 16 | 15 nonempty sets  | varies   | 1.000* | 0.3198                  | 0.2545        | 0.3198 | 0.3198  | 0.1250             | 0.125
 40 | 4 singletons      | in class | 0.200  | 0.0782                  | 0.0782        | 0.0077 | 0.0077  | 0.0500             | 0.050
 40 | 4 singletons      | outside  | 0.200  | 0.0831                  | 0.0831        | 0.0133 | 0.0133  | 0.0500             | 0.050
 40 | 4 singletons      | varies   | 0.200  | 0.1560                  | 0.1258        | 0.0684 | 0.0684  | 0.0500             | 0.050
 40 | 6 pairs           | in class | 0.300  | 0.0764                  | 0.0764        | 0.0163 | 0.0163  | 0.0500             | 0.050
 40 | 6 pairs           | outside  | 0.300  | 0.0760                  | 0.0760        | 0.0166 | 0.0166  | 0.0500             | 0.050
 40 | 6 pairs           | varies   | 0.300  | 0.1181                  | 0.1131        | 0.0683 | 0.0683  | 0.0500             | 0.050
 40 | 15 nonempty sets  | in class | 0.750  | 0.0782                  | 0.0782        | 0.0782 | 0.0782  | 0.0500             | 0.050
 40 | 15 nonempty sets  | outside  | 0.750  | 0.0831                  | 0.0831        | 0.0831 | 0.0831  | 0.0500             | 0.050
 40 | 15 nonempty sets  | varies   | 0.750  | 0.1560                  | 0.1258        | 0.1560 | 0.1560  | 0.0500             | 0.050
  (* the bound |Q| L/n is 1 or more and says nothing)
27 cases.  Largest ratio of Pr[some member is met unasked] to a bound |Q| L/n below 1: 0.780.
In 27 of the 27 cases the member picked by the rule 'first' (the first, in a fixed order, that no question has met)
is met with a probability above L/n, the bound of Theorem 3.2(a) for one set fixed in advance; under none of the three
rules, in no case, with a probability above that of the event of the corollary.
So: each single set obeys L/n; the family obeys |Q| L/n; a member that is picked with the data in view among those
that no question met is not covered by the bound for one set, and is covered by the bound for the family.

All assertions passed.
```

## (3) The rebuilt note

**The rebuild.** In the copy, `assemble.py` printed "note.md written: 50979 whitespace-separated tokens, 274583 characters". The file has 279,129 bytes and 1162 lines, and `cmp` finds it identical to `/home/user/AI-works/principled-imitation/note.md` (SHA-256 of both: 3e82cfc3be652b3be2c5fab00b893c06d109741af854f354aed6e46058864611). `patches.py` has an empty list, so nothing is replaced after the assembly. The file `note.md` of commit 1a959324 is the working file.

**What the commit changed in the note.** Nineteen lines, each replaced by one line: 11, 35, 36, 38, 48 (Section 0), 174 (Section 3.3), 236 (Section 3.7), 576, 641, 658, 680, 704, 712 (Section 7), 833 (Section 8.6), 982 (Section 9.5), 1006 and 1016 (tests 1 and 6), 1058 (Section 12), 1082 (Section 13). These are the nineteen changed lines of the section texts. The twentieth change in the sources, the dated note for the lead, is below the cut and is not in the note.

**Mechanical checks** (`notecheck.py`, `othercheck.py`).

* Headings: 50 before and 50 after, the same list.
* Tables: 6 before and 6 after, with 5, 6, 8, 6, 9 and 5 lines; in no table do the lines have different numbers of cells; the table lines are the same before and after. The tables of `README.md` and `verification/README.md` are regular as well; the second has one more row, for this report.
* Brackets and marks: in each of the 19 changed lines the round brackets close in order, and the counts of square brackets, quotation marks, backticks and asterisks are those of the old line. One line has a bracket more of one kind than of the other, line 36, because of the interval "(0, 1]"; it had it before. The changed lines of `README.md`, `proofs/assumptions.md`, `verification/README.md` and of the note for the lead are balanced too.
* No word is doubled anywhere in the note, before or after. No changed line has a double space, a space before a mark of punctuation, or two marks in a row.
* The items (i) to (v) and (i) to (vi) after Ab5 and Ab6 stand on lines of their own, each after an empty line (lines 674 to 682 and 698 to 708). Lines 35 and 36 are still items of the list under answer 7, and line 38 is still indented under it. Line 982 is still an item of the list of Section 9.5.

**Reading.** I read each of the 19 lines in full, and the 34 new or changed sentences one by one as a script cut them out. Each has its verb and its end. In line 641 one sentence went and none came, and the next sentence, "A frozen rule is a *rock* …", follows well. The definition of "frozen" now stands in the first paragraph of Section 7 (line 576), before its first uses in Ab2(d) (line 602) and Ab3(c) (line 620). In line 1006 the unchanged sentence "Decomposition creates no property that escapes this bound" now follows "It does not cover a variable of a program that was itself chosen with the data in view"; "this bound" still has its referent. Four sentences further on stands the sentence of F3.

**The pointers that the commit added.**

| pointer | where | target | verdict |
|---|---|---|---|
| "(Section 7.5)" | "In short", line 11 | "7.5 A human who is not deterministic", line 710; it has the human with a preferred answer and names Proposition 4.7 | exists; it has the form for asked rounds only (F4) |
| "(Sections 3.2 and 3.4; R6(c) in Section 5.1; Section 7.5)" | Section 3.7, line 236 | 3.2 "Whole runs" (R2, with its bounds for any human); 3.4 "Low stakes" (the paragraph "For a human who is not deterministic"); R6(c), "After rehearsal, for a human who is not deterministic", at line 446 between the headings 5.1 and 5.2; 7.5 | all exist and hold statements for a human who varies |
| "`proofs/shift-abstain.md`, Remark 7.10(a)" | question 8, line 1082 | Remark 7.10, part (a): "If every run has exactly L calls, then … the conclusion of item 4 holds for a batch of r fresh runs if ε ≥ e²·γ and ε·r ≥ b ln 2 + ln(1/δ′)", and the paragraph "Runs of different lengths" | exists and holds what the sentence says |
| "Theorem 7.11, item 3a" | item (iv) after Ab6, line 704 | "Item 3a" after Theorem 7.11 of `proofs/shift-abstain.md`; the first paragraph of Section 7 says that numbers without a file refer to that file | exists |
| "with the table that follows", "(N7(b), Section 6.2)" | the guide, line 48 | the table of lines 645 to 652 follows the paragraph "Rocks and whitelists" (641) and its explanation (643) and stands before the block on batches (658); N7(b) is at line 568 in Section 6.2 | exist |
| `verification/final-edits-check.md`, `verification/final-reader.md` | `proofs/assumptions.md`, lines 162, 472, 922 | both files exist, and they have what is named: inference (a), E4, E10, E13, E14; FR1 to FR4, FR14 | exist |
| "Section 2.3" | `proofs/assumptions.md`, line 162 | Section 2.3 of that file, which holds Proposition 2.5 | exists |
| the three reports of the last reading | the note for the lead in `shift-abstain.md` | `final-reader.md`, `final-edits-check.md`, `final-edits-consistency.md` | exist |
| `final-edits-applied.md` | `verification/README.md`, lines 56 and 80 | this report | exists now |

Nothing is broken.

## (4) The record in `verification/README.md`

The section "The last reading" was read in full. The claims about the two reports of step 10, in the order of the text:

| no. | claim | accurate? | basis |
|---|---|---|---|
| 1 | "Neither report found a number wrong, and neither found a theorem, a bound or a constant changed by the lead's edits." | yes | First report, summary point 1. The second found none either, but it did not look for one: "No statement was re-proved, and no number was recomputed"; it compared the constants of the places that describe the batch rules. |
| 2 | "the 43 passages that the lead had added or changed" | yes | The four tables of the first report have 14 (I1 to I14), 15 (S1 to S15), 8 (A1 to A8) and 6 rows (P1, W1, R1 to R3, X1). |
| 3 | "each against the proof files" | yes, for 35 of the 43 | Eight rows name another text: the note itself (I1, I2, I6, I14, R3), the text before the commit (S15, W1), and the two papers that test 2 cites (A7). |
| 4 | "recomputed every number: the 9 and 13 bits of coverage; the 31, 67 and about 1440 bits …; the factor 30; the probability 1 − 3δ" | yes | The table "Numbers recomputed", which has three more rows ("about a thousand bits", "about thirty times the price of R1", "of the order of L·K·2^K"). |
| 5 | "It examined the four inferences that the last reader had marked as its own and eight more of the lead's." | **no** (F8) | Twelve is right. The split is not: see below. |
| 6 | "Seven stand as written." | yes | Summary point 6: (a), (e), (f), (i), (j), (k), (l). |
| 7 | "That the data refute the bound b only when no function of that weight fits them is right, and is in fact 'exactly when' (derived, and confirmed by exact enumeration of a small rehearsal)." | yes | Inference (c); part 5b of its script (43 pairs of a data list and two members that fit it, none with two probabilities). |
| 8 | "That the coverage bound reaches a guard on an internal variable is right if the variable is one of the human's own program and is determined by the input; the sentence had the first condition only in its gloss." | yes | Inference (b) and E4. |
| 9 | "One sentence, the lead's own, was wrong: it said of all the rules that are never silently wrong that with a parameter which makes them sound they are rocks below a complexity of about K." | yes | E1 and inference (d). A note on "the lead's own": the sentence was the lead's rewording of a replacement that the reader had proposed in FR12(a), "With a parameter that makes their soundness a theorem they are rocks; …", and the reader's wording had the same fault. |
| 10 | "That is proved for the threshold rule, the minimum rule and the novelty rule; enumeration is a rock below b − K_D − c only, a radius that shrinks as the data single out the human." | yes, as an account of E1 | For "the minimum rule" see F1. |
| 11 | "The sentence was corrected, and so was a sentence of Section 9.5 that had made the same generalisation since before." | yes | The sentence of Section 9.5 stands in the same words at d75e9f74; the first report names it under (d) and under "What was not checked". |
| 12 | "The other fifteen findings: qualifiers and wording (…), and gaps that the cuts had left (the sharper count …; a pointer in open question 8; a paragraph in `../proofs/assumptions.md` …)." | the count yes; the grouping no (F9) | Sixteen findings, so fifteen others. E8 and E9 are gaps that the cuts left. E10 is not: it was left by the sentence that was added to test 1. The fourth gap, E16, is not in the list. |
| 13 | The second report "found that the note is what the script assembles from the sources" | yes | Its section (5). |
| 14 | "that every pointer which the edits added or changed leads to a place that exists and holds what the sentence says, with one addition to the guide for a first reading" | yes | Its summary and section (1). |
| 15 | "that nothing in the note refers to the passages that were cut" | yes | Its summary and section (2). The same section names two passages that presuppose cut text, question 8 and "the sharper count" (its findings 6 and 7); they are E9 and E8 of the first report, which claim 12 names. |
| 16 | "that the places which describe the batch rules agree with one another and with Section 7.4 in every constant and probability" | yes | Its section (4), under "Contradictions": "None in the constants or the probability." |
| 17 | "Its 24 corrections concern limits that one place stated and another did not (…), the definition of 'frozen', …, letters used for two things, and two passages outside the note that described it as it had been." | the count yes; the list is not complete (F10) | 21 findings with 24 edits. The four groups hold 17 of them. Seven are in none: the guide (4), the pointer and the phrase that the cuts left (6, 7), "known" and "fixed" in advance (8, 9, 10), and "smaller" (17). |
| 18 | "All findings of both reports were applied, most with the report's own text." | yes | Part (1): 40 of 40 applied, 24 word for word. |

**Claim 5.** The reader of `final-reader.md` marks a replacement with (\*) when it "restates my own reading or contains a number that I computed". Five replacements carry the mark. Two are marked as inference: the sentence on a pool in Section 3.7 (FR2: "This is my inference from the definition of the pool as a sampler") and the sentence on the guard in test 1 (FR14: "The second sentence is my inference from R7"). Two are marked for arithmetic: the three numbers of item (iv) after Ab6 (FR3: "The three numbers are mine") and the bullet of answer 7 (FR4: "Two things in it are my arithmetic", 1 − 3δ and "about thirty times"). The fifth is a shorter text for the proof of L4 under FR9(d), which was not applied. So of the twelve inferences (a) to (l) of the first report, two are inferences that the reader had marked: (a) and (b). The reader's marked arithmetic is in the report's table of numbers, not among the twelve. Of the other ten, three are sentences that the lead had reworded ((c) on what the data show about b, (d) on rocks, (h) in Section 9.5; the paragraph on step 9 lists them, with (a) and (b), as the five rewordings). Seven are replacements that the reader had proposed without a mark and that the lead had applied, one of them with a clause added: (e) and (f) from FR12, (g) from FR4, (i) from FR1, (j) from FR6, (k) and (l) from FR8. I compared each with `final-reader.md`. The first report itself says only "the twelve inferences that the reader had marked as his own or that the lead reworded".

**The paragraph on step 9.** "The reader marked four of its replacements as its own inference or arithmetic": the report marks five, and four of them were applied (F11).

**The paragraph "The last comparison"** is a placeholder (F12).

**Two observations on the reports themselves.**

* `final-edits-consistency.md` says in its summary "There are 21 findings: none WRONG, 2 GAP, 8 MINOR, 11 WORDING." Its list has one GAP (finding 1), nine MINOR (2, 3, 4, 11 to 16) and eleven WORDING (5 to 10, 17 to 21). And twelve references in its body give a finding another number than the list does: "(finding 14)" for 16 and "(finding 13)" for 15 in section (2); "(finding 16)" for 18, "(finding 17)" for 19 and "(finding 19)" for 21 in section (3); "(finding 11)" for 12, three times, in section (4); "(finding 10)" for 11, "finding 11" for 12 and "(finding 12)" for 13 and 14 in section (6); "(finding 17)" for 19 in section (7). The other seventeen references agree with the list. The table of part (1) uses the numbers of the list (F13).
* `verification/code/final-edits_check.py` ends with a part that asserts that each sentence quoted for replacement occurs exactly once. Since the replacements were made it cannot pass. A reader who runs the script as the README of the project describes ("runs on its own and has its saved output next to it") gets the output of parts 1 to 9, the counts of part 10 with fourteen zeros, and an error. The text that I propose for "The last comparison" says so.

One remark outside the four parts. The bullet "Status" of `README.md` ends its account of the checks with "The reassembled note was read by four more." Steps 10 and this comparison are not in it. If the lead wants them there, one clause would do: "The reassembled note was read by four more; two further readers examined the edits made in answer to them, and one compared the result with their reports." I make no finding of it.

## Findings with exact old and new text

Each old text occurs exactly once in the named file (`myfindings.py`). I did not edit any of these files. F1 to F4 are in the note, F5 to F7 in `proofs/assumptions.md`, F8 to F12 in `verification/README.md`, and F13 in a report.

### F1 (MINOR). Section 9.5, "Silent failures" [`research/sections/assumptions.md`]

"The minimum rule" is proved to be a rock below about K for the ratio set (Ab2(c); Proposition 7.5(4)). For the top set, for which α ≤ w(f) makes soundness a theorem as well, the radius that the proof file gives is log₂(w_max(D)/α) − c. And the sentence states the rock for every class, where the three statements are proved for programs of total functions (the threshold rule and the ratio rule for every class with patches). The second point is older than the commit; the first came with the lead's correction.

*Old:*

> With a parameter that makes their soundness a theorem for all data, the threshold rule, the minimum rule and the novelty rule are *rocks*, in the researcher's word rules that are safe because they refuse whatever is new: they refuse every unasked input that a test of fewer than about K bits separates from the asked ones.

*New:*

> With a parameter that makes their soundness a theorem for all data, the threshold rule, the minimum rule over the ratio set and the novelty rule are *rocks*, in the researcher's word rules that are safe because they refuse whatever is new: for programs of total functions they refuse every unasked input that a test of fewer than about K bits separates from the asked ones.

### F2 (WORDING). Section 7.4, before Proposition Ab5 [`research/sections/shift-abstain.md`]

The same shorthand in the sentence that is E1's text. Here the table with the row "Min, ratio set" and the paragraph "Rocks" ("rows 3 to 5") stand just above, so a reader is not misled; the three words make the sentence exact. If F1 and F2 are taken, the sentence of `verification/README.md` that repeats E1 ("That is proved for the threshold rule, the minimum rule and the novelty rule") can take the same three words. Test 6 has the shorthand too ("The minimum rule (Ab2) … it is a *rock*"), in a sentence that the commit did not change; I propose no text for it.

*Old:*

> the threshold rule, the minimum rule and the novelty rule are rocks below a complexity of about K, and enumeration

*New:*

> the threshold rule, the minimum rule over the ratio set and the novelty rule are rocks below a complexity of about K, and enumeration

### F3 (MINOR). Section 10, test 1 [`research/sections/assumptions.md`]

The new sentences say that the bound "holds also for a variable that is picked among them as one that never fired in the data". That is a property chosen with the data in view. Four sentences later the paragraph says that the statement is false "for a property chosen with the data in view" and that "Such properties are covered only by R1, at the price K." The second is meant of properties outside every list of 2^k descriptions, such as "not yet asked"; the reader who proposed the first said so in the note to FR14 ("It does not cover a property outside every list of that size that was fixed in advance"). The paragraph does not say it. The commit did not change this sentence.

*Old:*

> The statement is false for all properties at once, and for a property chosen with the data in view: when inputs seldom repeat, the deployed run meets the property "not yet asked" with probability near 1.

*New:*

> The statement is false for all properties at once, and for a property that is chosen with the data in view and has no description of at most k bits in the fixed language: when inputs seldom repeat, the deployed run meets the property "not yet asked" with probability near 1.

### F4 (MINOR). Section 0, "In short" [`research/sections/intro.md`]

The sentence is true (part (2), (c)). Section 7.5, to which it points, has the weaker form for asked rounds; the form for the runs of the computation that was run in advance is the last sentence of Proposition 4.7 of the proof file.

*Old:*

> and the first only in a weaker form, for a human who has a preferred answer at every input (Section 7.5);

*New:*

> and the first only in a weaker form, for a human who has a preferred answer at every input (Section 7.5; for the runs of the rehearsed computation, Proposition 4.7 of `proofs/shift-abstain.md`);

The other way is to leave "In short" as it is and to state the form in Section 7.5 [`research/sections/shift-abstain.md`]. There the old text is "kl(p ‖ q) being the divergence in nats between coins of bias p and q (Proposition 4.7); it then imitates that answer, not the distribution." and the new text would be "kl(p ‖ q) being the divergence in nats between coins of bias p and q; and when the rule answers its own rehearsal runs, as in Ab1(b), its deployed run has in expectation at most L·K ln 2/(n·kl(1 − ε₀ ‖ η)) answers other than the preferred one and is aborted with probability at most L·K ln 2/(n·kl(ε₀ ‖ η)) (Proposition 4.7). It then imitates that answer, not the distribution." This puts into the note a sentence of a proposition that both verifiers of that part checked; it is a new sentence of the note all the same, and nobody but me has seen it in this wording.

### F5 (GAP, in the record). `proofs/assumptions.md`, Section 5, the paragraph on test 1

E10 added, after Corollary 3.2′, that the guard F3 "is covered up to k bits when the program is the human's own and the variable is determined by the input", so that the file would say how this fits with its sentence that Theorem 3.2(a) does not cover the guard. Section 5 of the same file has a second sentence of that kind, and it speaks of the corollary as well as of (a). Read beside the new paragraph it is its opposite.

*Old:*

> and a guard chosen with the data in view, the researcher's F3, is covered only by R1, at the price K.

*New:*

> and a guard chosen with the data in view, the researcher's F3, is covered only by R1, at the price K, unless it is one of the properties of up to about log₂(n/L) bits in a language fixed beforehand: Corollary 3.2′ covers these together, also one that is picked among them with the data in view (the two remarks on the family after that corollary, added after the last reading of the note).

### F6 (MINOR, in the record). `proofs/assumptions.md`, the head of "Two remarks on the family"

The first report derived both remarks and enumerated Theorem 3.2(a) for single sets; it did not enumerate the second remark (part (2), no. 3). This report does.

*Old:*

> `verification/final-edits-check.md`, E4 and E10, where the second remark is derived and checked by exact enumeration).

*New:*

> `verification/final-edits-check.md`, E4 and E10, where both remarks are derived and Theorem 3.2(a) is confirmed by exact enumeration for every set of inputs of a small scaffold; `verification/final-edits-applied.md` has an exact enumeration for the second remark).

### F7 (WORDING, in the record). `proofs/assumptions.md`, Section 8, O5

Test 6 has more than the bullet: it still says where the refusals lie, which the sentence before says the bullet no longer does.

*Old:*

> Test 6 was shortened to the same statements.

*New:*

> Test 6 was shortened as well: it has the same statements and limits, and it keeps the first claim of (b) and the count ε·L for a batch of whole runs under Ab5.

### F8 (MINOR, in the record). `verification/README.md`, step 10

See claim 5 above.

*Old:*

> It examined the four inferences that the last reader had marked as its own and eight more of the lead's.

*New:*

> It examined twelve inferences that only the last reader and the lead had seen: the two that the reader had marked as its own (on a pool of people; on the guard on an internal variable), three further sentences that the lead had reworded, and seven that the reader had proposed without a mark.

### F9 (WORDING, in the record). `verification/README.md`, step 10

E10 is a gap that an addition left, and E16 is missing.

*Old:*

> and gaps that the cuts had left (the sharper count for Ab6, which item (iv) after Ab6 now states; a pointer in open question 8; a paragraph in `../proofs/assumptions.md` on how the coverage of that guard fits with the earlier sentence that Theorem 3.2(a) does not cover it).

*New:*

> and gaps: two that the cuts had left (the sharper count for Ab6, which item (iv) after Ab6 now states; a pointer in open question 8) and two in `../proofs/assumptions.md` (a paragraph on how the coverage of that guard fits with the earlier sentence that Theorem 3.2(a) does not cover it; a note that its account of the note's sentences on silent failures is that of the earlier version).

### F10 (WORDING, in the record). `verification/README.md`, step 10

The sentence reads as a full account of the 24 corrections and leaves seven out (claim 17 above).

*Old:*

> Its 24 corrections concern limits that one place stated and another did not (Section 0 had lost "not a bound for one run"; Sections 9.5 and 10 lacked the class of functions for Ab6; the README's answers 2, 7 and 8 lacked qualifiers), the definition of "frozen", which stood after its first use, letters used for two things, and two passages outside the note that described it as it had been.

*New:*

> Its 24 corrections concern limits and hypotheses that one place stated and another did not (Section 0 had lost "not a bound for one run"; Section 9.5 named the law of the questions for Ab6 as well; Sections 9.5 and 10 lacked the class of functions for Ab6; the README's answers 2, 7 and 8 lacked qualifiers), the definition of "frozen", which stood after its first use, letters and words used for two things, or two for one thing ("known" and "fixed" in advance; "smaller"; b, μ and C(R)), a pointer and a phrase that the cuts had left without their antecedent, the guide to a first reading, and two passages outside the note that described it as it had been.

### F11 (WORDING, in the record). `verification/README.md`, the paragraph on what the lead did with FR1 to FR15

*Old:*

> The reader marked four of its replacements as its own inference or arithmetic; these are the sentences that step 10 was asked to check first.

*New:*

> The reader marked five of its replacements as its own inference or arithmetic. Four of them were applied, and these are the sentences that step 10 was asked to check first; the fifth, a shorter text for the proof of L4, is among the passages of FR9 that were left in place.

### F12 (GAP, in the record). `verification/README.md`, "The last comparison"

The paragraph is a placeholder. The text below says what this report found. What the lead does with F1 to F13 is for the lead to add, and the tenses of the last sentences will have to follow it.

*Old:*

> *The last comparison.* (This reader was at work when this file was last changed.)

*New:*

> *The last comparison.* `final-edits-applied.md` set each of the 16 findings of the first report and each of the 24 corrections of the second beside the text as it stands. All 40 were applied: 24 word for word; 4 in other words (the sentences on the guard in test 1; a full stop for a semicolon in item (iv) after Ab6; the head of the paragraph after Corollary 3.2′ of `../proofs/assumptions.md`; and in Section 12 the letter μ, which was removed where the report had proposed to explain it); and 12 that belong to the eight sentences for which both reports had proposed a text, where the lead took the fuller text four times and joined the two texts four times. The sentences that differ from the proposals, and those that the lead had written without a report (among them the parenthesis on enumeration in Section 9.5), were compared with the proof files once more, and the numbers of item (iv) after Ab6 were recomputed. None of them is false. The note is byte for byte what the script assembles from the sources, and the edits broke no heading, table, list, bracket or pointer. This reader had thirteen findings, none on a theorem. Four are in the note: in the corrected sentences of Sections 7.4 and 9.5 "the minimum rule" stands for the minimum rule over the ratio set, for which alone the radius of about K is proved; in test 1 an older sentence, that a property chosen with the data in view is covered only by R1, reads against the new ones unless it is limited to properties without a description of at most k bits; and the pointer "(Section 7.5)" of "In short" leads to the form for asked rounds, while the form for the rehearsed computation is Proposition 4.7 of `../proofs/shift-abstain.md`. Three are in `../proofs/assumptions.md`: its Section 5 had one more sentence that said of the guard on an internal variable that only R1 covers it; the second of the two remarks after Corollary 3.2′ had been derived and not enumerated, and the report has the enumeration; and one sentence on test 6 was loose. Five are in this file (how the twelve inferences of step 10 divide between the reader and the lead, three points of wording, and this paragraph, which was missing), and one is a count in `final-edits-consistency.md`. Since the findings of step 10 were applied, the last part of `code/final-edits_check.py`, which counts the sentences that were to be replaced, stops with an assertion error, as it must; its parts 1 to 9 print what the saved output has.

### F13 (WORDING, in a report). `verification/final-edits-consistency.md`, Summary

The count disagrees with the report's own list. The twelve references of the body that disagree with the list are named under (4); I give no text for them, because a dated report may be better left as it is, with this report as the note on it.

*Old:*

> There are 21 findings: none WRONG, 2 GAP, 8 MINOR, 11 WORDING.

*New:*

> There are 21 findings: none WRONG, 1 GAP, 9 MINOR, 11 WORDING.

## What was not checked

* I did not judge the findings of the two reports again. Of the 24 texts that stand as proposed, seven are in part (2) (E1, E3, E5, E9, E11, E12 and finding 19). The other seventeen (E7, E13, E14 and fourteen of the second report) I did not check for their truth with that care: I checked that the text stands, that the note around it is whole and that its pointers exist, and for their content they rest on the two reports.
* No proof was derived again, with two exceptions that are a few lines each: item 3a of Theorem 7.11 with the price that follows from it, and the two remarks on the family after Corollary 3.2′. The other statements that I used I read with their proofs and followed; the list is under "What was read and run". Theorem 5.5(b) of `proofs/one-mind.md`, on which item 3 of Theorem 7.11 rests, I did not open.
* The enumeration of part B is exact, on one scaffold of four inputs with one class of five functions, three families of sets, three humans and three numbers of rounds, all chosen by me. Its three rules of picking a set look at which inputs were asked and not at the answers. It shows the two remarks at work on that scaffold. It is no test of Corollary 3.2′ in general.
* That the radius of about K is not proved for the minimum rule over the top set I take from the proof file ("Which set", after Proposition 5.2) and from an earlier report. I did not try to find out whether it is true or false for the class of all programs.
* No work of the literature was opened, and nothing was looked up outside the repository. For Section 12 I compared the three changed places with the text before and with the proof file's account of the source.
* Of the note I read the parts named under "What was read and run": Section 0, Sections 3.3 to 3.6, Section 6.2, Section 7, and single paragraphs of Sections 3.7, 8.6, 9.5, 10, 12 and 13. Sections 1, 2, 3.1, 4, 6.1 and 11, Section 5 but for its head, most of Sections 3.2, 3.7, 8, 9, 10, 12 and 13, and the reference list I did not read. A sentence there that speaks against a changed passage would have escaped me, unless the searches for "data in view", "minimum rule", "frozen", "kl(" and the letter b in Section 3.3 found it.
* Of the proof files I read the places named above. I searched `proofs/assumptions.md` for further sentences on the guard F3 and found the one of F5. I did not search the other proof files, or the rest of this one, for further descriptions of the note that the two commits made out of date.
* The claims of `verification/README.md` about step 9 and the earlier steps I did not check, except the count of marked replacements (F11).
* `references.md`, `research/sections/references-short.md`, the orchestration files other than `assemble.py` and `patches.py`, and the notes for the lead in the section sources other than `shift-abstain.md` were not read. Of `last-edits-check.js` I read two lines.
* Of the scripts of the project I ran `assemble.py`, in a copy, and `verification/code/final-edits_check.py`, once. No other script was run.
* I did not assemble a note with the replacements that I propose. Each new text of F1 to F4 was written against the source line, and I checked that none of them is in the files already; I did not check how often its sentences would then occur.
* How the note looks in a Markdown viewer was not checked; only the source was: empty lines, headings, table lines, list marks and brackets.
