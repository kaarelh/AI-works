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

(The four reports of step 9 were being written when this file was last changed.)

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
| `code/` | the checkers' scripts with their saved outputs |

Paths in the reports that begin with `research/` refer to working files that stay on the working branch.
