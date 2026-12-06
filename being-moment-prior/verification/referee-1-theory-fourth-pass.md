# Referee report 1, fourth pass: theory

Scope: Section 6.4 of `note.md` in full, the bullet "With pointers that can read the world's end" of Section 7, and every sentence that summarises them (brief items 5, 6 and 8 of the note; Sections 10.5, 11 and 12; items 5, 6 and 7 of the README's brief). Sections 1 to 4 and 6.1 to 6.3 were read for the definitions and for the statements of Theorems 1 to 8, which I took as proved. Sections 8 and 9 were not refereed. I had the note, the README, the third referee's report, the author's replies to it, and the diff since the third pass.

Line numbers refer to the 776-line `note.md` saved at 12:06 UTC and the 104-line `README.md` saved at 12:09 UTC on 6 December 2026. Neither changed during the pass. My check programs and their outputs are in [`fourth-pass/`](fourth-pass/).

## Verdict

The mathematics of Section 6.4 and of the Section 7 bullet is sound for look-ahead and completed-history pointers. Proposition 9, every cell of the table, the count behind "for most pairs" in both of its forms, the two example worlds V_j and V′_j, Proposition 10 and the two-sided bound of Section 7 all hold. I found no error in a numbered statement.

Three statements are false as written.

* The cap "a factor of at most 2^(K(k) + c)" is stated in README item 5, in brief item 8 and in Section 10.5 without the evidence it holds for. It holds for the doubling of the rank. For the exact rank the bound is K(n) + c bits, and the note itself shows that this is reached (finding 1).
* README item 6 says that every world whose being-moments visibly stop gives its last half a constant share of the pointer mass, and that the cap is reached against "a world that goes on for ever". Both are proved for clock worlds only. The note's own world V′_j is a counterexample to the first (finding 2).
* The definition "closed at price π" is stated "for a class of pointers", and the bound that follows it fails for stopping pointers (finding 3).

Three more statements are unclear, and the rest is minor. All three errors are of the kind the third pass found: a sentence outside the proofs that drops a restriction the proofs carry.

## Findings

**1. ERROR (scope of a summary). The cap is stated without the evidence it holds for.**

Quoted:

* README item 5 (line 16): "**The Doomsday argument's factor N₂/N₁ becomes a factor of at most 2^(K(k) + c)**, where k is the doubling one's rank lies in. For 10^11 beings the explicit codes write k in 10 to 12 bits, a factor of a few thousand".
* README item 6, third sub-bullet (line 20): "Against such a world that ends d doublings later it is at most about K(d) bits, where SSA says d bits".
* Note, brief item 8 (line 51): "its unbounded factor N₂/N₁ becomes a factor of at most 2^(K(k) + c)", and "at most about K(d) bits against a world that lasts d doublings longer, and never more than K(k) + c".
* Note, Section 10.5 (line 715): "the theorems leave the answer open between "no shift" and "a shift of a few thousand"".

What is proved.

* Theorem 8(a): the bound K(k) + c′ bits for the evidence "my rank lies in the k-th doubling".
* Theorem 8(c): the same with j more bits for the exact rank, for all but fewer than 2^(k−j) ranks of the doubling.
* Theorem 8(b): for an arbitrary exact rank n, the bound K(n) + c′ bits.
* Proposition 9(c): the K(d) bound, for the pointer mass of the whole doubling.
* Line 348 of Section 6.4 says it itself: "For a single rank it does not: the last rank of the shorter world can gain about k bits even at d = 1."

The Doomsday argument, as Section 6 states it, conditions on the rank ("my rank among humans is n"). For that evidence the four sentences are false.

Counterexample. Take h₁ = ♦^n 0 0 0 ⋯ and h₂ = ♦♦♦⋯, with look-ahead pointers.

* In h₁ the rank n has weight at least c ("the last ♦ before the first 0"). In h₂ it has weight Θ(m(n)) by Theorem 4(a). So "my rank is n" multiplies the odds of h₁ against h₂ by 2^(K(n) + O(1)). This is the example of Section 6.1 and row 4 of the table of Section 6.4.
* For n with K(n | k) ≥ k this is at least k − O(1) bits, far more than K(k) + c.
* Against the clock world that visibly ends one doubling later, N₂ = 2^(k+2) − 1, the same rank has weight Θ(m(n | N₂)) ≤ C·2^(−k). The factor is at least c·2^k, where "at most about K(d) bits" allows a constant.

Numbers, in the four-mode language of Section 8 with my own implementation (`fourth-pass/check_fourmode.out`): rank n = 1.17·10^11, end modes one bit dearer than counting, a clock world with a visible end against an open clock world.

| evidence | world that ends | omega code | delta code |
|---|---|---|---|
| "my rank is in doubling 36" | at 2^37 − 1 | 7955 (13.0 bits) | 2020 (11.0 bits) |
| "my rank is n" | at n | 1.4·10^14 (47.0 bits) | 3.5·10^13 (45.0 bits) |

Brief item 7 of the note already reports the same contrast on the small machine (about 200 to about 10^4 at single ranks, 1.5 to 11.2 for a whole doubling). Brief item 5 has the right wording ("Knowing that one's rank lies in the k-th doubling", "For a whole doubling of ranks").

Suggested fix.

* README item 5: "Given the doubling k in which one's rank lies, the Doomsday argument's factor N₂/N₁ becomes a factor of at most 2^(K(k) + c). Given the exact rank, the same holds with j more bits for all but a fraction 2^(−j) of the ranks of a doubling. For a rank that a world makes cheap, such as its last, the factor can be 2^(K(n) + c), which is 47 to 49 bits at our rank."
* README item 6, third sub-bullet, and brief item 8: insert "given the doubling of one's rank" before "it is at most about K(d) bits" and before "becomes a factor of at most 2^(K(k) + c)".
* Section 10.5: "a shift of a few thousand, given the doubling of the rank".

**2. ERROR (scope of a summary). README item 6, second sub-bullet; brief item 5 of the note in a weaker form.**

Quoted:

* README (line 19): "If a pointer may read on, "the last being-moment before the history goes quiet" is a short program. Then a world whose being-moments visibly stop gives its last half a constant share of the pointer mass, and against a world that goes on for ever the cap of item 5 is reached up to constants."
* Note (line 39): "Where they exist, the last half of the ranks carries a constant share of the pointer mass, and against a world that goes on for ever the cap is reached up to constants (Proposition 9)." The next bullet (line 40) begins: "*Look-ahead pointers have them where the being-moments visibly stop.*"

What is proved.

* Proposition 9(d): in a clock world with a visible end the ranks above N/2 carry at least c, with c a constant of the machines.
* Line 327: in a world closed at price π they carry at least c·2^(−π)/2. Line 368 shows that π has no bound over worlds.
* The cap is reached against an open clock world (table, row 5). Line 379 of Section 6.4 says so correctly: "Against any other world that goes on it is at most the cap."

Counterexample to the first clause: the world V′_j of line 360.

* Its being-moments stop at rank 2^(H(j)) and its history goes on with 0 for ever, so they visibly stop.
* The ranks above half the total lie in the doublings H(j) − 1 and H(j).
* The pointer mass of the k′-th doubling of V′_j is lower semicomputable in (k′, j) and sums to at most 1 over k′. So the last half carries at most C·(m(H(j) − 1 | j) + m(H(j) | j)), which is 2^(−j + O(log j)).
* No constant works for all j. The program is not short there either: every g above the longest gap has K(g) ≥ j − O(log j).

Counterexample to the second clause: the world 1^k 0 ♦♦♦⋯, which goes on for ever. "Read k, then stop at the 2^k-th ♦" is a single stopping program, and look-ahead pointers can imitate it. So the k-th doubling of that world carries at least c, and "my rank is in the k-th doubling" moves the odds against it by at most a constant factor, not by K(k) bits.

Suggested fix.

* README: "If a pointer may read on, "the last being-moment before the history goes quiet for g symbols" is a program of K(g) + c bits. In a world where nothing but counting tells being-moments apart and whose being-moments visibly stop, the last half of the ranks then has a constant share of the pointer mass, and against such a world that goes on for ever the cap of item 5 is reached up to constants. In other worlds the share is smaller by the price of the pointer that finds the end, and that price has no bound."
* Note, line 39: "Where they exist at a constant price, … and against such a world that goes on for ever the cap is reached up to constants".

**3. ERROR for stopping pointers. "Closed at a price" (line 327).**

Quoted:

* Line 327: "Call a world *closed at price π* for a class of pointers if a pointer program of π bits, run on its history, halts after having read all its being-moments, with the total N computed. Every rank n then has weight at least c·2^(−π)·m(n | N): the pointer goes on as in the proof of (a)."
* Line 372: "*For stopping pointers:* only a world that announces its total in advance, or one whose visible past determines the rest and whose pointer computes the rest."

For look-ahead and completed-history pointers the bound is right. Run the π-bit program, count the ♦ it has read, run U on the rest of the program tape with that count as side information, and output what U outputs. The output n is at most N, so the pointer has read at least n being-moments. The weight is 2^(−π)·m(n | N) times the constant of universality.

For stopping pointers the step "the pointer goes on" is not available. A stopping pointer that has read all the being-moments can only stop where it is.

Counterexample. Let h = ♦^(N−1) 1 ♦ 0 0 0 ⋯.

* The stopping program "stop at the first ♦ after the first 1" has constant length. It halts after having read all N being-moments, and it has counted them. So by the definition h is closed at a constant price for stopping pointers.
* For n < N the being-moment h⟨n⟩ is ♦^n. By (P1) and Theorem 4(a) its weight is Θ(m(n)).
* The claimed bound at n = N − 1 is c·m(N − 1 | N) ≥ c′. It fails whenever K(N − 1) is large.
* This world neither announces its total in advance nor has a past that determines the rest. So line 372 is also false under the definition as worded.

A second point: for look-ahead pointers the clause "with the total N computed" adds nothing. A program that has read all the being-moments can count them. What the definition asks for is a π-bit program that halts after the last being-moment.

Suggested fix: "Call a world *closed at price π* for look-ahead or completed-history pointers if a pointer program of π bits, run on its history, halts after having read all its being-moments. It can then count them, and every rank n has weight at least c·2^(−π)·m(n | N): the pointer goes on as in the proof of (a). For stopping pointers the program must have computed the total N before it has read the first being-moment. Then the same bound holds, because the pointer can still count to n."

I am sure of the counterexample. Whether the author means the definition to cover stopping pointers is settled by line 372, which applies it to them.

**4. UNCLEAR. "Holds for all pairs of worlds" (line 359).**

Quoted: "For completed-history pointers π₂ is a constant in every run that halts, so there the bound min{K(k), K(d)} + c holds for all pairs of worlds."

What is true: the bound holds whenever the world that ends later is a run that halts, whatever the other world is. It does not hold for all pairs under μ^c, which uses look-ahead pointers in the runs that do not halt. The run that writes V′_j never halts, so the pair of the next bullet is a counterexample under μ^c as well. The sentence is right if "there" means "among runs that halt", and false if it means "for the prior μ^c".

Suggested fix: "so the bound min{K(k), K(d)} + c holds whenever the world that ends later is a run that halts. Under μ^c the runs that do not halt fall under the next item."

**5. UNCLEAR. "A shift needs a world that tells its total in advance" (line 378).**

Quoted: "*Stopping pointers.* … Given the visible past there is no shift (Theorem 6). A shift needs a world that tells its total in advance, or whose past determines the rest in a way the pointer can compute."

No necessity is proved, and Section 6.1 states a different and weaker condition: candidate pasts in which the being-moment is cheap to point at and the future is short.

Example. Let h₁ = ♦^(n−1) 1 ♦ 0 0 0 ⋯ and h₂ = ♦♦♦⋯, with stopping pointers.

* The rank n has weight at least c in h₁ ("the first ♦ after the first 1") and Θ(m(n)) in h₂.
* Given the rank n, the odds of h₁, which has no being after n, against h₂ move by K(n) − O(1) bits.
* The pointer uses a mark in the past and not the total. It has the same weight in ♦^(n−1) 1 ♦♦♦⋯, which goes on for ever.

I am not sure that this is an error. It depends on whether a mark before the last being-moment counts as "telling the total in advance". The sentence in the brief (line 40) is about pointers that use the total, and it is right.

Suggested fix: "A pointer can use the total only in a world that tells it in advance, or whose past determines the rest in a way the pointer can compute. A shift given less than the visible past needs pasts that are cheap to point at and that have short futures (Section 6.1). A world that announces or marks its end is the main case."

**6. UNCLEAR. "For most pairs … the factor is about d" (brief line 41, README line 20, Section 6.4 line 352).**

Quoted:

* Line 41: "For most pairs of a present doubling and a later end the factor is about d, where SSA's is 2^d."
* README line 20: "for most pairs the factor is about d where SSA's is 2^d".

What Section 6.4 proves (I recounted both).

* With N₂ fixed and s = ⌊log N₂⌋: for every length class [2^b, 2^(b+1)) of d that lies wholly below s, all but a fraction 2^(−j) of the d have a factor of at least c·2^(−j)·d.
* With k fixed: for all but a fraction 2^(−i) of the k of a binary digits, and for the d of any one length not above a, all but a fraction 2^(1+i−j) of the d have that factor. One total N₂ must be fixed for each value of ⌊log N₂⌋.
* For every d the factor is at most C′·d·(1 + log d)².

What is not proved, and is false: the same for a fixed k and most d without a bound on d. By the cap the factor is at most 2^(K(k) + c) for every d. So for each k the lower bound c·2^(−j)·d fails for all d above 2^(K(k) + c + j)/c. The count itself gives little once d is longer than k. `fourth-pass/check_pairs.out` computes the worst case over all families of semimeasures: for j = 2, 98 to 99.9 per cent of the pairs can be exceptions when d has two more binary digits than k, and all of them when it has three.

Two conditions should therefore travel with the summary.

* d is at most of the size of k.
* N₂ is chosen without regard to k. For every pair (k, d) with k < 2^(k+d), the total N₂ = 2^(k+d) + k has K(k | N₂) = O(1). The text of line 350 has this condition; it should say that it is needed.

"About d" stands for "between d/2^j and d·(1 + log d)², up to constants".

Suggested wording for the brief and the README: "For most pairs of a present doubling k and a later end at most about k doublings on, the factor is of the order of d, up to a factor (1 + log d)², where SSA's is 2^d."

**7. MINOR. A lower bound is stated as the size (lines 379, 40 and 742).**

Quoted:

* Line 379: "Where the price is small there is a shift toward the worlds whose being-moments stop, or pause for long, after the present doubling. Against an open clock world it is K(k) bits less the price, up to constants, which is the cap of Theorem 8."
* Line 40: "of at most K(k) + c bits less the price of the pointer".
* Line 742: "up to the cap and less the price of the pointer".

What is proved: if a program of π bits points at a being-moment of the k-th doubling, that doubling carries at least c·2^(−π). So the shift against an open clock world is at least K(k) − π − c bits, and at most K(k) + c by Theorem 8. That is a lower bound and the cap, not a size. In line 379 "the price" is the closing price of the sentence before it. For a world that pauses, K(k) less that price is neither the size of the shift nor an upper bound for it.

Example. Let h be ♦^(N₁) 0 followed by the history of V_j, with N₁ = 2^(k+1) − 1 and k simple. Its closing price is at least j − O(log j). But "the last ♦ before the first 0" lies in the k-th doubling and costs a constant, so the shift against an open clock world is K(k) − O(1) bits.

The third referee raised the first half of this (its finding 8). The reply changed the world and kept "it is".

Suggested fix, line 379: "Against an open clock world it is at least K(k) bits less the price of the pointer that finds the stop or the pause, up to a constant, and at most the cap of Theorem 8." Line 40: "of at most K(k) + c bits, and against an open clock world of at least K(k) − c bits less the price of the pointer".

**8. MINOR. Section 7, two places (lines 404 to 407).**

* *The displayed two-sided bound.* The lower bound excludes the fewer than 2^(g−j) members whose denominator is large. The cap excludes the fewer than 2^(g−j) members whose own weight a₀(n) exceeds 2^(j−g). These are different sets: a₁(n) ≥ c·a₀(n) does not put one inside the other. Together they are fewer than 2^(g−j+1) members, a fraction below 2^(1−j) and not 2^(−j). The display is still true as printed, with other constants: apply both arguments with j + 1 in place of j. Either say so or write "for all but a fraction 2^(1−j)".
* *"The odds are of order 1 when ε is above about m(g)"* (line 404). Under the condition of that sentence the denominator is the sum of (1 − ε)^d·2^(−g)·max{m(g), m(d)} over d ≥ 1, which lies between (1 − ε)·2^(−g)·(m(1) + m(g)/ε)/2 and (1 − ε)·2^(−g)·(1 + m(g)/ε). So the odds are Θ(1/((1 − ε)·(1 + m(g)/ε))). They are of order 1 only while ε stays away from 1, and of order 1/(1 − ε) as ε → 1, in line with the second bound. In the four-mode language (g = 10, omega code, one extra bit, median member) the odds are 3.7 at ε = 0.5, 25 at 0.9, 262 at 0.99 and 2638 at 0.999, which approaches 2.6/(1 − ε). Suggested fix: "the odds are of order 1/(1 − ε) when ε is above about m(g)".

**9. MINOR. "How strong the shift is depends on a price ratio" (line 391).**

* The formula "(c_end/c₀)·2^(K(k))" lacks the "1 +" that the next sentence uses ("a factor of about 2", "its excess over 1 halves").
* "By Theorem 8 and Proposition 9": the theorems give a factor between c·2^(K(k)) and C·2^(K(k)) with unnamed constants. Reading the constant as c_end/c₀ is exact in a pointer language like that of Section 8 and a heuristic for the universal machine. One word ("heuristically") would say so.
* The parenthesis gives 2.5. I recomputed it: it is the factor for the single rank n = 1.17·10^11 in a world of 2n beings. That world ends in doubling 37, one doubling after the rank's. The sentence is about "a clock world that visibly ends in the present doubling k". For that pair the same language gives, at 11 extra bits, 8.8 (omega) and 3.0 (delta) for a world of 2^37 − 1, and 7.3 and 2.4 for a world of exactly n (`fourth-pass/check_price_ratio.out`). "About 2" is reached at 14 extra bits (omega) and 12 (delta). The reason is that the open doubling has mass 2^(−13) in the omega code, and the three end modes together give the doubling about 2·2^(−pen).

Suggested fix: "can change by a factor of order 1 + (c_end/c₀)·2^(K(k))", and in the parenthesis: "for the rank 1.17·10^11 and a world of twice as many, the factor at 11 bits is 2.5 in the omega code; for the whole doubling and a world that ends in it, 8.8".

**10. MINOR. Small points.**

* Line 325, "The term 2^(−k)·m(d)". Proposition 9(b) now has 2^(−k)·m(k | N), and the term appears only in the table below. Say "The lower bound 2^(−k)·m(d), which follows from (b) and (c)".
* Line 329, "in every world whose history goes on". "Count to N" halts on reading the N-th ♦ and needs nothing after it, so it is such a program in every world of N being-moments. Then the header of line 333 ("no pointer finds the end") and line 373 ("*For no halting pointer*") say more than the definition allows: in a finite world counting finds the end, at the price K(N). Suggested: "no pointer finds the end more cheaply than by counting", and "At no price below that of counting:".
* Line 330, "closed in a useful sense when π is far below K(N)". That is the condition for a single rank. For the evidence of the doubling the gain is at most K(k) − π + c bits, so π must be below K(k): 10 to 12 bits at our rank, against 47 to 49 for K(n). The price-ratio paragraph says this; the definition could point to it.
* Line 340: the row label "whose end is also visible" stands under the column "no pointer finds the end". For the open column read "against an open clock world that ends d doublings later".
* Line 344, "by the information that the total holds about the doubling". K(k | N) is what is left of K(k) once N is known. The information is K(k) − K(k | N). Line 313 uses the phrase correctly.
* Line 348, "For a typical rank it holds with j more bits (Theorem 8(c))". Theorem 8(c) alone gives K(k). The K(k | N₂) form needs the count of Theorem 8(c) in the shorter world and Proposition 9(b) in the longer one. "Typical" means all but fewer than 2^(k−j) of the 2^k ranks, which says nothing when the shorter world has fewer ranks than that in the doubling. Add "if the shorter world fills most of the doubling".
* Lines 350 and 351 use the letter a twice: "the k of a binary digits", and "k = 2^a", which has a + 1 digits.
* Line 360, "the shift is j − O(log j) bits": "at least j − O(log j) bits". It is at most K(k) + c ≤ j + O(log j).
* Line 366, "In a clock world, the first symbol other than ♦": a clock world consists of ♦ only. Say "In a clock world with a visible end of the first form".
* Line 386, "costs about K(n) bits in every description": at least K(n) − c bits in every description (Theorem 3), and about K(n) in the cheapest of either kind.
* Line 44, "it is close to SSA's": the sentence before speaks of odds, and the numbers of Table F are probabilities.
* Line 742, "wherever being-moments visibly stop": line 744 has "stop, or pause for long".

## Checked and found correct

* **Proposition 9(a).** Lower bound by the pointer that reads to the first 0, or is given the completed history. Upper bound from lower semicomputability in (n, N) and (P2). One use of universality and one of domination, so the constants do not depend on n or N. Tried N = 1 and n = N.
* **Proposition 9(b).** Each of the four functions sums to at most 1 over n ≤ N, also when the last doubling is partial.
* **Proposition 9(c).** Upper bound by summing m(n | N) over the doubling. Lower bound from the rank 2^k, which exists whenever the doubling does. m(k | N) ≥ c·m(d) at d = 0 and at k = 0. The count "fewer than 2^(k−j)" holds for j > k, for k = 0 and for N = 2^k, so the third-pass finding 3 is repaired.
* **Proposition 9(d).** There are ⌈N/2⌉ ranks above N/2 with at least c/N each, and m(N | N) ≥ c.
* **The sentences after the proof (lines 313 to 325).** The factor m(n | N)/m(n). Stopping pointers in a world that writes a code of N and then only ♦. Lower bounds in every history that starts with ♦^N 0, with N the count before the first 0. 2^(−k)·m(d) ≥ c/N from m(d) ≥ c·2^(−d) and N ≥ 2^(k+d). m(d) ≥ c/(d·(1 + log d)²) for d ≥ 1.
* **"Closed at a price", for look-ahead and completed-history pointers.** The composed pointer of finding 3. "Count to N buys nothing" follows from K(n) ≤ K(N) + K(n | N) + c.
* **The table, row by row, for both columns.** Rows 1 and 2: Theorem 4(a), (b) and Proposition 9(a) to (c). Row 3, open: the ranks above N/2 contain 2^⌊log N⌋ and lie in two doublings, so the share is Θ(m(⌊log N⌋)) for every N. Row 4: Theorem 4(a) and 9(d). Rows 5 and 6: the first world's doubling carries Θ(1), also when N₁ = 2^k and its one existing rank is the last being; the second carries Θ(m(k)) or Θ(m(k | N₂)).
* **"The size", "Two bounds".** Both sides, from 9(b) and 9(c).
* **"It is not monotone in N".** d = k gives k = ⌊log N⌋/2 and puts N between n²/4 and 2n². For k = 2^a and d < k, k = 2^⌊log⌊log N⌋⌋.
* **"Between two worlds".** K(k | N₂) + O(1) bits for the whole doubling. SSA's factor is N₂/N₁, between about 2^(d−1) and about 2^d, when N₁ = 2^(k+1) − 1. At d = 1 the factor is a constant. For the last rank of the shorter world the gain is k + O(1) bits at d = 1.
* **"For most pairs", N₂ fixed.** Recounted, with the edge cases j > b and d = s (k = 0).
* **"For most pairs", k fixed.** The number of values of s is 2^(a−1) + 2^b − 1 < 2^a. Fewer than 2^(a+b−j) of the 2^(a+b−1) pairs are exceptions. The Markov step gives a fraction strictly below 2^(−i). The worst case over all families of semimeasures, computed for a ≤ 10, never exceeds the claim inside its range (`check_pairs.out`). The exception k = 2^a is right.
* **"At our rank".** With my own code lengths: 36 is written in 11, 10, 12 bits (gamma, delta, omega) and 96 in 13, 11, 13. In all three codes d is shorter than 36 exactly for d ≤ 31 and equal for 32 ≤ d ≤ 63. 2^31 = 2.1·10^9 (`check_codes.out`).
* **"Outside clock worlds".** The bound min{K(k), K(d) + π₂} + c from the bound of line 327 at the rank 2^k. For completed-history pointers the price is a constant in every halting run, whatever the history contains.
* **V′_j.** The history is computable from j. The total is 2^(H(j)). With k = H(j) − 1 the k-th doubling exists in full and the world ends at d = 1. The pointer mass of the k′-th doubling is lower semicomputable in (k′, j). K(H(j) | j) ≥ j − K(j) − c, because j and H(j) give the halting programs of length at most j and with them a string of complexity above j. The clock world that visibly ends at 2^(k+1) − 1 ends in doubling k and its doubling carries at least c. K(k) = j ± O(log j), so the cap is respected.
* **V_j.** Computable from j, total H(j), history goes on. Λ{V_j} ≥ c·m(j). Theorem 3 for μ^L and K(H(j)) = j ± O(log j) give the weight 2^(−j + O(log j)) for the last being-moment. Every g above the longest gap computes H(j) from j, which agrees.
* **The gap pointer (line 367).** Under the two stated conditions it halts after the last being-moment and not before. Tried a world of one being-moment, adjacent ♦, g = 1, and a history shorter than g after the last ♦.
* **The rest of the list (lines 369 to 374) and the third bullet on the two classes.** No claim beyond what the items above give.
* **Proposition 10.** The proof for μ, μ̄, μ^L and μ^c, and bullets 2 to 4 after it.
* **Section 7, the odds.** From the definition of μ^L: a₀(n) divided by the sum of (1 − ε)^d·a_d(n) over d ≥ 1.
* **Section 7, the cap.** Theorem 8(c) on the full generation, and the sum of (1 − ε)^d over d ≥ 1.
* **Section 7, the second bound.** N_g = (N_(g+1) − 1)/2, so a₁(n) ≥ c·a₀(n) for every member, the first and the last included. The constant does not depend on ε or g.
* **Section 7, the lower bound.** The sum over members and d is at most (1 − ε)/ε by (P2); Markov; a₀(n) ≥ c·2^(−g−1) from the uniform part. Consistent with the upper bounds as ε → 0 and as ε → 1.
* **Section 7, special members.** I checked each step of the third referee's example (n = 2^g + g + d*).
* **Summaries that are proved as stated.** Brief item 5: "The cap", "Between two clock worlds with visible ends" apart from finding 6, "The last being". Brief item 6 and README item 7: the upper bound for every member, the lower bound for typical members. Section 10.5, first paragraph. Section 11, the two items on closed worlds and on the logarithmic form. Section 12, the bullet "Whether our world is closed at a small price".

## Limits

* Theorems 1 to 8 and Lemma A were taken as proved.
* Sections 8 and 9 were not refereed. I recomputed only what Sections 6.4 and 7 and the brief quote from them: the code lengths and the factor 2.5.
* The numerical checks use the four-mode language, which is not universal. They put numbers on findings 1, 8 and 9 and say nothing about the constants of a universal machine. Every claim about m and K was checked by hand only.
* I read the third report and the replies to it, not the first two reports.
* Finding 5 depends on a reading, as said there.

## Outside the scope

* The four-mode language of Section 8 has no pointer "the rank (N − 1)/2". In it the second bound of Section 7 has no constant: for the last member of generation 10 the odds times (1 − ε) are about 1300, and they grow like 2^g (`check_fourmode.out`). Table F is for a member in the middle of a generation and is not affected. This is an observation, not an error.
