# Consistency of the reassembled note (final reading)

The note was assembled afresh from `research/sections/` with `research/orchestration/assemble.py`, in a scratch copy of `research/sections` and `research/orchestration`. The result is identical, byte for byte, to the project's `note.md` (1147 lines, 267,697 characters), and the section sources are those of commit b5a93b60, which changed only `verification/README.md`. I read the whole assembled note once, from the title to the end of the list of references. The script `verification/code/final-consistency_checks.py` assembles the note itself in a temporary directory and runs the mechanical checks. Its output is saved as `verification/code/final-consistency_checks.out`. Much of that output is lists that have to be read, and this report says what I found when I read them.

No statement of the note was found to contradict another, and no citation was found that points to something that does not exist. One sentence of Section 0 gives a factor wrongly (finding 1). The other findings are about wording and the conventions.

## 1. Findings

Each finding gives the passage as it stands, the section source that holds it and a replacement. I checked that every old passage occurs exactly once in its source file and that none of the eleven replacements in `assemble.py` touches it. Grades: **minor** means a wrong or misleading statement that a reader could act on; **nit** means wording or a convention.

**Finding 1 (minor; Section 0, answer 7, first bullet; `research/sections/intro.md`).** Ab1(b) bounds the wrong answers per run by L·K/(n·log₂(1/η)) = L·K ln 2/(n·ln(1/η)). R1 bounds the unfaithful calls per run by L·K ln 2/n. The ratio of the two bounds is therefore ln(1/η), not log₂(1/η). `proofs/shift-abstain.md` says "smaller by the factor ln(1/η)" (line 406) and "its gain is the factor ln(1/η)" (line 430). The note overstates the gain by the factor 1/ln 2 ≈ 1.44.

* Old: `fewer silent errors by the factor log₂(1/η), at the price of aborts.`
* New: `fewer silent errors than the bound L·K ln 2/n of R1 by the factor ln(1/η), at the price of aborts.`

**Finding 2 (nit; Section 0, answer 7, third bullet; `research/sections/intro.md`).** The letter ε is used ("At most ε·m of the delivered runs …") but never introduced in this bullet. Everything else in the bullet (b, m, δ, n, L) is defined.

* Old: `A rule that only computes, and asks nothing, delivers a run for some of the tasks and visibly refuses the others.`
* New: `A rule that only computes and asks nothing, and that is given a rate ε in (0, 1], delivers a run for some of the tasks and visibly refuses the others.`

**Finding 3 (nit; Section 0, answer 6, first bullet; `research/sections/intro.md`).** The sentence is about N possible task laws and about the laws that programs of ℓ bits sample. S3 is about a property of tasks and contains neither bound. The bounds 2^ℓ and 2^(2ℓ+1) are in S2 and N3, and S4(ii) collects them.

* Old: `(S2, S3, N3)`
* New: `(S2 and N3, collected in S4(ii))`

**Finding 4 (nit, convention on "audit"; Section 11; `research/sections/toy.md`).** apply-notes.md, Section 3, asks for "questions put to the human at random (audits)" at the first use of "audit" in a section. In Section 11 the first use is "audited answers", and it has no explanation. (In Section 4 the word is defined where it first occurs, in Protocol AB.)

* Old: `With the deterministic human its audited answers were exact sums in every round of the second half of each experiment.`
* New: `With the deterministic human its answers at the audited calls, that is, at the calls put to the human at random (audits), were exact sums in every round of the second half of each experiment.`

**Finding 5 (nit, convention on the two papers; Section 12; `research/sections/related-work-final.md`).** The convention asks for "Paper 1" or "Paper 2" with the pointer "(see References)" at the first use in a section. Every other section follows it. Section 12 gives no pointer for either paper.

* Old: `and Paper 1 (Proposition 5.7(b)) the bound on every sequence of pairs.`
* New: `and Paper 1 (see References; Proposition 5.7(b)) the bound on every sequence of pairs.`
* Old: `The floor that it extends to all protocols is Proposition G.5 of Paper 2 for the mixture;`
* New: `The floor that it extends to all protocols is Proposition G.5 of Paper 2 (see References) for the mixture;`

**Finding 6 (nit, convention on defined terms; Section 13, questions 2 and 8; `research/sections/open.md`).** The convention asks that "patch", "a class without patches" and "whitelist" be defined at their first use in each section that uses them. Section 13 uses all three and defines none of them.

* Old: `2. **Classes without patches.** If the human is separated from every other member of a class,`
* New: `2. **Classes without patches.** A *patch* of a member is another member that differs from it only on runs of small probability, and a class is without patches if no member is a patch of another (Section 9.2). If the human is separated from every other member of a class,`
* Old: `a bound on what the threshold rule refuses (its width as a whitelist);`
* New: `a bound on what the threshold rule refuses (its width as a whitelist, that is, a number of bits such that the rule refuses only inputs that a test of at most that many bits separates from the asked ones; Section 7.4);`

**Finding 7 (nit; Section 9.5, paragraph "Eight can be answered at a price"; `research/sections/assumptions.md`).** The paragraph announces eight objections but has seven sentences after the announcement. Two objections share the first sentence: O6 (A1 is false of people) and O19 (one person who answers all the questions), as `proofs/assumptions.md`, Section 8, lists them. My count of the table there agrees with the note's numbers: seven fatal objections, five answered, eight answerable at a price and two outside the theorems, twenty-two in all. A reader who counts the sentences finds seven.

* Old: `Eight can be answered at a price. A1 is false of people: memory inside a piece of work is met by asking whole episodes (E1), and memory from one question to the next by a pool of people, one for each question, which is then what is imitated (Section 3.7).`
* New: `Eight can be answered at a price. A1 is false of people: memory inside a piece of work is met by asking whole episodes (E1). And one person who answers all n questions remembers them, which is met by a pool of people, one for each question, which is then what is imitated (Section 3.7).`

**Finding 8 (nit; Section 7, first paragraph; `research/sections/shift-abstain.md`).** The sentence says that a test is a set of pairs of question and answer "in Sections 3.5 and 8". In Sections 8.2 and 8.3 a test is a set of runs. It is a set of pairs only for a scaffold of one call, and in Sections 8.4 and 8.7.

* Old: `(not a set of pairs of question and answer, as in Sections 3.5 and 8)`
* New: `(not a set of pairs of question and answer, as in Sections 3.5, 8.4 and 8.7, nor a set of runs, as in Sections 8.2 and 8.3)`

**Finding 9 (nit; Sections 2 and 5.1; `research/sections/rehearsal-core.md`, `research/sections/one-mind.md`).** In Sections 2 and 5.1, "episode" is used in the sense of the imitation-learning literature, that is, a whole run. Section 3.7 then defines an *episode* as something else: a unit of work, put to the human, inside which the human remembers. Both uses come before that definition, and Section 12 has the first sense again.

* Old (`rehearsal-core.md`): `they note that the guarantee also holds for one uniformly chosen iterate run for a whole episode.`
* New: `they note that the guarantee also holds for one uniformly chosen iterate run for a whole episode, that is, for a whole run in the terms of this note (the episodes of Section 3.7 are another thing).`
* Old (`one-mind.md`): `one policy drawn for a whole episode, where Protocol R has *each-step mixing*, a fresh draw at every step.`
* New: `one policy drawn for a whole episode (a whole run, in the terms of this note), where Protocol R has *each-step mixing*, a fresh draw at every step.`

**Finding 10 (nit, term used before its definition; Section 3.4; `research/sections/rehearsal-core.md`).** "Critical step" is used in the "What it does not say" of R3. "Critical" is defined only in Section 4.2. (Section 0 also uses the term first. There answer 4 explains it two lines later, so I propose nothing for Section 0.)

* Old: `If the tolerance comes from doing each critical step several times, θ is of the order of one over the number of critical steps`
* New: `If the tolerance comes from doing each critical step (a step whose answer alone can change the outcome, Section 4.2) several times, θ is of the order of one over the number of critical steps`

## 2. What was checked, and what was found, in order

**(1) Citations of sections.** The script finds 207 citations of a numbered section or subsection of the note, including ranges and lists such as "Sections 8.1 to 8.3". Every one of them exists. It also lists 10 citations of sections of other files: `proofs/hellinger-runs.md`, Section 4.3; `proofs/shift-abstain.md`, Section 8.8; `proofs/assumptions.md`, Sections 5 and 8; `research/understand/notes.md`, Sections 5 and 6.2; and Zhang 2006, Section 4.4. I opened the four proof-file sections. Section 4.3 of `hellinger-runs.md` is "The per-call mixture in place of the draw per run". Item 8.8 of `shift-abstain.md`, part (D), is the toy system with a guard on tasks that the rehearsal never drew, and its remark (3) says what the note says. Section 8 of `assumptions.md` is the 22 objections. Section 5 has the details of the seven tests. While reading the note I compared each citation with what the sentence says the cited section holds. I opened the target again for the citations that state content: answers 1 to 10 of Section 0; bets 1 to 5 of Section 9; Sections 3.2, 3.5, 3.6, 3.7, 4.3, 5.1, 7.5, 8.2, 8.4, 8.5, 9.1, 9.2 and 9.4; and the questions of Section 13. In every case except two the cited section holds what the sentence says. The two exceptions are Section 7's "as in Sections 3.5 and 8" (finding 8) and "(S2, S3, N3)" in Section 0 (finding 3).

**(2) Labels.** Each of R1 to R7 with R3a, L4, V1, N1 to N8 with N2a to N2d, S1 to S5, Ab1 to Ab6, Pr1 to Pr7, H1, H2, I1, E1 and E2 has exactly one bold statement head at the start of a line. The exception is Pr2, which is stated as three heads, Pr2(a), Pr2(b) and Pr2(c), each once. Every head carries a status, "proved here" or "standard" or both. No statement is marked open, and the open questions are in Section 13 and in sentences marked *Open*. The script extracts the parts of each statement, (a) to (d) and (i) to (iii), and checks the 94 citations of the form LABEL(part). Each names a part that exists. No label-like token (R8, Ab7, N9 and the like) occurs that is not a label. The script also lists forward citations. All of them are to statements later in the note, and I read each one. Those without a section pointer nearby are within a few lines of the statement, or the statement is named with its section in the same paragraph. The conventions on labels hold: Protocol R by name; H1 and H2, never "Theorem A/B" (the only hits are "their Theorem A.2/A.5", which are external); N6 stated in Section 4.5 only and cited in Section 3.2 as "(N6(b), Section 4.5)"; S2 stated with its status just before "What S2 needs"; R6(a) in the required form with i₀ − 1; R6(c) "proved here" without a mark; parts cited by letter. Statuses agree with the proof files for the labels whose proof-file heads I read: R1, R2, R6, N2, N2b, N6, N8, S5, Ab5, Ab6, Pr5 and Pr6.

**(3) Pointers into `proofs/`.** The script resolves 220 pointers of the form "Theorem/Proposition/Lemma/Corollary/Remark/Example N.M", including lists such as "Propositions 4.2, 4.3 and 4.6, Corollary 4.4 and Remark 4.5". It resolves each against the file that the sentence names, the file that "there" refers to, or the default file of the subsection ("Numbers refer to …"). None fails. 27 pointers into other works were set aside and checked by hand as external: Ross, Gordon and Bagnell; Zhang; Juditsky et al.; Gupta et al.; Lee et al.; Perchet; GKKM; Paper 1; Paper 2; Foster, Block and Misra. I read the head of the statement for all 220; the script prints the head and the first line of each. Every head is the statement meant. For about thirty I also read the body, or the part or item cited, and these agree with the note's sentence:

* `rehearsal-core.md`: Remark 4.4(d) (Which K); Theorem 5.1(a) to (d); Proposition 5.2 (0.45/δ for δ′ ≤ 0.63); Propositions 6.2 and 6.3 ((L − 1)/8 and (L − 1)/(40√L)); Example 8.5(d) (399 answers, 0.0007, 0.021); Proposition 12.2 (R3a, every run of exactly L calls).
* `hellinger-runs.md`: Theorem 3.1 (R2, all parts).
* `one-mind.md`: Theorem 5.5(b) and Corollary 5.6 (R6(b)); Theorem 3.8(c) (R6(c), 28 and 40, 56 and 80); Corollary 4.4(c).
* `lower-bounds.md`: Corollary 2.2 (N2, both bounds, δ ≤ 1/6); Theorems 3.1, 6.1 and 6.3; Proposition 4.4(c).
* `assumptions.md`: Theorem 6.1; Theorem 3.2(a) to (c); Proposition 7.5(c); Remark 3.2a (1024 inputs, b = 11, and the thresholds at K = 100 and 1000 agree with "for as long as n·b is below K"); Examples 2.3 (0.44), 3.3 ((L − 1)/(2^ℓ + 1)), 3.3a (1/18) and 3.2b (about 0.4·√L); Section 8.
* `shift-abstain.md`: Theorem 7.6, items 3, 3a, 4 (e² ≈ 7.39 ≤ 7.4), 5 and 6; Theorem 7.11, items 3, 3a, 4 (2e² ≈ 14.78 ≤ 14.8) and 5; Remarks 7.10(a) to (c) and 7.13(v); Example 7.9(c); Example 5.7(b).
* `property-online.md`: Theorems 3.3 and 6.2; Corollary 7.7 (1.39·κ², with η, β for λ, κ); Remarks 6.4, item 5.
* `ultranatural/note.md`: Theorems 3 and 9 and Proposition 8(5) exist. It is on `main`, as are both papers named in the References.

**(4) Conventions of `apply-notes.md`, Section 3.**

* Letters:
  * V1(a) has r, r̂ and s_P, and no ρ̂.
  * L4 writes H²_j and defines H²(p, q) in the statement; h_j occurs only as the history.
  * γ is the separation in I1, Section 9.2, answer 10 and question 2; δ does not occur as a scale.
  * In Sections 8.4 and 8.5 the rate is λ and the tilt κ; η and β occur only in "where λ is written η" and "where λ and κ are η and β".
  * K_ν is in Section 8.3, and K(ν) does not occur.
  * X₀ is used in R7 and N1, and no Q is used for a region in Sections 3.3 or 4.1.
  * Qu is used in N7 and Ab4.
  * p_s and p_a are used in Ab4, and no σ occurs in Section 7.4.
  * G is used in Ab2(d); Γ occurs only in S3, as a set of tasks.
  * K(Q) is explained at its first use in Section 4.1, as K(X₀), and again in the first paragraph of Section 7 together with sep(x; A).
  * Letters with several meanings in different subsections are allowed by the convention, and they never meet in one subsection. I recorded them: γ is also the probability of a question in X₀ (N1), a failure probability (Section 3.4), a constant in Ab5 and a target in Section 8.4; r is also a number of runs (Sections 3.2, 3.6, 4.6) and r(ν) in Section 8.3; κ is also used in the proof of L4 and in the idea of N2b.
* Terms: "the run that counts", "ladder", "needle" and "kernel" do not occur. Rule NH and Protocol AB explain their letters. "Audit" is explained at its first use in Section 4 but not in Section 11 (finding 4). "Memoriser", "patch", "without patches", "isolated", "driver", "trap", "rock" and "whitelist" are defined at their first use in every section that uses them, with three exceptions. Section 13 defines none of them (finding 6). Section 12 uses "rocks" with the pointer "of Section 7.4", and Section 10 uses "isolated" with "(I1, Section 9.2)"; I propose nothing for these two.
* "What it does not say." occurs 46 times, and there is no other form such as "Not said" or "What S1 does not say". "*Idea.*" occurs 16 times and "*Proof.*" 18 times, and no sketch of a proof carries another label.
* Every mention of K for a person says "of the order of 10⁹ bits". The hedge and Landauer's figure are in Section 9.1 only. "(not read in the source)" occurs once, at Landauer, and "not independently checked" does not occur.
* Paper 1 and Paper 2 carry "(see References)" at their first use in Sections 1, 3, 4, 5, 9 and 10, but not in Section 12 (finding 5).
* The attributions to the researcher's notes are worded as the convention asks: the tests and Observation B are the digest's; the random-stopping argument behind R7 and the claim of Pr2(a) are his; the steeper prior is his.
* Where a bound in K is a main result, the text says that it is empty for a person. I checked this at R1, R2, R3, V1(c), N2c, N2d, the R4 to R6 block, Section 6, H1 and H2, Ab1, Ab2, Ab3, Ab5, Ab6, Pr1, Pr4, S5, I1, E1, E2 and "What holds".

**(5) The same quantity has the same value everywhere.** The script lists every occurrence of the constants of R1, R2, R3, R4, R6(b), R6(c), N2, N2b, N6, N8, S5, Ab1, Ab5, Ab6, Pr5, Pr6, N7 and I1, and I compared each list. They agree across sections, and they agree with the proof-file statements that I read for R1, R2, R6(b), R6(c), N2, N2b, N6, N8, S5, Ab5, Ab6, Pr5 and Pr6. Where a summary uses a looser constant, it is implied by the statement:

* Ab6 needs ε ≥ 14.8·γ_Π = 29.6·L·(b ln 2 + ln(1/δ))/n; Section 0 asks for ε ≥ 30·L·(…)/n.
* "What survives" in Section 9.5 gives K·L/(16δ·log₂(L/δ)) for N2b, and K·g/(16δ·log₂(g/δ)) for N8, at δ ≤ 1/20.
* Section 13 gives "about 180" and "about 5.7·10³" for N6. Section 4.5 gives 177 and about 5700.

The script recomputes 36 numbers that the text derives from others. Among them:

* the budget table of Section 9.1 (1443, 0.72, 144 and 2.9·10⁷ bits; 6.9·10¹⁰ answers; 3.5·10⁷ years; 0.29 bits for twenty batches);
* 6.9·10⁵ answers and 350 working years (Section 3.1);
* 9 and 13 bits (Section 3.3);
* 0.01·L from 300 rounds (Section 3.5);
* the factors 7, 177, 5700, 7·10⁸ and 7·10⁶ (Sections 4.3 to 4.6);
* the additive-work numbers 0.6·K, 2^83, about 35·K and close to 69·K;
* 1.4·10⁹ runs (Section 8.3);
* 2.4·10³ and 7.0·10⁴ (test 5), and 2200 answers (Section 10);
* every bound in the table of Section 11 (7.9, 39.3, 165.0; 11.8, 73.7, 325; 6, 30, 126), 0.82% and 0.003;
* L ≥ 6 and H² = 0.29 (Section 5.2);
* δ ≤ 1/10 (answer 4).

All agree to the precision printed. The script prints 165.1 where the table has 165.0, because K = 3.78 is itself rounded. The order of K for a person is written the same way everywhere (see 4). The one value that is wrong is the factor in finding 1.

**(6) Terms and symbols used before they are defined.** The script compares the first use of 42 defined terms with their defining occurrence, an italic definition or ":=". It flags 9, and I read each:

* "committee", "rock" and "plausible" first occur in a heading just above the definition;
* "abstain" first occurs in Section 4 with "(Section 7 calls this abstaining)";
* "Rule NH" is used in Pr5 with "which is stated below";
* "table" was a false match, on "countable";
* "episode" (finding 9) and "critical" (finding 10) are real.

By reading I found one more: ε in Section 0, answer 7 (finding 2). Section 0 is a summary and defines what it uses, except for that ε. Symbols in Sections 1 to 13 are defined before use or in the sentence that uses them: β(A), M^(t), Q_A, H², TV, KL, kl, Λ(B), sep, K_D, K_ν, A_νν′, D(g, g′), L_e, m_e, Sil, Abs and Qu.

**(7) Statements that contradict each other.** I found none. I compared the statements of Section 0 with the statements that they summarise, answer by answer. I compared the "What it does not say" paragraphs with the statements of other sections that they mention. I compared the parallel accounts of Ab5 and Ab6 in Sections 0, 7.4, 9.5, 10 and 12, of S5 in Sections 3.6 and 6.2, and of R7 in Sections 0, 3.3 and 10. I compared Section 13 with the statements whose open parts it lists. Three places looked like contradictions and are not:

* Section 7.4 ("rows 3 to 5 refuse every unasked input simpler than about K") and Ab3(c) ("simpler than about 2K"): the first is a weaker claim, implied by the second.
* Section 12 calls Ab5 the algorithm "for a finite set of functions", and Ab5 is stated "for a countable class": the set V of members of weight at least 2^(−b) is finite.
* Section 0 says a prior that holds the human "within a few thousand bits" is affordable, while the table of Section 9.1 pays for 1443 bits with one working life: the table's other rows, with many people, pay for more.

## 3. What was not checked

* The mathematics. I did not check any proof, nor any number that the note takes from a proof file and does not derive itself. The constants of N2a, N2c, N3, N5, R4, R5, Pr2, Pr4 and Pr7 I compared within the note only, not with their proof files.
* For about 190 of the 220 pointers into `proofs/` I read the title and first line of the statement, not its body.
* Section citations whose target I did not reopen were judged on my one reading of the note.
* The References: bibliographic data, and whether each work says what the note attributes to it. External theorem numbers (Ross et al., Zhang, GKKM and others) were not looked up. Nothing was searched on the web.
* The content of `research/understand/notes.md` behind the attributions to the researcher's notes, and the content of Paper 1, Paper 2 and `ultranatural/note.md` beyond the existence of the cited numbers in `ultranatural/note.md`.
* The scripts and outputs in `code/`, `results/` and `proofs/code/` cited in Section 11 and elsewhere. I did not run them.
* The checks of the script are pattern matches. A citation written in a form that the patterns do not match, for instance one split across a line break, would not be listed. I read the note once in full to make up for this, but a single reading can miss things.
