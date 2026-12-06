# Responses to the referees

The referees were independent AI agents (Claude, Anthropic). Each was given the note and asked to find errors; none was shown the author's reasoning. No human has checked the mathematics.

| report | scope |
|---|---|
| [`referee-1-theory.md`](referee-1-theory.md) | First pass on the proofs of Sections 1 to 7 and the claims of Sections 10.1 to 10.4, on the first draft. |
| [`referee-1-theory-second-pass.md`](referee-1-theory-second-pass.md) | Second pass by the same referee: the look-ahead pointers added after the first draft, and the repairs listed below. |
| [`referee-2-numbers.md`](referee-2-numbers.md), [`numbers/`](numbers/) | Independent recomputation of the numbers of Sections 7 and 8, with the referee's own programs. |
| [`referee-3-machine.md`](referee-3-machine.md), [`machine/`](machine/) | The small machine of Section 9: an independent interpreter, the saved runs, and the numbers quoted from them. |

## A change that did not come from a referee

After the first draft I noticed that its main negative result ("given the visible past there is no Doomsday shift") depends on pointers being stopping rules. A pointer that may read on past the being-moment it points at can use "the last being-moment before the history goes quiet", and then every world whose being-moments visibly end behaves like the "closed" worlds of the first draft, which were only the worlds that halt. The note now carries this second class of pointers (look-ahead pointers, μ^L) throughout: Section 1, the remarks after Theorems 2, 3, 4, 5, 7, 8, a new passage in Section 6.1, a rewritten Section 6.4, a bullet in Section 7, and items 1, 5, 6, 8 of "Answers in brief". The first referee read the note before this change and checked it in the second pass.

## Referee 1, first pass: 2 errors, 2 gaps, 5 unclear, 10 minor

No numbered statement was found false. All nineteen findings were accepted.

| # | finding | what was done |
|---|---|---|
| 1 | ERROR. Section 10.2: "members have nearly equal weights … the fraction is close to uniform" is true in the codes, false for m (the rank 2^k carries a constant share of its doubling; a population starting at a simple rank is log-early; a test that recognises the population adds a log-early component). | The bullet is rewritten: the claim is stated for the codes, and for m the three corrections are given, with the condition under which the class component dominates. The summary sentence after it now says "between uniform and log-early". |
| 2 | ERROR. Section 10.1: "every pointer weight is multiplied by the same constant". | Replaced by the true statement: a factor between 2^(−K(R) − c) and C, not the same for all being-moments; statements up to constants survive; the normalised prior can change by K(R) + c bits. |
| 3 | GAP. "Λ{h} is lower semicomputable for completed h" is false as written; "completed" is a property of the run. | Λ^halt{h} is defined (the probability that W halts having written h), μ^c is defined on runs, universality of W now preserves halting, and the μ^c part of Theorem 3's proof is rewritten. The referee's example ♦^H(j) is given there, and the bullet on limit pointers in Section 6.4 now says that they would break Theorem 3. |
| 4 | GAP. Theorems 4(b), 4(c), 8(a) assumed a full doubling, but are applied to worlds that end inside it. | The hypothesis is now N ≥ 2^k, with "the ranks of the doubling that exist"; the missing step (the rank 2^k alone carries c·m(k)) is in the proof of Theorem 4. A remark notes that the explicit codes have no such atoms. The brief says "any two worlds with at least 2^k beings". |
| 5 | UNCLEAR. Brief item 5: "only from pointers that use the total" is not proved; "a world that halts" gives stopping pointers nothing; the last being of a halting clock world costs 2·K(n) under μ. | The brief now says where a shift comes from in general and, for worlds where only counting tells being-moments apart, from pointers that use the total; which pointers have them is a separate bullet. "The last being" bullet now says "a world built around the number n". The bullets after Proposition 10 say that with stopping pointers nothing is special about N = n. |
| 6 | UNCLEAR. "Under μ it is at least c/2" after Theorem 7 does not hold for arbitrary two-point world priors. | Now: two clock worlds, and the posterior is 1/2 by (P1). |
| 7 | UNCLEAR. "More slowly than every computable function" needs "non-increasing". | Added in Theorem 3 and in the brief. |
| 8 | UNCLEAR. "The earlier doublings hold more, not less." | Now: together they hold almost all; one by one usually, not always. |
| 9 | UNCLEAR. SSA undefined for N = ∞; SIA never normalisable under the universal prior; the brief dropped ε ≤ 1/2. | All three corrected. |
| 10 | MINOR. Z > 0 does not follow from (P2). | The lower bound Z ≥ c₀·m(1)·Λ(N ≥ 1) is given, and the same bound is cited for μ̄. |
| 11 | MINOR. "The visible past determines the future" never happens under the universal Λ. | The paragraph now says for which world priors it happens. |
| 12 | MINOR. "S(x) is close to 1 once …" | Replaced by the exact factor, between S(x)/S⁺(x) and S⁺(x)/S(x). |
| 13 | MINOR. Code lengths quoted as K; 2^(2^80); ranges that cover the delta and omega codes only. | The text now says that the code lengths bound K(36) from above; the rank is "of the order of 2^(2^82)" with the two code lengths; "delta and omega codes" is said where the range excludes the gamma code. |
| 14 | MINOR. "Each doubling of cumulative experience counts about equally." | Replaced by the sum of m(k) over the doublings spanned, with the two factors the referee computed. |
| 15 | MINOR. "The shift is gone" at 11 extra bits. | Now "down to a factor of about 2, and it halves with each further bit". |
| 16 | MINOR. Proposition 10: no proof for the variants; "constants on totals simply related to n" is from Theorem 5(b); "does not survive" is asserted. | The step for the variants is in the proof; the bullet cites Theorem 5(b); "says nothing once that is conditioned on". |
| 17 | MINOR. The displayed bound in 10.1 needs one application of universality. | Said. |
| 18 | MINOR. Formulas undefined at small arguments; K used for an index. | log(1 + log k); (1 + log J)²; a rational-valued f; "at most ε"; J for the last doubling. |
| 19 | MINOR. Two unsupported phrases. | "Most of this comes from small worlds" is now a statement about the small machine; "as cheap to point at" is now "counting … costs the same". |

## Referee 1, second pass: 2 errors, 1 gap, 2 unclear, 5 minor

The look-ahead theorems stood. Two prose claims built on them were false. All ten findings were accepted.

| # | finding | what was done |
|---|---|---|
| 1 | ERROR. Section 6.4: "the weight falls like 1/N while N is below about n·2^(K(k))" misses the pointer "d doublings before the end, with the place in that doubling in raw bits", which every universal class contains. | Proposition 9 is restated in four parts. Part (c) is new and sharper than the referee's bound: the k-th doubling of a clock world with a visible end carries Θ(m(k \| N)), which is at least c·max{m(k), m(d)}. The paragraph after the table is replaced by three bullets: the weight falls with the logarithm of the total; it stops at the counting weight; between two worlds with visible ends the shift is at most min{K(d), K(k)} + c bits, where SSA has d bits. The table has two new rows. The same statement is now in the brief (item 5), in Sections 10.5, 11 and 12, and in the README. |
| 1, numbers | The three-mode pointer language of Section 8 lacks this mode. | `code/codes.py` has a fourth mode (the code word of d + 1, then ⌊log n⌋ raw bits), with a test. Tables D, E and the closed rows of Table F are recomputed with four modes; the three-mode values are kept in `results/tables.out` for comparison. Section 8 and the brief quote the four-mode numbers. Table D now also gives the limit of the ratio as N₂ grows. |
| 2 | ERROR. Section 7: "they can be that large … between ε and nearly 1". The odds are also at most C/(1 − ε). | The bullet is rewritten with both bounds, with what cheap end pointers give (stated as conditional on the lower bounds of Proposition 9 being the actual sizes), and with what the world must write after its end for each class of pointer. The table of Section 7 has three new columns from Table F. The brief (item 6) says "between ε and a constant of the machines". |
| 3 | GAP. Theorem 4(a) for look-ahead pointers in finite ♦-only worlds; "clock world" used for ♦^N 0 0 0 ⋯; Theorem 4 for σ^c. | Section 1 states that σ^L can only grow when the history is extended. The remarks after Theorem 4 use it and say which parts hold for each class. "A clock world with a visible end" is defined in Section 4 and used in Proposition 9. |
| 4 | UNCLEAR. "Which worlds are closed?": the price is unbounded over worlds; the first gap; the pointer does not know that the world ended. | The gap pointer now excludes the stretch before the first being-moment. Two bullets are added: the price K(g) + c with the referee's example V_j, and "the pointer does not know that the world has ended". The summary bullet says "at the price K(g) + c …; this price has no bound over worlds". |
| 5 | UNCLEAR. Brief item 5: "there is a shift"; "under stopping pointers there is none". | Now "there can be a Doomsday shift … of at most K(k) + c bits less the price of the pointer" and "under stopping pointers there is none given the visible past". A new bullet gives the logarithmic form and says that for one doubling more the factor is a constant, as under SSA. |
| 6 | MINOR. σ^L formula without its restriction; universality of Q; the constants. | All three corrected, in Section 1 and in the proof of Theorem 3. |
| 7 | MINOR. Brief item 4 without "with pointers that count". | Added. |
| 8 | MINOR. "It halves with each further bit." | "Its excess over 1 halves". |
| 9 | MINOR. "The rank 2^k alone carries a constant fraction" holds in clock worlds. | "In a clock world" added. |
| 10 | MINOR. μ^c is not the widest prior. | μ^c now uses σ^L in the runs that do not halt, and the proof of Theorem 3 is adjusted as the referee indicated. On the small machine of Section 9 this changes nothing, and Section 9 says why. |

## Referee 2 (numbers): the tables reproduce; 1 small error, 2 misreports, 10 minor

The referee recomputed every table with its own programs, at two stages of the note: the three-mode pointer language of the first draft and the four-mode language that replaced it (response to finding 1 of the proof referee's second pass). Its implementation agrees with every printed number of both outputs apart from one last digit. All findings were accepted. The numbers below refer to its report.

| # | finding | what was done |
|---|---|---|
| 1 | MISREPORT. Two cells of the posterior table in Section 8 were rounded twice (0.867 for 0.866468, 0.225 for 0.224493). | The table in the note is now generated from `results/tables.json`, not from the four-place figures of `tables.out`. Both cells are corrected; no other cell changed. |
| 2 | MISREPORT. "That saving, less the extra price of the mode, is the whole shift" is false with four modes. | The bullet now gives the savings of each mode at N = 2n and the exact limit of the ratio, 1 + 2^(−pen)·(2^11 + 2^10 + 1) in the omega code and 1 + 2^(−pen)·(2^9 + 2^7 + 1) in the delta code. |
| 3 | ERROR, small. The sum of the fourth mode over N was cut at 2^6000, which leaves out 4.0·10^−5 of it under the omega prior; one printed digit was wrong. | `codes.logback_tail` sums the mode over all N: doubling by doubling below 2^(2^13), then in runs of equal terms up to 2^(2^400). A test compares the run-length sum with the direct sum. The regenerated table prints 0.6543, and its diagnostic line now reports 8.7·10^−7 and 4.0·10^−5, the referee's figures. No number quoted in the note changed. |
| 4 | ERROR, fixed during the review. Table D's last column was the value at N₂ = 10^80, not the supremum. | Table D prints the limit of the ratio and its logarithm; the note quotes both. |
| 5 | MINOR. "For the first eight or so doublings the uniform mode is the cheapest." | "Five or so", with the exact crossings (d = 5 in the delta code, d = 6 in the omega code), and "cheaper than counting up to d = 62, the same from there to d = 126". |
| 6 | MINOR. "At N₂ = 10^40 it is about 10^3" holds for the omega code only. | Both values are given: 214 (delta) and 1025 (omega). |
| 7 | MINOR. "5 to 8 per cent". | "5.5 to 7.7 per cent". |
| 8 | MINOR. Ten extra bits called "a small shift". | Section 8 now gives both numbers and says "small in absolute terms, a factor of 4 to 13". |
| 9 | MINOR. The gamma sentence. | Replaced by the referee's wording: the whole last half has about 1/N, what SSA gives a single being. |
| 10 | MINOR. "About" in the weight column of the code table hides factors of up to 30. | The column now gives the factor for each code. |
| 11 | MINOR, latent bug. `codes.harmonic` loses precision on a range that is short relative to its start. | Fixed with `log1p`; a test covers such ranges. No table used one. |
| 12 | MINOR. "Exact rational arithmetic". | The note and the README now name the exceptions: floating-point harmonic sums in the SSA columns, and the cut at 2^6000 in two modes, which leaves out less than 2^(−5900). |
| 13 | MINOR. Small points in `tables.py`. | The unconditional SSA sum of Table F runs over 3000 generations. Table F is printed before Table G. The README says "about a minute". |
| 14 | MINOR. Texts not yet in line with the four-mode numbers. | README item 6 and the "price ratio" bullet of Section 12 now say "near the rank" and quote the four-mode numbers. |
| 15 | MINOR, first draft only. | Already gone. |

## Referee 1, third pass: 3 errors in summary statements or edge cases, 2 unclear, 3 minor

The third pass was made by a new referee, who had the note and the two earlier reports. It found the numbered statements sound and nine of the ten second-pass findings resolved (the tenth in Section 6.4 with a remainder elsewhere). Its three errors were all in text I had written in response to the second pass. All findings were accepted.

| # | finding | what was done |
|---|---|---|
| 1 | ERROR (scope). "At most min{K(d), K(k)} + c bits" was stated for all closed worlds. It is proved for clock worlds with a visible end, and fails for look-ahead pointers elsewhere (the referee's world V′_j). | Every statement of the bound now says "between two clock worlds with visible ends" (brief item 5, Sections 6.4, 10.5, 11, README). A new paragraph in Section 6.4, "Outside clock worlds the price of the later end comes on top", gives the correct form min{K(k), K(d) + π₂} + c, says where π₂ is a constant, and gives V′_j. |
| 2 | ERROR (lower end). Section 7: "the answer lies between the physical chance ε and a constant of the machines". The lower end is unproved and fails for special members. | The conclusion is now for typical members, with the referee's two-sided bound and its proof in the text, and a bullet on special members. The brief (item 6) and the README say the same. |
| 3 | ERROR (edge case). Proposition 9(c): "all but a fraction 2^(−j) of them" fails when the last doubling is partial. | Now "fewer than 2^(k−j) of them", and "the ranks of the k-th doubling that exist". |
| 4 | UNCLEAR. The size of the shift was described by its upper bound K(d); the exact size is K(k \| N₂), which is O(1) at the note's own example N near n². | The bullets after the table of Section 6.4 are rewritten: the size, the two bounds, "it is not monotone in N" with the cases d = k and k = 2^a, and the statement between two worlds with its scope (a whole doubling; a typical rank with j more bits; not a single rank). Section 8 says that the four-mode language has no mode for such relations and understates the weight near N = n². |
| 4, the added statement | "For most pairs the logarithm is the true size", which I had sent to the referee before adding it. Correct with N₂ fixed; the range of d, the fixed-k reading and two phrases needed repair. | Added to Section 6.4 in the repaired form: the range 2^(b+1) − 1 ≤ s, the upper bound C′·d·(1 + log d)², the fixed-k version for most k of each length (the referee's own argument, which I checked by recounting the pairs), and the exception k = 2^a. |
| 5 | UNCLEAR. "Closed" was defined without a price and used as if the price were bounded. | "Closed at price π" is defined, with the bound c·2^(−π)·m(n \| N) and the remark that a price near K(N) buys nothing. The table's closed column is headed "clock world with a visible end". The list is now "Which worlds are closed, and at what price?", and the two sentences after Proposition 10 say "closed at a small price". |
| 6 | MINOR. At our rank the K(d) term is below the cap only for d ≤ 31. | Said in Section 6.4 and in the brief; the d = 96 example is kept only as the case where the cap binds. |
| 7 | MINOR. The brief dropped the second case for stopping pointers and the "quiet stretch" caveat. | Both are in brief item 5 and in Section 12. |
| 8 | MINOR. Twelve small points. | n ≥ 1 for look-ahead pointers; σ^L in the lower bound of Theorem 3 for μ^c; the definition of a clock world with a visible end reworded; the conditional coding theorem stated in Proposition 9; N₂ introduced in the table; "an open clock world" in the table and in the price-ratio paragraph; SSA's D_k "when the doubling exists in full"; "against any other world that goes on, at most the cap"; the constants renamed c₀ and c_end; "the odds are at most C/(1 − ε)"; μ^c and the look-ahead pointers in the list of closed worlds; "the uniform mode of Section 8". |
