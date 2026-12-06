# Referee report on `preferences.md`, "Which preferences over the multiverse are priors?"

Referee 4, independent and adversarial. 6 December 2026. My scripts and their outputs are in [`verification/preferences/`](preferences/). I wrote and ran all of them before opening `code/local_guys.py`, `code/test_local_guys.py` or `results/local_guys.out`.

## Verdict

* **The theorems are right.** I read every proof line by line and found no false theorem, proposition or table cell. Theorems A, C, E, Propositions B, D, F, G, H, Corollary C′, the Sleeping Beauty table and the table of Section 4 are correct as stated. My own exact-arithmetic checks agree with all of them.
* **One number is wrong.** The upper end of the range in Section 5 ("4·10^14") is not in the cited output and cannot be reached; the correct figure is 1.4·10^14 (finding 1).
* **The summaries overclaim, as in the first note.** Seven summary statements say more than the theorems behind them (findings 2 to 7 and 14). Four of them are false as written: the summary of Proposition F, "where he is coherent, the pointer weight cancels", "the total stakes are finite", and "every such measure is coherent". Each finding gives a counterexample, and I verified by computation those that can be computed.
* **The proof gaps are small and all can be filled** (findings 9 to 13). None changes a statement.
* **`code/local_guys.py` tests most of what it says,** with two lines of `results/local_guys.out` that sound stronger than what is run (last section).

## Findings

### 1. ERROR. Section 5, "How large the disagreement is with look-ahead pointers": the upper end of the range

* **Sentence.** "The last being of the short world weighs it against the long one more heavily than the first being does, by a factor between 6·10^10 and 4·10^14, depending on the code, on N₂ and on what the modes that use the total cost ([`results/local_guys.out`](results/local_guys.out))."
* **Why it is wrong.**
  * The cited file has twelve numbers. The smallest is 5.786·10^10 (delta, 11 extra bits, N₂ = 10^12) and the largest is 1.407·10^14 (omega, 1 extra bit, N₂ = 10^24). The note's "4·10^14" is not there.
  * I re-implemented the four-mode language from the description in `note.md`, Section 8. My implementation reproduces the 36 "closed" entries of the first note's Table D and, afterwards, equals `code/codes.py` exactly on 2000 random inputs. It gives the same twelve numbers. Over the omega and delta codes, 1 to 11 extra bits, and N₂ from 10^12 to 10^24 in steps of 10^0.1, the factor runs from 5.79·10^10 to 1.41·10^14 (`check_sec5_range.out`).
  * No setting reaches 4·10^14. For large N₂ the omega factor is 2^(49−pen)/(1 + 2^(1−pen)), which is 2^47 = 1.41·10^14 at one extra bit and at most 2^49/3 = 1.9·10^14 even at zero extra bits.
  * The range also depends on a restriction the sentence does not state: 1 to 11 extra bits. At 20 extra bits, a column of the first note's tables, the factor is 1.3·10^8 to 5.4·10^8.
* **Fix.** "by a factor between 6·10^10 and 1.4·10^14, for modes that cost 1 to 11 bits more than counting".

### 2. OVERCLAIM, false as written. The three summaries of Proposition F drop its hypothesis

* **Sentences.**
  * Answers in brief, item 4: "*A prior on places that works whatever he will observe* exists only on the second reading, and it is c(w) on every place of w (Proposition F)."
  * After Proposition F: "A prior on *where in his world he is* that is fixed before he knows what he will see exists in one form only: every place in w has weight c(w), and choices are read instance by instance. On the policy reading there is no such prior, and none is needed."
  * Section 9, "New here": "*Proposition F:* a prior on places that is fixed before the observations exists only on the instance reading."
* **Why.** Proposition F(b) assumes "some world has at least three instances and another has at least two". The summaries do not, and without it they are false. Verified in `check_tables.out`, by enumerating every assignment of observations (all set partitions):
  * If every world has at most two instances (sizes (2,2), (2,2,2), (2,1,2)), the prior that is constant on each world is coherent on the policy reading for every obs. So the same prior works on both readings.
  * If only one world has more than one instance (sizes (3,1), (3,1,1), (4,1,1)), every positive μ is coherent on the policy reading for every obs, because G has no cycle with two worlds.
  * The hypothesis of (b) is sharp: sizes (3,2) fail for every μ tried, sizes (2,2,…) do not.
* **Fix.** Add the hypothesis to each of the three sentences, for instance "exists only on the second reading, as soon as one world has three places and another two".

### 3. OVERCLAIM, false as written. "Where he is coherent, the pointer weight cancels"

* **Sentences.**
  * Section 5, "What this says about the first note": "*For an agent who cares about his universe, the pointer does no work.* Where he is coherent, the pointer weight cancels."
  * Section 8, "Not settled": "The two kinds of agent treat the first note's prior in opposite ways: idle or incoherent for the first, the whole content for the second."
* **Why.** Proposition G(a) itself contains a case in which he is coherent and the pointer does not cancel, and there is a second such case with the base prior μ.
  * *μ̄, whole past observed.* G(a) says "coherent, with c = Λ/S". S(h) is the pointer mass, so the pointer sets the weight of the world. Example (`check_sec5.out`): worlds ♦ and ♦♦, Λ = 1/2 each, σ(♦) = 1/4. With σ(♦♦) = 1/10, c(♦)/c(♦♦) = 7/5 and the first being gives the short world probability 7/12. With σ(♦♦) = 1/2 these are 3 and 3/4. The first note says the same in its Section 6.1: "Under μ̄ there is a shift toward worlds with a smaller pointer mass."
  * *μ with stopping pointers, coarse observation.* Let the agent observe nothing (one observation). G is then a star, so he is coherent on the policy reading, with c = Λ·S. In the same two worlds c(♦)/c(♦♦) is 5/7 or 1/3, depending on σ(♦♦) (`check_summaries.out`, item 4).
* **What is true.** The pointer weight cancels for stopping pointers when the whole visible past is observed (Answers in brief, item 7, says exactly this and is right).
* **Fix.** Section 5: "With stopping pointers and the whole past observed, the pointer weight cancels. Under μ̄ it does not: the world weight is Λ/S. An agent who sees less is either incoherent or coherent with a c that contains pointer masses." Section 8: "idle (μ, whole past seen), a reweighting of worlds by pointer mass (μ̄, or a coarser observation where coherent), or incoherent (look-ahead pointers; a partial past in general)".

### 4. OVERCLAIM. The summaries of Theorem A

Two separate points.

**(a) "Exactly when it is separable" drops the hypotheses that give the sum.**

* **Sentences.** Answers in brief, item 2: "**A multiversal preference is "a prior and a utility function" exactly when it is separable across worlds:** how it ranks the outcomes of some worlds does not depend on how the other worlds go (Theorem A)." Then: "It is then a sum Σ_w u_w(outcome of w)." Then: "If in addition every strict preference is decided by finitely many worlds (continuity), …". Also Section 8: "For separable preferences it turns the prior into a weighting of worlds".
* **Why.** The order of the three sentences says: separable gives a sum, and continuity is an extra that gives finite stakes. Theorem A needs continuity already for the sum, and it needs connected separable outcome spaces and at least three essential worlds.
  * *Without continuity:* the lexicographic order on ℝ³ (three worlds) is a weak order in which every set of worlds is separable (checked by brute force on a grid, `check_summaries.out`), all three worlds are essential, and it has no real-valued representation at all (Debreu's classical example), so it is not a sum.
  * *With two essential worlds:* V = x₁ + x₂ + min(x₁, x₂) on ℝ² is continuous and every set of worlds is separable, but it is not additive. The Thomsen condition fails: (0, 3/2) ∼ (1/2, 1/2) and (1/2, 5/2) ∼ (1, 3/2), yet V(0, 5/2) = 5/2 ≠ 2 = V(1, 1/2) (`check_summaries.out`).
* **Fix.** As in the README's version of this item: "… exactly when it is separable across worlds, for a continuous preference on connected outcome spaces with at least three worlds that matter."

**(b) "The total stakes are finite" is not what Theorem A says.**

* **Sentences.**
  * Answers in brief, item 2: "the total stakes Σ_w (sup u_w − inf u_w) are finite."
  * Title of Theorem A: "(separable and continuous means additive with finite stakes)".
  * Section 6: "A continuous preference that is separable across instances is a sum Σ_i v_i(y_i) with finite total stakes."
  * Section 8: "separable, with finite stakes if continuous."
  * Section 9: "*Theorem A for countably many worlds,* with the finite stakes."
* **Why.** Theorem A(a) says the stakes are finite "for all but finitely many w" and summable over those. Finitely many worlds can have unbounded utility. Example: X_w = ℝ for all w, V(x) = x₁ + Σ_(w ≥ 2) 2^(−w)·arctan(x_w). By Theorem A(c) this is a continuous weak order with every set of worlds separable; every world is essential; the total stakes are infinite. With three worlds, V = x₁ + x₂ + x₃ has all stakes infinite.
* **What is true.** The remark after Theorem A has it right: "For every ε, all but finitely many worlds have stakes below ε." So does Proposition B(c), which assumes every u_w bounded.
* **Fix.** "the stakes of all but finitely many worlds are finite and have a finite sum" in each place. The README repeats the sentence ("Continuity forces the total stakes to be finite").

### 5. OVERCLAIM, false as written. "Every such measure is coherent (Proposition H)"

* **Sentences.**
  * Answers in brief, item 7: "For him the measure on being-moments is the preference itself, every such measure is coherent (Proposition H), and the first note's numbers are his exchange rates".
  * Section 6: "the measure on being-moments is the preference, every measure is coherent, and the multiversal move does not constrain it." And later: "Both are coherent here."
* **Why.** Proposition H(a) holds only in environments without spillovers between observations, and H(b) says it fails otherwise. The failure is total: with spillovers allowed, no relation at all agrees with the selfish local agent, whatever μ is, as soon as one world contains two instances i, j with different observations o, o′.
  * Take two tuples y, y′ that differ only at j, with u_j(y_j) > u_j(y′_j).
  * Environment 1: j's local outcome is y_j if i does a and y′_j otherwise. Self o is indifferent, so agreement needs y ≽ y′ and y′ ≽ y.
  * Environment 2: j's local outcome is y_j if j does a and y′_j otherwise. Self o′ strictly prefers a, so agreement needs not y′ ≽ y.
  * So "every measure is coherent" is true only for the restricted class of environments, or for the ex ante chooser of H(c). In the sense of Section 3 (all environments) no measure is.
* **The sentence in Section 6 before the claim carries the restriction** ("as long as his choices affect only beings with his observation"). Item 7 and "Both are coherent here" do not.
* **Fix.** Item 7: "every such measure is coherent in decision problems where his choice affects only being-moments with his observation (Proposition H)". The README repeats the unrestricted sentence.

### 6. OVERCLAIM. What "exactly" means on the instance reading, and "he is the multiversal agent"

* **Sentences.**
  * Answers in brief, item 4: "His choices are those of one multiversal preference exactly in the following cases." Then: "*If he takes his choice to change only what he himself does, at the one place where he is* (Theorem E): exactly when every place in w where he observes o has the same weight λ(o)·c(w)".
  * Item 4, first bullet: "Then he is the multiversal agent Σ_w c(w)·U_w."
  * Section 8: "Such an agent is one of them exactly when his prior on places has the form of Theorem C or Theorem E."
* **Why.**
  * *Instance reading.* Theorem E proves: for a given c with Σ_w c(w)·sup|U_w| finite, every β that maximises V_c is stable in every environment exactly when μ = λ·c. That is not "his choices are those of the multiversal preference". The note's own example after Theorem E has a stable β that is the worst policy. The property with the "exactly" is "the multiversal optimum is always among the policies he is content with".
  * *Policy reading.* Theorem C gives agreement one observation at a time. The note's own example ("Both doing b is stable") has a stable policy that the multiversal agent would not choose. Also c is fixed only up to a factor on each component of G, and may not be summable, in which case "Σ_w c(w)·U_w" is the partial relation ≽_c and not a weak order. So "one multiversal preference" and "he is the multiversal agent" both say more than Theorem C.
* **The body has all three caveats** (the remarks "Agreement is one observation at a time", "Some exchange rates are not tested", "c need not be summable", "The correspondence is weaker here"). The summary has none. The README's wording of the second reading is accurate and could be copied: "the best policies of Σ_w c(w)·U_w are ones no instance wants to leave, in every decision problem, exactly when …".
* **Fix.** Item 4, lead: "Each of his selves ranks his own options as one multiversal preference does (first reading), or the best policies of one multiversal preference are always ones he is content with (second reading), exactly in the following cases." First bullet: "Then each self ranks his options as the agent Σ_w c(w)·U_w does, given what the other selves do."

### 7. OVERCLAIM, minor. What is said about the "place part" of the prior

* **Sentences.**
  * Section 6: "On the policy reading his prior on places inside a world is free, and it need not be κ."
  * Section 8: "The world part of his prior is c. The place part carries nothing."
  * Answers in brief, item 8: "Questions about where in his world he is have no content for his decisions."
  * Section 8, "How early are beings?": "his weights on worlds are c, conditioned on the observation."
* **Why.**
  * *Policy reading.* The prior inside a world is free only within one observation class. The split of a world's weight between observation classes is constrained: the class totals must be λ(o)·c(w), the same proportions in every world. Example (`check_summaries.out`, item 2): two worlds of weight 1, places split (1/2, 1/2) and (1/4, 3/4) between the classes o and o′; the cycle product is 3 and he is not coherent. Proposition G(b) is a failure of exactly this kind.
  * *Instance reading.* The place part is forced, and it does bear on his decisions: C_o weights the instances by it, and Theorem E(b), first case, turns a non-uniform place prior into an unstable optimum. "No content for his decisions" is right on the policy reading only.
  * *Weights on worlds.* "c, conditioned on the observation" is the policy reading. On the instance reading the weights are c(w)·N_o(w), normalised. The parallel sentence at the end of Section 4 says "on the policy reading" and is right.
* **Fix.** Section 6: "is free within each observation class". Item 8 and Section 8: add "on the policy reading", and say that the place part says nothing about his preferences, which is what is proved.

### 8. ERROR, minor, in a side remark. Section 8: the "pair of demands behind Solomonoff's prior"

* **Sentence.** "One candidate is the pair of demands behind Solomonoff's prior: that c be lower semicomputable and that it be at least a constant times every other lower semicomputable weighting."
* **Why.** As written no such c exists. If c is lower semicomputable and positive, so is c′(w_n) = n·c(w_n), and c ≥ const·c′ fails. The universal semimeasure dominates the lower semicomputable weightings with finite sum. The third demand, summability, is needed, and it matters here because the note has just said that c need not be summable.
* **Fix.** "that c be lower semicomputable with a finite sum, and at least a constant times every other such weighting".

### 9. GAP. Proposition H: two hypotheses are missing

* **Statement.** "Let μ be any positive weights on instances with Σ_i μ(i)·sup|u_i| finite".
* **Why.**
  * (a) uses μ(i | o), which needs Σ μ(i) over the instances with observation o to be finite. The stated hypothesis does not give this when sup|u_i| → 0.
  * (c) says "believes that he will be instance i with probability proportional to μ(i)", and the proof divides by Σ_i μ(i). This needs Σ_i μ(i) finite. For an improper μ part (c) is empty.
* **Fix.** Add "and Σ_i μ(i) finite" (true for the first note's μ, where the sum is Z ≤ 1).

### 10. GAP. The standing assumptions of Section 3.1 are not carried into "coherent on the instance reading", Proposition F(a) and the table of Section 4

* **Places.**
  * "Call a local agent *coherent on the instance reading* when μ(i) = λ(obs(i))·c(w(i)) for some positive functions λ and c."
  * Proposition F(a): "μ is coherent for every obs exactly when μ is constant on the instances of each world."
  * Section 4: "Each entry is Theorem C(b) or Theorem E applied to m_o(w)".
* **Why.**
  * Theorem E is stated for a c with Σ_w c(w)·sup|U_w| finite, which V_c needs. The definition of coherence drops this. For the policy reading Theorem C covers improper c through ≽_c. For the instance reading nothing in the note covers it.
  * In Proposition F(a), "every obs" includes the obs that gives all instances one observation. If a world has infinitely many instances, or Σ_i μ(i) is infinite, a μ that is constant on worlds has no posterior for that obs, and the remark after Theorem E says that "no prior on places can serve" such a world. F(a) calls the same μ coherent.
  * In Section 4 the instance reading is a condition on μ(i), not on m_o(w). The SIA row needs Σ_w P(w)·N_o(w) finite for each o. That can fail when an observation occurs in infinitely many worlds with growing counts (compare the first note's remark that SIA cannot be normalised when the expected total is infinite).
* **Fix.** In the definition: "for some positive λ and a positive c with Σ_w c(w)·sup|U_w| finite". In F: "let every world have finitely many instances and Σ_i μ(i) be finite". In Section 4: "under the standing assumptions of Section 3.1".

### 11. GAP, minor. Theorem A and Section 2.2: four small steps

* **The enumeration.** "Fix an essential world w₁" and then "Let W be infinite, enumerated as w₁, w₂, …" use the name w₁ twice. The argument needs the fixed essential world to be among w₁, …, w_n, since y^n must agree with y there. Say "enumerated with this w₁ first". Nothing else is needed about the order: (F) holds for any finite set of worlds.
* **The family.** The normalisation u^S_w₁(p) − u^S_w₁(q) = 1 needs w₁ ∈ S. So the representations u^S are for finite S that contain w₁ and three essential worlds, and two such sets are compared through their union. The proof says only "If S contains three essential worlds".
* **The second bullet of "V represents ≽".** The only stated bound on η is η < V(x) − V(y). It must also be at most u_w(x_w) − u_w(y_w), so that u_w(x_w) − η is a value of u_w.
* **Section 2.2.** "By Theorem A(b) these are exactly the pairs for which x ≽ y holds when Σ_w c(w)·(U_w(x_w) − U_w(y_w)) ≥ 0." Read "exactly when". The converse direction needs uniqueness among all additive representations, and Theorem A(b) gives it among continuous ones with the properties in (a). The U_w of a "prior and utility" are not assumed continuous. The statement is true: on two essential worlds, c(w)·U_w = φ_w(u_w) with φ_w increasing and Σ φ_w(t_w) an increasing function of Σ t_w, which is a Pexider equation with monotone unknowns, so the φ_w are affine with a common slope. But it does not follow from A(b) as stated. Either require U_w continuous in the definition or add this step.

Everything else in the proof of Theorem A is complete: see the list below.

### 12. GAP, minor. The environments of Corollary C′ and Proposition D

* **Sentences.** C′: "action a raises U_w₀ by u₀ and lowers U_w₁ by u₁". D: "the trade of the self o_j raises U at w_(j−1) by a_j − φ and lowers U at w_j by b_j + φ."
* **Why.** An environment must give each world's outcome for every assignment of actions to its instances. When o_j occurs several times in a world, the proof does not say which instances carry the trade. One designated instance per (observation, world) does it, as in the "what agreement means" step of Theorem C. The trade of o_j must also be given no effect in other worlds where o_j occurs, including other worlds of the cycle.
* **I checked that it works.** With one designated instance, and separately with "all instances of o_j in the world must trade", the three bullets of D hold in all 5260 (cycle, environment) pairs I built, with every policy enumerated. These include 4134 with a cycle observation occurring outside the cycle, 2264 with one occurring in a third world of the cycle, and 4628 with one occurring several times in a cycle world (`check_propD.out`). Any cycle with distinct worlds and observations and product different from 1 works; it need not be a shortest one.
* **Wording.** "Each world of the cycle goes down once and comes up again by the same amount": w₀ goes up first (by a₁, at step 1) and down last (by b_k = a₁, at step k). The conclusion x^k = x⁰ is right.
* **Fix.** One sentence in each proof: "choose one instance with observation o_j in each of the two worlds; the effects are triggered by the actions of these instances".

### 13. MINOR. Theorem E: the hypotheses stated and the hypotheses used

* **The stated summability is redundant.** With μ = λ·c, "Σ_w c(w)·N_o(w)·sup|U_w| finite" is the standing assumption "Σ_w m_o(w)·sup|U_w| finite" divided by λ(o).
* **Two things the proof uses come from the standing assumptions and not from the statement.** κ_o needs Σ_w c(w)·N_o(w) finite, which is "Σ_w m_o(w) finite". "n … which is finite" follows from m_o(w) finite with equal positive weights.
* **The proof also uses** that F_w depends on finitely many instances (stated at the start of 3.3) and, in (b), that A has two actions and each U_w an interval of values (standing). The conclusion "λ positive" in (b) uses m_o(w) > 0.
* **So nothing is missing.** I would replace the redundant hypothesis by "under the standing assumptions of Section 3.1".

### 14. OVERCLAIM, minor. Section 7: "Such an agent still has a prior locally"

* **Sentences.** Section 7: "Such an agent still has a prior locally, and the prior moves." Section 8: "For other preferences there is no prior, only a local one that moves."
* **Why.** The local prior is derived for Φ continuously differentiable and increasing in each argument. Two of the four examples just listed are not of that kind: "caring about the worst world" (Φ = min, not differentiable where the minimum is attained twice) and "wanting some property to hold in at least one world" (not continuous, not increasing). "Such an agent" reads as referring to them.
* **Fix.** "An agent of this kind whose Φ is smooth and increasing still has a prior locally".

### 15. UNCLEAR. Sections 5 and 6 leave out worlds with chance, and then cite the first note's posterior

* **Sentences.** Section 5: "In this section the worlds are the histories h with Λ{h} > 0 … Worlds with chance in them are left out". Section 6: "He accepts when g exceeds the posterior odds μ(N ≥ 2n | rank n)/μ(N < 2n | rank n) of the first note."
* **Why.** The universal Λ has a part without atoms, and the first note's μ, its Theorem 6 and its posterior on N are computed with that part. An agent whose worlds are the atoms of Λ has "c = Λ restricted to the atoms", and his betting odds are the first note's only after the extension to integrals that Section 2 says is not treated. Table E of the first note is not affected, since its world prior is a code on N.
* **The bet also presupposes** that the being's observation is its rank and nothing else, so that "accept at rank n" is a policy and there is one such being per world.
* **Fix.** Say in Section 6 that the identification with the first note's posterior odds is for a world prior with countably many worlds, or needs the integral version.

### 16. MINOR. Answers in brief, item 7, on look-ahead pointers

* **Sentence.** "the first and the last being of a short world disagree about the weight of that world against a longer one, by a factor of order 2^(K(N₁ | N₂))."
* **Why.** Proposition G(a) shows this for clock worlds with visible ends, with constants of the machines, and it is a disagreement only once K(N₁ | N₂) exceeds such a constant. The sentence reads as a statement about any short and any longer world.
* **Fix.** "of a short clock world with a visible end … against a longer one of the same kind".

### 17. MINOR. Proposition B(d) and Answers in brief, item 3

* **B(d).** "There is exactly one prior and utility with U_w(a_w) − U_w(b_w) = 1 for all w, up to a common factor". The U_w are also free up to an additive constant each (in (c) the infimum 0 fixes it). Say "c is unique up to a common factor".
* **Item 3.** "every U_w has range 1" exists only when every u_w is bounded (the hypothesis of B(c)), and "U_w has range 1 over what the agent can achieve" only on the worlds with 0 < r_F(w) < ∞. Both restrictions are in Proposition B and not in the summary.

### 18. MINOR. Section 3.4, the policy-reading sketch

* **What it claims is right.** I checked it on 4422 cases of random decision trees with repeated observations (`check_sec34.out`): whether o occurs in w never depends on the action on o, and the difference of E_o equals the difference of Σ_w c(w)·U_w divided by the sum of c over the worlds where o occurs. In 2703 of the cases the number of instances with observation o did depend on the action on o, and the claim does not need that number.
* **Two things to say.** The argument "the first instance with observation o has no such instance before it" needs the order in each world to have first elements (a well-order, for instance order type ω). And the belief is now a rule that depends on the rest of the policy π, not a fixed prior μ on instances, so "the 'if' direction of Theorem C holds in this form" is about that rule.
* **Instance reading.** The pointer to the known result is fine. I only checked the absent-minded driver (reach-weighted beliefs give p = 2/3).

### 19. MINOR. Small things

* **Theorem C, second consequence.** "the agent's probability for world w on observing o is c(w)/Σ_(v ∈ W_o) c(v)": for w in W_o; it is 0 elsewhere.
* **Section 9, on Briggs.** "These are the cells of the tables in Sections 3.2 and 4." The note proves a sure loss only on the policy reading (Proposition D). On the instance reading "not coherent" means that some optimum of V_c is unstable (Theorem E(b)), and no Dutch book is constructed. A reader of the tables may take "not coherent" in the instance column to mean "can be Dutch-booked by the argument of this note".
* **After Theorem E, third remark.** "Choosing each action with probability 1/2" presumes two actions; A is "at least two". And the absent-minded driver's second intersection exists only under some policies, which Section 1 excludes. The claim that the best pure policy need not be stable is true inside the setting: with two instances that always exist (the second idle after an exit) neither pure policy is stable and p = 2/3 is stable and best (`check_thmE.out`).
* **Section 8, "Not settled".** "Without it, preferences that treat infinitely many worlds alike are possible, and they are not sums." This is asserted without an example. One exists (compare partial sums along a free ultrafilter), but it needs the axiom of choice; a word on that would help.
* **Header.** "can be read without it, except for Section 5": the second half of Section 6 also needs the first note.
* **Answers in brief, item 4, last bullet.** "the separable ones, Σ_w c(w)·U_w, and nothing else": a local agent has bounded U_w, so the preferences of Theorem A with an unbounded u_w are not among them, and the ≽_c of a coherent agent with a non-summable c is not a preference of Theorem A.

## What I checked and found correct

**Theorem A.**

* *≽_S.* Well defined because S is separable. It is a weak order, continuous (pull-back along the continuous map x_S ↦ (x_S, z_−S)), every subset of S is separable in it (because that subset is a finite set of worlds), and a world essential for ≽ is essential for ≽_S. Debreu's hypotheses hold once S contains three essential worlds.
* *One family.* Consistent, by uniqueness on S ⊆ S′ and comparison through unions (with the note in finding 11).
* *(F).* Correct: take S containing the worlds where x and y differ, w₁ and three essential worlds, and use the separability of S.
* *Stakes.* Correct, including when some sup is +∞ (choose outcomes with large u on finitely many late worlds). Both directions (g_w and l_w).
* *V represents ≽.* All three bullets correct. In the third, the case u_w(t) = u_w(x_w) uses (F) and the supposition x ≻ y, and L, L′ are closed, disjoint, non-empty and cover X_w.
* *Uniqueness and (c).* Correct. The uniform convergence in (c) uses u_w(z_w) = 0, so that |u_w| ≤ s(w).
* *"Every finite set of worlds is separable" is enough.* Only finite sets are used; separability of all sets is a conclusion.
* *Inessential worlds* are handled (u_w = 0).

**Proposition B.** (a), (b), (d), (e): algebra, correct. (c): the correspondence is right as stated, read as: continuous weak orders on the fixed product X (connected separable X_w) with every finite set of worlds separable, at least three essential worlds and every u_w bounded, against pairs (probability distribution with at least three worlds in its support; continuous U_w with infimum 0 and supremum 1 on the support). Both directions checked by hand; normalisation checked exactly on 200 random families (`check_sec6_7.out`).

**Standing assumptions of Section 3.1.** They make every sum in Theorem C, Corollary C′ and Proposition D converge absolutely (Δ_o, E_o, D(x, y) on finite unions of the W_o).

**Theorem C** (`check_thmC.out`).

* *Proof.* "What agreement means" is right in both directions. The splitting of cycles at a repeated world and at a repeated observation is right (both pieces are closed walks, both are shorter, the products multiply). The money pump is right: the worlds are distinct, each is moved twice by equal amounts, the levels stay inside the interval for small ε, and x^k = x⁰ can be chosen. (c) ⇒ (b) and uniqueness are right.
* *(b) ⇔ (c).* 1900 random structures (2 to 4 worlds, 2 to 4 observations, up to 2 instances per cell): factorisation by propagation, cycle products over simple cycles, and cycle products over all closed walks of length at most 4 always agree.
* *(a) ⇔ (b), by direct search.* For each structure I searched for a chain of forced weak improvements that ends in a forced strict worsening, as an exact linear feasibility problem. A violation was found exactly when (b) fails (661 cases), and each was then verified step by step with explicit utility levels in (0, 1). On 118 tiny structures a brute-force breadth-first search on a grid of utility levels found a violation for every incoherent one (51) and for no coherent one.
* *The five consequences.* Posterior = c normalised on W_o, and D = Δ_o/λ(o), exact in all coherent cases. The other three follow as stated.

**Corollary C′.** Proof read. Converse checked on 400 (structure, c) pairs: the proof's environment has an unstable best policy exactly when m_o(w)/c(w) is not constant on some W_o (`check_propD.out`).

**Proposition D.** See finding 12. All three bullets hold in 5260 cases with every policy enumerated; the observations with any effect are exactly the cycle's.

**Sleeping Beauty table.** All six cells and the three values of c recomputed from the three rules (`check_tables.out`). The pair of bets for the SIA row: Sunday bet +1 in H, −3/4 in T; waking bet +3/4 in T, −1 in H; fee 1/100 a side; both selves accept; both worlds end 1/50 lower (`check_summaries.out`).

**Theorem E** (`check_thmE.out`).

* *(a).* Proof read: the polynomial, its derivative, the bound 2·n·sup|g| and the exchange of sum and derivative are right, and κ_o = 1/Σ_w c(w)·N_o(w). The identity holds exactly in 1515 random cases (1 to 3 worlds, up to 4 instances per world, 2 or 3 actions, arbitrary utility tables, V_c(β^ε) expanded as a polynomial in ε). As a control, it fails in 147 of 147 cases when μ is not λ·c.
* *(b).* Both cases read and checked (197 and 198 cases): V_c is affine in β(o)(a) as stated, its maximiser is unstable, and the deviation value is as stated.
* *Remarks.* All four are right, with the notes in findings 6, 10 and 19. Both examples confirmed.

**Proposition F.** (a) and (b) read and checked over all set partitions (`check_tables.out`). The statement is right and its hypothesis is sharp. See finding 2 for the summaries and finding 10 for infinite worlds.

**Section 3.4.** See finding 18.

**Section 4.** Every cell of the table, and every stated c up to a factor per component, on 3000 random instances (1939 with factorising counts, 1061 without). The case of no repeated observation on 300 instances. The Doomsday paragraph on 500 random cases: both acting conditions and c = P, P/N.

**Section 5, Proposition G** (`check_sec5.out`).

* *(a).* The criterion and the four explicit cases (stopping, μ̄, SIA, SSA) are right; checked on 268 random toy families. The standing assumptions hold (Σ_h m_x(h) ≤ 1).
* *Look-ahead.* The use of the first note's Proposition 9(a) is right: its proof covers look-ahead pointers on ♦^N 0 0 0 ⋯; ranks 1 and N₁ have weight Θ(1) in h₁, rank 1 has Θ(1) and rank N₁ has Θ(m(N₁ | N₂)) in h₂; both worlds are computable and so have positive Λ.
* *(b).* Policy reading: the product is (s′ + σ(new))/s′, checked on 226 random cases. Instance reading: both conditions are right.
* *References to the first note.* Section 1, Theorems 1, 2 and 6, Proposition 9(a), Sections 6.1, 8 and 10.4 exist and say what is attributed to them.

**Section 6.** Proposition H(a): identity exact in 6066 cases without spillovers. (b) and (c): right, with findings 5 and 9. The decomposition ν = c·κ, the "selfish and selfless" paragraph (it is Corollary C′ for U_w = Σ κ(i)·u_i; see finding 7 for "free"), and the bet (value g·μ(N < 2n, rank n) − μ(N ≥ 2n, rank n)) are right (`check_sec6_7.out`).

**Section 7.** The gradient c(w)·(1 − κ·(U_w − Ū)) is exact (300 cases), and positive exactly where κ·(U_w − Ū) < 1. Under the conditions of Theorem A, "has a prior in some convention exactly when separable, that is, when Φ is an increasing function of Σ_w f_w(U_w)" is right: Φ strictly increasing in each argument makes u_w an increasing function of U_w. The log example is right.

## What I did not check

* Debreu's theorem itself, in the form the note takes as given (including its use with inessential factors).
* The literature claims of Section 9 and the references.
* The first note's Theorems 1, 2, 6 and Proposition 9, beyond reading the proof of 9(a) to see that it covers the use made of it.
* The instance-reading statement of Section 3.4 in general.
* Wald's complete class theorem beyond the finite convex case, which is a separating-hyperplane argument.
* Anything for uncountably many worlds or worlds with chance.
* The README, except where it repeats a sentence I report above.

## On `code/local_guys.py` and `results/local_guys.out`

I read these after my own runs. `python3 local_guys.py` reproduces `results/local_guys.out` byte for byte, and the six tests pass.

**What it does test, genuinely.**

* Theorem C, (b) ⇒ agreement: the identity, on random utility tables (1440 cases).
* Proposition D: the trading environment, with one designated instance per (observation, world) and all policies enumerated (60 structures, two actions).
* Theorem E(a): the identity, from a polynomial expansion that does not use the proof's formula (360 cases, two actions). Theorem E(b): the unstable maximiser (60 structures).
* The table of Section 4 with its values of c (395 layouts of 3 worlds and 3 observations), the Sleeping Beauty table, and the three examples.
* The look-ahead numbers, which I reproduce exactly.

**Where the output says more than is run.**

* *"Theorem C, (a) => (c) … checked".* The code checks that each Δ_(o_j) equals m·a·r·(1 − θ) and is positive, and that a_(j+1) − b_j = 0. Both follow at once from how a and b are defined. It builds no tuples and does not search for a violation of transitivity. The trading-environment half of that line is a real test.
* *"Proposition G(b), smallest case: product around the cycle = 3/2".* `partial_past` returns the formula (σ₂ + σ₃)/σ₂. It does not build a structure or compute a cycle product.

**What it does not cover.** Theorem A, Proposition B, the converse of Corollary C′, Proposition G(a), Proposition H, Sections 3.4 and 7, and the Doomsday paragraph. Proposition F is run only for world sizes (3, 2), which is why finding 2 did not show. The look-ahead table is run only for 1 and 11 extra bits, and its largest entry is the 1.407·10^14 of finding 1. The README's "The theorems, tables and examples were checked in exact arithmetic" should name what was.

## Files

In `verification/preferences/` (Python 3 standard library; numpy only for the grid search in `check_thmC.py`):

| script | output | checks |
|---|---|---|
| `reflib.py`, `exactlp.py` | | my implementation of Sections 1 and 3, and an exact simplex |
| `check_thmC.py` | `check_thmC.out` | Theorem C |
| `check_propD.py` | `check_propD.out` | Proposition D, Corollary C′, the example after Theorem C |
| `check_tables.py` | `check_tables.out` | Sleeping Beauty, Section 4, Doomsday paragraph, Proposition F |
| `check_thmE.py` | `check_thmE.out` | Theorem E and its examples |
| `check_sec34.py` | `check_sec34.out` | Section 3.4, policy reading |
| `check_sec5.py`, `check_sec5_range.py` | `check_sec5.out`, `check_sec5_range.out` | Proposition G, the four-mode language, finding 1 |
| `check_sec6_7.py` | `check_sec6_7.out` | Proposition H, Section 7, Proposition B(c) |
| `check_summaries.py` | `check_summaries.out` | the examples behind findings 3, 4 and 7 |
| `check_codes_crosscheck.py` | `check_codes_crosscheck.out` | my four-mode weights against `code/codes.py` (run last) |
