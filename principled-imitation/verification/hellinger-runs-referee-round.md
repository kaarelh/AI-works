# Second reading of the referee round, part hellinger-runs

Second reader of what the editor of the part `hellinger-runs` changed in the referee round: the section source `research/sections/hellinger-runs.md` (Section 3.2 and Section 5.2 of the note) and the proof file `proofs/hellinger-runs.md`, compared with the state before the round (`git diff ca30e760`). 28 November 2026.

**Read first.** `research/orchestration/apply-notes.md` (Sections 2 and 3); the subsection "Referee round" of the section "Checking" of `proofs/hellinger-runs.md`; the part "hellinger-runs" of `research/orchestration/unchecked-referee-round.md`; the whole diff of both files; the new section text in full, and the same text in a fresh assembly of the note (scratch directory; the two agree word for word).

**Also read, for the comparisons.** In `proofs/hellinger-runs.md`: the summary table, 0.4, Lemma 1.1, Section 2.1, Theorem 2.1 with Lemma 2.2 and its proof, Corollary 2.3, Propositions 2.4 and 2.5, Example 2.8, Lemma 2.10 with its proof, Corollary 2.11, Remarks 2.12 and 2.13, Protocol R, Theorem 3.1 with its proof, Remark 3.2, Section 3.3, the statements of Propositions 3.4 and 3.5, Section 4.2 (Theorem 4.2 with proof, Remarks 4.2a and 4.3, Example 4.4), Example 4.6, Proposition 4.7 with proof, Section 5.1, Theorem 5.1 with proof, Corollary 5.2, Remark 5.3, Example 5.4, the statements of Theorems 5.5 and 5.7. In `proofs/lower-bounds.md`: Definition 1.1 and Theorem 6.3 with its consequences and proof. In the assembled note: Sections 1, 2, 3.1, 3.3, 4 (first paragraph), 4.5, 5.1, the passages of Sections 0, 8, 9.4, 10, 12, 13 that cite L4, R2, H1, H2, and the list of references. Also `references.md` (the entries for the works that Sections 3.2 and 5.2 cite), the digest `research/understand/notes.md` (summary and Section 2.4), the abstract of Paper 2 (`solomonoff-operator-induction/paper-steeper/sections/abstract.tex`), and the rows of `verification/reproduction.md` for this part.

**Scripts.** My own check is `verification/code/hellinger-runs_referee_round_check.py`, output `verification/code/hellinger-runs_referee_round_check.out` (eight seconds; a second run reproduced the output byte for byte). I wrote it before reading the code of the editor's script. I also ran the editor's script `proofs/code/hellinger-runs_referee_round.py` in a scratch copy.

**In short.** I found nothing wrong. Every printed proof proves its statement as printed. Every number I could recompute agrees, and the editor's script reproduces its saved output byte for byte. There are four minor findings: one case is left unstated in the printed proof of L4(b); one sentence on the factor L can be misread; one pointer gives no hypotheses; and one pointer names the lemma where it should name the converse that follows the lemma. There is also one optional change of wording in an attribution, and two passages could go back to pointers.

## 1. Verdicts

CORRECT means checked and right as printed. MINOR means right, but the wording or a pointer should change (see Section 2). No passage was graded GAP or WRONG.

### Section 3.2

| id | passage | verdict | how checked |
|---|---|---|---|
| L4-def | The definition of H², "0 ≤ H² ≤ 1, H²(p, q) ≤ KL(p ‖ q)/2 and TV(p, q) ≤ √(2·H²(p, q))" | CORRECT | Proof file 0.4 and Lemma 1.1(1), (2) |
| L4-stmt | H²_j, h_j as history, σ := E_{Q_A}[Σ_j H²_j]; (a) H² ≤ 4σ; (b) TV ≤ min{1, σ + √(σ² + 2σ)} ≤ 2√σ; (c) Q_A(G) ≤ 2Q_B(G) + 4σ, and ≤ 2σ if Q_B(G) = 0 | CORRECT | Corollaries 2.3 and 2.11 with A in the role of P. h_j agrees with the history of Section 1, (z, ρ, y₁, …, y_{j−1}). Script, block 3: 2,500 random adaptive trees (77,437 runs). Largest values: H²/(4σ) = 0.424, TV over the bound = 1.0000, Q_A(G)/(2σ) = 0.996 on the sets with Q_B(G) = 0 |
| L4-head | "with 7 in the place of 4, part (a) is Lemma D.2 of Foster, Han, Qian and Rakhlin 2024" | CORRECT | Section 2.1, item 2, of the proof file and `references.md`. The inequality is homogeneous, so the factor 2 between the two conventions does not change the constant |
| L4-ids | Ψ, "Ψ² is the probability of the run under Q_B divided by its probability under Q_A", E[Ψ] = 1 − H², E[(1 − Ψ²)₊] = TV, E[Ψ²1_G] ≤ Q_B(G), the mean 1 − H²_j and second moment ≤ 1 of the factor of a call | CORRECT | Re-derived by hand (these are (F1) to (F3) and the paragraph "The density ratio" of Lemma 2.10). Script, block 3: errors at most 4.4·10⁻¹⁶ |
| L4-step | The one-step inequality and its proof in two cases | CORRECT | Re-derived. Case c ≤ m: (x₊)² ≤ x², then E v² ≤ 1 and 2mc ≤ 2m². Case c > m: the pointwise bound max(m − cv, 0) ≤ m·max(1 − v, 0), then E(1 − v)₊² ≤ E(1 − v)² ≤ 2(1 − Ev). The proof leaves out the step (1 − v)₊² ≤ (1 − v)², which is immediate. Script, block 1: 100,000 random laws, and a local search over two-point laws with E v² = 1 (300 starts); the largest excess is 1.1·10⁻¹⁴, which is rounding |
| L4-sum | "For every m ≥ 1 this gives E[max(m − Ψ, 0)²] ≤ (m − 1)² + 2m²·σ" | CORRECT | Telescoping from Ψ₀ = 1. The terms are bounded by m², so all the expectations exist. Script, block 3, at m = 1, 1.3, 2 and 3.5: no excess |
| L4-a | Part (a) with ½·max(2 − u, 0)² ≥ 3/2 − u and the difference ½(u − 1)² | CORRECT | Re-derived. The final step gives ½·(1 + 8σ) = ½ + 4σ. Script, block 2: exact rational grid |
| L4-b | Part (b): the pointwise inequality, the bound ((m − 1)² + 2m²σ)/(m² − 1), the choice m = 1 + σ + √(σ² + 2σ), the case σ = 0, and "at most 2√σ as long as σ ≤ ¼" | MINOR (finding 1) | Re-derived: with v = m − 1 and v² = 2σ(1 + v) the bound equals v. At σ = ¼ both sides equal 1. Script, block 4: relative error 10⁻³⁶ in 40 digits, and the stated m is optimal. Only the case u > 1 of the pointwise inequality is unstated |
| L4-c | Part (c): the pointwise inequality with the difference (1 − κu)²/κ, the chain to 2κσ/(κ − 1), κ = 2, and κ → ∞ | CORRECT | Re-derived. For u > 1 the right side is below 1 − κ < 0. The step through 1_G is valid because the bound on the right is non-negative. Script, blocks 2 and 3, at κ = 1.2, 2 and 7: no excess |
| L4-ptr | "The same proof … is in `proofs/hellinger-runs.md` (Corollaries 2.3 and 2.11, from Theorem 2.1 and Lemma 2.10)" | CORRECT | The pointers exist and say this. Remark 2.13 gives the dictionary, and I checked each line of it against (∗), (∗∗) and the proofs of Lemma 2.2 and Lemma 2.10 |
| L4-const | "100·log L in the place of the constant, L being the number of steps"; "lowered to 2.9642 … not below 2.9639 … evaluated in 30-digit arithmetic, H² is 2.96399·σ"; "(b) to first order in σ (Remark 2.12 there)" | CORRECT | Section 2.1, item 1: the n of Lemma A.13 is the number of kernels, which is L for a scaffold. Theorem 2.7 gives c* = 2.964147… < 2.9642. Example 2.8(ii) gives 2.96399241, and the editor's script reproduces it in 30 digits, as does the first verifier's record in Section 2.4. Remark 2.12(i) covers the constants for single calls. I did not open the sources |
| L4-not | "In the other direction σ ≤ 2L·H² … in an example σ ≥ (L − 1)·H² (Proposition 2.5 there)" | CORRECT | Proposition 2.5 and its example, re-derived. Script, block 5, from the run laws: σ/H² = 1998.95 at L = 1000 and ε = 10⁻⁴, which lies between L − 1 and 2L |
| R2-b | "by the first of the two bounds it is at most ε once n ≥ (1 + ε)·L·K ln 2/ε²" | CORRECT | Solving u + √(u² + 2u) = ε gives u = ε²/(2(1 + ε)). Script, block 6, in 40 digits |
| R2-proof | The new proof of R2 | CORRECT | Each step checked against Theorem 3.1 and its proof: H²_j ≤ KL/2, E σ ≤ s from R1, linearity for (a) and (c) with G fixed, φ non-decreasing and concave with Jensen for (b), and the last case through the chain rule (Lemma 4.5(i)) with questions whose law does not depend on the answerer. It proves the statement as printed |
| R2-not1 | "For one imitator M^(T) kept for good, Markov's inequality gives (a) to (c) with δ·n in the place of n, with probability at least 1 − δ" | CORRECT | Unchecked item 3. On the event σ_T ≤ s/δ, which has probability at least 1 − δ, L4 gives 4s/δ, φ(s/δ), 2Q_P(G) + 4s/δ and 2s/δ. These are the bounds of (a) to (c) with δn in the place of n. Script, block 6. On that event the bound on events holds for every G at once, so the sentence claims less than holds |
| R2-not2 | "For a person under a generic prior, with K of the order of 10⁹ bits (Section 9.1), R2 is empty" | CORRECT | Follows the lead's convention. Section 9.1 exists |
| L-N6 | The quotation of N6 and "Here a *protocol* is …" | CORRECT | Compared with Section 4.5 of the assembled note and with Theorem 6.3, consequence 2, of `proofs/lower-bounds.md`. Script, block 11: θ = 16ε/√L ≤ ¼, 2Lθ² = 512ε² ≤ ½ and K/(32θ²) = LK/(8192ε²). The definition of a protocol agrees with Definition 1.1 there and with the first paragraph of Section 4. Section 4 allows a "deployed system" and not only an imitator, but N6 is stated for an imitator, so the sentence is right for its use |
| L-3.5 | "more than L/(740·ε²) answers before that expected total variation is below ε for both (Proposition 3.5 there; L ≥ 3 odd, ε ≤ 1/12)" | CORRECT | The statement of Proposition 3.5. Its proof was not re-derived |
| L-3.4 | "Proposition 3.4 there is N6 with other constants on a scaffold that asks each of K questions L/K times" | MINOR (finding 3) | The scaffold is described correctly. The hypotheses K ≥ 8, L/K ≥ 4 an integer and ε ≤ 1/65 are not mentioned |
| L-why | "… the factor has nothing to do with errors that add up along a run" | MINOR (finding 2) | The proof file (Section 3.3) says "compounding errors". The note's words can be read as the opposite of what happens: in the example of N6 the per-call squared Hellinger distances do add up along a run, and that sum is the reason for the factor L |

### Section 5.2

| id | passage | verdict | how checked |
|---|---|---|---|
| H1-pmr | The sentence on the progressive mixture rule (N for n, "after 0, 1, …, N − 1 observations", "a finite class of densities with equal weights") | CORRECT (unchecked item 6) | It agrees with the quotation of Corollary 5.4 in Remark 4.2a(i), where E_{n−1} is over the n − 1 observations that p̃_n uses, and with `references.md`. I did not open the source |
| H1-idea | The *Idea.*, including Q̂(G) ≤ −ln(1 − Q̂(G)) ≤ KL(Q* ‖ Q̂) | CORRECT | Proof of Theorem 4.2(b). Data processing on the indicator of G gives the second inequality. Script, block 8: 20,000 random pairs, largest violation 2.2·10⁻¹⁶. An earlier version of my check showed 2.3·10⁻⁷; that came from computing 1 − Q(G) by subtraction near 1, and it disappears when the complement is summed directly |
| H1-not | "The bound is for the uniformly drawn t, not for the posterior after all N runs: the expected divergence is not monotone in the number of runs (Example 4.4 there)"; Grünwald and Kotłowski | CORRECT | Remark 4.3 and Example 4.4. Script, block 8, by exact enumeration: 0.00321, 0.01058, 0.02451, 0.03794, 0.04298, 0.03988, as in the proof file. The sentence on Grünwald and Kotłowski agrees with Remark 4.3 and `references.md` |
| PC-6 | "(so the bound of H1 fails once L ≥ 6)" and "as the committee of Section 5.1 answers" | CORRECT | 8 ln 2 = 5.545. Script, block 7: all records for B = 2N and N ≤ 3. The divergence is at least L/(8N) for every record, above ln 2/N for every L ≥ 6, and the draw per run stays below ln 2/N. My numbers agree with the second column of the editor's part (G). Section 5.1 defines the committee as a fresh posterior draw at every call |
| PC-or | "The loss is at most the factor L if the human is deterministic or the questions do not depend on the answers" | CORRECT | Proposition 4.7(a) and (b) are separate cases, so "or" is right (before the round it read "and") |
| H2-ptr | "H² is the squared Hellinger distance of Lemma L4" | CORRECT | |
| H2-idea | The *Idea.*, including "Σ_ν w(ν)^(λs) ≤ 1 when λs ≥ 1. As s must be below 1, this is where λ > 1 is needed" | CORRECT | Proof of Theorem 5.1 and Lemma 5.0. Post ≤ odds^s because Post(P) ≤ 1. min(s, 1 − s) > 0 needs s < 1, and with λs ≥ 1 that needs λ > 1. Script, block 9: Hölder on 20,000 pairs, and no violation of Post ≤ odds^s |
| H2-arith | λ = 2, s = ½, (K ln 2 + ln(1/δ))/ε² runs, TV < √2·ε | CORRECT | This sentence was not changed in the round. Script, block 9 |
| H2-attr | "The weights w^λ with λ > 1 are the steeper prior that the researcher's notes propose, for hypotheses that answer every call with fresh coins, …; Paper 2 (see References) studies it …; Section 5.1 has its use after rehearsal (R6(c))" | CORRECT, with optional wording (finding 5) | Unchecked item 5. The digest (summary, point 8; Section 2.4) supports a steeper prior with private randomness at each input, proposed in order to obtain the sampler and not its coins filled in. The abstract of Paper 2 studies a penalty steeper by a factor λ > 1. R6(c) is in Section 5.1. The form w^λ is Paper 2's, as Section 5.1 says ("Paper 2 makes it exact as the weights w^λ"); the lead's convention accepts the identification |
| H2-FBM | "(`proofs/hellinger-runs.md`, Remark 5.3)" | CORRECT | Remark 5.3 gives ln(M/δ)/N, which is 2·log(|Π|/δ)/n in the convention D²_H = 2H² |
| H2-not | "single calls are close only up to the factor L (Lemma L4), nothing is said about inputs …, … √(2r)·ε, and the laws of r runs separate …" | MINOR (finding 4) for the pointer; the mathematics is CORRECT | Corollary 5.2, items 3 to 5. Script, block 9: 1 − (1 − h)^r ≤ rh, and 1 − 0.99^r is 0.096, 0.634 and 1.000 at r = 10, 100 and 1000 |
| L1 | The head "(proved here; the phenomenon is known)", "so that K = 1", "however large d is", and the last sentence on ν̂ and E[H²(Q_ν̂, Q*)] | CORRECT | Example 5.4: the tables have total weight 2^(−N−1), equal to that of the coin, and H² = 1 − 1/√2 = 0.2929. Script, block 10: the exact expected posterior mass of the tables for d ≤ 10 and N ≤ 2^(d/2) is at least 0.42. Theorem 5.5 at α = ½ and Theorem 5.7 at λ = 2 both give ln(1/w(ν))/N + ½·KL |
| Cost | "rehearsal with n = N·L rounds has the same bound … (the last case of R2), and twice it otherwise (R2(b)); … N6 (Section 4.5) counts the human's answers however they are obtained, recorded runs included"; "under a generic prior (K of the order of 10⁹ bits, Section 9.1)" | CORRECT | Arithmetic in script block 6. On the reading of N6: Definition 1.1 of `proofs/lower-bounds.md` allows any adaptive, randomised choice of questions and "any computation". A recorded run under A1 is a sequence of questions chosen from z, ρ and the earlier answers, so N recorded runs are a protocol with at most N·L questions |

### The proof file (unchecked item 10)

| id | passage | verdict | note |
|---|---|---|---|
| PF-labels | The paragraph "Labels" | CORRECT | It agrees with the lead's convention on N6 and with the note |
| PF-2.13 | Remark 2.13 | CORRECT | I checked every line of the dictionary: (∗) and (∗∗) divided by γ/2; U ≥ (1 − x²)₊ multiplied by m² − 1; U ≥ 1 − (1 + η)x² with γ = 2(1 + η)/η, which is the note's inequality with κ = 1 + η |
| PF-7.7 | Section 7.7 | CORRECT | The table agrees with the saved output, which I reproduced. The account of the reproduction report agrees with `verification/reproduction.md`: 17 scripts of this part; `l4_lp` and `potentials` were run with `fine`; `symbolic` needs sympy; of the other 14, five differ in their timing line only |
| PF-ref | The subsection "Referee round" | CORRECT as a record | Its statements on the note agree with the diff. I did not check its account of what the referees did against their reports |

### The unchecked list, item by item

| item | verdict | note |
|---|---|---|
| 1 (wording of the proof of L4, the one-step form, Remark 2.13) | CORRECT, one MINOR | See L4-ids to L4-c and finding 1 |
| 2 (proof of R2, the sentence on questions that do not depend on the answers) | CORRECT | See R2-proof |
| 3 (Markov form, with (c) as the editor's own extension) | CORRECT | See R2-not1 |
| 4 (quotation of N6, the meaning of "protocol", "counts answers however they are obtained") | CORRECT | See L-N6 and Cost. I checked the arithmetic of consequence 2 from its proof and did not re-derive the display of Theorem 6.3 |
| 5 (attribution of w^λ) | CORRECT | Optional wording in finding 5 |
| 6 (progressive mixture sentence) | CORRECT | Against Remark 4.2a(i) and `references.md`; source not opened |
| 7 ("100·log L … L being the number of steps") | CORRECT | Against Section 2.1, item 1; source not opened |
| 8 (four new sentences in 5.2) | CORRECT | See H1-not, H1-idea, H2-idea and H2-not |
| 9 (the editor's script) | CORRECT | Run in a scratch copy in 35 s; the output is byte-identical to `proofs/code/hellinger-runs_referee_round.out`, ending "all assertions passed". I read its parts (A) to (C): they test what Section 7.7 says they test, and they are not trivially true |
| 10 (passages added to the proof file) | CORRECT | See the table above |

### Conventions of the decisions file (Section 3)

| id | verdict | note |
|---|---|---|
| Labels | CORRECT | L4, R2, H1, H2 (never Theorem A or B in the note). N6 is cited as "(N6, Section 4.5)", and Proposition 3.4 by its number as the variant. Parts are cited by letter: R2(b), R6(c), L4(a) |
| Letters | CORRECT | H²_j for the distance at a call and h_j for the history, as the lead ruled. The proof's letters Ψ, m, c, v, u, κ occur only in Section 3.2. s means L·K ln 2/(2n) in 3.2 and the Hölder exponent in 5.2, so the two meanings are in different subsections, which the convention allows. r is a number of runs in 3.2 and 5.2; the editor reports that it meets the r of V1(a) only within Section 3, not within one subsection |
| Terms at first use | CORRECT | Squared Hellinger distance, protocol, committee (through Section 5.1), table, the sampler with its coins filled in, and progressive mixture rule are each explained where first used. "Kernel", "the run that counts" and "the ladder" do not occur |
| "What it does not say." | CORRECT | After L4, R2, H1 and H2. Sketches are headed "*Idea.*" and proofs "*Proof.*" ending with ∎ |
| K for a person | CORRECT | "of the order of 10⁹ bits", with Section 9.1 as the pointer, in both places |
| Bounds empty for a person | CORRECT | Said for R2 and, in "Cost", for H1 and H2. L4 contains no K |
| Paper 2 | CORRECT | "Paper 2 (see References)"; the list of references has it |

### Pointers (assembled note)

| id | verdict | note |
|---|---|---|
| Section pointers | CORRECT | Sections 4, 4.5, 5.1 and 9.1 exist and say what is cited. The committee of Section 5.1, N6 of Section 4.5, the order of K in Section 9.1, and R6(c) in Section 5.1 are all where the text says |
| Proof-file pointers | CORRECT | Corollaries 2.3 and 2.11, Theorem 2.1, Lemma 2.10, Theorem 2.7, Example 2.8, Remark 2.12, Proposition 2.5, Theorem 3.1, Propositions 3.4 and 3.5, Theorem 4.2, Example 4.4, Section 4.3, Theorem 5.1, Remark 5.3, Example 5.4, Theorems 5.5 and 5.7, and `proofs/rehearsal-core.md`, Theorem 7.1 (through its paragraph on labels). The only imprecise one is "(Lemma L4)" in H2's "What it does not say" (finding 4) |
| Section 12 consistency | CORRECT | The paragraph "Whole runs" of Section 12 now uses "100·log L … the number of steps" and "30-digit arithmetic", in agreement with Section 3.2 |

## 2. Findings

Each finding gives the exact old sentence of `research/sections/hellinger-runs.md` and an exact replacement. None changes a statement.

**Finding 1 (MINOR; printed proof of L4(b)).** The pointwise inequality is used for all u ≥ 0, but only the case u ≤ 1 is justified. Parts (a) and (c) state their other case.

Old: "*Part (b).* For m > 1 and u ≥ 0, max(m − u, 0)² ≥ (m² − 1)·max(1 − u², 0): for u ≤ 1 the difference is (1 − m·u)²."

New: "*Part (b).* For m > 1 and u ≥ 0, max(m − u, 0)² ≥ (m² − 1)·max(1 − u², 0): for u ≤ 1 the difference is (1 − m·u)², and for u > 1 the right side is 0."

**Finding 2 (MINOR; the reason for the factor L).** In the example of N6 the per-call squared Hellinger distances do add up along a run (L calls with H² of order b² each), and that sum is why the run distance is of order b·√L. "Errors that add up along a run" can therefore be read as the opposite of what is meant. The proof file (Section 3.3) says "compounding errors", which in imitation learning means errors that carry a run to inputs on which the imitator was not trained.

Old: "A run of L calls is a sample of size L from the human, and such a sample shows a difference of order 1/√L per call; the factor has nothing to do with errors that add up along a run."

New: "A run of L calls is a sample of size L from the human, and such a sample shows a difference of order 1/√L per call; the factor does not come from errors that carry a run to inputs on which the imitator was not trained, since on the scaffold of N6 the questions do not depend on the answers."

**Finding 3 (MINOR; Proposition 3.4 without its hypotheses).** "N6 with other constants" suggests that the range of N6 holds. Proposition 3.4 needs K ≥ 8, L a multiple of K with L ≥ 4K, and ε ≤ 1/65.

Old: "And Proposition 3.4 there is N6 with other constants on a scaffold that asks each of K questions L/K times."

New: "And Proposition 3.4 there is N6 with other constants, for K ≥ 8 and L a multiple of K with L ≥ 4K, on a scaffold that asks each of K questions L/K times."

**Finding 4 (MINOR; pointer in H2's "What it does not say").** Lemma L4 goes from calls to runs. The factor L in the other direction is the converse (Proposition 2.5), which Section 3.2 states in the "What it does not say" paragraph after L4; Corollary 5.2, item 4, applies it to H2.

Old: "single calls are close only up to the factor L (Lemma L4), nothing is said about inputs that the human system never visits"

New: "single calls are close only up to the factor L (the converse after Lemma L4, Section 3.2), nothing is said about inputs that the human system never visits"

**Finding 5 (optional; wording of the attribution, and length).** The digest records the researcher's proposal as a simplicity prior steeper than the universal one, with private randomness at each input. The form w^λ is Paper 2's, as Section 5.1 says. Section 5.1 also has the fuller paragraph "Squared weights are the steeper prior", so in Section 5.2 a shorter sentence with a pointer would lose nothing. The present wording follows the lead's convention and is not wrong; this change is offered for precision and length.

Old: "The weights w^λ with λ > 1 are the steeper prior that the researcher's notes propose, for hypotheses that answer every call with fresh coins, in order to obtain the sampler and not the sampler with its coins filled in; Paper 2 (see References) studies it for induction on question–answer pairs, and Section 5.1 has its use after rehearsal (R6(c))."

New: "The weights w^λ with λ > 1 are the form that Paper 2 (see References) gives to the steeper prior that the researcher's notes propose in order to obtain the sampler and not the sampler with its coins filled in (Section 5.1, with its use after rehearsal, R6(c))."

**Length (item 7 of the task; no change required).** No finding required either of the following, and each could go back to a pointer to the proof file without loss for the reader.

(i) In the printed proof of L4, parts (b) and (c) (from "*Part (b).*" to the end of "*Part (c).*", about 150 words). The reader's finding F21, item 1, asked for the idea of L4, and the reader's proposed idea covers part (a) only. Parts (b) and (c) could be replaced by: "Parts (b) and (c) follow from the same display with m = 1 + σ + √(σ² + 2σ) and with m = 1, by the pointwise inequalities max(m − u, 0)² ≥ (m² − 1)·max(1 − u², 0) and max(1 − u, 0)² ≥ ½·(1 − 2u²) (`proofs/hellinger-runs.md`, Lemma 2.10 and Remark 2.13)." The editor's reason for printing them (R2(b) and (c) rest on them) is sound, so this is a choice for the lead, not a defect.

(ii) The sentence on the steeper prior in Section 5.2 (finding 5).

Definitions, hypotheses and the paragraphs "What it does not say." are not proposed for cuts.

## 3. What I did not check

* The proof of Theorem 2.7 and the interval enclosure of c*. I relied on the editor's script (part J), which I reran, and on the earlier records.
* The proofs of Propositions 3.4, 3.5 and 3.6 and of Lemma 3.4a, beyond their statements.
* The display of Theorem 6.3 of `proofs/lower-bounds.md`. I read its proof and checked the arithmetic of consequence 2, but did not re-derive the display.
* The proofs of Theorems 5.5 and 5.7. I checked only their constants at α = ½ and λ = 2 against the note.
* No source of the literature was opened, and I made no web query. The attributions to Foster, Kakade, Qian and Rakhlin; Foster, Han, Qian and Rakhlin; Juditsky, Rigollet and Tsybakov; Catoni; Yang; Barron and Cover; Zhang; Barron, Schervish and Wasserman; Grünwald and Kotłowski; and Foster, Block and Misra were compared with the quotations in the proof file and with `references.md` only. No sentence changed in this round depends on a source beyond those quotations.
* The researcher's notes themselves and the body of Paper 2. I read only the digest (summary and Section 2.4) and the abstract of Paper 2.
* Whether every finding of the five referee reports that concerns this part was decided. I checked the editor's record of decisions against the diff, not against the reports.
* Sections of the note outside 3.2 and 5.2, except where these sections cite them.
* The editor's word counts.
