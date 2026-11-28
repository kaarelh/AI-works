# Verification

This folder holds the record of how the note and its proofs were checked. All checkers were AI models (Claude models of two tiers); each report says what its author read and ran, and what it did not. No human has checked the mathematics.

## How the proofs were checked

The note has eight parts. For each part KEY (`rehearsal-core`, `hellinger-runs`, `lower-bounds`, `one-mind`, `shift-abstain`, `property-batch`, `property-online`, `assumptions`):

1. A prover wrote the proofs (a working file, kept on the working branch under `research/`).
2. `KEY-check.md`: a referee went through that file line by line, recomputed the constants and tested statements numerically.
3. `KEY-attack.md`: an adversary looked for counterexamples by exact computation on small instances, for hidden assumptions, for prose that claims more than the theorems, and checked the citations.
4. An editor verified and decided every finding, corrected the proofs into `../proofs/KEY.md`, and wrote the text of the part for the note. The last section of each proof file, "Checking", lists the findings and decisions.
5. `KEY-second.md`: a second checker read the statements that the editor had added or changed and that no independent verifier had seen, and compared the note's text with the proof file. A fixer decided these findings (subsection "Second check" of the proof file).

The reports of steps 2 and 3 refer to the statements by the numbers of the provers' drafts. These mostly agree with the numbers in `../proofs/KEY.md`; where they differ, the "Checking" section says so.

## How the assembled note was checked

6. Five referees read the note as assembled on 16 November 2026: `referee-reader.md` (as the reader for whom it is written), `referee-math.md` (the mathematics as printed, and every pair of an upper and a lower bound against each other), `referee-consistency.md` (labels, cross-references, the same quantity everywhere, the numbers of Section 11), `referee-references.md` (the references and Section 12), `reproduction.md` (a re-run of every script).
7. `referee-round.md` lists every finding of these five reports with the decision. One editor per part applied them to the text of that part (subsection "Referee round" of each proof file); the lead rewrote Section 0 and corrected Sections 11 to 13.
8. `KEY-referee-round.md`: a second reader examined what each editor had changed in step 7, in particular everything that only that editor had seen. A fixer decided the findings (heading "Second reader" in the same subsection of the proof file).
9. The note was assembled again and read by four more referees: `final-section0.md` (the lead's Section 0, Sections 11 to 13, the reference list and the README against the rest), `final-consistency.md`, `final-reader.md` (whether the six major findings of the first cold reading are answered), `reproduction-2.md` (a re-run of the scripts written since step 6). The lead decided their findings; the section "The last reading" below says how.
10. Two more readers examined what the lead had changed in answer to `final-reader.md`: `final-edits-check.md` (each changed sentence against the proof files, with the numbers recomputed) and `final-edits-consistency.md` (pointers, letters and terms, and every place that describes the batch rules, compared with one another). The lead decided their findings; the same section says how.

## Statements added after the first reading of the note

Two statements were added in answer to finding F4 of `referee-reader.md`, which said that the note set aside a published result on batches in one line.

* **Proposition Ab5** (Theorem 7.6 of `../proofs/shift-abstain.md`), written by the lead. `shift-abstain-ab5-check.md` went through it line by line, on 7.3 million exact cases, and read the source (Goldwasser, Kalai, Kalai and Montasser 2020) again; `shift-abstain-ab5-attack.md` tried to break it. Neither refuted an item of the theorem. Two sentences of the note's text were false in one of two readings and were corrected: the second claim of part (b) does not hold for a batch made of the calls of whole runs, and in part (c) the further questions must be drawn from the positions of the batch and not from its distinct inputs. A sharper count (item 3a), a form for batches of runs, and the account of the source were added. Decisions: Section 12.7 of the proof file.
* **Theorem Ab6** (Theorem 7.11 of the same file), written by the lead. `shift-abstain-ab6-check.md` and `shift-abstain-ab6-attack.md` examined it, on about two million and ten million exact cases. Neither refuted an item. One intermediate inequality in the proof of item 3 was false when the rule makes no step (it read 0 < 0) and was corrected; no bound changed. The adversary's one major finding was on the lead's summary in Section 0, which said that a task drawn afresh "is refused with probability below" the bound of part (b); the bound is on the set refused for a given batch, and a single task submitted as a batch of its own can be refused far more often (exactly 0.891 against a bound of 0.186 in one instance). Section 0 and the note's text of Ab6 now say this. Three conditions were added to the statement of what the rule needs (the batch and its coins fixed before any run is delivered; runs computable in advance without side effects; coins drawn by the rule). Decisions: Section 12.9 of the proof file.

## What was found, in brief

* *Steps 2 to 4.* The first two reports on each part found errors in the provers' drafts and in the lead's plan, and the editors corrected them. The larger ones: the density-ratio bound stated with the visit measures of the rehearsal runs is false by a factor of order L/ln L; the bounded-damage form of the low-stakes theorem needs runs of exactly L calls; coverage holds for each property fixed in advance and not "for all at once"; "the asking cannot stop" in an open system is false for a fixed class, where it cannot stop early; a member of the class under low stakes is not always as good as the committee; the rule with one rate has no fast one-sided bound. Each proof file's "Checking" section has the full list.
* *Step 5.* No statement of a proof file was found wrong. The findings were on the note's text: missing hypotheses in table cells and summaries, one false general sentence on abstention for a human who varies, attributions.
* *Step 6.* No theorem was found wrong. The reader's report had six major findings, all on how Section 0 presented the results: it stated the imitator built from tests as if the human were no longer answering; it contradicted R6(c); it gave no readable answer on failing obviously; it set aside the published result on batches; it mentioned in one line that the human reads what the imitator wrote; and it called a bet "a faster route" although the bet keeps the factor K. The referee of the mathematics found six sentences false as printed (that contradiction, one constant rounded the wrong way, three inequalities without their range, one misstated hypothesis) and three gaps (two definitions and one argument missing). `referee-round.md` has every finding.
* *Step 8.* The second readers found no changed statement wrong in any part. One sentence of Section 9.2 had lost a hypothesis of the proposition it restates and was corrected. One fixer narrowed Pr2(c) to a deterministic human; the theorem behind it is stated for functions, so the narrower sentence is what is proved, and the example that shows the wider reading false has been seen by that fixer only. The other findings were on wording, letters and pointers.
* *Step 9.* See "The last reading" below.

## The last reading

*Step 9.* None of the four reports found a theorem wrong, and none found a statement of the note that contradicts another.

* `final-consistency.md` (the whole note, read once, with mechanical checks of labels, pointers and citations): one sentence of Section 0 gave a factor wrongly (the threshold rule's gain over R1 is ln(1/η), not log₂(1/η)); nine findings on wording and on the conventions for labels and terms. All ten were applied.
* `reproduction-2.md`: the 39 scripts written since the first re-run and the three toy computations were run again. All outputs are identical to the saved ones, except that one script prints its run times. Every number of Section 11 agrees with the outputs.
* `final-section0.md` (the lead's own sections, sentence by sentence against the rest): Section 0 had one false sentence (the same factor) and four places that left out the hypothesis which carries the result (a class of functions for R6(b) and for I1, one posterior draw per rehearsal run for I1, a time bound for S2, and for Ab6 a batch fixed in advance after a rehearsal). About a dozen further sentences lacked a qualifier or a label. Section 11 was right in every number; Sections 12 and 13 had six sentences worded too widely; one reference had no citation. The README repeated two of the omissions. All were applied.
* `final-reader.md` (a cold reading by a reader in the researcher's place): the six major findings of the first cold reading are answered, and no finding of this reading is major. Its fifteen findings (FR1 to FR15) are mostly on the two statements added last, Ab5 and Ab6: Section 0 and test 6 did not say that for a person their price is as far out of reach as the rest; nothing said that they are not proved for a human who varies, or for a pool of people; and nothing said that the known bound b on which they rest is something the data cannot confirm. The other findings: terms used in Section 0 before they are defined, the reach of coverage in numbers, what became of the researcher's own objection to the property idea, a guide to a first reading that led into a part which cannot be read alone, and paragraphs of limits that ran for 400 words without a break.

What the lead did with FR1 to FR15. All were applied, most with the report's own replacement text. Several were reworded; in five the replacement said slightly more than is proved, or less than it could: the sentences on what the data show about the bound b (the data can refute b ≥ K, when no function of that weight fits them, but cannot confirm it); the summary of the batch rules in Section 9.5 (the certain bound on errors needs no questions, and the questions buy that little is refused); the sentence on a pool of people; the guard on an internal variable in test 1 (covered where the variable is determined by the input); and the sentence on rocks before the batch rules. The reader marked four of its replacements as its own inference or arithmetic; these are the sentences that step 10 was asked to check first. Of the passages that the report lists as better moved to the proof files (FR9), three were cut: the account of scaffolds under Ab5, which Ab6 replaces; two remarks on a sharper count, which are items 3a of Theorems 7.6 and 7.11; and the paragraphs that went through fifteen answerable objections one by one, which Section 8 of `../proofs/assumptions.md` holds. The other eleven (FR9(d) to (n), about 4,000 words of constructions and variants in Sections 3 to 6 and 8) were left in place: each is marked off as a proof, an idea or an example; they went through the checks above in their present wording; and cutting them would have needed one more round of editing and checking for a gain in length only. The note therefore remains long, about 50,000 words.

*Step 10.* (The two reports of step 10 were being written when this file was last changed.)

## What nobody checked

* No human has read the proofs.
* Twenty-five of the works cited were opened by nobody in the project; the statements taken from them rest on another work that was read, on a search result or on memory. `../references.md` says for every entry how it is known.
* Each fixer of step 8, and the fixers of the two added statements, list at the end of their record in the proof file what only they have seen: mostly the final wording of corrected sentences, a few short arguments, and their own check scripts.
* The probability statements were tested on instances small enough to enumerate, where the bounds are loose; such tests cannot detect a constant that is wrong by a small factor. For the constants the evidence is the checks by hand, by two or three readers each.
* Statements about the class of all programs (the complexity of tests, what a rule refuses) were computed on finite classes only.
* The computations of Section 11 illustrate the theorems on a toy system; they prove nothing.
* `reproduction.md` and `reproduction-2.md` name the scripts that need an argument, the package `sympy`, more than ten minutes or more than 4 GB.

## Files

| files | what they are |
|---|---|
| `KEY-check.md`, `KEY-attack.md`, `KEY-second.md`, `KEY-referee-round.md` | the four reports on part KEY (steps 2, 3, 5, 8) |
| `referee-reader.md`, `referee-math.md`, `referee-consistency.md`, `referee-references.md`, `reproduction.md` | the five reports on the note of 16 November (step 6) |
| `referee-round.md` | every finding of step 6 with its decision (step 7) |
| `shift-abstain-ab5-check.md`, `shift-abstain-ab5-attack.md`, `shift-abstain-ab6-check.md`, `shift-abstain-ab6-attack.md` | the reports on the two statements added later |
| `final-section0.md`, `final-consistency.md`, `final-reader.md`, `reproduction-2.md` | the reports on the reassembled note (step 9) |
| `final-edits-check.md`, `final-edits-consistency.md` | the two reports on the lead's last edits (step 10) |
| `code/` | the checkers' scripts with their saved outputs |

Paths in the reports that begin with `research/` refer to working files that stay on the working branch.
