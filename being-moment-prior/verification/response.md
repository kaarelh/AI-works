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
