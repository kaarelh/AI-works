# Second reader of the referee round: part property-batch

Reader: a second reader who did not write any of the text examined. Date: 28 November 2026.

**What was examined.** The changes that the editor of `research/sections/property-batch.md` made in the referee round (`git diff ca30e760` of that file and of `proofs/property-batch.md`). I read the new section text in full: the opening of Section 8 and Sections 8.1, 8.2, 8.3, 8.6 and 8.7 of the assembled note (in the file 8.1, 8.2, 8.2a, 8.5, 8.6). I also read:

* the lead's decisions, `research/orchestration/apply-notes.md`;
* the subsection "Referee round" (Section 11.6) of `proofs/property-batch.md`;
* the part "property-batch" of `research/orchestration/unchecked-referee-round.md`;
* the statements and proofs that the changed sentences cite: Sections 2, 3.1 to 3.3 and 3.6, 4.1 to 4.5, 5.2 and 6 of the proof file, and the new parts of Remark 5.5.

**How I checked it.**

* I assembled the note in a scratch directory: `research/sections` and `research/orchestration` copied to a new directory, then `python3 research/orchestration/assemble.py`. I used that copy to check pointers.
* I ran the editor's script `proofs/code/property-batch_referee_round.py` in a scratch copy. It took 19 seconds, and its output is identical (`diff`) to the saved `property-batch_referee_round.out`.
* I wrote my own script, independent of the editor's: `verification/code/property-batch_referee_round_check.py`. Its output is in `verification/code/property-batch_referee_round_check.out`. It has eleven blocks, takes 15 seconds and needs a few MB. Every block agrees with the text.
* I opened one source, arXiv:1902.05876v5 (Bousquet, Kane and Moran), for Theorem 19 and Corollary 20.

**Result in one paragraph.** No changed sentence is false. Every number I could recompute agrees with the text. The three new statements of the proof file are correct: Remark 5.5(c), the remark that the term N·q cannot be removed, and item (6) after Corollary 3.7. So is the editor's second reading of Remark 5.5(a) and (b). I found five MINOR points of wording and two nits. Two of the MINOR points are omissions:
* the place where the note says that Pr4 is empty for a person leaves out the exception that the proof file states;
* Pr2(a) cites the closure of the class of all programs without the machine model under which Remark 4.4 proves it.

I also propose one shortening.

## 1. Verdicts

CORRECT = the sentence is true as printed and agrees with the proof file. MINOR = true, but its wording is loose or leaves out a condition that the proof file has; a replacement is in Section 2. GAP = a printed argument does not prove the statement as printed. WRONG = false. (The two nits of Section 2 have no row here: one is in the editor's script, and one is a matter of wording at three places of 8.6.)

| id | passage (assembled numbering) | verdict | note |
|---|---|---|---|
| V01 | Opening of Section 8: "the objection stands … no imitator keeps them all … less than imitation" | CORRECT | Agrees with Remark 5.5(c), Corollary 2.6 and Propositions 5.2 and 5.4. |
| V02 | 8.1 Pr1, status "standard: it is the definition of total variation"; "(R2(b))" | CORRECT | Statement 2.0. In the assembled note R2(b) is the bound √(2·L·K ln 2/n). |
| V03 | 8.1 "What it does not say" (additive error; the probability may be many times as large) | CORRECT | Follows from |Q_A(E) − Q_P(E)| ≤ ε. |
| V04 | 8.2 definition of a test; π(B) > 0 | CORRECT | As in Theorem 2.3. |
| V05 | 8.2 Pr3, display, Pinsker, and Q(B) ≤ a(B) for a test that never occurred | CORRECT | Theorem 2.3 and Corollary 2.4. Block (1): 2e^(−N·a) = π·δ; on an exact binomial grid the failure probability is at most 0.64·π·δ. |
| V06 | 8.2 definition of "matching"; "Q is matching"; "√(2a(B))"; "Q′(B) ≤ a(B)" | CORRECT | This is 𝓜_N of Corollary 2.6, parts (i) to (iii). Each of Q and Q′ is within √(a/2) of Q̂, so they are within √(2a) of each other; and kl(0‖q′) ≥ q′. |
| V07 | 8.2 "Langford 2005" without a mark | CORRECT (convention) | The lead's rule of Section 3 of the decisions file. Pr3 is proved in full (Theorem 2.3), and `references.md` records that the tutorial is unread. |
| V08 | 8.2 "Nothing is assumed about Q … must not change, learn or remember from one run to the next; … N whole runs" | CORRECT | Remarks 2.7(1) and (2). |
| V09 | 8.2 "Theorem V1(b) of Section 3.5 is Pr3 used to check …" | MINOR | V1(b) as the note prints it (Section 3.5) is the paired form, Theorem 6.1(a), proved by Hoeffding's inequality. Pr3 is what the human's half satisfies, Theorem 6.1(b) and (c). Finding M3. |
| V10 | 8.2 "The researcher's objection, in this form", from "Two properties" to "(Remark 5.5(c))" | CORRECT | A union bound with Pr3's bound for tests that never occurred, on the event of Pr3. Re-derived by hand; block (2) checks the supremum over matching laws, (1 − e^(−a₁)) + (1 − e^(−a₂)) < a₁ + a₂, at the boundary and for the human system. |
| V11 | 8.2 the same paragraph, "If a run of the human system meets a kind of input with probability q, … at least 1 − δ − N·q (Remark 5.5(a)). So on a kind of input much rarer than 1/N a matching imitator may do anything." | CORRECT | Remark 5.5(a) under (IID). Block (3) checks exact cases on my own scaffold of two calls, in which the second input depends on the first answer: 9 of 9 rows hold. |
| V12 | 8.2 the same paragraph, last sentence (Section 8.4, Pr5(ii), "after Pr6") | CORRECT; shortening proposed | Pr5(ii) in the assembled 8.4 reads "at most log₂(1/π(B)) + 2 rounds"; the passage after Pr6 exists and says this. The sentence repeats a constant of another part, which must be kept in step with it. Finding L1. |
| V13 | 8.2 "What it does not say", the coin bullet: "for all but a fraction δ of the functions f … √((Λ(B) + ln(2/δ))/(2u))" | CORRECT | Proposition 5.2(a) with η = δ; F is uniform because P₀ is the fair coin. Block (4): u = 10, 13 tests, an exact fraction of 0.006 against δ = 0.1. |
| V14 | 8.2 coin bullet: "matching with probability at least 1 − δ − N²/(2u)" | CORRECT | Proposition 5.4 gives C(N, 2)/u ≤ N²/(2u). Block (4) simulates two cases (0.998 against 0.86; 0.996 against 0.69); the editor's block (F) is exact for u = 6 and 8. |
| V15 | 8.2 "the same question twice", "for all but a fraction δ of the functions g" | CORRECT | Example 5.3 with Proposition 5.2(a) for the uniform g. |
| V16 | 8.2 "two prices" paragraph | CORRECT | Unchanged content, now in full sentences. |
| V17 | 8.3 first paragraph (why the estimate belongs to the property idea) | MINOR | The content agrees with Lemma 3.2(a) and the paragraph "In words" after Definition 3.4. "The price of such a test is the weight of a hypothesis" uses "price" for a weight; in Section 8.2 the price is ln(1/π). Finding M1. |
| V18 | 8.3 K_ν; "under A2, K = K_P"; r(ν) = √(a(B)/2) for a test of weight w(ν) | CORRECT | Definition 3.1 with κ = ln(2/δ). Block (5) checks the identity numerically. |
| V19 | 8.3 "A hypothesis ν is thus charged …" | CORRECT | The paragraph "In words" after Definition 3.4. |
| V20 | 8.3 Pr4: hypothesis "whatever Q is", display with K_ν | CORRECT | Theorem 3.6, choice 1 (ε = 0); 2r(ν) equals the printed term (block (5)). |
| V21 | 8.3 *Idea*: "the hypothesis ν for which the right side is least" | CORRECT | This is ν* of the proof of Theorem 3.6 (it minimises 3·TV + 2r_N, and the minimum is attained by Lemma 3.5(c)). |
| V22 | 8.3 "For this estimate the factor 3 cannot be lowered … Theorem 19 and Corollary 20 of arXiv version 5" | CORRECT | Example 3.11(a). Read in the source: in arXiv:1902.05876v5, Theorem 19 is the lower bound for two densities with probability at least 1/3, and Corollary 20 says "no proper algorithm … with a guarantee of at most α·opt + ε₀ and success probability δ > 2/3". |
| V23 | 8.3 "Yatracos 1985" | CORRECT | `references.md`: not opened, cited for the estimate and its sets as two read sources describe them. |
| V24 | 8.3 "What it does not say": √2 − 1, 3·(√2 − 1) > 1 | CORRECT | Item (3) after Corollary 3.7. |
| V25 | 8.3 "What it does not say": empty for a person; TV < 1/3; N > 2·K_ν ln 2 | MINOR | The two necessary conditions are right (block (5): no point of a grid of 1395 violates them). But the sentence states emptiness without the exception that item (6) of the proof file states: a hypothesis of far smaller K_ν within total variation 1/3. Finding M2. |
| V26 | Proof file, item (6) after Corollary 3.7 (new; unchecked item 3) | CORRECT | Two lines of arithmetic, re-derived. 2·10⁹·ln 2 = 1.386·10⁹. |
| V27 | 8.6 first line and opening paragraph; definition of "fresh input" | CORRECT | As in Theorem 4.5(c) and Theorem 4.7. |
| V28 | 8.6 definition of property, "violates", the difference from a test | CORRECT | Definition 4.1. "Sections 8.2 to 8.5" is in assembled numbering and is right there. |
| V29 | 8.6 Pr2(a): "closed under redrawing with the constant C_R" | CORRECT | This is (Cl_R) and Definition 4.1, the procedure of redrawing included. |
| V30 | 8.6 Pr2(a): "The class of all programs of a universal prefix machine that simulates every prefix machine after a fixed prefix is closed in this way …" | MINOR | "Universal by adjunction" is rendered correctly. Remark 4.4, under "What is assumed (1)", also needs a machine model: programs name probabilistic machines, and the coding of pairs is fixed with the machine. In another model "the argument above does not cover it". Finding M4. |
| V31 | 8.6 Pr2(a): posterior mean of 1/p_ν ≤ C_R; ln C_R at the inputs seen; 1 − 1/C_R at every input | CORRECT; one wording MINOR | Theorem 4.2 and Corollary 4.3(a) and (c). Block (6): 300 random closed classes with silent hypotheses; the largest ratios to the bounds are 0.98, 0.41 and 0.55. "If the inputs seen are asked again" leaves open whether the mixture updates in between; Corollary 4.3(a) is for the fixed mixture M_{D_n}. Finding M5. (With repeated inputs, "one at each input seen" can be read as one draw per distinct input; the statement stays true in that reading, since every factor is at least 1.) |
| V32 | 8.6 Pr2(a): the researcher's claim 2^(−C(R)), "in this reading" | CORRECT | Digest `research/understand/notes.md`, Q5: the quotation and the digest's own derivation of the floor; proof file, "Where it comes from" after Theorem 4.2. |
| V33 | 8.6 Pr2(a) "What it does not say" (0.71, 0.18, 0.11; the bound does not improve) | CORRECT | Remark 4.14(i); Corollary 4.6. |
| V34 | 8.6 Pr2(b): the opening sentence, the class, the formula, 0.51, "distinct or not" | CORRECT | Theorem 4.5(a) to (d). Block (7) enumerates every memoriser for u = 5, 6, 7 and K = 2, 5, 9, 14 in exact rationals: it equals the formula; repeated inputs leave the value unchanged; the formula exceeds 0.51 at the largest admissible n for u ≤ 399 and K ≤ 197 (least value 0.603). |
| V35 | 8.6 Pr2(b): the twin "in the ratio C_R − 1 to 1"; the factor 1 − 1/C_R | CORRECT | Corollary 4.6 with C = C_R − 1. Exact in block (7) for C_R = 5. |
| V36 | 8.6 "What holds": A1, A2, the rate, L·K ln 2/n, empty for a person | CORRECT | Theorem 4.7(d) and Proposition 4.9. |
| V37 | 8.6 Pr2(c): ℓ for c, the 6-bit decider, C_R free of ℓ and d, the range of n, the quantified conclusion | CORRECT | Theorem 4.11(B1) to (B3) and "What (B) shows". C₀ = max{17, 2^(K_U(R)+c_U)} depends neither on c nor on d. Block (8): the bound of (B3) exceeds 0.531 on d = 3 to 12 and ℓ = 5 to 399. The editor's own finding (i) is right: 1 − 1/C_R is a bound in C_R. |
| V38 | 8.6 Pr2(c), *Open* | CORRECT | 4.13, item 4. |
| V39 | 8.7 definitions of a procedure and of the frequency of a test | CORRECT | Theorem 6.2, its preamble and (b). |
| V40 | 8.7 Pr7(a): "with probability at least 1 − δ over F"; "puts some input to P₀ twice" | CORRECT | Theorem 6.2(a) to (c). Block (9): exact over all F for u = 12, a non-uniform μ and P₀(1|x) = 2/3; mass 0.002 outside the band against δ = 0.1. |
| V41 | 8.7 Pr7(b): s even, independent halves, m²/(2s) | CORRECT | Theorem 6.6(a), (b), since C(m, 2)/s ≤ m²/(2s). Block (10): exact total variation for one input with (s, m) ∈ {(4, 2), (4, 3), (6, 3), (8, 3), (8, 4)} and for questions x₁, x₁, x₂, x₂; all within C(m, 2)/s, with equality at (4, 2). Adaptive procedures were not tested. |
| V42 | 8.7 summarising sentence, "for every human who may vary" | CORRECT | The Reading after Theorem 6.6, with the quantifier of finding N8. |
| V43 | 8.7 "What it does not say": the collision statistic, its mean, ĉ, the certificate, "valid without A2", R3 | CORRECT | Proposition 6.4(a) to (c) and the sentence after it. Block (11): simulated coverage 400 of 400 at δ = 0.1, for a perfect and for an imperfect imitator on a scaffold of two calls. |
| V44 | 8.7 rate "√q·m^(−1/4)" and "against ln(1/δ)/m … in V1(a)" | CORRECT | With ĉ = 0 the bound is 0.875·√q·m^(−1/4) at δ = 0.05 (block (11)). V1(a) in Section 3.5 certifies β(A)/L ≤ ln(1/δ)/m. |
| V45 | Proof file, Remark 5.5(c) and its proof (unchecked item 1) | CORRECT | Re-derived by hand: a union bound, then (b) for each test, then 1 − e^(−a) < a; on (G), Q ∈ 𝓜_N by Corollary 2.6(i). Block (2). |
| V46 | Proof file, "The term N·q cannot be removed" (unchecked item 2) | CORRECT | Re-derived: Q′({e₁}) = 0 forces k = 0, so Pr[Q′ ∉ 𝓜_N] ≥ 1 − (1 − q)^N. I recomputed 0.9315 in closed form for N = 8, δ = q = 1/20, Q(o₁ | not E) = 13/20. |
| V47 | Proof file, the "Second reading" of Remark 5.5(a) and (b) (unchecked item 4) | CORRECT | I went through the six steps myself. Step (4) and the sharper bound 1 − δ − (1 − (1 − q)^N) are right, and so is the example through Lemma 1.1. |
| V48 | The editor's script, blocks (A) to (H) (unchecked item 4) | CORRECT | Read in full. Membership in 𝓜_N is decided exactly, through exp(N·kl) ≤ 2/(π·δ). Its output reproduces identically. One nit on its stated run time (N2). |
| V49 | The unchecked items 5(1) to 5(5) (new wordings) | CORRECT apart from M1 to M5 | Each wording was compared with its statement: rows V06, V10 to V14, V17 to V19, V27 to V38 and V43 to V44. |
| V50 | Unchecked item 6 (the quotation of Pr5(ii)) | CORRECT | Compared with the assembled 8.4 as it stands today (Pr5(ii) and the paragraph "The researcher's objection" there). |
| V51 | Conventions (labels, letters, terms, "What it does not say.", the order of K, "empty for a person") | CORRECT | See Section 3. |
| V52 | Pointers in these sections | CORRECT | See Section 3. |

## 2. Findings

Each finding gives the exact old sentence of `research/sections/property-batch.md` and an exact replacement.

**M1 (MINOR), Section 8.3 (file 8.2a), first paragraph.** In Section 8.2 the price of a test is ln(1/π), not a weight. In the criterion and in the proof of Theorem 3.6, a set A_νν′ is given the weight of one of its two hypotheses.
* Old: "The price of such a test is the weight of a hypothesis, and in this way K returns."
* New: "Such a test is given the weight of one of its two hypotheses, so that its price is the description length of a hypothesis, and in this way K returns."

**M2 (MINOR), Section 8.3, "What it does not say", last sentence.** Item (6) after Corollary 3.7 of the proof file says that the bound says nothing before about 1.4·10⁹ runs "unless an index of far smaller K(ν) is within total variation 1/3 of the human system". The note states that the bound is empty and leaves out this exception. The bound is a minimum over all ν, so the exception is part of the claim.
* Old: "And for a person the bound is empty, as in Section 8.1: its right side is below 1 only for a hypothesis ν whose runs are within total variation 1/3 of the human system's, and then only if N exceeds 2·K_ν ln 2; for the human's own index, if the human is in the class, K_ν = K is of the order of 10⁹ bits under a generic prior."
* New: "And for a person the bound is empty, as in Section 8.1: its right side is below 1 only for a hypothesis ν whose runs are within total variation 1/3 of the human system's, and then only if N exceeds 2·K_ν ln 2; for the human's own index, if the human is in the class, K_ν = K is of the order of 10⁹ bits under a generic prior, so the bound says nothing before about 1.4·10⁹ whole runs are recorded, unless a hypothesis of far smaller K_ν is within total variation 1/3 of the human system."

**M3 (MINOR), Section 8.2, the paragraph on V1(b).** The note's V1(b) (Section 3.5) is the paired form of Theorem 6.1(a), proved by Hoeffding's inequality for the differences of the rounds. Pr3 proper is Theorem 6.1(b), which is Theorem 2.3 for the derived scaffold (6.1(c)). The sentence predates this round; the editor rewrote it.
* Old: "Theorem V1(b) of Section 3.5 is Pr3 used to *check* a given imitator, for the scaffold of one call that puts a uniformly chosen call of the imitator's run to the human (Theorem 6.1)."
* New: "Theorem V1(b) of Section 3.5 is the weighted union bound of Pr3 used to *check* a given imitator, for the scaffold of one call that puts a uniformly chosen call of the imitator's run to the human; for the human's answers alone it is Pr3 for that scaffold (Theorem 6.1)."

**M4 (MINOR), Section 8.6 (file 8.5), Pr2(a).** Remark 4.4 proves the closure only in a stated machine model, and says that in another model "the argument above does not cover it". The note gives universality by adjunction but not the model.
* Old: "The class of all programs of a universal prefix machine that simulates every prefix machine after a fixed prefix is closed in this way for every decidable R, with C_R = 2^(K(R)+c), where K(R) is the length of a shortest program that decides R and c is a constant of the machine (Remark 4.4)."
* New: "The class of all programs of a universal prefix machine that simulates every prefix machine after a fixed prefix, each program naming a machine that reads random bits and either gives an answer or runs for ever, is closed in this way for every decidable R, with C_R = 2^(K(R)+c), where K(R) is the length of a shortest program that decides R and c is a constant of the machine (Remark 4.4, which states this machine model in full)."

**M5 (MINOR), Section 8.6, Pr2(a).** Corollary 4.3(a) is about the mixture M_{D_n}, held fixed, asked each seen input once more.
* Old: "If the inputs seen are asked again, the mixture violates R at most ln C_R times in expectation."
* New: "If each input seen is put once more to the mixture of these data, it violates R at most ln C_R times in expectation."

**N1 (nit), Section 8.6, opening paragraph.** "The price of R" is used three times (at the opening, in Pr2(a) and in Pr2(c)) but is not tied to K(R) until Pr2(a). It is monotone in K(R), so nothing is false.
* Old: "This subsection asks whether the Bayes mixture of Section 1 keeps a property that the human always keeps, at the price of the property and not of the human."
* New: "This subsection asks whether the Bayes mixture of Section 1 keeps a property that the human always keeps, at the price of the property (the length of a shortest program that decides it) and not of the human."

**N2 (nit), `proofs/code/property-batch_referee_round.py`, docstring.** Section 11.6 of the proof file says "about twenty seconds", which is what I measured (19 s).
* Old: "(from the project folder; about one minute; no input files; fixed seeds)."
* New: "(from the project folder; about twenty seconds; no input files; fixed seeds)."

**L1 (length), Section 8.2, last sentence of "The researcher's objection, in this form".** No finding asks for it. It repeats the constant of Pr5(ii) of another part, which the editor's own note says must follow any change there. Section 8.4 states the same thing in its own paragraph on the objection. A pointer loses nothing for the reader.
* Old: "Section 8.4 takes the objection up again for an imitator built from tests alone, while the human still answers every question: there a property that the human always keeps is broken at most log₂(1/π(B)) + 2 times in all, B being the test "the answer breaks the property" (Pr5(ii)); after the human has left, the conflict is again confined to rare kinds of question and not removed (Section 8.4, after Pr6)."
* New: "Section 8.4 takes the objection up again for an imitator built from tests alone: while the human still answers every question (after Pr5), and after the human has left (after Pr6)."

The other new passages were each required by a finding or a decision:
* the opening of 8.3 (reader F23 and the lead);
* the definitions in 8.6 (reader F20 and F31);
* the closure described by its weights;
* the quantifiers of Pr2(c);
* the printed bound of Proposition 6.4, which is a statement that the note gives nowhere else.

None of these could go back to a pointer without loss.

## 3. Conventions and pointers

**Conventions (decisions file, Section 3).**
* K_ν is used in 8.3. ℓ for the parameter of Theorem 4.11(B) avoids a clash with the constant c of the machine. ĉ avoids a clash with s_P of V1(a). Parts are cited by their letter, R2(b) for example.
* There is no "Not said", "kernel", "Theorem A/B", η, ρ, "ladder" or "run that counts". "Answer distributions" is used.
* "What it does not say." follows Pr1, Pr3 (after the objection paragraph), Pr4, Pr2(a) and Pr7. Pr2(b), "What holds" and Pr2(c) have none; each carries its own reading, and I do not ask for one.
* "*Idea.*" and "*Proof.*" are used as the decisions file says.
* The order of K is "of the order of 10⁹ bits" in 8.1 and 8.3.
* Every bound in K says that it is empty for a person: R1, R2, H1 in 8.1; H1 and Pr4 in 8.2 and 8.3; "What holds" in 8.6. Pr4 says so without its exception (M2).
* Terms are defined at first use: test, price, matching, fresh input, property, violates, closed under redrawing, memoriser, procedure, frequency.
* "the deployed run" is used. The researcher's claim in Pr2(a) carries "in this reading", as the decisions file asks.

**Pointers, in the note as assembled now.**
* Section 1 defines the mixture.
* Section 2 is Protocol R with validation.
* Section 3.5 holds V1(a) and (b), and V1(a) certifies β(A) ≤ L·ln(1/δ)/m.
* R1, R2(b), H1 and R3 say what 8.1 and 8.7 cite.
* Section 8.4 holds Pr5(ii) and the passage after Pr6; 8.5 cites "Pr2(b) in Section 8.6", which is right.
* The declarations "Numbers in Sections 8.1 to 8.3" and "in Sections 8.6 and 8.7" are right, and 8.4 carries its own declaration for `property-online.md`.

Every numbered statement of the proof file that these sections cite exists and says what the citing sentence says: Theorem 2.3; Corollaries 2.4 and 2.6; Theorems 3.6 and 3.10; Theorem 4.2; Corollary 4.3; Remarks 4.4 and 4.14; Proposition 4.15; Theorem 4.5; Corollary 4.6; Theorem 4.7; Proposition 4.9; Theorem 4.11(B); Propositions 5.2 and 5.4; Example 5.3; Remark 5.5(a) and (c); Theorem 6.1; Theorem 6.2; Proposition 6.4; Theorem 6.6.

**Attributions.**
* Langford 2005, Yatracos 1985, Dwork et al. 2021, Goldreich and Ron 2000 and Batu et al. 2000 agree with `references.md`, which records how each is known.
* Bousquet, Kane and Moran, Theorem 19 and Corollary 20, were checked in the source (row V22).
* The researcher's claim 2^(−C(R)) agrees with the digest, Q5.

## 4. What I did not check

* I did not re-derive line by line the proofs of Theorems 4.7, 4.11(B) and 6.6, of Remark 4.4 or of Proposition 4.9. I compared their statements, hypotheses and constants with the note and tested the numbers (blocks 7, 8 and 10). Block (10) covers procedures that fix their questions in advance, not adaptive ones.
* I did not check Theorems R1, R2, R3, H1 and V1 themselves, or Pr5 and Pr6. They belong to other parts; I checked only that the cited forms exist in the assembled note.
* I did not read the five referee reports, so I did not check that the editor decided every finding of them. I examined what the editor changed.
* I opened no source other than arXiv:1902.05876v5. I did not open Langford (2005), Yatracos (1985), Dwork et al., Goldreich and Ron, or Batu et al.
* I did not run the scripts of the earlier rounds.
* I did not read the editor's notes for the assembly beyond the referee-round block, or `research/outline.md` in full.
* The coverage of the certificate (block 11) is a simulation on one small scaffold, not a proof.
