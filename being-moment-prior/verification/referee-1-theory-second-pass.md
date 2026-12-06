# Referee report 1, second pass: theory

Scope: `note.md` as revised on 6 December 2026 (572 lines). Sections 1 to 7, 10.1 to 10.4, and items 1–6 and 8 of "Answers in brief". Two things were checked: (A) the new look-ahead pointer class and everything claimed for it, and (B) the repairs to the 19 findings of `referee-1-theory.md`. Section 8's tables, Section 9 and item 7 of the brief were not checked. Line numbers refer to the revised `note.md`.

## Verdict

The look-ahead extension is sound where it is stated as a theorem. σ^L is well defined, q(y, n) is lower semicomputable, the Theorem 3 upper bound for μ^L goes through, the Θ(m(n | N)) of Proposition 9 is right for ♦^N 0 0 0 ⋯, and Theorems 1, 2, 5, 7, 8 and Proposition 10 carry over as claimed. I could not break any of them. Two new prose claims built on them are false as written. The description of how the weight of a rank depends on the total in a closed world (line 315) misses a pointer that every universal class contains, and is off by an unbounded factor. The look-ahead bullet of Section 7 (line 354) claims that the cap can be reached in the doubling world, and it cannot in the regime the note tabulates: the odds there are bounded by a machine constant, and in the note's own three-mode language they come out at SSA's value. The list "Which worlds are closed?" is correct as a list of existence statements, but "closed" has a price that is unbounded over worlds. Of the 19 first-pass findings, 17 are resolved. Finding 5 is partly resolved (the rewritten line 40 has a new overstatement) and finding 15 is resolved up to a wording point.

## Findings

**1. Section 6.4, paragraph after the table (line 315). ERROR (in a summary paragraph; Proposition 9 and Theorem 8 are unaffected).**

Quoted: "for a rank with no simple relation to N it is not much more. As a function of the total N it falls like 1/N, as under SSA, while N is below about n·2^(K(k)), and beyond that it stays at the counting weight. So in closed worlds the Doomsday argument holds as SSA states it up to a factor of 2^(K(k) + c) between the totals".

The lower bound max{m(n), 1/N} is right. The claim that the weight is "not much more" is not. Write k = ⌊log n⌋ and d = ⌊log N⌋ − k, the number of doublings between the rank and the end. Then for all 1 ≤ n ≤ N

m(n | N) ≥ c·2^(−k)·m(d).

Proof: ν(n | N) = 2^(−⌊log n⌋)·m(⌊log N⌋ − ⌊log n⌋) is lower semicomputable, and for fixed N the ranks of each doubling k′ ≤ ⌊log N⌋ contribute at most m(⌊log N⌋ − k′), so Σ_n ν(n | N) ≤ Σ_d m(d) ≤ 1. In words: "the being-moment d doublings before the end, with its place in that doubling written in k raw bits". Every rank has this relation to N, at a price of K(d) bits.

Consequences.

* For generic n and N the weight is of the order of 2^(−k)·max{m(k), 2^(−d), m(d)}, not 2^(−k)·max{m(k), 2^(−d)}. The two differ by an unbounded factor: at d ≈ K(k) the ratio is about 2^(K(k) − K(K(k))), which for typical k grows roughly like k/log k.
* As a function of N the weight falls like 1/N only for the first few doublings above n (while 2^(−d) ≥ m(d)). After that it falls like m(log(N/n)), about 1/(d·log² d), and meets the counting weight where m(d) drops to m(k): for typical k around d ≈ k or later, that is N ≈ n², not N ≈ n·2^(K(k)).
* Between two closed worlds of totals n·2^(d₁) < n·2^(d₂) the factor is about 2^(K(d₂) − K(d₁)) once d₁ exceeds a few, not 2^(d₂ − d₁). So "holds as SSA states it" is true only for totals within a few doublings of the rank.
* In the codes, at the same price as the uniform mode, for n = 1.17·10^11: at N = 2^12·n the counting and uniform weights are both 2^(−13)/2^36 in the omega code, and this pointer has 2^(−7)/2^36, 64 times more. In the delta code at N = 2^10·n it is 8 times more. The three-mode language of Section 8 does not contain this mode, so its "closed" rows are affected for N₂ between about 100n and n² (I did not check those tables).

Suggested fix: "In a closed clock world the weight of rank n is at least of the order of max{m(n), 1/N, m(d)/n}, where d is the number of doublings from n to N. As a function of N it falls like 1/N for the first few doublings, then like m(d), and reaches the counting weight around N = n² or later. The factor between two closed worlds is at most 2^(K(k) + c) (Theorem 8)."

**2. Section 7, bullet "With look-ahead or completed-history pointers" (line 354), and brief item 6 (line 43). ERROR (in a bullet; the upper bound from Theorem 8(c) is correct).**

Quoted: "By Proposition 9 they can be that large up to constants, if the pointers that use the end are cheap. … So with these pointers the answer lies between ε and nearly 1".

Let a_d be the pointer weight of a rank n of generation g in the world that ends after generation g + d (end readable). The posterior odds that generation g is the last are

a₀ / Σ_{d ≥ 1} (1 − ε)^d·a_d.

The total N_g = 2^(g+1) − 1 is computable from N_(g+d) and d, so a_d ≥ c·m(d)·m(n | N_g) ≥ c′·m(d)·a₀, by Proposition 9. With d = 1 this gives, for every member of every generation,

odds ≤ C/(1 − ε),

with C a constant of the machines. The world that ends one generation later gives the rank nearly the same weight, exactly as under SSA. So:

* the odds are at most min{2^(j + K(g) + c)·ε/(1 − ε), C/(1 − ε)};
* the Theorem 8(c) bound is reached up to constants only when ε·2^(K(g)) is at most of order 1. The note's three values of ε at g = 36 are far outside that (ε·2^11 = 57, 205, 1024);
* "nearly 1" is not supported. For a typical member with cheap end pointers the odds are of the order of min{1, ε·2^(K(g))}.

Check in the note's three-mode language, omega code, g = 36, mode price 1 bit: the probability that one's generation is the last is 0.510, 0.549, 0.750 for ε = 1/36, 1/10, 1/2. These are SSA's values (0.514, 0.550, 0.750), not more. With 10 bits it is 0.114, 0.290, 0.682; with 20 bits it is ε.

Suggested fix: "By Theorem 8(c) the odds are at most 2^(j + K(g) + c)·ε/(1 − ε). They are also at most C/(1 − ε) for every member, because the world that ends one generation later gives the rank a comparable weight. With cheap end pointers the answer is of order 1 when ε is above m(g) (SSA's value, in the three-mode language of Section 8), and about ε·2^(K(g)) when ε is below it. So with these pointers the answer lies between the physical chance and a constant of the machines." Brief item 6 should say the same in a clause.

Also specify what the doubling world writes after it ends. Look-ahead pointers see the end only if the history goes on (0 0 0 ⋯); if the world halts, only completed-history pointers do.

**3. Theorem 4 for look-ahead pointers (line 194), table of Section 6.4, "open" column (lines 310–313). GAP.**

The note states Theorem 4(a) for look-ahead pointers only "in the infinite clock world". The "open" column of the table needs it in every open clock world, which for look-ahead pointers includes the finite history ♦^N after which the world is silent.

Missing step: σ^L_h(n) is a sum over the prefixes of h, so it is non-decreasing in h under ⊑. Hence σ^L_(♦^N)(n) ≤ σ^L_(♦^∞)(n) ≤ C·m(n). With the floor, (a) and the first clause of (b) hold for look-ahead pointers in every history that consists of ♦ only, finite or infinite. Only the last clause of (b) fails, and in these worlds only by a bounded factor.

Related: line 182 defines a clock world as a history "that consists of ♦ only". Proposition 9 (line 296), line 321 and the table call ♦^N 0 0 0 ⋯ a clock world. Define "a clock world with a visible end" or widen the definition.

Line 101 promises to say for each result whether it holds for μ^c. Theorem 4 is not addressed for σ^c: (c) holds; (a) and (b) do not in completed worlds (Proposition 9).

**4. "Which worlds are closed?" (lines 320–322), line 332, brief item 5 (line 40). UNCLEAR.**

Quoted: "Every world with finitely many being-moments and a history that goes on is closed."

The items of the list are correct as existence statements. Three qualifications are missing.

* *The price is unbounded over worlds.* The pointer costs K(g) + c for some g above the longest gap. Let V_j read j, run all programs of length at most j in parallel, and write one 0 per step and one ♦ each time a program halts. Its history has H(j) being-moments and then 0 for ever, and Λ gives it at least c·m(j). By Theorem 3 for μ^L, rank H(j) has total weight at most C·m(H(j)) ≤ 2^(−j + O(log j)). So in this world the last being-moment costs every look-ahead pointer at least j − O(log j) bits, about what counting to it costs. The world's being-moments stop and its history shows it, and it is not closed in any useful sense. "There are large g that are very simple" is true for gaps of ordinary size only.
* *The first gap counts.* "g is larger than every earlier gap between being-moments" must include the stretch before the first being-moment. Otherwise the first quiet stretch comes before any being-moment and the pointer points at nothing.
* *The pointer does not know that the world ended.* It points at the last being-moment before the first quiet stretch of length g in every world that has one, also in worlds where being-moments resume. What look-ahead pointers favour is "a long quiet stretch follows the present doubling". Worlds that end are one case of that. Line 332 says this ("the last one before some signal"); the brief (line 40) does not.

Suggested fix: "is closed at the price K(g) + c, for the simplest g above its longest gap including the first; this price has no bound over worlds".

**5. Brief item 5 (line 40). UNCLEAR.**

Quoted: "So under look-ahead pointers there is a Doomsday shift, bounded by the cap, toward worlds that end in the present doubling. Under stopping pointers there is none."

* "There is a shift": what is proved is that the cap is reached up to constants between a world whose end is readable and an open one. The shift is 2^(K(k)) divided by the price of the end pointer, and it is a shift only if that exceeds 1. Item 8 says this correctly; item 5 does not.
* By finding 2 and Proposition 9, between a world that ends in the present doubling and one that ends in the next the factor is a constant, as under SSA. The large factor is against worlds that go on much longer.
* "Under stopping pointers there is none" contradicts the sentence before it and the bullet after it. There is none given the visible past. Given the rank alone there is the constant of Proposition 10, through worlds that announce their total.

Suggested fix: "So under look-ahead pointers there can be a Doomsday shift toward worlds whose being-moments visibly stop in the present doubling, of at most K(k) + c bits less the price of the pointer. Under stopping pointers there is none given the visible past."

**6. Section 1, "Other pointers" (lines 93–94), and Theorem 3, μ^L bullet (line 178). MINOR.**

* The displayed formula σ^L_h(n) = Σ over the prefixes y of h of q(y, n) omits the condition of the sentence before it. The sum is over the prefixes y with at least n being-moments, for n ≥ 1. The same restriction belongs in "Σ_y M(y)·q(y, n)" at line 178. The upper bound is unaffected: the unrestricted sum is still lower semicomputable and its total over n is the probability that Q halts, at most 1.
* Universality of Q is used but not defined; one sentence as for P.
* The constants now depend on Q and P^c as well as U, W, P (line 110).

**7. Brief item 4 (line 33). MINOR.** "Given a rank of at least 10^10 in a world of 10^40 beings, the chance that the rank is at most 1.17·10^11 is 5 to 8 per cent" is for pointers that count. Line 23 says items 2 to 4 hold for both kinds of pointer, and item 3 has the qualifier "with pointers that count". Add it here: in a world of 10^40 that is closed for look-ahead pointers the number is different.

**8. Section 6.4, last paragraph (line 344). MINOR.** "The shift is down to a factor of about 2, and it halves with each further bit." The factor is 1 + 2^(−extra bits): 2, 1.5, 1.25. The excess over 1 halves.

**9. After Theorem 4 (line 192). MINOR.** "The rank 2^k alone carries a constant fraction of what its whole doubling carries" is true in a clock world. In an arbitrary world the doubling can carry up to 1 and the rank 2^k only c·m(k).

**10. Section 1, lines 91 and 99. MINOR.** "Two wider classes" and the chain σ^c ≥ c·σ^L ≥ c′·σ suggest that μ^c is the widest prior. It is not: in runs that do not halt μ^c uses σ, so ♦^N 0 0 0 ⋯ is closed under μ^L and open under μ^c. Either say so, or let μ^c use σ^L in the runs that do not halt. The Theorem 3 bound survives that change: the second term is then at most Σ_y M(y)·q(y, n).

## First-pass findings

| # | first-pass finding | status | note |
|---|---|---|---|
| 1 | 10.2, "nearly equal weights" | resolved | lines 484–491 now separate the codes from m, name the atom at 2^k, the simple start rank and the class component, with the right threshold |
| 2 | 10.1, "the same constant" | resolved | line 469 |
| 3 | μ^c and "Λ{h} is lower semicomputable" | resolved | Λ^halt, μ^c on runs, halting-preserving universality (line 63), H(j) example (line 179), limit pointers (line 327) |
| 4 | Theorems 4 and 8, hypothesis N ≥ 2^(k+1) − 1 | resolved | now N ≥ 2^k with "the ranks that exist"; proof step given at line 190. See new finding 9 for one sentence |
| 5 | brief item 5: "Only from", μ against μ^c | partly | "Only" is gone and the last-being bullet is now right (lines 39, 41, 339–340). Line 40 has a new overstatement: new finding 5 |
| 6 | remark after Theorem 7 | resolved | line 271, clock worlds, exactly 1/2 by (P1) |
| 7 | "every computable function" | resolved | lines 170 and 32 |
| 8 | "the earlier doublings hold more" | resolved | lines 198–199, with J |
| 9 | SSA and SIA | resolved | lines 107, 161, 43 |
| 10 | Z > 0 | resolved | line 85; μ̄ at line 103 |
| 11 | "visible past determines the future" | resolved | line 259 |
| 12 | μ̄ factor | resolved | line 246, with S⁺(x) |
| 13 | code lengths against K, 2^(2^80), gamma | resolved | lines 37, 288–290, 28, 33 |
| 14 | 10.3, "about equally" | resolved | line 498 |
| 15 | "the shift is gone" | resolved up to wording | line 344; see new finding 8 |
| 16 | Proposition 10: variants, bullets | resolved | lines 337–342 |
| 17 | 10.1 bound uniform in τ | resolved | lines 473–475 |
| 18 | small arguments, notation | resolved | lines 199, 220, 288, 32 |
| 19 | two unsupported phrases | resolved | line 145 is now a statement about counting. Line 31 now refers to Section 9, which I did not check |

## Checked and found correct

* **σ^L (line 93).** Well defined by the sentence "if it has read at least n being-moments, it points at h⟨n⟩". A run that halts having read exactly y is the same run in every h ⊒ y, so q(y, n) depends on (y, n) only.
* **q is lower semicomputable.** Enumerate program prefixes and step counts, as for (P3).
* **(P2) for σ^L.** For fixed (ρ, h) the run halts at most once with one output.
* **σ^L_h(n) ≥ c·σ(h⟨n⟩).** Simulate the stopping pointer and output the rank of where it stops; the simulation has read exactly that many being-moments.
* **σ^c_h(n) ≥ c·σ^L_h(n) in halting runs.** Serve the symbols of h and loop on a request past the end.
* **Theorems 1 and 2 for σ^L, σ^c, μ^L, μ^c (line 156).** Floor by imitation, ceiling by (P2); (d) with Z^L and Z^c between c·Z and 1.
* **Theorem 3 for μ^L (line 178).** Weight of rank n is ∫ σ^L_h(n) dΛ = Σ_y M(y)·q(y, n) by Tonelli (with the restriction of finding 6). Lower semicomputable; total over n at most 1. Lower bound by the floor.
* **Theorem 3 for μ^c (line 179).** Correct as now written. m(H(j)) = 2^(−j ± O(log j)).
* **Theorem 4 for look-ahead (line 194).** (a) in ♦^∞: the weights are lower semicomputable in n with total at most 1. (c): floor, (P2), and Theorem 3 for μ^L. See finding 3 for the finite case.
* **Theorem 5 for μ̄, μ^L, μ^c (line 212).** All three parts are lower bounds through σ, and the other pointers dominate σ.
* **Theorem 6 and the look-ahead paragraph (lines 233–251).** The conditional law Λ(dh | x ⊑ h)·σ^L_h(n), normalised, is right. In the example the first world has σ^L(n) between c and 1 and the second has Θ(m(n)), so the factor is 2^(K(n) + O(1)).
* **Theorem 7 for μ^L and μ^c (line 269).** Floor over the Theorem 3 upper bound of the variant.
* **Theorem 8 for σ^L and σ^c (line 281).** (a): D_k ≥ weight of rank 2^k ≥ c·m(k), and D_k ≤ 1. (b) and (c): floor, (P2), Lemma A(c).
* **Proposition 9 (lines 296–304).** For ♦^N 0 0 0 ⋯ with look-ahead pointers: the lower bound by "read to the first 0, run U given N", which has read N ≥ n being-moments; the upper bound because (n, N) ↦ σ^L(n) in that history is lower semicomputable with total at most 1 for each N. The three lower bounds and the constant on the last half are as before. "Every history that starts with ♦^N 0": lower bounds only, correctly stated.
* **Table of Section 6.4.** Row 4, closed column: the last being alone has weight at least c, against Θ(m(k)) for the doubling in an open world, so the cap is reached for every N in the doubling. Open column: correct with finding 3.
* **"Which worlds are closed?"** Completed-history pointers: every halting run. Look-ahead: the gap pointer costs K(g) + c and points at the last being-moment under the stated conditions (with finding 4). Computable classes: K(τ) + K(g) + c. Stopping pointers and "no halting pointer": correct. Limit pointers: correct, by the H(j) example.
* **Proposition 10 for the variants (line 337).** σ/S ≥ σ under μ̄; imitation for the others; upper bounds from Theorem 3.
* **Bullets after Proposition 10 (lines 339–342).** μ(N = g(n) | rank = n) ≥ c_g follows from Theorem 5(b), m(n, g(n)) ≥ c_g·m(n), and Theorem 3.
* **Section 7, upper bound of the new bullet.** Generation g is the g-th doubling. Prior odds ε/(1 − ε); likelihood ratio at most σ^L in the ending world over the floor; Theorem 8(c) gives 2^(j + K(g) + c) for all but fewer than 2^(g−j) members.
* **Brief items 1 to 4.** Hold for both kinds of pointer as line 23 says, apart from finding 7.
* **Brief item 5, bullets 1–4, 7, 8, and item 8.** Say no more than Theorems 2, 6, 7, 8 and Propositions 9, 10 prove.
* **Repairs.** Checked line by line; see the table.

## Counterexample attempts

* **Theorem 3 for μ^L.** The pointer "the last ♦ before the first 0" has constant weight and reaches rank N in every world that starts ♦^N 0. Total: c·M(♦^N 0), which is lower semicomputable in N with total at most 1, so O(m(N)). Failed.
* **Theorem 3 for μ^L, again.** The world V_j of finding 4, whose being-moments stop at rank H(j) with the history going on. Hoped for a cheap end pointer on a rank of complexity j. Every admissible g has K(g) ≥ j − O(log j). Failed, and it gives finding 4.
* **Theorem 4(a) for look-ahead in finite ♦-only worlds.** Hoped the weights could exceed C·m(n). They are bounded by those in ♦^∞. Failed (finding 3).
* **Theorem 8(a) for σ^L.** Two worlds that agree up to the k-th doubling and differ after it; the ratio is at most 1/(c·m(k)). Failed.
* **Proposition 9, upper bound for ♦^N 0 0 0 ⋯.** Looked for information a look-ahead pointer gets there beyond N. There is none: the history is computable from N. Failed.
* **Line 315.** The pointer "d doublings before the end, k raw bits". Succeeded (finding 1).
* **Section 7, "can be that large".** Compared the world that ends after generation g with the one that ends after g + 1. Succeeded (finding 2); confirmed numerically in the three-mode language.
* **"Which worlds are closed?", gap pointer.** A history that starts with a long stretch without being-moments. Succeeded as a wording point (finding 4).
* **Theorem 6 example.** Checked that 2^(K(n) + O(1)) does not exceed Theorem 8(b) for σ^L. Consistent.
