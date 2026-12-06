# Second pass on the corrections to `preferences.md`

Second referee for the second note, independent and adversarial. 6 December 2026. I read the corrected text, the diff of the last commit, the README section "The second note", and the three additions to `note.md`. My scripts and their outputs are in [`verification/preferences/second-pass/`](preferences/second-pass/). I did not edit the notes, the README, the response, the code or the results.

## Verdict

* **Seventeen of the 19 findings are resolved, and so is the note on the code.** Two are partly resolved (7 and 10): in each, a sentence written as the correction is itself wrong.
* **One correction introduced a false sentence.** The rewritten last bullet of item 4 of "Answers in brief", repeated in the README, describes the place prior of the second reading wrongly: it says the places of w with observation o *together* weigh λ(o)·c(w), spread evenly. Theorem E asks that *each* weigh λ(o)·c(w). What the sentence describes is the first row of the note's own Sleeping Beauty table, which the table marks "not coherent" on the instance reading (new finding 1, verified by computation).
* **The new proof of Proposition H(b) is right but needs a hypothesis** that the statement does not have: some local utility must not be constant (new finding 2).
* **The other new arguments are correct:** the sentence added to Section 2.2, the hypotheses of Proposition F, the absent-minded driver example, the claim c = Λ·S for the agent who observes nothing, and the ultrafilter example.
* **Five summary statements still say more than the theorems** (new findings 3 to 7). Four were in the text before the corrections and were not on the first referee's list; one (7) comes from a correction. Two more sentences added in this round are unclear, or false if read literally (new findings 8 and 9).
* **The numbers of Section 5 agree with the output.** `python3 local_guys.py` reproduces `results/local_guys.out` byte for byte, and the six tests pass. Each changed function now tests what its docstring and its output line say.

## The 19 findings

| # | status | why |
|---|---|---|
| 1 | RESOLVED | "between 6·10^10 and 1.4·10^14 … 1 to 11 bits … At 20 bits more it is between 1.3·10^8 and 5.4·10^8" agrees with the output (5.79·10^10 to 1.41·10^14; 1.34·10^8 to 5.37·10^8). I recomputed the range with my own implementation on 4346 values of N₂, with every power of two in the range and its neighbours: same extremes. The lower end is rounded up (new finding 10). |
| 2 | RESOLVED | The hypothesis "one world has three places and another two" is in all three places (item 4, after Proposition F, "New here"). The sharpness remark is true: I enumerated all assignments for 13 size patterns. |
| 3 | RESOLVED | Section 5 and Section 8 now separate the cases. Both new claims hold (c = Λ/S under μ̄; c = Λ·S for the agent who observes nothing). The new heading and the Section 8 parenthesis generalise a little too far (new finding 7). |
| 4 | RESOLVED | (a) The three conditions come before the sum, in the brief and the README. (b) "Finite for all but finitely many worlds, with a finite sum over those" is in the brief, the title of Theorem A, Sections 6, 8, 9 and the README. Small points in new finding 10. |
| 5 | RESOLVED | The restriction to choices that affect only being-moments with his observation is in item 7, Section 6 and the README. Two new points: the restriction to the policy reading is still missing (new finding 3), and the new H(b) needs a hypothesis (new finding 2). |
| 6 | RESOLVED | Item 4 and Section 8, the places the first referee pointed at, now say what Theorems C and E prove. The phrase objected to, "he is the multiversal agent", is still in item 7, and in the same sense in item 6, Section 4 and the README's item 5, which the first referee did not list (new finding 5). |
| 7 | PARTLY | The four sentences pointed at are fixed. The sentence written to replace "idle or forced to be uniform" in item 4 and in the README is false for the second reading (new finding 1). "New here" still says "idle or forced" (new finding 10). |
| 8 | RESOLVED | "Lower semicomputable with a finite sum, and … at least a constant times every other such weighting." |
| 9 | RESOLVED | "Σ_i μ(i) and Σ_i μ(i)·sup\|u_i\| finite." |
| 10 | PARTLY | The definition and Proposition F are fixed, and the new hypotheses of F are the right ones. In Section 4 the new sentence "where the c named has Σ_w c(w)·sup\|U_w\| finite" is false as an assertion for the first row, and the new clause makes "coherent" in Proposition G(a) depend on the reading (new finding 8). |
| 11 | RESOLVED | All four: w₁ is one of the three fixed essential worlds and lies in every S; the enumeration starts with it; η is at most u_w(x_w) − u_w(y_w); Section 2.2 asks for continuous U_w. |
| 12 | RESOLVED | One chosen instance per observation and world in Corollary C′ and Proposition D; "The action of o_j has no effect anywhere else"; the wording about w₀ is right. |
| 13 | RESOLVED | The redundant hypothesis is gone from Theorem E(a), and the proof says where the two sums come from. |
| 14 | RESOLVED | Sections 7 and 8. |
| 15 | RESOLVED | Section 6 states the three provisos. Table E of the first note does use a code on N as world prior. |
| 16 | RESOLVED | Item 7 and the README. |
| 17 | RESOLVED | Proposition B(d) and item 3. |
| 18 | RESOLVED | "An order in which every set of instances has a first one", and "The belief is now a rule that depends on the rest of the policy". |
| 19 | RESOLVED | All six. The driver example is inside the setting and correct. The ultrafilter example is correct. One small point on the Briggs sentence in new finding 10. |
| on the code | RESOLVED | See the section on the code below. |

## New findings

### 1. ERROR. The form of the place prior on the second reading (Answers in brief, item 4, last bullet; README, item 3, last bullet)

* **Sentences.**
  * `preferences.md`, item 4: "Its form is fixed: the places of w where he observes o together weigh λ(o)·c(w) for a λ that cancels out, and inside these the weight is spread freely on the first reading and evenly on the second."
  * `README.md`, item 3: "The rest of his prior says nothing about his preferences: the places of w where he observes o together weigh λ(o)·c(w) for a λ that cancels out, and inside these the weight is spread freely on the first reading and evenly on the second."
* **Why it is false.** On the second reading Theorem E asks that each place in w where he observes o have weight λ(o)·c(w). Together they weigh λ(o)·c(w)·N_o(w). A total of λ(o)·c(w) spread evenly gives each place λ(o)·c(w)/N_o(w), which is exactly the "divided by the number of such places" that the second bullet of the same item rules out.
* **Counterexample** (`second-pass/check_place_sentence.out`). Sleeping Beauty with weights H: 1/2; 1/2 and T: 1/2; 1/4, 1/4.
  * The sentence's condition holds with c = (1/2, 1/2) and λ = 1, and the weight is spread evenly.
  * This is the first row of the note's table in Section 3.2, marked "not coherent" on the instance reading. No λ and c satisfy μ(i) = λ(obs(i))·c(w(i)): Sunday needs c(H) = c(T), waking needs c(H) = 2·c(T).
  * For the multiversal agent with c = (1/2, 1/2): let the first waking instance in T raise U_T by 1 if it does a, and the waking instance in H lower U_H by 3/4 if it does a. Then V_c = constant + (1/8)·P(a on waking), the best policy is always a, and at that policy a waking instance values deviating at +1/8. With each waking place at weight λ·c(w) (the SIA row) the same deviation is worth −1/12.
  * On 2464 random structures built as the sentence says, μ(i) = λ′(o)·c(w) holds with the same c exactly when N_o(w) is the same in all worlds where o occurs (477 cases).
* **Fix.** "Its form is fixed. On the first reading the places of w where he observes o together weigh λ(o)·c(w), spread among them in any way. On the second reading each of them weighs λ(o)·c(w), so together they weigh λ(o)·c(w)·N_o(w). In both, λ cancels out." The same in the README.

### 2. GAP. The new Proposition H(b) needs a local utility that is not constant

* **Sentence.** Section 6, Proposition H(b): "If some world has two instances with different observations, no relation agrees with him in all environments, whatever μ is."
* **The proof is right where it applies.** I checked its two environments in 2536 cases: self o is indifferent between y and y′ in the first, self o′ strictly prefers y in the second, so a relation would need both y′ ≽ y and not y′ ≽ y.
* **What is missing.** The proof takes y and y′ "with u_j(y_j) > u_j(y′_j)". The hypotheses of Proposition H do not give two such outcomes. Section 3.1 has the standing assumption "the values of each U_w form an interval of positive length"; Section 6 has no counterpart for the u_i.
* **Counterexample to the statement as written** (`check_propH.out`, part 2). One world, two instances with different observations, every u_i constant. Every self is indifferent in every environment, so the relation "all multiverses are equally good" agrees with him.
* **How much is needed.** It is enough that one of the two instances has a utility that is not constant (the roles of i and j can be exchanged).
* **Fix.** "If some world has two instances with different observations, and the local utility of one of them is not constant, no relation agrees with him in all environments, whatever μ is." Or state once in Section 6 that every u_i takes at least two values.

### 3. OVERCLAIM. "Every such measure is coherent" holds on the policy reading only

* **Sentences.**
  * Answers in brief, item 7: "For him the measure on being-moments is the preference itself, and every such measure is coherent in decision problems where his choice affects only being-moments with his observation (Proposition H)."
  * README, item 6: "every such measure is coherent in decision problems where his choice affects only being-moments with his observation".
  * Section 6: "So here there is no condition on the prior at all, as long as his choices affect only beings with his observation."
* **Why.** Section 6 defines this agent "on the policy reading", and Proposition H(a) is about that reading. The summaries do not say so, and the brief has just told the reader (item 4) that there are two readings.
* **Counterexample on the instance reading** (`check_propH.out`, part 3; the instance reading for this agent is my extension of Section 3.3: an instance changes its own action and cares about its own local outcome). One world, two instances i and j with the same observation. If j does a, i's local utility is 1 and j's is −ε; otherwise both are 0. No choice affects a being-moment with another observation. V_μ = (μ(i) − ε·μ(j))·P(a), so for small ε the best policy is always a. At that policy an instance values deviating at +ε·μ(j)/(μ(i) + μ(j)) > 0. This holds for every μ (500 random weightings). On the policy reading the same agent ranks the two actions as V_μ does.
* **Fix.** Add "on the first reading" in the three places. On the second reading the corresponding restriction would be that an instance's action affects only its own being-moment.

### 4. OVERCLAIM. "And nothing else" is proved on the first reading only

* **Sentences.**
  * Answers in brief, item 4: "So the multiversal preferences that correspond to such agents are sums Σ_w c(w)·U_w with bounded U_w, and nothing else."
  * README, item 3: "So the multiversal preferences of such agents are sums Σ_w c(w)·U_w and nothing else."
  * Section 8: "**Which multiversal preferences correspond to agents who care about their own universe and have a prior on where they are?** The additive ones, Σ_w c(w)·U_w."
* **Why.**
  * *First reading.* Theorem C(a) assumes no separability, and its fourth consequence says that every transitive relation that agrees with him is ≽_c "on the pairs that differ only on the worlds of one W_o". The remark after the theorem has the right wording: "a weighted sum of the U_w wherever it is tested". Outside those pairs, and between components of G, the relation is not determined. The summary drops "wherever it is tested".
  * *Second reading.* Theorem E starts from a given sum V_c. The note does not ask whether the best policies of a multiversal preference that is not a sum could always be stable for some prior on places, and the setting of Section 3.3 does not say how a preference that is not a sum ranks randomising policies. So "nothing else" is not shown there.
* **Missing step, not a counterexample.** I did not find a preference that is not a sum and matches a local agent on the second reading.
* **Fix.** "So the multiversal preferences that correspond to such agents are sums Σ_w c(w)·U_w with bounded U_w. On the first reading nothing else is possible wherever his choices test the preference; on the second reading only sums were considered."

### 5. OVERCLAIM, minor. "He is the multiversal agent" is still in four places

* **Sentences.**
  * Answers in brief, item 7: "with stopping pointers he is coherent, he is the multiversal agent whose c is the world prior Λ, and the pointer weights cancel out of every decision."
  * Answers in brief, item 6: "The Doomsday reasoner is then exactly the agent who cares about world w in proportion to P(w)/N(w)."
  * README, item 5: "the Doomsday reasoner is exactly the agent who cares about a world in proportion to P/N."
  * Section 4: "Both are coherent. They are the multiversal agents with c = P and with c = P/N."
* **Why.** This is the first referee's finding 6, which was corrected in item 4 and Section 8 only. Theorem C gives agreement one self at a time. The note's own example after Theorem C (one world, two instances with different observations, "Both doing b is stable") has no observation twice in a world, so it applies to an agent who sees his whole past and to a being that knows its rank: he has a stable policy that the multiversal agent would not choose (`results/local_guys.out`, "stable policies of the coordination problem").
* **Fix.** Item 7: "each of his selves ranks his options as the multiversal agent with c = Λ does". Items 6 and README 5: "The Doomsday reasoner then matches, one self at a time, the agent who cares about world w in proportion to P(w)/N(w)." Section 4: "They match the multiversal agents with c = P and with c = P/N."

### 6. OVERCLAIM, minor. "The known Dutch books against Sleeping Beauty are cases of this"

* **Sentence.** Answers in brief, item 5: "The known Dutch books against Sleeping Beauty are cases of this."
* **Why.** "This" is Proposition D, which is for the first reading. The body says less: "Dutch books of this kind are known in the Sleeping Beauty literature". Section 9 as corrected contradicts the brief:
  * "This note constructs a sure loss only on the policy reading (Proposition D); on the instance reading "not coherent" means an unstable optimum (Theorem E(b)), and no Dutch book is built here." Of the two Dutch-bookable combinations it reports from Briggs, one (the halfer who is a causal decision theorist) is on the instance reading.
  * Of Conitzer's Dutch book it says "that argument does not apply to it".
  * Korzukhin's is "outside games with additive payoffs".
* **Fix.** "Some of the known Dutch books against Sleeping Beauty are cases of this (Section 9)."

### 7. MINOR. "In the other coherent cases the pointer reweights worlds" generalises from two cases

* **Sentences.**
  * Section 5, heading of the new bullet: "*In the other coherent cases the pointer reweights worlds.*"
  * Section 8: "or a reweighting of worlds by their pointer mass (μ̄, or a coarser observation where that is coherent)".
* **What is right.** The two cases named in the bullet. Under μ̄ with the whole past seen, c = Λ/S. With stopping pointers and nothing observed, m_o(h) = Λ(h)·S(h), G is a star, the agent is coherent on the policy reading, and c = Λ·S is the only c up to one factor (400 random families of each kind, and the first referee's two-world example: ratios 5/7 and 1/3). "In both cases the pointer enters only through the pointer mass of whole worlds" is true.
* **What is not.** A coarser observation can be coherent with the pointer cancelling, as it does when the whole past is seen. Example (`check_sec5_bullet.out`, part 3): worlds h = (x, y) and h′ = (x, y′) that share their first being-moment, observation "first" at x and "later" at y and y′, stopping pointers. The agent is coherent exactly when σ(y) = σ(y′), and then c = Λ. With a third world (x, y, z) and a third observation at z, c is Λ while the ratios of Λ·S and Λ/S differ from it (3/2 against 63/82 and 41/14).
* **Fix.** Heading: "*In two other coherent cases the pointer reweights worlds.*" Section 8: "(μ̄, or an agent who observes nothing)".

### 8. UNCLEAR, false if read as an assertion. Section 4 and Proposition G(a) after the change to the definition

The definition now reads "for some positive functions λ and c with Σ_w c(w)·sup|U_w| finite". Two sentences have not caught up.

* **(a) Section 4.** "Each entry in the instance column is the definition of coherence applied to the weights μ(i), where the c named has Σ_w c(w)·sup|U_w| finite."
  * For the second and third rows this is true: c = P has a finite sum by assumption, and c = P/N is smaller.
  * For the first row, "coherent iff the counts factorise; then c = P/k", it does not follow. Example (`check_instance_definition.out`, A): worlds w₁, w₂, …, observation o_j twice in w_j and once in w_(j+1), P(w_j) = 2^(−j), sup|U_w| = 1. The counts factorise with k(w_j) = 2^(−(j−1)). G is connected, so c = P/k is fixed up to one factor, and it is constant: its sum is infinite. By the new definition this agent is not coherent on the instance reading although the counts factorise.
  * Fix: "Each entry in the instance column is the definition of coherence applied to the weights μ(i). In the first row it also asks that Σ_w (P(w)/k(w))·sup|U_w| be finite; in the other two rows the c named has a finite sum because P has."
* **(b) Same paragraph.** "on the instance reading some best policy of the multiversal agent is one that an instance wants to leave (Theorem E(b))." A non-coherent agent has no multiversal agent of his own. What Theorem E(b) gives is: for every c with Σ_w c(w)·sup|U_w| finite there is a decision problem in which some best policy of Σ_w c(w)·U_w is one that an instance wants to leave.
* **(c) Proposition G(a) and Section 3.1.** "no observation occurs twice in a world, the two readings are the same, and the agent is coherent exactly when τ_h(n) = α(h)·b(h⟨n⟩)". The two readings are the same, but the two definitions of "coherent" now differ by the summability clause. Example (`check_instance_definition.out`, B): o_j once in w_j and once in w_(j+1), all weights 1, sup|U_w| = 1. The standing assumptions hold, m_o(w) = λ(o)·c(w) with c constant, and no c has a finite sum. Fix: say "coherent on the policy reading" in G(a), or assume in Section 5 that Σ_h Λ(h)·α(h)·sup|U_h| is finite.

### 9. UNCLEAR. `note.md`, Section 12, last bullet: the insertion separates "Its" from "the prior"

* **Sentences.** "The note takes the prior as given and works it out. The second note ([`preferences.md`](preferences.md)) asks what kind of thing a right prior would be, and gives one argument on the choice of pointers: an agent who cares about the outcome of his universe and sees his whole past cannot coherently use look-ahead pointers (its Proposition G). Its consequences, the weight on first beings and on last beings of closed worlds among them, are reasons for or against it that the reader will weigh."
* **Why.** Before the insertion "Its consequences" meant the prior's. Now it follows "(its Proposition G)" and reads as the consequences of that proposition or of the second note.
* **Fix.** Move the inserted sentence to the end of the bullet, or write "The prior's consequences".

### 10. MINOR. Small things

* **Section 5, the lower end of the range.** "between 6·10^10 and 1.4·10^14": the smallest value is 5.79·10^10, so the stated lower end is above it. The other three figures are rounded to two digits. Write "5.8·10^10".
* **Answers in brief, item 2, and README, item 1.**
  * "Continuity means here that every strict preference is decided by finitely many worlds." This is a consequence of continuity in the product topology and not its meaning. Write "implies".
  * "outcome spaces that are connected": Theorem A asks for connected and separable spaces.
  * "So some worlds must count for much more than others": only when there are infinitely many worlds. With three worlds V = x₁ + x₂ + x₃ treats them alike. The remark after Theorem A says "With infinitely many worlds".
* **Section 8, "What prior should we have?"** "Coherence gives the form and no more: separable, and if continuous, with stakes that are summable outside finitely many worlds." Coherence, as defined in Section 3, gives a sum wherever the agent's choices test the preference (Theorem C), with a c that "need not be summable". The summable stakes come from continuity of a multiversal preference (Theorem A), and are not a coherence condition.
* **Section 9, "New here", second bullet.** "that the place part of the prior is idle or forced": on the policy reading it is free only inside each set of places of a world that share an observation, as Section 6 now says.
* **Section 9, on Briggs.** "The first two are the coherent cells of the tables in Sections 3.2 and 4." The tables have a third coherent cell, SSA with all instances on the instance reading. Write "are two of the coherent cells".
* **Section 8, the ultrafilter example.** "which needs the axiom of choice": a free ultrafilter needs a form of it (the ultrafilter lemma), which is weaker than the full axiom. Write "a form of the axiom of choice".
* **After Proposition F.** "The condition is sharp: if every world has at most two places, …" covers one of the two ways the hypothesis can fail. In the other (one world with three or more places, every other world with one) every positive μ is coherent on the policy reading, so constant weights serve on both readings there too. The claim "sharp" is true; the reason given is half of it.
* **`verification/response.md`.** Its last line says "The corrections made after this pass were then read by a second referee: see the next section." There is no next section yet. Its heading counts "5 gaps"; the first report has four findings marked GAP and one "ERROR, minor" (finding 8).

## What I checked and found correct

**New arguments.**

* *Section 2.2, "by Theorem A(b) every pair with continuous U_w that represents ≽ in this way is of this kind."* True. For such a pair put ũ_w = c(w)·(U_w − U_w(z_w)). On pairs that differ on finitely many worlds the sum is finite, so the ũ_w represent every ≽_S, and Debreu's uniqueness on the finite sets S, compared through unions, gives ũ_w = α·u_w with one α. This is the argument in the proof of A(b); it does not need the ũ_w to have the properties in (a) beforehand.
* *Proposition F with its new hypotheses.* Σ_i μ(i)·(1 + sup|U_w(i)|) finite and μ positive give the standing assumptions for every obs. In (a), μ constant on each world gives c with Σ_w c(w)·sup|U_w| ≤ Σ_i μ(i)·sup|U_w(i)|, so the new clause of the definition holds. Proof of (b) reread; the assignments it names defeat every weighting in 2000 random cases. All assignments enumerated for 13 size patterns (`check_propF_examples.out`): with at most two places per world, constant weights are coherent on both readings; with one large world and singletons, every weighting is coherent on the policy reading; with sizes (3,2), (3,2,1), (3,3), (4,2), (3,2,2), none tried is. On the instance reading, constant weights always and others never, including weights that differ at one instance only.
* *The definition "coherent on the instance reading".* With the new clause it is equivalent, by Theorem E(a) and (b), to: for some c with Σ_w c(w)·sup|U_w| finite, every best policy of V_c is stable in every environment. See new finding 8 for what the clause does elsewhere.
* *The absent-minded driver example.* V(p) = 4p − 3p², largest at p = 2/3 with V = 4/3. At p = 2/3 both deviations are worth 0. At p = 1 exiting is worth +1; at p = 0 continuing is worth +2. So "Continuing with probability 2/3 is best and stable, and neither pure policy is stable" is right, and the example is inside the setting (both instances always exist). The coordination example is right too.
* *"An agent with stopping pointers who observes nothing at all is coherent on the policy reading with c = Λ·S."* Right; Σ_h Λ(h)·S(h) ≤ 1, so the standing assumptions hold, also for worlds with infinitely many being-moments.
* *The ultrafilter example.* For a free ultrafilter 𝒰 on the indices of the worlds, put x ≽ y when {n : Σ_(w ≤ n) (u_w(x_w) − u_w(y_w)) ≥ 0} is in 𝒰. This is complete (one of the two sets is in 𝒰), transitive (the partial sums add, and 𝒰 is closed under intersection), and every set of worlds is separable (the partial sums do not involve the common part). Every world is essential. A gain of δ in one world and a loss of δ in any other cancel from some n on, so all worlds have the same exchange rate. On pairs that differ on finitely many worlds it is represented by Σ_w (u_w(x_w) − u_w(y_w)), so by Debreu's uniqueness any representation as in Theorem A would have equal stakes in all worlds, which are not summable.
* *Proposition H(b)'s proof*, with the hypothesis of new finding 2.

**The corrected proofs.** Theorem A (the three fixed essential worlds, the family, the enumeration, the bound on η); Theorem C (the wording on w₀ and x^k = x⁰); Corollary C′ and Proposition D with chosen instances (each cycle world changes by a_(j+1) − b_j − 2φ = −2φ, and the three bullets of D follow); Theorem E(a) without the redundant hypothesis; Proposition B(d); the Section 3.4 argument with a well-order (induction over the instances before the first one with observation o).

**Summaries, sentence by sentence.** Every sentence of "Answers in brief" items 1 to 8, the README's items 1 to 7, the three "What the theorem says" lists, "What this means for the question", "What this says about the first note", the list after "The first note, read this way", Section 8 and "New here" was matched to a statement in the body. All match except those in the new findings above.

**The additions to `note.md`.**

* Header: accurate.
* End of Section 10.4: accurate. It matches "The weight is used once" in Section 6 of the second note.
* Section 12, last bullet: the content is accurate (Proposition G(a)); see new finding 9 for the wording.

**References to the first note.** Its Section 6.1 says "Under μ̄ there is a shift toward worlds with a smaller pointer mass" and has the paragraph "What a being knows". Its Theorem 2 gives c₀·m(1) ≤ S(h) ≤ 1. Its Table E has "World prior: the same code on N".

## On `code/local_guys.py` and `results/local_guys.out`

`python3 local_guys.py` reproduces `results/local_guys.out` byte for byte. `python3 -m pytest -q test_local_guys.py`: 6 passed.

| function | does it test what its docstring and output line say? |
|---|---|
| `check_theorem_C_necessity` | Yes. Part (i) builds the levels x⁰, …, x^k, asserts x^k = x⁰, and for each step builds an environment in which one chosen instance per world decides between x^(j−1) and x^j, then asserts from the self's posterior expected utility that he strictly prefers x^j under every policy. That no transitive relation agrees is then a deduction, which is fine. The x^j are vectors of utility levels, not outcomes. Part (ii) is the trading environment. The docstring says the stable policies are "exactly" those in which every cycle self trades; the code asserts one inclusion and one member. I checked equality for the 60 structures of the run, and Proposition D's three bullets for all 115 stable policies (`check_code_claims.out`). 55 of the 60 cycles have k = 2 and 5 have k = 3; in 43 a cycle observation occurs several times in a cycle world. |
| `all_obs_coherent`, `check_proposition_F` | Yes. All set partitions are enumerated (15, 52, 203 for 4, 5, 6 instances). "No weights" in (b) is tested on 8 weightings constant on each world and 8 with all weights different, per size, and the output line says "8 random weightings each". |
| `partial_past` | Yes. It builds the five-instance structure of Proposition G(b), finds the cycle by brute force and returns its product; I get (σ₂ + σ₃)/σ₂ for three choices of σ and two world priors. |
| `lookahead_range` | Yes, on a grid of 25 values of N₂ (10^12, 10^12.5, …, 10^24), which the docstring states and the output line does not. My scan of 4346 values gives the same extremes to four digits, and the factor is decreasing in the number of extra bits. |

The numbers in Section 5 against the output: 5.79·10^10 and 1.41·10^14 for 1 to 11 extra bits (note: "6·10^10 and 1.4·10^14"); 1.34·10^8 and 5.37·10^8 at 20 bits (note: "1.3·10^8 and 5.4·10^8"). My four-mode weights equal `code/codes.py` exactly on 3000 random inputs.

## What I did not check

* The proofs the first referee found correct and that were not changed, beyond the corrected lines.
* Debreu's theorem, Wald's theorem, and the literature claims of Section 9.
* The first note's theorems, beyond reading the statements cited.
* The instance-reading statement of Section 3.4.
* The first referee's programs in `verification/preferences/`. I did not rerun them.
* Whether a multiversal preference that is not a sum can match a local agent on the second reading (new finding 4).

## Files

In `verification/preferences/second-pass/` (Python 3 standard library):

| script | output | checks |
|---|---|---|
| `sp_lib.py` | | my own implementation of Section 3 |
| `check_place_sentence.py` | `check_place_sentence.out` | new finding 1 |
| `check_propH.py` | `check_propH.out` | the proof of H(b); new findings 2 and 3 |
| `check_sec5_bullet.py` | `check_sec5_bullet.out` | the new bullet of Section 5; new finding 7 |
| `check_instance_definition.py` | `check_instance_definition.out` | new finding 8 |
| `check_propF_examples.py` | `check_propF_examples.out` | Proposition F and its sharpness; the examples after Theorem E |
| `check_lookahead.py` | `check_lookahead.out` | the numbers of Section 5 |
| `check_code_claims.py` | `check_code_claims.out` | the changed functions of `code/local_guys.py` |
