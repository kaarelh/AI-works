# Second reader of the referee round, part shift-abstain

Scope: what the editor of part shift-abstain changed in the referee round in `research/sections/shift-abstain.md` (Sections 6 and 7 of the note, without the block of part lower-bounds in Section 6.1) and in `proofs/shift-abstain.md`. Base of the comparison: `git diff ca30e760` of both files. Proposition Ab5 and Theorem Ab6 at the end of Section 7.4 have their own referees; I read them only for consistency with the rest of Sections 6 and 7.

Read first: `research/orchestration/apply-notes.md`; the subsection "Referee round" (Section 12.8) of the section "Checking" of `proofs/shift-abstain.md`; the part "shift-abstain" of `research/orchestration/unchecked-referee-round.md`. That part has no list of its own ("The editor of this part had not finished when this file was written; see the subsection 'Referee round'"), so the unchecked list is the column "who has seen it" of the first table of Section 12.8, and every row of its second table.

What I ran:
* the note, assembled in a scratch copy (`python3 research/orchestration/assemble.py` in a copy of `research/sections` and `research/orchestration`; 49 471 tokens); every pointer below was checked in that copy;
* the editor's script `proofs/code/shift-abstain_referee_round.py` in a scratch directory: 16 seconds, output identical, byte for byte, to the saved `.out`;
* my own script `verification/code/shift-abstain_referee_round_check.py`, output `verification/code/shift-abstain_referee_round_check.out` (2 seconds; 29 checks, all pass). I wrote it without reading the code of the editor's script.

## 1. Verdicts

Grades: CORRECT (true and proved as printed), MINOR (true, but a wording leaves a reader with a wrong or vacuous reading; a replacement is in Section 2), GAP, WRONG. I found nothing that is a GAP or WRONG.

### Section 6, first paragraph and 6.1

| id | passage | verdict | note |
|---|---|---|---|
| V1 | Section 6, first paragraph: "the *task*", "or from no law at all", "(K of the order of 10⁹ bits, Section 9.1)" | CORRECT | Term defined at first use; order of K as the decisions file requires; Section 9.1 has the hedge and the source. |
| V2 | S4 header "(proved here, from R1, S1, S2, N1 and N3)", "Protocol R (Section 2)" | CORRECT | S2 is now a stated proposition in the lower-bounds block of 6.1 (checked in the assembled note). |
| V3 | S4(i), X₀ for X₁; "it may decompose a task, recurse, or write the input of one call from the answers to others" | CORRECT | Theorem 2.5(i) of the proof file says the same (decomposition, recursion, calls written by earlier calls). X₀ is the letter of R7/N1; X₁, …, X_N are now the sets of N3 in the same subsection, so the change avoids a clash. |
| V4 | S4(ii), new: factor N for N laws (S2, N3); 2^ℓ up to a polynomial factor; 2^(2ℓ+1); "with other weights 2^ℓ times a polynomial in ℓ"; lower bound 2^ℓ/(c·ℓ²) disjoint laws, questions grow by that factor | MINOR | Every number re-derived: 1/π_p ≤ 2^(2ℓ+1) for π_p = 2^(−2|p|−1) (LB Prop. 4.4(b)); the weights 4/((ℓ+1)(ℓ+2)(ℓ+3)) of the length add up to 1 (partial sums 1 − 2/((M+2)(M+3)), exact, part D) and give 2^ℓ(ℓ+1)(ℓ+2)(ℓ+3)/4 (LB Remark 4.4a, which is in the lower-bounds block as "What S2 needs"); with ℓ = k + 2 log k + c, 2^k ≥ 2^ℓ/(2^c·ℓ²) (part D); N3 gives 2a·2^k questions against 2a for one law. The one weakness: "the price is 2^ℓ up to a factor polynomial in ℓ" joins a factor on a bound (from above) and a number of questions (from below), which the lower-bounds block, three paragraphs later, says are different quantities. Finding F3. |
| V5 | S4(iii), new wording | CORRECT | Matches Theorem 2.5(iii) and Proposition 2.1(e). |
| V6 | S4, *Proof.* | CORRECT (nit) | True; the pointer "(Theorem 2.5)" is to S4 itself in the proof file, whose proof has the citations. Finding F7. |
| V7 | S4, "What it does not say": "fewer than about L/n times in expectation" | CORRECT | Expected number of questions in X₀ over n rounds is n·E[count]/L (Lemma 1.2), below 1 iff E[count] < L/n; agrees with "frequency below 1/n per call" of the proof file (part C). |
| V8 | S1(a): "If D₀′ ≤ B·D₀ fails on a set of tasks, add the D₀′-mass of that set times the largest value of φ." | CORRECT | Proposition 2.1(b); checked on 20 000 random finite laws (part B). |
| V9 | S1(b): the new sentence on the factor of order L; the display with P(·|x), M^(T)(·|x), d′(dx), β(M^(T)) "(Section 1)" | CORRECT | The sentence is the reader's F20 item 12 and agrees with Section 2.2 and Proposition 2.3; β is defined in Section 1 of the note. |
| V10 | S1 example: 0.4975, 0.0463, "for a human of weight 1/L by a factor of about L/(2 ln L)", factor 2L − 1 not below L/2 | CORRECT | Recomputed from the closed forms of Example 2.2 with the exact B (= 1.00500, not the cruder 1/(1 − L/n)): 0.4975 and 0.04628; ratio 10.75 against L/(2 ln L) = 10.86; for L = 1000, n = 10⁶: 0.4997, 0.006911, ratio 72.31 against 72.38. L/(2 − 1/L) > L/2 (part A). |
| V11 | S3, reworded: bound L·K ln 2/(p·n); lower bound n ≥ (L/(4δ) − L)/p; "(a run fails as in Section 4)"; "What it does not say" | MINOR | All numbers agree with Proposition 2.4(a), (c), (d); Section 4 of the note defines "fails". But the lower bound is stated after "Let Γ be a set of tasks with D₀(Γ) = p", so "the tasks of Γ" reads as the given Γ; in Proposition 2.4(c) the scaffold, D₀ and Γ are constructed. Finding F4. (The defect was there before; the round reworded the sentence.) |

### Section 6.2

| id | passage | verdict | note |
|---|---|---|---|
| V12 | "In an open system (Section 1)" | CORRECT | Section 1 defines open and closed systems. |
| V13 | S5: KL(P(·|x_t) ‖ M^(t)(·|x_t)), "the sum running over all steps, asked or not"; "within the factor 2 ln 2"; "Proof: Theorem 3.1 and Example 3.2" | CORRECT | Theorem 3.1(a), (b); Example 3.2(ii) gives K(1 − q)/(2q) against (1 − q)·K ln 2/q, ratio exactly 2 ln 2 (part E). |
| V14 | S5, "What it does not say": the human never leaves; "it says nothing before the run has more than about K ln 2/q steps" | CORRECT | Among t steps at most (1 − q)·t unasked steps in expectation; the bound is below that exactly when t > K ln 2/q (part E). The bound in K is stated as empty for a person. |
| V15 | N7 setting: Qu "a bound on the number of its questions on every run" | CORRECT | Qu is the Q of Theorem 3.3(a); Section 0.3, item 7 of the proof file records the change of letter. |
| V16 | N7(a), (b) as reworded; "every known b ≥ K"; definition of enumeration | CORRECT | Theorem 3.3(a), (c); Corollary 3.6(b)(ii). |
| V17 | N7, new *Idea.* | CORRECT | Steps 1, 2 and 4 of the proof of Theorem 3.3. "Wrong at least ⌊u²/4⌋ times" is a lower bound and only that: the exact minimum over all deterministic learners (brute force, N ≤ 7) is in general larger, because later thresholds also err in earlier gaps; the block count gives the product ≥ 3N/16 for every N ≤ 120 and Qu + 1 ≤ N/2 (smallest value 0.222·N), and (c) gives < N/2 (part F). (b): at most 2^b hypotheses of weight ≥ 2^(−b), each question refutes one other than the human. No finding required this Idea; see Section 3. |
| V18 | After N7: "So the asking can stop, but in the worst case only after a number of questions that is exponential in K. For a person that is no bound, and only in this sense can the asking not stop." | CORRECT | Corollary 3.6(c); 2^K·min{1/2, 3/(16j)} − 1 follows from (a) for all K ≤ 11 and the j tried (part G). |
| V19 | "What it does not say": learner restricted to the input shown; "a learner that chooses its questions freely finds a threshold with K questions, by halving" | CORRECT | Binary search over the N = 2^K thresholds with questions at inputs 1, …, N − 1 uses exactly K questions for every threshold (part G). Proof file: Corollary 3.6, "What (a) does not cover". |

### Section 7, first paragraph, 7.1 to 7.3

| id | passage | verdict | note |
|---|---|---|---|
| V20 | Section 7, first paragraph: abstain, sound, A, c, K(Q), test, sep(x; A), "Numbers cited without a file …" | MINOR | K(Q) and sep(x; A) as the decisions file requires; "test" is marked as different from Sections 3.5 and 8 (both use sets of question–answer pairs; checked). The definition of "sound for a set of functions" omits "that fit the data": read literally, a rule sound for all programs of total functions may answer nowhere, not even at an asked input (two programs differ there), while row 1 of the table of 7.4 says it refuses only unasked inputs. Definition 7.4 of the proof file has "every member of 𝒮 that is consistent with D". Part M of my script shows the difference on a three-input domain. Finding F1. |
| V21 | Ab1, "What it does not say": counts over asked rounds; the rule must answer the rehearsal runs; "bounds in K … empty, like that of R1" | CORRECT | Theorem 4.4, "The rule must drive the rehearsal"; the place that must say that a bound in K is empty for a person (Ab1) says it. |
| V22 | 7.2: "the rule Min_𝒞 … remaining probability"; ordering with ties; α ∈ (0, 1]; the top set "at least α times the sum of its own weight and the weights of the hypotheses ranked before it; it has at most 1/α members"; the ratio set contains it | CORRECT | 𝒞^cum_α of Proposition 5.2. Size ≤ 1/α and inclusion in the ratio set checked on 20 000 random posteriors with ties; the reader's wording "at least as heavy, itself included" gives another set in 1 645 of them, so the editor was right to reword it (part H). |
| V23 | Ab2(d): "Let δ ∈ (0, 1)"; L·(K ln 2 + ln(1/(α·δ)))/(α·n); G; "S … is assumed finite"; "The term ln S cannot be dropped: without it the bound is false in an example (Example 5.7(b))" | CORRECT | Theorem 5.6(a), (b) with N_𝒞 = 1/α for the top set, δ for η, G for Γ; Example 5.7(b), last paragraph, does it for the cumulative (top) set. |
| V24 | Ab2, *Idea.* for (a) and the definition of *patches* in (c) | MINOR | (a) is the coupling of Theorem 5.1. For (c), "take a plausible hypothesis": Theorem 5.3(a) gives the radius log(1/α) − c only for a hypothesis of largest posterior weight; for any other member of the set the radius shrinks by its gap. Finding F5. |
| V25 | Ab2, "What it does not say": "the bound of (d) is small only when n is of the order of L·K·2^K, for samplers of L²·K·4^K" | CORRECT | With α = 2^(−K) the third term is 1.49 to 1.69 times L·K·2^K/n for K = 10 to 30; with α = δ·2^(−K) the sampler term reaches 1 only at n ≥ 670·L²·K·4^K for δ = 0.05, with ln S left out (part I); the editor's script prints 1.536 for K = 20. As a necessary condition ("only when") the sentence is right. The sentence before it, "Then by (c) the rule refuses …", is unchanged from before the round; see Section 3. |
| V26 | Ab3 attribution "first stated as Observation B in this project's digest …, Section 6.2" | CORRECT | The words proposed by `verification/referee-references.md`, item 7 of its Section 3; Observation B is in Section 6.2 ("Four observations") of `research/understand/notes.md`. |
| V27 | Ab3: "asks the human at x …, or abstains there when nobody answers" | CORRECT | Definition 6.0, the two variants. |
| V28 | Ab3, *Proof.* (a), new | CORRECT | Proposition 6.1(1); 2^s − 1 strings shorter than s (part J). |
| V29 | Ab3, *Proof.* (b), new | CORRECT | Proposition 6.1(2): g has at most K bits because f fits the data; {g ≠ f} needs total functions; sep(x; A) ≤ 2K + c < s contradicts the rule answering. The contradiction is left to the reader; acceptable. |
| V30 | Ab3, new "What it does not say." | CORRECT (nit) | 2^s − 1 > 4^K for s > 2K + c, c ≥ 0 (part J); sep not computable (Section 6, "Reading"). "the count of (a)" is the bound of (a). Finding F8. |

### Section 7.4 up to Ab5

| id | passage | verdict | note |
|---|---|---|---|
| V31 | N4 attribution | CORRECT | The replacement of `verification/referee-references.md`, finding A1. I opened Balsubramani (arXiv:1512.08133v1, Section 2.1.2): the singletons need 2ⁿ − 1 examples in the KWIK model of [LLWS11], "for the formal details, the reader is referred to Example 1 of [SZB10]". His class has no zero function; N4 uses the zero function as the human; "standard" covers both (Corollary 7.2(1), (2)). |
| V32 | N4, new "What it does not say." | CORRECT | |
| V33 | Ab4: header "upper bound (a rule that achieves it) / lower bound (for every rule)"; row 1 without "audits"; "(no bound)"-style wording of the cells; Qu; "where Abs counts the abstentions that nobody answers" | CORRECT | Theorem 7.3 (U1), (L1) to (L4); Qu ≤ 2^(K−1) − 1 is Q + 1 ≤ N/2. |
| V34 | Ab4, row 4 and the paragraph after the table: p_s, p_a, (1 − p_a)·L/(2·p_s) cells, n ≥ (1 − p_a)²·L/(4·p_s) − L; "silent failure"; "n is counted under the zero function"; "a factor of order p_a/p_s (Example 4.5a)" | CORRECT (nit) | Theorem 4.5: on a grid of L, σ, a with an integer number of cells the second claim follows from the first (part K); Example 4.5a: N₁/2 = 27.5, 275.5, 2758 against a/(8σ) − 1/2 = 24.5, 249.3, 2499.2 (part K). "Declined" is defined in Section 4 of the note. In Theorem 4.5 n is an expected number; finding F6. |
| V35 | "Rocks and whitelists": the researcher's two phrases | CORRECT | "it just turns you into a rock" and "an effective whitelist generated by looking at what stuff your body makes itself by default" are quoted in `research/understand/notes.md` (summary item 10, item F20, Section 6.1, item 3); the note says that it quotes the digest and that the exact sense is ours. |
| V36 | "Rocks and whitelists": the two definitions | MINOR | "every unasked input below some complexity" holds for every rule (take the complexity small), so it defines nothing; "a short test" is undefined, while Ab5 later calls a rule with width 2b + c a whitelist. Definition 7.4 has "rock below complexity r" and "whitelist of width s", and Ab5 uses "a rock below complexity b − K_D − c". Finding F2. |
| V37 | The new sentence on the best explanation and "within r bits"; "sound for all hypotheses within r bits … refuses every x with sep(x; A) ≤ r − c (Proposition 7.5)" | CORRECT | Proposition 7.5(0), with weights 2^(−|p|). |
| V38 | Table: heads "refuses every x with / refuses only x with"; row 1 "any rule that is sound for all programs of total functions / x not asked / (no bound)"; "not known"; "no x" | CORRECT | The classification after Proposition 7.5; row 1 is true with the definition of soundness of the proof file (see F1). |
| V39 | Rows of the table used in "Rocks" and "Whitelists": L·K/(n·r) and L·K ln 2·2^r/n | CORRECT | Ab1(b) with η = 2^(−r) (part L). Unchanged in this round. |
| V40 | "Between the rock and the bet": "or, like Thr_η on the system it rehearsed, per run of that system"; "more can be had … on every batch" | CORRECT | Theorem 4.4; the Ab5 block that follows. |

### Ab5 and Ab6, for consistency only

| id | passage | verdict | note |
|---|---|---|---|
| V41 | Letters and terms of Ab5 and Ab6 against the rest of Section 7 | CORRECT | g for a member of V (c is the constant of the reference machine, as the first paragraph of Section 7 says); P is the law of the questions "in this block"; "batch", "position", ρ for the scaffold's coins as in Section 1; order of K "of the order of 10⁹ bits" in Ab5(v) and Ab6(iv). |
| V42 | Statements of Ab5 and Ab6 that cite the rest of these sections | CORRECT | "Enumeration asks up to 2^b − 1 questions (N7(b))"; "the bound of Ab2(d) is small only after a rehearsal of the order of L·K·2^K rounds" agrees with V25; "a rock below complexity b − K_D − c (row 2 of the table)" agrees with the table; "a round whose run is shorter yields no question" agrees with Protocol R (Section 1.3 of the proof file); the constants 7.4 ≥ e² and 14.8 ≥ 2e² of Theorems 7.6(4) and 7.11(4). I did not check the statements of Ab5 and Ab6 themselves. |

### The unchecked list (Section 12.8, first table, "who has seen it")

| id | row | verdict | note |
|---|---|---|---|
| U1 | Header; Section 0.1, the rows on Section 7.4 | CORRECT | The row of Theorem 7.6 agrees with items 3, 3a and 4 (γ, the probabilities 1 − δ/2 and 1 − δ, e²·γ). It leaves out "given the questions on 𝓔" of item 4, which the note's Ab5(b) has ("on the event of the first claim"); acceptable in a table. |
| U2 | Section 0.3, item 7 (letters) | CORRECT (nit) | Every listed correspondence is right (Qu, p_s, p_a, G and δ for Γ and η, b for k, r for a, j for s, X₀ for X₁, g for c). Two older ones are missing: the note's x₁ for the input a of Example 2.2 and its p for the β of Proposition 2.4. Finding F9. |
| U3 | Theorem 2.5, "The two prices of (ii) in the letter ℓ" | CORRECT | Re-derived (V4); the telescoping sum: 1/((ℓ+1)(ℓ+2)(ℓ+3)) = ½·[1/((ℓ+1)(ℓ+2)) − 1/((ℓ+2)(ℓ+3))], so Σ 4/(…) = 2·(1/2) = 1. Also the claim that one known law needs 2η questions and that asking one input with probability 2η gives 1/2 + η: right. |
| U4 | Corollary 3.6, "What (a) does not cover" | CORRECT | V19. |
| U5 | Sections 8.6, 8.7 | CORRECT | The editor's script reproduces its saved output exactly (16 s). Its parts (1) to (7) concern Theorem 7.6 (Ab5); I compared the output, not the claims about Ab5, which have their own referees. |
| U6 | Section 11 (Hoeffding; Goldwasser et al.) | not checked | Concerns Ab5 only. |
| U7 | Second table, each decision | CORRECT | For every row I found the stated text in the source (reader F11(a), F14(b), F17, F18, F19, F20 items 12, 14, 15, F22, Part G, F33 item 2; mathematics F4, F16, F30 to F35, F37 as listed; consistency F4, F10, F16, F18, F19; references A1, A2, A9). The decision on F20 item 15 (another wording) is justified: V22. |

### Conventions of the decisions file in these sections

| id | convention | verdict |
|---|---|---|
| C1 | Labels: Protocol R named; S4 cites S1(a), S2, N3 by letter; Ab2(a), Ab1(b), Ab5(a) by letter; "What it does not say." after every main statement (S4, S1, S3, S5, N7, Ab1, Ab2, Ab3, N4, Ab4, Ab5, Ab6); "*Idea.*" and "*Proof.*" | CORRECT. No "Not said", no "What S1 does not say" left. |
| C2 | Letters: Qu, p_s, p_a, G, X₀; Γ is the set of tasks of S3 and not used elsewhere here | CORRECT |
| C3 | Terms: task, abstain, aborted, silent error, sound, K(Q), test, sep, top set, ratio set, patch, rock, whitelist, silent failure, batch defined at first use in the section; no "audit", "needle class", "kernel", "the run that counts", "ladder" | CORRECT, with F1 and F2 on two of the definitions. |
| C4 | Order of K for a person: "of the order of 10⁹ bits" (Section 6, Ab5(v), Ab6(iv)) | CORRECT |
| C5 | Bounds in K empty for a person: Ab1 (required) says so; also Section 6, S5, Ab2, Ab3, Ab5, Ab6 | CORRECT |

### Pointers (checked in the assembled note and the proof files)

All of the following exist and say what the citing sentence says: Sections 1, 2, 3, 3.5, 4, 7.5, 8, 9.1 of the note; R1, R6(b), N1, N2, N3, S2, S1(a); in `proofs/shift-abstain.md` Theorem 2.5, Proposition 2.3, Example 2.2, Proposition 2.4, Theorem 3.1, Example 3.2, Theorem 3.3, Corollary 3.6, Theorems 5.1, 5.3, 5.6, Proposition 5.2, Example 5.7(b), Propositions 4.7, 4.8, 7.1, 7.5, Theorem 7.3, Example 4.5a, Theorem 7.6 items 3a, 4, 5, 6, Remark 7.8, Example 7.9(c), Remark 7.10(a), (b), Theorem 7.11, Section 8.8; `proofs/one-mind.md`, Theorem 5.5(b). The pointers that other parts hold into these sections (listed in item 4 of the editor's notes for the lead) still point to what they name.

## 2. Findings

**F1 (MINOR). The definition of "sound for a set of functions" lacks "that fit the data".** First paragraph of Section 7.
Old: "A rule is *sound* for a function if every answer that it gives is that function's, and sound for a set of functions if it is sound for each of them."
New: "A rule is *sound* for a function if every answer that it gives is that function's, and sound for a set of functions if it is sound for each member of the set that fits the data."

**F2 (MINOR). The definitions of rock and whitelist have no number.** Section 7.4, paragraph "Rocks and whitelists".
Old: "A frozen rule is a *rock* if it refuses every input that was not asked, or every unasked input below some complexity: it is safe because it does nothing new. It is a *whitelist* if it refuses only inputs that a short test separates from the asked ones, and answers everywhere else."
New: "A frozen rule is a *rock* if it refuses every input that was not asked, and a *rock below complexity r* if it refuses every unasked input of complexity at most r: it is safe because it does nothing new. It is a *whitelist of width s* if it refuses only inputs that a test of at most s bits separates from the asked ones, and answers everywhere else; it is the kind the researcher accepts when s is moderate."

**F3 (MINOR). S4(ii) joins two quantities under "the price".**
Old: "For all laws that programs of at most ℓ bits sample under a fixed time bound, the price is 2^ℓ up to a factor polynomial in ℓ."
New: "For all laws that programs of at most ℓ bits sample under a fixed time bound, the price is 2^ℓ up to a factor polynomial in ℓ: from above as a factor on the bounds, from below as a factor on the number of questions."

**F4 (MINOR). In S3 the set Γ of the lower bound is constructed, not given.**
Old: "if δ ≤ 1/4 and L/(2δ) is an integer, there are a scaffold and a class for which a failure probability of at most δ on the tasks of Γ, for every member (a run fails as in Section 4), needs n ≥ (L/(4δ) − L)/p."
New: "for every p ∈ (0, 1], if δ ≤ 1/4 and L/(2δ) is an integer, there are a scaffold, a law D₀, a set Γ with D₀(Γ) = p and a class for which a failure probability of at most δ on the tasks of Γ, for every member (a run fails as in Section 4), needs n ≥ (L/(4δ) − L)/p."

**F5 (MINOR). The Idea of Ab2(c) needs the heaviest hypothesis.**
Old: "For (c), take a plausible hypothesis and a test Q without asked inputs."
New: "For (c), take a hypothesis of largest posterior weight and a test Q of at most log₂(1/α) − c bits without asked inputs."

**F6 (nit). Ab4, after the table: n is an expected number.**
Old: "n is counted under the zero function."
New: "n is the expected number of questions under the zero function."

**F7 (nit). The proof of S4 points to itself.**
Old: "(ii) and (iii) are the cited statements (Theorem 2.5). ∎"
New: "(ii) and (iii) are the cited statements; Theorem 2.5 gives the forms used. ∎"

**F8 (nit). Ab3, "What it does not say": the count is a bound.**
Old: "With the s of (b) the count of (a) is of the order of 4^K or more, which is no bound for any human of interest."
New: "With the s of (b) the bound 2^s − 1 of (a) exceeds 4^K, which is no bound for any human of interest."

**F9 (nit, proof file). Section 0.3, item 7 omits two older letters.** Add at the end of the first sentence of item 7, after "X₀ for the set X₁ of Theorem 2.5(i)":
Old: "X₀ for the set X₁ of Theorem 2.5(i); and, in Ab5 and Ab6,"
New: "X₀ for the set X₁ of Theorem 2.5(i); x₁ for the input a of Example 2.2; p for the β of Proposition 2.4; and, in Ab5 and Ab6,"

**F10 (for the lead, `references.md`).** N4 now cites Balsubramani (2015) and Sayedi, Zadimoghaddam and Blum (2010) in Section 7.4. Their entries say "*Cited in* 12" and "*Cited in* 7.1, 12".
Old: "*Cited in* 12, as the place where two statements were read." New: "*Cited in* 7.4, 12, as the place where two statements were read."
Old: "*Cited in* 7.1, 12." (entry of Sayedi et al.) New: "*Cited in* 7.1, 7.4, 12."

## 3. Length

The text of Sections 6 and 7 without Ab5 and Ab6 grew mostly by what a finding required: definitions (Section 7, first paragraph; rock, whitelist; patches), the sentences that say a bound is empty for a person, the two prices of S4(ii) (consistency F4), "What it does not say." where it was missing (reader F33, item 2). One passage was required by no finding and could go back to a pointer without loss for the reader:

* The *Idea.* after N7 (four sentences). Reader F33, item 2 asked for the label "Idea." for sketches, not for a new sketch. If the lead wants it shorter, replace "*Idea.* (a) While every answer is 1, … at most 2^b hypotheses have weight 2^(−b) or more. Proof: Theorem 3.3 and Corollary 3.6." by "Proof: Theorem 3.3 and Corollary 3.6." It is correct (V17), and short; I do not ask for the cut.

The three-sentence proof of Ab3(a) replaces a one-line one; it is the argument of Proposition 6.1(1) and makes the proof readable. I would keep it.

## 4. What I did not check

* The statements of Ab5 and Ab6, Theorems 7.6 and 7.11, Remarks 7.8, 7.10, 7.13, Example 7.9, Sections 12.7 and 12.9 of the proof file, and the parts of the editor's script that test them (beyond rerunning it and comparing the output). They have their own referees.
* The block of part lower-bounds in Section 6.1 (N3, S2, "What S2 needs"), except that S4 and S3 cite it correctly.
* Statements of Sections 6 and 7 that the round did not change (Ab1(a), (b), Ab2(a) to (c), the "Comparison" with Cohen, Hutter and Nanda, the paragraphs "Rocks" and "Whitelists", Section 7.5). In passing, one older sentence: in Ab2, "What it does not say", "Then by (c) the rule refuses every unasked input simpler than about K" applies (c), a statement about the ratio set, to the top-set rule of (d); by Theorem 5.3(a) the top set's radius is log₂(w_max/α) − c, which is about K only if the largest posterior weight is not small. A possible wording: "Then by (c) Min over the ratio set refuses every unasked input simpler than about K". The round did not change this sentence.
* The source works themselves, except Balsubramani (2015), Section 2.1.2, which I opened on arXiv for N4. Cesa-Bianchi et al., Ross and Bagnell, Ross, Gordon and Bagnell, Li and Zhang, Cohen, Hutter and Nanda, Zhang and Chaudhuri were not changed in this round and I did not open them.
* N7(a) and Theorem 3.3 by brute force only for N ≤ 7 and deterministic learners without abstention; for larger N only through the block count of the Idea, which is the proof's own lower bound.
