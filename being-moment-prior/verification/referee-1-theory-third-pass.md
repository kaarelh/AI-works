# Referee report 1, third pass: theory

Scope: `note.md` as revised on 6 December 2026. Three things were checked: (A) whether the ten findings of `referee-1-theory-second-pass.md` are resolved; (B) the statements that are new since the second pass (Section 1 "Other pointers", the clock world with a visible end, Proposition 9, the table and the bullets of Section 6.4, "Which worlds are closed?", the last bullet of Section 7, items 4, 5, 6 and 8 of "Answers in brief", Sections 10.5, 11 and 12); (C) the consistency of Sections 1 to 7. One further statement, which is not yet in the note, was sent to me during the pass and is treated in its own section. The tables of Sections 7 and 8 and all of Section 9 were not checked, except the code lengths that Section 6 and the brief quote. I saw the note and the two earlier reports, not the author's reasoning.

Line numbers refer to the 738-line `note.md` saved at 10:58 UTC. The note changed during the pass, from 720 to 738 lines. I read Sections 1 to 7 and 10.5 to 12 again afterwards. In those sections the text is the one I checked, one line lower, with one new parenthesis in line 375 (checked below) and "5.5 to 7.7 per cent" for "5 to 8 per cent" in line 33.

## Verdict

No numbered statement is false in its main case. The new definitions are sound: σ^L as a sum over prefixes, its monotonicity under extension, μ^c with σ^L in the runs that do not halt, and the clock world with a visible end. Theorem 3 still holds for μ^c. Proposition 9 (a), (b), (d) and the first two sentences of (c) are correct, with constants that do not depend on n, k or N, and they survive the edge cases N = 1, k = 0, d = 0 and a partial last doubling. Every cell of the table of Section 6.4 is right for clock worlds with a visible end. The gap pointer, the example V_j and the first three sub-bullets of the new Section 7 bullet are right. Nine of the ten second-pass findings are resolved, and the tenth is resolved in Section 6.4 with a small remainder elsewhere.

Three statements are false as written. All three are outside the numbered theorems or in an edge case.

* The bound "at most min{K(d), K(k)} + c bits" is stated for all worlds with visible ends (brief item 5, the sentence after the bullets of Section 6.4, Sections 10.5 and 11). It is proved for clock worlds with a visible end. For look-ahead pointers it fails in other worlds whose being-moments visibly stop (finding 1).
* The conclusion of Section 7, "the answer lies between the physical chance ε and a constant of the machines", has no proof for its lower end, and the lower end fails for some members of some generations (finding 2).
* The last sentence of Proposition 9(c) fails when the last doubling is partial (finding 3).

Two things are unclear. The note describes the size of the shift between two closed worlds by its upper bound K(d), and the exact size K(k | N₂) can be far smaller, in particular at the note's own example N near n² (finding 4). The word "closed" is defined without a price and then used as if the price were bounded (finding 5). The rest is minor. The additional statement is correct for a fixed N₂ after a small repair, but its quantifiers are not those of the question a being asks, and for that question it fails for some k (see the section before the tables).

## Findings

**1. The bound min{K(d), K(k)} + c outside clock worlds. ERROR (in summary statements; Proposition 9 and the table are unaffected).**

Quoted:

* line 41: "Between two worlds whose ends the pointers can read, one ending in the present doubling and one ending d doublings later, it is at most min{K(d), K(k)} + c bits."
* line 344: "So in closed worlds the Doomsday argument survives in a logarithmic form: K(d) bits for d doublings, up to the cap K(k) + c of Theorem 8."
* line 673: "the logarithmic form of the shift between two worlds with visible ends, at most min{K(d), K(k)} + c bits" (listed as machine-independent).
* line 699: "the logarithmic form of the shift in closed worlds: at most about K(d) bits against a world that lasts d doublings longer".
* line 363: "Against a world that ends d doublings later it is at most about K(d) bits."

What is proved. The K(k) half is Theorem 8(a) and holds for any two worlds. The K(d) half is Proposition 9(c): in a clock world with a visible end of total N₂, the k-th doubling carries at least c·m(k | N₂) ≥ c′·m(d). That step uses a pointer that finds N₂ for a constant. In the wider sense in which the note calls a world closed for look-ahead pointers (line 349, "every world whose being-moments stop and whose history shows it") the pointer that finds the end has a price without bound (line 352), and the K(d) half fails.

Counterexample. Let V′_j run all programs of length at most j in parallel and write one 0 per step. It starts with one ♦, and each time a program halts it writes as many ♦ as it has written so far. Its being-moments stop at rank 2^(H(j)) and its history goes on with 0 for ever, so its end is visible in the note's sense.

* Take k = H(j) − 1. The k-th doubling exists in full in V′_j, and V′_j ends d = 1 doublings later.
* The pointer mass D_k′(V′_j) of the k′-th doubling is lower semicomputable in (k′, j), because the history is computable from j, and its sum over k′ is at most 1. So D_k(V′_j) ≤ C·m(k | j). Since K(H(j) | j) ≥ j − O(log j), this is at most 2^(−j + O(log j)).
* The clock world ♦^(N₁) 0 0 0 ⋯ with N₁ = 2^(k+1) − 1 ends in the k-th doubling and has D_k ≥ c (Proposition 9(d)).
* So "my rank is in the k-th doubling" favours the first world over V′_j by at least j − O(log j) bits. The claimed bound is min{K(1), K(k)} + c, a constant. The cap K(k) + c is respected: K(k) is about j.

What is true. Suppose a look-ahead program of π₂ bits, run on the second world, halts after having read all its being-moments and with its total N₂ computed. Then D_k of the second world is at least c·2^(−π₂)·m(k | N₂), and the shift is at most min{K(k), K(d) + π₂} + c bits. In a clock world with a visible end π₂ is a constant. For completed-history pointers π₂ is a constant in every run that halts, so there the statement holds for all pairs of worlds as written. The price that matters is the one in the world that ends later, not the one in the world that ends now, which is the price line 363 speaks of.

Suggested fix: in lines 41, 344, 673 and 699 say "two clock worlds with visible ends", or add "plus the price of the pointer that finds the later end". In line 363: "Against a world that ends d doublings later and whose end is as cheap to find it is at most about K(d) bits."

**2. Section 7, the conclusion of the last bullet (line 389), and brief item 6 (line 44). ERROR (the lower end of the range).**

Quoted: "So with these pointers the answer lies between the physical chance ε and a constant of the machines" (line 389); "With pointers that can read the world's end the answer lies between ε and a constant of the machines" (line 44).

The upper end is proved ("a second bound"). The lower end is not argued anywhere. It would follow if a world that ends later never gave a rank more weight than the world that ends now. That is false: a rank can be simply related to a later total and not to the present one.

Counterexample. Write N_G = 2^(G+1) − 1 and let a_d(n) be the weight of a rank n of generation g in the world that ends after generation g + d. The odds that generation g is the last are a₀(n) / Σ_{d ≥ 1} (1 − ε)^d·a_d(n), and a_d(n) = Θ(m(n | N_(g+d))) = Θ(m(n | g + d)) by Proposition 9(a).

* Take n = 2^g + g + d* with g + d* < 2^g. Then d* is computable from n and g, so a₀(n) ≤ C·m(d* | g). And n is computable from g and g + d*, so a_(d*)(n) ≥ c·m(g). The pointer is "read to the end, take s = ⌊log N⌋, output 2^g + s", with g written out.
* Take ε = 2^(−t) and d* in [2^(t−1), 2^t) with m(d* | g) ≤ C·2^(−t)·m(t | g). Such a d* exists, because the sum of m(· | g) over that range is a lower semicomputable semimeasure in t given g. Then (1 − ε)^(d*) ≥ 1/4.
* So the odds are at most C′·ε·m(t | g)/m(g), and the physical odds are ε/(1 − ε) ≥ ε. The claim fails whenever m(t | g) < m(g)/C′.
* Such pairs exist: take g = 2^(2^i), so m(g) ≥ c·m(i). The values m(t | g) for t < g sum to at most 1, so all but about C′/m(g) of the 2^(2^i) − 1 values of t < g qualify once i is large. The condition g + d* < 2^g holds because d* < 2^t ≤ 2^(g−1).

For these members the probability that their generation is the last is below ε, by a factor that can be of the order of log(1/ε) divided by a power of log log log(1/ε). The effect is small and needs a very small ε, but the sentence is a universal statement and it is false. The same holds for completed-history pointers.

What is true for typical members. For every d, the sum of a_d(n) over the members of generation g is at most 1 by (P2), so Σ_n Σ_{d ≥ 1} (1 − ε)^d·a_d(n) ≤ (1 − ε)/ε. Hence for all but fewer than 2^(g−j) members the denominator is at most 2^(j−g)·(1 − ε)/ε. The numerator is at least c·2^(−g) for every member. So for all but a fraction 2^(−j) of the members

c·2^(−j)·ε/(1 − ε) ≤ odds ≤ min{ 2^(j + K(g) + c)·ε/(1 − ε), C/(1 − ε) }.

Suggested fix: "So with these pointers the answer lies, for typical members, between a constant times the physical chance and a constant of the machines. For a member whose rank is simply related to a later total it can be below ε." The same clause in line 44. Line 385 ("the answer can be larger") could add "or, for special members, smaller".

**3. Proposition 9(c), last sentence (line 310, proof at line 321). ERROR in an edge case.**

Quoted: "All but a fraction 2^(−j) of them have weight at most C·2^(j−k)·m(k | N)."

The proof shows that fewer than 2^(k−j) ranks of the doubling have more than 2^(j−k) times the doubling's total. That is a fraction 2^(−j) of the ranks only when all 2^k ranks of the doubling exist. When the k-th doubling is the last and partial, the statement fails.

Counterexample: N = 2^k. One rank of the doubling exists, the last being, and its weight is at least c by (d). With j = 1 the sentence says that it has weight at most 2C·2^(−k)·m(k | N) ≤ 2C·2^(−k), which is false for large k. More generally, if fewer than 2^(k−j) ranks exist they can all be exceptions, and for N = 2^k + t − 1 with small t they are: each has weight at least c·m(N − n + 1) ≥ c·m(t). A scratch computation in the four-mode language of Section 8 (omega code, one extra bit, k = 10, 20, 36, one to three existing ranks, j = 1, 2, 5) shows every existing rank above the threshold, by a factor between 5 and 3·10^10.

Suggested fix: "Fewer than 2^(k−j) of them have weight above C·2^(j−k)·m(k | N)", as in Lemma A(c) and Theorem 8(c). Line 340 ("a typical rank of the k-th doubling") is then right for a doubling that exists in full. Section 7 uses Theorem 8(c) on a full generation and is not affected.

**4. The size of the shift between two closed worlds is described by its upper bound. UNCLEAR.**

Quoted:

* line 340: "*It falls with the logarithm of the total*".
* line 341: "*It stops falling at the counting weight.* m(k | N) ≥ c·m(k). The term m(d) is down to m(k) where d is about as complex as k: for typical k around d = k, which is N near n²."
* line 344: "the Doomsday argument survives in a logarithmic form: K(d) bits for d doublings, up to the cap K(k) + c".
* line 51: "about K(d) bits against a world that lasts d doublings longer, and never more than K(k) + c".

The table (line 336) has the exact statement: the factor is 2^(K(k | N₂) + O(1)). The quantity min{K(d), K(k)} is an upper bound for K(k | N₂) and nothing more. K(k | N₂) is at most K(φ) + c for every computable φ with φ(N₂) = k, and N₂ ↦ ⌊log N₂⌋ − d is only one such φ.

* At ⌊log N₂⌋ = 2k, that is d = k, the doubling "halfway to the end on the logarithmic scale" is a constant-size pointer, so m(k | N₂) ≥ c. Between a world that visibly ends near n and one that visibly ends near n², "my rank is in the k-th doubling" shifts the odds by at most a constant factor. Line 344 gives K(d) = K(k) bits for this pair, the whole cap.
* More generally m(k | N) ≥ c·m(|d − k|), and for k = 2^a every d < k has m(k | N) ≥ c, because k = 2^⌊log(k+d)⌋.
* So line 341 picks as its example the point where the lower bound max{m(k), m(d)} is furthest from the truth. At N near n² the weight of a typical rank is back at Θ(2^(−k)), its largest possible value, and not at the counting weight. The sentence is true as a statement about the term m(d). As a description of the weight it is wrong at that point.
* The weight is not monotone in N, so "it falls" (line 340) is a statement about the lower bound. The text under the heading says "falls no faster than", which is exact.

This is the same kind of gap as finding 1 of the second pass (a pointer that every universal class contains and the stand-in language does not), one level up. The four-mode language of Section 8 has no mode for it, so its column "n²" does not show it.

What is proved, what is an upper bound, and what is heuristic in lines 338 to 344:

| statement | status |
|---|---|
| a typical rank of the k-th doubling has weight 2^(−k)·m(k \| N) up to constants | proved, both sides: the lower bound for every rank by (b), the upper bound for all but fewer than 2^(k−j) ranks, with a constant that grows like 2^j, for a doubling that exists in full |
| m(k \| N) ≥ c·m(d) and ≥ c·m(k); "falls no faster than m(d)" | proved; these are lower bounds on the weight, so upper bounds on the shift |
| "it falls with the logarithm of the total" | not proved as a statement about the weight; true of the lower bound |
| "roughly 1/(d·log² d)" | a lower bound for m(d) by Lemma A(d); heuristic as a size |
| "it stops falling at the counting weight … around d = k" | the lower bound is proved; the place is heuristic, and d = k itself is a counterexample |
| "at most min{K(d), K(k)} + c bits" (line 342) | proved, for the pointer mass of the doubling, between two clock worlds with visible ends |
| "for one doubling more the factor is a constant" | proved, both sides |
| "the explicit codes of Section 8 write 96 in 11 to 13 bits" | correct: 13 (gamma), 11 (delta), 13 (omega); the same for 97, which is what the fourth mode of Section 8 writes |
| "K(d) bits for d doublings" (line 344), "about K(d) bits" (line 51) | an upper bound only; the size is K(k \| N₂) + O(1) |

For which quantity the bound of line 342 holds:

* *The pointer mass of the doubling.* Yes, as stated.
* *A typical rank.* Yes, with j more bits: by Theorem 8(c) fewer than 2^(k−j) ranks of the doubling have weight above 2^(j−k) in the first world, and every rank has weight at least c·2^(−k)·m(k | N₂) in the second.
* *A single rank.* No. Let the first world end at N₁ = n with K(n | k) ≥ k, and the second at N₂ = 2^(k+2) − 1, so d = 1. Rank n has weight at least c in the first world and Θ(m(n | N₂)) ≤ C·2^(−k) in the second. The shift is about k bits, against a claimed constant. The note does not claim it for a single rank in line 342. Line 41 says "the shift" without naming the evidence; it should say "for a whole doubling of ranks".

Suggested fix: line 344, "at most K(d) bits for d doublings, and never more than the cap; the exact size is K(k | N₂), which is smaller when N₂ is simply related to k, for instance near n²". Line 51, "at most about K(d) bits". Line 341, "for typical k where d is of the size of k and not simply related to it; at d = k itself the share is a constant".

**5. "Closed" is defined without a price and used as if the price were bounded. UNCLEAR.**

Quoted:

* line 327: "Call a world *closed* for a class of pointers if they can find its total, and *open* otherwise."
* line 329, table header: "closed: the pointer can use the total N".
* line 371: "With pointers that read the end, the last being is special: it is cheap in every closed world (Proposition 9)."
* line 373: "What remains is the question whether one's world is closed for the pointers of the prior, and then the pointer "the last being" is cheap in it".

Three points.

* As a property of a world, "they can find its total" is empty without a price. In every world whose history goes on, a look-ahead program with the right number built in halts after the last being-moment: the gap pointer with a large g, or simply counting to N. The note says as much in line 352, where V_j is "closed only in name".
* Lines 371 and 373 then contradict line 352. In V_j, which is closed by line 349, the last being-moment costs every look-ahead pointer j − O(log j) bits.
* The closed column of the table is Proposition 9 and holds for clock worlds with a visible end. The open column says "in a clock world" in its first cell; the closed column does not.

Suggested fix: define "closed at price π" (a pointer program of π bits that, on this history, halts after the last being-moment with N computed). Proposition 9 then gives weight at least c·2^(−π)·m(n | N) for rank n. Say "cheap in every world that is closed at a small price" in lines 371 and 373, and head the closed column "clock world with a visible end".

**6. The remark on d = 96 (lines 41 and 342). MINOR.**

The numbers are right: the gamma, delta and omega codes write 96 in 13, 11 and 13 bits. But at our rank the bound is min{K(d), K(k)} + c, and the same codes write k = 36 in 11, 10 and 12 bits. In each of the three codes the length of d is below the length of 36 only for d ≤ 31, equal for 32 ≤ d ≤ 63, and above it from d = 64 on. So for 96 further doublings the K(d) term gives nothing beyond the cap of 10 to 12 bits that the bullet before already states. The logarithmic form adds something at our rank only for d up to about 31, which is N₂/N₁ up to about 10^9. Suggested fix: say so in one clause, or give the example at a d below 32.

**7. The brief against Section 6.4. MINOR.**

* Line 40: "Stopping pointers have them only in a world that announces its total in advance." Line 356 has a second case, "or one whose visible past determines the rest and whose pointer computes the rest". Line 362 drops it too.
* Line 40 ("worlds whose being-moments visibly stop in the present doubling") and line 706 ("whether the being-moments stop at all, and visibly") do not carry the point of line 353, that the pointer cannot tell an end from a long quiet stretch. What look-ahead pointers favour is a quiet stretch after the present doubling. For our world the open question of Section 12 is then also whether such a stretch follows, not only whether the being-moments stop.

**8. Small points. MINOR.**

* Line 99: the output n of a look-ahead pointer must be at least 1 for h⟨n⟩ to exist.
* Line 186: "The lower bound holds because σ^c_h(n) ≥ c·σ(h⟨n⟩)." With the new definition the runs that do not halt use σ^L, so add "and σ^L_h(n) ≥ c·σ(h⟨n⟩)".
* Line 189: a "clock world with a visible end" in the first form, ♦^N 0 0 0 ⋯, is not a clock world by the definition one sentence earlier, and it is not "N being-moments and nothing else". The second form is a run, not a history. With μ^c as now defined, both forms have a visible end for μ^c. One clause would settle it.
* Lines 313 and 336 use K(n | N) and K(k | N₂). Lemma A(a) states the coding theorem for m(n) only. Add "and m(n | N) = Θ(2^(−K(n | N)))".
* Line 336: N₂ is not introduced. Say "a clock world of total N₂".
* Line 335: "an open one that goes on" must be a clock world for the open column to hold.
* Line 297: "Under SSA, D_k(h) = 2^k/N(h)" holds when the doubling exists in full. "SSA says d bits" (lines 41, 342) is right within one bit for a single rank. For the evidence "in the k-th doubling" it needs the shorter world to end late in the doubling: if N₁ = 2^k, SSA's factor is about 2^(d−k).
* Line 363: "Against a world that goes on for ever it is K(k) bits less the price, up to constants" is a lower bound for the shift against an open clock world. Against an arbitrary world that goes on only the cap holds.
* Line 375: "c_f" is the name of the constants of Lemma A(e) and Theorem 5(c), and Theorem 1 calls its constant c₀.
* Line 389: "a constant of the machines" bounds the odds times (1 − ε). The probability is at most C/(C + 1 − ε), which tends to 1 as ε does.
* Line 348: with μ^c as now defined, the worlds closed for μ^c are those that halt and those closed for look-ahead pointers.
* Line 690: "the uniform mode of Section 6.4". The modes are defined in Section 8. In Section 6.4 it is the uniform distribution in the proof of Proposition 9(b).

## The additional statement (not yet in the note)

The statement, as sent to me: "The logarithm is not an artefact of the bound. Fix the total N₂ of a clock world with a visible end, and write s = ⌊log N₂⌋. Since Σ_k m(k | N₂) ≤ 1, fewer than 2^t of the doublings k ≤ s have m(k | N₂) > 2^(−t). So for every b and j, all but at most 2^(b−j) of the 2^b values of d in [2^b, 2^(b+1)) have m(s − d | N₂) ≤ 2^(j−b) ≤ 2^(j+1)/d. For those d, the k-th doubling (k = s − d) carries at most C·2^(j+1)/d in the world of total N₂ (Proposition 9(c)), and at least c in a clock world that visibly ends inside that doubling (Proposition 9(d)). So the factor by which "my rank is in the k-th doubling" favours the world that ends in that doubling over the world that ends d doublings later is at least c·2^(−j)·d for all but a fraction 2^(−j) of the d of each length, and at most C/m(d), which is d·log²d up to lower-order factors, for every d. In words: SSA's factor N₂/N₁ = 2^d becomes a factor of about d = log₂(N₂/N₁)."

Checked step by step.

* The count is right. If T doublings had m(k | N₂) > 2^(−t), their sum would exceed T·2^(−t), so T < 2^t. With t = b − j: fewer than 2^(b−j) doublings have m(k | N₂) > 2^(j−b), among all k and so among the k = s − d with d in [2^b, 2^(b+1)). For j > b the claim is empty and true.
* 2^(j−b) ≤ 2^(j+1)/d holds because d < 2^(b+1).
* Proposition 9(c) gives what is used: the upper half of Θ(m(k | N₂)), with a constant that does not depend on N₂, k, b or j. Proposition 9(d) gives what is used: the last being of the first world lies in the k-th doubling and alone has weight at least c.
* The lower bound on the factor follows with the constant c/(2C).
* The upper bound C/m(d) for every d is Proposition 9(c) again, with D_k ≤ 1 in the first world.

So the statement is correct with N₂ fixed. Three remarks.

**(i) MINOR: the range of d.** The values of d must satisfy d ≤ s for k = s − d to exist. "A fraction 2^(−j) of the d of each length" is right only for a length class that lies wholly below s, that is 2^(b+1) − 1 ≤ s. In the top class fewer than 2^(b−j) values of d can still be exceptions, and that can be all of them. For s = 2^b the only d of the top class is d = s, which is k = 0, and there the factor is at most a constant, because the first being has constant weight in every world. Fix: "for every b with 2^(b+1) − 1 ≤ s", or keep the count "fewer than 2^(b−j)".

**(ii) UNCLEAR: which variable runs.** With N₂ fixed, d runs over the earlier doublings k = s − d. So the statement says: in one long world, a fraction 1 − 2^(−j) of the earlier doublings (of each length of d) see a factor of at least c·2^(−j)·d. The Doomsday question fixes k, the doubling of the being that asks, and lets the future d vary. The statement does not give that, and with k fixed "all but a fraction 2^(−j) of the d of each length" is false for some k.

* Counterexample for fixed k: k = 2^a. For every 1 ≤ d < k, s = k + d lies strictly between 2^a and 2^(a+1), so k = 2^⌊log s⌋ is computed from N₂ by a fixed program and m(k | N₂) ≥ c. The factor is at most a constant for every d < k, in every length class. For a fixed N₂ this is one d, namely d = s − 2^⌊log s⌋, so it does not contradict the statement.
* For fixed k and large d the cap takes over in any case: the factor is at most 2^(K(k) + c) for every d, so "about d" can hold only for d up to about 2^(K(k)).
* What does hold for fixed k follows from the same count, summed over s. Let k have a binary digits and d have b + 1 digits with b ≤ a − 1, and fix for each s one total N₂(s). There are fewer than 2^a values of s = k + d, and for each of them fewer than 2^(b−j) values of k have m(k | N₂(s)) > 2^(j−b). So fewer than 2^(a+b−j) of the 2^(a−1+b) pairs (k, d) are exceptions, a fraction below 2^(1−j). By Markov's inequality, for all but a fraction 2^(−i) of the k with a digits, the factor is at least c·2^(−j)·d for all but a fraction 2^(1+i−j) of the d of each length up to that of k. This is my own argument; it is short, but nobody else has checked it.

Suggested wording: say "with N₂ fixed, for all but a fraction 2^(−j) of the earlier doublings k = s − d, with d in any one length class that lies wholly below s" (these classes cover every d ≤ s/2), and add the fixed-k form for most k of each length and d below about k, with the exception k = 2^a named.

**(iii) MINOR: two phrases.** "C/m(d), which is d·log²d up to lower-order factors" should be "which is at most C′·d·(1 + log d)²" (Lemma A(d)); for simple d it is far smaller. "In words: SSA's factor 2^d becomes a factor of about d" needs "for most pairs of a present doubling and a later end, up to the cap 2^(K(k) + c), and between d·2^(−j) and d·log² d".

With these repairs the statement supplies what finding 4 says is missing behind the heading "It falls with the logarithm of the total": a lower bound on the shift that matches the upper bound for most pairs.

## Second-pass findings

| # | second-pass finding | status | where |
|---|---|---|---|
| 1 | ERROR. "Not much more", "falls like 1/N", "holds as SSA states it" | resolved | Proposition 9(b) and (c) now carry 2^(−k)·m(k \| N) and m(k \| N) ≥ c·max{m(k), m(d)} (lines 309–310, 320–321); the remark at line 325; table lines 331, 332, 336; bullets at lines 340–342. The replacement text has new overstatements: findings 1 and 4 |
| 2 | ERROR. Section 7, "can be that large", "nearly 1" | resolved | lines 385–389: what the world writes after its end, the cap, the second bound C/(1 − ε), the conditional paragraph; brief line 44. The adopted sentence "between the physical chance and a constant" is wrong at its lower end: finding 2 |
| 3 | GAP. Theorem 4 for look-ahead pointers in finite ♦-only histories; "clock world" used for ♦^N 0 0 0 ⋯; Theorem 4 for σ^c | resolved | monotonicity at line 101; definition at line 189; the two remarks at lines 203–204 |
| 4 | UNCLEAR. "Which worlds are closed?": the price, the first gap, the pointer does not know | partly | resolved in Section 6.4: line 351 (first stretch excluded), line 352 (price, V_j), line 353, line 363. Remainder: the brief (line 40) and line 706 still speak only of being-moments that visibly stop (finding 7), and lines 371 and 373 still assume a bounded price (finding 5) |
| 5 | UNCLEAR. Brief item 5, "there is a shift … Under stopping pointers there is none" | resolved | line 40 has the suggested wording; line 41 covers "one doubling more is a constant" |
| 6 | MINOR. Restriction in the sum for σ^L; universality of Q; constants | resolved | lines 99–100, 185, 117. n ≥ 1 is still implicit |
| 7 | MINOR. "With pointers that count" in brief item 4 | resolved | line 33 |
| 8 | MINOR. "It halves with each further bit" | resolved | line 375, "its excess over 1 halves" |
| 9 | MINOR. "The rank 2^k alone carries a constant fraction" | resolved | line 199, "In a clock world" |
| 10 | MINOR. μ^c was not the widest prior | resolved | line 106 (σ^L in the runs that do not halt); proof of Theorem 3 at line 186 |

## Checked and found correct

* **σ^L (lines 99–105).** q(y, n) depends on (y, n) only, because a run that halts having read exactly y is the same run in every history that starts with y. It is lower semicomputable by enumeration of program prefixes and step counts. The sum is over the finite prefixes with at least n being-moments. Extending h adds prefixes and removes none, so σ^L_h(n) cannot decrease. (P2) holds because a run halts at most once with one output. Imitation of a stopping pointer: simulate it and output the rank of where it stops.
* **μ^c (line 106).** In a run that halts, σ^c_h(n) ≥ c·σ^L_h(n): serve the symbols of h and loop on a request past the end. In the other runs the two priors use the same weight. So in every run the weight under μ^c is at least a constant times the weight under μ^L, which is at least a constant times the weight under μ. Z^c lies between c·Z and 1. In this sense μ^c is the widest.
* **Theorem 3 for μ^c (line 186).** The weight of rank n is the halting part Σ_h Λ^halt{h}·σ^c_h(n) plus the integral of σ^L over the runs that do not halt. The first is lower semicomputable in n with total at most 1. The second is not itself lower semicomputable, but it is at most the integral over all runs, which equals Σ_y M(y)·q(y, n) by Tonelli, and that sum is lower semicomputable in n with total at most 1. Both are at most C·m(n). The lower bound is the floor in both kinds of run. The example ♦^H(j) still stands: its run does not halt, μ^c uses σ^L there, and σ^L in ♦^N is bounded by σ^L in ♦♦♦⋯. K(H(j)) ≥ j − O(log j) because j and H(j) together determine the halting programs of length at most j.
* **Theorems 1, 2, 5, 7, 8 and Proposition 10 for μ^c as now defined.** Lower bounds by imitation, upper bounds by (P2) and Theorem 3.
* **Clock world with a visible end, and the remarks after Theorem 4 (lines 189, 201–204).** Look-ahead: (a) and the first clause of (b) in every ♦-only history, by the bound in ♦♦♦⋯ and monotonicity; (c) by the floor, (P2) and Theorem 3 for μ^L; the last clause of (b) fails in ♦^N 0 0 0 ⋯. Completed-history: (c) holds; the upper bound of (a) fails at n = N in a halting run, and the Θ(m(k)) of (b) fails for the last doubling.
* **Proposition 9(a).** Lower bound: read to the first 0 (or to the end mark), run U with N as side information; the pointer has read N ≥ n being-moments. Upper bound: the weight is lower semicomputable in (n, N), since the history is computable from N, with total at most 1 over n. Both constants come from one application of universality and one of domination, and do not depend on n or N. N = 1 gives Θ(1).
* **Proposition 9(b).** Each of the four functions is lower semicomputable in (n, N) and sums to at most 1 over n: m(n); 1/N on 1..N; m(N − n + 1), whose sum is m[1..N]; and 2^(−k)·m(k | N), whose sum is Σ_k m(k | N), also when the last doubling is partial.
* **Proposition 9(c), first two sentences.** Upper bound: the sum of m(n | N) over a doubling is lower semicomputable in (k, N) with total at most 1 over k. Lower bound: the rank 2^k exists whenever k ≤ ⌊log N⌋, and m(2^k | N) ≥ c·m(k | N). So Θ(m(k | N)) holds for the ranks that exist, also in a partial last doubling. m(k | N) ≥ c·m(d) by the semimeasure k ↦ m(⌊log N⌋ − k) on 0 ≤ k ≤ ⌊log N⌋. At d = 0 this gives a constant for the last doubling, and at k = 0 a constant for rank 1; both agree with (d) and the floor.
* **Proposition 9(d).** There are ⌈N/2⌉ ranks above N/2, each with at least c/N. The last one has m(N | N) ≥ c.
* **The sentences after Proposition 9 (lines 313–315, 325).** The factor m(n | N)/m(n). Stopping pointers in a world that writes a code of N first: the same two arguments, with (P1) for the upper bound. Lower bounds in every history that starts with ♦^N 0, with N the number of ♦ before the first 0. 2^(−k)·m(d) ≥ c/N, because m(d) ≥ c·2^(−d) for all d ≥ 0 and N ≥ 2^(k+d).
* **The table (lines 329–336), for clock worlds with a visible end.** Row 1: Proposition 9(a), (b), (c). Row 2: 9(c). Row 3, open: the ranks above N/2 always contain 2^⌊log N⌋ and lie in two doublings, so the share is Θ(m(⌊log N⌋)) for every N, which is more than the cell claims. Row 3, closed, and row 4: 9(d) and Theorem 4(a). Row 5: the closed world has D_k = Θ(1) for every N₁ in the doubling, also N₁ = 2^k; the open clock world has Θ(m(k)). Row 6: D_k = Θ(1) against Θ(m(k | N₂)), and K(k | N₂) ≤ min{K(k), K(d)} + c.
* **The gap pointer (line 351).** Skip to the first ♦; halt when g symbols without ♦ have passed; output the number of ♦ read. Under the two stated conditions it halts after the last being-moment and not before. Its weight is c·m(g). It then knows N and can go on as in Proposition 9(a).
* **V_j (line 352).** Λ{V_j} ≥ c·m(j), Theorem 3 for μ^L, and K(H(j)) ≥ j − O(log j) give σ^L(H(j)) ≤ 2^(−j + O(log j)) in V_j. The same follows directly: the weight is lower semicomputable in (n, j).
* **Lines 353–358.** A pointer's run depends only on what it has read, so it cannot tell an end from a quiet stretch. The other items are as in the second pass.
* **The price ratio (line 375).** The factor is 1 + (c_N/c_f)·2^(K(k)); the excess over 1 halves with each bit. The new parenthesis is right: in the four-mode language, omega code, rank 1.17·10^11 and total 2n, the uniform mode saves 11 bits and the doublings mode 10, and at 11 extra bits the factor against counting is 1 + 1 + 1/2 + 2^(−11) = 2.5 (recomputed).
* **Section 7, the cap (line 386).** Odds = a₀/Σ_{d ≥ 1}(1 − ε)^d·a_d. Theorem 8(c) on the full generation g, the floor with Lemma A(c), and Σ_{d ≥ 1}(1 − ε)^d = (1 − ε)/ε.
* **Section 7, the second bound (line 387).** N_g is computable from N_(g+1), so m(n | N_(g+1)) ≥ c·m(n | N_g) for every n, and the odds are at most a₀/((1 − ε)·a₁). The constant does not depend on ε or g.
* **Section 7, cheap end pointers (line 388).** The first sentence is two lower bounds from Proposition 9 and is proved. The second is marked as conditional ("Where these bounds are the actual sizes") and follows from its condition: the denominator lies between the larger and the sum of m(g)·(1 − ε)/ε and Σ_d (1 − ε)^d·m(d). A scratch computation with omega weights at g = 36 gives odds 2.3 to 10 for ε from 2^(−8) to 1/2, 0.73 at ε = 2^(−12), and 0.061 and 0.0039 at ε = 2^(−16) and 2^(−20), where ε·2^12 is 0.0625 and 0.0039. It is clear what is proved and what is conditional.
* **Brief item 4.** Theorem 5(a), (b), (c); the numbers 5.5 to 7.7 per cent and 10^−29 agree with the table of Section 8 (0.055, 0.077, 1.1·10^−29) and carry "with pointers that count".
* **Brief item 5, the bullet "Look-ahead pointers have them …".** Says no more than Section 6.4 and Theorem 8, apart from finding 7.
* **Brief items 6 and 8.** SSA's limit (1 + ε)/2 and the condition ε ≤ 1/2 for SIA are right. Item 6 is right apart from finding 2, item 8 apart from "about K(d) bits" (finding 4).
* **Sections 10.5, 11, 12.** Consistent with the theorems apart from findings 1, 7 and 8.
* **Code lengths.** With my own implementation: 36 is written in 11, 10, 12 bits and 96 in 13, 11, 13 bits (gamma, delta, omega); the length of k reaches 96 bits at k = 2^83 (delta) and 2^82 (omega); log₂(10^29) = 96.3; log₂(10^40/(2·10^11)) = 95.3.
* **Consistency of Sections 1 to 7.** Every reference to a theorem, proposition or section points at a statement that says what the reference needs. Notation is defined before use except as listed in finding 8. Line 585 of Section 9 now says what μ^c does on the small machine in the worlds that do not halt, which agrees with line 106.

## Counterexample attempts

* **Monotonicity of σ^L.** A finite history at whose end the pointer hangs. Extending it only adds halting runs. Failed.
* **"Widest".** Looked for a run in which μ^c gives a rank less than a constant times what μ^L gives. Failed.
* **Theorem 3 for μ^c.** The runs that write ♦^N 0 0 0 ⋯, where the look-ahead pointer "the last ♦ before the first 0" has constant weight. The total on rank N is at most c·M(♦^N 0), which is O(m(N)). Failed.
* **Theorem 4 for look-ahead pointers.** Tried to exceed C·m(n) in a finite ♦-only history. Failed.
* **Proposition 9(a), (b), (d).** N = 1; n = N; k = 0; d = 0; a partial last doubling in the fourth semimeasure; odd N in (d). Failed.
* **Proposition 9(c), first sentence, partial last doubling.** The rank 2^k always exists. Failed.
* **Proposition 9(c), last sentence, partial last doubling.** N = 2^k. Succeeded (finding 3); confirmed in the four-mode language.
* **2^(−k)·m(d) ≥ c/N.** d = 0 and N = 2^(k+1) − 1. Failed.
* **Table, row 3, open column.** N = 2^(k+1) and N = 2^(k+1) + 2, where the last half does not contain 2^k. It contains 2^(k+1). Failed.
* **Table, rows 5 and 6.** N₁ = 2^k, where one rank of the doubling exists. Its weight is a constant. Failed.
* **Line 342 read for a single rank.** The last rank of the shorter world, random in its doubling, against d = 1. The shift is about k bits. This succeeds against that reading, which the note does not assert (finding 4).
* **K(d) as the size of the shift.** d = k, and k = 2^a with d < k. Succeeded (finding 4).
* **K(d) as a bound in all closed worlds, with V_j.** ⌊log H(j)⌋ is simple given j, so the doublings near the end of V_j are not dear. Failed.
* **The same with worlds that are clock-like up to a dear end** (♦^(N−1), a long complex gap, one ♦; or ♦^(2^k) followed by V_j). The first 0 is a cheap marker next to the doubling. Failed.
* **The same with V′_j.** Succeeded (finding 1).
* **The gap pointer.** A history that starts without ♦; a world of one being-moment; adjacent ♦; g longer than what follows the last ♦. The stated conditions cover all four. Failed.
* **V_j.** Cheap pointers of the form "the first ♦ after a gap of at least g′". Any program that points at rank H(j) in V_j gives H(j) from j. Failed.
* **Section 7, second bound.** Looked for a member with a₁ much smaller than a₀. Impossible, since N_g is computable from N_(g+1). Failed.
* **Section 7, lower end of the conclusion.** The member n = 2^g + g + d*. Succeeded (finding 2).
* **Section 7, the conditional statement.** Computed with omega weights at g = 36. It holds. Failed.
* **The remark on d = 96.** The lengths are right. The cap is lower at k = 36 (finding 6).
* **The additional statement.** j > b; d > s; the top length class; k = 0: the last three give remark (i). The fixed-k reading with k = 2^a: succeeded (remark (ii)).
