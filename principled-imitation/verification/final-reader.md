# Final reading: the reassembled note read by the reader for whom it is written

Role: the researcher who asked the question, as in `verification/referee-reader.md`. He is mathematically trained, at home with Solomonoff induction and regret bounds, not with the imitation-learning literature, sceptical, and reads the note cold.

Object: the note as it is assembled from the section sources in `research/sections/` by `research/orchestration/assemble.py`, in a scratch copy. I took the first copy on 28 November 2026 at 14:00 UTC; it was identical to `note.md` of the project. I read that copy cold. At 14:15 and 14:16 the sources of Sections 0, 2, 3.4, 5.1, 9.5, 11, 12 and 13, of the first paragraph of Section 7 and of the list of references were changed by others (the findings of two parallel reports were being applied). I took a second copy at 14:19 and a third at 14:21, which were identical, compared them word by word with the first, and read the thirty changed lines again. **Everything below describes the copy of 14:21** (1146 lines, 49,841 words without headings). A fourth copy, taken at 14:37 when this report was finished, was identical to it. Every sentence that is quoted for replacement was compared by a script with the section source as it stood then; each of the 38 occurs there exactly once.

How this file was written. Part A is the log of the cold reading and was written from notes taken before I opened any proof file or report other than the first reader's. Parts B to K were written afterwards. The findings are numbered FR1 to FR15 and graded MAJOR, MINOR or WORDING as in the first report (MAJOR: misleads the reader, or leaves his question unanswered). A replacement marked (*) restates my own reading or contains a number that I computed; the editor must check it against the proof file before applying it.

Script: `verification/code/final-reader_checks.py`, output `verification/code/final-reader_checks.out`. It assembles the note in a temporary copy and prints the word counts, the numbers that I recomputed, and the check of the quoted sentences.

## Summary

All six major findings of the first reading are answered. **No finding of this reading is major.** Nine are minor and six are wording. The four that I would apply before the note is shown to him are FR1 to FR4. They concern the two statements that were added last, which have the most room in Section 0 and the least checking behind them, and FR1 is the one that comes closest to major.

1. *F1 to F6.* Each is resolved. F4 was resolved by new mathematics (Proposition Ab5 and Theorem Ab6), and F3 by a separate answer in Section 0. The new text contains no sentence that says more than the section it summarises, as far as I compared them. It has four gaps, all minor: in Section 0 and in test 6 the batch rules are not called empty for a person (FR1); nothing says what becomes of them for a human who varies (FR2); the note does not say that the known bound b, on which their soundness rests, is itself something that the data cannot confirm (FR3); and answer 8 leaves out what became of his own objection to the property idea (FR6).
2. *The eight things he asked for.* Section 0 now answers all eight (Part D). In the first reading it answered four clearly, two partly and two inadequately.
3. *Ab5 and Ab6.* In Section 7.4 they are presented with every limit but one (a human who varies). In Section 9.5 they are presented fairly and briefly. In Section 0 and in test 6 he would read a little more into them than they give, in two respects: that they are available where the protocol itself is affordable, and that something remains for a person. Both places name the deterministic human, the known bound, the batch fixed in advance and the rate over the batch; neither says "empty for a person", and neither compares the price with that of R1, which is some tens of times smaller. The table in Part E shows which limit is stated where.
4. *The bottom line.* It is stated plainly and early: the paragraph "In short" is the second paragraph of the note and says that every bound on imitation is empty for a person. Its last quarter, on rules that refuse, sits after "what can be afforded" and reads as two more things that can be afforded (FR1). One clause attributes a guarantee to the protocol that belongs to another imitator (FR10).
5. *Length.* The note has grown from 20,236 to 49,841 words, a factor of 2.46 (2.38 without the new list of references). Section 0 has grown from 1,452 to 3,934 words and is no longer brief. The length hurts in four ways (Part G): the batch rules are described five times with five different sets of limits; several paragraphs of limits run to 400 or 500 words without a break; constructions of lower bounds and examples stand in the main text in full; and the passage on batch rules in Section 0 is longer than the statement of the main theorem. Part G names the passages and gives shorter texts for the ones in Sections 0, 7, 9 and 10.
6. *Terms used before they are defined.* Seven in Section 0, four in Section 7, two in Section 9 and three in Section 10 (Parts H and I). Sections 6 and 7 also do not say that A1 to A3 are assumed for their statements about rehearsal (FR12).
7. *The seven tests.* Every verdict is justified by statements that the note makes, two of them by pointer in part, and I think he would accept all seven. The paragraph of test 6 is the longest of the seven and spends two thirds of its length on rules that the verdict is not about (FR4); test 1 does not give the number of bits that the guarantee reaches, and does not mention the guard on an internal variable, which the coverage theorem happens to cover (FR14).

## Part A. The cold reading

### A.1 What I verified from the note alone

I redid the following on paper or with the script while reading. "Verified" means that the step follows from what the note itself states.

* Section 0, arithmetic. Answer 2: a prefix-free language has at most 2^b programs of at most b bits (Kraft's inequality), so N·L/n ≤ δ for b ≤ log₂(δn/L); for n = 10⁵, L = 10 and δ = 0.1 that is 9.97. Answer 4: L/(4δ) − 3L/2 ≥ L exactly when δ ≤ 1/10. Answer 7: L·K/(n·log₂(1/η)) is the bound L·K ln 2/n of R1 divided by ln(1/η); 4L·(b ln 2 + ln(1/δ))/(ε·n) is 2γ_Π/ε; 30 is at least 2·14.8. Answer 10: 10⁵·0.01/ln 2 = 1443. Verified.
* Theorem R1, proof; Theorem R7, proof; "In bits" after R7; Theorem R3, proof; Theorem N1, proof; the display of the proof of N2. Verified.
* Lemma L4, the printed proof, all three parts: the one-step inequality in both cases; ½·max(2 − u, 0)² − (3/2 − u) = ½·(u − 1)²; (m − u)² − (m² − 1)(1 − u²) = (1 − m·u)²; that m = 1 + σ + √(σ² + 2σ) gives the value σ + √(σ² + 2σ); (1 − u)² − (1 − 1/κ)(1 − κ·u²) = (1 − κ·u)²/κ. Verified for the discrete case that is printed.
* Theorem V1(a): the Chernoff step with u = √(2·ln(1/δ)/m), and the solution of r − u·√r < r̂. Verified.
* Theorem R4, proof: Σ_j p_j·(1 − p₁ − … − p_{j−1}) = u − u²/2 + Σ_j p_j²/2, and the lower bound u·(L + 1)/(2L²). Verified.
* Theorem Ab1, proof; Proposition Ab3, proof. Verified.
* Proposition Ab5: (a); the first claim of (b), including the count of pairs. The constant 7.4 of the second claim I verified from item 4 of Theorem 7.6 in the proof file (it is e², from kl(ε ‖ p) ≥ ε·(ln(ε/p) − 1)). Verified.
* Theorem Ab6: (a); the first claim of (b) from the bound that it cites. Verified given that bound, which is Theorem 5.5(b) of `proofs/one-mind.md` and which I did not check.
* Theorem I1: the bound is below 1 only when n exceeds (2L/γ − 1)·K ln 2. Verified.
* Section 9.1, the table (1443, 0.72, 144 and 2.9·10⁷ bits). Section 10: (K ln 2 + ln 20)/(θδ) is 2379 for K = 30 and 69,614 for K = 1000; ln 20/300 = 0.00999; 10·22/2200 = 0.1. Verified.

Everything else in the note is reported here as read, not as checked.

### A.2 Places where I stopped, in the order of the note

Section 0 (copy of 14:00; where the copy of 14:21 differs I say so).

* "In short", the sentence that begins "For a deterministic human … more can be had". More than what, and at what price? I looked in the paragraph for the price and for the words "a person" after this sentence, and found neither.
* Answer 2. To learn how far coverage reaches I had to compute log₂(δn/L) myself. It is 9 bits.
* Answer 3. "the human system" has not been introduced. Answer 5: "one closed system" has not been introduced.
* Answer 6. "silent errors and unanswered abstentions" come one answer before abstaining is explained.
* Answer 7, the second way. "the larger of the two plausible sets of Section 7.2" and "a test of fewer than about K bits separates" cannot be understood here. I went on and came back after Section 7.2.
* Answer 7, the third way. I read it three times. The sentence on "the set of tasks that the rule refuses for a given batch" I took at first for a statement about the refused tasks of the batch. The clause on tasks "of a kind for which the rehearsal did not prepare" was, in the copy of 14:00, not exact (a batch that consists only of such tasks can be delivered whole); in the copy of 14:21 it is exact and 66 words long. The letter ε came without introduction at 14:00; this is repaired.
* Answer 8. I looked for what became of his objection that properties contradict one another at a new input. It is not there.
* The last paragraph. It sends a first reading to "the last part of Section 7.4". I followed it and met Thr_η, enumeration, N7(b), Ab2(d), sep(x; A), K_D, "row 2 of the table" and "a rock below complexity" within one page.

Sections 1 to 3.1 and 3.7. Nothing stopped me. These sections can be read cold from the first line to the last. In Section 3.2 I passed over the proof of L4 at the first reading and went back to it later.

Section 7.

* The first paragraph has nine definitions. It can be read, slowly.
* Section 7.2, "What it does not say": "refuses every unasked input simpler than about K" mixes the complexity of an input with sep.
* Section 7.4. The heading "Between the rock and the bet": no rule has been called a bet in this section. In Ab5 the letter P is the law of the questions, and the note says so in a parenthesis; "P-mass" still stopped me twice. The two paragraphs "What it does not say" have 514 and 428 words without a break. Item (iii) of the first is about fitting a scaffold into Ab5, which Ab6 then does better.
* Section 7.5. I looked for the batch rules under "A human who is not deterministic". They are not mentioned.

Section 9.

* Section 9.1, "More people": "batches of answers" are sets of questions answered at the same time; four pages earlier a batch was a list of inputs fixed in advance.
* Section 9.5. The bullet "Silent failures" has 378 words; the other six have between 27 and 75. It repeats answer 7 and test 6.

Section 10.

* Test 2. One sentence of 90 words with two parentheses; "the one-tape version" and "every scheme whose only bias is the machine's" are not explained.
* Test 6. 524 words. The verdict is in the first three sentences; the rest is Section 7 again, and 335 of the words are on the batch rules.

## Part B. What was read after the cold reading, and what this report rests on

Before the cold reading I read `verification/referee-reader.md` (the summary, the first part of Part A, and Parts B to J) and `research/understand/notes.md` (the summary and Sections 3, 5 and 6), as instructed.

After the cold reading I read: `research/orchestration/apply-notes.md` (all); `research/outline.md` (the reader, the notation, the style rules); `proofs/shift-abstain.md`, Sections 7.4 and 7.5 (Setting 7.6 to Remark 7.13, once, with the proofs of items 1 to 4 of Theorem 7.6 and of items 1 to 4 of Theorem 7.11 followed step by step); `verification/shift-abstain-ab6-attack.md` (all) and `verification/shift-abstain-ab6-check.md` (Sections 5 and 6); `proofs/assumptions.md`, Remark 1.1a and objection O7; `README.md`; the summary of `verification/final-section0.md`, to learn what was being changed in the sources while I read; and two sentences of the companion note `ultranatural/note.md` (its summary point 3 and the statement of Theorem 3), for the wording proposed in FR14.

In the note I read Sections 0, 1, 2, 3.1, 3.7, 7, 9 and 10 in full and with care, and Sections 3.2 to 3.6, 4, 5, 6, 8, 11, 12 and 13 once, at reading speed.

Not checked. I read no work of the literature in this session; every statement about the literature is taken from the note. I did not read the researcher's notes, only the digest. I did not check Theorem 5.5(b) of `proofs/one-mind.md`, on which the refusal bound of Ab6 rests, nor item 5(b) of Theorem 7.11, nor any proof other than those listed in A.1. I did not rerun the computations of Section 11. I read `README.md` once and did not compare it with Section 0 sentence by sentence, and I did not open `references.md`; the parallel report `verification/final-section0.md` covers both. Where I say that Section 0 agrees with a section, I compared the two texts; I did not check which is true.

## Part C. Question (1): the six major findings

| finding of the first reading | resolved? | where | new overclaim or new gap |
|---|---|---|---|
| F1. Answer 5 hid that in Pr5 the human answers every question. | Yes. | Section 0, answer 8; the opening of Section 8.4; "Outside the closed system" in Section 8.5. | No overclaim. One gap: answer 8 does not say what became of his objection, nor that at a rare kind of input the guarantee of Pr6 says nothing (FR6). |
| F2. Answer 6 contradicted R6(c); "copy or predictor" had half a sentence. | Yes. | The question paragraph; answer 5; answer 9; Section 9.4; test 4; "Squared weights are the steeper prior" in Section 5.1. | None. The four sentences of answer 5 agree with R6(b), R6(c), H2 and Pr7 as Sections 5 and 8.7 state them. The steeper prior is now credited to him in five places, which is three more than a reader needs (Part G). |
| F3. No readable answer on "fails only obviously". | Yes. | Section 0, answer 7, with its own heading and a closing paragraph. | The heading, the first two ways and the closing can be read cold. The third way cannot be read in one pass and lacks two limits (FR4, FR1). |
| F4. A stricter criterion than his; the published result of the kind he asked for was set aside. | Yes, by new mathematics. | Proposition Ab5 and Theorem Ab6 in Section 7.4; answer 7; Section 9.5; test 6; Sections 12 and 13. Ab6 goes beyond what F4 asked for: it covers scaffolds whose questions depend on the answers. | No overclaim in Section 7.4. In Section 0 and in test 6 two limits are missing (FR1). One limit is missing everywhere (FR2). The status of the known bound b is not said (FR3). |
| F5. "The human reads what the prior wrote" stood in one line of a list. | Yes. | A paragraph and a bullet in Section 9.5; a sentence in answer 10; a clause in test 5. | None. The paragraph names the three things whose combination the objection is fatal to, and the two remedies. |
| F6. The "faster route" kept the factor K, unsaid. | Yes. | Answer 10; "What it does not say" after I1 in Section 9.2; question 2 of Section 13; the fifth bet of the list in Section 9. | None. After the last change the sentence in answer 10 is exact and 93 words long; Part H has a version in three sentences. |

Details that support the table.

*F1.* Answer 8 now reads "While the human still answers every question, and the imitator commits to its answer first, the following holds on every sequence of questions, whatever the human is", then gives Pr6 as the form "Once the human has left", for the rehearsed system only and with its assumptions, and says "without assuming that the human belongs to a class" in the place of "with no assumption about the human". The method is called Blackwell's and not new. These are the first reader's four requests.

*F2.* I compared answer 5 with Section 5.1. "with probability at least 1 − 2δ over the rehearsal and the draw, a single posterior draw made at the end has an unfaithful run with probability below 2L(K ln 2 + ln(1/δ))/n" is R6(b), with its hypothesis "in a class of functions" since 14:16. "For a human who varies a posterior draw fails" is the example after R4. The sentence on squared weights is R6(c) with its constants. "holds for every exponent above 1 and is false at exponent 1" is H2 and the paragraph "At λ = 1 the statement fails". The answer ends with what the first reader asked for: the data fix behaviour on the inputs of one closed system; a cleverer predictor is assumed away and not excluded; a single member can be worse than the committee under low stakes.

*F4.* The first reader wrote that the counterpart "should be worked out, or Sections 0, 7.4 and 10 should say what is known". It was worked out. He named three limits of the published theorem: a frequency over a batch that must be known in advance; binary and deterministic labels; and that the one input that matters may be the one that is silently wrong. The note removes the restriction to two answers, keeps the deterministic human, and states the first and the third limit in Section 7.4 ("nothing is said about a run that is singled out in advance"; "the rule fails obviously up to a rate over a batch, not for each run").

## Part D. Question (2): Section 0 against the eight things he asked for

| what he asked for | where Section 0 answers now | judgement |
|---|---|---|
| a scheme that works | "In short"; answers 1 and 3 | Answered. The scheme is stated in four lines, with the way the asked call is drawn. That the bounds are empty for a person is said in "In short", again in answer 1 ("For a person under a generic prior both bounds are empty") and with numbers in answer 10. |
| a theorem | answer 1 (R1, R2(b)) | Answered, with constants. The answer names A2 and the horizon. It does not name A3, the assumption on the protocol's coins and on a prior fixed first (FR11). That one person who answers n questions remembers them is now in answer 10. |
| distribution shift | answer 1 (S4(i)); answer 2 (the guard); answer 6; answer 7, third way | Answered. The direct answer on the shift that decomposition produces is in answer 1 in one sentence. The guard is named and explained in answer 2. Asking while the system runs (S5) is in answer 6. What is missing is the reach of coverage in numbers, 9 to 13 bits for a working life of answers (FR5). |
| failing only obviously | answer 7 | Answered. The heading, the first two sentences and the closing paragraph give the verdict in plain words. The criterion is no longer stricter than his: the third way accepts a small rate of silent errors. The third way is hard to read (FR4) and lacks two limits (FR1). |
| mind upload against clever predictor | the question paragraph; answer 5 | Answered in full. His wish is in the question. The answer says what one program can do, credits his steeper prior, and says why none of it makes a copy. |
| the property idea | answer 8 | Answered. Pr5 is stated with the human answering every question, Pr6 as the form after the human has left; the coin example is qualified; the method is attributed. Missing: what became of his own objection (FR6). |
| why Solomonoff induction is not enough | answer 9 | Answered, in one place, under a heading that says it: the inductor is the same, and what differs is where the questions come from. |
| the re-querying idea | answer 1; answer 6, second bullet | Answered in both readings: with all the asking done beforehand (rehearsal), and during deployment (S5), where the human never leaves. |

## Part E. Question (3): the batch rules, Ab5 and Ab6

### E.1 Which limit is stated where

The table is from my reading. The script prints a cruder version by searching for phrases (its part 4). It has ten of these rows, and it agrees with this table in every cell that it has, except that it cannot see the half statement of test 6 in the row on small batches.

| limit | "In short" | answer 7 | Section 7.4 | Section 9.5 | test 6 |
|---|---|---|---|---|---|
| ε is a rate over the batch and not a bound for one run | a fraction of the batch: yes; not for one run: no | yes | yes | yes | yes |
| the wrong ones within the rate are not marked | no | yes | yes | yes | yes ("silently") |
| the rate is a fraction of the batch, not of what is delivered: if most is refused, all that is delivered may be wrong | no | no | yes | no | no |
| a deterministic human | yes | yes | yes | yes | yes |
| what holds for a human who varies | no | no | no | no | no |
| a known bound b ≥ K | yes | yes | yes | yes | yes |
| if b < K the errors are silent | no | yes | yes | no | no |
| the batch is fixed in advance; nothing for inputs as they arrive | yes | yes | yes | yes | yes |
| "nothing is refused" needs a large batch; a small batch can be refused almost whole | no | yes | yes | no | in part |
| off the rehearsed law the rule may refuse everything | no | yes | yes | no | yes |
| every run must be computable in advance, without side effects | no | yes | yes | no | no |
| the price against R1 or R6(b) | no | no (only against the exponential rule) | yes ("2/ε times that of R6(b)") | no | no |
| out of reach for a person | no | no | yes, twice | yes | no |

Section 13, question 8, lists "a version for a human who varies" as open. That is the only place where such a human is mentioned together with these rules.

### E.2 Would he read more into them than they give?

*A rate over a batch.* No. All five places say it. Section 7.4 adds the sharpest form, which I did not expect and which he would want: the rate is a fraction of the batch and not of the delivered runs, so that when most of a batch is refused the delivered runs may all be wrong.

*A deterministic human.* The hypothesis is named in all five places. What he would miss is the consequence. He models the human as a sampler, and his first question will be what the rule does for a human who varies. The note does not say. The proof file does (Remarks 7.10(c) and 7.13(iii)): nothing is proved, because the rule keeps the functions that agree with the recorded answers and the proofs use that the human is one of them. There is a second consequence that the note does not draw. Section 3.7 says that one person who answers n questions remembers them, and that the remedy is a pool of people. A pool is a sampler that varies unless its members all answer alike. So for people the remedy for memory removes the hypothesis of the batch rules, and of every other statement that is made for a deterministic human. This is FR2.

*A known bound on K.* The hypothesis is named in all five places, and answer 7 and Section 7.4 say that the errors are silent if it fails. What is not said is that nothing in the protocol's data shows whether it holds. The proof file says it in the words that fit the section: "the soundness is then a bet, like that of the whitelists" (Remark 7.8(iii)). The note calls the whitelist's soundness "an assumption that the data cannot confirm" and, in test 6, the batch rules' soundness "a theorem". Both are theorems under a hypothesis of the same kind. For a class of functions, the ratio set with α = 2^(−r) consists of the functions that fit the answers and weigh at least 2^(−r) times the heaviest of them, that is, at least 2^(−K_D−r), K_D being the bits of the heaviest; the set V of the batch rule is the same set with b for K_D + r. Rows 2 and 4 of the table of rocks and whitelists agree with this: both refuse every x with sep at most b − K_D − c, or r − c. What the batch rules change is the price, from exponential in the bound to linear, and the note says that correctly. It should also say that the bound itself is the first bet of Section 9 in a stronger form: a number, known in advance. This is FR3.

*The batch known in advance and large.* "Known in advance" is said everywhere. "Large" is said in answer 7 and in Section 7.4, and not in Section 9.5 or in test 6, where a reader could take "what it refuses for a batch lies in a set of small probability" for a statement about the batch. Test 6 guards against this with one clause ("the inputs of the batch itself can be refused far more often").

*Empty for a person.* Here he would read more than is given, in Section 0 and in test 6. "In short" says that every bound on imitation is empty for a person, then lists what can be afforded, then says "more can be had" for a deterministic human with a known bound. The guarantee of the batch rule that holds "with certainty" contains no K, so the general sentence does not cover it. For a person with an honest bound b the rule keeps that guarantee, and what goes is everything else: nothing bounds what it refuses. Item (ii) after Ab5 says how much that can be. In the class of programs of total functions the rule answers at most 2ε·m positions of a batch inside any test of at most b − K_D − c bits that contains no asked input. "Not asked" is such a test as long as the recorded questions and answers can be described in fewer than about b/2 bits, because the set of asked inputs and a program that fits the answers then both have such a description. The rule then answers at most a fraction 2ε of any batch outside the asked inputs. This is the regime in which Section 3.1 says that tables of the data outweigh the human. For a person with b of the order of 10⁹ bits it holds, for instance, for a rehearsal of 10⁵ questions and answers of a few thousand bits each. (The step from item (ii) to "not asked" is my reading, not a statement of the note.) Neither "In short" nor answer 7 nor test 6 says that the rules are out of reach for a person. Section 7.4 and Section 9.5 do. This is FR1.

He would also want the price in his units, as the note gives it for R3 in Section 9.1. I computed it from the note's formulas (script, part 5). With L = 10, ε = ε′ = 0.1 and δ = 0.05, the 10⁵ answers of a working life pay for a bound b of 31 bits in the price of "The price, and what it buys"; for 67 bits with the count of the remark after the proof; and the claim that nothing is refused holds for b up to 44 bits, on a batch of at least 338 fresh tasks. The same answers pay for about 1440 bits in R1 at a failure probability of 0.1 (1442.7 by the formula), and for 717 in R6(b). For b = 1000 bits the first price is 2.8·10⁶ rounds, 28 working lives. So the batch rule is not affordable where "In short" says that imitation is ("a prior that already holds the human within about a thousand bits"). The note has the ratio in one sentence of Section 7.4 ("2/ε times that of R6(b)"); Section 0 compares the price only with the exponential one.

### FR1 (MINOR). In Section 0 and in test 6 the batch rules are not called empty for a person, and "In short" places them after what can be afforded [intro.md; assumptions.md]

*Sentence* [`intro.md`], in "In short":

> A rule with fewer unmarked failures, at the price of aborts, can be had on the rehearsed system. For a deterministic human in a class of functions, with a known bound on K, more can be had after rehearsal: on a batch of tasks from anywhere that is fixed in advance, with the scaffold's coins, each run is delivered or refused, and at most a small fraction of the batch is delivered with a run that is not the human's own (Section 7.4). For new inputs as they arrive nothing of the kind is proved here.

What is wrong for this reader. The three sentences follow "What can be afforded is …" and "its failures are not marked", and "can be had" and "more can be had" then read as two further things that can be afforded. The paragraph gives no price for either. For a person both are as empty as R1 (Section 7.1, "What it does not say"; Section 7.4, items (v) and (iv)). "the rehearsed system" and "the scaffold's coins" are used here before anything explains them. The outline asks that a bound which is empty for a person be called so in its place; the first reader graded the same omission for I1 as major (F6), because there the price was stated nowhere in the note. Here it is stated in Sections 7.4 and 9.5, so I grade it minor.

*Replacement:*

> Rules that may refuse do better for a deterministic human in a class of functions. On the computation that was run in advance, a rule that aborts has fewer unmarked failures. And if a number b that is at least K is known, then after rehearsal, on a batch of tasks from anywhere that is fixed in advance together with the scaffold's random bits, each run is delivered or visibly refused, and at most a small fraction of the batch is delivered, unmarked, with a run that is not the human's own (Section 7.4). Both rules have a price that is linear in K, or in b, so for a person they are as far out of reach as the rest. For a human who varies the second is not proved, and for new inputs as they arrive nothing of the kind is proved here.

*Sentence* [`intro.md`], the closing of answer 7:

> What can be had, for a deterministic human with a known bound on K, is this: on batches of tasks known in advance, runs that are the human's own or are refused, up to a small rate of unmarked errors.

*Replacement:*

> What can be had, for a deterministic human with a known bound b on K, is this: on batches of tasks known in advance, runs that are the human's own or are refused, up to a small rate of unmarked errors over the batch. The price is linear in b: for a person, with b of the order of 10⁹ bits, it is as far out of reach as that of R1, and with a b below K the errors are silent.

The first replacement has 145 words where the three sentences have 96; what it adds is the price, the person and the human who varies. For test 6 the replacement is in FR4, which rewrites the passage.

### FR2 (MINOR). Nothing says what becomes of the batch rules for a human who varies, or for a pool [shift-abstain.md; assumptions.md]

*Sentence* [`shift-abstain.md`], the first sentence of Section 7.5, "A human who is not deterministic":

> Dominance (Ab2(a)) holds as stated.

What is wrong. Section 7.5 goes through the rules of Section 7 for a human who varies and does not mention Ab5 and Ab6. Section 7.4 says "The human must be a function" and stops there. The proof file has the sentence (Remarks 7.10(c) and 7.13(iii)).

*Replacement:*

> Dominance (Ab2(a)) holds as stated. For the batch rules of Section 7.4 (Ab5, Ab6) nothing is proved for a human who varies: the rules keep the functions that agree with the recorded answers, and the proofs use that the human is one of them (Remarks 7.10(c) and 7.13(iii)).

*Sentence* [`assumptions.md`], Section 3.7, "Memory from one question to the next":

> A1 for the rehearsal then needs a fresh person for each question, and what is imitated is a pool of people: the sampler "a member of the pool, drawn afresh at every call", whose human system is a system of strangers who pass notes to one another, and whose K is the price of the pool's answer distributions, not of one person's (Remark 1.1a).

*Replacement (\*):* the same sentence, followed by

> A pool varies unless its members all give the same answers. So the statements that are made for a deterministic human do not apply to a pool as they stand, among them the bound of R1 on unfaithful runs, the first bound of R3, R6(b), Ab1, Ab5 and Ab6; and the certificate V1(a) will seldom be issued for it.

(\*) This is my inference from the definition of the pool as a sampler. Remark 1.1a of the proof file does not draw it. The editor should check it and, if it is accepted, add it to the remark.

### FR3 (MINOR). The known bound b is something the data cannot confirm, and the note does not say so; the price is not given in his units [shift-abstain.md; assumptions.md]

*Sentence* [`shift-abstain.md`], Ab5, "What it does not say":

> (iv) The human must be a function, and a bound b ≥ K must be known; if K > b the errors are silent. (v) For a person, with b ≥ K of the order of 10⁹ bits, the price is as far out of reach as that of R1.

*Replacement:*

> (iv) The human must be a function, and a bound b ≥ K must be known. The data do not show whether it holds: if K > b the errors are silent, and the soundness is then a bet, like that of the whitelists above (Remark 7.8(iii)). (v) For a person, with b ≥ K of the order of 10⁹ bits, the price is as far out of reach as that of R1.

*Sentence* [`shift-abstain.md`], Ab6, "What it does not say":

> (iii) The human must be a function, and a bound b ≥ K must be known; if K > b the errors are silent. (iv) The price is linear in L·b, and for a person, with b of the order of 10⁹ bits, as far out of reach as that of R1.

*Replacement (\*):*

> (iii) The human must be a function, and a bound b ≥ K must be known; if K > b the errors are silent, and nothing in the rehearsal shows it. (iv) The price is linear in L·b, and for a person, with b of the order of 10⁹ bits, as far out of reach as that of R1. In the units of Section 9.1: with L = 10, ε = ε′ = 0.1 and δ = 0.05, the 10⁵ answers of a working life pay for a bound b of 31 bits in the price above (67 bits with the sharper count of Theorem 7.11, item 3a), where they pay for about 1440 bits in R1 at a failure probability of 0.1.

(\*) The three numbers are mine: b = (n·ε·ε′/(4L) − ln(1/δ))/ln 2 = 31.7; b = (n·ε′/(2L·⌈1/ε⌉) − ln(1/δ))/ln 2 = 67.8; K = n·0.1/(L·ln 2) = 1442.7 (script, part 5).

*Sentence* [`assumptions.md`], Section 9, the first bet:

> Afterwards, for a human who is nearly deterministic, the certificate tells whether a given imitator is good enough (V1(a)); for a human who varies there is only the slow form of Section 8.7.

*Replacement:* the same sentence, followed by

> The batch rules of Section 7.4 need more than an affordable K: a number b that is known to be at least K. If it is not, their errors are silent, and the protocol's data do not show it.

### FR4 (MINOR). The three summaries of the batch rules are long, carry different limits, and the one in Section 0 has two sentences that cannot be read cold [intro.md; assumptions.md]

The batch rules are described in "In short" (91 words), in answer 7 (448 words, with 60 more in the closing), in Section 7.4 (3,098 words), in Section 9.5 (181 of the 378 words of the bullet), in test 6 (335 of 524 words), in Section 12 (262 words) and in Section 13 (99 words). The table of E.1 shows that no two of the summaries carry the same limits. A reader who wants to know what the rules give must compare them. The statement and all its limits belong in Section 7.4, once; the other places need the same few sentences.

In Section 0 the third way of answer 7 is, with 448 words, longer than answer 1 (383 words), which has the protocol and the main theorem. Two of its sentences stopped me.

*Sentence* [`intro.md`], answer 7, third way:

> With probability at least 1 − 2δ over the rehearsal, the set of tasks that the rule refuses for a given batch has probability below 4L·(b ln 2 + ln(1/δ))/(ε·n) under the rehearsed law. That is the chance that one further task, drawn independently of the batch, falls in the set; it is not the share of the batch that is refused, which for a small batch can be nearly all of it.

What is wrong. "The set of tasks that the rule refuses for a given batch" reads as the refused members of the batch, and a further task then "falls in the set" only by coinciding with one of them. Ab6(b) means a set of tasks with coins, fixed by the rehearsal and the batch, in which all refused tasks lie.

*Replacement:*

> With probability at least 1 − 2δ over the rehearsal, the tasks that the rule refuses for a batch all lie in a set of tasks, with coins, that has probability below 4L·(b ln 2 + ln(1/δ))/(ε·n) under the rehearsed law; the set depends on the batch. This says how seldom one further task, drawn independently of the batch, would fall in that set. It does not bound the share of the batch that is refused, which for a small batch can be nearly all of it.

*Sentence* [`intro.md`], answer 7, third way, in "The limits":

> tasks of a kind for which the rehearsal did not prepare are refused, possibly all of them, once some member of the class that fits the answers makes another run than the delivered one on more than a fraction ε of the batch, as when such tasks of one kind fill more than that fraction, and are otherwise delivered, right or wrong, within the rate ε;

*Replacement:*

> tasks for which the rehearsal did not prepare are either refused, possibly all of them, or delivered, right or wrong, within the rate ε: they are refused when one candidate that fits the answers makes another run than the delivered one on more than ε·m tasks of the batch, as a guard does when the tasks with its property fill more than a fraction ε of the batch;

*A shorter third way.* If the lead prefers to cut, the whole bullet, from the sentence quoted next to "or the errors are silent.", can be replaced by the text below. It has 347 words where the present bullet has 448, carries the limits of Section 7.4 that the present text lacks, and leaves the first claim of Ab6(b) to Section 7.4.

*Sentence* [`intro.md`], the first two sentences of the bullet:

> *On a batch known in advance: silently wrong at a small rate, for tasks from anywhere.* Let the class consist of functions, and the human be a member of weight at least 2^(−b), for a known b.

*Replacement of the whole bullet (\*):*

> *On a batch known in advance: silently wrong at a small rate, for tasks from anywhere.* Let the class consist of functions, and the human be a member of weight at least 2^(−b), for a known b. After the rehearsal of answer 1, take any batch of m tasks, from any source, and fix for each the random bits that the scaffold uses (its coins). A rule that only computes and asks nothing, and that is given a rate ε in (0, 1], delivers a run for some of the tasks and visibly refuses the others. At most ε·m of the delivered runs differ from the run that the human would have made on the same task and coins; this holds with certainty, whatever the tasks are, and the scaffold's questions may depend on the answers (Ab6(a)). After n ≥ 30·L·(b ln 2 + ln(1/δ))/ε rounds of rehearsal the rule refuses nothing, with probability at least 1 − 3δ, on a batch of at least (b ln 2 + ln(1/δ))/ε independent tasks from the rehearsed law with fresh coins (Ab6(b)). With b = K that is about thirty times the price of R1 for a failure probability ε; it is linear in b, and not exponential as the bound proved for the second way is. For single inputs and questions drawn independently from one law the rule is the algorithm of Goldwasser, Kalai, Kalai and Montasser (2020) (Ab5). The limits: a small batch, or tasks for which the rehearsal did not prepare, can be refused entirely; up to ε·m delivered runs are wrong without a mark, and if most of a batch is refused these can be all that is delivered; the whole batch, with its coins, must be fixed before any run is delivered, and every run must be computable in advance, without side effects; if b is below K the errors are silent; for a human who varies nothing is proved; and for a person, with b of the order of 10⁹ bits, the price is as far out of reach as that of R1.

(\*) Two things in it are my arithmetic: 1 − 3δ joins the event of the rehearsal (probability at least 1 − 2δ) with that of the batch (at least 1 − δ); and "about thirty times" is 2·14.8 against the L·K ln 2/ε rounds of R1.

*Sentence* [`assumptions.md`], Section 9.5, in the bullet "Silent failures":

> Given a batch that is known in advance, such a rule answers a part of it, visibly refuses the rest, and is silently wrong on at most a fraction ε of the batch, with certainty; at a price linear in b, and except with a small probability over the questions, what it refuses for a batch lies in a set of small probability under the law of its questions (Ab5), or under the rehearsed law of tasks (Ab6). But these rules do not act on what arrives one at a time, ε is a rate over a batch and not a bound for one run, the errors within it are not marked, and for a person the price is as far out of reach as that of R1 (test 6 of Section 10 has the statements, and what the rules refuse).

*Replacement:*

> Given a batch that is fixed in advance, such a rule answers a part of it, visibly refuses the rest, and is silently wrong on at most a fraction ε of the batch, with certainty, at a price linear in b. But these rules do not act on what arrives one at a time; ε is a rate over a batch and not a bound for one run, and the errors within it are not marked; a small batch, or one from another source than the questions, may be refused entirely; if b is below K the errors are silent; for a human who varies nothing is proved; and for a person the price is as far out of reach as that of R1 (Section 7.4 has the statements, and what the rules refuse).

*Sentence* [`assumptions.md`], test 6, the first sentence of the passage on the batch rules:

> Between the rock and the whitelist that is a bet stand the batch rules (Ab5 and Ab6, Section 7.4), whose soundness up to a rate ε is a theorem.

*Replacement of the passage from this sentence to the sentence that ends "with tasks in the place of inputs.":*

> Between the rock and the whitelist that is a bet stand the batch rules (Ab5 and Ab6, Section 7.4). Their soundness up to a rate ε is a theorem for a deterministic human and a known bound b on K, the hypothesis under which the soundness of the minimum rule is a theorem as well; what they change is the price. Given a batch that is fixed in advance, of inputs (Ab5, with questions drawn independently from one law) or of tasks for a rehearsed scaffold whose questions may depend on the answers (Ab6), the rule answers a part of it and visibly refuses the rest, and it is silently wrong on at most a fraction ε of the batch, with certainty. At a price linear in b, and except with a small probability over the questions, what it refuses for a batch lies in a set of small probability under the law of the questions, or of the rehearsed tasks. A large batch of independent draws from that law is then answered whole, with high probability, once the questions are enough for the second claim of Ab5(b) or Ab6(b); a small batch, or one from elsewhere, may be refused entirely. The limits are these. The rules do not act on what arrives one at a time. Their ε is a rate over a batch and not a bound for one run; for Ab5 on a batch of whole runs it allows a wrong answer in a fraction ε·L of the runs. The errors within the rate are not marked. If b is below K the errors are silent, and for a human who varies nothing is proved. And for a person, with b of the order of 10⁹ bits, the price is as far out of reach as that of R1.

This passage has 290 words where the present one has 335, and it carries the three limits that test 6 lacks.

## Part F. Question (4): is the bottom line stated plainly and early?

Yes. It is the second paragraph of the note. It says, in this order: the idea works for a computation that can be run in advance, and is in its core a known algorithm; the price is of the order of L·K/δ answers and no protocol does much better in the worst case; for a person K is of the order of 10⁹ bits and every bound on imitation is empty; what can be afforded; nothing says how to obtain the prior that would make imitation affordable; the imitator is not a copy and its failures are not marked. Answer 1 repeats that both of its bounds are empty for a person, answer 10 gives the numbers in his units, and Section 9 opens with a list of five bets, the first of which is the prior. The five places where the first reader missed the word "empty" (answer 1, R3, Ab1, I1, E1) all have it now.

The first reader listed five limits that were missing from the last answer. Four are now in Section 0: the human reads what the imitator wrote (answer 10); the failures of the mixture are not marked ("In short", answers 7 and 10); the tolerance of faults is assumed and never tested (answer 3); one person who answers n questions remembers them (answer 10). The fifth, that nothing says how to obtain the prior, is in "In short" and in answer 10.

Two things blur the paragraph. The first is its last quarter, on rules that refuse (FR1). The second is this clause.

### FR10 (WORDING). "In short": the guarantee for properties belongs to another imitator [intro.md]

*Sentence* [`intro.md`]:

> What can be afforded is a guarantee for each simple property that the human keeps; a check of a given imitator, for a human who is nearly deterministic; and imitation under a prior that already holds the human within about a thousand bits, which is what a working life of answers pays for (answer 10).

What is wrong. The paragraph has so far spoken of one imitator, the rehearsed mixture. The mixture does not keep a simple property at the property's price (Pr2(b), Pr2(c)); the guarantee is for the imitator built from tests, holds for a property that the human always keeps, and is not imitation. "a working life of answers" needs "one-hour".

*Replacement:*

> What can be afforded is this: for another imitator, built from tests and not from a class, a guarantee for each listed simple property that the human always keeps, which is not imitation (answer 8); a check of a given imitator, for a human who is nearly deterministic; and imitation under a prior that already holds the human within about a thousand bits, which is what a working life of one-hour answers pays for (answer 10).

## Part G. Question (5): where the length hurts

### G.1 The numbers

| | first reading | now |
|---|---|---|
| the note, words without headings | 20,236 | 49,841 (48,240 without the list of references) |
| Section 0 | 1,452 | 3,934 |
| Section 5.1 | 1,091 | 3,524 |
| Section 7.4 | 659 | 4,186, of which 3,098 on the batch rules |
| Section 9.5 | 313 | 1,582 |
| Section 10 | 761 | 2,412 |

The first reader estimated that his replacements would add about 700 words to Section 0. It has gained 2,480. The batch rules account for about 4,600 of the 29,600 words of growth: 3,098 in Section 7.4 and about 1,500 in Sections 0, 9.5, 10, 12 and 13.

Much of the growth is what the first reading asked for and what this reader needs: hypotheses, definitions at first use, "What it does not say", proofs of the short statements. Sections 1 to 3.1 and 3.7 are longer and better. Thirty-one sentences now say that a bound is empty for a person; that is the outline's rule, and I would not cut them, though a section that says it once at its head, as Sections 5.1 and 6 do, needs it less often below.

### G.2 Four ways in which the length hurts

1. *The same thing in several places, each time with other limits.* The batch rules (E.1). The whitelist is defined four times (answer 7, Section 7.4, Section 9.5, test 6) and the rock three times. The steeper prior is credited to him in answer 5, in "Squared weights are the steeper prior" (Section 5.1), after H2 (Section 5.2), in Section 9.4 and in test 4. The attribution of Pr5 stands in Section 8.5 and again, nearly word for word, in Section 12.
2. *Paragraphs of limits without a break.* "What it does not say" after Ab5 (514 words, items (i) to (v) in one paragraph) and after Ab6 (428 words, (i) to (vi)); the bullet "Silent failures" (378); test 6 (524); "A choice, not a sample" and "Against the mixture" in Section 8.5 (353 and 343); the paragraph on abstention in Section 12 (526). These hold the limits that he most needs, and he will lose them in the mass. Each numbered item should stand on a line of its own.
3. *Constructions in the main text.* The classes and scaffolds of the lower bounds and the examples are given in full where a sentence and a pointer would do.
4. *Section 0 is no longer brief.* It has 3,934 words. Answer 7 has 829, more than twice answer 1.

### FR9 (MINOR). Passages that he would skip and that could go back to the proof files [several sources]

I list them with the source, the first words and the size. For the passages in Sections 7 and 9, which I read in full, I give a replacement. For the others, which I read once, I say what to keep; the editor of the part must write the text.

In Sections 7 and 9.

(a) `shift-abstain.md`, Ab5, "What it does not say", item (iii), 252 words. Most of it fits a scaffold into Ab5, which Ab6 then does directly.

*Sentence* [`shift-abstain.md`], the first two sentences of the item:

> (iii) The batch must be known before any of it is answered. The calls of fresh runs are such a batch if neither the scaffold's questions nor their number depend on the answers.

*Replacement of the item, from this sentence to "is open.":*

> (iii) The batch must be known before any of it is answered. For a scaffold, the calls of fresh runs are such a batch only if neither the questions nor their number depend on the answers; the forms of (b) for that case, and a form by stages for questions that depend on the answers, are in the proof file (Remark 7.10), and for a rehearsed scaffold the form for whole runs follows (Ab6). For inputs that arrive one at a time nothing is proved. The obvious rule counts, for each member of V, the answered inputs at which that member differs from h, and refuses an input when a member that differs there has reached ε·m. It can be led by ε·m copies of one input to refuse every later input that was not asked (Example 7.9(c)); whether another rule for such inputs has the guarantees (a) and (b) is open.

(b) `shift-abstain.md`, the two remarks on another count: "A count of whole sequences of steps, in the place of pairs, …" after the proof of Ab5 (41 words) and "The proof of (b) counts the pairs on which h itself is unfaithful once for every step. …" after the proof of Ab6 (43 words). They halve a constant. Move both to the proof file, where they are items 3a.

(c) `assumptions.md`, Section 9.5, the three paragraphs from "Of the other fifteen objections, five are answered by the theory as it stands." to "which R3 assumes and the protocol never tests." (341 words). A reader who has the seven fatal objections does not need the other fifteen one by one. Keep the first sentence of each paragraph and a pointer to Section 8 of the proof file.

In sections that I read once.

(d) `hellinger-runs.md`, Section 3.2: the proof of L4, from "*Proof.* Follow a run of A" to "tends to 2σ as κ grows. ∎" (556 words). It is correct, and it is marked off, so it costs a reader little. If room is wanted it can become the following idea (\*): "*Idea.* Follow a run of A, and let Ψ be the square root of the likelihood ratio of B to A along it. Then E[Ψ] = 1 − H²(Q_A, Q_B), and at call j the conditional mean of Ψ is multiplied by 1 − H²_j while the second moment of the factor is at most 1. An inequality for one step gives E[max(m − Ψ, 0)²] ≤ (m − 1)² + 2m²·σ for every m ≥ 1, and each of (a), (b) and (c) follows from this by an inequality between two functions of one variable; for (a) take m = 2 and ½·max(2 − u, 0)² ≥ 3/2 − u. Proof: `proofs/hellinger-runs.md`, Corollaries 2.3 and 2.11."

(e) `hellinger-runs.md`, Section 3.2, "The factor L under the root is necessary": the two variants, from "Two variants are proved in `proofs/hellinger-runs.md`." to "(K ≥ 8, L a multiple of K with L ≥ 4K, ε ≤ 1/65)." (84 words).

(f) `lower-bounds.md`, Section 4.3: Protocol AB with its two kinds of step, its stopping rule and its idea, from "*Protocol AB* (named after its two kinds of step)." to "Proof: Theorem 3.3." (about 430 words). Keep the statement of N2c, one sentence on the two kinds of step, and the paragraph "What it does not say", whose point about A2 he needs.

(g) `lower-bounds.md`, Section 4.3, "**Random questions against chosen ones**" (256 words): keep the class in one sentence and the conclusion "random calls cost at least L/(10δ) − 0.4/K times as much as chosen questions".

(h) `lower-bounds.md`, Section 4.4, N5: "The class and the scaffold" and "Idea" (201 words).

(i) `lower-bounds.md`, the block of Section 6.1: from "*What S2 needs.* The mixture has to be sampled." to "is not uniform over programs." (414 words on how to sample the mixture and on time bounds). Keep two sentences: the mixture must be sampled, which a fixed time bound allows at the factor 2^(2ℓ+1); without a time bound no sampler that halts dominates.

(j) `shift-abstain.md`, Section 6.1: S1(b) on visit measures and the example after the proof (241 words).

(k) `one-mind.md`, Section 5.1, R5: parts (a) and (b), "The scaffold and the classes" and the paragraph that begins "In (a), call a run good" (575 words). The opening statement of R5 (95 words) says what he needs: a single member can fail where the committee does not.

(l) `one-mind.md`, Section 5.1: "**Squared weights are the steeper prior.**" (286 words) repeats "What it does not say" after R6 and the remark after H2. Keep its last four sentences, on what Paper 2 proves.

(m) `property-online.md`, Section 8.4: "*The rule with one rate.*" (127 words). Section 8.5: "A choice, not a sample" (353 words; the tilted sampler can go, the first three sentences stay); "Computation" (108 words); "*Attribution.*" (199 words; it is in Section 12).

(n) `property-batch.md`, Section 8.6: the formula and the twin construction of Pr2(b), and the construction of Pr2(c) (258 words).

Taken together these are more than 4,000 words.

### G.3 Passages that are still too compressed to read cold

In Section 0: the second way of answer 7 (replacement in FR8); two sentences of the third way (FR4); the sentence on the bet in answer 10, which has 93 words (FR8). In Section 7: the sentence on rocks in "What it does not say" after Ab2, and the two sentences on decomposition at the end of "Rocks" (FR12). In Section 10: test 2 (FR14). In Section 8.6: Pr2(a) (FR15). The table of Ab4 is dense, but each of its symbols is explained in the lines after it, and I could read it.

## Part H. Question (6): terms and symbols used before they are defined

### FR8 (MINOR). Section 0: seven terms used before they are defined, or never defined [intro.md]

| term | first use | defined |
|---|---|---|
| "the rehearsed system", "the scaffold's coins" | "In short" | "Rehearse" in answer 1; the scaffold's random bits in Section 1 |
| "the human system" | answer 3 | Section 1 |
| "closed system" | answer 5 | Section 1 ("open" is defined in answer 6) |
| "silent errors", "abstentions" | answer 6 | answer 7 and Section 7 |
| "a test … separates", "the two plausible sets" | answer 7, second way | "test" in answer 8, with another meaning; the sets in Section 7.2 |
| "the separation" | answer 10 | Section 9.2 |
| "a generic prior" | answer 1, and on 23 lines of the note | nowhere by that name; "In short" and Section 9.1 describe it |

The first row is repaired by the replacement of FR1. For the others:

*Sentence* [`intro.md`], "In short":

> For a person, under a prior that does not already know the person, K is of the order of 10⁹ bits, and every bound on imitation in this note is empty.

*Replacement:*

> For a person, under a prior that does not already know the person (a *generic* prior), K is of the order of 10⁹ bits, and every bound on imitation in this note is empty.

*Sentence* [`intro.md`], answer 3:

> If the human system reaches a good outcome even when any θ·L of its answers are replaced, then

*Replacement:*

> If the computation answered by the human (the *human system*) reaches a good outcome even when any θ·L of its answers are replaced, then

*Sentence* [`intro.md`], answer 5:

> The data fix the human's behaviour on the inputs of one closed system and nothing else.

*Replacement:*

> The data fix the human's behaviour on the inputs of one *closed* system, that is, one computation that is run in advance on tasks from a fixed law (Section 1), and nothing else.

*Sentence* [`intro.md`], answer 6:

> an expected number of silent errors and unanswered abstentions which, multiplied by its bound on the number of questions plus one, is at least 3·2^K/16;

*Replacement:*

> an expected number of *silent errors* (wrong answers that nothing marks) and of unanswered *abstentions* (refusals to answer that nobody makes good) which, multiplied by its bound on the number of questions plus one, is at least 3·2^K/16;

*Sentence* [`intro.md`], answer 7, second way:

> Then, over the larger of the two plausible sets of Section 7.2 and for the class of all programs, the rule refuses every unasked input that a test of fewer than about K bits separates from the asked ones (Ab2(c)); and over the smaller one the bound proved for its abort probability on the rehearsed system is small only after of the order of L·K·2^K questions (Ab2(d)).

*Replacement:*

> Section 7.2 has two ways of cutting the plausible set. With the larger set, and for the class of all programs, the rule then refuses every unasked input with a property that no asked input has and that a program of fewer than about K bits decides (Ab2(c)). With the smaller set, the bound proved for its abort probability on the rehearsed system is small only after of the order of L·K·2^K questions (Ab2(d)).

*Sentence* [`intro.md`], answer 10:

> One bet changes the rate and leaves the factor K: if the human is deterministic and is separated from every other member of a class of functions without patches, that is, a class in which no member differs from another only on runs of small probability, and if one posterior draw answers each rehearsal run, then the probability that a run answered by a draw from the last posterior is not the human system's run falls exponentially in n once n exceeds about 2L·K ln 2/γ, γ being the separation (I1, Section 9.2).

*Replacement:*

> One bet changes the rate and leaves the factor K. Let the human be deterministic and separated from every other member of a class of functions without patches, that is, a class in which no member differs from another only on runs of small probability; and let one posterior draw answer each rehearsal run. Then the probability that a run answered by a draw from the last posterior is not the human system's run falls exponentially in n once n exceeds about 2L·K ln 2/γ, where γ is the separation: the runs of every other member differ from the human's with probability at least γ, or not at all (I1, Section 9.2).

The letter m is the number of validation calls in answer 2 and the number of tasks of a batch in answer 7. I did not stumble on it.

### FR12 (WORDING). Section 7: "the bet"; the letter P; "budget"; "frozen"; "simpler than about K"; the sentences on decomposition; the standing assumptions [shift-abstain.md]

(a) The word "bet" occurs in Section 7 only in the heading "Between the rock and the bet". Section 7 calls the whitelist's soundness an assumption; the five bets of Section 9 are other things.

*Sentence* [`shift-abstain.md`]:

> **Between the rock and the bet: batches.** The rules above are never silently wrong, or they count their silent errors on asked inputs only, or, like Thr_η on the system it rehearsed, per run of that system.

*Replacement:* the same two sentences, followed by

> With a parameter that makes their soundness a theorem they are rocks; with a moderate parameter their soundness is an assumption that the data cannot confirm, a bet.

(b) In the block of Ab5 the letter P is the law of the questions, twelve times, while P is the human everywhere else in the note.

*Sentence* [`shift-abstain.md`]:

> Put to the human n questions drawn independently from a law P on inputs (in this block P is that law, and the human is f).

*Replacement:*

> Put to the human n questions drawn independently from a law μ on inputs.

and μ for P at the ten further places of the block where P is that law ("P-mass" three times, "drawn from P" twice, "draws from P", "questions from P" twice, "P uniform", "the law P"). Section 8.7 already writes μ for a law on inputs.

(c) "enumeration, budget b": N7(b) introduces enumeration with "a known b ≥ K" and no budget.

*Sentence* [`shift-abstain.md`], row 2 of the table of rocks and whitelists:

> | enumeration, budget b | sep ≤ b − K_D − c | sep ≤ 2b + c | b ≥ K |

*Replacement:*

> | enumeration with the bound b (N7(b), Section 6.2) | sep ≤ b − K_D − c | sep ≤ 2b + c | b ≥ K |

*Sentence* [`shift-abstain.md`]:

> With ε·m < 1 it is enumeration with budget b, frozen: never wrong, and a rock below complexity b − K_D − c (row 2 of the table).

*Replacement:*

> With ε·m < 1 it is enumeration with the bound b, used after the last question: never wrong, and a rock below complexity b − K_D − c (row 2 of the table).

"Frozen" is defined in Section 2 for an imitator that is fixed and answers with fresh coins. In Section 7 it means that no further question is put, so that the set A no longer grows; one sentence where "A frozen rule is a *rock*" stands would say so.

(d) "Simpler than about K" mixes the complexity of an input with sep, and the sentence joins two statements about two different plausible sets.

*Sentence* [`shift-abstain.md`], "What it does not say" after Ab2:

> Then by (c) Min over the ratio set refuses every unasked input simpler than about K, and the bound of (d) is small only when n is of the order of L·K·2^K, for samplers of L²·K·4^K: empty for a person.

*Replacement:*

> Then two things follow. By (c), Min over the ratio set refuses every input x with sep(x; A) below about K, and so every unasked input that a program of fewer than about K bits prints. And the bound of (d), which is for the top set, is small only when n is of the order of L·K·2^K, for samplers of L²·K·4^K. Both are empty for a person.

(e) His worry that decomposition supplies the property that separates the test inputs from the asked ones is answered, for the rules that abstain, in the last two sentences of a paragraph of 230 words, by row numbers.

*Sentence* [`shift-abstain.md`], in "Rocks":

> If the calls of a decomposition share a property of fewer than r − c bits that no asked input has, rows 1 and 3 to 5 refuse them all, and row 2 does if b − K_D ≥ r; the mixture errs at each with probability at least 2^(−r−c).

*Replacement, as a paragraph of its own:*

> *Decomposition.* This is where the researcher's worry about task decomposition lands. Suppose that the calls of a decomposition share a property that no asked input has and that a program of fewer than r − c bits decides. Then the rules of rows 1, 3, 4 and 5 refuse every one of these calls, and so does enumeration (row 2) if b − K_D ≥ r. The mixture (row 6) answers them, and at each of them it gives another answer than the human's with probability at least 2^(−r−c).

(f) Sections 3, 5.1 and 9 say at their heads that A1 to A3 hold. Sections 6 and 7 do not, although S4, Ab1(b), Ab2(d) and Ab6 are statements about a rehearsal and rest on R1 or on the bound behind R6(b). A reader of Section 7 alone cannot tell.

*Sentence* [`shift-abstain.md`], the first paragraph of Section 7:

> Until Section 7.5 the human is a function f.

*Replacement:*

> Until Section 7.5 the human is a function f. Where a statement speaks of rehearsal (Ab1(b), Ab2(d), Ab6), A1 to A3 hold for it, as in Section 3.

*Sentence* [`shift-abstain.md`], the first paragraph of Section 6:

> Rehearsal draws the top-level input z, the *task*, from the law D₀; deployment may draw it otherwise, or from no law at all.

*Replacement:*

> Rehearsal draws the top-level input z, the *task*, from the law D₀; deployment may draw it otherwise, or from no law at all. A1 to A3 hold for the rehearsal, as in Section 3.

### FR13 (WORDING). Section 9: "batches" in two senses; "a late round" [assumptions.md]

*Sentence* [`assumptions.md`], Section 9.1:

> And questions that are answered at the same time are all drawn with the same mixture, so that the bound counts batches of answers in the place of answers (Proposition 6.3).

*Replacement:*

> And questions that are answered at the same time are all drawn with the same mixture, so that the bound counts batches of answers in the place of answers (Proposition 6.3); a batch is here a set of questions that are answered at the same time, not a list of inputs fixed in advance as in Section 7.4.

*Sentence* [`assumptions.md`], Section 9.5:

> on one class questions chosen freely save a factor of order L/δ (Section 4.3), and in an example a late round saves a factor of order 1/δ;

*Replacement:*

> on one class questions chosen freely save a factor of order L/δ (Section 4.3), and in an example a round drawn from the second half of the rehearsal, in the place of a uniformly drawn one, saves a factor of order 1/δ (`proofs/assumptions.md`, O7(iv));

I took the meaning of "a late round" from objection O7 of the proof file and did not check the example.

For Section 10 see FR14 in Part I.

## Part I. Question (7): the seven tests

| test | verdict in the note | what supports it in the note | justified by what the note proves? | would he accept it? |
|---|---|---|---|---|
| 1 guard | "met in frequency: a property fixed in advance is met unasked with probability at most L/n, and what is done there is the prior's choice; all properties at once only at the price K; not met outside a closed deployment" | R7 with its proof and "In bits" (Section 3.3); N1 with its proof; S4(i) with its proof; Examples 3.4 and 3.5 by pointer | Yes. | Yes. The cell no longer says "passed". He will want the number of bits, and he will ask about the guard on an internal variable (FR14). |
| 2 machine | "the rates are the scheme's; K, rare inputs and every route to a small K are the machine's" | R7 and V1(a), which mention no machine; Paper 1, Proposition 8.2, and the companion note, Theorem 3, by pointer; Proposition 2.4 in Section 9.1 | Yes; two of the statements are by pointer. | Yes. It concedes his own remark about the programming language. The paragraph is hard to read (FR14). |
| 3 referent | "passed under A3 as far as R1 is not empty; for a person under a generic prior R1 is empty, and the test is then not passed" | the two statements of Section 3.7, "A3: the protocol's coins", stated with their status; the tables of the data in Section 3.1 | Yes. The two facts that the first reader found only by pointer are now stated in the note. | Yes. The cell says "not passed" where the paragraph says "it can fail"; the cell is the plainer of the two. |
| 4 copy | "not passed" | Section 9.4 in four parts; Pr7(a), H2 and R6(c) as stated in the note; Propositions 7.8 to 7.10 by pointer | Yes. | Yes. The paragraph names his steeper prior and says that his ideal theorem is obtained for the law of a run on one scaffold and no further. |
| 5 budget | "not passed" | the table of Section 9.1; N2b, N8 and the additive bound; V1(a) | Yes. I recomputed the break-even numbers and the 300 answers of the certificate. | Yes. |
| 6 rock | "not a rock; its failures are silent" | Section 7 | Yes, for Protocol R, which the verdict is about. | The verdict, yes. The paragraph has 524 words, of which 335 are on the batch rules, and it does not say that these are out of reach for a person (FR4 has a shorter passage). |
| 7 horizon | "outside the theorems" | N8; the hypothesis of R3 | Yes. | Yes. |
| the imitator built from tests | no cell; a last paragraph | Pr6(b); R7; the example after Pr6 by pointer | Yes. | Yes. It answers the question that the first reader said he would ask, and it says that the guard is met only in frequency. |

### FR14 (WORDING). Test 2 has two terms that the note does not explain and one sentence of 90 words; test 1 lacks the number of bits and does not mention the guard on an internal variable [assumptions.md]

*Sentence* [`assumptions.md`], test 2:

> For every decidable set Q of inputs and every computable behaviour b on Q there is a universal machine, at most K(Q, b) + c bits from the given one (K(Q, b) being the length of a shortest program for the pair), on which the mixture, after any data that do not meet Q, gives the answers of b at any finitely many inputs of Q probability at least one half (Paper 1 (see References), Proposition 8.2, for the mixture over programs that compute functions and for the one-tape version). And for every scheme whose only bias is the machine's and for two possible answers, a machine sep(x; A) + c bits away exchanges the two answers at an unasked input x (`ultranatural/note.md`, Theorem 3; see References).

What is wrong. "the one-tape version" is a term of Paper 1 that the note does not explain. "every scheme whose only bias is the machine's" has no definition; the companion note says "every scheme whose inductive bias comes from the reference machine alone" and makes it exact. The letter b is a behaviour here and the bound on K in test 6.

*Replacement:*

> Take a decidable set Q of inputs and a computable way of answering on Q, and let ℓ be the length of a shortest program for the pair. There is a universal machine, at most ℓ + c bits from the given one, on which the mixture, after any data that do not meet Q, answers in that way at any finitely many inputs of Q with probability at least one half (Paper 1 (see References), Proposition 8.2, which treats the mixture over programs that compute functions and a second version of the mixture that is defined in that paper). And for every scheme whose inductive bias comes from the reference machine alone, which the companion note makes exact, and for two possible answers, a machine sep(x; A) + c bits away exchanges the two answers at an unasked input x (`ultranatural/note.md`, Theorem 3; see References).

*Sentence* [`assumptions.md`], test 1:

> N properties cost the factor N; so with probability at least 1 − 2^k·L/n every property with a description of at most k bits, in a fixed prefix-free language, that an input of the deployed run has was already the property of an asked input (Corollary 3.2′).

*Replacement (\*):* the same sentence, followed by

> For n = 10⁵ and L = 10 that reaches descriptions of at most 9 bits at probability 0.9, and at no probability more than 13 bits (Section 3.3). The language may be any that is fixed before the protocol's coins are drawn, also one whose programs may use the human's own program; so the bound covers, to the same number of bits, the guard on an internal variable of the researcher's notes, that is, a property of inputs that is simple only given the human.

(\*) The second sentence is my inference from R7, which holds for any N sets fixed before the protocol starts and assumes nothing about how they are described. The digest records this guard as his third form of the obstruction (its Section 3, F3: "if this internal variable is set 0, then the if statement triggers"). The note does not mention it anywhere. The bound is uniform over the list, so it also covers a guard that is chosen, among the listed ones, as one that never fired in the data. It does not cover a property outside every list of that size that was fixed in advance, such as "not yet asked", as the paragraph already says.

## Part J. Further findings on Section 0

### FR5 (MINOR). Answer 2 does not say in numbers how far coverage reaches [intro.md]

*Sentence* [`intro.md`]:

> Each property fixed in advance is met unasked with probability at most L/n; so with probability at least 1 − δ no property that a program of at most log₂(δn/L) bits decides is met unasked, the programs being those of a prefix-free language fixed in advance (Section 3.3).

What is wrong. This is the note's answer to the obstruction that he returns to most, under a heading that promises "a guarantee". Section 3.3 gives the reach in numbers; Section 0 gives the formula. He writes down himself when a constant makes a statement empty, and here it nearly does.

*Replacement:* the same sentence, followed by

> That is not far: for n = 10⁵, L = 10 and δ = 0.1 these are the programs of at most 9 bits, and no choice of δ reaches beyond 13 bits.

### FR6 (MINOR). Answer 8 does not say what became of his objection to the property idea [intro.md]

*Sentence* [`intro.md`]:

> This is the exact sense in which "the imitator keeps the properties the data had" can be had without assuming that the human belongs to a class. It is not imitation.

What is wrong. He recorded the defeater of his own idea: properties that held so far contradict one another at a new input. Section 8 opens with "the objection stands", Section 8.4 says after Pr6 where it stands, and the last paragraph of Section 10 repeats it. Section 0 gives the guarantee of Pr6 as an expected number of calls and does not say that at a rare kind of input it is silent. This is, for the imitator built from tests, the sentence that answer 2 has for the mixture ("What the imitator does at an input that is met unasked is the prior's choice").

*Replacement:*

> This is the exact sense in which "the imitator keeps the properties the data had" can be had without assuming that the human belongs to a class. The researcher's objection to the idea stands: properties that held so far can contradict one another at a new input, and at a kind of input that runs meet less often than about once in n rounds a listed property that the human always keeps can still be broken nearly every time the input comes (Section 8.4, after Pr6). It is not imitation.

### FR7 (MINOR). The guide to a first reading sends the reader into a part that cannot be read on its own [intro.md]

*Sentence* [`intro.md`]:

> A first reading can be this section; Sections 1 to 3.1, which have the model, the protocol and the main theorem with its proof; the last part of Section 7.4, from "Between the rock and the bet" on, which has the rules for batches; and Sections 9 and 10, on what remains a bet and on the seven tests.

What is wrong. The last part of Section 7.4 uses, in its first page, Thr_η, enumeration and N7(b), Ab2(d), sep(x; A), K_D, "a rock below complexity" and "row 2 of the table", all defined earlier in Section 7 or in Section 6.2. The guide also gives the batch rules the same rank as the main theorem, and it leaves out Section 3.3, which has 459 words and is what rehearsal does about his guard.

*Replacement:*

> A first reading can be this section; Sections 1 to 3.1, which have the model, the protocol and the main theorem with its proof; Section 3.3, on what rehearsal does about the guard; and Sections 9 and 10, on what remains a bet and on the seven tests. The rules for batches are in the last part of Section 7.4, from "Between the rock and the bet" on; that part uses the definitions at the head of Section 7, the paragraph "Rocks and whitelists" before it and enumeration (N7(b), Section 6.2).

### FR11 (WORDING). Answer 1 does not name the assumption on the protocol's coins; answer 10 offers the check without its condition [intro.md]

*Sentence* [`intro.md`], answer 1:

> Suppose that the human is in the class with prior weight 2^(−K) and that a run makes at most L calls.

*Replacement:*

> Suppose that the human is in the class with prior weight 2^(−K), that a run makes at most L calls, and that the protocol's coins are fresh and the class and its weights were fixed before them (Section 1 has the three assumptions, A1 to A3).

*Sentence* [`intro.md`], answer 10:

> So the protocol works where the prior is already that close, K being the bits that it still lacks; or for properties, at their own price; or as a check of an imitator obtained in any way.

*Replacement:*

> So the protocol works where the prior is already that close, K being the bits that it still lacks; or for properties, at their own price; or as a check of an imitator obtained in any way, if the human is nearly deterministic.

### FR15 (WORDING). Section 8.6, Pr2(a): the confirmation of his own claim is the last sentence of a paragraph of 321 words [property-batch.md]

*Sentence* [`property-batch.md`]:

> For all programs this proves the claim of the researcher's notes that a property is kept with probability at least 2^(−C(R)), C(R) being the complexity of the property, in this reading: for data that keep the property, up to the constant c, and with no answer counted as keeping the property.

What is wrong. The digest lists this claim among the three results of his notes that are usable in a protocol. The outline says to lead with the result. Here the result for him comes after the definition of closure under redrawing, the model of programs and two consequences.

*Replacement:* move the sentence, unchanged, to the head of the paragraph, directly after "*For the inputs already seen, the price of R is enough.*", and begin the next sentence with "Precisely: suppose that the class is …".

## Part K. List of findings

Grades as in the first report. "Where" names the section of the note and, in brackets, the section source to edit. The exact sentences and the replacements are in Parts E to J.

| no. | grade | where | finding | fix |
|---|---|---|---|---|
| FR1 | MINOR | Section 0, "In short" and the closing of answer 7; test 6 [intro.md; assumptions.md] | The batch rules are not called empty for a person in Section 0 or in test 6, and "In short" places them after "what can be afforded" without a price. For b = 1000 bits the price is 28 working lives; a working life pays for 31 bits where it pays for about 1440 in R1. | Two replacements in Part E; test 6 by the passage of FR4. |
| FR2 | MINOR | Sections 7.4, 7.5 and 3.7 [shift-abstain.md; assumptions.md] | Nothing in the note says what becomes of Ab5 and Ab6 for a human who varies (the proof file says: nothing is proved). A pool of people, the remedy for memory, varies, so the statements for a deterministic human do not apply to it. | One sentence in Section 7.5; one sentence (\*) in Section 3.7. |
| FR3 | MINOR | Section 7.4, Ab5 (iv) and Ab6 (iii), (iv); Section 9, first bet [shift-abstain.md; assumptions.md] | The known bound b ≥ K is itself something that the data cannot confirm; the proof file calls the soundness "a bet, like that of the whitelists" if it fails, and the note dropped this. The price is not given in the units of Section 9.1. | Three replacements in Part E, one with numbers (\*). |
| FR4 | MINOR | Section 0, answer 7, third way; Section 9.5, "Silent failures"; test 6 [intro.md; assumptions.md] | Three summaries of the batch rules, of 448, 181 and 335 words, each with other limits; two sentences of the first cannot be read cold. | Two sentence replacements, a shorter bullet (\*), and shorter passages for Section 9.5 and test 6, in Part E. |
| FR5 | MINOR | Section 0, answer 2 [intro.md] | The reach of coverage, 9 to 13 bits for a working life of answers, is in Section 3.3 and not in Section 0. | One sentence, Part J. |
| FR6 | MINOR | Section 0, answer 8 [intro.md] | What became of his own objection to the property idea, and the silence of Pr6 at rare kinds of input, are not in Section 0. | One sentence, Part J. |
| FR7 | MINOR | Section 0, last paragraph [intro.md] | The guide to a first reading sends the reader into the last part of Section 7.4, which uses eight terms defined earlier, and leaves out Section 3.3. | Replacement in Part J. |
| FR8 | MINOR | Section 0, answers 3, 5, 6, 7 and 10 and "In short" [intro.md] | Seven terms are used before they are defined, or never defined: the rehearsed system and the scaffold's coins, the human system, closed system, silent errors and abstentions, "a test separates" and "the two plausible sets", the separation, a generic prior. | Six replacements in Part H; the first term by FR1. |
| FR9 | MINOR | Sections 3.2, 4.3, 4.4, 5.1, 6.1, 7.4, 8.4 to 8.6, 9.5 [hellinger-runs.md; lower-bounds.md; one-mind.md; shift-abstain.md; property-online.md; property-batch.md; assumptions.md] | More than 4,000 words of constructions, variants and side results that this reader would skip and that the proof files hold. | List (a) to (n) in Part G, with a replacement for item (iii) of Ab5. |
| FR10 | WORDING | Section 0, "In short" [intro.md] | "a guarantee for each simple property that the human keeps" reads as a property of the protocol's mixture; it belongs to the imitator built from tests. | Replacement in Part F. |
| FR11 | WORDING | Section 0, answers 1 and 10 [intro.md] | Answer 1 does not name A3. Answer 10 offers the check "of an imitator obtained in any way" without "if the human is nearly deterministic". | Two replacements in Part J. |
| FR12 | WORDING | Sections 6, 7, 7.2 and 7.4 [shift-abstain.md] | "the bet" is not explained in Section 7; P is the law of the questions in Ab5; "budget" and "frozen"; "simpler than about K"; the answer to his worry about decomposition is two sentences with row numbers; Sections 6 and 7 do not say that A1 to A3 are assumed. | Eight replacements in Part H. |
| FR13 | WORDING | Sections 9.1 and 9.5 [assumptions.md] | "batches" has another meaning than in Section 7.4; "a late round" is not explained. | Two replacements in Part H. |
| FR14 | WORDING | Section 10, tests 1 and 2 [assumptions.md] | Test 2: "the one-tape version", "whose only bias is the machine's", the letter b, a sentence of 90 words. Test 1: no number of bits; the guard on an internal variable is covered by R7 and not mentioned. | Two replacements in Part I, the second (\*). |
| FR15 | WORDING | Section 8.6, Pr2(a) [property-batch.md] | The sentence that confirms his own claim is the last of a paragraph of 321 words. | Move it to the head of the paragraph, Part J. |
