# The referee round: what was found and what was done

Five referees read the note as assembled on 16 November 2026: `referee-reader.md` (a cold reading for the researcher), `referee-math.md` (the mathematics as printed), `referee-consistency.md`, `referee-references.md` and `reproduction.md`. None found a theorem wrong. The reader's report had six major findings, all on how Section 0 presented the results; the referee of the mathematics found six sentences false as printed (a contradiction between Section 0 and R6(c), one constant, three missing ranges, one misstated hypothesis) and three gaps (two definitions and one argument missing).

This file lists the decision on every finding. The lead decided the general questions (`research/orchestration/apply-notes.md` on the working branch) and the findings on Sections 0, 11, 12 and 13; one editor per part decided the findings on that part and recorded them, with the old and the new text, in the subsection "Referee round" of the section "Checking" of the proof file `../proofs/KEY.md`. The tables below are the editors' own lists, shortened to the decision; the proof files have the detail.

After the editors, a second reader examined each part's changes (`KEY-referee-round.md`), and a fixer decided those findings (recorded under "Second reader" in the same subsection of the proof file). Then the note was assembled again and read by four more referees (`final-section0.md`, `final-consistency.md`, `final-reader.md`, `reproduction-2.md`).

## The lead's decisions (Sections 0, 11, 12, 13, the lists of references, README)

| report | finding | decision | what was done |
|---|---|---|---|
| reader | F1 | applied | Section 0, the answer on the property idea: Pr5 is stated with the human answering every question and the imitator committing first; Pr6 is stated as the form after the human has left, with its assumptions. |
| reader | F2 | applied | Section 0: the sentence that one program is impossible for a human who varies is gone. A separate answer "Copy or predictor" states R6(b) with its confidence, the failure of a posterior draw, R6(c) and H2, the steeper prior, and what does not make the program a copy. The answer on Solomonoff induction is separate and points to Sections 4.1, 6.1 and 11. |
| reader | F3 | applied | Section 0: "Failing only obviously costs more than failing rarely" is an answer of its own, in sentences that need no later section: the mixture's errors are not marked; the threshold rule on the rehearsed system (Ab1); the minimum rule and why a sound parameter makes it refuse (Ab2, N4); the rules for batches (Ab5, Ab6). |
| reader | F4 | applied in other words | The counterpart of the published result on batches was worked out and proved (Proposition Ab5, Section 7.4), and extended to whole runs of a rehearsed scaffold (Theorem Ab6). Both were examined by two referees each (reports shift-abstain-ab5-*.md and shift-abstain-ab6-*.md). Section 0, Section 9.5, test 6 of Section 10 and open question 8 say what they give and what they do not. |
| reader | F5 | applied | Section 0, the answer on what the note does not give, has the sentence on the human reading what the imitator's runs wrote; the paragraph is in Section 9.5 (editor of assumptions). |
| reader | F6 | applied | Section 0: the bet on a class without patches is said to change the rate and leave the factor K, with the number of rounds below which I1 says nothing; open question 2 likewise. |
| reader | F7 | applied | Section 0 opens with a paragraph "In short" that states the price, that every bound on imitation is empty for a person, what can be afforded, and that most statements are known; the answer on what the note does not give lists the further limits. The list of bets opens Section 9 (editor of assumptions). |
| reader | F8 to F12 | applied | Section 0: the heading on lower bounds says "in the worst case over classes"; N2 with its class, range and the price of reuse (N2d); the heading on low stakes names the fixed fraction and says that the tolerance is assumed; S5 and the quantifiers of N7; the shift that decomposition produces (S4(i)) and the guard (R7). |
| reader | F13(c), F15, F18, F20 items 1 and 2, F24, F30 item 1, F33 items 4 and 7 | applied | Section 0: "A guarantee and a check"; "Every bound on imitation is in K"; terms defined at first use (class, Bayes mixture, unfaithful calls, memorisers, open system, whitelist, class without patches); the qualifiers of the coin example and of Pr2; sentences in the place of fragments. |
| reader | F22 item 4, F33 item 6 | applied | Section 11: the column head of the table; the remark that for L = 16 the second system tolerates no fault. |
| reader | F25, F26, F34 | applied | R6(a) is cited in Section 11 in the form in which Section 5.1 now states it; the note has a list of references and `references.md` exists; README.md was rewritten from the new Section 0. |
| mathematics | F1, F19, F22, F27, F37 | applied | Section 0: no contradiction with R6(c); R6(b) with its confidence; N2 with its class and range and the condition for "cheaper to let the human make the calls"; "Every bound on imitation is in K"; N7 with the range of the number of questions. |
| mathematics | F2, F20, F39(ii), (iii) | applied | Section 12 has 2.9642; Section 13, item 3, has the + 3 of the halved weights; Section 11 cites R6(a) as L·(i₀ − 1); the status of R6(c) is the same everywhere. |
| consistency | N2, R6(b), N7 and the price of shifts in Section 0; 2.9641; R6(c); E1; the last round; additive work; letters of Section 12 | applied | Sections 0, 12 and 13 as described in the report; the last round (Section 13, item 6) is now stated from Propositions 6.3 and 6.4 of `proofs/rehearsal-core.md`, which the lead read for this. |
| references | its Section 3 for Sections 12 and the lists; findings 11 to 15 | applied | The final Section 12 and the two lists are the referee's; the lead added the sentences on Ab5 with entries for Goldwasser et al. (2020) and Goel et al. (2023), and the corrections that the editors of the parts sent (letters of the cited bounds, the halving algorithm, Spencer's game, the term "low stakes"). |
| reproduction | 1 (the constant 2.9641), 2 to 6 | applied / noted | The constant is corrected. The remarks on scripts that need an argument, `sympy`, more than ten minutes or more than 4 GB are recorded in README.md and in the proof files. |

## Part `rehearsal-core` (Sections 1, 2, 3.1, 3.3 to 3.6)

What was done. I read research/orchestration/apply-notes.md in full, then the section source, the note, the four reports and the reproduction report in full, the second check of this part, and the proof file proofs/rehearsal-core.md (Sections 0 to 13 and 16 to 18 line by line). I decided every finding that concerns Sections 1, 2, 3.1 and 3.3 to 3.6 and rewrote research/sections/rehearsal-core.md accordingly. The lead's conventions are applied to the whole section: Protocol R is named in Section 2; r, r-hat and s_P in V1(a); X0 for the set of R7; "the deployed run"; "the ladder" dropped; "Paper 1 ... see References"; "of the order of 10^9 bits (Section 9.1)"; emptiness for a person at R3 and at V1(c); the labels "What it does not say.", "Idea." and "Proof."; parts cited by letter. The placeholder for the caveats and the stub of Section 3.2 are unchanged. Notes for the lead stand at the end of the file after a line of three hyphens. In proofs/rehearsal-core.md I changed no numbered statement; I added passages marked "(editor, referee round)": the entries on letters and labels in Section 0, a corrected sentence after Theorem 5.1 (math F21), three paragraphs after Proposition 5.6 (no hypothesis fits; in bits; where the argument comes from), a parenthesis in the proof of Theorem 13.1(b3), Section 16.5 and Section 18.5 "Referee round". I wrote proofs/code/rehearsal-core_referee_round.py with its saved output (9 seconds, run under a 4 GB limit; its standard output equals the saved file).

What was checked, and how. (1) Every replacement proposed by a referee was compared with the proof file before use. Three were corrected: the reader's "fewer than log2(delta n/L) bits" for R7 is exact only for a prefix-free language of programs; his "for a given number of questions" is not what Proposition 5.3 states; the last sentence of his replacement for the reading of K was reworded to what Remark 4.4(d) gives. (2) The argument now printed for V1(c) is the proof of Theorem 13.1(b3); I went through it by hand and checked it by exact computation (identity Delta(B_P) = beta(A)/L on 40 instances with all 64 tests; the exact joint law of the recorded differences in 54 cases plus a case made tight; the one-sided Hoeffding step). (3) R7 when no hypothesis fits the recorded answers: exact enumeration of 8 rounds with a class of three functions, two humans outside the class and three fall-back imitators, for all seven sets; the sum over the rounds stays below L. (4) Every new number (6.9*10^5 answers and 347 working years; the thresholds K ln 2 and L K ln 2; 9 and 13 bits; 7*10^10 answers; theta times the number of critical steps between 1/2 and 1; 0.01 L and 0.1 for 300 rounds) is in block 3 of the script. (5) The corrections of the second check (N1 to N8) and those the referee of the mathematics marks as already corrected (F3, F29, zeta) are in the file. (6) A mechanical pass: all 28 numbered pointers of the section resolve to a statement of the cited proof file or are citations of the literature; none of the retired terms or letters remains. (7) The assembly was run five times in scratch copies of research/ under /tmp/claude-0/-home-user-AI-works/45ab58da-204e-5042-9d88-71bbd9750f58/scratchpad/rc-editor/ (last copy: asm5); it finds every marker and heading, cuts off my notes, and places the new blocks of the assumptions editor (the three sentences in Section 1, Section 3.7) correctly. I read Sections 1 to 3 of the scratch note cold twice and changed wording after the first reading. note.md in the project was not touched (its time stamp is unchanged), no git command that changes anything was run, and no web query was made. (8) I ran proofs/code/rehearsal-core_editor_second.py again in a scratch copy, because the reproduction report had not run it: identical output in 13 seconds.

What was not checked. I opened no literature. I did not referee again the statements of this part that the earlier verifiers checked; Propositions 5.3 and 5.5(b), the integrability in Lemma 4.1 and Proposition 13.4, which the referee of the mathematics did not check, rest on the first-round verifiers and the second check as before. Of the statements of other parts that my text now cites I read the statements only (Remark 3.2a and Corollary 3.2' of proofs/assumptions.md, the latter with its two-line proof; N8 as printed in the note). Section 3.2 and the caveats are not mine and were not edited. The note text of my source grew from about 3020 to about 4435 whitespace-separated tokens; each addition is a definition, a hypothesis, an argument or a sentence on what a statement does not give that a finding or a convention asks for.

| report | finding | decision |
|---|---|---|
| reader | F13(a): R7 in bits | applied in other words |
| reader | F13(b): one question in a region says nothing about the answers there | applied in other words |
| reader | F13(c): coverage is called a check in Section 0 | already settled |
| reader | F13(d): the argument of R7 is the researcher's random-stopping argument | applied |
| reader | F16, first half: how K is to be read in Sections 3.1 to 3.4 | applied in other words |
| reader | F18: "the run that counts" | applied |
| reader | F18: "the ladder" | applied |
| reader | F18: "Protocol R" never introduced | applied in other words |
| reader | F18: "Paper 1" at its first use | applied in other words |
| reader | F19: r, r-hat and s_P in V1; X0 for the region of R7 | applied |
| reader | F20, item 4: "350 years" | applied in other words |
| reader | F20, item 5: "More questions per run" | applied in other words |
| reader | Part G: say at R3 that the bound is empty for a person | applied |
| reader | F10, as it bears on R3 (the tolerance is assumed and never tested; replication) | applied |
| reader | F11, part for Section 3.6: S5 has four lines | applied |
| reader | F28, remark on Section 3.1: the plain account of why n below K is empty | applied in other words |
| reader | Part A, cold reading: "Freeze an imitator A" does not say which; the purpose of R3a is not stated | applied |
| reader | F31: one statement per number; the result first | already settled |
| reader | F33, item 2: one label after a statement; one label for a sketch | applied |
| reader | F20, item 3: the caveats of Section 1 stand before the protocol | already settled |
| reader | F32, item 2: one form for the order of K | already settled |
| math | F3: the range n ≥ K/2 of Theorem 9.2 | already settled |
| math | F5: V1(c) has no printed argument | applied |
| math | F9: R7 when no hypothesis fits the recorded answers | applied in other words |
| math | F12: "Compute", a trial need not end | already settled |
| math | F16: "Protocol R" | applied in other words |
| math | F16: "outcome" of a run | applied in other words |
| math | F16: "unfaithful run" | applied |
| math | F16: "Paper 1" not identified | applied |
| math | F21: "It is empty for n below L·K ln 2" | applied in other words |
| math | F24: recorded frequencies are counted over all m rounds | applied |
| math | F25: ρ and s in V1(a), σ in R3a | applied |
| math | F29: the hypothesis of the recoverable form | already settled |
| math | Section 7 of the report: "closed system" is used and not defined | applied |
| consistency | F14: ρ has two meanings in Section 3 | applied |
| consistency | F16: σ and s are overloaded in Section 3 | applied in other words |
| consistency | F20: "Protocol R" is used but never named | applied in other words |
| consistency | F22: unit of "350 years" | applied |
| consistency | F25 ("finding 19" in the lead's decisions): add "(not independently checked)" at four pointers | rejected |
| consistency | F13: the loss of the last round is quoted inconsistently | already settled |
| references | Section 3, item 2: "Christiano's term" | applied |
| references | The Azuma–Hoeffding inequality is named without a reference | applied |
| references | Section 4 of the report: Solomonoff (2008) and Christiano (2021) were opened by nobody in this project | applied in other words |
| second-check | N1 to N8 of verification/rehearsal-core-second.md | already settled |
| reproduction | No mismatch in this part; two scripts need more than ten minutes or were not run | already settled |

*What only this editor had seen when the round ended* (11 items; each was then given to the second reader of the part): see `rehearsal-core-referee-round.md`.

## Part `hellinger-runs` (Sections 3.2 and 5.2)

I edited the section source for Sections 3.2 and 5.2 and, where the record required it, the proof file of the part. No statement, bound or hypothesis of the two sections was changed. The changes are a definition, labels, pointers, one printed proof and wording. note.md was not edited and no git command that changes anything was run.

WHAT WAS DONE. Section 3.2: Lemma L4 now defines the squared Hellinger distance in its statement, writes H²_j for the distance at call j (h_j is the history, as in Section 1), has its status and the source of the constant 7 in its head, and is followed by a complete proof of all three parts (257 words), by a paragraph on the constants and by "What it does not say" with the converse and its factor L. Theorem R2 has a complete proof with the step to expectations, and a paragraph "What it does not say". The paragraph on the factor L cites N6 of Section 4.5 with its constant, states the bound for two samplers (Proposition 3.5) and names Proposition 3.4 as a variant. Section 5.2: the labels "Idea" and "What it does not say" for H1 and H2; the two additions that the fixer had offered (both are correct); one sentence that attributes the weights w^λ to the researcher's notes and Paper 2; N6 (Section 4.5) in the paragraph "Cost"; the letters M and n removed from the sentence on the progressive mixture rule. Block (i) grew from 419 to 982 words and block (ii) from 700 to 998. In proofs/hellinger-runs.md I rewrote the sentences on N6 and L4 in the paragraph "Labels", added Remark 2.13 (the dictionary between the printed proof and Lemma 2.10), Section 7.7 (the script of this round, and what the reproduction report says about the saved outputs) and the subsection "Referee round" of the section "Checking", which has one decision for each finding with the old and the new sentence. Each of these passages is marked "editor, referee round". The earlier editor's notes at the end of the section source are kept word for word, and mine are added after them (points 7 to 13 for the lead).

WHAT WAS CHECKED, AND HOW. By hand: I read Lemma 2.2, Theorem 2.1, Proposition 2.5, Lemma 2.10 and Corollary 2.11 line by line and wrote the printed proof from them. I compared the reader's proposed idea for L4 with the proof: each of its sentences is correct, and it covers part (a) only. I re-derived the regret bound and the bound for events of Theorem 4.2, Example 4.6 with the threshold L ≥ 6, Proposition 4.7(a) and (b), Theorem 5.1 with Lemma 5.0, Example 5.4, and Theorems 5.5 and 5.7 at α = ½ and λ = 2. I checked the arithmetic of consequence 2 of Theorem 6.3 of proofs/lower-bounds.md from its display. By script: proofs/code/hellinger-runs_referee_round.py runs in 37 seconds, all its assertions pass, and a second run reproduced the saved output byte for byte. It tests every step of the printed proof on 200000 laws and on 3000 scaffolds with early stops and answerers that see the history, the three pointwise inequalities in exact rational arithmetic, the converse and its example, the Jensen step of R2, Example 4.6 by enumeration of all records for N ≤ 4, Example 4.4, and it recomputes Example 2.8(ii) from its description in 30-digit arithmetic (ratio 2.96399241 and c* = 2.9641471573…, the values of the proof file). I also ran hellinger-runs_editor_second.py again; it reproduces its saved output. Assembly: I copied research/ to /tmp/claude-0/-home-user-AI-works/45ab58da-204e-5042-9d88-71bbd9750f58/scratchpad/assembly and ran assemble.py there. It exits with 0, both blocks arrive whole and exactly once, no editor's note reaches the note, and note.md in the project was not written. I then read Sections 3.2 and 5.2 in the scratch copy and made four changes after that reading: a sentence that says what "protocol" means in Section 3.2, a shorter sentence on the steeper prior because Section 5.1 now has a paragraph on it, and two phrases.

WHAT WAS NOT CHECKED. I did not read the proof of Theorem 2.7 line by line. Propositions 3.4, 3.5 and 3.6 and Lemma 3.4a were read, not re-derived. The proof of the display of Theorem 6.3 of proofs/lower-bounds.md was read, not re-derived. I opened no source of the literature and made no web query; what the two sections say about the literature rests on the readings recorded in the proof file. For the attribution of the steeper prior I read the project's digest of the researcher's notes (summary point 8 and Section 2.4) and the abstract of Paper 2, not the notes themselves. Of the older scripts of the part I ran only the one named. The other editors were writing at the same time: my last reading of the assembled sections used their sources as they stood at about 11:30 on 28 November.

| report | finding | decision |
|---|---|---|
| reader | F18, row "squared Hellinger distance" (normalisation not stated) | applied |
| math | F6 (the squared Hellinger distance is not defined) | applied |
| consistency | Letters (the lead's convention): H²_j for the squared Hellinger distance at call j | applied |
| reader | F19 (letters with several meanings: σ, s, N, r), with math F25 and consistency F16 | already settled, and one change of my own |
| reader | F21, item 1 (the idea of the proof of L4 does not convey the idea) | applied in other words: the proof is printed |
| consistency | F12 (the pointer for L4 should name Corollaries 2.3 and 2.11) | applied |
| reader | F33, item 5 ("have 10²·log n") | applied in other words |
| reader | F32, item 1 (one upper value; the hedge where the uncertainty is) | applied in other words |
| reader | F20, item 6 ("Close runs do not make single calls close, except with a factor L") | applied in other words |
| consistency | F24, first half (a sentence that describes how the note was produced: "Parts (b) and (c), added during verification and checked by the editor") | already settled |
| math | F17 (R2(b): the clause on the number of rounds is true of the middle expression only) | already settled; reworded |
| math | F15 (proof of R2: the step to expectations in (b)) | applied |
| math | F36 (five sentences: "beyond a constant factor"; "below ε"; r independent runs and expected total variation; "in the same expectation"; L ≥ 3 odd) | already settled |
| reader | F32, item 2 (the order of K for a person), with the lead's convention that a main result says where it is empty | applied |
| consistency | F1 (major): the label N6 is stated twice; with math F7 and reader F25(a) | applied, by the lead's convention on N6 |
| math | F7 (Section 3.2: two different statements are called N6) | applied |
| reader | F25(a) (two statements are called N6) | applied |
| reader | F33, item 2 (the labels "What it does not say" and "Idea"), with the lead's convention | applied |
| reader | F31 (the result before the construction) | applied where it was a matter of the order of sentences |
| second-check | The fixer's first offer (N7): "(so H1 fails once L ≥ 6)" after "against ln 2/N" | applied |
| second-check | The fixer's second offer (N8): the pointer "(Remark 5.3 there)" after "for maximum likelihood" | applied |
| reader | F2(d), with the lead's convention on attributions (the weights w^λ are the steeper prior of the researcher's notes; Paper 2) | applied |
| references | Section 4 of the report: Barron and Cover (1991), Barron, Schervish and Wasserman (1999), Catoni (1997) and Yang (2000), cited in Section 5.2, were opened by nobody | applied as the lead rules on marks of checking |
| references | Section 9 of the report: whether the problem of Grünwald and Kotłowski is solved rests on few searches | already settled |
| references | Section 3 of the report (15 sentence replacements) and Section 2 (attributions A1 to A10) | already settled: none concerns Sections 3.2 or 5.2 |
| reader | F32, item 3 (marks of unfinished checking in the text) | already settled |
| consistency | F25, which the lead's decisions call finding 19 (add "not independently checked" at four pointers) | rejected by the lead |
| math | Section 3.2 and 3.4 of the report: for L4 the note printed an idea that the referee did not complete; the last two sentences on the per-call mixture, the two forms in expectation and Example 2.8(ii) were not checked by him | applied in part; no statement changed |
| reproduction | Two saved outputs were made with the argument `fine`; one row of the linear programme needs more than 4 GB; `hellinger-runs_symbolic.py` needs sympy | applied in the proof file |
| lead's conventions | Section 3 of the decisions file, applied to the whole section | applied |

*What only this editor had seen when the round ended* (10 items; each was then given to the second reader of the part): see `hellinger-runs-referee-round.md`.

## Part `lower-bounds` (Section 4; Theorem N3 and Proposition S2 in Section 6.1)

Section 4 and the block of Section 6.1 (Theorem N3, Proposition S2) are rewritten in /home/user/AI-works/principled-imitation/research/sections/lower-bounds.md. No statement was found wrong, and no bound or constant was changed. One statement is new and has been seen by me only: Remark 4.4a of the proof file, which the note uses in one sentence of "What S2 needs".

WHAT CHANGED IN THE TEXT
- Order: N2, N2b, N5 and N6 state the result first, then "The class and the scaffold" (N6: "The classes"). N2c states its bound first, then Protocol AB. Nothing was split or renumbered. Each statement has a short name.
- Added from the proof file: the ranges of N2d(a) and (b), the cut-off of the scaffold of N5, and hypotheses that had been left unsaid (0 < a ≤ 1/2 in N3, 0 < δ < 1 in N2c, K ≥ 1 in N6, d ≥ 1 in N2b, k ≥ 0 and g ≥ 1 in N5).
- S2 is now a proposition with its status, stated through S1(a) and placed before "What S2 needs".
- Conventions of the decisions file: X₀ for the region of N1 and X₁, …, X_N for the sets of N3; K(X₀) defined at first use; "Paper 2 (see References)"; "audit" defined where it first occurs; the letters of Protocol AB explained; "K of the order of 10⁹ bits (Section 9.1)"; "What it does not say." after N1, N2, N2b, N2c, N5, N6, N2d, N3 and S2; "Idea." and "Proof."; N2c, N2d and S2 say that their bounds in K are empty for a person.
- The pointer convention "there" is replaced by "Numbers refer to `proofs/lower-bounds.md`"; the block names the file at every pointer.
- Section 4 grew from about 1,500 to about 4,500 tokens, the block from about 300 to about 920; the limits were declared not binding, and Section 4.3 was one of the sections the reader could not follow cold.

PROOF FILE (/home/user/AI-works/principled-imitation/proofs/lower-bounds.md)
- Passages marked "(editor, referee round)": the head; the letters in Section 0; after Proposition 1.8; Consequences (i) of Proposition 3.7; Remark 4.4a (new); after Theorem 6.3; a table for the new script in Section 8.
- New subsection 12.5 "Referee round" with a table of 31 decisions. No statement that existed before was changed.

WHAT I CHECKED, AND HOW
- Read apply-notes.md, the four reports in full, reproduction.md for this part (no finding: the eleven scripts reproduce), the note, and Sections 0 to 7, 11 and 12 of the proof file. Each proposed replacement was compared with the statement and proof it restates.
- Two proposals were corrected. The reader's text for Protocol AB (marked (*)) calls its two kinds of step "two phases"; in Theorem 3.3 they alternate. The reference to Yu 1997 was moved behind the pointer to the proof file: without "there" it read as if Theorems 6.1 and 6.3 were Yu's.
- Read Proposition G.5 of Paper 2 in the repository's source (paper-steeper/sections/app-limits.tex; the number confirmed in the PDF text) and worded the sentence after it.
- Wrote /home/user/AI-works/principled-imitation/proofs/code/lower-bounds_referee_round.py (standard library, about 23 s, saved output reproduced byte for byte). It tests:
  - the bounds of N2, N2a and N2b from the displays of their proofs, exactly;
  - Protocol AB as the note words it: the exact law of its execution in 3,834 cases, 87 of them with a run of the vote that meets an input no member's run meets;
  - the bound for random questions against the exact optimum in six cases;
  - the scaffold of N5 with its cut-off, by brute force over all rules with at most k replacements;
  - the arithmetic of N6 and N2d, the protocol of N3 for N ≤ 6, and the weights of Remark 4.4a.
- Assembled five times in scratch copies under the scratchpad (last: assembly5). Every marker and heading was found, both blocks arrive intact, each of the ten labels is stated once, and the consistency referee's pointer script resolves every pointer of my sections. note.md was not touched (still 10:48:52). No git command that changes anything was run.
- Read the assembled Section 4 and Section 6.1 cold in the scratch copy, in full on the first assembly and by diff afterwards.

WHAT I DID NOT CHECK
- The proofs of the statements that both verifiers or the second check had checked were read, not re-derived line by line.
- No outside literature was opened and no web query made. The sentences on Cohen, Hutter, Bengio and Russell, on Bshouty and on Hanneke and Yang follow the report on the references.
- R1, R2, R3, R7 and S1, which the text cites, belong to other parts.
- The eleven older scripts of this part were not run again; reproduction.md records their re-run.

| report | finding | decision |
|---|---|---|
| reader | F18, row K(Q) | applied in other words |
| reader | F18, row "Paper 2" | applied |
| reader | F18, row "Protocol AB" (letters not explained) | applied |
| reader | F18, row "audits" | applied |
| reader | F18 row S2; F20 item 13; F25(b); F33 item 7 (S2 cited, never stated, no status) | applied in other words |
| reader | F20 item 7 (the sentence on a human "who may answer any string": say what it is for, or leave it out) | applied in other words |
| reader | F20 item 8 | applied |
| reader | F20 item 9 (*) (N2a: what z is) | applied in other words |
| reader | F20 item 10 (*) (Protocol AB cannot be read; "their number") | applied in other words |
| reader | F25(a) (two statements called N6) | already settled |
| reader | F31 (N2, N2b, N5: the result before the construction) | applied |
| reader | F19 (letters with several meanings: A, Q, a, β, N) | applied in other words |
| reader | F32 item 2 ("K near 10⁹ bits") | applied |
| reader | F33 item 2 (label after a statement) and Part G (say where a bound in K is empty) | applied |
| reader | F8, F9 and log A.2 on lines 220 and 240 to 246 (Section 0 says more or less than Section 4) | already settled |
| math | F4 (K(Q) undefined in Section 4.1) | applied |
| math | F8 (N2d (a), (b): ranges missing) | applied |
| math | F10 (N5: cut-off of the horizon; n counted under f₀) | applied |
| math | F11 (the sentence on partners against the convention of Section 1) | already settled |
| math | F16 (S2; "outcome"; "unfaithful run"; "Paper 2") | applied |
| math | F26 ("The example repeats one question") | applied in other words |
| math | F28 (range of the bound for random questions; the class depends on the failure level) | applied in other words |
| math | F39, first bullet ("every law that such samplers produce") | applied |
| math | Section 7 of the report (β is also "a bound β" in the paragraph on S2) | applied |
| math | F7 (label N6 in Section 3.2) and F22 (Section 0 on N2) | already settled |
| consistency | F18 (K(·) undefined) and the lead's convention on the region of N1 | applied |
| consistency | F4 (price of all shifts of ℓ bits: 2^ℓ in two places, 2^(2/p_D/+1) in "What S2 needs") | applied in other words |
| consistency | F1 (N6 stated twice), F5 (Section 0 quotes N2 without its conditions), F29 ("with one check" in Section 13) | already settled |
| consistency | F25 (add "not independently checked" at the pointer to Proposition 3.10) | rejected |
| references | Section 3, item 3 (finding A7): Paper 2 and Cohen, Hutter, Bengio and Russell | applied in other words |
| references | Section 3, item 4 ("crediting Dasgupta" has no year) | applied |
| references | Section 3, item 5 (finding A8): attribution of Protocol AB | applied |
| references | Section 3, item 6 ("Assouad's method" without a reference) | applied in other words |
| second-check | N-1 to N-10 and the gap G (applied by the second-round fixer) | already settled |

*What only this editor had seen when the round ended* (9 items; each was then given to the second reader of the part): see `lower-bounds-referee-round.md`.

## Part `one-mind` (Section 5.1)

Section 5.1 is rewritten in /home/user/AI-works/principled-imitation/research/sections/one-mind.md. No statement, hypothesis or constant of R4, R5 or R6 changed. The assembly still passes on a scratch copy, and note.md was not touched.

**What changed in the section text**
- The heading is now "### 5.1 One program from rehearsal". The heading of Section 5 is written by assemble.py and is unchanged.
- The opening says that A1 to A3 and a closed deployment are assumed, that bare numbers refer to proofs/one-mind.md, and in corrected words that every bound containing K is empty for a person.
- R4 now carries its proof in ten lines in place of the idea, and a sentence on what Li and Zhang leave open.
- R5 states the result first, then (a) and (b), then the scaffold with the flag and the definition of a trap.
- R6 has the form L·(i₀ − 1) ≤ L·(2^K − 1) in (a), each part with its own hypotheses, and ideas for (b) and (c) written as sentences.
- A new paragraph says that the squared weights are the steeper prior of the researcher's notes and of Paper 2.
- The table has a line explaining its columns, and clearer cells.
- The earlier notes below the line are kept byte for byte; a note 7 is added.

The text grew from about 1185 to about 3430 whitespace-separated tokens. Most of the growth is the printed proof of R4, the description of the trap scaffold, the ideas of R6(b) and (c), and the paragraph on the steeper prior.

**What changed in the proof file** (/home/user/AI-works/principled-imitation/proofs/one-mind.md, each passage marked "(editor, referee round)")
- Three summary sentences "every bound is linear in K" are corrected.
- The letters of the note in Section 0 are brought up to date.
- Section 9, items 2, 3 and 7 record the sources read in this round.
- Section 7.6 has an entry for the new script.
- A new Section 10.5 "Referee round" has the table of decisions.
- No numbered statement, proof or constant changed.

**What I checked, and how**
- Every proposed replacement was compared with the statement and proof in the proof file before I used it. Three proposals were corrected: the reader's F21 item 2, two cells of F22 item 1, and the wording proposed for mathematics F13.
- The new script one-mind_referee_round.py runs in under a second with no failed check. It tests exactly the steps of the printed proof of R4 on 1008 random cases, the new summary sentence of R5 in both classes, and the numbers of the example after R4.
- one-mind_editor_second.py, which the reproduction report does not list, was run again and its output is identical to the saved one.
- Li and Zhang (arXiv:2412.07057v3) was read in the PDF text: Appendix A, Definitions 1 and 28, Algorithms 1 and 3, Theorem 3, Lemma 11, Lemmas 39 and 40.
- Paper 2 was read in its PDF and in sections/recovery.tex: abstract, footnote 1 of the introduction, Definition 6.1, Theorem 6.3, Proposition 6.6.
- The digest research/understand/notes.md was read for its summary point 8 and Section 2.4.
- The assembly was run six times on scratch copies of research/; the last copy is /tmp/claude-0/-home-user-AI-works/45ab58da-204e-5042-9d88-71bbd9750f58/scratchpad/asm6/note.md. Section 5.1 there equals the section source, every label and section it cites exists, and every numbered pointer exists in proofs/one-mind.md. I read Section 5.1 cold twice in these copies.

**What I did not check**
- Littlestone (1988) could not be opened: link.springer.com, homepages.math.uic.edu and ai.stanford.edu are not reachable from this session. "So named by Littlestone (1988)" rests on a search result that the references referee reports.
- The researcher's notes themselves were not opened, only the digest.
- Zhang (2006) was not read again; the pointers "Theorem 4.1" and "Section 4.4" rest on the proof file's record of the second round.
- No proof of the proof file was re-derived, except the steps that the new text restates.
- The fifteen scripts of the first round were not run again.
- Sections 1, 2, 3.2, 3.4, 5.2, 9.1 and 9.4, to which 5.1 points, were read as their sources stood between 11:17 and 11:30 on 28 November; other editors were still changing them.

| report | finding | decision |
|---|---|---|
| reader | F2(d): squared weights are the researcher's steeper prior | applied in other words |
| reader | F18, "traps" | applied |
| reader | F18, "the driver" | applied |
| reader | F19: letters with several meanings (N, s) | applied in other words |
| reader | F20, item 11: "Asking every call ... does not help" | already settled |
| reader | F21, item 2 (*): the idea of R4 compares a mass with K ln 2 | applied in other words |
| reader | F21, item 3: the ideas of R6(b), (c) name techniques | applied |
| reader | F22, item 1: cells and column heads of the table | applied in other words |
| reader | F25(d) and (e): R6(a) used in a sharper form; status of R6(c) | applied / already settled |
| reader | F30, item 4: fragments in the place of sentences | applied |
| reader | F31: result before construction (R5); several statements under one number (R6) | applied for R5; splitting R6 rejected |
| reader | F32, items 2 and 3: one form for the order of K; marks of checking | already settled |
| reader | F33, items 1 and 2: same heading twice; "Ideas" | applied |
| math | F13: "Every upper bound below is linear in K" | applied in other words |
| math | F39(ii): R6(a) should state the form that Section 11 uses | applied |
| math | F39(iii): status of R6(c) | already settled |
| math | Section 7 (definitions): R5 omits "with failure 0"; driver and trap half defined | applied |
| math | F16 ("unfaithful run" undefined) and F6 (H² undefined), as far as they touch 5.1 | applied |
| consistency | F10: Section 5.1 declares no file for bare numbers | applied |
| consistency | F11: R6(a) in the form used by Section 11 | applied |
| consistency | F8 and F25: status of R6(c); marks of checking | already settled / rejected |
| references | A10: the halving algorithm and Littlestone | applied |
| references | Section 4, table: Barron and Cover (1991) cited in 5.1 without saying how it is known | applied in other words |
| references | Section 6 (the lead's "finding 13"): what Li and Zhang leave open | applied in other words |
| second-check | N1 to N12 | already settled |
| reader | editor's own finding: assumptions not stated in 5.1 | applied |
| reader | editor's own finding: Proposition 5.7 not mentioned | applied |

*What only this editor had seen when the round ended* (11 items; each was then given to the second reader of the part): see `one-mind-referee-round.md`.

## Part `shift-abstain` (Sections 6 and 7)

WHAT WAS DONE. I read research/orchestration/apply-notes.md in full first, then the section source, the assembled note, the five reports, the two reports on Ab5 and proofs/shift-abstain.md from beginning to end. I rewrote research/sections/shift-abstain.md (Sections 6 and 7 without the block of lower-bounds) and decided every finding that concerns it. In proofs/shift-abstain.md I changed Section 7.4 (Theorem 7.6 and what surrounds it) according to the two Ab5 reports, completed Section 12.7 (who checked Theorem 7.6 and how; every finding with its decision; what one person only has seen) and added Section 12.8 "Referee round". No statement of Sections 1 to 7.3 of the proof file was changed; passages added there are marked "(editor, referee round)".

AB5. No finding refutes an item of Theorem 7.6 or a part (a), (b), (c) of Ab5. Two sentences of the note's block were false in one of two readings and are corrected (first item of for_lead). Added to the proof file, each with proof: item 3a (the refused mass is at most (ceil(1/eps)*b*ln 2 + ln(2/delta))/n, by a count of whole sequences of steps); the form of item 4 for a batch of r runs of exactly L calls; the rock as a rate (at most 2*floor(eps*m) answered batch inputs in a set of at most b - K_D - c1 bits without asked inputs); the count of runs of a batch with a wrong answer; a second input-by-input rule in Example 7.9(c); what happens after the audit of item 6(b); a like-for-like comparison of prices; the corrected account of the source.

OTHER FINDINGS. Applied: K(Q), test and sep(x; A) defined in the first paragraph of Section 7, with the sentence that bare numbers refer to proofs/shift-abstain.md; rock and whitelist defined (the researcher's two phrases as the digest quotes them, the exact sense marked as ours); Qu, p_s, p_a, G; X0 in S4(i); the class and the scaffold of N2 for "a needle class"; no "audits"; table heads and row labels of both tables of 7.4; the top set in words that are exact under ties; S1(b) with the explaining sentence; the price of all laws of l bits with lower and upper bound; Ab1, S5 say where they are empty for a person; "What it does not say." as the label everywhere (also new for Ab3 and N4); "Idea." for sketches (a new one for N7); the two replacements of the references report (Ab3, N4). The seven findings of the mathematics report marked as corrected in the sources of 04:19 (F30 to F35, F37 table row) are in the file; I checked each sentence.

WHAT WAS CHECKED, AND HOW. (1) Items 1 to 6 of Theorem 7.6 and Corollary 7.7: re-derived by hand. (2) The lead's script and the two referees' scripts were run again under a 4 GB limit: outputs identical byte for byte to the saved ones (44 s, 158 s, 33 s). (3) Every Ab5 finding was verified before it was decided: by hand, and for the additions with a new script proofs/code/shift-abstain_referee_round.py (15 s; output saved): item 3a exactly in 2880 cases; the batch-of-runs form of item 4 in 1128 cases by a dynamic programme, with the referee's counterexample (0.0639) and a new example for runs of different lengths (0.5126); the rock as a rate on 1,858,695 cases; the second input-by-input rule on 3,478,944 cases; the instance after the audit; the price numbers. (4) The source, arXiv:2007.05145v3, was downloaded (the only web request; no project text in it) and read at Definition 1.1, Figure 2, Section 4.2, Lemma 5.1 with proof, the statements of Theorems 5.2 to 5.5 and of Lemma A.1, Theorems A.2 and A.5 with proofs; findings N2, N5, N6 of the check report agree with it. (5) Each referee replacement was compared with the proof file before use; three of the reader's were changed (top set under ties; attribution of "rock"; the sentence after N7). (6) The lead's script printed "Example 7.8(a)/(b)" for Examples 7.9(c)/(b); I corrected the four strings and regenerated its output, which differs in the two headings only. (7) Assembly: research/ was copied to /tmp/claude-0/-home-user-AI-works/45ab58da-204e-5042-9d88-71bbd9750f58/scratchpad/assemble-sa/ and assemble.py was run there; it finds every marker (exit 0), the notes after the line of three hyphens are cut off, and the project's note.md is untouched (time stamp 10:48:52). I then read Sections 6 and 7 of the scratch copy from beginning to end and made further changes of wording.

WHAT WAS NOT CHECKED. The statements of other sections that Section 7.4 cites (Proposition 6.1(3), Corollary 3.6(b), Proposition 7.5, Theorem 5.6, Example 5.7(a)) were used as stated; they were checked in earlier rounds. Statements about the class of all programs rest on (P1), (P2) and were computed on finite classes only. The proofs of the source's lower bounds and of its Lemma A.1 were not read. No other literature was opened by me. The ten older scripts of this part were not run again in this round (the reproduction report ran them). proofs/lower-bounds.md was not rechecked, except that I re-derived by hand the sum of the weights and the factor of its new Remark 4.4a. The script proofs/code/shift-abstain_batch_runs.py ("Theorem 7.11", "Ab6") was not reviewed. No git command that changes anything was run; a commit a5dba4ef made by someone else during my work contains an intermediate state of my two files, and the working tree holds the final state.

| report | finding | decision |
|---|---|---|
| ab5 | check N1 (note (iii) and Remark 7.10(a): item 4 for a batch of runs) | applied |
| ab5 | check N2 (item 3 corresponds to eq. (15) of Theorem A.5 of the source, not to Theorem A.2) | applied |
| ab5 | check N3 (price paragraph: whitelist and rock without hypotheses; factor L·K missing; guarantees of different kinds compared) | applied in other words |
| ab5 | check N4 (Corollary 7.7: the balanced ε needs n ≥ 2b ln 2 + ln(1/δ)) | applied |
| ab5 | check N5 (the source's loop takes a maximiser and counts against all n test inputs) | applied |
| ab5 | check N6 (what was read; the source's lower bounds are in expectation) | applied |
| ab5 | check N7 / attack WORDING 1 ("never wrong, and a rock") | applied |
| ab5 | check N8 (Example 7.9(a) needs N even and the thresholds N/2..N in H_b) | applied |
| ab5 | check N9 / attack WORDING 5 (ties; the order of H_b is used by no item) | applied |
| ab5 | check N10 / attack WORDING 5 (batches of one input need ε < 1) | applied |
| ab5 | check N11 (the lead's script prints Example 7.8(a), 7.8(b)) | applied |
| ab5 | check N12 / attack MINOR 1 (row of Section 0.1) | applied |
| ab5 | check N13 (first sentence: Thr_η on the system it rehearsed) | applied |
| ab5 | check N14 (note, proof of (b): "both fit") | applied |
| ab5 | check N15 / attack MINOR 1 (price sentence: probability over the questions) | applied |
| ab5 | check N16 / attack MINOR 4 (note (iii): "led to refuse everything"; Example 7.9(c) does not separate batches from single inputs) | applied |
| ab5 | check, observation after item 3 / attack MINOR 6 (the factor 1/ε before ln(1/δ) can be removed) | applied in other words |
| ab5 | attack MINOR 1 (the refused mass concerns a fresh input, not the inputs of the batch) | applied in other words |
| ab5 | attack MINOR 2 (comparison of prices; "needs") | applied in other words |
| ab5 | attack MINOR 3 (Bat_ε keeps the rock as a rate) | applied |
| ab5 | attack MINOR 5 (the consequence for runs) | applied in other words |
| ab5 | attack WORDING 2 (only the first claim of (b) applies to the questions of a rehearsal; the driver must not abstain) | applied |
| ab5 | attack WORDING 3 (Ab5(c): indices, not distinct inputs) | applied |
| ab5 | attack WORDING 4 (after the audit Bat_ε run again may still refuse) | applied |
| ab5 | attack WORDING 5 (attribution in Section 11) | applied |
| reader | F4 (failing obviously; the published result on batches) | already settled |
| reader | F11(a) (N7(a) is for a learner that may ask only at the input shown) | applied |
| reader | F14(b) (Observation B is the digest's) | applied in other words |
| reader | F17 (sep(x; A) is never defined) | applied in other words |
| reader | F18, row "rocks" | applied in other words |
| reader | F18, row "audits"; F22 item 2 (row labels and heads of the table of Ab4) | applied |
| reader | F18, row "a needle class"; mathematics F16 (needle class) | applied |
| reader | F18 ("patch" used in Ab2 without a definition) | applied |
| reader | F19 (letters: Γ, σ, a, Q; A) | applied in other words |
| reader | F20 item 12 (S1(b): the reason for the factor 2L − 1) | applied |
| reader | F20 item 14 ("Only in that sense can the asking not stop.") | applied in other words |
| reader | F20 item 15 (the top set) | applied in other words |
| reader | F22 item 3 (table of rocks and whitelists) | applied |
| reader | Part G (say at Ab1 that the bound is empty for a person) | applied |
| reader | F31 (several statements under one number: Ab2, N7) | rejected |
| reader | F33 item 2 and F32 item 2 (labels; the order of K) | applied |
| math | F4 (sep, K(Q) undefined; the printed proof of Ab3) | applied |
| math | F16 ("Rule Ab2"; "Protocol R", "outcome", "unfaithful run" as used in Sections 6 and 7) | already settled |
| math | F30 (the reading of N7 after the theorem) | already settled |
| math | F31 (Section 7.5: the counts for a human with a preferred answer) | already settled |
| math | F32 ("no row is computable") and F33 ("every abstaining row refuses them all") | already settled |
| math | F34 (Ab1(a): examples attain both) and F35 (S3: L/(2δ) an integer) | already settled |
| math | F37 (Ab4, row 1; the bullet of Section 0) | already settled |
| consistency | F4 (the price of all laws of ℓ bits) | applied in other words |
| consistency | F10 (Section 7 declares no file for bare numbers) | applied |
| consistency | F16, F18, F19 (σ in Ab4; K(·); sep) | applied |
| consistency | F24 ("Observation B of the researcher's notes" cites an unpublished document) | applied in other words |
| consistency | F26 (S3 omits a hypothesis) and F30 (table row of Ab4) | already settled |
| references | A2, item 7 of Section 3 (Ab3) | applied |
| references | A1, item 8 of Section 3 (N4) | applied |
| references | A9 (S5: Cesa-Bianchi, Lugosi and Stoltz 2005 was opened by nobody) and the table of its Section 4 | rejected |
| second-check | N16 (the set of S4(i) was renamed from S to X₁) and N15 (length) | applied in other words |

*What only this editor had seen when the round ended* (11 items; each was then given to the second reader of the part): see `shift-abstain-referee-round.md`.

## Part `property-batch` (Sections 8.1 to 8.3, 8.6, 8.7)

DONE. I edited the section source for the opening of Section 8 and Sections 8.1, 8.2, 8.3, 8.6 and 8.7, and the proof file of the part. I read apply-notes.md in full first, then the four reports and reproduction.md, the second check, and the section 'Checking' of the proof file. Every finding that concerns the file is decided below. note.md was not edited and I ran no git command that changes anything (another process committed work in progress meanwhile, my new script among it).

THE LOOSE END. Remark 5.5(a) of proofs/property-batch.md is correct. I read its proof step by step (six steps, now written out in the proof file), checked the example through Lemma 1.1, and checked part (b). Exact cases, in rational arithmetic with membership in the matching set decided exactly: 6000 random small cases (2318 with a real deviation), no case below the bound, smallest excess over the bound 0.040; a scaffold of three calls whose inputs depend on the answers, three imitators, N = 2, 3, 4, bound holds in all nine rows. The sentence 'On a kind of input much rarer than 1/N a matching imitator may do anything' is kept, and now follows the statement it rests on. I also found that the condition cannot be weakened: an imitator that never gives what the human gives on a kind of input of probability q is excluded with probability at least 1 − (1 − q)^N, and in one family the exact failure probability reaches 0.93 of the bound.

THE TEXT. Main changes: a paragraph in 8.2 that says in plain words what becomes of the researcher's objection for recorded runs; 'matching' defined in Pr3; a first paragraph in 8.3 on why the estimate belongs to the property idea; K_ν; 8.6 rewritten so that it can be read without the proof file (property, violates, fresh input, closed under redrawing, memoriser, K(R) and c defined; each of Pr2(a), (b), (c) opens with its result); the certificate of 8.7 stated with its bound; 'What it does not say.' everywhere; the four citation changes; no mark at Langford; the declarations of which proof file the numbers refer to. Four defects that no report had: the conclusion of Pr2(c) was false as it read (1 − 1/C_R is a bound in C_R that holds on all these machines); Pr7(a) said 'all but a fraction δ of the functions' where only 'with probability at least 1 − δ over F' is true in general; Pr7(b) lacked 's even' and the independence of the halves; 'matching imitator' was never defined. The text grew from 1329 to 2842 words by the count of the earlier notes; the lead lifted the limit, and each addition is tied to a finding or to exactness.

THE PROOF FILE. Remark 5.5: status brought up to date, a record of the second reading, a new part (c), a new remark that the term N·q cannot be removed; a new item (6) after Corollary 3.7; a new subsection 11.6 'Referee round'. All additions are marked '(editor, referee round)'. No numbered statement was weakened or strengthened.

CHECKED, AND HOW. The reader's replacement for Pr2(a), which he marked as his own reading, against Definition 4.1, (Cl_R), Theorem 4.2, Corollary 4.3 and Remark 4.4: it agrees; I applied it with three things it had dropped. Every statement of my sections against the proof file in hypotheses, constants and quantifiers. The new script (20 seconds, saved output reproduced exactly on a second run) also checks Proposition 5.4 for the coin exactly for u = 6 and 8, the identities of Proposition 6.4 on 3000 random pairs of laws, and the arithmetic of the added sentences. The assembly was run in a scratch copy (/tmp/claude-0/-home-user-AI-works/45ab58da-204e-5042-9d88-71bbd9750f58/scratchpad/assembly/note.md): it finds every marker and heading, the assembled Sections 8.1 to 8.3 are byte for byte the source with the heading renumbered, and a copy of the consistency referee's pointer script resolves all 19 pointers of my sections. I then read my sections cold in the scratch note and corrected what I found (an undefined letter in a lead sentence, 'the human H' against the class H, a pointer that depended on another editor's pending paragraph).

NOT CHECKED. No proof of the file other than Remark 5.5 was read again line by line. R1, R2(b), H1, V1, R3 and Pr5(ii) are quoted as they stand in the other section sources today; property-online.md had not been edited when I assembled. The scripts of the earlier rounds were not run again, and the numbers 0.71, 0.18, 0.11 were not recomputed. No source was read: I tried to open Langford (2005) at jmlr.org, and that host cannot be reached from the session; it would have to be allowed in the session's network settings. The Occam's razor bound is therefore still cited from memory, without a mark in the text, as the lead's convention has it.

| report | finding | decision |
|---|---|---|
| reader | F20 item 16 (Pr2(a); marked (*) as the reader's own reading) | applied in other words |
| reader | F20 item 17 (R is the set that must not be left, a test is a set that is entered) | applied in other words |
| reader | F23, the sentence of 8.2 that begins 'The researcher's conflict is thereby confined' | applied |
| reader | F23, one sentence in 8.3 on why the estimate belongs to the property idea | applied in other words |
| reader | F23, the note does not say in plain words what becomes of the objection (part that falls in my file) | applied in other words |
| reader | F32 item 3 (marks of unfinished checking: 'Langford 2005, quoted from memory'; 'standard facts, not proved here, not independently checked') | applied |
| reader | F32 item 2 (one form for the order of K for a person) | already settled |
| reader | F33 item 2 (the label after a statement; the name of a sketch) | applied |
| reader | F33 item 7 (Pr1 is '(a definition)', against the status line of the note) | applied |
| reader | F31 (the result before the construction; several statements under one number: Pr2) | applied in other words |
| reader | F19 (letters with several meanings) and the lead's convention 'unless two meanings meet in one subsection' | applied in part |
| reader | F18 (terms defined at first use) and the summary remark that Section 8.6 cannot be followed without the proof files | applied |
| reader | Part G with the lead's convention: a bound in K that is a main result says where it is empty for a person | applied |
| reader | F30 (fragments in the place of sentences), as far as my sections have them | applied |
| reader | F24(a),(b) and log line 473 (the coin example holds for most functions; it stands in 8.2) | already settled |
| math | F14 (Pr2(b): the total weight of the memorisers) | already settled |
| math | F4, second half (K(R) in Pr2(a) is never defined) | applied |
| math | Section 7, symbols with two meanings: K(ν) in 8.3 against K(Q) as a complexity | applied |
| math | Section 8 (not checked by that referee: Pr2(c), Proposition 6.4, C_R for all programs) and Section 3.5 (Pr7(b), 'which the note marks not independently checked') | already settled |
| math | F38 (Section 9.5 against the last sentence of 8.7: with questions put twice there is a certificate), my side of it | applied in other words |
| consistency | F10 (which proof file the bare numbers of Sections 8.6 and 8.7 refer to) | applied |
| consistency | F18 (K(·) used for three things; K_ν in the place of K(ν)) | applied |
| consistency | F24 (delete 'as the researcher's notes claim' at Pr2(a), an unpublished source) | rejected |
| consistency | F25, which the lead cites as finding 19 (add 'not independently checked' at four pointers) | rejected |
| references | Section 3, item 9 ('after Yatracos' has no year) | applied |
| references | Section 3, item 10 (Bousquet, Kane and Moran: 'Theorem 19' is the numbering of arXiv version 5) | applied in other words |
| references | Section 3, item 11 ('Dwork et al.' without a year) | applied |
| references | Section 4, the row of Langford (2005) and the mark 'quoted from memory' | applied |
| references | Section 4, the rows of Yatracos (1985), Goldreich and Ron (2000) and Batu et al. (2000, conference version): cited, not opened in that version, not marked | already settled |
| references | Section 5 (the conference pages of Mahalanabis and Štefankovič, marked 'not verified' in my file's notes) | applied |
| second-check | N2, the loose end: the sentence of 8.2 rests on Remark 5.5(a), which only its author had seen | applied |
| second-check | N8 (the summarising sentence of 8.7 and its quantifier), applied in the second round in a shortened form | applied |
| second-check | N6 ('One closure under conditioning'), applied in the second round in a shortened form | applied in other words |
| math | Editor's own finding, not in the reports: the conclusion of Pr2(c) | applied |
| math | Editor's own finding: Pr7(a) and Pr7(b) as printed | applied |
| math | Editor's own finding: 'matching imitator' was used and never defined; the examples under 'that a matching imitator imitates' did not show a matching imitator | applied |
| reader | Editor's own findings of wording: 8.1 'is not controlled'; the hypothesis of Pr4; what Pr3 assumes | applied |

*What only this editor had seen when the round ended* (6 items; each was then given to the second reader of the part): see `property-batch-referee-round.md`.

## Part `property-online` (Sections 8.4 and 8.5)

Sections 8.4 and 8.5 are revised in `research/sections/property-online.md`, and every finding of the four reports that concerns them is decided. No statement of Pr5 or Pr6 was weakened or strengthened. The section text grew from 1681 to about 3470 tokens; nothing was cut.

**What changed in the text**
- **Order and labels.** 8.4 opens with what Pr5 and Pr6 give and with the sentence that numbers refer to `proofs/property-online.md`. Pr5 is stated before Rule NH. The letters N and H are explained. The labels are "*Idea.*" and "*What it does not say.*" (after Pr5 and after Pr6).
- **Letters.** λ is the rate and κ the strength of the tilt; the tilt's numbers are ω_t(B), as in Theorem 7.6.
- **The researcher's objection (reader F23).** A paragraph after Pr5 says what becomes of it while the human answers. I checked the reader's proposal against Theorem 3.3: it is right for Pr5 and silent on the deployed imitator. So the "What it does not say" of Pr6 now has a second passage with a new example.
- **Properties without a short program (F23, second part).** The sentence is in 8.5, corrected in three points against the proof file.
- **The fragment "Outside the closed system nothing".** It is now three sentences. A flat "nothing" would have been false: Pr6(b) carries over to a shifted law with the factor of the density ratio, and (a) and (c) do not.
- **Marks of checking.** "Littlestone from memory" and "cited through …" are gone; works that nobody opened are cited through the work that was read.
- **Smaller corrections.** The class of Proposition 8.1 is stated exactly. Pr6 says "Let Y be finite" and has both halves of Theorem 6.2(c). "A class as tests" states the + 3 for the earlier tests. 8.5 states both sides of the trade that Section 13 points to.

**What changed in the proof file**
Only additions, each marked "(editor, referee round)":
- a header paragraph and a paragraph on letters;
- Remark 3.3a, Example 6.5a and Remark 7.2a;
- Section 9.13 and Section 11.6 "Referee round";
- three table rows and a note in 11.2.

Three existing lines were each extended by one sentence; no earlier statement or proof was altered.

**What I checked, and how**
- Every new or changed sentence was compared with the statement it cites.
- Worked through by hand: Lemma 1.3, Lemma 1.4(c), (d), (f) and Theorem 3.3; Corollary 3.4; Lemma 6.1 and Theorem 6.2(c); Remarks 6.4, item 5; Theorem 7.6(ii) and Corollary 7.7(b); Example 7.1 under Rule NH; Proposition 8.1(a), (b), (d).
- Example 6.5a was computed by hand and confirmed by the new script (standard library, about 50 seconds, under a 4 GB limit). Its claim (a) holds on all 16 382 sequences of at most 13 questions for four pairs of weights; its claim (b) holds as an identity of rational numbers in 15 cases. The saved output was reproduced exactly by a second run.
- The second-round findings F1 to F8 are in the file.
- The assembly ran in a scratch copy and found every marker and heading. All 36 pointer numbers of 8.4 and 8.5 resolve, by the consistency referee's script. The project's `note.md` was not touched. I read the two sections twice in the scratch note, `/tmp/claude-0/-home-user-AI-works/45ab58da-204e-5042-9d88-71bbd9750f58/scratchpad/assembly/note.md`.

**What I did not check**
- No source of the literature was read and no web query was made.
- The scripts of earlier rounds were not run again.
- Read again but not re-derived: Propositions 3.5, 3.6, 3.9, 4.1, 4.2, 4.4, 6.7, 7.3, 8.2(b) and Examples 2.3, 2.5, 6.5.
- Theorems R1, R2, N1 and S1(a) are quoted from other parts as their sections state them.

| report | finding | decision |
|---|---|---|
| reader | F31, item 2 (Rule NH before Pr5; the result first) | applied |
| reader | F18, row "Rule NH" (the letters are not explained); Part A, line 498 | applied |
| reader | F23, first part (what becomes of the researcher's objection; paragraph after Pr5) | applied in other words |
| reader | F23, second part (properties that no short program decides, in 8.5) | applied in other words |
| reader | F30, item 4 (the fragment "Outside the closed system nothing (Theorem N1).") | applied in other words |
| reader | F33, item 2 (labels "What it does not say" and "Idea") | applied |
| reader | F32, item 3 (the mark "Littlestone from memory" in the text) | applied |
| reader | F1 and Part A, line 496, as far as they concern Section 8.4 (in Pr5 the human answers every round) | applied |
| reader | Part A, line 531 ("the toy problem of Section 11", "exact root": forward reference) | applied |
| reader | F19 and Part A, line 533 (A is the number of good answers in 8.5) | rejected |
| reader | Part G (a bound in K says where it is stated that it is empty for a person) | already settled |
| reader | F15 and F29(d), as they bear on the statement of Pr6 (other sections quote it for a property that the human always keeps) | applied |
| math | F18 (idea of the proof of Pr5: the second half does not double at the first increment) | already settled |
| math | F20 (K + 3 and log₂(1/π(B)) + 2 hold for one imitator only with the halved weights, and then the second is + 3) | applied |
| math | Section 3.5, on "Against the mixture" ("give half its weight to tables" leaves the rest of the class open) | applied |
| math | Section 3.5, on Pr6 (a round that asks nothing leaves every book unchanged); Pr6 needs a minimiser | applied |
| math | Section 7 ("closed system" is used in 8.5 and not defined; β has two meanings) | applied |
| consistency | F10 (bare numbers in 8.4 and 8.5 point to property-batch.md by the note's declaration) | applied |
| consistency | F17 (η and β reused in 8.4 and 8.5); the lead's letters λ and κ | applied |
| consistency | F16 (σ is a sign in Rule NH and has other meanings elsewhere) | rejected |
| consistency | Section 13, item 3, points to Section 8.5 for a trade that 8.5 stated only in part (editor's own finding) | applied |
| references | A10 (the halving algorithm and Littlestone 1988) | already settled |
| references | Section 3, item 12 (Le Cam's two-point argument without a reference) | already settled |
| references | Section 4, table (Blackwell, Spencer, Lehrer, Sandroni et al., Littlestone, Hoeffding: opened by nobody); two attribution sentences made exact (editor's own) | applied in other words |
| references | Section 5 (bibliographic data that Section 5 of the proof file gives "per memory") | already settled |
| second-check | F1 to F8 and the fixer's own correction E1 (all recorded as applied in the second round) | already settled |

*What only this editor had seen when the round ended* (8 items; each was then given to the second reader of the part): see `property-online-referee-round.md`.

## Part `assumptions` (Section 1 (last paragraph), Section 3.7, Sections 9 and 10)

WHAT WAS DONE. I rewrote the section source research/sections/assumptions.md. It now has four blocks. BLOCK A0 (new marker line, placed before BLOCK A) is three sentences for Section 1, one for each of A1, A2, A3, with a pointer to Section 3.7. BLOCK A begins with the heading line "### 3.7 The assumptions in practice" and is the caveats rewritten for that place. BLOCK B is Section 9 and BLOCK C is Section 10. The four old marker lines are byte for byte as they were, and the earlier notes for the lead after the line of three hyphens are kept unchanged; my notes follow them under a new heading. In proofs/assumptions.md no numbered statement and no proof was changed; I added passages marked "(editor, referee round)" (Proposition 4.4 item 8 on Ab5; in Section 5 the note's new cells, Ab5 under test 6 and the reasons for the verdicts of the imitator built from tests; in Section 7.2 where the bound of Theorem 7.4 is below 1 and the idea of its proof with a counterexample to the reader's proposed sentence; in Section 8 Ab5 after O5 and the two guarantees without K before the closing paragraph; Section 9 part 14; one item of Section 11) and the subsection "12.5 Referee round" with a table of decisions and a list of who has seen what.

MAIN CHANGES IN THE NOTE'S TEXT. Section 3.7: an episode is defined; the oracle inequality without A2 is displayed with what it does not say; Theorem 3.2(b) and (c) are stated with their status; the remedies for A3 are named as matters of design. Section 9: a list of five bets at its head; in 9.1 a fourth row of the table, the hedge on K with "(1986; not read in the source)", paragraphs on more people and on what a prior built from knowledge can buy, N8 with the result first, and the statement on additive work moved back from test 5; in 9.2 definitions of patch, separated, class without patches, isolated and patch-free prior, γ for the separation, an idea of the proof of I1, and the sentence that its bound is below 1 only for n above (2L/γ − 1)·K ln 2 and is empty for a person; in 9.3 E1 with its hypotheses, an idea and "empty for a person"; 9.4 in four parts; in 9.5 the objections as sentences, the paragraph "The human reads what the imitator wrote", Ab5 in the objection on silent failures, what the other fifteen objections are, and "What survives" with R7 and Pr6. Section 10: the first sentence in the words of the references report; new cells for tests 1 and 3; additions in every test paragraph; Ab5 in test 6; a last paragraph that puts the imitator built from tests to the seven tests. The three blocks grew from about 2200 to about 7600 words.

WHAT WAS CHECKED, AND HOW. I read apply-notes.md, the four referee reports in full, the reproduction report as far as it concerns this part, the second check's record in Section 12.4 of the proof file, and both reports on Ab5 (the check report and the adversarial report; neither found an item of the theorem wrong). Every replacement that a referee proposed was compared with the statements and proofs of proofs/assumptions.md before use; four were changed for that reason (reader F6, F16, F21 item 4, F30 item 2). I wrote proofs/code/assumptions_editor_referee.py (one second, exact arithmetic, seeded instances; output saved next to it and reproduced on a second run). It recomputes the table and counts of Section 9.1, the break-even numbers of test 5 (2379 and 6.96·10⁴), the constant 1/16 of the two lower bounds in "What survives" (31,257 cases), and the example for Pr6(b) (2200 answers). For I1 it checks the threshold on 252 parameter triples, and by exact enumeration on 60 random instances both the one-round inequality (1682 surviving sets, largest ratio 0.9565) and the theorem for n up to 12; a three-function example shows that the reader's sentence for the idea of I1 is false for a single member (probability 0.01 against the claimed 0.25). It also checks R7 exactly for an imitator that is a rule computed from the recorded answers (360 cases, largest ratio to L equal to 1). I ran the editor's script of the second round again (37 seconds, identical output). In this repository I read Proposition 8.2 of Paper 1 in its source, Theorem 3 and Section 5 of ultranatural/note.md, and Sections 1.1, 2.4, 2.10, 2.13, 2.14, 3, 5 and 6 of the digest of the researcher's notes. The assembly was run several times in a scratch copy under scratchpad/assumptions-referee/asm, last at 11:23 with all sources as they then stood: it finds every marker and heading, leaves no placeholder, and every "Section x.y" pointer of my blocks resolves to a heading; all 46 statement numbers cited by bare number exist as titles in proofs/assumptions.md. I then read Sections 1 (last paragraph), 3.7, 9 and 10 in the assembled scratch note and corrected what I stumbled over. note.md in the project was not touched, and no git command that changes anything was run.

WHAT WAS NOT CHECKED. I did not re-derive the proofs of the proof file line by line; I re-read the statements and proofs on which a finding turns and checked Theorem 7.4(a) numerically. I did not check the proof of Ab5 myself; my two passages on it rest on its block as it stood before the editor of shift-abstain.md applied the two reports. Statements of other parts that my blocks quote (Pr5, Pr6, Pr7, H2, R6, R7, Ab1, Ab2, N2b, N2d, N4, S4) were read in their section sources, not re-proved. No web search was made and no outside source was opened; Landauer, Thompson, Ville and Barron and Cover remain unread. The other section sources were being edited while I worked, so pointers into them are checked only against their state at 11:23. One operational remark: my first scratch assembly used the directory name "asm" in the shared scratchpad and removed whatever was under that name before; later runs used a directory of my own.

| report | finding | decision |
|---|---|---|
| reader | F20 item 3 (caveats stand before the protocol), with the lead's decision on the structure of Section 1 | applied |
| reader | F7 (a list of the bets at the head of Section 9); Part G (say at I1 and E1 that the bound is empty for a person) | applied in other words |
| reader | F16, second half (what a prior built from knowledge can buy) | applied in other words |
| reader | F20 item 18 ("the bound credits sequential batches") | applied |
| reader | F31 item 2 (N8: the result before the construction) | applied |
| reader | F18 rows on "a class without patches", "patch-free prior", "isolated"; also "rocks" and "whitelist" in my sections | applied |
| reader | F18 row "the human's kernel" | applied |
| reader | F18 row "Paper 1" (and Paper 2, and the unknown file ultranatural/note.md of Part A) | applied |
| reader | F6 (I1 keeps the factor K) | applied in other words (the reader's threshold corrected) |
| reader | F21 item 4 (idea of the proof of I1; marked by the reader as his own reading) | first sentence rejected, the rest applied in corrected form |
| reader | F20 item 19 (the sentence on Proposition 7.7) | applied in other words |
| reader | F20 item 20 ("the two bets") | applied in other words |
| reader | F2 (part for this file) and F29(a): test 4 and Section 9.4 on copy or predictor; Part A on "assumed away, not excluded" | applied in other words |
| reader | F5 (the human reads what the prior wrote) | applied in other words |
| reader | F30 item 2 (the seven objections are fragments) | applied in other words |
| reader | F30 items 3 and 5 (the parenthesis "a pool of people; a late random round; physical coins"; what the other fifteen objections are) | applied |
| reader | F15 ("What survives" omits the guarantees without K) | applied |
| reader | F14(a) (the seven tests are attributed to the researcher) | applied in the words of the references report, as the lead decided |
| reader | F27 (test 1: "passed" says more than R7 gives) | applied |
| reader | F28 (test 3: the cell; the two facts behind the verdict; hypotheses that act with intent) | applied, the two statements in another place than proposed |
| reader | F29(b) (test 5: the cryptic clause; break-even numbers) | applied, the numbers after checking |
| reader | F29(d) (the imitator built from tests is not put to the tests) | applied |
| reader | F32 items 2 and 3; F33 items 2 and 3 (order of K; marks of checking; labels; "K the weight") | applied; F33 item 3 already settled |
| math | F23 (E1: "K the weight of that function") | already settled |
| math | F38 (seventh objection of 9.5; "for a deterministic human only" in test 2) | already settled |
| math | F4 (sep(x; A) undefined, also in Section 9.2); F16 ("Paper 1" not identified in Section 10) | applied |
| math | Remarks of its Sections 3.5, 6 and 7 on my sections (I1 has no printed argument; "episode" is half defined; the ranges of δ in N2b and N8 differ) | applied; the last needs no change |
| consistency | δ has two meanings in Section 9 (its F15) | applied |
| consistency | "K the weight of that function" (its F21); sep used but never defined (its F19) | F21 already settled; F19 applied in Section 9.2 |
| consistency | "Section 8 of the proof file" and the missing word "exactly" (its F23) | applied |
| consistency | F24 (attribution of the tests to an unpublished source), F10 (which proof file bare numbers refer to), F25 (marks "not independently checked") | F24 and F10 applied; F25 rejected by the lead and none of its four pointers is in my blocks |
| references | Section 3, item 1 (Barron and Cover in the caveat on A2) | applied |
| references | Section 3, item 13 (Thompson 1933) | applied |
| references | Section 3, item 14 (Paper 1, Proposition 8.2 in test 2) | applied in other words, after reading both sources |
| references | Section 3, item 15 (first sentence of Section 10); Section 4 (works that nobody opened) | applied |
| second-check | N1 to N17 and the fixer's own E1 to E3 | already settled; four revisited now that the word limits do not bind |
| ab5 | the lead's decision on reader F4: test 6 and the objection "silent failures" of Section 9.5 | applied |
| reproduction | no finding concerns my blocks | already settled |

*What only this editor had seen when the round ended* (12 items; each was then given to the second reader of the part): see `assumptions-referee-round.md`.
