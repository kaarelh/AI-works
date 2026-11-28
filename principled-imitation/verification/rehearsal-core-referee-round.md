# Second reading of the referee round, part rehearsal-core

Object: what the editor of the part rehearsal-core changed in the referee round, that is, `git diff ca30e760 -- principled-imitation/research/sections/rehearsal-core.md principled-imitation/proofs/rehearsal-core.md` (both files are unchanged since commit b5171ab8). The section source gives Sections 1, 2, 3.1 and 3.3 to 3.6 of the note.

Read first: `research/orchestration/apply-notes.md` (all of it); `proofs/rehearsal-core.md`, Sections 0, 1, 4 (Remark 4.4), 5 (Theorem 5.1 to Remark 5.8), 7, 8, 9 (statements), 10 (Theorem 10.1, Corollary 10.2), 12 (Proposition 12.2, Remarks 12.3), 13 (Definition 13.0 to Remarks 13.3(i), the statements of 13.4 and 13.5), 16.5, 17, 18.3 to 18.5; the part rehearsal-core of `research/orchestration/unchecked-referee-round.md`; the new section source in full.

How I checked: by hand against the proof file; by an assembly of the note in a scratch directory (copy of `research/sections` and `research/orchestration`, `python3 research/orchestration/assemble.py`, 46 632 words); by a script of my own, `verification/code/rehearsal-core_referee_round_check.py`, written from the statements and not from the editor's script (output `verification/code/rehearsal-core_referee_round_check.out`, 4 seconds; blocks A to H are named below); and by running the editor's script in a copy outside the repository.

Summary: no statement is wrong and no printed proof has a gap that changes a conclusion. Three findings are MINOR (the sentence on tables in Section 3.1 says more than Remark 3.2a shows; the step "a Chernoff bound" in the printed proof of V1(a) leaves the inversion to the reader; V1(c) says "for a person" without "under a generic prior"), and one is a NIT (the letter r in Section 3.6, one subsection after r of V1(a)).

## 1. Verdicts

### Section 1 (the model)

| id | passage | verdict | note |
|---|---|---|---|
| 1.1 | "otherwise the human *varies*"; the *outcome* computed from the finished run; the *human system* and its run law Q_P; "An *imitator* is an answerer that takes the human's place." | CORRECT | Definitions 1.3 (the map out) and 1.4. The term "the human varies" is defined at first use, as the conventions ask. |
| 1.2 | "Which K" (unchecked item 6): K may be read as log₂(1/w([P])) in the upper bounds of Sections 3.1 to 3.4; this is at most K; it is smaller than K when hypotheses agree with the human on the inputs that the scaffold can produce and differ elsewhere, and there are none such when the scaffold can pose every question | CORRECT | Remark 4.4(d) with X₀ the inputs that occur in some run. w([P]) ≥ w(P) under A2, so the reading is at most K. w([P]) > w(P) exactly when [P] has a member other than P, which must differ from P outside X₀; if X₀ = X no member can differ "elsewhere". Block F computes a rehearsal (two calls at inputs 0, 1; f = (0,0,0) with weight 1/8, g = (0,0,1) with weight 3/8, h = (0,1,0) with weight 1/2): the sum of E[Λ(M^(t))] over 40 rounds is 1.386294 = L·ln(1/w([P])), against L·K ln 2 = 4.158883. The restriction to upper bounds and to Sections 3.1 to 3.4 agrees with the scope that the second check set (finding V-4.4d). |
| 1.3 | "a run is *unfaithful* if at least one of its calls is" | CORRECT | Section 0 of the proof file, labels entry; Theorem 7.1(a) for a deterministic human. |
| 1.4 | A3 "is about the random choices of the protocol of Section 2"; (ii) "The round T whose mixture is deployed"; "the deployed run" in (ii), (C1), (C3) | CORRECT | Remark 1.7; "the deployed run" replaces "the run that counts" as the conventions ask. |
| 1.5 | "The scaffold is then a *closed system*." "… it is an *open system*, whose inputs arrive from outside and cannot be rehearsed (Section 6)." | CORRECT | Both terms are now defined; Section 6.2 of the assembled note refers back to Section 1 for "open system". |
| 1.6 | "(Solomonoff 2008, equation (10), as Paper 1 restates it; see References)" | CORRECT | `references.md`, entry Solomonoff (2008): equation (10) is the mixture on question–answer pairs, as Paper 1 restates it after its Proposition 5.7. First use of "Paper 1" in Section 1 with the pointer to the References. |

### Section 2 (the protocol)

| id | passage | verdict | note |
|---|---|---|---|
| 2.1 | "The protocol has three steps, and we call it **Protocol R**. Its *rounds* are the n rounds of the first step. The second step may be left out." | CORRECT | The convention for the label; Section 0 of the proof file, letters entry (Definitions 5.0 and 13.0). |
| 2.2 | Validate: "Take the imitator A that is to be deployed and *freeze* it … After rehearsal, A is the mixture M^(T) of a round T drawn uniformly …, with T drawn once or afresh for every run; the step works as well for an imitator obtained in any other way." | CORRECT | Definition 13.0 (a frozen answerer may have been obtained in any way) and Corollary 13.2 (both forms of M^(T) are frozen). |
| 2.3 | "With logarithmic loss, a finite class with equal weights and a deterministic expert, rehearsal followed by the deployment of the mixture of a uniformly chosen round is the algorithm 'Stagger' of Li and Zhang (2025)." | CORRECT | Agrees with Section 17 of the proof file (Algorithm 1; Proposition 41: weights that start equal) and with `references.md`. I did not open the source. |

### Section 3.1 (each call)

| id | passage | verdict | note |
|---|---|---|---|
| 3.1a | "Write KL_t(x) for the divergence KL(P(·\|x) ‖ M^(t)(·\|x)) in nats." | CORRECT | Wording only. |
| 3.1b | "(… for questions chosen from earlier pairs, Proposition 5.7(b) of Paper 1, see References)" | CORRECT | Section 17 of the proof file. |
| 3.1c | "For a deterministic human, it bounds the probability of an unfaithful run by less than 1 only for n above L·K ln 2, and the expected number of unfaithful calls by less than the trivial bound L only for n above K ln 2." (unchecked item 7) | CORRECT | L·K ln 2/n < 1 iff n > L·K ln 2, and < L iff n > K ln 2; the probability of an unfaithful run is at most E[β] (Theorem 7.1(a)). Agrees with the corrected sentence after Theorem 5.1 and with finding F21 of the referee of the mathematics. |
| 3.1d | "A *table* of the data … If the class contains the tables and the prior charges a table about b bits for each recorded question, the tables that fit outweigh the human until n·b exceeds K, and while they do the imitator answers an input not yet asked more as the tables do than as the human does" (unchecked item 4) | MINOR | The first part is Remark 3.2a(i) of `proofs/assumptions.md`. The last clause is not shown there in general: that the fitting tables together outweigh the human does not make the imitator prefer their answer at a given input. Some of them may give the human's answer there, and other hypotheses may carry weight. It holds in the remark's exact example (block G: 0.9993 and 0.6654 at s = 8, 9 for K = 100; 0.9985 at s = 90 for K = 1000; below ½ as soon as 11·s > K). Finding 1. |
| 3.1e | "K for a person under a generic prior is of the order of 10⁹ bits (Section 9.1), and there the theorem is empty. Already for K = 10⁴ bits, L = 10 and 0.1 unfaithful calls per run it asks for 6.9·10⁵ answers, which at one hour per answer are about 350 working years of 2000 hours." | CORRECT | 10·10⁴·ln 2/0.1 = 6.931·10⁵; divided by 2000 this is 346.6 (block H). The wording for the order of K and the pointer to Section 9.1 follow the conventions. |
| 3.1f | "a constant rate of unfaithful calls for as long as the imitator is used" | CORRECT | Remark 5.8(i). |
| 3.1g | *The round*: "If one T is drawn once and kept for all runs, then for a deterministic human the imitator's expected number of unfaithful calls exceeds 1/δ times the bound with probability at most δ, and for δ ≤ 0.63 no factor below 0.45/δ will do in general" | CORRECT | Proposition 5.2(c), (d) (φ(δ′) > 0.45/δ′ for δ′ ≤ 0.63). |
| 3.1h | *Asking several calls of each rehearsal run*: "for n rounds it stays L·K ln 2/n, however many calls of a run are put to the human besides the one drawn in step 3, and in an example asking all L calls gives the same mixtures for L times as many answers" | CORRECT | Proposition 5.3(a), (b) (the scaffold with all L calls at one input, a class of functions). |
| 3.1i | "the ladder" dropped from the bullet on a new round at every call | CORRECT | The conventions. |

### Section 3.3 (coverage)

| id | passage | verdict | note |
|---|---|---|---|
| 3.3a | X₀ in the place of Q; "for N such sets, the probability that this happens for at least one of them is at most N·L/n" | CORRECT | Proposition 5.6, with the letter of the conventions. |
| 3.3b | The parenthesis "(Without A2 it can happen that no hypothesis gives the recorded answers positive probability … Let M^(t) then be the mixture under the prior weights, or any other imitator computed from the data of the earlier rounds; the proof uses nothing else.)" (unchecked item 3) | CORRECT | Proposition 5.6 lets the kernel of round t be any function of what was realised before round t. Definition 1.2 sets M_D := M_∅, the mixture under the prior weights. The printed proof uses p_t ≥ v_t/L, which holds for every run, and that the deployed run for T = t has the law of the run of round t. Both hold also for an answerer that looks at the history, so "imitator" in place of the proof file's "kernel" is right. Block E is an exact rehearsal of 7 rounds: L = 2, four inputs, a human outside a class of three functions, no hypothesis fits with probability 0.8748, and the fall-back is either the prior mixture or an answerer that repeats its first answer. For all 15 sets X₀ the probability is at most 0.2835 ≤ L/n = 0.2857. |
| 3.3c | The printed proof of R7 | CORRECT | Unchanged apart from X₀; it is the proof of Proposition 5.6. |
| 3.3d | "The argument is the random-stopping argument of the researcher's notes (see References), applied to the round T." | CORRECT | Digest `research/understand/notes.md`, Section 2.10, quotes his argument; item Q14 gives the lemma in the digest's own form. The convention of the decisions file (the argument is his; the exact form is the digest's) is kept, because the note claims the argument and not the lemma. The References list "the researcher's notes". |
| 3.3e | *In bits*: at most 2^b programs of at most b bits in a prefix-free language; probability at least 1 − 2^b·L/n; b up to log₂(δn/L), "programs of at most 9 bits for n = 10⁵, L = 10 and δ = 0.1. No choice of δ reaches beyond log₂(n/L) bits, here 13." (unchecked item 2) | CORRECT | Kraft: each word of at most b bits adds at least 2^(−b) to a sum of at most 1. A program decides at most one set; union bound over Corollary 3.2′ of `proofs/assumptions.md`. log₂(10³) = 9.97 gives b ≤ 9 (2⁹·L/n = 0.0512, 2¹⁰·L/n = 0.1024); log₂(10⁴) = 13.29 gives b ≤ 13 (2¹³·L/n = 0.82 < 1). For all binary strings there are 1023 of at most 9 bits, more than δn/L = 1000, so the prefix-free language is needed, as the editor's note to the lead says (block H). |
| 3.3f | "What it does not say": "it is about where questions fell, not about answers … the human's answer to it tests each hypothesis at the asked input only … the data do not tell apart two hypotheses that differ only inside X₀, and their weights relative to each other are still the prior's (see Theorem N1)" | CORRECT | The last clause of "What it does not say" after Proposition 5.6. When no question lay in X₀, two hypotheses that agree outside X₀ have equal likelihoods, so the ratio of their posterior weights is that of their prior weights. N1 (Section 4.1) is the statement about two humans that differ only in X₀. |

### Section 3.4 (low stakes)

| id | passage | verdict | note |
|---|---|---|---|
| 3.4a | "('Low stakes' is the term of Christiano 2021; the definition by tolerated faults is this note's.)" | CORRECT | `references.md`: nobody opened the post; the sentence claims only the term, so no mark is needed (conventions, "Marks of checking"). |
| 3.4b | "It says nothing unless the human system itself tolerates faults, and that it does is a hypothesis which the protocol never tests." | CORRECT | Remark (iii) after Theorem 8.4; no statement of the part tests tolerance. |
| 3.4c | "'Whatever L' holds for a fixed fraction θ. If the tolerance comes from doing each critical step several times, θ is of the order of one over the number of critical steps, and the price grows with that number (N8, Section 9.1)." (unchecked item 5) | CORRECT | With g units of 2k + 1 copies, L = g(2k + 1). With θ := (k + 1)/L, as in R3 (k + 1 ≥ θL), θ·g = (k + 1)/(2k + 1) ∈ (½, 1] (block H; also the editor's block 3). R3's price K ln 2/(θδ) and the lower bound of N8, (1 − 10δ)·K·g/(8δ·log₂(g/(2δ))), both grow with g. The pointer: N8 stands in Section 9.1 of the assembled note, and its text there says "fewer than 1/(2θ) units". |
| 3.4d | "The bound is in K: for a person under a generic prior, with K of the order of 10⁹ bits, it is empty, and so is the bound below for a human who is not deterministic. At θ = 0.1 an excess failure of 0.1 would take 7·10¹⁰ answers of a deterministic human (Section 9.1)." | CORRECT | 10⁹·ln 2/(0.1·0.1) = 6.93·10¹⁰, the 6.9·10¹⁰ answers of Section 9.1 (block H). The convention "empty for a person under a generic prior" is met. |
| 3.4e | Recoverable form: "every run has a cost between 0 and 1. If one replaced answer followed by the human costs, in expectation and from every history, at most μ more than any answer the human might have given there, then …" | CORRECT | Theorem 8.6: c: 𝒯 → [0, 1]; (8.1) for every history with len ≥ j, every y ∈ Y_⊥ and every y′ with P(y′\|x_j) > 0. (μ ≤ 1 follows from the range of c.) |
| 3.4f | "Whether a human system tolerates faults can sometimes be read off a measure of progress …"; R3a's *Idea.* with "(Azuma 1967; Hoeffding 1963)" and "Proof: Proposition 12.2, where a and ζ are μ and η." | CORRECT | Proposition 12.2 and Lemma 12.1; both references are in the list. |
| 3.4g | R3a "What it does not say": "The conditions are required from every history, and a run is good by the value of Φ alone. So Φ must be a quantity that a wrong answer cannot raise, and the proposition does not help to find one." (unchecked item 8) | CORRECT | Remark 12.3(iv): (iii) bounds decreases only, G is defined through Φ, and an answer that raises Φ without real progress makes the run good by definition. The first sentence ("Without 'exactly L calls' the statement is false …") is Remark 12.3(v). |

### Section 3.5 (the certificate)

| id | passage | verdict | note |
|---|---|---|---|
| 3.5a | "A round whose run has fewer calls than the drawn J asks nothing; it stays in the count of the m rounds and records nothing." | CORRECT | Definition 13.0, last sentence (finding F24 of the referee of the mathematics). |
| 3.5b | V1(a) with r, r̂, s_P, "s_P the probability that a round would record one if a second, independent answer of the human stood in the place of A's answer at the asked call", and "r̂ … the number of rounds that record one divided by m" | CORRECT | Theorem 13.1(a0) to (a2). The description of s_P agrees with its formula, because the asked call is uniform among L and the two answers would be independent draws from P(·\|x). Block A: 60 random pairs of an answerer that looks at the history and a sampler, on a scaffold whose runs have 1 to 3 calls, exact: β/L ≤ r ≤ β/L + s_P and r ≥ s_P/2 in all of them. |
| 3.5c | V1(b): Δ(B) by pairs of question and answer; "The *recorded difference* of B is … divided by m"; tolerance √(2·(Λ(B) + ln(2/δ))/m) | CORRECT | Theorem 13.1(b), (b1): â(B) − ĥ(B). Block C: the exact law of the sum of variables in {−1, 0, 1} on a grid gives at most 0.50·π(B)·δ for one test. |
| 3.5d | V1(c): "Assume A2 and K ≤ K₀ for a known number K₀, and let A be a sampler. For each hypothesis ν with w(ν) ≥ 2^(−K₀) let B_ν := … With probability at least 1 − δ, β(A)/L is at most √(2·(K₀ ln 2 + ln(1/δ))/m) plus the largest of the recorded differences of these tests." | CORRECT | Theorem 13.1(b3) (stated there for a kernel; a sampler is a kernel). |
| 3.5e | Printed proof, part (a): "given the run up to the asked call, the two recorded answers are independent with the laws a := A_j(·\|h_j) and p := P(·\|x_j) … The rounds are independent, so none of them records a disagreement with probability (1 − r)^m ≤ e^(−r·m), which is below δ if r > ln(1/δ)/m; the bound with r̂ is a Chernoff bound for the m rounds." (unchecked item 1) | MINOR | Every step is right, and with β(A)/L ≤ r it gives the rule. But the bound with r̂ needs the lower tail Pr[r̂ ≤ r − t] ≤ exp(−m·t²/(2r)) and its inversion for r (proof of Theorem 13.1(a2)). "A Chernoff bound" names the tool and not the form, and the form with √(2r̂·ln(1/δ)/m) + 2·ln(1/δ)/m is not the one usually quoted. Block B: the rule gives at most 0.9992·δ, and the bound with r̂ fails with probability at most 0.47·δ on 9 values of m, 5 of δ and 400 of r, exactly. Finding 2. |
| 3.5f | Printed proof, part (b): "the differences of the single rounds are independent with values in {−1, 0, 1} and mean Δ(B); apply Hoeffding's inequality (1963) with failure probability π(B)·δ to the test B and add up over the tests" | CORRECT | Range of length 2: 2·exp(−m·t²/2) = π(B)·δ gives t = √(2·(Λ(B) + ln(2/δ))/m); summing π(B)·δ over the tests gives δ. |
| 3.5g | Printed proof, part (c) (unchecked item 1; finding F5 of the referee of the mathematics) | CORRECT | At every x, A(S) − P(S) ≤ TV for every set S, with equality for S = {A > P}, so Δ(B_P) = β(A)/L, "because A looks at the input only". One-sided Hoeffding with w(ν)·δ gives √(2·(ln(1/w(ν)) + ln(1/δ))/m), and the union bound costs Σ w(ν)·δ ≤ δ. Under A2 and K ≤ K₀, B_P is in the family, and ln(1/w(P)) = K ln 2 ≤ K₀ ln 2. The proof proves the statement as printed. Block D: 25 random pairs of samplers on a second adaptive scaffold, all 256 tests, exact: Δ(B) ≤ β/L, with equality for B_P. The display with K₀ = 2 (two tests, exact joint law, m up to 60) fails with probability at most 1.9·10⁻³·δ. |
| 3.5h | "What it does not say": "(Section 8.7)" for the squared distance from questions put twice | CORRECT | The "What it does not say" of Pr7 in Section 8.7 has the collision statistic and the certificate β(A) ≤ (L/2)·√(q·(ĉ + …)). |
| 3.5i | "The bound of (c) contains K₀, and for a person it is as empty as R1." | MINOR | True: the tolerance is below 1 only for m > 2·K₀ ln 2. But the convention says "empty for a person under a generic prior", which is what R1 and R3 say. Finding 3. |
| 3.5j | "300 rounds without a recorded disagreement certify, at δ = 0.05, an expected number of at most 0.01·L unfaithful calls per run, and so by R3 an excess failure of 0.1 if a tenth of the answers may be replaced (θ = 0.1)" | CORRECT | L·ln 20/300 = 0.00999·L; with k + 1 ≥ 0.1·L, β/(k + 1) ≤ 0.0999 (block H). |

### Section 3.6 (asking while the system runs)

| id | passage | verdict | note |
|---|---|---|---|
| 3.6a | "for a deterministic human the mixture gives at most (1 − q)·K ln 2/q wrong answers in expectation, however long the system runs (S5, Section 6.2; here Theorem 10.1). This statement needs no closed deployment." | CORRECT | Theorem 10.1 (inputs may depend in any way on the past); S5 stands in Section 6.2 of the assembled note with the same two bounds. |
| 3.6b | "With q = 1/L in a closed system it has the price of R1: r runs take at most r questions in expectation and have a summed divergence of at most L·K ln 2 in expectation (Corollary 10.2)." | CORRECT, NIT | Corollary 10.2. The letter r here counts runs, while one subsection earlier r is the rate of V1(a). The conventions allow this (two meanings in different subsections), but Remark 5.8 of the proof file writes R for a number of runs. Finding 4. |
| 3.6c | "What it does not say. It does not say which calls are answered wrongly. And the human stays in the loop …" | CORRECT | "What it does not say" after Theorem 10.1. |

### Proof file, passages marked "(editor, referee round)" (unchecked items 9 and 11)

| id | passage | verdict | note |
|---|---|---|---|
| P.1 | Section 0: the letters r, r̂, s_P, X₀, "the deployed run", "Protocol R"; the labels for outcome, unfaithful run, imitator, R7 "in bits", V1(c), "What it does not say" after R3a, Section 3.6 | CORRECT | Each matches the section source and the numbered statements it names. |
| P.2 | Sentence after Theorem 5.1 (F21) | CORRECT | As 3.1c. |
| P.3 | After Proposition 5.6: "When no hypothesis fits the data", "In bits" (with 2^(b+1) − 1 strings of at most b bits when all strings count), "Where the argument comes from" | CORRECT | As 3.3b, 3.3d, 3.3e. "`proofs/assumptions.md` says this after its Theorem 3.2": its "Reading of (a)" after Theorem 3.2 says "It is the random-stopping argument of the researcher's notes (… Q14) applied to the round T", and its Section 11 says the same. |
| P.4 | The parenthesis in the proof of Theorem 13.1(b3): at most 2^(K₀) hypotheses; the answerer that repeats its first answer (Δ(B) = 0 for every test of pairs, β(A)/L = ¼) | CORRECT | Re-derived: TV is 0 at the first call and ½ at the second; the law of A's answer at each input, averaged over the histories, is a fair coin. Block D adds that with the class {P} and δ = 0.1 the display fails with probability 1 for every m ≥ 74, because B_P is empty. |
| P.5 | Section 16.5 and Section 18.5 (who checked what) | CORRECT | The selected lines agree with the saved output. The account of the referee of the mathematics (what it completed and what it did not check: integrability in Lemma 4.1, Propositions 5.3, 5.5(b), Proposition 6.2 for general L and n, Proposition 13.4) agrees with `verification/referee-math.md`, Section 3. "27 … within ten minutes, … 673 seconds" agrees with `verification/reproduction.md`. |
| P.6 | `rehearsal-core_editor_second.py` "gives its saved output again, byte for byte, in 13 seconds" | CORRECT | Ran it in a copy: identical, 13.9 s. |

### The editor's script (unchecked item 10)

| id | passage | verdict | note |
|---|---|---|---|
| S.1 | `proofs/code/rehearsal-core_referee_round.py` | CORRECT | Ran it in a copy outside the repository: 9.7 s, and its `.out` is byte-identical to the saved one (cmp). I read the code. It does what Section 16.5 says. Block 1(a) is exact in fractions. Block 1(b) builds the exact joint law of the recorded differences by convolution in floating point. Block 2 enumerates the rehearsal over multisets of data, with a "human" in one case that is not a sampler. Block 3 is arithmetic. I found no error in it. |

### Conventions and pointers

| id | passage | verdict | note |
|---|---|---|---|
| C.1 | Labels: Protocol R; R7, R3a, V1(a) to (c) by letter; (N8, Section 9.1); (S5, Section 6.2); no "Theorem A/B" | CORRECT | |
| C.2 | Letters: r, r̂, s_P; ρ only for the scaffold's bits; X₀; ζ; no σ or η for the slack | CORRECT | η appears only in "where a and ζ are μ and η", which names the proof file's letters. |
| C.3 | Terms defined at first use (varies, outcome, unfaithful run, imitator, closed and open system, test, recorded difference, table); "the deployed run"; no "ladder"; no "kernel" in the text | CORRECT | |
| C.4 | "What it does not say." after R1, R7, R3, R3a, V1 and in 3.6; "*Idea.*" for R3a; "*Proof.*" for R1, R7, R3, V1 | CORRECT | |
| C.5 | Order of K: "of the order of 10⁹ bits", with the source in Section 9.1 only | CORRECT | Sections 3.1 and 3.4. |
| C.6 | Empty for a person: R1 (3.1), R3 and the bound for a human who varies (3.4), V1(c) (3.5) | MINOR | V1(c) lacks "under a generic prior" (finding 3). Section 3.6 restates S5 without saying it; S5 itself says so in Section 6.2, and the decisions file does not list 3.6, so no finding. |
| C.7 | Pointers of these sections in the assembled note | CORRECT | Section 9.1 (order of K; 6.9·10¹⁰ answers, 3.5·10⁷ years; N8); Section 8.7; Section 6.2 (S5); Section 6 (open systems); Theorem N1 in Section 4.1; Section 3.7 exists after 3.6, and the three sentences of BLOCK A0 replace the placeholder of Section 1; `proofs/assumptions.md`, Remark 3.2a and Corollary 3.2′; every number of `proofs/rehearsal-core.md` that these sections cite (Lemma 3.2, Proposition 3.4, Remark 4.4(d), Lemma 4.1, Theorem 5.1(d), Propositions 5.2, 5.3, 5.5, 6.1, 6.2, Theorem 7.1, Example 8.5(d), Theorem 8.6, Proposition 9.1, Theorem 9.2, Proposition 9.3, Theorem 10.1, Corollary 10.2, Proposition 12.2, Theorem 13.1, Corollary 13.2, Proposition 13.4, Remark 5.9) exists and says what the citing sentence says. The text of these sections in the assembled note is the section source word for word (compared by diff), apart from BLOCK A0 and the cut at "---". |
| C.8 | Attributions added or changed (Christiano 2021; Azuma 1967, Hoeffding 1963; Paper 1; Solomonoff 2008 as Paper 1 restates it; the researcher's notes for random stopping; Li and Zhang with equal weights) | CORRECT | Compared with `references.md`, Section 17 of the proof file and the digest; no source opened. |

## 2. Findings

**Finding 1 (MINOR; Section 3.1, "What it does not say" after R1).** The last clause says more than Remark 3.2a of `proofs/assumptions.md` shows. That the fitting tables together outweigh the human does not by itself make the imitator answer a given input as they do: some fitting tables may give the human's answer there, and other hypotheses carry weight. The remark shows the clause only in its example, where it holds (block G).

Old: "If the class contains the tables and the prior charges a table about b bits for each recorded question, the tables that fit outweigh the human until n·b exceeds K, and while they do the imitator answers an input not yet asked more as the tables do than as the human does (`proofs/assumptions.md`, Remark 3.2a)."

New: "If the class contains the tables and the prior charges a table about b bits for each recorded question, the tables that fit outweigh the human until n·b exceeds K. In the exact example of `proofs/assumptions.md`, Remark 3.2a (1024 inputs, a human who always answers 0, b = 11 bits), the imitator then gives an input not yet asked the wrong answer with probability above one half for as long as n·b is below K, both for K = 100 and for K = 1000."

**Finding 2 (MINOR; Section 3.5, printed proof of V1(a)).** The step to the bound with r̂ names the tool and not the inequality. The form in the statement comes from inverting the lower tail exp(−m·t²/(2r)).

Old: "The rounds are independent, so none of them records a disagreement with probability (1 − r)^m ≤ e^(−r·m), which is below δ if r > ln(1/δ)/m; the bound with r̂ is a Chernoff bound for the m rounds."

New: "The rounds are independent, so none of them records a disagreement with probability (1 − r)^m ≤ e^(−r·m), which is below δ if r > ln(1/δ)/m. For the bound with r̂, the lower tail of the binomial law (Chernoff) gives Pr[r̂ ≤ r − √(2r·ln(1/δ)/m)] ≤ δ, and solving r − √(2r·ln(1/δ)/m) < r̂ for r gives r < r̂ + √(2r̂·ln(1/δ)/m) + 2·ln(1/δ)/m."

(Check of the inversion: with b := √(2·ln(1/δ)/m), (√r)² − b·√r − r̂ < 0 gives r < r̂ + b²/2 + (b/2)·√(b² + 4r̂) ≤ r̂ + b² + b·√r̂, as in the proof of Theorem 13.1(a2); for r ≤ b² there is nothing to prove.)

**Finding 3 (MINOR; Section 3.5, "What it does not say" after V1).** The conventions ask that the place stating a bound in K say that it is empty for a person *under a generic prior*. R1 and R3 say so; V1(c) does not.

Old: "The bound of (c) contains K₀, and for a person it is as empty as R1."

New: "The bound of (c) contains K₀, and for a person under a generic prior, with K₀ of the order of 10⁹ bits, it is as empty as R1."

**Finding 4 (NIT; Section 3.6).** r counts runs one subsection after r was the rate of recorded disagreement in V1(a). This is allowed, but R avoids the clash and agrees with Remark 5.8 of the proof file.

Old: "With q = 1/L in a closed system it has the price of R1: r runs take at most r questions in expectation and have a summed divergence of at most L·K ln 2 in expectation (Corollary 10.2)."

New: "With q = 1/L in a closed system it has the price of R1: R runs take at most R questions in expectation and have a summed divergence of at most L·K ln 2 in expectation (Corollary 10.2)."

## 3. Length

No finding of the referees asked for the following passages. Each could go back to a pointer to the proof file without loss for the reader. I do not ask for any of them to be cut, and none is a definition, a hypothesis or a "What it does not say".

* Section 3.4, "What it does not say" after R3, last sentence: "At θ = 0.1 an excess failure of 0.1 would take 7·10¹⁰ answers of a deterministic human (Section 9.1)." The convention needs only the sentence before it ("for a person under a generic prior … it is empty"). Section 9.1 gives the same count, and Section 3.1 already gives one worked count. It could become "(Section 9.1 gives the count.)".
* Section 3.5, the printed proof of V1(a) and (b): the sentences from "The asked call is uniform among L" to "the bound with r̂ is a Chernoff bound for the m rounds", and in (b) "the differences of the single rounds are independent with values in {−1, 0, 1} and mean Δ(B)". The referee of the mathematics had found the earlier, shorter proofs of (a) and (b) complete and correct; only (c) was asked for (F5). The additions are short and make the printed proof self-contained, so I would keep them, with finding 2.
* Section 3.3, the last sentence of "What it does not say" ("When the deployed run does enter X₀ unasked, … (see Theorem N1)"). Reader F13(b) asked for the sentence before it only. This one restates N1.

The other additions were each asked for by a finding: F5, F9, F16, F21, F24 and F25 of the referee of the mathematics; F11, F13, F16, F18, F20 and F28 of the reader, and his Parts A, E and G; F14, F16 and F20 of the consistency report; Section 3 of the references report; and the lead's conventions.

## 4. What I did not check

* I did not re-check the unchanged sentences of these sections (for example the printed proofs of R1 and R3, the bullets on the last round and on a new round at every call, Theorem 9.2 and Proposition 9.3, Corollary 13.2), apart from comparing their pointers.
* I did not re-derive the numbered statements of `proofs/rehearsal-core.md` that the new sentences rest on. I compared the sentences with their statements, and I re-derived only the steps that the note now prints (V1(a) to (c), R7, R7 in bits, the reading of N8, the arithmetic).
* I did not check Theorem 6.1 (N8) of `proofs/assumptions.md`, Corollary 3.2′ beyond its statement and its two-line proof, or Remark 3.2a beyond recomputing its example (i).
* I opened no source of the literature and did not read the researcher's notes, only the digest. The sentences on Li and Zhang, Ross, Gordon and Bagnell, Christiano, Solomonoff (2008), Hutter (2003), Azuma and Hoeffding rest on `references.md` and on Section 17 of the proof file. No sentence that the editor changed depends on a source in a way that a reading would settle.
* My script checks examples and elementary inequalities, exactly but on small cases only. It proves nothing beyond the cases computed. Blocks B and C are in floating point; blocks A, D (first part), E and F are in fractions.
* I did not check the files of other parts that these sections cite (`shift-abstain.md` for S5, `property-batch.md` for Section 8.7, `assumptions.md` for Section 9.1), beyond reading the assembled text that the pointers name.
* I did not read the editor's notes to the lead after the line "---" beyond item 4 (the count of binary strings, which block H confirms). They are not part of the note.
