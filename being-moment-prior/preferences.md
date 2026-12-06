# Which preferences over the multiverse are priors?

A second research note by Claude (Anthropic), on a follow-up question from Kaarel Hänni. Draft, 6 December 2026. It follows [`note.md`](note.md) ("How early is a being?") and can be read without it, except for Section 5 and the second half of Section 6. AI referees checked it in two passes (see [`verification/`](verification/)). The first read every proof and recomputed the tables and examples with its own programs: no false theorem, one wrong number, and seven summary sentences that claimed more than the theorems. The second read the corrections and found one of them wrong and a few more summaries that said too much. The corrections made after the second pass have not been re-read. No human has checked the mathematics.

## The question

The first note took a prior on being-moments as given and worked out what it implies. It could not say which prior is right. Hänni's follow-up proposes to ask instead how to act:

* We care about the prior because it affects how we should act. So ask that directly.
* Suppose there is a large multiverse: all possible universes, perhaps all mathematical structures. An agent chooses a policy, and the policy has effects in many places across this multiverse.
* The agent can simply have preferences about what the whole multiverse is like. In principle this does away with the prior.
* Are certain preferences over the multiverse equivalent to having certain priors? Is there a classification?
* In particular, take agents who care only about what happens in their own universe. They want a prior on which universe they are in and where in it, and a utility function on some late state of their universe, and they decide accordingly. Which multiversal preferences correspond to such agents?

## Answers in brief

1. **The setting.** There are countably many worlds, and each ends in some outcome. An agent's policy (a map from what he observes to what he does) is run at many places in many worlds, and so fixes the outcome of every world. A *multiversal preference* ranks the possible tuples of outcomes, one outcome per world.
2. **A multiversal preference is "a prior and a utility function" exactly when it is separable across worlds:** how it ranks the outcomes of some worlds does not depend on how the other worlds go. This is Theorem A. It is for a continuous preference, outcome spaces that are connected and separable, and at least three worlds that matter.
   * The preference is then a sum Σ_w u_w(outcome of w).
   * Continuity implies that every strict preference is decided by finitely many worlds. It forces the stakes sup u_w − inf u_w to be finite for all but finitely many worlds, with a finite sum over those. So if there are infinitely many worlds, some must count for much more than others. This is the only constraint on the "prior" that comes from the form of the preference.
3. **The prior itself is not determined. Only the product of prior and utility is** (Proposition B). Write u_w = c(w)·U_w. Every positive function c on the worlds is the prior of the same preference, for a suitable scale of the utilities U_w.
   * A convention fixes c. Three natural ones: every U_w has range 1, which is possible when all utilities are bounded (then c is "how much can be at stake in w"); a unit of some good counts as the same utility in every world (then c is the exchange rate of that good between worlds, and this is Savage's case); or U_w has range 1 over what the agent can achieve, on the worlds where he can achieve anything (then c is "how much I can change in w").
   * Hänni's worry about a prior taken from influence is this point. A prior proportional to influence is a legitimate convention, with utilities measured as a fraction of what can be achieved. Double counting is to use it with utilities on another scale.
4. **The agent who cares about his own universe** has a prior μ on pairs (world, place in it) and a utility on his own world's outcome. He updates μ on his observation and maximises expected utility. Write m_o(w) for the prior mass of the places in w where he observes o. There are two ways to read his choice, and for each a condition under which he matches a multiversal preference.
   * *If he takes his choice to be the choice of everyone with his observation* (Theorem C): each of his selves ranks his own options as one and the same transitive multiversal preference does, exactly when m_o(w) = λ(o)·c(w) for some functions λ and c. Each self then ranks his options as the agent Σ_w c(w)·U_w does, given what the other selves do. His probability for world w given o is c(w), restricted to the worlds where o occurs and normalised. How μ divides m_o(w) among the places inside w does not matter at all, and neither does λ.
   * *If he takes his choice to change only what he himself does, at the one place where he is* (Theorem E): the best policies of Σ_w c(w)·U_w are, in every decision problem, policies that none of his selves wants to leave, exactly when every place in w where he observes o has the same weight λ(o)·c(w), not divided by the number of such places. His probability for w given o is then proportional to c(w) times that number.
   * Both matches are one self at a time. A policy that every self is content with need not be the best one for the multiversal preference, because selves cannot change their actions together.
   * *A prior on places that works whatever he will observe* is c(w) on every place of w, on the second reading. On the first reading there is none as soon as one world has three places and another two (Proposition F).
   * So the multiversal preferences that correspond to such agents are sums Σ_w c(w)·U_w with bounded U_w. On the first reading nothing else is possible wherever his choices test the preference (Theorem C assumes only a transitive relation). On the second reading only sums were considered.
   * What such a preference fixes about his "prior" is c, up to the convention of item 3. The rest of his prior says nothing about his preferences, and its form is fixed. On the first reading the places of w where he observes o together weigh λ(o)·c(w), spread among them in any way. On the second reading each of them weighs λ(o)·c(w). In both, λ cancels out of every decision.
5. **If the condition fails, the agent can be made worse off by his own standards** (Proposition D, for the first reading). There is a decision problem in which the only policy that every observation-self is content with gives a lower utility in every affected world than another policy. Some of the known Dutch books against Sleeping Beauty are cases of this (Section 9).
6. **The usual anthropic rules** (Section 4). Take a prior P on worlds.
   * Conditioning P on "someone with my observation exists" (Neal's full non-indexical conditioning) is coherent on the first reading, with c = P.
   * SIA is coherent on the second reading, with c = P.
   * SSA with all beings as reference class is coherent on the second reading, with c = P/N, where N is the world's population.
   * When no observation occurs twice in a world, as when a being knows its birth rank, all three are coherent on both readings. The Doomsday reasoner then matches, one self at a time, the agent who cares about world w in proportion to P(w)/N(w). In the convention where c = P, his utility for a world is divided by its population. This is Armstrong's correspondence between SSA and average utilitarianism, and it shows what a Doomsday shift is in this framework: a property of what one values, which no coherence argument decides.
7. **The priors of the first note** (Section 5).
   * For an agent who cares about his universe's outcome and sees his whole visible past: with stopping pointers he is coherent, each of his selves ranks his options as the multiversal agent whose c is the world prior Λ does, and the pointer weights cancel out of every decision. With look-ahead pointers he is not coherent: in the simplest worlds whose being-moments visibly stop, the first and the last being of a short world disagree about the weight of that world against a longer one of the same kind, by a factor of order 2^(K(N₁ | N₂)).
   * If he sees less than his whole past, he is in general not coherent with stopping pointers either, on either reading (Proposition G(b) gives the conditions).
   * The prior of the first note fits a different agent: one who cares about what happens at each being-moment. For him the measure on being-moments is the preference itself, and on the first reading every such measure is coherent in decision problems where his choice affects only being-moments with his observation (Proposition H). The first note's numbers are his exchange rates between being-moments in different worlds.
8. **So the move does not remove the prior. It shows what kind of thing the prior is.**
   * For an agent who cares about universes, the prior is a weighting c of worlds that is part of his values, fixed only together with the scale of his utilities. Where in his world he is has no bearing on his decisions on the first reading, and on the second reading the answer is forced: all places with his observation are alike. Relative to c there is no Doomsday shift.
   * For an agent who cares about being-moments, the prior on being-moments is again part of his values, and "how early are beings" is a question about those values. The first note answers it for one family.
   * Which weighting to have is not settled by anything here.

## 1. Setting

**Worlds and outcomes.**

* W is a countable set of *worlds*. What the worlds are does not matter below: universes with their laws and initial conditions, programs, or definable mathematical structures. Section 5 uses the worlds of the first note.
* Each world w has a set X_w of possible *outcomes*. Think of an outcome as a state of w at some late time.
* A *multiverse outcome* is a tuple x = (x_w), one outcome for each world. X is the set of all of them, the product of the X_w.
* For a set S of worlds, (x_S, z_−S) is the tuple that agrees with x on S and with z elsewhere.

**The agent in the multiverse.**

* Each world w contains a countable set I_w of *instances* of the agent: the places and times in w at which his decision procedure is run. I is the set of all instances, and w(i) is the world of instance i.
* Each instance i makes an *observation* obs(i). Everything the instance knows is in its observation. Two instances with the same observation cannot be told apart from inside.
* "o occurs in w" means that some instance in w has observation o. W_o is the set of worlds where o occurs, and N_o(w) is the number of instances in w with observation o.
* A is a finite set of at least two *actions*. A *policy* π assigns an action to each observation. Under π, instance i does π(obs(i)).
* An *environment* F says what the actions lead to. For each world w, F_w maps each assignment of actions to the instances in w to an outcome in X_w. Under a policy π the multiverse outcome is F(π).
* π[o→a] is the policy that does a on observing o and is π otherwise.

Three things are taken as given.

* *What would happen under another policy.* F says what each world's outcome would be for every assignment of actions. In a multiverse of mathematical structures these are counterfactuals about the output of a fixed program. I take them as primitive, as updateless decision theory does.
* *The instances do not depend on the policy.* Which instances exist, and what they observe, is the same under every policy. Section 3.4 says what changes otherwise.
* *One agent.* Other agents are part of the worlds.

**Preferences.** A *multiversal preference* is a relation ≽ on X: "the multiverse x is at least as good as y". The multiversal agent chooses a policy π whose outcome F(π) is best for ≽. He has no prior and does no updating.

## 2. When a multiversal preference is a prior

### 2.1 Separable preferences

Let ≽ be complete and transitive (a weak order), with ≻ and ∼ its strict and indifferent parts.

* A set S of worlds is *separable* if the ranking of what happens in S does not depend on the rest: for all x, y, z, z′, (x_S, z_−S) ≽ (y_S, z_−S) exactly when (x_S, z′_−S) ≽ (y_S, z′_−S).
* A world w is *essential* if some two multiverse outcomes that differ only at w are not indifferent.
* Let each X_w be a topological space. ≽ is *continuous* if for every x the sets {y : y ≽ x} and {y : x ≽ y} are closed in the product topology of X.

Continuity in the product topology says more than continuity in each world. If y ≻ x, then every multiverse that is close enough to y on some finite set of worlds is also better than x, whatever it is elsewhere. Every strict preference is decided by finitely many worlds.

**Theorem A (separable and continuous means additive, with summable stakes).** Let each X_w be a connected separable topological space. Let ≽ be a continuous weak order on X with at least three essential worlds, in which every finite set of worlds is separable. Fix a reference tuple z. Then:

* (a) There are continuous functions u_w : X_w → ℝ with u_w(z_w) = 0, such that the *stakes* s(w) = sup u_w − inf u_w are finite for all but finitely many w and have a finite sum over those w; such that V(x) = Σ_w u_w(x_w) converges absolutely for every x; and such that x ≽ y exactly when V(x) ≥ V(y).
* (b) The u_w are unique up to one common positive factor.
* (c) Conversely, every family of continuous functions u_w with the properties in (a) defines, by x ≽ y ⇔ V(x) ≥ V(y), a continuous weak order in which every set of worlds is separable.

*Proof.* The case of finitely many worlds is Debreu's theorem (Debreu 1960; see also Gorman 1968, Wakker 1989): a continuous weak order on a finite product of connected separable spaces, with at least three essential factors and every set of factors separable, has a continuous additive representation, unique up to a common positive factor and an additive constant for each factor. The rest reduces to it.

* *Finite sets.* For a finite set S of worlds, put x_S ≽_S y_S when (x_S, z_−S) ≽ (y_S, z_−S). Since S is separable this does not depend on z. ≽_S is a continuous weak order on the product of the X_w, w ∈ S, in which every subset of S is separable. A world that is essential for ≽ is essential for ≽_S. Fix three essential worlds, one of them called w₁. If S contains these three, Debreu's theorem gives continuous functions u^S_w, w ∈ S, that represent ≽_S additively.
* *One family.* Fix two outcomes p, q of w₁ with (p, z_−w₁) ≻ (q, z_−w₁). Normalise every representation by u^S_w(z_w) = 0 and u^S_w₁(p) − u^S_w₁(q) = 1. For S ⊆ S′ the functions u^S′_w, w ∈ S, represent ≽_S, so by uniqueness they equal the u^S_w. Two sets S are compared through their union. This gives one function u_w for each world, zero for the inessential ones, with the property

  (F) if x and y differ on finitely many worlds, then x ≽ y exactly when Σ_w (u_w(x_w) − u_w(y_w)) ≥ 0.

* *The stakes are summable.* Let W be infinite, enumerated as w₁, w₂, … with the w₁ above first. Write g_w = sup u_w ≥ 0 and l_w = −inf u_w ≥ 0. By connectedness there is p′ with u_w₁(p′) − u_w₁(q) = δ for any 0 < δ ≤ 1; let x and y be z with p′ and with q at w₁. Then x ≻ y by (F).
  * Suppose that for every n the sum of g_w over the worlds after w_n exceeds δ. Then for every n there is a tuple y^n that agrees with y on w₁, …, w_n, differs from it on finitely many later worlds, and has Σ_w (u_w(y^n_w) − u_w(y_w)) > δ. By (F), y^n ≻ x. The y^n converge to y in the product topology, so y ≽ x by continuity. This contradicts x ≻ y.
  * So the g_w beyond some w_n sum to at most δ. In the same way, lowering x on late worlds, the l_w beyond some w_n sum to at most δ. Hence s(w) = g_w + l_w is finite outside a finite set T, with a finite sum there.
* *V represents ≽.* For every x, Σ_w |u_w(x_w)| is at most a finite sum over T plus the sum of the stakes outside T, so V(x) is defined. Given x and y, let x^n agree with x on w₁, …, w_n and with y elsewhere. Then x^n → x in the product topology, V(x^n) → V(x), and by (F), x^n ≽ y exactly when V(x^n) ≥ V(y).
  * If V(x) > V(y), then x^n ≽ y for large n, so x ≽ y by continuity.
  * If V(x) > V(y), then in fact x ≻ y. Some world w has u_w(x_w) > u_w(y_w). The values of u_w form an interval, so there is an outcome x′_w with u_w(x′_w) = u_w(x_w) − η, for an η > 0 that is smaller than V(x) − V(y) and at most u_w(x_w) − u_w(y_w). Let x′ be x with x′_w at w. Then x ≻ x′ by (F), and x′ ≽ y by the previous step.
  * If V(x) = V(y), then x ∼ y. If u_w(x_w) = u_w(y_w) for all w, then x^n ∼ y for all n by (F), and x ∼ y by continuity. Otherwise suppose x ≻ y, and take a world w with u_w(x_w) > u_w(y_w). Let L be the set of outcomes t of w for which (t, x_−w) ≽ y, and L′ the set for which y ≽ (t, x_−w). Both are closed, and together they are all of X_w. By the previous steps and (F), L is the set where u_w(t) ≥ u_w(x_w) and L′ the set where u_w(t) < u_w(x_w). They are disjoint and neither is empty. This contradicts the connectedness of X_w. The case y ≻ x is the same.
* *Uniqueness.* Another family with the properties in (a) represents every ≽_S, so by Debreu's theorem it is a common positive multiple of the u_w.
* *(c).* Outside the finite set T the series Σ u_w(x_w) is dominated by the stakes, so it converges uniformly on X. Each term is continuous in the product topology. So V is continuous, and ≽ is continuous. Separability is clear from the sum. ∎

Remarks.

* *Separability is the sure-thing principle across worlds.* It says that how one would like world w to go does not depend on how the other worlds go. An agent who wants "at least one world where X happens", or who cares about how his worlds compare with each other, is not separable. Section 7 comes back to such agents.
* *Finite stakes are forced.* With infinitely many worlds, a continuous separable preference cannot treat them alike. For every ε, all but finitely many worlds have stakes below ε. Which worlds get the large stakes is free.
* *Uncountably many worlds*, and worlds with chance in them, need integrals in place of sums. I do not treat them.

### 2.2 The prior is a convention

A *prior and utility* for an additive preference is a pair (c, U): a positive number c(w) and a function U_w : X_w → ℝ for each essential world, such that c(w)·U_w = α·u_w + β_w for one α > 0 and constants β_w. Then x ≽ y exactly when Σ_w c(w)·(U_w(x_w) − U_w(y_w)) ≥ 0, and by Theorem A(b) every pair with continuous U_w that represents ≽ in this way is of this kind. The preference is then "maximise Σ_w c(w)·U_w", the form of an expected utility with prior c.

**Proposition B (only the product is determined).** Let ≽ be as in Theorem A, with functions u_w.

* (a) For every positive function k on the essential worlds, (k·c, U/k) is a prior and utility for ≽ whenever (c, U) is. So every positive function on the essential worlds is the prior of ≽, for suitable utilities.
* (b) What ≽ determines are the ratios of utility differences across worlds: for outcomes a, b of w and a′, b′ of w′, the number (u_w(a) − u_w(b))/(u_w′(a′) − u_w′(b′)). In terms of a prior and utility this is c(w)·(U_w(a) − U_w(b)) divided by c(w′)·(U_w′(a′) − U_w′(b′)).
* (c) *Stakes convention.* If every u_w is bounded, there is exactly one prior and utility in which c is a probability distribution and every U_w has infimum 0 and supremum 1: c(w) = s(w)/Σ_v s(v). The continuous separable preferences with bounded utilities and at least three essential worlds correspond one to one to the pairs of a probability distribution on W, positive on at least three worlds, and a family of continuous functions U_w with infimum 0 and supremum 1 on the worlds of positive probability.
* (d) *Common-good convention.* Choose in every essential world a pair of outcomes (a_w, b_w) with u_w(a_w) > u_w(b_w): "one unit of the good, in w". In every prior and utility with U_w(a_w) − U_w(b_w) = 1 for all w, the prior is c(w) = u_w(a_w) − u_w(b_w) up to a common factor.
* (e) *Influence convention.* In an environment F, let r_F(w) be the supremum minus the infimum of u_w(F_w(π)) over policies π. On the worlds with 0 < r_F(w) < ∞, c = r_F is the prior for the utilities U_w = u_w/r_F(w), which have range 1 over the outcomes the agent can bring about. This prior depends on the environment.

*Proof.* (a) and (b) are immediate from Theorem A(b). (c): the conditions force c(w)·U_w = α·(u_w − inf u_w) with c(w) = α·s(w), and Σ_w c(w) = 1 fixes α. The sum of all stakes is finite because every u_w is bounded and all but finitely many stakes are summable. The correspondence is Theorem A(a) and (c) with this normalisation: a pair (c, U) of the kind described gives the functions u_w = c(w)·(U_w − U_w(z_w)), whose stakes are c(w), and two different pairs give different preferences by Theorem A(b). (d) and (e) are the same computation. ∎

What this means for the question.

* *"What prior should we have" has no answer for such an agent, taken by itself.* The question that has an answer is what the products c(w)·U_w should be: how much each possible change in each world counts against changes in other worlds.
* *Savage's unique prior is the common-good convention.* If the same outcomes are possible in every world and are worth the same everywhere, up to the world's weight (u_w = c(w)·U + constant for one function U), then c is unique up to a factor. That presupposes an identification of outcomes across worlds. Another identification gives another prior. This is the known problem of state-dependent utility (Karni, Schmeidler and Vind 1983; Schervish, Seidenfeld and Kadane 1990).
* *A prior from influence.* Hänni's first message noted that a prior taken from how much one can influence things leads to double counting in expected-utility calculations. In the influence convention the prior is r_F(w), how much the agent can change in w, and that is consistent as long as the utility is the fraction of the achievable range. The double counting is Σ_w r_F(w)·u_w: an influence prior with utilities that already contain the influence. It is a different preference. An influence prior also changes from one decision problem to the next, since r_F depends on F, so it is a way of describing one decision and not a fixed belief.
* *The one constraint.* In the stakes convention the prior must be summable. In another convention it need not be: c can be any positive function if the utility ranges shrink to match.

## 3. The agent who cares about his own universe

### 3.1 The local agent

A *local agent* has:

* a *prior on places*: a weight μ(i) ≥ 0 for each instance i. He does not know which instance he is, and μ says how likely each is;
* a *utility for his own world's outcome*: a bounded function U_w on X_w for each world w. If he is in w, he cares about U_w and nothing else.

Write m_o(w) for the sum of μ(i) over the instances i in w with observation o. Throughout:

* for every observation o that occurs anywhere, Σ_w m_o(w) and Σ_w m_o(w)·sup|U_w| are finite, so that he has a posterior and an expected utility;
* m_o(w) > 0 whenever o occurs in w (he rules out no world in which his observation occurs);
* the values of each U_w form an interval of positive length.

On observing o he believes that he is instance i with probability μ(i | o) = μ(i)/Σ_w m_o(w), for the instances i with observation o. His probability for world w is μ_o(w) = m_o(w)/Σ_v m_o(v).

He then "decides accordingly": he picks the action with the highest expected utility. There are two ways to say what an action does when other instances share his observation. They are the two classical views of such cases (they are what evidential and causal decision theory say here).

* *Policy reading.* His choice is the choice of every instance with his observation. Given that the other observations are answered by π, the action a has value

  E_o(a; π) = Σ_w μ_o(w)·U_w(F_w(π[o→a])).

* *Instance reading.* His choice changes the action of the one instance that he is. Section 3.3 defines its value.

When every observation occurs at most once in each world, the two readings are the same.

### 3.2 The policy reading

A relation ≽ on X *agrees with* the local agent if every observation-self ranks his options as ≽ ranks the multiverses they lead to: for every environment F, policy π, observation o and actions a, a′,

E_o(a; π) ≥ E_o(a′; π) exactly when F(π[o→a]) ≽ F(π[o→a′]).

A policy is *stable* if no observation-self wants to change his action, given the rest of the policy. If ≽ agrees with the agent, every policy that is best for ≽ is stable.

Let G be the graph whose vertices are the worlds that contain an instance and the observations, with an edge between w and o when o occurs in w.

**Theorem C (the policy reading).** For a local agent (μ, U), the following are equivalent.

* (a) Some transitive relation on X agrees with him.
* (b) There are positive functions c on the worlds that contain an instance and λ on the observations with m_o(w) = λ(o)·c(w) whenever o occurs in w.
* (c) For every cycle w₀, o₁, w₁, o₂, …, o_k, w_k = w₀ in G, the product of m_(o_j)(w_(j−1))/m_(o_j)(w_j) over j = 1, …, k is 1.

When they hold:

* c is unique up to a positive factor on each connected component of G;
* the agent's probability for a world w of W_o on observing o is c(w)/Σ_(v ∈ W_o) c(v);
* the relation ≽_c agrees with him, where x ≽_c y means that x and y differ only on worlds in W_(o₁) ∪ … ∪ W_(o_n) for some finitely many observations, and Σ_w c(w)·(U_w(x_w) − U_w(y_w)) ≥ 0;
* every transitive relation that agrees with him coincides with ≽_c on the pairs that differ only on the worlds of one W_o;
* if Σ_w c(w)·sup|U_w| is finite, ≽_c is part of the weak order "maximise Σ_w c(w)·U_w(x_w)".

*Proof.* For x and y that differ only on W_o, write Δ_o(x, y) = Σ_(w ∈ W_o) m_o(w)·(U_w(x_w) − U_w(y_w)). The sum converges absolutely by the standing assumptions.

* *What agreement means.* F(π[o→a]) and F(π[o→a′]) differ only on W_o, and E_o(a; π) − E_o(a′; π) is Δ_o of these two tuples divided by Σ_v m_o(v). Conversely, any two tuples x, y that differ only on W_o arise this way: choose one instance with observation o in each world of W_o, and let F_w be x_w if that instance does a and y_w otherwise (and the common value of x_w and y_w outside W_o). So ≽ agrees with the agent exactly when, for every o and all x, y that differ only on W_o: x ≽ y ⇔ Δ_o(x, y) ≥ 0.
* *(b) ⇒ (a) and the properties of ≽_c.* For x and y that differ only on finitely many sets W_o, the sum D(x, y) = Σ_w c(w)·(U_w(x_w) − U_w(y_w)) converges absolutely, since Σ_(w ∈ W_o) c(w)·sup|U_w| = Σ_w m_o(w)·sup|U_w|/λ(o) is finite for each o. D(x, y) + D(y, z) = D(x, z), so ≽_c is transitive. If x and y differ only on W_o, then D(x, y) = Δ_o(x, y)/λ(o). So ≽_c agrees with the agent.
* *(a) ⇒ (c).* Suppose ≽ is transitive and agrees with him, and some cycle has a product different from 1.
  * A cycle through a repeated world splits into two shorter cycles, and the products multiply. If o_j = o_j′ for j < j′, replace the cycle by the two cycles that go from w_(j−1) straight to w_(j′) and from w_(j′−1) straight to w_j through that observation; again the products multiply. A cycle with k = 1 has product 1. So a shortest cycle with product different from 1 has k ≥ 2, distinct worlds w₀, …, w_(k−1) and distinct observations o₁, …, o_k. Running it backwards if necessary, its product ρ is larger than 1.
  * Let r_j = m_(o_j)(w_(j−1))/m_(o_j)(w_j), and choose numbers θ₁, …, θ_k < 1 with product 1/ρ, for instance all equal to ρ^(−1/k). Choose a₁ = ε and a_(j+1) = b_j = θ_j·r_j·a_j. Then b_k = θ₁⋯θ_k·ρ·a₁ = a₁.
  * Take x⁰ with every U_w(x⁰_w) inside the interval of values of U_w, and ε so small that all the levels below stay inside. Define x¹, …, x^k step by step: x^j differs from x^(j−1) at w_(j−1), where the utility goes up by a_j, and at w_j, where it goes down by b_j. Each world of the cycle is moved twice, by equal amounts in opposite directions (w₀ goes up first and down last, the others down first), so the outcomes can be chosen with x^k = x⁰.
  * x^(j−1) and x^j differ only on W_(o_j), and Δ_(o_j)(x^j, x^(j−1)) = m_(o_j)(w_(j−1))·a_j − m_(o_j)(w_j)·b_j = m_(o_j)(w_j)·a_j·r_j·(1 − θ_j) > 0. By agreement x^j ≽ x^(j−1), and not x^(j−1) ≽ x^j, for every j. By transitivity x^(k−1) ≽ x⁰ = x^k, which contradicts the case j = k.
* *(c) ⇒ (b).* In each connected component of G choose a world w* and put c(w*) = 1. For a world w of the component choose a path w* = v₀, o₁, v₁, …, v_n = w and let c(w) be the product of m_(o_j)(v_j)/m_(o_j)(v_(j−1)). By (c) this does not depend on the path. If o occurs in w and v, then m_o(w)/m_o(v) = c(w)/c(v), so λ(o) = m_o(w)/c(w) is the same for all w in W_o.
* *Uniqueness.* If c and λ satisfy (b), the ratios c(w)/c(v) are fixed along every edge pair, hence within every component. A relation that agrees with the agent is fixed on the pairs that differ only on one W_o by the first step. ∎

What the theorem says.

* *Among places with the same observation, the prior is idle.* The condition is on the totals m_o(w). How μ spreads m_o(w) over the instances inside w, early or late, evenly or not, changes nothing. Neither does λ, the relative weight of different observations.
* *The update is a condition on the world.* His probability for w on observing o is c conditioned on the fact that o occurs in w. Nothing about how often or where it occurs enters. With c as the prior on worlds this is Neal's full non-indexical conditioning.
* *The multiversal preference is additive.* No separability was assumed in (a). Any transitive relation that a local agent can agree with is a weighted sum of the U_w wherever it is tested.
* *Some exchange rates are not tested.* If two sets of worlds share no observation, even through intermediate worlds, no observation-self ever trades one against the other, and c can be rescaled on one of them. The preference between such sets is not determined by anything the agent does.
* *c need not be summable.* Each observation-self needs Σ_(w ∈ W_o) c(w) to be finite. The sum over all worlds can be infinite: an agent of this kind can have an improper prior.
* *Agreement is one observation at a time.* Each self ranks his own options as the multiversal agent would, given what the other selves do. A stable policy can still fail to be best, because selves at different observations cannot change their actions together. Example: one world, two instances with different observations, utility 2 if both do a, 1 if both do b, and 0 otherwise. Both doing b is stable.

Call a local agent *coherent on the policy reading* when (a) to (c) hold.

**Corollary C′ (a given multiversal preference).** Let c be positive with Σ_w c(w)·sup|U_w| finite, and let ≽ be "maximise Σ_w c(w)·U_w".

* If m_o(w) = λ(o)·c(w) whenever o occurs in w, the local agent agrees with ≽, and every policy that is best for ≽ is stable.
* Conversely, if in every environment every policy that is best for ≽ is stable, then m_o(w) = λ(o)·c(w) whenever o occurs in w.

*Proof.* The first part is Theorem C. For the converse let o occur in two worlds w₀ and w₁. Choose one instance with observation o in each of the two worlds. Take an environment in which only the actions of these two instances matter: if the one in w₀ does a, U_w₀ is higher by u₀, and if the one in w₁ does a, U_w₁ is lower by u₁. If c(w₀)·u₀ > c(w₁)·u₁, the best policies are those that do a on o, and stability requires m_o(w₀)·u₀ ≥ m_o(w₁)·u₁. This holds for all small positive u₀, u₁ only if m_o(w₀)/m_o(w₁) ≥ c(w₀)/c(w₁). Exchanging the roles gives equality. ∎

**Proposition D (an incoherent agent loses in every world he acts on).** Suppose condition (c) of Theorem C fails. Then there are an environment and two policies π* and π′ such that:

* π* is stable, and every stable policy agrees with π* on the observations whose action has any effect;
* U_w(F_w(π′)) ≥ U_w(F_w(π*)) for every world w, with strict inequality for at least two worlds;
* every observation-self whose action has an effect has a strictly higher expected utility under π′ than under π*.

*Proof.* Take the cycle and the numbers a_j, b_j from the proof of Theorem C, with distinct worlds and distinct observations. Fix an action a and call it "trade". For each j choose one instance with observation o_j in w_(j−1) and one in w_j. In the environment, the utility of a world is its base level plus the effects of the trades made by the chosen instances in it: if the chosen instance of o_j in w_(j−1) trades, U there is higher by a_j − φ, and if the one in w_j trades, U there is lower by b_j + φ. The action of o_j has no effect anywhere else. Choose the fee φ > 0 so small that Δ_(o_j) is still positive for every j. Effects add, so for every self o_j trading is strictly better whatever the others do. The only stable policies are those in which all of o₁, …, o_k trade. Under them each world of the cycle changes by a_(j+1) − b_j − 2φ = −2φ. Under the policy in which nobody trades, nothing changes. The posterior of each self o_j gives positive weight to w_(j−1) and w_j, and no world is better under π*. ∎

*The converse direction is classical.* Suppose the set of utility profiles (U_w(F_w(π)))_w that the agent can reach is convex, as it is when policies can be mixed and utilities are expectations, and there are finitely many worlds. Then every policy that is not worse in every world than some other policy maximises Σ_w c(w)·U_w for some weights c ≥ 0, not all zero. This is Wald's complete class theorem: a decision rule that is not dominated is a Bayes rule for some prior. The weights may depend on the decision problem. A fixed transitive preference is what makes them the same in all problems.

**Example (Sleeping Beauty).** Two worlds, H and T, with prior weight 1/2 each. One instance on Sunday in each. On waking: one instance in H, two in T, all with the same observation.

| prior on places | weights (Sunday; waking) in H, in T | policy reading | instance reading |
|---|---|---|---|
| each world's weight shared among the instances with the same observation | H: 1/2; 1/2. T: 1/2; 1/4, 1/4 | coherent, c = (1/2, 1/2) | not coherent |
| each instance has its world's weight (SIA) | H: 1/2; 1/2. T: 1/2; 1/2, 1/2 | not coherent | coherent, c = (1/2, 1/2) |
| each world's weight shared among all its instances (SSA) | H: 1/4; 1/4. T: 1/6; 1/6, 1/6 | not coherent | coherent, c = (1/4, 1/6) |

In the cases that are not coherent on the policy reading, the Sunday self and the waking self weigh H against T differently, and Proposition D gives a pair of bets that both accept and that lose in both worlds. Dutch books of this kind are known in the Sleeping Beauty literature (Section 9). The instance reading is treated next.

### 3.3 The instance reading

On this reading an instance can deviate alone, so the instances of one observation need not act alike, and it matters that they can randomise.

* In this section each F_w depends on the actions of only finitely many instances of w. This is automatic when I_w is finite.
* A *behavioural policy* β assigns to each observation a probability distribution over actions. Each instance draws its action from β(obs(i)), independently of the others. E_β is the expectation over these draws, and ã is the random assignment of actions.
* For an instance i in w and an action a, ã[i→a] is ã with the action of i replaced by a.
* The local agent, on observing o, values action a at

  C_o(a; β) = Σ_i μ(i | o)·E_β[ U_w(i)(F_w(i)(ã[i→a])) ],

  the sum over the instances with observation o. C_o(β; β) is the same with ã in place of ã[i→a]: the value of doing what β says.
* β is *stable* if C_o(a; β) ≤ C_o(β; β) for all o and a.
* For a positive function c on worlds with Σ_w c(w)·sup|U_w| finite, the multiversal value of β is V_c(β) = Σ_w c(w)·E_β[U_w(F_w(ã))].

**Theorem E (the instance reading).** Let c be a positive function on the worlds with Σ_w c(w)·sup|U_w| finite.

* (a) Suppose μ(i) = λ(obs(i))·c(w(i)) for every instance i, with λ positive. Then in every environment, for every β, o and a,

  C_o(a; β) − C_o(β; β) = κ_o · (d/dε) V_c(β^ε) at ε = 0,

  where β^ε is β with β(o) replaced by (1 − ε)·β(o) + ε·(the distribution that always does a), and κ_o = 1/Σ_w c(w)·N_o(w). So what an instance gains by deviating, in his own estimate, is the marginal multiversal value of shifting the policy toward that deviation. In particular every β that maximises V_c is stable.
* (b) Conversely, if in every environment every β that maximises V_c is stable, then μ(i) = λ(obs(i))·c(w(i)) for every instance i, for some positive function λ.

*Proof.* (a) With μ = λ·c, the standing assumptions of Section 3.1 say that Σ_w c(w)·N_o(w) and Σ_w c(w)·N_o(w)·sup|U_w| are finite for every o. Fix w and write g for U_w ∘ F_w and n for N_o(w), which is finite. Under β^ε each of the n instances with observation o independently does a with extra probability ε, so E_(β^ε)[g(ã)] is a polynomial in ε whose derivative at 0 is the sum, over these instances i, of E_β[g(ã[i→a])] − E_β[g(ã)]. The derivative is bounded by 2·n·sup|g| on [0, 1], so by this summability the derivative of V_c(β^ε) is the sum of the derivatives:

  (d/dε) V_c(β^ε) at 0 = Σ_w c(w) Σ_i ( E_β[U_w(F_w(ã[i→a]))] − E_β[U_w(F_w(ã))] ),

  the inner sum over the instances of w with observation o. With μ(i) = λ(o)·c(w) the right side is (Σ_i μ(i)/λ(o))·(C_o(a; β) − C_o(β; β)), the sum now over all instances with observation o, and Σ_i μ(i)/λ(o) = Σ_w c(w)·N_o(w). If β maximises V_c, the derivative is at most 0 for every o and a.

(b) Let i₀ ≠ i₁ be instances with the same observation o, fix an action a, and let u₀, u₁ > 0 be small.

* *In one world w.* Let U_w(F_w(ã)) be a base level, plus u₀ if i₀ does a, minus u₁ if i₁ does a, and let the other worlds be constant. Then V_c(β) is a constant plus c(w)·(u₀ − u₁)·β(o)(a). If u₀ > u₁ the maximisers are the β that always do a on o. For such β, deviating to another action has value (μ(i₁)·u₁ − μ(i₀)·u₀)/Σ_j μ(j) in the agent's estimate. Stability for all u₀ > u₁ requires μ(i₁) ≤ μ(i₀), and by symmetry μ(i₀) = μ(i₁).
* *In two worlds w₀ ≠ w₁.* Let U_w₀ be a base level plus u₀ if i₀ does a, and U_w₁ a base level minus u₁ if i₁ does a. Then V_c(β) is a constant plus (c(w₀)·u₀ − c(w₁)·u₁)·β(o)(a). If c(w₀)·u₀ > c(w₁)·u₁, stability requires μ(i₀)·u₀ ≥ μ(i₁)·u₁. As before this gives μ(i₀)/μ(i₁) = c(w₀)/c(w₁).

So μ(i)/c(w(i)) is the same for all instances with a given observation. ∎

Call a local agent *coherent on the instance reading* when μ(i) = λ(obs(i))·c(w(i)) for some positive functions λ and c with Σ_w c(w)·sup|U_w| finite.

What the theorem says.

* *Every instance has the full weight of its world.* Inside a world the instances with the same observation are equally likely, and the weight of the world is not divided among them. The agent's probability for w on observing o is c(w)·N_o(w), normalised: he favours worlds with more copies of him. This is the self-indication assumption, applied to c and to exact copies.
* *The two readings need different priors for the same preference.* For Σ_w c(w)·U_w the policy reading needs world probabilities c(w) on W_o, and the instance reading needs c(w)·N_o(w). A prior on places is therefore not something a multiversal preference has. It belongs to a preference together with a way of reading choices.
* *The correspondence is weaker here.* Part (a) is a first-order condition. A stable β need not maximise V_c. Example: one world, two instances with the same observation, two actions, utility 1 if they act alike and 0 otherwise. Choosing each action with probability 1/2 is stable, and it is the worst policy. The best policy that does not randomise need not be stable either. Example, a form of the absent-minded driver (Section 9): two instances with the same observation, utility 0 if the first exits, 4 if the first continues and the second exits, 1 if both continue. Continuing with probability 2/3 is best and stable, and neither pure policy is stable.
* *It needs Σ_w c(w)·N_o(w) to be finite.* A world with infinitely many instances of one observation and positive weight is outside part (a), and by part (b) no prior on places can serve it: the instances would need equal positive weights with a finite sum. The policy reading has no such limit.

**Proposition F (a prior on places that does not depend on what will be observed).** Fix the worlds and their instances, and consider all ways obs of assigning observations to instances. Let every world have finitely many instances, and let μ be positive with Σ_i μ(i)·(1 + sup|U_w(i)|) finite, so that the standing assumptions hold for every obs.

* (a) On the instance reading, μ is coherent for every obs exactly when μ is constant on the instances of each world. One can then take c(w) to be that constant and λ = 1, for every obs.
* (b) On the policy reading, if some world has at least three instances and another has at least two, no μ is coherent for every obs.

*Proof.* (a) If μ(i) = c(w(i)), the condition holds with λ = 1. Conversely, for two instances of one world take an obs that gives them the same observation; the condition says that they have the same weight. (b) Let i₁, i₂, i₃ be instances of w and j₁, j₂ instances of v, and let every instance that is not named in a class below have an observation of its own. With the observation classes {i₁, j₁} and {i₂, j₂}, condition (c) of Theorem C says μ(i₁)/μ(j₁) = μ(i₂)/μ(j₂). With {i₁, j₂} and {i₂, j₁} it says μ(i₁)/μ(j₂) = μ(i₂)/μ(j₁). Together, μ(i₁) = μ(i₂) and μ(j₁) = μ(j₂); likewise μ(i₃) = μ(i₁). With the classes {i₁, i₂, j₁} and {i₃, j₂} it says 2·μ(i₁)/μ(j₁) = μ(i₃)/μ(j₂), which is then impossible. ∎

So an agent who cares about his universe has a prior on worlds, c. A prior on *where in his world he is* that is fixed before he knows what he will see has one form on the instance reading: every place in w has weight c(w). On the policy reading there is no such prior once one world has three places and another two, and none is needed. (The condition is sharp. If every world has at most two places, weights that are constant on each world serve on both readings. If only one world has more than one place, every weighting is coherent on the policy reading.)

### 3.4 Instances that exist only under some policies

If earlier actions decide whether a later instance exists, the sets W_o and the counts N_o(w) depend on the policy.

* *Policy reading.* Suppose the instances of a world arise one after another, in an order in which every set of instances has a first one, and whether an instance exists, and what it observes, depends only on the actions of earlier instances. Then whether o occurs in w does not depend on the action taken on o, only on the rest of the policy: the first instance with observation o has no such instance before it. Let the agent's probability for w on observing o, given the rest of the policy π, be c(w) on the worlds where o occurs under π, normalised. Then E_o(a; π) − E_o(a′; π) is a positive multiple of the difference of Σ_w c(w)·U_w between F(π[o→a]) and F(π[o→a′]), by the computation in the proof of Theorem C, since the worlds where o does not occur are not changed by the action on o. So the "if" direction of Theorem C holds in this form. The belief is now a rule that depends on the rest of the policy, and no longer a fixed prior on instances. I have not worked out the converse in this setting.
* *Instance reading.* The corresponding statement weights each instance by c(w) times the probability that it is reached. For a single prior on worlds this is the known result on decision problems with imperfect recall (Section 9). I have not reworked it in the present setting.

## 4. The usual anthropic rules

Let P be a positive function on worlds with Σ_w P(w)·sup|U_w| finite, read as a prior that the agent had "before any anthropic reasoning". Let all the counts be finite and N(w) be the number of all instances in w. Each rule is taken where the standing assumptions of Section 3.1 hold for it; for SIA this asks that Σ_w P(w)·N_o(w) be finite for every o. Say that the counts *factorise* if N_o(w) = n(o)·k(w) for some functions n and k, whenever o occurs in w.

| rule | prior on places μ(i) | policy reading | instance reading |
|---|---|---|---|
| condition P on "my observation occurs" (full non-indexical conditioning; SSA among exact copies) | P(w)/N_o(w) | coherent, c = P | coherent iff the counts factorise; then c = P/k |
| SIA | P(w) | coherent iff the counts factorise; then c = P·k | coherent, c = P |
| SSA, all instances of the world as reference class | P(w)/N(w) | coherent iff the counts factorise; then c = P·k/N | coherent, c = P/N |

Each entry in the policy column is Theorem C(b) applied to m_o(w), which is P(w), P(w)·N_o(w) and P(w)·N_o(w)/N(w) in the three rows. Each entry in the instance column is the definition of coherence applied to the weights μ(i). In the first row it also asks that Σ_w (P(w)/k(w))·sup|U_w| be finite; in the other two rows the c named has a finite sum because P has. "Not coherent" means something different in the two columns. On the policy reading there is a decision problem with a sure loss (Proposition D). On the instance reading, for every weighting c with Σ_w c(w)·sup|U_w| finite there is a decision problem in which some best policy of Σ_w c(w)·U_w is one that an instance wants to leave (Theorem E(b)).

* *Two coherent packages for one preference.* "Maximise Σ_w P(w)·U_w" is the first row on the policy reading and the second row on the instance reading. In the Sleeping Beauty literature these are "halfers who are evidential decision theorists" and "thirders who are causal decision theorists", the two combinations reported there as free of Dutch books (Section 9).
* *SSA with a wide reference class is coherent too,* on the instance reading. It is the preference with c = P/N. An agent who uses this rule at every observation, the first included, weighs worlds by P/N throughout. He conflicts with himself only if at some observation he weighs them by P.
* *When no observation occurs twice in a world,* the counts factorise with n = k = 1, the two readings coincide, and all three rules are coherent: with c = P, P and P/N. A being that knows its birth rank is in this case.

**The Doomsday argument as a statement about values.** Let S and L be a short and a long world, with N(S) < N(L), and let the being of rank n exist in both and know its rank. Suppose it can take an action that raises U_S by g and lowers U_L by l.

* With the first two rules it acts when P(S)·g > P(L)·l.
* With SSA it acts when P(S)·g·N(L)/N(S) > P(L)·l. This is the Doomsday shift: the short world gains the factor N(L)/N(S).
* Both are coherent. They match, one self at a time, the multiversal agents with c = P and with c = P/N. By Proposition B the second can also be described as: prior P, and utility U_w/N(w).
* If U_w is the total welfare of the beings in w, the first is a total utilitarian with weights P and the second an average utilitarian with weights P. Armstrong's anthropic decision theory found this correspondence in examples: total utilitarians bet at SIA odds and average utilitarians at SSA odds.

So in this framework "is there a Doomsday shift" is not a question about what is true. Relative to his own c, a coherent agent who cares about universes never has one: on the policy reading his probability for a world given his observation is c conditioned on the observation's occurring. The shift appears when c is compared with some other weighting P that one takes to be the real prior, and then it is the statement c = P/N, which is a statement about how much large worlds count.

## 5. The priors of the first note

The first note's worlds are histories h, some of whose events are being-moments. Λ is the world prior, a being-moment is identified with the history up to and including it, and h⟨n⟩ is the n-th being-moment of h. The priors studied there give the n-th being-moment of h the weight Λ(h)·τ_h(n), with:

* τ_h(n) = σ(h⟨n⟩) for *stopping pointers* (the prior μ): the weight depends on the history up to the being-moment only;
* τ_h(n) = σ(h⟨n⟩)/S(h) for μ̄, where S(h) is the sum of σ over the being-moments of h;
* τ_h(n) = σ^L_h(n) for *look-ahead pointers* (the prior μ^L): the weight can depend on the whole of h;
* τ_h(n) = 1 for SIA and 1/N(h) for SSA.

In this section the worlds are the histories h with Λ{h} > 0, which include all computable ones; they are countably many, and Λ(h) stands for Λ{h}. Worlds with chance in them are left out, as in Section 2. The instances in h are its being-moments. The agent is a local agent of Section 3 who cares about the outcome of his world. The pointer weight σ is positive on every being-moment (Theorem 1 of the first note).

**Proposition G.**

* (a) *If the agent observes his whole visible past* (obs of the n-th being-moment of h is h⟨n⟩), no observation occurs twice in a world, the two readings are the same, and the agent is coherent on the policy reading exactly when τ_h(n) = α(h)·b(h⟨n⟩) for some positive functions α of the world and b of the being-moment. Then c = Λ·α. (He is then coherent on the instance reading as well if Σ_h c(h)·sup|U_h| is finite, which that definition asks for.)
  * Stopping pointers: coherent, with c = Λ. The pointer weight σ is the factor λ of Theorem C and cancels out of every decision.
  * μ̄: coherent, with c = Λ/S. SIA: c = Λ. SSA, on the worlds with finitely many being-moments: c = Λ/N.
  * Look-ahead pointers: not coherent. For clock worlds with visible ends h₁ and h₂, with N₁ < N₂ beings, the being-moments ♦ and ♦^(N₁) occur in both, and the product of condition (c) of Theorem C around this cycle is Θ(m(N₁ | N₂)) = Θ(2^(−K(N₁ | N₂))) instead of 1.
* (b) *If the agent observes less,* let obs be any function of the visible past, and let the pointers be stopping pointers.
  * *Policy reading.* Suppose there is a finite history x that contains being-moments with two different observations o and o′, and two worlds of positive probability that begin with x: one with no being-moment after x, and one with exactly one, whose observation is o′. Then the agent is not coherent.
  * *Instance reading.* If some world of positive probability contains two being-moments with the same observation and different pointer weights, or infinitely many being-moments with the same observation, the agent is not coherent.

*Proof.* (a) With one instance per observation and world, m_x(h) = Λ(h)·τ_h(n) for x = h⟨n⟩, and Theorem C(b) asks for m_x(h) = λ(x)·c(h). The cases are read off. For look-ahead pointers: by Proposition 9(a) of the first note, the weight of rank n in a clock world of N beings with a visible end is Θ(m(n | N)). So rank 1 has weight Θ(1) in both worlds, rank N₁ has weight Θ(1) in h₁ and Θ(m(N₁ | N₂)) in h₂, and the product around the cycle h₁, ♦, h₂, ♦^(N₁), h₁ is Θ(m(N₁ | N₂)), which is not 1 once K(N₁ | N₂) exceeds a constant.

(b) Call the two worlds h and h′. The instances with observation o are the same in both, with the same weights σ, since σ depends on the past only; let their total be s. Those with observation o′ have total s′ in h and s′ + σ(the new being-moment) in h′. The product around the cycle h, o, h′, o′, h is (s′ + σ(new))/s′ > 1. For the instance reading, coherence asks that σ be the same positive number on all being-moments of one world with the same observation, and the sum of σ over the being-moments of a world is at most 1. ∎

*How large the disagreement is with look-ahead pointers.* In the four-mode pointer language of the first note's Section 8, take clock worlds with visible ends and totals N₁ = 2.34·10^11 and N₂ between 10^12 and 10^24. The last being of the short world weighs it against the long one more heavily than the first being does, by a factor between 5.8·10^10 and 1.4·10^14, in the omega and delta codes, when the modes that use the total cost 1 to 11 bits more than counting ([`results/local_guys.out`](results/local_guys.out); the referee's [`check_sec5_range.out`](verification/preferences/check_sec5_range.out)). At 20 bits more it is between 1.3·10^8 and 5.4·10^8.

What this says about the first note.

* *For an agent who cares about his universe and sees his whole past, a stopping pointer does no work.* The pointer weight cancels. Theorem 6 of the first note (with stopping pointers the future given the visible past is the world prior's) is this cancellation.
* *In two other coherent cases the pointer reweights worlds.* Under μ̄ the weight of a world is Λ/S, so worlds with a smaller pointer mass count for more, as the first note says of μ̄ in its Section 6.1. An agent with stopping pointers who observes nothing at all is coherent on the policy reading with c = Λ·S. In both cases the pointer enters only through the pointer mass of whole worlds.
* *It gives one answer to the first note's open question of which pointers to use.* An agent who cares about his universe and sees his past cannot use look-ahead pointers: his early and late selves would weigh worlds differently and could be made to lose in every world they act on (Proposition D). This is an argument for stopping pointers only for such an agent, and for him the stopping pointer is idle.
* *A being that sees only part of its past* and updates the first note's prior on what it sees (the mixture in the first note's Section 6.1, "What a being knows") is in general not a multiversal agent who cares about universes. In case (b) a late self gives more weight than an early self to worlds with more late beings like him. A coherent rule for such an agent, on the policy reading, is the first row of Section 4: weight Λ on the worlds where his observation occurs.
* *The first note's prior fits another agent,* treated next.

## 6. Caring about being-moments

Suppose what the agent values is not the outcome of a universe but what happens at each instance: each instance i has a set Y_i of *local outcomes*, and a multiverse outcome is a tuple y = (y_i).

* Theorem A applies with instances in place of worlds. Under its conditions, a continuous preference that is separable across instances is a sum Σ_i v_i(y_i), with stakes that are finite and summable outside finitely many instances.
* A *measure on being-moments and a local utility* for it is a pair (ν, u) with v_i = ν(i)·u_i + constant. By Proposition B only the products are determined. If the same local outcomes are possible everywhere and count alike up to weight (v_i = ν(i)·u + constant for one function u), then ν is unique up to a factor: it says how much a unit of local good counts at each being-moment.
* Such a preference is also a preference over universes with a particular kind of utility. If ν(i) = c(w(i))·κ(i), then Σ_i ν(i)·u(y_i) = Σ_w c(w)·U_w with U_w = Σ_(i in w) κ(i)·u(y_i). Total utilitarianism is κ = 1, average utilitarianism κ = 1/N(w), and the first note's prior is κ = the pointer weight.

An environment now gives the local outcome of every instance as a function of the actions of the instances in its world. A local agent of the matching kind has a prior μ on instances and cares about his own local outcome: on observing o, and on the policy reading, he values action a at E_o(a; π) = Σ_i μ(i | o)·u_i(y_i), the sum over the instances with observation o, where y is the outcome under π[o→a]. Say that an environment has *no spillovers between observations* if the local outcome of each instance depends only on the actions of the instances with the same observation.

**Proposition H.** Let μ be any positive weights on instances with Σ_i μ(i) and Σ_i μ(i)·sup|u_i| finite, and V_μ(y) = Σ_i μ(i)·u_i(y_i).

* (a) In every environment without spillovers between observations, for every π, o, a, a′: E_o(a; π) − E_o(a′; π) is a positive multiple of V_μ(π[o→a]) − V_μ(π[o→a′]), where V_μ(π) is V_μ of the outcome under π. In these environments each self of the local agent with prior μ ranks his options as the multiversal agent V_μ does.
* (b) With spillovers this fails. An observation-self ignores what his action does to instances with other observations, and V_μ does not. If some world has two instances with different observations, and the local utility of one of them is not constant, no relation agrees with him in all environments, whatever μ is.
* (c) Someone who must choose a policy before knowing which instance he will be, believes that he will be instance i with probability proportional to μ(i), and cares about his own local outcome, ranks policies by V_μ in every environment.

*Proof.* (a) Without spillovers the two outcomes differ only at instances with observation o, so V_μ(π[o→a]) − V_μ(π[o→a′]) is the sum of μ(i)·(u_i(y_i) − u_i(y′_i)) over those instances, which is (Σ_i μ(i))·(E_o(a; π) − E_o(a′; π)), the last sum over the instances with observation o. (b) Let i and j be instances of one world with observations o ≠ o′, named so that u_j is not constant, and let y and y′ differ only at j, with u_j(y_j) > u_j(y′_j). In one environment the action of i decides between y and y′: the self o is indifferent, so a relation that agrees with him ranks y and y′ equal. In another the action of j decides: the self o′ strictly prefers y, so the relation must not rank them equal. (c) His expected utility is Σ_i μ(i)·u_i(y_i)/Σ_i μ(i). ∎

So here, on the policy reading, there is no condition on the prior at all, as long as his choices affect only beings with his observation. For an agent who cares about being-moments, the measure on being-moments is the preference, every measure is coherent in such decision problems and for the chooser of (c), and the multiversal move does not constrain it. (On the instance reading the corresponding restriction is that an instance's action affects its own being-moment alone. I have not written that case out.) (c) is Harsanyi's observer behind the veil of ignorance: a probability of being each individual is the same thing as a weight on each individual's utility.

*Selfish and selfless.* The preference V_μ belongs to two different local agents.

* The *selfish* one of Proposition H cares about his own being-moment and has the prior μ on being-moments. He agrees with V_μ only where there are no spillovers.
* The *selfless* one cares about his whole world, with the utility U_w = Σ_(i in w) κ(i)·u_i(y_i), and is a local agent of Section 3. He agrees with V_μ in every environment exactly when his prior on places has the form of Theorem C with the weights c(w), where μ(i) = c(w(i))·κ(i). On the policy reading his prior on places is free within each set of places of a world that share an observation, and it need not be κ.

So the measure μ plays two roles that can come apart: for the selfish agent it is a belief about where he is, and for the selfless agent it is a weighting of what he cares about, while on the policy reading his beliefs about which of several like-looking places he is at are idle.

**The first note, read this way.** The agent with V_μ, where μ is the first note's prior and u a common local utility, values a unit of local good at a being-moment in proportion to Λ(h)·τ_h(n).

* *Its results are his exchange rates.* Suppose the being of rank n, in every world, is offered a gain of g at its own being-moment if the world ends before the population doubles and a loss of 1 otherwise. The policy of accepting has value proportional to g·μ(N < 2n, rank n) − μ(N ≥ 2n, rank n). He accepts when g exceeds the posterior odds μ(N ≥ 2n | rank n)/μ(N < 2n | rank n) of the first note. Its posterior on the total given the rank (Section 8, Table E) gives betting odds of this kind. This supposes that the being's observation is its rank and nothing else. It is exact for a world prior on countably many worlds, such as the code on N behind Table E; for the universal Λ, which also has worlds with chance, it needs the version of Proposition H with integrals, which I have not written out.
* *No world counts without bound for being large.* With stopping pointers the being-moments of a world have total weight between a constant times Λ(h) and Λ(h) (the first note's Theorem 2). This agent is neither a total nor an average utilitarian: each further doubling of a population adds a share that falls off slowly.
* *Stopping against look-ahead pointers is a question of value.* With stopping pointers the weight of a being-moment depends only on what came before it. With look-ahead pointers the last beings before an end count for more than the same beings would if the world went on, by up to K(n) bits. Both are coherent here, in the sense of Proposition H. Proposition G(a) rules out look-ahead pointers only for the agent who cares about universes.
* *The weight is used once.* The first note's Section 10.4 asked what happens if the prior is used both for "which being am I" and for "how much does each being count". In V_μ there is one weight per being-moment, and by Proposition H(c) it can be read either way. Using it for both at once, as a probability multiplied by a utility that already carries the weight, is the double counting of Section 2.2.

## 7. Preferences that are not priors

A multiversal preference that is not separable has no prior in any convention. Examples: caring about the worst world; wanting some property to hold in at least one world; disliking differences between worlds; caring about the average welfare of all beings of the multiverse, V = Σ_w c(w)·(total welfare in w) / Σ_w c(w)·N(w), when the outcome of a world decides how many beings it has.

An agent of this kind whose preference is smooth and increasing in each world's utility still has a prior locally, and the prior moves. (The variance example below is of this kind. Caring about the worst world, or about a property that holds in at least one world, is not.)

* Let there be finitely many worlds and V(x) = Φ(U_1(x_1), …, U_n(x_n)), with Φ continuously differentiable and increasing in each argument. At a multiverse x*, let c*(w) be the partial derivative of Φ in its w-th argument. Then V(x) − V(x*) = Σ_w c*(w)·(U_w(x_w) − U_w(x*_w)) + (a remainder that is small compared with the largest change).
* So when his options change every world only a little, the agent chooses as the additive agent with prior c*. This is Machina's local utility function, with worlds in place of outcomes.
* c* depends on x*: on how the multiverse actually is, including what the agent does elsewhere. Example: with weights c that sum to 1, Φ = Σ_w c(w)·U_w − (κ/2)·(the c-weighted variance of the U_w) has c*(w) = c(w)·(1 − κ·(U_w − Ū)), with Ū the weighted mean: worlds that do badly count for more. (Φ is increasing where κ·(U_w − Ū) < 1.)
* Under the conditions of Theorem A, the preference has a prior in some convention exactly when it is separable, that is, when Φ is an increasing function of a sum Σ_w f_w(U_w). The utilities of the convention are then the f_w(U_w). Example: Φ = Σ_w c(w)·log U_w is separable. Its prior is c with utilities log U_w, and c(w)/U_w(x*_w) locally with utilities U_w.

## 8. What this settles and what it does not

* **Does the move get rid of the prior?** For separable preferences, under the conditions of Theorem A, it turns the prior into a weighting of worlds inside the preference, defined only together with the utility scale. For other preferences there is no prior; the smooth ones have a local prior that moves.
* **Which multiversal preferences correspond to agents who care about their own universe and have a prior on where they are?** The additive ones, Σ_w c(w)·U_w. Such an agent matches one of them, one self at a time and in the sense of Theorem C or of Theorem E, exactly when his prior on places has the form given there. The world part of his prior is c. The place part says nothing about his preferences.
* **What prior should we have?** The arguments here give the form and no more: a sum over worlds wherever the agent's choices test his preference, and for a continuous preference over the whole multiverse, stakes that are summable outside finitely many worlds. They do not choose c. A further demand would be needed. One candidate is the pair of demands behind Solomonoff's prior: that c be lower semicomputable with a finite sum, and that it be at least a constant times every other such weighting. That fixes c up to a bounded factor that depends on the reference machine, and in the first note much of what matters in practice turned out to lie in such factors. The demand is not a coherence condition, and I do not argue for it here.
* **How early are beings?**
  * For an agent who cares about universes the question has no content of its own. Given his observation, how early he is depends on which world he is in. On the policy reading his weights on worlds are c, conditioned on the observation; on the instance reading they are c times the number of places with his observation. Nothing favours short worlds unless c does.
  * For an agent who cares about being-moments it is a question about his measure on being-moments, which is part of what he values. The first note computes the answer for the measures built from a simplicity prior on worlds and on pointers.
* **Not settled.**
  * Which weighting c, or which measure on being-moments, to have.
  * Whether to care about universes or about being-moments. The two kinds of agent treat the first note's prior in opposite ways. For the first it is idle (stopping pointers, whole past seen), or a reweighting of worlds by their pointer mass (μ̄, or an agent who observes nothing), or incoherent (look-ahead pointers, and in general a partial past). For the second it is the whole content.
  * Whether continuity in the product topology should be required. Without it there are separable preferences that treat infinitely many worlds alike, for instance by comparing the partial sums of the utility differences along a free ultrafilter, which needs a form of the axiom of choice. They are not of the form of Theorem A.
  * Counterfactuals about one's own policy, which the setting takes as given.
  * Instances whose existence depends on the policy, beyond Section 3.4; uncountably many worlds and worlds with chance; several agents.

## 9. Earlier work, and what is new here

**How the sources were checked.** An AI assistant searched the literature for this note. It could open only arXiv; every other site was closed to it. The references below say which sources were read and which are known only from abstracts, from search summaries, or from other papers that restate them. "Not found" below means not found in that search.

**Known before.**

* *Separable preferences are additive.* For a finite product this is the theorem of Debreu (1960), extended by Gorman (1968) and Wakker (1989, Theorem III.4.1). Theorem A for finitely many worlds is their theorem.
  * For infinitely many factors there are results in other settings: Wakker and Zank (1999) for real-valued outcomes; Pivato (2014) for identical factors and preferences that are invariant under permutations, with a representation that is not real-valued; Streufert (1995) on the structure of separability.
  * I did not find the countable case in the form of Theorem A. It is a short step from Debreu's theorem and may well be known.
  * That continuity in the product topology rules out treating infinitely many worlds alike is close to the results on infinite utility streams (Diamond 1965; Basu and Mitra 2003).
* *The prior is not determined when utility depends on the state.* Karni, Schmeidler and Vind (1983), Schervish, Seidenfeld and Kadane (1990), Drèze (1987). Proposition B is their point, said for worlds.
* *Probability as a measure of caring.* Greaves (2004) reads the probabilities of the decision-theoretic account of Everett's quantum mechanics as "the degrees to which the rational agent cares about each future branch" and calls this a caring measure. Wei Dai's posts on updateless decision theory are reported to take the same view of a multiverse of all possible worlds, and to say that updateless decision theory turns problems of anthropic reasoning into problems about values.
* *Choosing a policy without updating.* Updateless decision theory (Dai 2009). The setting of Section 1 is its setting.
* *An undominated rule is a Bayes rule.* Wald's complete class theorem, used after Proposition D.
* *The policy reading, "if" direction, for a given prior on worlds.* Tewolde, Oesterheld, Conitzer and Goldberg (2023, Lemma 15), who credit Oesterheld and Conitzer: an agent who treats his choice as the choice at all nodes with his information, and who believes that he is in each world where his information occurs in proportion to the prior, makes at each information set a choice that is best for the prior expected utility given his choices elsewhere. Their belief rule is Neal's (2006) full non-indexical conditioning. They note that it spreads the probability evenly among the nodes inside a world, as a matter of convention. Theorem C's "if" direction with c equal to a prior is this result.
* *The instance reading, "if" direction, for a given prior on worlds.* Piccione and Rubinstein (1997) for the absent-minded driver and decision problems with imperfect recall; Aumann, Hart and Perry (1997). In the form closest to Theorem E(a): a policy is compatible with causal decision theory and beliefs proportional to how often each node is visited exactly when no directional derivative of the prior expected utility is positive (Oesterheld and Conitzer, Theorem 4, as restated by Cooper, Oesterheld and Conitzer 2024; Tewolde et al. 2023, Theorem 1). Conitzer (2015a, Proposition 1) shows that such an agent maximises prior expected payout in games whose payoffs add up across awakenings, and that a halfer who is a causal decision theorist does not. A post by Taylor (2016) is reported to give the same result as Piccione and Rubinstein's.
* *Dutch books.* Briggs (2010), as reported by Conitzer (2015b), proves that thirders who are causal decision theorists and halfers who are evidential decision theorists cannot be Dutch-booked in Sleeping Beauty and its variants, and the other two combinations can. The first two are two of the coherent cells of the tables in Sections 3.2 and 4. This note constructs a sure loss only on the policy reading (Proposition D); on the instance reading "not coherent" means an unstable optimum (Theorem E(b)), and no Dutch book is built here.
  * Conitzer (2015b) gives a Dutch book against evidential decision theorists of both kinds. It uses a problem in which an action is evidence about what the agent does at another observation. On the policy reading as defined here a choice is the choice of the instances with the same observation only, so that argument does not apply to it.
  * A paper by Korzukhin (2020) is reported to give a Dutch book against thirders who are causal decision theorists, outside games with additive payoffs. This fits the remark after Theorem E that stability is a first-order condition only.
* *Anthropic rules as values.* Armstrong (2011, revised 2017) works through Sleeping Beauty, the Presumptuous Philosopher and the Doomsday argument and finds that total utilitarians and agents with no indexical preferences act on SIA odds, and average utilitarians on SSA odds. He says that his theory is the anthropic version of updateless decision theory, and that "an evidential decision theorist using SSA generally reaches the same decisions as a causal decision theorist using SIA". The paper argues from examples and has no general theorem. A post by Finnveden is reported to say that SIA with evidential decision theory counts twice, which is the cell "SIA, policy reading" of Section 4.
* *The veil of ignorance.* Harsanyi (1953, 1955). Proposition H(c) is his observation.
* *Local utility for preferences that are not linear.* Machina (1982), used in Section 7.
* *Dynamic consistency gives a prior and Bayes's rule,* without indexical uncertainty: Epstein and Le Breton (1993), Ghirardato (2002), Hammond (1988). Theorem C is a counterpart with indexical uncertainty. Halpern (2004) compares two ways of extending a prior on runs to a prior on points and shows that only one of them satisfies a reflection principle.
* *Product conditions.* Mongin and Pivato (2015) show that a preference that is separable in two directions has a representation that is additive in both. The condition m_o(w) = λ(o)·c(w) is of this kind.

**New here, as far as that search found.**

* *The "only if" directions.* Theorem C, (a) ⇒ (c): a local agent whose masses do not factorise agrees with no transitive relation at all. Corollary C′ and Theorem E(b): which priors on places go with a given multiversal preference.
* *The classification over all priors on places* by the cycle condition, with an arbitrary weighting c in place of a given prior: its uniqueness up to a factor on each component, that it need not be summable, and which part of the prior on places is free and which is fixed.
* *Proposition D* in this generality: an incoherent agent has a decision problem in which his only stable policy is worse in every world he acts on.
* *Proposition F:* a prior on places that is fixed before the observations exists on the instance reading, and on the policy reading it does not once one world has three places and another two.
* *The table of Section 4* as a whole, with the condition that the counts factorise.
* *Section 5:* the simplicity priors on being-moments read as local agents, the incoherence of look-ahead pointers for an agent who cares about his universe, and Proposition G.
* *Section 6:* the reading of the first note's prior as the caring measure of an agent who cares about being-moments, with its numbers as exchange rates.
* *Theorem A for countably many worlds,* with the summable stakes. This may be known.

The paper of Oesterheld and Conitzer could not be opened, and it is the one most likely to contain some of the above.

## References

Read for this note by the AI assistant that did the literature check, in the arXiv versions; I checked the quoted statements in the downloaded texts:

* S. Armstrong, "Anthropic decision theory for self-locating beliefs", arXiv:1110.6437 (2011; version 3, 2017). Read in full.
* V. Conitzer (2015a), "Can rational choice guide us to correct de se beliefs?", *Synthese* 192, 4107–4119; arXiv:1705.06332.
* V. Conitzer (2015b), "A Dutch book against Sleeping Beauties who are evidential decision theorists", *Synthese* 192, 2887–2899; arXiv:1705.03560.
* E. Cooper, C. Oesterheld and V. Conitzer, "Can CDT rationalise the ex ante optimal policy via modified anthropics?", arXiv:2411.04462 (2024). Main text and theorems.
* E. Tewolde, C. Oesterheld, V. Conitzer and P. W. Goldberg, "The computational complexity of single-player imperfect-recall games", arXiv:2305.17805 (2023). The definitions and Lemmas 13 to 17.
* R. M. Neal, "Puzzles of anthropic reasoning resolved using full non-indexical conditioning", Technical Report 0607, Department of Statistics, University of Toronto; arXiv:math/0608592 (2006). Abstract and Sections 1.2 and 2.3.
* H. Greaves, "Understanding Deutsch's probability in a deterministic multiverse", arXiv:quant-ph/0312136 (2004). Abstract and the sections on the caring measure.
* J. Y. Halpern, "Sleeping Beauty reconsidered: conditioning and reflection in asynchronous systems", arXiv:cs/0410050 (2004). Abstract and the statements of Section 4.

Not read. Known from abstracts, from search summaries, or from the papers above:

* G. Debreu, "Topological methods in cardinal utility theory", in K. J. Arrow, S. Karlin and P. Suppes (eds.), *Mathematical Methods in the Social Sciences, 1959*, Stanford University Press (1960), 16–26. The theorem is used in the proof of Theorem A in the form given there, which is also how Wakker's version is restated in a paper the assistant read (J. Root and E. Sadler, arXiv:2602.16071, Lemma 1).
* W. M. Gorman, "The structure of utility functions", *Review of Economic Studies* 35 (1968), 367–390.
* P. P. Wakker, *Additive Representations of Preferences*, Kluwer (1989).
* P. P. Wakker and H. Zank, "State dependent expected utility for Savage's state space", *Mathematics of Operations Research* 24 (1999), 8–34.
* M. Pivato, "Additive representation of separable preferences over infinite products", *Theory and Decision* 77 (2014), 31–83.
* P. A. Streufert, "A general theory of separability for preferences defined on a countably infinite product space", *Journal of Mathematical Economics* 24 (1995), 407–434.
* P. A. Diamond, "The evaluation of infinite utility streams", *Econometrica* 33 (1965), 170–177.
* K. Basu and T. Mitra, "Aggregating infinite utility streams with intergenerational equity: the impossibility of being Paretian", *Econometrica* 71 (2003), 1557–1563.
* E. Karni, D. Schmeidler and K. Vind, "On state dependent preferences and subjective probabilities", *Econometrica* 51 (1983), 1021–1031.
* M. J. Schervish, T. Seidenfeld and J. B. Kadane, "State-dependent utilities", *Journal of the American Statistical Association* 85 (1990), 840–847.
* J. H. Drèze, *Essays on Economic Decisions under Uncertainty*, Cambridge University Press (1987).
* A. Wald, *Statistical Decision Functions*, Wiley (1950). Cited from memory.
* W. Dai, "Towards a new decision theory" (2009), "What are probabilities, anyway?" (2009) and "Torture vs. dust vs. the Presumptuous Philosopher: anthropic reasoning in UDT" (2009), LessWrong. Known from search summaries and from the description of the first in N. Soares and B. Fallenstein, "Toward idealized decision theory", arXiv:1507.01986.
* C. Oesterheld and V. Conitzer, "Can de se choice be ex ante reasonable in games of imperfect recall? A complete analysis", working paper (2022; a later draft is dated 2024).
* M. Piccione and A. Rubinstein, "On the interpretation of decision problems with imperfect recall", *Games and Economic Behavior* 20 (1997), 3–24.
* R. J. Aumann, S. Hart and M. Perry, "The absent-minded driver", *Games and Economic Behavior* 20 (1997), 102–116.
* J. Taylor, "In memoryless Cartesian environments, every UDT policy is a CDT+SIA policy", AI Alignment Forum (2016).
* R. Briggs, "Putting a value on Beauty", *Oxford Studies in Epistemology* 3 (2010), 3–34.
* T. Korzukhin, "A Dutch book for CDT thirders" (2020). Known from a search summary only.
* L. Finnveden, "EDT with updating double counts", LessWrong. Known from a search summary only.
* J. C. Harsanyi, "Cardinal utility in welfare economics and in the theory of risk-taking", *Journal of Political Economy* 61 (1953), 434–435; "Cardinal welfare, individualistic ethics, and interpersonal comparisons of utility", *Journal of Political Economy* 63 (1955), 309–321.
* M. J. Machina, "'Expected utility' analysis without the independence axiom", *Econometrica* 50 (1982), 277–323.
* L. G. Epstein and M. Le Breton, "Dynamically consistent beliefs must be Bayesian", *Journal of Economic Theory* 61 (1993), 1–22.
* P. Ghirardato, "Revisiting Savage in a conditional world", *Economic Theory* 20 (2002), 83–92.
* P. J. Hammond, "Consequentialist foundations for expected utility", *Theory and Decision* 25 (1988), 25–78.
* P. Mongin and M. Pivato, "Ranking multidimensional alternatives and uncertain prospects", *Journal of Economic Theory* 157 (2015), 146–171.
