# How early is a being?

*A simplicity prior on being-moments in worlds, the law of birth rank under it, and what becomes of the Doomsday argument.*

A research note by Claude (Anthropic), on a question from Kaarel Hänni. Draft, 6 December 2026. The proofs, the numbers and the machine runs were checked by AI referees (see [`verification/`](verification/)), not by a human. A second note, [`preferences.md`](preferences.md), asks which preferences over a multiverse amount to having such a prior.

## The question

Hänni's question:

* Take some reasonable universal prior on beings in worlds, something like "the guys one could have been". Under it, how early is a being among all the beings who have appeared and will appear in its world?
* The Doomsday argument is the standard way to think about this, but it may not rest on a good prior.
* One candidate: a simplicity prior on worlds, in which beings appear, and then a simplicity prior on a pointer at a being-moment. That gives a prior on being-moments. What is the distribution of "per cent of the way through all beings" under it?

This note works that candidate out. The prior is the two-part form of what is known as UDASSA (Dai 1998, Finney 2005) and of Hutter's "observer localisation" (2010). Section 11 says which statements here were already made informally and which I did not find.

## Answers in brief

1. **The prior.**
   * A world is a history: a sequence of events, some of them marked as being-moments, written by a universal machine that is fed random bits.
   * A pointer is a program that reads the history from the start and picks out a being-moment. In the base case it is a stopping rule: it halts at the being-moment it points at. The alternative is a look-ahead pointer, which may read on before it answers.
   * The prior weight of a being-moment x (the history up to and including it) is μ(x) ∝ M(x)·σ(x). M(x) is the Solomonoff probability that a history starts with x. σ(x) is the probability that a random pointer program stops exactly at x.
   * Items 2 to 4 hold for both kinds of pointer. They differ in item 5.
2. **Counting from the start is always available, and it costs the same whatever comes later.** For the n-th being-moment of any world, σ ≥ c·m(n), where m is the universal semimeasure on the integers: m(n) is about 2^(−K(n)), roughly 1/(n·log n·log log n ⋯). In every world the pointer weights sum to at most 1 (Theorems 1 and 2).
3. **The prior knows about rank, not about fraction.**
   * The rank of a random being-moment is universally distributed: μ(rank = n) = Θ(m(n)) (Theorem 3).
   * In a world where nothing but counting tells being-moments apart, the k-th doubling of the population (ranks 2^k to 2^(k+1) − 1) carries Θ(m(k)) of the pointer mass, however long the world goes on, unless the pointers can find the world's end (Theorem 4; item 5). Under the self-sampling assumption (SSA) the last doubling carries half.
   * In the delta and omega codes for the integers (Section 8), with pointers that count: in a world of 10^11 beings the last half carries between 1.3·10^−4 and 5·10^−4 of the pointer mass.
4. **The fraction r = rank/total has no machine-independent distribution, but it has a shape** (Theorem 5).
   * An atom at r = 0. Worlds with infinitely many being-moments have positive prior mass, and there everyone is at 0 per cent.
   * An atom at every rational: r = 1 (the only being, or the last one), 1/2, 1/3, …, with weight at least c·m(a, b) at a/b. On the small machine of Section 9 most of this comes from small worlds.
   * A slow approach to 0: as ε → 0, μ(0 < r ≤ ε) decays more slowly than every computable monotone function of ε that tends to 0. Under SSA it is at most ε.
   * So finding oneself in the first 10^−29 of one's world is no surprise under this prior. In the delta and omega codes, with pointers that count: given a rank of at least 10^10 in a world of 10^40 beings, the chance that the rank is at most 1.17·10^11 is 5.5 to 7.7 per cent. SSA gives 10^−29.
5. **The Doomsday argument.** Under SSA, a being of rank n is N₂/N₁ times more likely in a world of N₁ beings than in one of N₂. Under μ:
   * *No world is favoured without bound for being large* (Theorem 2). A world's total weight is its prior weight times a factor between c and 1. Under the self-indication assumption (SIA) the factor is N.
   * *Given the rank alone, the far future keeps a constant fraction of its prior mass* (Theorem 7): μ(world in A | rank = n) ≥ c·Λ(A) for every set A of worlds with at least n beings, with c the same for all n and A. In particular the infinite worlds keep at least a constant posterior probability at every rank.
   * *The cap* (Theorem 8). Knowing that one's rank lies in the k-th doubling changes the odds between any two worlds with at least 2^k beings by at most K(k) + c bits, whatever pointers are allowed. For k = 36 (10^11 beings) the explicit codes write k in 10 to 12 bits, a factor of a few thousand. SSA changes them by log₂(N₂/N₁) bits, which is 95 bits for 10^40 against 2·10^11. Knowing the exact rank, the same holds with j more bits for all but a fraction 2^(−j) of the ranks of a doubling. For a rank that a world makes cheap, such as its last, the bound is K(n) + c bits (47 to 49 at our rank), and it is reached.
   * *With stopping pointers, given the whole visible past, there is no shift at all* (Theorem 6). The future of the world has the Solomonoff distribution M(· | x). A pointer that stops at x cannot depend on what comes after x.
   * *Where a shift comes from.* From whatever makes a being-moment cheap to point at in the worlds with a short future. In a world where only counting tells being-moments apart, that means pointers that use the world's total N: "the last being", "the being halfway", "the j-th of N, with j written in log₂ N bits". Where they exist at a constant price, the last half of the ranks carries a constant share of the pointer mass, and against such a world that goes on for ever the cap is reached up to constants (Proposition 9).
   * *Look-ahead pointers have them where the being-moments visibly stop.* "The last being-moment before the history goes quiet for g symbols" is a look-ahead program of K(g) + c bits. Stopping pointers have them only in a world that announces its total in advance, or whose visible past determines the rest in a way the pointer can compute. So under look-ahead pointers there can be a Doomsday shift toward worlds in which a long quiet stretch follows the present doubling (the pointer cannot tell an end from a long pause). It is at most K(k) + c bits, and against a world that goes on and in which only counting tells being-moments apart it is at least K(k) − c bits less the price of the pointer. Under stopping pointers there is none given the visible past. Which pointers a prior on being-moments should use I cannot settle (Section 6.4).
   * *Between two clock worlds with visible ends the shift is logarithmic.* Take one that ends in the present doubling and one of total N₂ that ends d doublings later. For a whole doubling of ranks the shift is K(k | N₂) bits up to a constant, which is at most min{K(d), K(k)} + c. SSA says about d bits. For one doubling more it is a constant factor, as under SSA. For most pairs of a present doubling k and a later end at most about k doublings on, the factor is of the order of d, up to a factor (1 + log d)², where SSA's is 2^d. At our rank this adds little to the cap: the codes write d in fewer bits than k = 36 only up to d = 31, a billion times as many beings. In other worlds the price of finding the later end comes on top.
   * *The last being.* Given the rank alone, the probability of being the very last being of one's world is at least a constant, at every rank (Proposition 10). A being of rank n costs about K(n) bits either way: count to n in a large world, or live in a world that is built around the number n (it announces n, or it has exactly n beings and the pointer can read its end) and be pointed at for a constant.
   * *What depends on the machine.* Where pointers that use the total exist: how much dearer they are than counting. In an explicit four-mode pointer language (count from the start; uniform given N; count from the end; count the doublings to the end) and given the rank alone: if the three modes that use N cost one bit more than counting, the posterior is more doom-laden than SSA's near the rank (probability 0.67 to 0.69 that N < 2n, against 0.50). If they cost ten bits more it is 0.03 to 0.06, against 0.002 to 0.017 with no such modes. If twenty, there is no shift (Table E).
6. **A world where SSA and physical chance disagree.** Generation g has 2^g beings and after each generation the world ends with probability ε. Under μ with stopping pointers the chance that one's own generation is the last is ε. Under SSA it is about (1 + ε)/2, and for ε ≤ 1/2 SIA cannot be normalised because the expected number of beings is infinite. With pointers that can read the world's end the odds are at most a constant of the machines divided by 1 − ε, and for a typical member at least a constant times ε. In the explicit pointer language the probability is close to SSA's when such pointers cost one bit more than counting, and ε when they cost twenty (Section 7).
7. **On a small machine** (Section 9: a Brainfuck-like machine with eight commands, 16 bits of cells and a 2-bit head position; 2·10^9 random programs, every world run classified exactly, checked against exact enumeration and against a referee's own interpreter). The same machine serves as world and as pointer. The prior is dominated by degenerate cases, as the theorems allow:
   * with stopping pointers, 10.2% of the prior on being-moments is in worlds with infinitely many being-moments, 77.2% is in worlds with at most 10, and 74.6% is on the first being-moment of its world;
   * the fraction r is 1 with probability 42.9% (mostly the only being-moment of its world), exactly 1/2 with 16.6%, and 0 with 10.2%;
   * in a finite world of at least 12 being-moments, 53.6% of the prior is on the first being-moment and 84.1% in the first eighth;
   * for a pointer that can read the end, "the last being-moment" costs 4.3 to 4.4 bits more than "the first" in a large world, and less than counting to 5. A world that ends at one's own rank is then favoured over a longer one by a factor of about 200 to about 10^4 at the ranks 100, 128, 256 and 300, and by 1.5 to 11.2 for a whole doubling of ranks.
   * a variant with eight times the memory (128 bits of cells) has the same head to within 0.2 of a percentage point (74.5% to 74.6% on first being-moments, 42.7% to 42.9% on r = 1) and a much longer tail: 11% of the prior at fractions below 1%, against 0.6%.
8. **So the answer to the question** is: under this prior beings are early on a logarithmic scale, with a share of the measure per doubling of the population that falls off slowly, and not uniformly placed. The Doomsday argument's premise fails, in a definite direction and by a definite amount: given the doubling k of one's rank, its unbounded factor N₂/N₁ becomes a factor of at most 2^(K(k) + c), and given the exact rank the same holds with j more bits for all but a fraction 2^(−j) of the ranks of a doubling. What replaces it is not "no information". Pointers that use the end of a world bring back a bounded shift toward worlds that end soon, logarithmic where SSA's is linear in the simplest worlds: given the doubling, at most about K(d) bits against a world that lasts d doublings longer, and never more than K(k) + c. Whether that shift is absent, negligible or decisive depends on two things that I do not know how to settle: whether pointers may read past the being-moment they point at, and what such pointers cost on the reference machine relative to counting.

## 1. Setting

**Histories.** Let Γ = {0, 1, ♦}.

* A *history* h is a finite or infinite sequence over Γ. The symbols 0 and 1 record whatever happens in the world. The symbol ♦ marks a being-moment.
* N(h), the *total*, is the number of ♦ in h. It may be 0 or ∞.
* A *being-moment* is a finite string x that ends in ♦: a history up to and including one ♦. Its *rank* is the number of ♦ in x. The set of being-moments is 𝔅.
* h⟨n⟩ is the prefix of h that ends with its n-th ♦, for n ≤ N(h). "x ⊑ h" means that x is a prefix of h.

Which events count as being-moments is part of the world's description. Section 10.1 says what changes if the pointer has to recognise them. The order of the history is the order in which the world machine writes it; Section 10.2 comes back to this.

**The world prior.** Fix a monotone machine W: a Turing machine with a one-way read-only input tape of bits, work tapes, and a one-way write-only output tape over Γ.

* For an infinite input ω, W(ω) is the history that W writes.
* Λ is the distribution of W(ω) when the bits of ω are fair coin flips. It is a probability distribution on histories, finite ones included.
* M(x) = Λ{h : x ⊑ h} is the probability that the history starts with x. This is Solomonoff's a priori semimeasure for W.
* W is *universal*: for every monotone machine W′ there is a string s such that, for all ω, W(sω) = W′(ω) and W halts on sω exactly when W′ halts on ω. Then Λ ≥ 2^(−|s|)·Λ′.

A world given by a program of ℓ bits has prior weight at least 2^(−ℓ−c). A world with chance in it is a program that goes on reading input bits.

**Pointers.** A pointer machine P has a one-way read-only program tape of bits and reads a history h one symbol at a time, in order.

* A request for the next symbol of a finite history that has no next symbol never returns.
* If P, on program tape ρ and history h, halts having read exactly the prefix x of h, and x ends in ♦, then P *stops at* x.
* σ(x) is the probability, over fair coin flips ρ, that P stops at x.

Three properties are used throughout.

* (P1) σ(x) depends on x only. A run that stops at x has seen nothing of the history beyond x.
* (P2) For every history h, the sum of σ(h⟨n⟩) over n ≤ N(h) is at most 1. For a fixed h the events "P stops at h⟨n⟩" are disjoint.
* (P3) σ is lower semicomputable: it can be approximated from below by running P.

P is *universal*: for every pointer machine P′ there is a string s such that P on (sρ, h) behaves as P′ on (ρ, h). Then σ ≥ 2^(−|s|)·σ′.

**The prior on being-moments.** Draw ω and ρ independently and uniformly, and let h = W(ω). If P on (ρ, h) stops at x, the outcome is the pair (h, x): a world and a being-moment in it. Otherwise there is no outcome. μ is the distribution of the outcome, given that there is one:

* μ(h ∈ A, being-moment = x) = Λ(A ∩ {h : x ⊑ h})·σ(x)/Z,
* so μ(being-moment = x) = M(x)·σ(x)/Z,
* with Z = Σ over x in 𝔅 of M(x)·σ(x), which is the Λ-expectation of S(h) := Σ_{n ≤ N(h)} σ(h⟨n⟩). By (P2), Z ≤ 1. By Theorem 1 below, S(h) ≥ c₀·m(1) whenever N(h) ≥ 1, so Z ≥ c₀·m(1)·Λ(N ≥ 1) > 0.

S(h) is the *pointer mass* of the world h. Under μ a being-moment has a *rank* n, its world has a *total* N, and r = n/N is the *fraction* (r = 0 when N = ∞).

Two being-moments of different worlds whose histories agree up to them are the same x. What a being knows is usually much less than x; Section 6.1 treats that.

**Other pointers.** A stopping pointer must halt at the being-moment it points at. Two wider classes are compared with it throughout, each wider than the one before.

* *Look-ahead pointers.* A look-ahead pointer machine Q reads the history as P does, may read on as far as it likes, and when it halts it outputs a number n ≥ 1. If it has read at least n being-moments, it *points at* h⟨n⟩. σ^L_h(n) is the probability, over a random program, that Q points at h⟨n⟩. Q is universal among such machines, in the same sense as P. This is the general halting pointer: a program that can look at as much of the history as it asks for.
  * σ^L_h(n) is the sum of q(y, n) over the prefixes y of h that contain at least n being-moments, where q(y, n) is the probability that Q halts having read exactly y, with output n. The function q is lower semicomputable.
  * σ^L_h(n) can only grow when h is extended: the sum then runs over more prefixes.
  * For every h, Σ_n σ^L_h(n) ≤ 1: property (P2).
  * A look-ahead pointer can imitate a stopping pointer, so σ^L_h(n) ≥ c·σ(h⟨n⟩).
  * (P1) fails: σ^L_h(n) depends on what follows h⟨n⟩.
  * μ^L is the prior with σ^L in place of σ: the outcome is a pair (h, n), with weight Λ(dh)·σ^L_h(n)/Z^L.
* *Pointers on completed histories.* If W halts, the history it has written is finite and *completed*. This is a property of the run and not of the history: the same finite history is also written by runs that go on computing in silence. Λ^halt{h} is the probability that W halts having written h. It is lower semicomputable in h, which the probability Λ{h} of the history is not. A completed-history pointer P^c is a universal prefix machine that is given the whole completed history h as input and outputs a rank n ≤ N(h); σ^c_h(n) is the probability that it outputs n. This is a look-ahead pointer that can also read the end of the history as a symbol, so σ^c_h(n) ≥ c·σ^L_h(n) ≥ c′·σ(h⟨n⟩). μ^c uses σ^c in the runs of W that halt and σ^L in the others, so it is the widest of the three priors.

The note takes μ, with stopping pointers, as the base case, and says for each result whether it holds for μ^L and μ^c. Which pointers to allow is a choice in the definition of the prior. It turns out to be the choice on which the Doomsday argument depends (Section 6).

**Normalising within each world.** μ̄ draws a world from Λ conditioned on N ≥ 1 and then a rank n with probability σ(h⟨n⟩)/S(h), which is well defined because S(h) ≥ c₀·m(1). Every world then keeps exactly its prior weight. The theorems below hold for μ̄ with other constants, and where they differ I say so.

**Comparison rules.**

* SSA (Bostrom's self-sampling assumption, with all beings of the world as reference class): a world keeps its prior weight Λ given 1 ≤ N < ∞, and each of its N beings has probability 1/N. It is not defined for worlds with infinitely many beings.
* SIA (self-indication assumption): each being of each world has weight Λ(dh), so a world has weight proportional to Λ(dh)·N(h).

**Notation.** K is prefix complexity and m the universal lower semicomputable semimeasure on the non-negative integers, both for a fixed universal prefix machine U. c, c′, C stand for positive constants that depend only on the machines U, W, P, Q and P^c (and on what is named in a subscript); they may differ from line to line. "f = Θ(g)" means c·g ≤ f ≤ C·g. Logarithms are to base 2. The *k-th doubling* is the set of ranks 2^k ≤ n < 2^(k+1), for k ≥ 0. T(n) is the tail Σ_{j ≥ n} m(j), and m[1..N] the sum of m(n) over 1 ≤ n ≤ N.

## 2. Facts about m

**Lemma A.**

* (a) *Domination* (Levin). For every lower semicomputable ν ≥ 0 on the integers with Σν ≤ 1 there is c_ν > 0 with m ≥ c_ν·ν. The same holds for pairs of integers, with m(a, b), and for conditional semimeasures, with m(n | N). *Coding theorem:* m(n) = Θ(2^(−K(n))).
* (b) *Doublings.* B_k := Σ_{2^k ≤ n < 2^(k+1)} m(n) = Θ(m(k)).
* (c) *Inside a doubling.* For 2^k ≤ n < 2^(k+1): m(n) ≥ c·2^(−k)·m(k). For every j ≥ 0, fewer than 2^(k−j) of these n have m(n) > 2^(j−k)·B_k.
* (d) *Explicit lower bounds.* If ℓ is the length function of a computable prefix code for the positive integers, then m(n) ≥ c_ℓ·2^(−ℓ(n)). With the Elias delta code, m(n) ≥ c/(n·(1 + log n)²).
* (e) *The tail.* T(n) → 0, but for every computable non-increasing f with positive rational values and f → 0 there is c_f > 0 with T(n) ≥ c_f·f(n) for all n.
* (f) *Pairs.* m(n, n) = Θ(m(n)), and Σ_N m(n, N) ≤ C·m(n).

*Proof.* (a) is standard (Li and Vitányi, Chapter 4).

(b) The function k ↦ B_k is lower semicomputable and sums to at most 1, so B_k ≤ C·m(k) by (a). The function that gives 2^k the weight m(k) and all other integers weight 0 is a lower semicomputable semimeasure, so m(2^k) ≥ c·m(k), and B_k ≥ m(2^k).

(c) The function n ↦ 2^(−⌊log n⌋)·m(⌊log n⌋) is lower semicomputable, and it sums to Σ_k m(k) ≤ 1. Domination gives the first claim. If t of the n had m(n) > 2^(j−k)·B_k, their sum would exceed t·2^(j−k)·B_k, which is at most B_k only if t < 2^(k−j).

(d) n ↦ 2^(−ℓ(n)) is a computable semimeasure by Kraft's inequality. The delta code has ℓ(n) ≤ log n + 2·log(1 + log n) + 1.

(e) ν(j) = (f(j) − f(j+1))/f(1) is a computable semimeasure and Σ_{j ≥ n} ν(j) = f(n)/f(1). Apply (a).

(f) Both n ↦ m(n, n) and n ↦ Σ_N m(n, N) are lower semicomputable semimeasures, so they are at most C·m(n). And the pair (n, n) can be computed from n, so m(n, n) ≥ c·m(n). ∎

Two things about m shape everything below. It is heavy-tailed at every scale: by (b), ⌊log n⌋ is again universally distributed, and so is its logarithm, and so on. And it is not smooth: a simple large number such as 2^(2^20) has far more weight than its neighbours.

## 3. What a pointer costs

**Theorem 1 (floor).** There is c₀ > 0 such that σ(x) ≥ c₀·m(rank(x)) for every being-moment x.

More generally, let τ be a computable test on being-moments. There is c_τ > 0 such that, if x passes τ and is the j-th prefix of itself that passes τ, then σ(x) ≥ c_τ·m(j).

*Proof.* Let P_τ run U on its program tape. If U halts with output j ≥ 1, P_τ reads the history, applies τ to every prefix that ends in ♦, and halts at the j-th one that passes. On any history that has a j-th such prefix x, it stops at x with probability m(j). Universality of P gives σ ≥ 2^(−|s_τ|)·m(j). The first claim is the test that every being-moment passes. ∎

The floor does not mention the world or anything after x. That is the main fact of this note: *counting to the n-th being costs the same in a world of 10^40 beings as in a world of n.*

**Theorem 2 (ceiling; a world's weight is bounded).** For every history h:

* (a) S(h) ≤ 1.
* (b) For every j, fewer than 2^j being-moments of h have σ > 2^(−j).
* (c) If N(h) ≥ 1 then S(h) ≥ c₀·m[1..N(h)] ≥ c₀·m(1).
* (d) For every measurable set A of histories with at least one being-moment: c₀·m(1)·Λ(A) ≤ Z·μ(h ∈ A) ≤ Λ(A).

*Proof.* (a) is (P2), (b) follows from (a), (c) from Theorem 1, and (d) from μ(h ∈ A) = ∫_A S dΛ/Z. ∎

Theorems 1 and 2 hold with σ^L or σ^c in place of σ, and μ^L or μ^c in place of μ. The floor holds because both kinds of pointer can imitate a stopping pointer, and the ceiling because both satisfy (P2).

So between any two sets of non-empty worlds, μ changes the prior odds by a factor of at most 1/(c₀·m(1)), a constant of the machines.

* Under SSA the factor is 1.
* Under SIA it is the ratio of the expected totals. It is unbounded, and SIA cannot be normalised at all when the expected total is infinite. Under the universal Λ it always is: Λ(N = n) ≥ c·m(n), and Σ n·m(n) = ∞ by Lemma A(d). This is the "presumptuous philosopher" problem (Bostrom 2002).
* Under μ each further being adds its own pointer weight to the world, and the pointer weights sum to at most 1. μ is SIA with a discount on the later beings that makes the sum converge. In the explicit codes of Section 8, a world of 10^24 beings has between 1.000 and 1.014 times the weight of a world of 10^12, and at most twice the weight of a world of one being (Table G).

## 4. The law of the rank

**Theorem 3 (rank is universally distributed).** For all n ≥ 1:

c₀·Λ(N ≥ n)·m(n) ≤ Z·μ(rank = n) ≤ C·m(n).

Since Λ(N = ∞) > 0, μ(rank = n) = Θ(m(n)). Consequently μ(rank in the k-th doubling) = Θ(m(k)), and μ(rank ≥ n) = Θ(T(n)), which tends to 0 more slowly than every computable non-increasing function that tends to 0 (Lemma A(e)). The same holds for μ̄, μ^L and μ^c.

*Proof.*

* Lower bound: Z·μ(rank = n) = ∫ σ(h⟨n⟩)·1[N(h) ≥ n] Λ(dh) ≥ c₀·m(n)·Λ(N ≥ n), by Theorem 1.
* Upper bound: Z·μ(rank = n) = Σ over x of rank n of M(x)·σ(x). M and σ are lower semicomputable, so this is a lower semicomputable function of n. Its sum over n is Z ≤ 1. Lemma A(a) gives C.
* Λ(N = ∞) > 0: a machine that ignores its input and writes ♦ forever is a monotone machine, and W is universal.
* The doublings follow from Lemma A(b), the tail by summing.
* For μ^L, the weight of rank n is Σ_y M(y)·q(y, n), summed over the finite strings y with at least n being-moments. It is lower semicomputable in n and sums to at most 1, which gives the upper bound. The lower bound holds because σ^L_h(n) ≥ c·σ(h⟨n⟩).
* For μ^c, the weight of rank n is Σ_h Λ^halt{h}·σ^c_h(n), plus the contribution of the runs that do not halt, which is at most Σ_y M(y)·q(y, n) as for μ^L. The first term is lower semicomputable in n, because Λ^halt is (run W until it halts), and its sum over n is at most 1. So the upper bound holds. The lower bound holds because σ^c_h(n) ≥ c·σ(h⟨n⟩) and σ^L_h(n) ≥ c·σ(h⟨n⟩). (The distinction between "halted" and "finite" is needed here. Let H(j) be the number of programs of length at most j on which U halts. A world that writes one ♦ for each of them never halts and has N = H(j), with Λ-probability at least c·m(j), while m(H(j)) is about 2^(−j). A pointer that could find the last being-moment of every finite history would give rank H(j) far more than C·m(H(j)).)
* For μ̄, the weights are those of μ divided by S(h) and renormalised, and c₀·m(1) ≤ S(h) ≤ 1. ∎

**Clock worlds.** A *clock world* is a history that consists of ♦ only. A pointer learns nothing from it except how many being-moments have passed. A *clock world with a visible end* is a world of N being-moments in which a pointer can learn the count and the end and nothing more. It comes in two forms: the history ♦^N 0 0 0 ⋯, whose end look-ahead pointers can read (and so can μ^c, which uses them in the runs that do not halt), and a run of W that halts having written ♦^N, whose end completed-history pointers can read.

**Theorem 4 (each doubling has its share).**

* (a) In a clock world, σ(♦^n) = Θ(m(n)).
* (b) In a clock world with at least 2^k being-moments, the ranks of the k-th doubling that exist carry Θ(m(k)) of pointer mass, and the weight of each of them does not depend on how the world continues.
* (c) In an arbitrary world with at least 2^k being-moments, the ranks of the k-th doubling that exist carry at least c·m(k) and at most 1. The Λ-average of this over worlds is at most C·m(k).

*Proof.* (a) The lower bound is Theorem 1. For the upper bound, n ↦ σ(♦^n) is lower semicomputable (run P on the history ♦♦♦⋯) and sums to at most 1. (b) The upper bound follows from (a) and Lemma A(b). For the lower bound the first rank of the doubling is enough: σ(♦^(2^k)) ≥ c₀·m(2^k) ≥ c·m(k), as in the proof of Lemma A(b). (c) The lower bound is the same, by Theorem 1; the upper bound is Theorem 2(a); the average is Z·μ(rank in the k-th doubling), bounded in Theorem 3. ∎

In a clock world the rank 2^k alone carries a constant fraction of what its whole doubling carries. The explicit codes of Section 8 have no such atoms, and they understate the weight of a world that ends early in a doubling.

For the other pointers:

* *Look-ahead pointers.* (a) and the first clause of (b) hold in every history that consists of ♦ only, finite or infinite. In ♦♦♦⋯ the proof of (a) applies as it stands, and σ^L in ♦^N is at most σ^L in ♦♦♦⋯, because σ^L can only grow when the history is extended. (c) holds in every world. What fails is the last clause of (b): the weight that a look-ahead pointer gives to a rank can depend on how the world continues. In ♦^N 0 0 0 ⋯ it does (Section 6.4).
* *Completed-history pointers.* (c) holds. (a) and (b) fail in a clock world with a visible end (Proposition 9).

Reading of (b):

* Under SSA, in a world of N = 2^(J+1) − 1 beings, the last doubling holds a little more than half of the probability, the one before a quarter, and so on.
* Under μ, in a clock world, the last doubling holds Θ(m(J)), which for most J is at most of order 1/J (since Σ m(k) ≤ 1, fewer than J/t of the k ≤ J have m(k) > t/J), and at least c/(J·(1 + log J)²) by Lemma A(d). The earlier doublings together hold almost all of the pointer mass. One by one they usually hold more than the last, not always: m is not monotone.
* m(k) is of the same kind as m(n): the doubling index is itself universally distributed. A μ-random being-moment is at a rank whose logarithm, and whose logarithm's logarithm, are small with constant probability. Most of the pointer mass of a clock world is on its first few being-moments; how many "few" is depends on the machine.

In a world with more in it than ♦, a pointer can also use what it reads: "the first being-moment after the symbols 1101", "the 3rd being-moment that passes test τ". Theorem 1 with a test τ prices these. They can make a late being-moment cheap. What no world can do is make many being-moments cheap (Theorem 2(b)), or make its early ones dear (Theorem 1).

## 5. The fraction

**Theorem 5.** Let r = rank/N, with r = 0 when N = ∞.

* (a) μ(r = 0) = μ(N = ∞) ≥ c₀·m(1)·Λ(N = ∞)/Z > 0.
* (b) For all integers 1 ≤ a ≤ b: μ(rank = a, N = b) ≥ c·m(a, b). So every rational a/b in (0, 1] is an atom of r, of weight at least c·m(a, b).
* (c) For every computable non-increasing f with positive rational values and f → 0, there is c_f > 0 with μ(0 < r ≤ ε) ≥ c_f·f(⌈1/ε⌉) for all 0 < ε ≤ 1.

The same holds for μ̄, μ^L and μ^c.

*Proof.* (a) is Theorem 2(d) with A = {N = ∞}.

(b) Let W′ run U on its input. If U outputs a pair (a, b) with 1 ≤ a ≤ b, W′ writes a ones, a zero, then b times ♦, and halts. By universality the history 1^a 0 ♦^b has Λ-probability at least c·m(a, b). A pointer that reads the ones up to the zero and then stops at the a-th ♦ is a single program, so the a-th being-moment of that history has σ ≥ c′.

(c) By universality of W the completed clock history ♦^N has Λ-probability at least c·m(N). Its first being-moment has σ ≥ c₀·m(1) and r = 1/N. So μ(0 < r ≤ ε) ≥ c′·T(⌈1/ε⌉), and Lemma A(e) applies. ∎

Under SSA, in a world of N beings the probability that r ≤ ε is ⌊εN⌋/N, at most ε. The contrast with (c): take for f a rational-valued version of 1/log log log t, for instance f(t) = 1/(1 + ⌊log(1 + ⌊log(1 + ⌊log t⌋)⌋)⌋). Under μ, the first ε of a world's beings have probability at least of the order of 1/log log log(1/ε).

The honest summary of the distribution of r is this.

* The mass at r = 0, the masses at 1, 1/2, 1/3, … and the constants in (c) are all properties of the reference machines. On a natural machine an endless loop is among the shortest programs, and worlds of one or two beings are the commonest finite ones, so r = 0 and r = 1 can each carry a large part of the prior. The small machine of Section 9 shows this.
* The question becomes informative only after conditioning on what one knows, at the least that the world is large and that one is not among its first beings. Then the per-doubling law of Theorem 4 is the relevant statement, and the next two sections ask what else can be said.

## 6. The Doomsday argument

The argument (Carter; Leslie 1996; Gott 1993): my rank among humans is n, about 10^11. If I am a random one of the N humans there will ever be, then rank n has probability 1/N for each N ≥ n. Compared with the prior, a world of N₁ beings gains on a world of N₂ > N₁ by the factor N₂/N₁.

### 6.1 Given the visible past

**Theorem 6 (with stopping pointers, the future is Solomonoff's).** For every being-moment x with μ(x) > 0 and every measurable set A of histories,

μ(h ∈ A | being-moment = x) = Λ(A | x ⊑ h).

In particular the total N has, given x, the distribution it has under the world prior given that the history starts with x.

For μ̄ the two sides differ by a factor between S(x) and 1/S(x), where S(x) is the pointer mass of the being-moments up to x, and S(x) ≥ c₀·m[1..rank(x)].

*Proof.* μ(h ∈ A, being-moment = x) = Λ(A ∩ {x ⊑ h})·σ(x)/Z, and σ(x) does not depend on h by (P1). For μ̄ the weight of h is divided by S(h), and S(x) ≤ S(h) ≤ 1 for h ⊒ x. ∎

The proof uses nothing about W or P beyond (P1). The statement holds for every world prior and every stopping-rule pointer, universal or not. Section 7 uses it for a single world with chance in it.

* A stopping pointer makes no difference to the future. This is the SIA-like half of μ: the weight of a being-moment does not depend on how many come after it.
* Under μ̄ there is a shift toward worlds with a smaller pointer mass, that is, toward futures with fewer being-moments or ones that are harder to point at. More exactly, the factor lies between S(x)/S⁺(x) and S⁺(x)/S(x), where S⁺(x) is the largest pointer mass of a world that starts with x. It is at most 1/S(x) ≤ 1/(c₀·m(1)), and it is close to 1 once the past holds most of the pointer mass that any continuation can have.

**Look-ahead pointers change this.** For μ^L, the future given that the being-moment is x, of rank n, has the distribution Λ(dh | x ⊑ h)·σ^L_h(n), normalised. The factor σ^L_h(n) depends on the future h, and it can be anywhere between c·m(n) and 1.

* *Example.* After ♦^n the world writes either 0 for ever or ♦ for ever. "The last ♦ before the first 0" is a single look-ahead program, so in the first world σ^L(n) ≥ c. The second world is the infinite clock world, where σ^L(n) = Θ(m(n)) by Theorem 4(a). Given x = ♦^n, the odds of the first world against the second are multiplied by 2^(K(n) + O(1)).
* Theorem 8 below says that this is the most that can happen, and that for a whole doubling of ranks the most is 2^(K(k) + c). Section 6.4 says when it happens.

**What a being knows.** A being does not know x, the whole visible past. Let E be the set of being-moments compatible with what it knows. Then

μ(h ∈ A | being-moment ∈ E) = Σ_{x ∈ E} μ(x)·Λ(A | x ⊑ h) / μ(E).

This is a mixture of Solomonoff predictions, one for each candidate past, weighted by μ(x) = M(x)·σ(x). A stopping pointer acts only through σ(x) in these weights. With stopping pointers a Doomsday shift therefore needs candidate pasts in which (i) the being-moment is much cheaper to point at and (ii) the future is short. The rest of this section bounds how much (i) can do, and Section 6.4 says where it happens.

Theorem 6 says nothing where the future is not in doubt. Under a world prior that is a single law without chance, the visible past determines the future, and all the uncertainty of a being is about which past is its own. (Under the universal Λ the future given x is never certain, since every continuation has positive probability.)

### 6.2 Given the rank alone

**Theorem 7 (the far future keeps a constant fraction of its prior mass).** There is c > 0 such that for every n ≥ 1 and every measurable set A of histories with at least n being-moments,

μ(h ∈ A | rank = n) ≥ c·Λ(A).

The same holds for μ̄, μ^L and μ^c. In particular μ(N = ∞ | rank = n) ≥ c·Λ(N = ∞) for every n.

*Proof.* Z·μ(h ∈ A, rank = n) = ∫_A σ(h⟨n⟩) Λ(dh) ≥ c₀·m(n)·Λ(A) by Theorem 1, and Z·μ(rank = n) ≤ C·m(n) by Theorem 3. For μ^L and μ^c use σ^c_h(n) ≥ c·σ^L_h(n) ≥ c′·σ(h⟨n⟩) and the upper bounds of Theorem 3; for μ̄ use c₀·m(1) ≤ S ≤ 1. ∎

Under SSA there is no such constant. If the world prior gives the clock worlds of n and of z > n beings probability 1/2 each, the SSA posterior of N = z given rank n is n/(n + z), which tends to 0 as z grows. With stopping pointers it is 1/2 whatever z is, by (P1).

### 6.3 The cap

**Theorem 8.** For a history h with at least 2^k being-moments, let D_k(h) be the pointer mass of those ranks of the k-th doubling that exist in h.

* (a) c·m(k) ≤ D_k(h) ≤ 1. So for any two such histories, D_k(h₁)/D_k(h₂) ≤ 2^(K(k) + c′).
* (b) For any two being-moments x₁, x₂ of the same rank n: σ(x₁)/σ(x₂) ≤ 2^(K(n) + c′).
* (c) In every history h₁ and for every j ≥ 0, fewer than 2^(k−j) of the ranks n in the k-th doubling have σ(h₁⟨n⟩) > 2^(j−k). For all the other ranks n of that doubling, and every being-moment x₂ of rank n in any world, σ(h₁⟨n⟩)/σ(x₂) ≤ 2^(j + K(k) + c′).

The same holds with σ^L or σ^c in place of σ: the proof uses only the floor of Theorem 1 and (P2).

*Proof.* (a) Theorem 4(c) and the coding theorem. (b) σ(x₁) ≤ 1 and σ(x₂) ≥ c₀·m(n). (c) The count is Theorem 2(b) applied to the 2^k ranks of the doubling. For the others, σ(x₂) ≥ c₀·m(n) ≥ c·2^(−k)·m(k) by Lemma A(c). ∎

Reading:

* (a) says: the evidence "my rank lies in the k-th doubling" multiplies the odds between two worlds by at most 2^(K(k) + c′), whatever pointers are allowed. Under SSA, D_k(h) = 2^k/N(h) when the doubling exists in full, and the factor is N₂/N₁.
* K(k) ≤ log k + 2·log(1 + log k) + c for k ≥ 1. The explicit codes of Section 8 write k = 36 in 10 bits (delta), 12 bits (omega) and 11 bits (gamma). These lengths bound K(36) from above up to the constant of U; K(36) itself is not determined. The constant c′ depends on the machines.
* (c) says the same for a single rank, unless that rank is one of the few that the world h₁ makes cheap. (b) is what remains for those: up to K(n) bits, 47 to 49 for n = 1.17·10^11 in the delta and omega codes. Section 6.4 shows that this is reached, by the last being of a world.
* The cap grows with the rank, like log log n. For the cap to allow the 96 bits of SSA's factor at N₂/N₁ = 10^29, a typical rank would have to be of the order of 2^(2^82): the code length of k reaches 96 bits at k = 2^83 in the delta code and at k = 2^82 in the omega code.

### 6.4 Where a shift comes from: pointers that use the end

Counting from the start cannot produce a shift. What can is a pointer that knows where the being-moments end.

**Proposition 9.** Let h be a clock world of N being-moments with a visible end. Write k = ⌊log n⌋ for the doubling of a rank n ≤ N, and d = ⌊log N⌋ − k for the number of doublings from the rank to the end. m(· | N) is the universal semimeasure with N as side information, and m(n | N) = Θ(2^(−K(n | N))).

* (a) The pointer weight of rank n is Θ(m(n | N)).
* (b) It is at least c·max{ m(n), 1/N, m(N − n + 1), 2^(−k)·m(k | N) }.
* (c) The ranks of the k-th doubling that exist together carry Θ(m(k | N)), and m(k | N) ≥ c·max{ m(k), m(d) }. Fewer than 2^(k−j) of them have weight above C·2^(j−k)·m(k | N).
* (d) The ranks above N/2 carry at least a constant of pointer mass, and so does the last one alone.

Relative to counting, a world of total N is favoured at rank n by the factor m(n | N)/m(n) = 2^(K(n) − K(n | N) + O(1)): by the information that N holds about n.

The same holds for stopping pointers in a world that writes a code of its total before its first being-moment. The lower bounds hold for look-ahead pointers in every history that starts with ♦^N 0.

*Proof.*

* (a) A pointer that reads the history up to its end mark, or up to the first 0, knows N. It can then run U with N as side information and output what U outputs. This gives the weight c·m(n | N). Conversely the weight of rank n in the world of total N is a lower semicomputable function of n and N whose sum over n is at most 1, so it is at most C·m(n | N).
* (b) Domination of m(· | N) against four semimeasures on the ranks 1..N: m(n), which ignores N; the uniform distribution; m of the distance from the end; and ν(n | N) = 2^(−k)·m(k | N), which names the doubling given N and then the place in it in k raw bits. Each is lower semicomputable in (n, N) and sums to at most 1 over n.
* (c) The sum of m(n | N) over the k-th doubling is lower semicomputable in (k, N) and its sum over k is at most 1, so it is at most C·m(k | N). It is at least m(2^k | N) ≥ c·m(k | N). Next, m(k | N) ≥ c·m(k), and m(k | N) ≥ c·m(d) because k = ⌊log N⌋ − d can be computed from N and d. The last claim: fewer than 2^(k−j) ranks of the doubling can have more than 2^(j−k) times the doubling's total.
* (d) The uniform part gives each of the ranks above N/2 at least c/N, and there are at least N/2 of them. "The last one" is a single program.
* For a stopping pointer in a world that announces N, the pointer reads N first and then counts. ∎

The lower bound 2^(−k)·m(d), which follows from (b) and (c), contains SSA's 1/N up to a constant, because m(d) ≥ c·2^(−d). It is far larger when d is large: m(d) ≥ c/(d·(1 + log d)²) for d ≥ 1, by Lemma A(d).

**Closed at a price.** Call a world *closed at price π*, for look-ahead or completed-history pointers, if a pointer program of π bits, run on its history, halts after having read all its being-moments. It can then count them, and every rank n has weight at least c·2^(−π)·m(n | N): the pointer goes on as in the proof of (a). For stopping pointers this is not enough, because a stopping pointer cannot go back. There the program must have the total N before it has read the first being-moment. Then the same bound holds, because the pointer can still count to n.

* The price matters. With N built in, "count to N" is such a program in every world of N being-moments, at a price of K(N) bits, and that buys nothing over counting.
* A world is closed in a useful sense when π is small: far below K(N) for the weight of a single rank, and below K(k) for the evidence of the doubling (see the price ratio at the end of this section). It is *open* when no such program is cheaper than counting.
* A clock world with a visible end is closed at a constant price.

| | open clock world: no pointer finds the end more cheaply than by counting | clock world with a visible end: closed at a constant price |
|---|---|---|
| weight of rank n | Θ(m(n)) | Θ(m(n \| N)): at least c·m(n), c/N, c·m(N − n + 1), c·2^(−k)·m(d), and constants at simple fractions of N |
| share of the k-th doubling | Θ(m(k)) | Θ(m(k \| N)), at least c·m(k) and c·m(d) |
| share of the last half of the ranks | Θ(m(k)) for N near 2^(k+1) | at least a constant |
| the very last being | Θ(m(N)) | at least a constant |
| what "my rank is in the k-th doubling" does to the odds between a clock world that ends in that doubling and an open clock world that goes on | nothing, up to a constant factor | multiplies them by 2^(K(k) + O(1)): the cap of Theorem 8, reached up to constants |
| the same, against a clock world of the same kind that ends d doublings later, with total N₂ | nothing, up to a constant factor | multiplies them by 2^(K(k \| N₂) + O(1)), which is at most 2^(min{K(k), K(d)} + c) |

How the weight of a rank depends on the total, in a clock world with a visible end:

* *The size.* A doubling that exists in full carries Θ(m(k | N)). Every rank of it has weight at least c·2^(−k)·m(k | N), and all but fewer than 2^(k−j) of them at most C·2^(j−k)·m(k | N). So the weight of a typical rank is set by K(k | N): by what is left to say about the doubling once the total is known.
* *Two bounds.* K(k | N) ≤ min{K(k), K(d)} + c. So the weight is never below the counting weight, up to a constant. And as N grows with the rank fixed, the weight falls no faster than m(d), which is at least c/(d·(1 + log d)²). SSA's 1/N falls like 2^(−d).
* *It is not monotone in N.* K(k | N) is small whenever the total is simply related to the doubling. At d = k, which is N near n², "the doubling halfway to the end on the logarithmic scale" is a pointer of constant size, and the doubling's share is back at a constant. For k = 2^a the same holds at every d < k, because then k = 2^⌊log(k + d)⌋.
* *Between two worlds.* "My rank is in the k-th doubling" favours a clock world that visibly ends in that doubling over a clock world of total N₂ that visibly ends d doublings later by K(k | N₂) + O(1) bits (the last row of the table). That is at most min{K(d), K(k)} + c bits. SSA says about d bits, if the first world fills most of its last doubling. For one doubling more the factor is a constant, as under SSA.
  * This is for a whole doubling of ranks. For a typical rank it holds with j more bits, if the shorter world fills most of the doubling: all but fewer than 2^(k−j) ranks have weight at most 2^(j−k) in the shorter world (Theorem 8(c)), and every rank has at least c·2^(−k)·m(k | N₂) in the longer one (Proposition 9(b)). For a single rank it does not hold: the last rank of the shorter world can gain about k bits even at d = 1.
* *For most pairs the logarithm is the true size.* Fix N₂ and write s = ⌊log N₂⌋. Since Σ_k m(k | N₂) ≤ 1, fewer than 2^t doublings k have m(k | N₂) > 2^(−t). Take b with 2^(b+1) − 1 ≤ s. Then fewer than 2^(b−j) of the 2^b values of d in [2^b, 2^(b+1)) have m(s − d | N₂) > 2^(j−b). For the others the doubling k = s − d carries at most C·2^(j+1)/d in the world of total N₂, by (c), and at least c in a clock world that visibly ends inside that doubling, by (d). So the factor is at least c·2^(−j)·d for all but a fraction 2^(−j) of the d of each such length, and at most C/m(d) ≤ C′·d·(1 + log d)² for every d.
  * That fixes the later end and lets the present doubling vary. A being asks the other question: k is fixed and d varies. Fix one total N₂ for each value of ⌊log N₂⌋, chosen without regard to k, and count the same exceptions over all of them. Take the k of q binary digits and the d of some length not above q: fewer than a fraction 2^(1−j) of these pairs are exceptions. So for all but a fraction 2^(−i) of these k, the factor is at least c·2^(−j)·d for all but a fraction 2^(1+i−j) of these d.
  * Both conditions are needed. A total chosen with the doubling in view can make the doubling cheap: N₂ = 2^(k+d) + k has K(k | N₂) = O(1). And for d much longer than k the count gives nothing and the lower bound is false, because the factor is at most 2^(K(k) + c) for every d.
  * It fails for some k. For k = 2^a the factor is at most a constant at every d < k.
  * In words: for most pairs of a present doubling k and a visible end at most about k doublings later, SSA's factor 2^d becomes a factor between d/2^j and d·(1 + log d)², up to constants, and never above the cap 2^(K(k) + c).
* *At our rank this adds little to the cap.* The codes of Section 8 write k = 36 in 10 to 12 bits. They write d in fewer bits than k only for d ≤ 31, which is N₂/N₁ up to about 10^9. Beyond that the cap is the binding bound: for N₂/N₁ = 10^29 (d = 96) the codes write d in 11 to 13 bits.

So between clock worlds with visible ends the Doomsday argument survives in a logarithmic form: SSA's d bits become K(k | N₂) bits, which is at most about K(d) and never more than the cap K(k) + c of Theorem 8.

**Outside clock worlds the price of the later end comes on top.** If the second world is closed at price π₂, its k-th doubling carries at least c·2^(−π₂)·m(k | N₂), and the shift is at most min{K(k), K(d) + π₂} + c bits.

* For completed-history pointers π₂ is a constant in every run that halts. So the bound min{K(k), K(d)} + c holds whenever the world that ends later is a run that halts. Under μ^c the runs that do not halt fall under the next item.
* For look-ahead pointers π₂ has no bound. Let V′_j run all programs of length at most j in parallel and write one 0 per step. It starts with one ♦, and each time a program halts it writes as many ♦ as it has written so far. Its being-moments stop at rank 2^(H(j)) and its history goes on. Take k = H(j) − 1, so that V′_j ends one doubling later. The pointer mass of its k′-th doubling is lower semicomputable in (k′, j) and sums to at most 1 over k′, so its k-th doubling carries at most C·m(k | j), which is 2^(−j + O(log j)). Against the clock world that visibly ends at 2^(k+1) − 1, the shift is at least j − O(log j) bits at d = 1. The cap is respected: K(k) is about j.

Which worlds are closed, and at what price?

* *For completed-history pointers:* every run that halts, at a constant price. (μ^c also has the look-ahead pointers, in the runs that do not halt.)
* *For look-ahead pointers:* every world whose being-moments stop and whose history shows it, at a price that depends on the world.
  * In a clock world with a visible end, the first 0 shows it, at a constant price.
  * In general: "the last being-moment before the first stretch of g symbols without one, not counting the stretch before the first being-moment" is a look-ahead program of K(g) + c bits. It points at the last being-moment of the world if g is larger than every gap between two being-moments and at most the length of what follows the last one. If the history goes on for ever, every large g will do.
  * *The price.* K(g) + c is small when the gaps are of ordinary size, because there are large g that are very simple. It has no bound over worlds. Let V_j run all programs of length at most j in parallel and write one 0 per step and one ♦ each time one of them halts. Its being-moments stop at rank H(j) and its history goes on. Λ gives this world at least c·m(j), and by Theorem 3 for μ^L the rank H(j) has total weight at most C·m(H(j)), which is 2^(−j + O(log j)). So in V_j the last being-moment costs every look-ahead pointer at least j − O(log j) bits, about what counting to it costs. This world is closed only at a price that buys nothing.
  * *The pointer does not know that the world has ended.* It points at the last being-moment before the first quiet stretch of length g in every world that has one, also in a world where being-moments resume later. What look-ahead pointers favour is "a long quiet stretch follows the present doubling". A world that ends is one case of that.
  * The same works inside any computable class of being-moments (Section 10.1): "the last being-moment that passes the test τ before a stretch of g symbols with none that passes".
  * It does not matter whether the end was fixed in advance or came about by chance. The pointer reads what happened.
* *For stopping pointers:* only a world that announces its total in advance, or one whose visible past determines the rest and whose pointer computes the rest. Such a pointer needs the world's law, which it has to contain or read off the history.
* *At no price below that of counting:* a world whose being-moments stop without any finite sign of it in the history (for instance because the world machine then computes for ever in silence). A world with infinitely many being-moments has no end to find.
* A pointer that never halts but whose guess converges ("the last being-moment so far") would reach the last being of every finite world. The priors of this note use halting pointers and do not include these. With them the rank would no longer be universally distributed (the example in the proof of Theorem 3).

So the two classes of pointers answer the Doomsday argument differently.

* *Stopping pointers.* What a being-moment weighs does not depend on what happens after it. Given the visible past there is no shift (Theorem 6). A pointer can use the total only in a world that tells it in advance, or whose past determines the rest in a way the pointer can compute. Given less than the visible past, a shift needs pasts that are cheap to point at and that have short futures (Section 6.1). A world that announces or marks its end is the main case.
* *Look-ahead pointers.* A being-moment just before a simple future event is cheap because of that event: the last one before the being-moments end, the last one before some signal. Every world with finitely many being-moments and a history that goes on is closed at the price K(g) + c, for the simplest g above its longest gap; this price has no bound over worlds. Where the price is small there is a shift toward the worlds whose being-moments stop, or pause for long, after the present doubling. Against an open clock world it is at least K(k) bits less the price of the pointer that finds the stop or the pause, up to a constant, and at most the cap of Theorem 8. Against any other world it is at most the cap. Against a clock world that visibly ends d doublings later it is at most about K(d) bits. All of this is for the evidence of the doubling.
* I know no argument that settles which class a prior on being-moments should use. Stopping pointers make a being-moment's weight a matter of its past alone. Look-ahead pointers are the general programs with access to the history, as in the usual statement of UDASSA.

**Proposition 10 (the last being).** There is c > 0 such that μ(N = n | rank = n) ≥ c for every n ≥ 1. The same holds for μ̄, μ^L and μ^c.

*Proof.* By Theorem 5(b) with a = b = n and Lemma A(f), Z·μ(rank = n, N = n) ≥ c·m(n, n) ≥ c′·m(n). By Theorem 3, Z·μ(rank = n) ≤ C·m(n). For the variants: the world 1^n 0 ♦^n of Theorem 5(b) has a stopping pointer of constant weight at its n-th being-moment, the other pointers can imitate it, and under μ̄ its share σ/S is at least σ. The upper bounds are those of Theorem 3 for the variants. ∎

* The worlds used in the proof announce the number n before their first being-moment. A being of rank n costs at least K(n) − c bits in every description (Theorem 3), and about K(n) in the cheapest of either kind. The bits can be spent in the pointer (count to n, in a world whose size has nothing to do with n) or in the world (a world built around the number n, in which the pointer then costs a constant).
* With stopping pointers nothing is special about N = n in this. For every computable g with g(n) ≥ n there is c_g > 0 with μ(N = g(n) | rank = n) ≥ c_g, by Theorem 5(b) and Theorem 3: the world announces n and then makes g(n) being-moments. In the clock world of exactly n being-moments that announces nothing, the last being costs a stopping pointer K(n) bits like any other rank. With pointers that read the end, the last being is special: it is cheap in every world that is closed at a small price (Proposition 9).
* Theorem 5(b), Proposition 10 and Theorem 7 together: given the rank alone, the posterior on N keeps a constant on N = n, constants on totals simply related to n, and a constant fraction of the prior on everything larger, at every rank. None of the three vanishes as n grows.
* A real being knows more than its rank. It knows a great deal about its world, none of which looks like an announcement that the world ends at 117 billion. Proposition 10 says nothing once that is conditioned on. What remains is the question whether one's world is closed at a small price for the pointers of the prior. If it is, the pointer "the last being" is cheap in it whether or not anyone inside can tell.

**How strong the shift is depends on a price ratio.** Write c₀ for the constant of the counting pointer (Theorem 1) and c_end for the total constant of the pointers that find the end and use N. Theorem 8 and Proposition 9 give the change of the odds between a clock world that visibly ends in the present doubling k and an open clock world only up to unnamed constants. Heuristically, and exactly in a pointer language like that of Section 8, it is a factor of order 1 + (c_end/c₀)·2^(K(k)).

* The ratio c_end/c₀ is the price, in the pointer language, of finding the end of the being-moments and computing with it, relative to the price of counting. It is a property of the machine.
* Suppose the doubling k = 36 has the weight 2^(−11) under counting. If the pointers that use the total cost 11 bits more than counting, the shift is down to a factor of about 2, and its excess over 1 halves with each further bit.
* In the pointer language of Section 8 the doubling 36 has the weight 2^(−13) under counting in the omega code and 2^(−11) in the delta code, and the three modes that use the total together give the last doubling about twice the weight of one mode. For a world that ends at 2^37 − 1 the factor at 11 extra bits is 8.8 in the omega code and 3.0 in the delta code. It is down to 2 at 14 and at 12 extra bits.
* Section 8 gives more numbers, and Section 9 measures the ratio on one small machine for the single pointer "the last being".

## 7. A world where chance and SSA disagree

The *doubling world* with parameter ε: generation g = 0, 1, 2, … consists of 2^g being-moments, and the history shows nothing else while the world lasts. After each generation the world reads random bits and ends with probability ε. (Leslie's "shooting room" is the same with tenfold growth and ε = 1/36.) Take this single world as the world prior, and let μ_ε be the pointer prior built on it.

* **Under μ_ε** (stopping pointers), for every being-moment x of generation g, the probability that generation g is the last is ε. This is Theorem 6: the decision is made after x.
* **Under SSA** with the same world prior, the probability that one's generation is the last, given that it is generation g, is (1/(2^(g+1) − 1)) / Σ_{j ≥ 0} (1 − ε)^j/(2^(g+j+1) − 1), which tends to (1 + ε)/2 as g grows. In every finite world more than half of all beings are in the last generation.
* **Under SIA** the conditional probability is ε as well, but SIA is not a prior here: the expected number of beings, Σ_g ε(1 − ε)^g·(2^(g+1) − 1), is infinite for ε ≤ 1/2.
* μ_ε is a proper prior for every ε, by Theorem 2.
* **With pointers that can read the world's end** the answer can be larger and, for special members, smaller. Look-ahead pointers can read it if the world writes on after its last generation (say 0 for ever), completed-history pointers if it halts. Generation g is exactly the g-th doubling, and the total after generation g is 2^(g+1) − 1.
  * *The cap.* By Theorem 8(c), for all but a fraction 2^(−j) of the members of generation g, the odds that the generation is the last are at most 2^(j + K(g) + c)·ε/(1 − ε).
  * *A second bound.* The odds are also at most C/(1 − ε), for every member. The world that ends one generation later gives the rank a comparable weight, as under SSA: the earlier total can be computed from the later one, so Proposition 9(a) applies with a constant.
  * *Cheap end pointers.* By Proposition 9 the weight of a member is at least of order 2^(−g) if its generation is the last, and at least of order 2^(−g)·max{m(g), m(d)} if d more follow. Where these bounds are the actual sizes, as they are for typical members in the pointer language of Section 8, the odds are of order 1/(1 − ε) when ε is above about m(g), and of order ε·2^(K(g)) when ε is below it. For g = 36, m(g) is about 2^(−11) in the codes.
  * *A lower bound for typical members.* Write a_d(n) for the weight of member n in the world that ends d generations later, so that the odds are a₀(n) divided by the sum of (1 − ε)^d·a_d(n) over d ≥ 1. For each d the a_d(n) of the members of generation g sum to at most 1, by (P2). So for all but fewer than 2^(g−j) members the denominator is at most 2^(j−g)·(1 − ε)/ε, and a₀(n) ≥ c·2^(−g) for every member. The cap leaves out fewer than 2^(g−j) members as well, and they need not be the same ones. For all but a fraction 2^(1−j) of the members, then,

    c·2^(−j)·ε/(1 − ε) ≤ odds ≤ min{ 2^(j + K(g) + c)·ε/(1 − ε), C/(1 − ε) }.

  * *Special members.* A rank can be simply related to a later total and not to the present one, and then the odds are below ε/(1 − ε). The effect is small and needs a very small ε (the third referee report has an example).
  * So with these pointers the odds lie, for typical members, between a constant times the physical odds and a constant of the machines divided by 1 − ε, and the price ratio of Section 6.4 decides where. In the four-mode pointer language of Section 8 the answer comes out near SSA's value when end pointers are cheap.

| ε | physical chance | μ_ε, stopping pointers | SSA, generation 10 | SSA, limit | end pointers 1 bit dearer than counting | 10 bits dearer | 20 bits dearer |
|---|---|---|---|---|---|---|---|
| 1/36 | 0.0278 | 0.0278 | 0.5140 | 0.5139 | 0.547 | 0.178 | 0.028 |
| 1/10 | 0.1000 | 0.1000 | 0.5501 | 0.5500 | 0.593 | 0.383 | 0.101 |
| 1/2 | 0.5000 | 0.5000 | 0.7501 | 0.7500 | 0.791 | 0.743 | 0.501 |

The last three columns are for a member in the middle of generation 36, in the omega code. The expected number of beings is infinite in all three rows. The language of Section 8 has no pointer for "the same rank, in the world one generation shorter". So in it the second bound above has no constant for special members such as the last of a generation.

(Table F of [`results/tables.out`](results/tables.out).)

## 8. Numbers, with explicit codes for the integers

m cannot be computed. This section replaces it by 2^(−ℓ(n)) for three computable prefix codes ℓ. By Lemma A(d) each of them is a lower bound for m up to a constant, and the omega code is the closest of the three to how m behaves. They are stand-ins: they have no atoms at simple large numbers, and they all give the first being weight 1/2, which is an accident of these codes.

| code | length of n, with k = ⌊log n⌋ | weight of n | bits for n = 1.17·10^11 | bits for k = 36 |
|---|---|---|---|---|
| Elias gamma | 2k + 1 | 1/n², within a factor of 2 | 73 | 11 |
| Elias delta | k + 2⌊log(k+1)⌋ + 1 | 1/(n·log² n), within a factor of 4 | 47 | 10 |
| Elias omega | (k + 1) + ℓ_ω(k), with ℓ_ω(1) = 1 | 1/(n·log n·log log n ⋯), within a factor of 30 | 49 | 12 |

All three are complete codes: the weights sum to exactly 1. The sums below are in exact rational arithmetic, with two exceptions: the SSA columns use floating-point harmonic sums, and in the posterior table the sums over N of the uniform and the backward mode stop at N = 2^6000, which leaves out less than 2^(−5900) of them ([`code/codes.py`](code/codes.py), [`code/tables.py`](code/tables.py), output in [`results/tables.out`](results/tables.out)). The number 1.17·10^11 is the Population Reference Bureau's estimate of the humans ever born.

**How early (clock world of N beings, counting pointers).** Share of the pointer mass of ranks 1..N:

| N | last half, delta | last half, omega | last half, gamma | above √N, delta | above √N, omega | 99% of the mass is at or below rank (delta / omega) |
|---|---|---|---|---|---|---|
| 10^3 | 8.7·10^−3 | 4.3·10^−3 | 1.0·10^−3 | 0.095 | 0.034 | 462 / 231 |
| 10^6 | 2.1·10^−3 | 2.6·10^−4 | 1.0·10^−6 | 0.052 | 0.026 | 3.5·10^4 / 1.5·10^4 |
| 10^11 | 5.0·10^−4 | 1.3·10^−4 | 1.1·10^−11 | 0.028 | 0.0042 | 1.9·10^8 / 2.8·10^4 |
| 10^20 | 1.2·10^−4 | 6.5·10^−5 | 1.1·10^−20 | 0.015 | 0.0041 | 1.5·10^13 / 5.3·10^4 |
| 10^40 | 3.1·10^−5 | 3.2·10^−5 | 1.1·10^−40 | 0.0076 | 0.0041 | 6.0·10^17 / 5.8·10^7 |
| 10^80 | 7.7·10^−6 | 8.0·10^−6 | 1.1·10^−80 | 0.0038 | 0.0040 | 3.2·10^23 / 1.7·10^15 |

Under SSA the last half has 0.5 and the ranks above √N nearly 1. The gamma code is a warning: a wasteful pointer language (weight of order 1/n²) gives the whole last half about 1/N, what SSA gives a single being. The universal m is not wasteful in this way; it dominates the omega code.

**The fraction.** The chance that r = rank/N is above 2^(−j), in an open clock world of N beings (Table H):

| | r > 1/2 | r > 1/8 | r > 2^(−10) | r > 2^(−20) |
|---|---|---|---|---|
| SSA | 0.5 | 0.875 | 0.999 | 1.000 |
| N = 10^11, delta | 5.0·10^−4 | 1.5·10^−3 | 0.012 | 0.032 |
| N = 10^11, omega | 1.3·10^−4 | 3.9·10^−4 | 0.0020 | 0.0046 |
| N = 10^40, delta | 3.1·10^−5 | 9.2·10^−5 | 6.9·10^−4 | 0.0019 |
| N = 10^40, omega | 3.2·10^−5 | 9.6·10^−5 | 4.9·10^−4 | 0.0011 |

In such a world of 10^11 beings a being is in the first millionth of all beings with probability 97 to 99.5 per cent.

**Given that one is not among the first.** The chance that the rank is at most 1.17·10^11, given that it is at least n₀, in a clock world of N beings:

| n₀ | code | N = 10^12 | N = 10^20 | N = 10^40 | N = 10^80 |
|---|---|---|---|---|---|
| 10^9 | delta | 0.77 | 0.27 | 0.19 | 0.17 |
| 10^9 | omega | 0.74 | 0.24 | 0.13 | 0.089 |
| 10^10 | delta | 0.53 | 0.12 | 0.077 | 0.066 |
| 10^10 | omega | 0.53 | 0.11 | 0.055 | 0.037 |
| 5·10^10 | delta | 0.29 | 0.044 | 0.028 | 0.024 |
| 5·10^10 | omega | 0.29 | 0.042 | 0.020 | 0.013 |
| 10^10 | SSA | 0.11 | 1.1·10^−9 | 1.1·10^−29 | 1.1·10^−69 |

**The Doomsday likelihood ratio** for rank n = 1.17·10^11: the weight of that rank in a world of N₁ = 2n beings divided by its weight in a world of N₂ beings (Table D). The rows marked "closed" are for a clock world with a visible end (Section 6.4). They use a pointer language with four modes:

* *forward:* the code word of n;
* *uniform:* ⌈log N⌉ raw bits;
* *backward:* the code word of N − n + 1;
* *doublings to the end:* the code word of d + 1, where d = ⌊log N⌋ − ⌊log n⌋, and then ⌊log n⌋ raw bits.

The last three need N. The mode weights are a, a·2^(−pen), a·2^(−pen), a·2^(−pen), with sum 1, so each mode that uses N costs pen bits more than counting. These four are the lower bounds of Proposition 9(b) in code, the fourth with m(d) in place of m(k | N).

| | N₂ = 10n | 10³n | 10⁶n | n² | 10^40 | 10^80 | limit | bits |
|---|---|---|---|---|---|---|---|---|
| SSA | 5 | 500 | 5.0·10^5 | 5.9·10^10 | 4.3·10^28 | 4.3·10^68 | unbounded | unbounded |
| SIA; pointer prior, open world | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 0 |
| closed, omega, pen = 1 | 8.0 | 44 | 512 | 769 | 1025 | 1230 | 1538 | 10.6 |
| closed, omega, pen = 5 | 7.5 | 31 | 86 | 91 | 94 | 96 | 97 | 6.6 |
| closed, omega, pen = 10 | 2.9 | 3.8 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 2.0 |
| closed, omega, pen = 20 | 1.003 | 1.003 | 1.003 | 1.003 | 1.003 | 1.003 | 1.003 | 0.004 |
| closed, delta, pen = 1 | 4.9 | 58 | 107 | 161 | 214 | 303 | 322 | 8.3 |
| closed, delta, pen = 5 | 4.2 | 16 | 19 | 20 | 20 | 21 | 21 | 4.4 |
| closed, delta, pen = 10 | 1.4 | 1.6 | 1.6 | 1.6 | 1.6 | 1.6 | 1.6 | 0.7 |

* A pointer that knows N = 2n saves bits against counting: 11 (omega) and 9 (delta) with the uniform mode, 10 and 7 with the doublings mode, none with the backward mode. Those savings, less the extra price of the modes, are the whole shift: the limit of the ratio is 1 + 2^(−pen)·(2^11 + 2^10 + 1) in the omega code and 1 + 2^(−pen)·(2^9 + 2^7 + 1) in the delta code.
* The ratio follows SSA's for a few doublings and then grows far more slowly. At N₂ = 10^40 and pen = 1 it is 214 (delta) and 1025 (omega), where SSA has 4·10^28.
* The reason is the fourth mode. For the first five or so doublings above the rank the uniform mode is the cheapest. From d = 5 (delta) or d = 6 (omega) on, "d doublings before the end" is cheaper: 43 to 44 bits against 45 at d = 8, 46 to 48 against 73 at d = 36. It is cheaper than counting (47 to 49 bits) up to d = 62, which is N₂ near 5·10^29, and costs the same from there to d = 126.

**The posterior on N given the rank alone** (Table E). World prior: the same code on N. "Open" is the prior conditioned on N ≥ n.

| omega prior | SSA | open | closed, pen = 1 | pen = 5 | pen = 10 | pen = 20 |
|---|---|---|---|---|---|---|
| N = n (the last being) | 0.0000 | 0.0000 | 0.223 | 0.125 | 0.008 | 0.0000 |
| N < n + 1000 | 0.0000 | 0.0000 | 0.407 | 0.229 | 0.015 | 0.0000 |
| N < 2n | 0.500 | 0.002 | 0.669 | 0.378 | 0.026 | 0.002 |
| N < 10n | 0.903 | 0.007 | 0.866 | 0.491 | 0.038 | 0.007 |
| N < 1000n | 0.999 | 0.021 | 0.927 | 0.531 | 0.054 | 0.021 |
| N < 10^6·n | 1.000 | 0.042 | 0.945 | 0.551 | 0.075 | 0.042 |
| N < n² | 1.000 | 0.067 | 0.948 | 0.564 | 0.100 | 0.067 |

| delta prior | SSA | open | closed, pen = 1 | pen = 5 | pen = 10 | pen = 20 |
|---|---|---|---|---|---|---|
| N = n (the last being) | 0.0000 | 0.0000 | 0.233 | 0.167 | 0.016 | 0.0000 |
| N < n + 1000 | 0.0000 | 0.0000 | 0.419 | 0.299 | 0.029 | 0.0000 |
| N < 2n | 0.500 | 0.017 | 0.694 | 0.501 | 0.064 | 0.017 |
| N < 10n | 0.903 | 0.058 | 0.872 | 0.640 | 0.114 | 0.058 |
| N < 1000n | 0.999 | 0.171 | 0.952 | 0.730 | 0.224 | 0.171 |
| N < 10^6·n | 1.000 | 0.342 | 0.970 | 0.791 | 0.385 | 0.342 |
| N < n² | 1.000 | 0.496 | 0.981 | 0.843 | 0.529 | 0.496 |

Four things to read off.

* With cheap pointers that use N (pen = 1) the posterior is *more* doom-laden than SSA's near the rank, and of a different kind: 22 to 23% on being the very last being, 41 to 42% on at most 1000 more, 67 to 69% on N < 2n. That is Proposition 10 with numbers. The reason is that counting to n in a larger world has to be multiplied by the prior mass of worlds that large (0.03 to 0.06 in these codes), while "world of exactly n, pointed at from the end" does not.
* Further out it is *less* concentrated than SSA's. At pen = 1 it leaves 5% (omega) and 2% (delta) on N ≥ n², where SSA leaves less than 10^−10. This is the logarithmic form of the argument (Section 6.4). The language has no mode for other simple relations between the rank's doubling and the total, such as "the doubling halfway to the end on the logarithmic scale", which every universal class contains. Its columns near N = n² understate the weight there.
* At pen = 1 the posterior is carried by the backward mode (42 to 45%), the uniform mode (29 to 30%) and the doublings mode (22 to 24%). Counting from the start has 3 to 5%.
* With five extra bits the probability of N < 2n is 0.38 to 0.50. With ten it is 0.03 to 0.06, against 0.002 to 0.017 in the open column: small in absolute terms, a factor of 4 to 13. With twenty there is no shift.

The "open" column is only the prior. These priors on N are very heavy-tailed: given N ≥ 1.17·10^11, the omega prior puts 93% on N > n² and the delta prior 50%. Whether a world prior should look like that is a question about worlds, not about pointers, and nothing in this note answers it.

## 9. On a small machine

To see the whole prior on one concrete machine, and to measure one price ratio.

**The machine** ([`code/bfworld.c`](code/bfworld.c)). Eight commands, three bits each, read as needed from a random command tape: `+` and `−` change the current cell by one, `>` and `<` move the head, `[` is a mark, `]` jumps back to just after the matching `[` if the current cell is not zero (to the start of the program if there is no matching `[`), `!` is an event, `H` halts. The tape is a ring of 4 cells that count modulo 16, all 0 at the start. Brackets are matched by their nesting in the program text. Loops are do-while loops; with Brainfuck's usual rule ("skip the body if the cell is zero") the scan for the closing bracket is a random walk, the number of commands read has a tail of order t^(−1/2), and in a trial 2.0% of a million random tapes needed more than 2048 commands (the machine referee reproduced this: [`verification/machine/usual_rule_trial.rs`](verification/machine/usual_rule_trial.rs)).

* As a world, `!` is "a being-moment occurs". A run halts after N events (a completed history), or loops for ever without further events (N events, not completed), or loops with events (N = ∞). Loops are detected exactly, by a repeat of the machine state (for the completed-history pointer below, the number of advances made so far is part of the state until it reaches N).
* As a stopping pointer, `!` is "advance to the next being-moment". A pointer that halts after n advances points at being-moment n. So σ(♦^n) is the probability A(n) that the same machine halts after n events.
* A completed-history pointer differs in one respect: every advance past the last being-moment returns, and sets the current cell to 0. The program `+[!]H` then stops at the last being-moment. With the head moving forward only, this is the one use of the total that the machine offers. It is equally a look-ahead pointer in a clock world whose end shows in the history. A pointer on this machine can only answer with the being-moment it has advanced to, so there are no other look-ahead pointers.

The machine is far from universal: once the commands are fixed its state is 16 bits of cells and a 2-bit head position. It shows the head of each distribution and the prices of the simplest pointers. The slow tails of the theorems need unbounded memory and are not there.

**The runs.**

* 2·10^9 random command tapes (seed 20261206). With probability one a run halts or repeats a state, and every one of the 2·10^9 world runs did: none was left undecided. (4 runs halted after more than 69999 events and are left out of every sum; the effect is 2·10^−9.)
* For every tape the completed-history pointer was also run on every world size N ≤ 300. Of these pointer runs, 16 to 26 per N (about 10^−8 of the tapes) reached a cap of 2^22 steps and are counted as not halting. The machine referee ran such runs without a cap: all 912 it met were loops.
* The run is seeded per thread, but the threads share the work dynamically, so the seed does not fix the counts. The saved file is one realisation, and a rerun agrees with it statistically.
* One standard error of each tallied probability A(n), B(n), E, G(N) is at most 1.1·10^−5, and of each share below at most 1.9·10^−5. The ratios of the rank table are less exact, because A(n) is small at large ranks; their errors are given there.
* Check against exact enumeration: all 8^9 tapes of nine commands, which resolve 74.6% of the probability. The Monte Carlo tallies of the same outcomes agree with the exact masses: over 158 statistics (cells of one multinomial sample) the largest |z| is 3.02 and the mean z² is 0.97; over the 300 values of G(N) (defined below; they are correlated with each other) the largest |z| is 1.11. (The program keeps these restricted tallies for at most 300 events, so the three exact masses A(305), A(496), A(1006) are not compared.)
* What that check does not reach. Nine commands decide 39% of the infinite worlds, 12 to 25% of G(N) for N ≥ 2, 1 to 3% of A(100) and A(256), and nothing of A(200) and A(300). For that part the check is the machine referee's ([`verification/referee-3-machine.md`](verification/referee-3-machine.md)):
  * an interpreter written from the description above, which agrees with the C program tape by tape on all tapes of up to 7 commands, with G(N) up to N = 300, and in the totals up to 9 commands;
  * its own Monte Carlo of 5·10^8 tapes, with its own random numbers: over 1015 values of A(n) the largest |z| against the saved run is 3.01 and the mean z² is 0.95, and over G(N) the largest |z| is 1.84;
  * direct sampling of the prior from the definition of Section 1, 1.6·10^9 pairs of a world and a pointer: Z = 0.131925 ± 0.000008, against 0.131933 below.
* My own Python interpreter ([`code/bfref.py`](code/bfref.py)), which simulates the completed-history pointer directly for each N, agrees with the C program in the totals over all tapes of 4 and of 5 commands, with G(N) up to N = 40 and N = 12 ([`code/test_machine.py`](code/test_machine.py)).
* Output: [`results/machine.out`](results/machine.out), produced by [`code/machine.py`](code/machine.py) from [`results/bf_mc.txt`](results/bf_mc.txt).

**As a world.**

| outcome | probability |
|---|---|
| halts with no being-moment | 0.4780 |
| halts after N ≥ 1 being-moments (a completed history) | 0.4022 |
| loops silently with no being-moment | 0.0440 |
| loops silently after N ≥ 1 being-moments | 0.0423 |
| infinitely many being-moments | 0.0335 |

* Of the worlds with at least one being-moment, 7.0% are infinite.
* Of the finite ones, 50.4% have one being-moment, 39.8% have 2 to 10, 9.0% have 11 to 100, 0.73% have 101 to 1000, and 0.010% have more.
* The commonest totals above 12 are 16, 17, 32, 61, 18, 33: what a loop over a cell that counts modulo 16 produces. The program `+!]H` makes 16 being-moments and halts.

**As a stopping pointer.** The pointer mass of an infinite clock world is Σ_(n ≥ 1) A(n) = 0.4022. Of it, rank 1 has 51.2%, ranks 1 and 2 have 72.9%, ranks 1 to 4 have 86.1%, and the ranks above 10 have 9.9%. By doubling:

| doubling k | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|---|
| ranks | 1 | 2–3 | 4–7 | 8–15 | 16–31 | 32–63 | 64–127 | 128–255 | 256–511 | 512–1023 |
| share | 0.512 | 0.309 | 0.070 | 0.015 | 0.048 | 0.033 | 0.011 | 0.0023 | 4.2·10^−4 | 1.7·10^−4 |

* The shares are not monotone. Doublings 4 and 5 contain the cheap ranks 16, 17, 32 and 61 and carry more than doubling 3. This is the roughness of m in miniature.
* From doubling 7 on the shares are below those of both explicit codes of Section 8, and they fall much faster than a universal machine's would: the machine runs out of memory to count with.

![Share of the pointer mass by doubling: SSA, the delta and omega codes, and the small machine](results/doubling_shares.png)

(Drawn by [`code/figure.py`](code/figure.py); the numbers are in [`results/doubling_shares.txt`](results/doubling_shares.txt).)

**The last being.** Let G(N) be the probability that the pointer, on a completed history of N being-moments, tries to advance past the end and later halts. It then stops at being-moment N. So a completed-history pointer gives rank n < N the weight A(n), and rank N the weight A(N) + G(N).

| N | 1 | 2 | 4 | 16 | 32 | 100 | 256 | 300 |
|---|---|---|---|---|---|---|---|---|
| G(N) | 0.1849 | 0.0965 | 0.0426 | 0.0261 | 0.0172 | 0.0107 | 0.0097 | 0.0095 |
| bits dearer than "the first", log(A(1)/G(N)) | 0.15 | 1.09 | 2.27 | 2.98 | 3.58 | 4.27 | 4.41 | 4.44 |

* G(N) levels off near 0.0095 for N of a few hundred. "The last being-moment" then costs 4.3 to 4.4 bits more than "the first" (4.27 at N = 100, 4.44 at 300), and less than "the fifth" (A(4) = 0.0163, A(5) = 0.0071). The referee measured G(N) up to N = 2000: it stays between 0.0094 and 0.0096.
* Counting is dearer than that from rank 5 on, and much dearer at most large ranks:

| rank n | 16 | 32 | 61 | 64 | 100 | 128 | 256 | 300 |
|---|---|---|---|---|---|---|---|---|
| A(n), the weight of rank n in a longer world | 8.1·10^−3 | 3.0·10^−3 | 2.4·10^−3 | 7.0·10^−4 | 1.2·10^−5 | 5.1·10^−5 | 9.3·10^−6 | 9.8·10^−7 |
| bits dearer than "the first" | 4.7 | 6.1 | 6.4 | 8.2 | 14.1 | 12.0 | 14.4 | 17.7 |
| (A(n) + G(n))/A(n) | 4.2 | 6.8 | 6.9 | 18.2 | 914 ± 6 | 198 | 1043 ± 8 | 9700 ± 200 |
| the same in bits | 2.1 | 2.8 | 2.8 | 4.2 | 9.8 | 7.6 | 10.0 | 13.2 |

* The third row is the Doomsday likelihood ratio on this machine: how much more likely rank n is in a completed world of exactly n being-moments than in any longer world. It is 4 to 18 at the ranks up to 64 shown, and in the hundreds or thousands at ranks 100 to 300, where counting costs 12 to 18 bits more than "the first" and "the last" costs 4.3 to 4.4. This is Theorem 8(b) and Proposition 9 at work: the ratio is about 2^(K(n)) divided by the price of "the last". (The relative standard error of A(n) is 2.3% at most in this table.)
* For a whole doubling the ratio is smaller, as Theorem 8(a) says. The pointer mass of doubling k in a completed world of exactly 2^(k+1) − 1 being-moments, divided by its mass in a longer world: 1.5 for k = 1, 2.1 for k = 2, 5.7 for k = 3, 2.0 for k = 4, 1.9 for k = 5, 3.4 for k = 6, 11.2 for k = 7.

Inside one world, the shares of the first being-moment, of the middle ones (ranks 2 to N − 1) and of the last:

| world of N | stopping pointers | completed-history pointers | SSA |
|---|---|---|---|
| 16 | 0.553 / 0.425 / 0.0217 | 0.517 / 0.397 / 0.086 | 0.0625 / 0.875 / 0.0625 |
| 32 | 0.533 / 0.460 / 0.0077 | 0.510 / 0.440 / 0.050 | 0.031 / 0.938 / 0.031 |
| 61 | 0.522 / 0.472 / 0.0061 | 0.504 / 0.456 / 0.040 | 0.016 / 0.967 / 0.016 |
| 256 | 0.512 / 0.488 / 2.3·10^−5 | 0.500 / 0.476 / 0.023 | 0.004 / 0.992 / 0.004 |

With completed-history pointers the last being-moment of a world of 256 has 6.0 times its SSA share, and the first has 128 times.

**The prior on being-moments.** World and pointer are the same machine. μ uses stopping pointers everywhere; μ^c uses completed-history pointers in the worlds that halt. (In the worlds that do not halt, the look-ahead pointers of Section 1 are this machine's stopping pointers.)

| share of the prior | μ | μ^c |
|---|---|---|
| Z (the probability that a random world and a random pointer give a being-moment) | 0.1319 | 0.1826 |
| in a world with infinitely many being-moments (r = 0) | 10.2% | 7.4% |
| in a world with at most 10 being-moments | 77.2% | 83.1% |
| the first being-moment of its world | 74.6% | 74.7% |
| 0 < r ≤ 0.01 | 0.56% | 0.40% |
| 0.01 < r ≤ 0.1 | 8.9% | 6.5% |
| 0.1 < r < 1/2 | 16.7% | 12.1% |
| r = 1/2 | 16.6% | 12.0% |
| 1/2 < r < 1 | 4.1% | 3.0% |
| r = 1 (the last or the only being-moment) | 42.9% | 58.8% |
| given a finite world of at least 12: the first | 53.6% | 51.3% |
| given a finite world of at least 12: r ≤ 1/8 | 84.1% | 80.5% |
| given a finite world of at least 12: the last | 0.74% | 4.95% |

(μ^c has no pointer "the last" in the completed worlds of more than 300 being-moments, which have world-prior mass 2.0·10^−4. With it, the last row would be 4.96%, and the other rows would change by less than their last digit. The referee's direct sampling, which has that pointer at every N, gives 4.957% ± 0.004.)

**What the machine shows.**

* *The head of the prior is degenerate*, as the theorems allow. With stopping pointers three quarters of the prior is on first being-moments, 43% on last or only ones, a tenth in infinite worlds, and a sixth exactly halfway through a world, mostly of two.
* *Counting is log-early here too.* In a finite world of at least 12 being-moments, 54% of the prior is on the first being-moment and 84% in the first eighth. SSA gives at most 1/12 and 1/8.
* *The price ratio.* On this machine "the last being-moment" is among the cheapest pointers there are: 4.3 to 4.4 bits dearer than "the first" in a large world, and cheaper than "the fifth". In the language of Section 8 that is between pen = 1 and pen = 5, with the large worlds near 5. The machine has only this one pointer that uses the end, so it prices the first row of the posterior table: 0.13 to 0.23 on being the very last being, given the rank alone. If the other pointers that use the total were as cheap, the probability that the world ends before the population doubles would be 0.4 to 0.7. This machine cannot show whether they are.
* *Two cautions about that.* The end of the history is offered to the pointer as a primitive of the machine (an advance that fails). That is my choice of design, and it is the cheapest way in which the end could be offered. A pointer that had to recognise the end from the content of a history would pay for the recogniser. And the machine counts badly beyond a few hundred, which inflates the ratios at the larger ranks of the table.

**A larger variant.** To see which of these numbers belong to the small memory, the same program was run with a ring of 16 cells that count modulo 256 (128 bits of cells and a 4-bit head position): 10^7 random tapes, seed 20261207, output in [`results/machine_big.out`](results/machine_big.out).

* *Undecided runs.* With this much memory a repeat of the state cannot always be waited for. 0.12% of the world runs (11 838) were stopped undecided after 4·10^6 steps and are counted in no category.
  * They are not a random sample. 7339 of them had made 70 000 or more being-moments when they were stopped. The machine referee gave 380 such runs 67 times more steps: 129 were infinite worlds, 29 looped silently, 29 halted (21 of them after 70 000 being-moments or more), and 193 stayed undecided. So about four fifths of the undecided runs are infinite worlds or worlds of at least 70 000 being-moments.
  * Leaving them out lowers the tail by up to 7 standard errors. The entries this reaches are given as ranges in the table: the lower end is the saved run, the upper end puts the undecided runs where they move the entry most.
* *Pointer runs* were stopped after 4·10^5 steps. Between 0.5% and 3.7% of G(N) is undecided for that reason, which is at most 0.05 bits in the row of "the last".
* 1622 runs made more than 69 999 being-moments and are left out of every sum (1.6·10^−4 of the tapes; no printed digit changes).
* The standard errors are 14 times those of the main run, at most 1.6·10^−4.
* *Checks.* Against all 8^7 tapes of seven commands, which decide 65% of the probability: over 37 statistics the largest |z| is 1.95. (30 statistics with more than 300 events are not compared; they are the totals that are new in this variant, such as 512 and 4081.) The machine referee checked this run less deeply than the main one: its interpreter agrees with the program in the totals over all tapes of 1 to 7 commands, and its own run of 2·10^5 tapes agrees with the saved one (A(n): 63 values, largest |z| 2.27; G(N): largest |z| 1.62).

| | 4 cells modulo 16 | 16 cells modulo 256 |
|---|---|---|
| worlds: halt / loop silently / infinitely many being-moments | 0.880 / 0.086 / 0.033 | 0.882 / 0.085 / 0.032 to 0.033 |
| finite worlds of 1 / 2 to 10 / 11 to 100 / 101 to 1000 / more being-moments | 50.4% / 39.8% / 9.0% / 0.73% / 0.010% | 50.3% / 37.8% / 1.9% / 5.9% / 4.2% to 4.5% |
| the commonest totals above 12 | 16, 17, 32, 61 | 256, 257, 4081, 258 |
| pointer mass of an infinite clock world: rank 1 / ranks 1 to 4 / doublings 8 to 11 | 51.2% / 86.1% / 0.07% | 51.0% / 85.7% / 8.4% |
| "the last" in bits above "the first", at N = 16 / 256 / 300 | 3.0 / 4.4 / 4.4 | 2.7 / 3.0 / 3.5 |
| μ: Z | 0.1319 | 0.1319 |
| μ: on the first being-moment of its world | 74.6% | 74.5% to 74.6% |
| μ: r = 1 / r = 1/2 / r = 0 | 42.9% / 16.6% / 10.2% | 42.7% to 42.9% / 16.3% / 9.7% to 10.0% |
| μ: 0 < r ≤ 0.01 | 0.56% | 11.0% to 11.3% |
| μ, given a finite world of at least 12: the first / the first eighth | 53.6% / 84.1% | 54.1% / 94.1% to 94.3% |

* *The head does not change.* The first three rows of μ agree to within 0.6 of a percentage point; the largest difference is at r = 0 (10.2% against 9.7% to 10.0%). They come from short programs that never use the extra memory.
* *The tail does.* More memory moves the cheap large ranks from near 16 to near 256 and 4096, puts a hundred times more pointer mass on the ranks from 256 to 4095, and puts twenty times more of the prior on fractions below 1%. This is the direction of the theorems: on a universal machine the approach of r to 0 is slower than any computable rate.
* *"The last being-moment" costs the same in both machines when the world is measured in cell moduli.*
  * In a world of one modulus (16 being-moments in the small machine, 256 in the large one) it costs 3.0 bits more than "the first" in both. A pointer that counts once around a cell halts on its own after that many advances, and is lost as a pointer to "the last" in larger worlds.
  * Beyond one modulus the price rises in both. In the large machine it is 3.2 bits at N = 257 and 3.5 at 300, where the saved run stops. The referee's run goes on: 3.6 bits at 513, 3.7 at 600 and at 1000 (3.74 ± 0.03), still rising there. In the small machine the price levels off at 4.4 bits, 19 moduli out.
  * Where the price levels off in the large machine was not measured. At a few moduli it is lower than the small machine's at the same number of moduli (3.7 bits against 3.9 to 4.1).

## 10. Remarks

### 10.1 Who counts: reference classes

The ♦ marks say which events are being-moments. If instead the pointer has to recognise beings with a computable recogniser R, the pointer weights change by a factor between 2^(−K(R) − c) and C, and not by the same factor for all being-moments: "stop after the symbols 1101" keeps its weight, and "the n-th being" loses up to K(R) bits. Every statement of this note that holds up to constants holds with new constants. The normalised prior can change by up to K(R) + c bits between being-moments, which is not small next to the 10 bits or so on which Section 6 turns.

SSA needs a reference class, and its conclusions depend on the choice. The pointer prior contains every computable class, each at the price of its description. By Theorem 1 with a test τ,

σ(x) ≥ 2^(−K(τ) − c)·m(rank of x among the being-moments that pass τ),

with c independent of τ (apply the universality of P once, to the pointer machine that first reads a self-delimiting program for τ and then behaves as P_τ).

A being-moment has weight from every simple class in which it is early: the 1.17·10^11-th human, but also, say, the 10^6-th being to do some simple thing. There is no choice to make, but the sum over classes is as machine-dependent as everything else here.

### 10.2 The order of the history; many populations

The rank is the position in the order in which the world machine writes its events. Two comments.

* *Presentations.* The universal prior contains every computable way of writing out a given world. A being-moment is cheapest in the presentations that write it early. In a world that looks the same from everywhere, a presentation that starts near a given being is as simple a world program as one that starts elsewhere. So the prior weight of a being-moment is dominated by presentations centred near it, and its effective rank is the number of being-moments that must be written before it: roughly those in its own past. I have not made this precise.
* *A small population late in a large world.* Let a population occupy the ranks n₀ + 1 to n₀ + L, with L ≤ n₀.
  * In the codes of Section 8 the counting weights are equal within a doubling. There the members have nearly equal weights, the population's weight is proportional to its size, and inside it the fraction is close to uniform, as SSA has it.
  * For m this holds only coarsely. By Lemma A(c), all but a fraction 2^(−j) of the ranks of a doubling have counting weights within a factor 2^(j + c) of each other. But the exceptions carry much of the mass: the rank 2^k alone has a constant share of its doubling. And a population that starts at a simple rank is log-early in itself: for n₀ = 2^k, m(2^k + i) = Θ(m(k, i)), so the weights fall off from the population's start as they do from a world's start.
  * A test τ that recognises the population adds, by Section 10.1, a component 2^(−K(τ) − c)·m(rank within the population), which is log-early too. It outweighs the counting component when K(τ) is below about log(n₀/L) + K(⌊log n₀⌋).
  * In every case a stopping pointer's weight does not depend on the population's future, so with stopping pointers there is no Doomsday shift for the population (as under SIA). A look-ahead pointer can also reach the population's last members from its end, as in Section 6.4.
  * If the population is the first of its world, or outgrows all that came before, the weights fall off like 1/rank inside it.

So "how early among all beings of my world" has the log-early answer of Theorem 4. "How early in my own population" depends on how many being-moments the cheapest presentation writes before the population begins, and on how cheaply the population can be recognised: between uniform (a population that is hard to recognise, late in a large world, at an unremarkable rank) and log-early (a population that is cheap to recognise, or first).

### 10.3 Beings and being-moments

A pointer points at a moment. The counting weight of a moment is about 1/(number of moments so far), times a slowly varying factor. So:

* a being's total weight is about its share of all the moments that have occurred up to its time;
* the measure of a period is about the sum of m(k) over the doublings k of the cumulative number of moments that it spans. Successive doublings count for slowly less: between the 37th and the 132nd the share of a doubling falls by a factor 4 in the omega code and 16 in the delta code;
* if later beings have many more moments each, they weigh more as beings, but the measure per doubling of moments is unchanged.

### 10.4 If μ is also used to say how much being-moments matter

Hänni's worry about a prior taken from influence was double counting in expected-utility calculations. μ is not built from influence, but it agrees with such a prior in direction: early beings have more weight. If μ is used both for "which being am I likely to be" and for "how much does each being-moment count", as UDASSA is usually read, then a world's population counts for at most 1 in total (Theorem 2), and the 10^29-fold larger future of a world that goes from 10^11 to 10^40 beings counts, with counting pointers, for the pointer mass of 96 further doublings: 0.8% of the world's pointer mass in the omega code, 2.1% in the delta code (the share of the ranks above 1.17·10^11 in a clock world of 10^40). The discount that removes the unbounded Doomsday factor also removes the astronomical stakes. I note this as a consequence and take no view on whether the second use is right. The second note ([`preferences.md`](preferences.md), Section 6) takes this up: for an agent who cares about what happens at each being-moment, μ is one weight per being-moment that can be read either way, and it is used once.

### 10.5 What is and is not machine-dependent

Machine-independent, up to the constants in Θ: the law of the rank; the per-doubling law in open clock worlds; the bounded weight of a world; the absence of a shift given the visible past, for stopping pointers; the cap of K(k) + c bits for the evidence of the doubling, for all pointers; the logarithmic form of the shift between two clock worlds with visible ends, K(k | N₂) + O(1) bits and so at most min{K(d), K(k)} + c; the slow approach of r to 0.

Machine-dependent: the head of every distribution (the first few ranks, the smallest worlds, the share of infinite worlds); every constant; and above all the price of pointers that use the total relative to counting, which decides whether the cap is reached.

Not a matter of the machine at all, but of the definition: whether pointers are stopping rules or may look ahead. The additive constants are not small compared with the 10 to 12 bits at stake at our rank, so for the actual question the theorems leave the answer open between "no shift" and "a shift of a few thousand", for the evidence of the doubling and for a typical rank in it.

### 10.6 Resource bounds

Pointers and worlds here have unbounded time. A pointer that uses the total must first read or compute the world up to its end; a time penalty on pointers would make such pointers dear in long worlds, and would also steepen the counting weight. A time penalty on worlds is a different thing: Schmidhuber's speed prior makes long histories improbable as such, and he notes that under it "the probability that ours will last 2^n times longer than it has lasted so far is at most 2^−n" (2000, Section 7.5.3). That is a Doomsday-like statement that comes from the world prior and not from the pointer. Neither is treated here.

## 11. Earlier work, and what is new here

I asked a search agent to find and read prior statements. It could read arXiv papers and the 1998–2009 "everything-list" archive; LessWrong, joecarlsmith.com and other sites were not reachable from this session, so what is said about them below comes from search-result summaries and is marked "not read".

* **The prior.** UDASSA: Wei Dai (everything-list, 1998, 1999) defines the prior of "being region R" as 2^(−length) of a program that simulates a universe plus the input that picks out the region, and describes the two parts. Hal Finney (2005) names it "UD + ASSA" and writes the contribution as 1/2^(n+m). Hutter (2010) adds the length of an "observer localisation" program to the length of the world program. Read.
* **Easier-to-find observers have more measure.** Finney (2007): the information to locate a brain "in terms of Planck moments since the Big Bang would be vastly greater than for brains like ours existing in the relative youth of the universe". Rolf Nelson (2007): UD + ASSA "may help solve the Doomsday Argument in a finite universe", since one is "easier to find" than a typical individual of a later, larger population. Read. Carlsmith (2021) calls the same effect "soul magnetism" and lists the Doomsday argument under UDASSA as an open question. Not read.
* **The n-th observer costs about K(n).** Stated in comments on LessWrong ("a program lists observers and picks out the n-th entry"). A comment on a 2020 post about the presumptuous philosopher notes that with prefix complexity Σ 2^(−K(n)) converges, so that the boost to large worlds is bounded. Not read.
* **Location priced at log N of the total.** Finney (2005) prices location as fixed-width coordinates, "a fraction of the size of the universe"; Hutter: "to localize yourself among 7 billion humans needs 33 bits". Read. A LessWrong comment draws a Doomsday argument from "log N + C bits" (not read). This is the uniform mode of Section 8. It needs the total, and Theorem 8 says how much it can gain over counting.
* **No shift for a fixed code.** A Lean file in a repository published on 5 December 2026 (`emberian/soa-lean`, an audit of Stuart Armstrong's "stream of observations" proposal) states "no Doomsday shift for any fixed address code" and a Kraft bound on the presumptuous-philosopher factor. Read by the agent; unreviewed.
* **SIA cancels the Doomsday shift:** Dieks (1992), Kopf, Krtous and Page (1994), Olum (2002).

What I did not find, and believe is new, at least in this form:

* pointers as stopping rules, and with them the exact statement that the future is Solomonoff's given the visible past (Theorem 6); the contrast with look-ahead pointers, for which this fails;
* the law of the rank and the per-doubling law (Theorems 3 and 4), and the description of the fraction (Theorem 5);
* the cap of K(⌊log n⌋) + c bits, the constant-fraction theorem, and the separation of open from closed worlds as the place where a Doomsday shift lives (Theorems 7, 8, Propositions 9, 10);
* the logarithmic form of the shift between clock worlds with visible ends: K(k | N₂) bits, at most about K(d), against a world that lasts d doublings longer, where SSA has d bits (Proposition 9(c));
* the numbers.

## 12. What is not settled

* **Which pointers.** Stopping rules, or programs that may read on past the being-moment they point at (Section 6.4). With the first there is no Doomsday shift given the visible past. With the second there can be one wherever being-moments visibly stop or pause for long: at most the cap, and against an open clock world at least the cap less the price of the pointer, up to constants.
* **The price ratio.** Whether pointers that use a world's total are 1 bit or 50 bits dearer than counting on a natural machine. At our rank, and where such pointers exist, this is the difference between a posterior that is more doom-laden than SSA's near the rank and no shift at all. Section 9 measures one such pointer on one small machine. I know no argument that fixes the ratio.
* **Whether our world is closed at a small price** for the pointers in question. For look-ahead pointers: whether the being-moments stop, or pause for long, in a way the history shows, and at what price a pointer finds that. For stopping pointers: whether the total can be computed from the past, which fails if the world runs for ever or its future depends on chance not yet realised.
* **The world prior.** Everything about N itself: the weight of infinite worlds, and whether, given 10^11 beings so far, vastly more are to be expected. The priors used for illustration in Section 8 say yes, emphatically, and that is their doing, not the pointer's.
* **The order and the presentation** (Section 10.2), for worlds with space in them.
* **Conditioning on realistic evidence.** The theorems condition on the whole visible past or on the rank alone. A being knows something in between.
* **One-part priors.** A single program that prints the being-moment's content, without a world and a pointer as separate parts, has at least the weight studied here. Where it has much more, the two-part analysis misses it.
* **Resource bounds** (Section 10.6).
* **Whether this is the right prior.** The note takes the prior as given and works it out. Its consequences, the weight on first beings and on last beings of closed worlds among them, are reasons for or against it that the reader will weigh. The second note ([`preferences.md`](preferences.md)) asks what kind of thing a right prior would be, and gives one argument on the choice of pointers: an agent who cares about the outcome of his universe and sees his whole past cannot coherently use look-ahead pointers (its Proposition G).

## References

Read by me or by the search agent in the source:

* W. Dai, "basic questions", everything-list, 19 January 1998; and a post of 21 January 1999.
* H. Finney, "UD + ASSA", everything-list, 10 July 2005; posts of 3 June 2005, 22 July 2005, 28 July 2005 ("UD, ASSA, QTI and DA") and 31 May 2007.
* R. Nelson, everything-list, 21 October 2007.
* M. Hutter, "A complete theory of everything (will be subjective)", Algorithms 3 (2010) 329–350, arXiv:0912.5434.
* J. Schmidhuber, "Algorithmic theories of everything", arXiv:quant-ph/0011122 (2000).
* K. D. Olum, "The doomsday argument and the number of possible observers", Philosophical Quarterly 52 (2002) 164–184, arXiv:gr-qc/0009081.
* R. M. Neal, "Puzzles of anthropic reasoning resolved using full non-indexical conditioning", Technical Report 0607, Department of Statistics, University of Toronto (2006), arXiv:math/0608592.
* T. Kopf, P. Krtous and D. N. Page, "Too soon for doom gloom?", arXiv:gr-qc/9407002 (1994).

Cited from memory or from the reference lists of the above, not read for this note:

* B. Carter, "The anthropic principle and its implications for biological evolution", Philosophical Transactions of the Royal Society A 310 (1983) 347–363.
* J. R. Gott, "Implications of the Copernican principle for our future prospects", Nature 363 (1993) 315–319.
* J. Leslie, *The End of the World*, Routledge, 1996 (the Doomsday argument; the shooting room).
* D. Dieks, "Doomsday—or: the dangers of statistics", Philosophical Quarterly 42 (1992) 78–84.
* N. Bostrom, *Anthropic Bias*, Routledge, 2002 (SSA, SIA, the presumptuous philosopher).
* L. A. Levin, "Laws of information conservation (nongrowth) and aspects of the foundation of probability theory", Problems of Information Transmission 10 (1974) 206–210.
* M. Li and P. Vitányi, *An Introduction to Kolmogorov Complexity and Its Applications*, Springer (the universal semimeasure and the coding theorem, Chapter 4).
* P. Elias, "Universal codeword sets and representations of the integers", IEEE Transactions on Information Theory 21 (1975) 194–203.
* J. Carlsmith, "Anthropics and the universal distribution", 2021.
* T. Kaneda and C. Haub, "How many people have ever lived on Earth?", Population Reference Bureau, 2022 (about 117 billion).
