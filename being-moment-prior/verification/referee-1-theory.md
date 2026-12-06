# Referee report 1: theory

Scope: `note.md` as of 6 December 2026, Sections 1 to 7, the quantitative claims of Sections 10.1 to 10.4, and items 1–6 and 8 of "Answers in brief". Section 8's tables, Section 9 and item 7 of the brief were not checked. Line numbers refer to `note.md`.

## Verdict

The numbered results are correct. I found no counterexample to Lemma A, Theorems 1–8, Propositions 9–10 or the SSA formula of Section 7, and every use of domination and of universality that I checked is legitimate. Two proofs need a repair that does not change the statements: the variant μ^c is defined through a claim that is false as written ("Λ{h} is lower semicomputable for completed h"), and Theorem 8(a) is stated for worlds with a full k-th doubling while the note applies it to worlds that end inside that doubling. The mistakes are in the prose around the theorems. Two remarks in Section 10 are false as written (10.1 "every pointer weight is multiplied by the same constant"; 10.2 "its members have nearly equal weights"), and five reading bullets or brief items say more than is proved. The numbers I recomputed (Section 7 table, the code lengths in 6.3, the shares in 10.4, the Table G figures quoted in Section 3) all reproduce.

## Findings

**1. Section 10.2, second bullet (line 434). ERROR (in a remark; no theorem depends on it).**

Quoted: "If a population occupies ranks n₀ + 1 to n₀ + L with L ≤ n₀, its members have nearly equal weights, and its total weight is proportional to its size. Inside such a population the fraction is close to uniform, as SSA has it".

This holds in the three codes of Section 8. It does not follow from Lemma A(c) for m, and it is false in general, for three separate reasons.

* Lemma A(c) bounds the *number* of exceptional ranks in a doubling, not their mass. In a clock world the single rank 2^k has σ(♦^(2^k)) ≥ c₀·m(2^k) ≥ c·m(k), a constant fraction of the whole doubling's pointer mass (this is the second half of the proof of Lemma A(b)). A population that occupies the whole k-th doubling (n₀ = 2^k − 1, L = n₀ + 1; or L = n₀ if one drops the last rank) therefore gives its first member a constant share of its total, against 1/L under SSA.
* If L ≪ n₀, the population is less than a fraction 2^(−j) of its doubling, so Lemma A(c) allows every member to be exceptional. Example: n₀ = 2^k. The map (k, i) ↦ 2^k + i is computable and injective for 1 ≤ i < 2^k, so m(2^k + i) = Θ(m(k, i)) ≥ c·m(k)·m(i). The weights inside the population then fall off like m(i | k), which is the "first of its world" pattern, not a uniform one.
* In a world with content, Theorem 1 with a test τ gives every recognisable population a second component: σ(x) ≥ c_τ·m(rank of x within the population). Its total is about 2^(−K(τ))·m[1..L], against about (L/n₀)·m(⌊log n₀⌋) for the counting component. The class component dominates when K(τ) is below about log(n₀/L) + K(⌊log n₀⌋), and it is log-early, not uniform. Section 10.1 of the note says exactly this ("a being-moment has weight from every simple class in which it is early"), so 10.1 and 10.2 contradict each other as written.

Suggested fix: state the claim for the codes only, and for μ say: "the counting component is, for most start ranks n₀ and at coarse scale, proportional to size; there are in addition atoms at simple ranks, and a component c_τ·m(rank within the population) for each computable test τ that picks out the population. Which dominates depends on K(τ) against log(n₀/L) + K(log n₀)." The sentence that follows ("no Doomsday shift for the population") is correct: it is (P1).

**2. Section 10.1, first paragraph (line 421). ERROR (in a remark; the Θ-statements survive).**

Quoted: "If instead the pointer has to recognise beings, every pointer weight is multiplied by the same constant 2^(−K(recogniser)), and nothing in the normalised prior changes."

Let R be the computable recogniser, σ′ the stopping probability on the unmarked history and σ the one on the marked history. What universality gives is

2^(−K(R) − c)·σ(x) ≤ σ′(x) ≤ C·σ(x),

with C independent of R (a pointer on the marked history can delete the marks). The factor is not the same for all x. A pointer that does not need R ("stop after t symbols", "stop after the symbols 1101") keeps its weight; "the n-th being" loses up to K(R) bits. The normalised prior therefore changes by up to a factor 2^(K(R) + c) between being-moments. Given that the note's conclusion turns on about 10 bits, this is not negligible.

Suggested fix: "the pointer weights change by a factor between 2^(−K(recogniser) − c) and C, not the same for all being-moments; every statement of this note that holds up to constants holds with new constants."

**3. Section 1, definition of μ^c (line 95), and proof of Theorem 3, μ^c bullet (line 168). GAP.**

Quoted: "Λ{h} is lower semicomputable for completed h (run W until it halts)".

"Completed" is a property of the run, not of the history: the same finite h is written by runs that halt and by runs that loop silently, and every finite string is written by some halting run of a universal W. The function h ↦ Λ{h} on finite histories is not lower semicomputable. Proof: let H(j) be the number of programs of length ≤ j on which U halts. A monotone machine that reads j with U and writes one ♦ each time a further such program halts writes ♦^H(j) and never halts, so Λ{♦^H(j)} ≥ c·m(j). If Λ{·} were lower semicomputable it would be a semimeasure on strings and so at most C·m(H(j)) ≤ 2^(−j + O(log j)), because K(H(j)) ≥ j − 2·log j − c.

The distinction is needed, not cosmetic. If μ^c gave the whole history to the pointer whenever the history is finite, rank H(j) would get weight at least c·m(j) (world ♦^H(j), pointer "the last one"), and the upper bound of Theorem 3 would fail. The same example shows that the limit pointers of line 299 break Theorem 3, which is worth saying there.

Suggested fix. Define Λ^halt{h} as the probability that W halts having written h; this is lower semicomputable in h. Define μ^c on runs: σ^c if W halts, σ otherwise. The unnormalised weight of rank n is then

Σ_h Λ^halt{h}·σ^c_h(n) + ∫_{W does not halt} σ(h⟨n⟩)·1[N ≥ n] dω.

The first term is lower semicomputable in n with total at most 1; the second is at most Σ_{x of rank n} M(x)σ(x). Both are at most C·m(n). The normaliser lies between c·Z and 1. With this the μ^c claims of Theorems 3, 7, 8 and Proposition 10 are correct. The definition of universality of W (line 64) should add "and W halts on sω exactly when W′ halts on ω"; otherwise completed worlds are not guaranteed the prior mass that Section 6.4 presupposes.

**4. Theorem 8(a) (lines 253–255), Theorem 4(b), (c) (lines 176–177); used at lines 37 and 309. GAP.**

The hypothesis "at least 2^(k+1) − 1 being-moments" excludes the worlds the cap is meant for. Line 309 applies Theorem 8 to "a closed world that ends in the present doubling k", which has N < 2^(k+1). Line 37 says "between any two worlds".

Missing step: for every h with N(h) ≥ 2^k, with D_k(h) the pointer mass of the ranks of the k-th doubling that exist,

D_k(h) ≥ σ(h⟨2^k⟩) ≥ c₀·m(2^k) ≥ c·m(k),

by Theorem 1 and the proof of Lemma A(b). So Theorems 4(b), 4(c) and 8(a) hold for N(h) ≥ 2^k, also with σ^c. Line 37 should read "between any two worlds with at least 2^k beings". (In the codes of Section 8, which have no atom at 2^k, a clock world that ends early in a doubling has a far smaller D_k than one with the full doubling; under m the two differ by at most a constant factor. The code tables can therefore show an effect here that the theorem excludes.)

**5. "Answers in brief", item 5, bullets "Where a shift can come from" and "The last being" (lines 38–39), and item 8 (line 46). UNCLEAR.**

Two points.

* "Only from pointers that use the world's total N" is not proved. What is proved is the necessary condition of Section 6.1: candidate pasts in which the being-moment is cheaper and the future shorter. The worlds in the proof of Proposition 10 are an example where the pointer does not use the total: it stops at the rank the world wrote down, and it has the same weight in 1^n 0 ♦^b for every b ≥ n, including b = ∞. Under μ the posterior on N given rank n has an atom of size at least c·m(n, N)/m(n) at every N, so a constant at every N simply related to n and at N = ∞, not specially at N = n.
* The list is headed "Under μ", and item 1 defines pointers as stopping rules. For those, "a world that halts" makes nothing available: a stopping pointer cannot detect the end. In the halting clock world ♦^n the last being has σ = Θ(m(n)) (Theorem 4(a)), so "live in a world of exactly n beings and be pointed at as its last" costs 2·K(n) bits under μ. It costs K(n) only under μ^c, or in a world that announces n. The constant share of the last half (Proposition 9) is likewise a statement about μ^c or about announcing worlds.

Suggested fix: say "under the variant μ^c, in which the pointer is given a completed history, or in worlds whose past fixes their total", and replace "Only from" by "In clock worlds, only from; in general, from any feature of the past that makes the being-moment cheap and goes with a short future".

**6. Section 6.2, remark after Theorem 7 (line 249). UNCLEAR.**

Quoted: "If the prior gives N = n and N = z probability 1/2 each … Under μ it is at least c/2."

Theorem 7 is proved for the universal Λ; its constant comes from domination of the rank law of that Λ. For a two-point world prior the constant is not uniform. If both worlds are clock worlds the posterior is exactly 1/2, by (P1). If the N = n world makes its n-th being cheap (say 1^n 0 ♦^n) and the other is ♦^z, the posterior of N = z is at most C·m(n), which is not bounded below over n. What is true for every pair is that the posterior does not depend on what the larger world does after its n-th being, so for fixed n it does not tend to 0 as z grows.

Suggested fix: "Under μ, with two clock worlds, it is 1/2 whatever z is."

**7. Theorem 3 (line 160) and brief item 4 (line 31). UNCLEAR.**

Quoted: "tends to 0 more slowly than every computable function"; "decays more slowly than every computable function of ε that tends to 0".

Lemma A(e) and Theorem 5(c) need f non-increasing, and the wording drops it. Without monotonicity the claim is false. Let Ω = Σ_j m(j) and Ω_t its approximation at stage t. Let q_k be a program of length at most k + 2·log k + c that contains the first k bits of Ω, waits for the first stage t_k at which Ω_t reaches them, computes a_k = 1 + the largest output seen so far, runs a_k more steps and halts. Fix a dovetailed run of U on all programs in which at most one program halts per stage. Put f(n) = 1/(|q| + 1) if a program q halts at exactly stage n, and 1/n otherwise. Then f is computable, positive, rational and tends to 0, but at the halting stage n_k ≥ a_k of q_k, f(n_k) ≥ 1/(k + 2·log k + c + 1) while T(n_k) ≤ Ω − Ω_(t_k) ≤ 2^(−k).

Suggested fix: add "non-increasing" in both places.

**8. Reading of Theorem 4(b), second bullet (line 184). UNCLEAR.**

Quoted: "The earlier doublings hold more, not less."

The k-th doubling holds Θ(m(k)), and m is not monotone (line 127 says so). For K = 2^20 the last doubling holds far more than doubling K − 1. What is true: the earlier doublings together hold more; and for all but a set of K of small density, m(K) ≤ t/K.

Suggested fix: "The earlier doublings together hold almost all of it; one by one they usually, not always, hold more."

**9. SSA and SIA as comparison rules (lines 99–100, 151), brief item 6 (line 41). UNCLEAR.**

* SSA as defined ("each of its N beings has probability 1/N") is undefined on {N = ∞}, which has positive Λ-mass by the note's own Theorem 3. It needs "given 1 ≤ N < ∞".
* Under the universal Λ, SIA is never normalisable, not only "when the expected total is infinite": Λ(N = n) ≥ c·m(n) and Σ n·m(n) = ∞ by Lemma A(d). Line 151 could say so.
* Brief item 6 says "SIA cannot be normalised because the expected number of beings is infinite" without the condition ε ≤ 1/2 that line 317 states correctly. For ε > 1/2 the expectation is finite (it is 1/(2ε − 1): 5 at ε = 0.6, 1.25 at ε = 0.9) and SIA is a proper prior.

**10. Section 1, line 86. MINOR.** "By (P2), 0 < Z ≤ 1." (P2) gives Z ≤ 1 only. Z > 0 needs Theorem 1 and Λ(N ≥ 1) > 0: Z ≥ c₀·m(1)·Λ(N ≥ 1). The same bound S(h) ≥ c₀·m(1) is what makes μ̄ well defined; say so at line 94.

**11. Section 6.1, last paragraph (line 237). MINOR.** "If the visible past determines the future" never happens under the universal Λ: M(xy) > 0 for every finite y, so Λ(· | x ⊑ h) is never a point mass. The case exists for a single world program, or for a non-universal world prior as in Section 7. Say which is meant.

**12. Section 6.1, μ̄ bullet (line 229). MINOR.** "S(x) is close to 1 once the past holds most of the pointer mass that a world can have." S(h) ≤ 1 does not make sup S close to 1. The exact statement: the factor lies between S(x)/S⁺(x) and S⁺(x)/S(x), where S⁺(x) is the supremum of S(h) over h ⊒ x.

**13. Code lengths quoted as K (lines 37, 266–268; brief lines 27, 32). MINOR.**

* "K(k) is about 10 to 12 bits" for k = 36: these are the lengths of 36 in the three Elias codes (I confirm 11, 10, 12). They bound K(36) from above up to the constant of U; K(36) itself is not determined. Line 454 says this; line 37 does not.
* Line 268: "of the order of 2^(2^80)". The delta length of k reaches 96 bits at k = 2^83 and the omega length at k = 2^82 (they are 93 and 94 at k = 2^80).
* The brief's ranges "1.3·10^−4 to 5·10^−4", "5 to 8 per cent" and "47 to 49" bits cover the delta and omega codes only. The gamma code gives 1.1·10^−11, 0.91 and 73. Say "in the delta and omega codes".

**14. Section 10.3, second bullet (line 443). MINOR.** "Each doubling of cumulative experience counts about equally, with a slow decline." The share of doubling k is Θ(m(k)), about 1/(k·log k ⋯). Between k = 37 and k = 132 it falls by a factor 4 in the omega code and 16 in the delta code. The measure of a period is the sum of m(k) over the doublings it spans, not their number.

**15. Section 6.4, last paragraph (line 309). MINOR.** "If pointers that use the total cost 11 bits more than counting, the shift is gone." By the note's own formula the factor is then about 1 + (c_N/c_f)·2^(K(k)) = 2. Table values agree: 3.0 and 1.5 at ten extra bits. "Is down to a factor of about 2" is accurate.

**16. Proposition 10 and its bullets (lines 301–307). MINOR.**

* "The same holds for μ̄ and μ^c" has no proof. The step: for the world 1^n 0 ♦^n, σ^c ≥ c·σ ≥ c·c′ if the run halts and σ ≥ c′ if not; the denominators come from Theorem 3 for the variants; for μ̄ use c₀·m(1) ≤ S ≤ 1.
* "Constants on totals simply related to n" does not follow from Propositions 9, 10 and Theorem 7. It follows from Theorem 5(b) and Theorem 3: for computable g, Z·μ(rank = n, N = g(n)) ≥ c·m(n, g(n)) ≥ c_g·m(n).
* "Proposition 10 does not survive conditioning on that" is asserted, not proved.

**17. Section 10.1, displayed bound (line 425). MINOR.** σ(x) ≥ 2^(−K(τ) − c)·m(…) with c independent of τ does not follow from Theorem 1 as stated, which gives an unspecified c_τ. It follows by applying universality of P once, to the pointer machine that first reads a self-delimiting program for τ and then behaves as P_τ.

**18. Formulas at small arguments, and notation. MINOR.**

* Line 266: "K(k) ≤ log k + 2·log log k + c" is undefined at k ≤ 1; write log(1 + log k), for k ≥ 1.
* Line 184: "c/(K·log² K)" divides by 0 at K = 1; Lemma A(d) gives c/(K·(1 + log K)²).
* Line 203: f(t) = 1/log log log t is neither rational-valued nor defined for small t, as Theorem 5(c) requires; use 1/(1 + ⌊log(1 + ⌊log(1 + ⌊log t⌋)⌋)⌋).
* Line 31: "Under SSA it is ε" should be "at most ε".
* Lines 183–184 use K for the index of the last doubling; K is prefix complexity everywhere else.

**19. Unsupported phrases. MINOR.**

* Line 30: "Most of this comes from small worlds." Nothing in Theorem 5 shows it; it is machine-dependent.
* Line 137: "the n-th being is as cheap to point at in a world of 10^40 beings as in a world of n." Theorem 1 gives the same *floor* in both. The weights are equal in clock worlds under μ; under μ^c the n-th being of a completed world of n is cheaper by up to K(n) bits (Proposition 9).

## Checked and found correct

* **Histories, Λ, M (Section 1).** Well posed. Singletons of finite histories, {N ≥ n}, {N = b}, {N = ∞} are measurable in the σ-algebra of the cylinders {x ⊑ h}. M is lower semicomputable.
* **Universality of W and of P.** Standard constructions; every machine simulated in the proofs (P_τ, the ♦-forever machine, W′ of Theorem 5(b) and (c), the pointer of 5(b), the machines of Proposition 9) fits the model of Section 1.
* **(P1).** A run that halts having read exactly x is the same run on every h ⊒ x.
* **(P2).** For fixed (ρ, h) the run halts at most once.
* **(P3).** Enumerate program prefixes and step counts.
* **μ and its product formula.** Independence of ω and ρ, plus (P1). Z = E_Λ[S] by Tonelli.
* **μ̄.** Well defined because S(h) ≥ c₀·m(1) when N(h) ≥ 1.
* **σ^c_h(n) ≥ c·σ(h⟨n⟩).** Simulate the stopping pointer on the given h and loop on a request past the end; the domain is prefix-free for fixed h.
* **Lemma A(a).** Taken as known.
* **Lemma A(b).** Σ_k B_k = Σ_{n ≥ 1} m(n) ≤ 1; the semimeasure concentrated on powers of 2 is lower semicomputable. Holds at k = 0.
* **Lemma A(c).** The function sums to Σ_k 2^k·2^(−k)·m(k) ≤ 1. The count is a pigeonhole argument and is trivially true for j > k.
* **Lemma A(d).** Kraft; the delta length is ⌊log n⌋ + 2⌊log(⌊log n⌋ + 1)⌋ + 1 ≤ log n + 2·log(1 + log n) + 1.
* **Lemma A(e).** ν is computable, non-negative, sums to 1, and has tail f(n)/f(1). Correct with "non-increasing" (see finding 7).
* **Lemma A(f).** Both functions are lower semicomputable with total at most 1; (n, n) is computable from n.
* **Theorem 1.** P_τ halts having read exactly x and stops there with probability exactly m(j), for total computable τ.
* **Theorem 2(a)–(d).** Immediate. (c) covers N = ∞. (b) is true for every integer j.
* **Theorem 3, for μ and μ̄.** The lower bound is Theorem 1. The upper bound: a sum over a computably enumerable set of products of lower semicomputable functions, with total Z ≤ 1. For μ̄ the weights change by a factor in [1, 1/(c₀·m(1))]. For μ^c see finding 3.
* **Theorem 4(a)–(c).** (a): n ↦ σ(♦^n) is lower semicomputable with total at most 1 by (P2) on ♦^∞. (c): the average is at most Z·μ(rank in the doubling), under either reading of "average".
* **Reading of Theorem 4(b).** The SSA shares and the counting argument "at most K/t of the k ≤ K have m(k) > t/K" are right. See finding 8 for the last sentence.
* **Theorem 5(a)–(c).** (b): Λ{1^a 0 ♦^b} ≥ c·m(a, b) and the pointer has σ′ = 1 at the a-th being; Z ≤ 1 gives the bound for μ. (c): N ≥ 1/ε exactly when N ≥ ⌈1/ε⌉. All three also hold for μ̄ and μ^c.
* **Theorem 6.** Exact, for every world prior and every stopping pointer with Z > 0. The μ̄ version: the ratio of two integrals of 1/S, with S(x) ≤ S(h) ≤ 1 on {h ⊒ x}.
* **Mixture formula of Section 6.1.** Total probability.
* **Theorem 7.** Ratio of the Theorem 1 lower bound to the Theorem 3 upper bound; correct for μ, μ̄ and (after finding 3) μ^c. The SSA value n/(n + z) is right.
* **Theorem 8(a)–(c).** (a): Theorem 4(c) and the coding theorem. (b): 1/(c₀·m(n)). (c): Theorem 2(b) with exponent k − j, then Lemma A(c). All three hold with σ^c for completed runs, since Σ_n σ^c_h(n) ≤ 1 and σ^c ≥ c·σ.
* **Reading of Theorem 8.** Likelihood of the evidence for world h is D_k(h); SSA's D_k = 2^k/N. Code lengths of 36 are 11, 10, 12; of 1.17·10^11 are 73, 47, 49. log₂ 10^29 = 96.3; log₂(10^40/2·10^11) = 95.3.
* **Proposition 9.** Upper bound by conditional domination (σ^c is jointly lower semicomputable with total at most 1 for each N). Lower bound by universality of P^c applied to "compute N, run U(· | N)". The three lower bounds are each conditional semimeasures. The stopping-pointer version holds for the world code(N)♦^N, upper bound included.
* **Table of Section 6.4.** Correct for clock worlds. The first column's "Θ(m(k))" holds for every N in the k-th doubling: the last half always contains 2^k and lies in doublings k − 1 and k.
* **Proposition 10, for μ.** Theorem 5(b), Lemma A(f), Theorem 3.
* **Section 7.** The SSA formula is right: P(G = g | generation g) = [1/(2^(g+1) − 1)] / Σ_{j ≥ 0} (1 − ε)^j/(2^(g+j+1) − 1). The limit is 1/Σ_j ((1 − ε)/2)^j = (1 + ε)/2. Generation 10 gives 0.51397, 0.55008, 0.75005 for ε = 1/36, 1/10, 1/2. Under μ_ε the value is ε by Theorem 6. Under SIA the conditional value is ε (a ratio of finite weights), and the expectation is infinite exactly for ε ≤ 1/2.
* **Section 3, Table G figures.** Recomputed: weight ratio 10^24 to 10^12 is 1.00000 (gamma), 1.00415 (omega), 1.01372 (delta); at most 2 against a world of one being.
* **Section 10.2, first sentence.** Lemma A(c) does give "all but a fraction 2^(−j) agree up to 2^(j + c)", and the three code lengths are constant on each doubling.
* **Section 10.4.** From 1.17·10^11 to 10^40 is 96.1 doublings. Share of the ranks above 1.17·10^11 in a clock world of 10^40: 0.778% (omega), 2.099% (delta).
* **Brief items 1, 2, 3.** Say no more than Section 1 and Theorems 1–4, apart from the gamma omission (finding 13).
* **Brief item 4.** Matches Theorem 5 apart from findings 7, 18 and 19.
* **Brief item 5, first four bullets.** Match Theorems 6, 2, 7, 8, apart from finding 4.
* **Brief item 8.** Consistent with the theorems if "bounded shift" is read as "at most K(k) + c bits for the doubling, K(n) + c for the exact rank" and "pointers that use a world's end" as in finding 5.

## Counterexample attempts

All of these failed unless marked otherwise.

* **Theorem 1.** Being-moments x = 0^L ♦ with L huge: σ ≥ c₀·m(1) for all of them. No conflict with (P2), which is per history, nor with Z ≤ 1, which weights by M.
* **Theorem 3, upper bound.** Worlds that flag their n-th being so that it costs a constant: such a world must contain n, so their total Λ-mass is O(m(n)).
* **Theorem 3 for μ^c.** Fails if "completed" is read as "finite": ♦^H(j) with the pointer "the last one" (finding 3). Holds with "W halts".
* **Theorem 4(a).** Looked for a pointer whose weights on ♦^n beat m(n) by using program bits; the weights form a lower semicomputable semimeasure in n, so none exists.
* **Theorem 5(b), (c).** Edge cases a = b = 1 and ε = 1.
* **Theorem 6.** Fails for μ^c (completed clock worlds: the posterior on N given ♦^n is proportional to Λ^halt{♦^N}·m(n | N)); the note does not claim it there.
* **Theorem 7.** Sets A of infinite worlds in which rank n is hard to reach: the floor of Theorem 1 prevents it. Two-point world priors do break the remark at line 249 (finding 6), not the theorem.
* **Theorem 8(a).** Worlds with an incomplete k-th doubling, hoping for D_k ≪ m(k): the rank 2^k alone carries c·m(k) (finding 4). In the codes of Section 8 the attempt succeeds, because they have no atom at 2^k.
* **Theorem 8(b), (c).** j > k, k = 0, n = 1.
* **Proposition 9.** N = 1, and n > N (discarded outputs do not affect the Θ).
* **Proposition 10.** Checked that under μ the mass at N = n comes from worlds that write n down, not from "the last being" of a clock world, which costs 2·K(n) (finding 5). The statement stands.
* **Lemma A(e).** Non-monotone f: a counterexample exists (finding 7). The lemma as stated excludes it.
* **Section 7.** Direct enumeration at g = 0, ε = 1/2 gives 0.824, as the formula does. ε > 1/2 breaks the brief's SIA sentence (finding 9), not Section 7.
* **Section 10.2.** n₀ = 2^k succeeds (finding 1).
