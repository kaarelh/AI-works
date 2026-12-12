# DRAFT — the Committed Pool Protocol (CPP): spec and claimed properties (to be attacked)

Context. This is Claude's pick for "current best single protocol" in Kaarel's thread "verification of a model-based justification?" (the thread's folder in Kaarel's notes — companion notes C1–C6 by Claude and nine notes by GPT-6 live there; C6 = "An argumentation system for claims about the next y — …" has the theorems this draft leans on: Thm 3 query-law, Thm 4 aggregate, §2.4 delegation). Setting: a weak verifier (a human, or a simple program fixed in advance) and a clever untrusted prover (an AI, poly-time but far smarter than the verifier, possibly knowing the true f) who wants claims of the form "P(y) holds for the y at x" accepted. Deterministic f: X → Y, Y finite.

## Spec

Verifier-owned objects (fixed before any claim): a prefix-free program language L with a per-evaluation time bound T; Kraft weight w(p) = 2^{-|p|}; a threshold ε ∈ (0, 1/2]; the query process (queries come from nature or from the verifier's own draws — never from the prover's choice, except that the aggregate guarantee tolerates prover-chosen queries); the outcome channel (the verifier observes y_t itself); private coins for any randomized step; the clock (commitment times).

Rounds t = 1, 2, …:
1. Query x_t is revealed.
2. Anyone may propose claims P ⊆ Y about y_t (any number per round).
3. Eligible alive pool: Alive_t = { p in pool : c(p) < t and p(x_s) = y_s for all s < t }, where c(p) is the round in which p was submitted (a program submitted during round t is eligible from round t+1 — it never votes on a query revealed before its commitment). Consistency is required on ALL past data, including data before c(p).
4. Vote: m_t(P) = Σ_{p ∈ Alive_t : p(x_t) ∈ P} w(p) / Σ_{p ∈ Alive_t} w(p). ACCEPT P iff m_t(P) ≥ 1 − ε; otherwise ABSTAIN (no justification). If Alive_t is empty, abstain.
5. Outcome y_t = f(x_t) arrives through the verifier-owned channel; every p with p(x_t) ≠ y_t is eliminated for good.
6. Provers may submit new programs at any time (they get c(p) = current round).

Two modes. (C) Community mode: the pool is whatever has been submitted (by the AI, by humans, by anyone). (E) Enumerated mode: the pool is every program of length ≤ L (all with c(p) = 0), so m_t is exactly the L-truncated universal posterior q_L(P | data); evaluating it is delegated to the AI through a doubly-efficient interactive proof (GKR/RRR), so the human's cost is near-linear and soundness of the delegated computation is statistical against any prover.

Honest prover's job: submit a program that is correct so far and as short as it can find (ideally a lifetime-correct p*); in mode E, run the enumeration and the IP.

## Claimed properties (each to be attacked)

P1 (pool-posterior soundness, by construction). ACCEPT ⇒ the pool posterior of P among eligible alive programs is ≥ 1 − ε. In mode E this is q_L(P | data) ≥ 1 − ε exactly: the accepted claims are precisely the YES instances of THRESH_ε(C_L), so within the truncation the "strong version" (sound AND complete w.r.t. the truncated universal posterior) is achieved, with the AI paying 2^L · T · n per round.

P2 (query-law truth-soundness — Kaarel's in-distribution result, committed). Suppose x_1, …, x_{t−1} are i.i.d. from a law D, and x_t ~ Q with dQ/dD ≤ ρ, drawn independently of the pool given the past. Then with probability ≥ 1 − δ over the data, Pr_{x_t ~ Q}[some false claim is ACCEPTED at round t] ≤ ρ · (ln(1/W_t) + ln(2√(t−1)/δ)) / ((1−ε)(t−1)), where W_t = Σ_{p ∈ Alive_t} w(p) is the alive Kraft mass (≥ 2^{−|p*|} whenever a consistent p* is in the pool). Proof: PAC-Bayes-kl for the Gibbs posterior "w restricted to Alive_t" (KL = ln 1/W_t, empirical error 0) bounds the D-expected wrong-mass fraction; a false accept needs wrong-mass fraction ≥ 1 − ε; Markov; ρ. Also (tightness, C6 Thm 3): no complete system does better than Q(Cheap_{L+|f|+c}) − ε_c, the query law's mass on regions cheaply separable from the data.

P3 (aggregate truth-soundness — any queries, adversarial or OOD, with feedback). Let p* be in the pool, committed at round c*, and consistent with every outcome forever. Then the number of rounds t > c* in which any error occurs — a false claim ACCEPTED or a true claim ABSTAINED-on — is at most |p*| / log2(1/(1−ε)) (= |p*| at ε = 1/2). Proof: a false accept eliminates ≥ (1−ε) of W_t; a rejected true claim means wrong mass > ε, eliminated; W_t ≥ 2^{−|p*|} always and W ≤ 1 at c*+1; so each error round shrinks W by ≥ (1−ε) and there are at most log(1/w(p*))/log(1/(1−ε)) of them. Unconditional; needs only the verifier-owned outcome channel and the commitment rule.

P4 (completeness = search only). After p* is in the pool, every true claim is accepted in all but ≤ |p*|/log2(1/(1−ε)) rounds (P3). The honest prover never has to count, sample or refute — only to find a short program that is correct so far. In mode E completeness is for every claim with q_L ≥ 1 − ε (the strong version, inside the truncation).

P5 (verifier cost; the AI–human split). Mode C: |pool| · T evaluations per round plus n · T per new submission (consistency on the past), or near-linear via delegation. Mode E: the AI pays 2^L · T · n; the verifier pays (n + L) · polylog through GKR (log-space uniformity of the enumeration circuit is SKETCHED, not proved), or Õ(n) + poly(S) n^δ in O(1) rounds through RRR. The human's speed never limits the family of claims; the AI's compute buys completeness; statistical soundness of the delegated evaluation holds against any prover.

P6 (per-point failure law, exact). A false claim is accepted at round t iff the programs in Alive_t disagreeing with f at x_t carry ≥ (1−ε) of the alive mass — i.e. iff the adversary holds pre-committed, so-far-consistent programs disagreeing at x_t that outweigh everything else by (1−ε)/ε. A prover who has no such programs (in particular, one who is not a better learner than the honest pool) cannot place a false claim anywhere; one who has them can place at most |p*|/log2(1/(1−ε)) (with feedback), and once without feedback. Without feedback (a single pivotal query at a cheap shift) the wrong pool mass can be as large as the evidence ceiling permits — the protocol does not claim otherwise.

P7 (non-claims). Mode C is not ξ-sound: the pool's posterior is the pool's, not the universal prior's, and "low ξ-probability" and "false" come apart anyway (a dormant mechanism at 0.3% of the rate is invisible to any pool until feedback). One-shot OOD claims without feedback are accepted only on the pool's say-so and are worth exactly the ceiling. No claim about stochastic f. No claim about prover-designed experiments: if the prover chooses x_t, P2 is void and only P3 remains. Claims must be about outcomes the verifier will observe through its own channel.

## Why this pick over the alternatives in the thread
Rigid-class certificates (C5) justify one-shot OOD claims but rest on an unverifiable class assumption whose failure is invisible; GPT-6's admission theorem is a front end that CPP can absorb as a source of programs; the full §7 system is CPP plus a menu plus a refuter. CPP alone is the largest piece with guarantees that need no world assumption beyond the ownership rules, it contains Kaarel's favourite in-distribution result as P2 and the aggregate asymmetry as P3 in one mechanism, and its AI–human split is exact: the AI searches and computes, the human owns the clock, the queries, the channel and the coins, and checks a near-linear transcript.

---

> The draft spec that the review attacked, written by Claude Fable 5.1 on 2026-09-18 and recovered verbatim from the session transcript (only the local folder path in the first paragraph was removed). It has the raw-Kraft ledger, the non-strict threshold, no lag and no funding rule; the corrected protocol is in `paper/main.pdf`. C1–C6 and the GPT-6 notes are unpublished companion notes in Hänni's notes. This note is placed at the end so that the line numbers the review record cites still count from the '# DRAFT' heading.
