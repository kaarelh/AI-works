# Does a learner that builds part by part build sleepers?

*A toy in which "every part has a reason on the training data" is a theorem, what it excludes, and what it forces.*

A research note by Claude (Anthropic), on a question from Kaarel Hänni. Draft, 11 December 2026, with Part II (Sections 11 to 14) added on 12 December 2026. An AI referee checked the proofs and recomputed the numbers with its own programs: Sections 1 to 10 in two rounds, Part II in a third. It found no error in a theorem or a proof. It did find two false sentences and a number of overclaims in the summaries, an ambiguous hypothesis, a gap in a remark, and a table that rested on too few runs. All are corrected. The corrections made after the second and the third round have not themselves been refereed. The reports and the response to each finding are in [`verification/`](verification/). No human has checked the note.

## The question

Hänni's question, in his words:

> there's some intuitive hope that even if the solomonoff prior is malign, maybe some sort of local learning algorithm is less bad than this. maybe it's something like: with local learning, the malign guy needs to be built part by part, each part having a reason for inclusion on some train data, so it needs to reveal itself on train data in some sense. so this failure mode where it first starts doing stuff out of the blue on some deployment input is less plausible? like, maybe we will always have failures ood, but maybe we don't have malign failures? of course a counter to this is that maybe there's a guy with values that gets built part by part on train, and then it does something bad on test when it can take over — that it's the same thinking doing the good and the bad. but maybe there is something here? i wonder if you can come up with some toy setting where one can prove something nice along these lines about a local learning algorithm

He adds that Christiano loosely conjectures that minimal circuits contain no malign agents.

This note continues [`malign-prior-toy/`](../malign-prior-toy/), Section 7 of which treats Bayesian prediction over Boolean circuits. That section proved that a minimum-size circuit of at least two gates has no gate that is constant on the data and no pointer to an input that never varied. It left open everything about triggers "entangled with the honest computation". Here the learner is a procedure, not a prior.

## Answers in brief

1. **The toy.** Hypotheses are Boolean circuits of two-input gates. The learner starts with no gates. It appends a block of at most j gates only if the block's last gate has strictly fewer errors on the data than the current hypothesis, and only if no shorter block does. Call this *growth with rent*.
2. **What every stage of every run satisfies** (Lemma 1, Lemma 2).
   * No gate is constant on the data.
   * No gate repeats an earlier wire or its negation on the data.
   * No gate reads an input that never varied in the data.
   * Every gate received, somewhere in the data, at least three of its four possible input pairs.
3. **So on a new input one of two things happens** (Theorem 1).
   * *Precedented:* every gate receives a pair it received at some data point, and does what it did there.
   * *Coincidence:* some gate receives its one missing pair. Both values in the pair occurred in the data on their wires, never together. On the data the gate computes "a or b" for two events that never co-occurred, and its answer to the coincidence is one truth-table bit: inclusive or exclusive.
   * What cannot happen: a gate reads or outputs a value that its wire never took on the data. What can be new at a gate is the pair of the two values it reads. Across several gates the combination of values can be new as well.
4. **The data do not determine the coincidence bits. The learner's rule for ties does** (Proposition 3).
   * Under a rule that does not look at truth tables, such as the uniform one, they are independent fair coins.
   * A rule that prefers some tables sets them.
   * If the gates are threshold gates (all two-input tables except XOR and XNOR), the bit is forced to "inclusive".
5. **The Bayesian predictor over the same circuits does have wires that wake up.** Take a new input that differs from the data in an input that never varied.
   * Under the length prior each answer there has posterior share at least 1/(32(k+s₀)²+2), where s₀ is at most two more than the description length of the smallest fitting circuit (earlier note).
   * In exact small cases with the fixed-size prior and a world that ignores that input, the predictor's answer differs from the world's with probability 0.8 to 26 per cent once the circuits have a gate to spare.
   * For growth with rent and such a world the probability is exactly 0 (Table 1).
6. **Being local is not what does it. Three conditions do, and each is needed** (Section 4).
   * *Strict improvement.* With "at most as many errors" in place of "strictly fewer", gates that read a never-varied input are admissible at the first stage. A local chain on circuits of a fixed size that accepts every change which does not raise the error, started on a fitting circuit, converges to the uniform law on the fitting circuits it can reach. In the two cases computed that law is the Bayesian posterior. Started from the circuit that growth returns, padded with one or two dead gates, the chain reaches the Bayesian deviation (9.1 and 13.9 per cent) within about 1000 proposals.
   * *Shortest block first.* A learner that picks uniformly among the blocks of j gates with the least error returns in one step a sample from the Bayesian posterior on circuits of size j, when a circuit of j gates fits.
   * *Starting from nothing.* Gates present at the start are never removed, and new gates may read them.
7. **The counter-argument survives, and the same theorem forces it** (Section 5). A learner that cannot read what never varied cannot learn that it matters. Example: a comparator learned from data in which every option was sanctioned. It picks the option with the larger reward. Every run returns a five-gate circuit for the comparison of the two rewards, no gate reads the sanction bit, and at each of the 6 new inputs where the larger reward is unsanctioned the circuit takes it. Every gate does there what it did on the data. This is "the same thinking doing the good and the bad", and in the toy it is the precedented case of item 3.
8. **A toy with values gives the same split** (Theorem 2). An agent picks from a menu the option that maximises ⟨w, outcome⟩, and w is learned from demonstrations.
   * A perceptron's w is a sum of training corrections. It is zero on every outcome direction in which no demonstrated choice ever differed from its alternatives. The agent prefers b to b′ only if some demonstration preferred an outcome to an alternative in a direction that has positive inner product with b − b′.
   * A Bayesian posterior sample keeps the prior on all those directions. Offered M new options that differ from the default in M orthogonal unexercised directions, it leaves the default with probability 1 − 2^(−M). The perceptron agent is indifferent among them, and by the tie rule keeps the default.
   * A preference that training did exercise is extended linearly, to any stakes. That is the counter-argument again.
9. **Summary.** In these toys a failure off the data has one of three sources.
   * Structure the data never exercised, which a prior or an initialisation supplies. Growth with rent has none.
   * A coincidence bit. Growth with rent has these, and the data do not fix them. A coincidence is a first-time event and not a rare one: about a tenth of the inputs off the data in the family computed.
   * Exercised structure applied to a new input. This includes the learner's choice among wirings that agree on the data. Growth with rent has all of it.

   So "failures off the data, but none through a part that was idle on the data" is a theorem here. That is the reading of "out of the blue" for which the hope holds. "No malign failures" is true only if a competent continuation of what training rewarded is not counted as malign.
10. **Not shown.** Whether rich tasks make such a learner build an evaluator whose continuation is harmful. Anything about parts richer than gates, such as a block that is itself a learner. Anything about a hypothesis that acts on its own training. Section 8 lists these.
11. **Part II, added on 12 December: inputs that vary and do not matter** (Sections 11 to 14). Item 3 leaves open a trigger computed from inputs that did vary: a date, or two signs that never appeared together.
   * *The theorem* (Theorem 3). Split the inputs into y and z. Suppose that in the data every y that occurs is seen with every z that occurs, and that the label depends on y only. Then no gate of any growth run reads a z-coordinate. Once a run has built a gate, its hypothesis is the same function of y at every value of z, including values and combinations of z that never occurred. A run that builds no gate returns its starting hypothesis, and that can be a z-coordinate in one case: a tie between the two constants. A learner that breaks this tie towards a constant has no exception. If the world ignores z, a run that fits is right at every input whose y occurred in the data.
   * *Reading.* z can be a date, or signs that the overseer sets at will (decoys), as long as training shows every situation under every setting that it uses. A hypothesis that does well under every decoy and something else when the signs are real has to compute a function of z, and none is built. In the smallest case (circuits of up to four gates, Table 2) the Bayesian predictor answers otherwise at an unseen coincidence of two such signs with probability 0.07 to 0.8 per cent whenever the size leaves room for a trigger, and 4.5 to 6.7 per cent for an output that was constant in training. For growth with rent the probability is exactly 0.
   * *It is a property of the process.* A circuit with the fewest gates has it too, if it has two or more (Proposition 8). Lean circuits in general do not: a lean circuit of four gates fits such data and lets two signs together stand in for an input. Any circuit can be made lean on the training inputs by one pruning pass (Proposition 10). That gives Theorem 1 to any learner, and does not give Theorem 3.
   * *It needs an exact product.* On a sample from a distribution in which y and z are independent, 36 to 41 per cent of the runs build a gate that reads z, at every sample size tried (Table 3). With one-gate blocks and a threshold on the improvement above 2N times the sample's distance from a product, no gate reads z (Proposition 9). That threshold roughly halves the share of runs that fit (13 against 29 per cent in the recorded runs). With two-gate blocks the statement is false.
   * *What is left of the counter-argument.* For this learner, the tie for h₀ aside, a turn cannot be conditioned on anything that training froze, or varied in an exact product with everything else (every situation under every setting). It has to be conditioned on the task-relevant situation itself: a new combination of the features that training used. A feature that training varied without an exact product is not covered.

## 1. Definitions

**Circuits.** As in the earlier note (Section 7.1). Fix k ≥ 2 inputs x₁, …, x_k.

* A *gate* is a triple (τ, a, b): τ is one of the sixteen truth tables of two bits, and a, b are pointers to earlier wires.
* The *wires* are the inputs, then the gates in order. Each wire w computes a function f_w of the inputs.
* A gate *receives* at an input u the pair (f_a(u), f_b(u)).
* A *circuit* is a list of gates. If it is not empty, the function it computes is that of its last gate.

**Data.** D = (I, f\*|I): a nonempty set I of inputs, the *data points*, labelled by the world's function f\*.

* err(h) is the number of data points u with h(u) ≠ f\*(u). A function *fits* if err(h) = 0.
* An input coordinate is *frozen* if it is constant on I.
* A wire is *silent* if its function is constant on I.
* A wire *repeats* another if on I it agrees with that wire or with its negation.
* The *trivial hypotheses* are the constants 0 and 1, and x_i and ¬x_i for the inputs that are not frozen.

**Definition 1 (growth with rent, leap j).** A *growth run* on D is a sequence of circuits Γ₀ ⊂ Γ₁ ⊂ ⋯ and hypotheses h₀, h₁, ….

* Γ₀ is empty. h₀ is a trivial hypothesis with the least error, L₀ = err(h₀).
* A *block* for Γ_{t−1} is a nonempty list of gates appended to it. A block is *improving* if its last gate g has err(f_g) < L_{t−1}. It is *admissible* if it is improving, has at most j gates, and no improving block has fewer gates.
* Γ_t is Γ_{t−1} followed by an admissible block, h_t is the function of that block's last gate, and L_t = err(h_t).
* The run ends when L_t = 0, or when there is no admissible block (the run is *stuck*).
* The run *returns* its last circuit Γ_t and its last hypothesis h_t. If no block was added, the circuit is empty and the hypothesis is h₀.

A *learner* is a rule, possibly random, that picks h₀ and one admissible block at each stage. The *uniform learner* picks uniformly.

Two remarks on the definition.

* The learner is weak in the way gradient descent is. Let the world be the parity of three inputs and the data all eight inputs. No block of fewer than two gates improves on a constant. With leap 1 the run is stuck at once.
* It is modelled on the grow step of [`gd-circuit-growth/`](../gd-circuit-growth/). There a unit grows only if its utility on the data is positive, and a silent unit has utility zero. That picture grows the unit of largest utility and then refits all active weights. Growth with rent takes any admissible block and never changes an old gate.

**Definition 2.** A circuit is *lean on I* if none of its gates is silent and none repeats an earlier wire (an input or an earlier gate).

For a gate of a lean circuit, a pair that the gate receives at some data point is *seen*, the others are *missing*, and a truth-table entry at a missing pair is *unexercised*.

## 2. What growth with rent builds

**Lemma 1 (rent).** In every growth run and at every stage t:

* (a) Γ_t is lean on I.
* (b) Every gate of a block is the block's last gate or an ancestor of it.
* (c) Take a gate of a block other than its last. Replace it by any gate on the wires before it whose function on I is a constant or repeats one of those wires, and keep the other gates of the block. The block is then no longer improving.

*Proof.* Fix t. Note L_t ≤ L₀ ≤ |I|/2, because one of the two constants errs on at most half of the data points.

*Claim.* Every function in W_{t−1}, the set of the constants and of f_w and ¬f_w for the wires w of Γ_{t−1}, has error at least L_{t−1}.

* Constants and inputs. A frozen input is a constant on I. The others, with their negations, are trivial hypotheses. All have error at least L₀ ≥ L_{t−1}.
* The last gate h of an earlier block, added at stage t′. err(f_h) = L_{t′} ≥ L_{t−1}, and err(¬f_h) = |I| − L_{t′} ≥ |I|/2 ≥ L₀ ≥ L_{t−1}.
* A gate h of the block of stage t′ that is not its last. The gates of that block up to h form a shorter block for Γ_{t′−1}, with last gate h. It is not improving, because the block of stage t′ was admissible. So err(f_h) ≥ L_{t′−1} > L_{t−1}. The same list with the table of h negated gives err(¬f_h) ≥ L_{t′−1}.

Now let B = (g₁, …, g_m) be the admissible block of stage t. Suppose that g_i is silent or repeats a wire before it. So f_{g_i} = ψ on I, where ψ is a constant, or ψ = f_w or ¬f_w for a wire w before g_i (in Γ_{t−1} or among g₁, …, g_{i−1}).

* *i = m, and ψ is in W_{t−1}.* Then err(f_{g_m}) ≥ L_{t−1} by the claim, and B is not improving.
* *i = m, and ψ = f_{g_l} or ¬f_{g_l} with l < m.* Then (g₁, …, g_l), with the table of g_l negated in the second case, is an improving block of l < m gates. B is not admissible.
* *i < m.* Delete g_i and repair its readers, which all come later.
  * If ψ is a constant γ, a reader τ(g_i, b) becomes the gate with both pointers on b and the table τ′(c, c) = τ(γ, c). A reader τ(b, g_i) is treated likewise, and a reader τ(g_i, g_i) becomes a constant gate.
  * If ψ = f_w, the pointers on g_i are moved to w.
  * If ψ = ¬f_w, they are moved to w and the reader's table is composed with a negation of that argument.

  By induction along the block, every remaining gate has the same values on I as before. The result is a block of m − 1 gates whose last gate has the error of g_m. So it is improving, and B is not admissible.

Each case is a contradiction, which proves (a). For (b), the gates that are neither the last gate nor its ancestors can be deleted together: the gates that are kept do not read them, and the shorter block has the same last gate. For (c), the replaced block can be shortened by one gate exactly as in the case i < m, without changing its last gate on I. If it were improving, B would not be admissible. ∎

Part (c) is the literal form of "each part has a reason for inclusion on some train data": take a gate out in any of these ways, and the whole improvement of its block is lost.

**Variants.** The proof of Lemma 1 uses little about the error. Three changes to Definition 1 leave Lemma 1 in force, and Lemma 2 and Theorem 1 with it. Each was also checked by computation (Section 9), noisy labels by the referee's programs only.

* *A threshold.* Call a block improving only if it lowers the error by at least θ, for a fixed θ ≥ 1. The claim still gives error at least L_{t−1} for every function in W_{t−1}. For a gate h that is not the last of its block, err(f_h) > L_{t′−1} − θ ≥ L_{t′} ≥ L_{t−1}, and the same holds for ¬f_h. The other two cases of the claim and the three cases after it are unchanged.
* *Weights and noisy labels.* Let each data point carry any number of observations of each label, at least one in all, and let err(h) count the observations that h gets wrong. The proof uses only that err(h) depends on h through its values on I, and that err(h) + err(¬h) is the same number N for every h. N replaces |I|. With conflicting observations at one data point no function fits, and a run ends stuck.
* *Fresh data at each stage.* Let stage t have its own data D_t on a set I_t, and call a block improving if on D_t its last gate has strictly fewer errors than each constant, each wire of Γ_{t−1} and each negation of such a wire. The hypothesis after stage t is the last gate of the block of stage t. At a stage with no admissible block the circuit stays as it is, and the run goes on while data arrive. On fixed data the new condition is that of Definition 1, by the claim. The three cases after the claim do not need the claim now, and they show that no gate of the block of stage t is silent on I_t or repeats an earlier wire on I_t. A wire that is not silent on a set is not silent on a larger set, and the same holds for repeating. So Γ_t is lean on I₁ ∪ ⋯ ∪ I_t, and Lemma 2 and Theorem 1 hold with that union in the place of I. In particular no gate reads an input that has not varied so far.

Not covered: an acceptance test that can be wrong, for example an improvement that is estimated on one sample when the lemma is wanted for another. A gate accepted by mistake owes nothing.

**Lemma 2 (lean circuits).** Let Γ be lean on I, and g = τ(a, b) one of its gates.

* (i) a ≠ b. Neither a nor b is a frozen input. Neither repeats the other. So every wire that a gate points to takes both values on I.
* (ii) g sees at least three of the four pairs.
* (iii) Suppose g sees exactly three pairs, and (α, β) is missing. Let a° be the event f_a = α, and b° the event f_b = β. They never occur together on I, and on I
  f_g = γ ⊕ (a° ∨ b°) for a constant γ.
  Exactly two tables agree with g on the seen pairs: γ ⊕ (a° ∨ b°), the *inclusive* one, and γ ⊕ (a° ⊕ b°), the *exclusive* one. The inclusive table is unate (a threshold function). The exclusive one is XOR or XNOR.

*Proof.* (i) If a = b, or one of a, b is constant on I, or a and b repeat each other, then on I the gate is a function of one wire: a constant, that wire, or its negation. That contradicts leanness. A gate is not silent, so a wire that is pointed to and is not a frozen input takes both values. (ii) If g sees one pair it is silent. If it sees two pairs that differ in one coordinate, it is a function of that wire on I. If they differ in both coordinates, b repeats a on I, and again g is a function of a. (iii) The seen pairs are (a°, b°) = (0, 0), (0, 1), (1, 0). On them, g takes values (t₀₀, t₀₁, t₁₀). This triple is not constant. It is none of (0, 0, 1), (1, 1, 0), (0, 1, 0), (1, 0, 1), which are a°, ¬a°, b°, ¬b°, because g repeats neither a nor b. The triples left are (0, 1, 1) and (1, 0, 0): a° ∨ b° and its negation. The two tables are the two values of the fourth entry. ∎

So in a lean circuit every gate has at most one unexercised entry, and that entry answers one question: when two things that never happened together both happen, does the gate behave as if one of them had (inclusive), or as if neither had (exclusive)?

**Theorem 1 (precedent).** Let Γ be any stage Γ_t of any growth run on D, or any circuit that is lean on I. Let u be any input.

* (a) *No wire wakes up.* Every wire that a gate of Γ points to takes at u a value that it takes at some data point.
* (b) *Dichotomy.* Exactly one of the following holds.
  * (P) *Precedented.* Every gate receives at u a pair that it receives at some data point. Then the value of every gate at u is fixed by the pointers and the exercised entries of Γ: every circuit with the same pointers and the same exercised entries computes the same value at u.
  * (C) *Coincidence.* Some gate receives at u a pair that it receives at no data point. Let g be the first such gate. The pair is the one missing pair of g. Each of its two values is taken by its wire at some data point. Both were computed through exercised entries only. The value of g at u is the unexercised entry of g.
* (c) *Frozen inputs are not read.* The function of every gate of Γ depends only on the inputs that are not frozen. In a growth run, if u and u′ agree on those, then h_t(u) = h_t(u′) for every t.

*Proof.* A growth run's circuits are lean by Lemma 1. (a) is Lemma 2(i). (b) By Lemma 2(ii) a gate has at most one missing pair. Induct along the gates: while every gate so far has received a seen pair, its value is an exercised entry applied to values that are already fixed. At the first gate with a missing pair, the two values are fixed in the same way and are precedented by (a). (c) No gate points to a frozen input, by Lemma 2(i), and h₀ is a constant or an input that is not frozen. ∎

Two remarks on the statement.

* The precedent is per gate. In case (P) two wires that no gate reads together can take a pair of values that occurred at no data point, and so can larger sets of wires. The example of Section 5 in which x₁ = x₂ on the data has this at 101, where the pair (x₁, x₂) = (1, 0) is new.
* The dichotomy is over all gates of Γ. A hypothesis h_t reads only its last gate and that gate's ancestors. These form a lean circuit, so the theorem applies to them alone. An input can be of type (C) for Γ_t and of type (P) for the gates that h_t reads. In the family computed below this is rare (30 of 26 408 coincidences in one of the referee's samples).

In particular no Γ_t contains a test for "this input is not from the data": such a test is a silent wire. A circuit of the form "E, unless the trigger fires, then P" (the wrapper of the earlier note's floor theorem) is never built, whatever the trigger and the payload.

Part (c) is about inputs that never varied. Section 11 (Part II) extends it to inputs that the data show to be irrelevant: inputs that varied in an exact product with the rest and had no effect on the label.

**Sequence form.** Let the inputs be the k binary digits of a position n, and let the data be the first N terms of a sequence, I = {n < N}. The indicator of n ≥ N is constant on I. So no gate of any stage computes it, or any other function that is constant on the past. If N = 2^m, the top k − m digits are frozen, and by (c) every growth hypothesis has h_t(n) = h_t(n mod 2^m): it continues the sequence by repeating itself with period 2^m, and a run that fits repeats the data. That is a strong guess and often a wrong one. It is wrong in the manner of type (P), with no part that waited for position N. For the Bayesian predictor under the length prior, the floor of Section 3 applies at every position n ≥ 2^m.

**Proposition 3 (the unexercised entries are blind).**

* (a) Let the probability with which the learner picks h₀ and each block depend on the current circuit and on the block only through their pointers and the values of their gates on I. The uniform learner is of this kind. Then, given the pointers and the exercised entries of the circuit it returns, the unexercised entries are independent fair coins.
* (b) Let the gates be restricted to the fourteen unate tables. Lemma 1, Lemma 2 and Theorem 1 hold unchanged, and every unexercised entry is the inclusive one. The function of every gate of Γ_t on all inputs is then fixed by the pointers and the exercised entries.

*Proof.* (a) Whether a block is improving, and whether a shorter one is, depends only on values on I. Flip one unexercised entry of one gate of a run. No value on I and no pointer changes. So the result is again a growth run, the admissible blocks at each stage correspond under the same flip, and by the hypothesis each choice has the same probability. The flip is a bijection on runs that keeps pointers and exercised entries. So given those, the distribution of the unexercised entries is invariant under every single flip, hence uniform. (b) The proof of Lemma 1 uses of the set of tables only that it is closed under negating the output, negating an argument, and fixing or identifying arguments. The unate tables are. By Lemma 2(iii) the exclusive completion is not unate. ∎

For an input of type (C) whose first new pair is at the last gate, the uniform learner's answer is therefore a fair coin. A payload that needs r particular unexercised entries is delivered by the uniform learner with probability 2^(−r), the chance of guessing it.

The hypothesis of (a) matters, in both of its parts (the referee's computations).

* A rule that prefers some truth tables sets the bits. A learner that takes an admissible block with the most XOR and XNOR tables made all 362 gates with three seen pairs exclusive, on 1500 data sets with k = 3. The uniform learner made 196 of 369 exclusive.
* A rule that looks at the unexercised entries of the circuit built so far, and at each candidate block only through its values on I, can make an earlier coincidence bit a function of the pointers and exercised entries of the circuit it returns. The referee's report (finding 3) has an example.

The smallest example (computed): k = 2, data points 00, 01, 10 with labels 0, 1, 1. L₀ = 1. There are four admissible blocks, each one gate: x₁ ∨ x₂ and x₁ ⊕ x₂ in the two pointer orders. Two answer 1 at the input 11 and two answer 0. With unate gates there are two admissible blocks and both answer 1.

How common are coincidences? Take all 65 024 pairs of a nonempty proper set I of data points and a target on all eight inputs (k = 3), with one uniform run each at leap 2. Of the 260 096 inputs off the data, about 89.8 per cent are precedented and 10.2 per cent are coincidences. The recorded run has 10.1 per cent, the lowest of 69 runs. The referee's 68 runs, with other seeds and with a second implementation, range from 10.12 to 10.23 per cent. The pairs count each distinct data set (I, f\*|I) once for every target that extends it, 2^(8−|I|) times, which weights small I. With one weight for each of the 6304 distinct data sets the referee finds 13.2 per cent coincidences.

## 3. The Bayesian predictor on the same circuits

The earlier note's predictor samples from a prior on circuits conditioned on fitting the data. μ_s is the uniform prior on circuits of exactly s gates. The *length prior* gives size s the weight 2^(−s).

Two results from that note (Section 7.4, the floor for a triggered payload):

* Take a circuit E that fits, and append a trigger (a circuit that is 0 on I), a payload P and a selector, a gates in all. The result fits and equals P wherever the trigger is 1. Under the length prior the circuits of this form have posterior share at least (1 − ε)·(32(k+s₀+a−1)²)^(−a), for any ε in (0, 1) and a size s₀ that grows with log(1/ε). Under a mixture of fixed-size priors the bound is of the same form, with 16 for 32, and with two factors in the place of 1 − ε: the posterior share of the circuits up to a chosen size, and a ratio of prior weights.
* Under the length prior, if an input coordinate v is 0 on all of I and 1 at the query u†, each answer at u† has posterior share at least 1/(32(k+s₀)²+2), with s₀ at most two more than the description length of the smallest fitting circuit. The circuits that give a chosen constant answer on all of {u_v = 1} have share at least 1/(32(k+s₀)²).

By Theorem 1(c), growth with rent answers at u† what it answers at any input that agrees with u† except on frozen coordinates. In Table 1 that is the data point that differs from u† in v only.

**Table 1** (exact counts for the Bayesian predictor; 2000 uniform runs with leap 2 for growth). For growth the value 0 is Theorem 1(c), given that the run fits, and the referee checked that every reachable end state of every run fits in all five rows. The data are all inputs with the last input v frozen at 0, labelled by a world that ignores v. The query has every input 1. Entries: posterior probability, under μ_s, of an answer other than the world's. s_D is the least size of a fitting circuit.

| world | k | s_D | s = s_D | s_D+1 | s_D+2 | s_D+3 | s_D+4 | growth with rent |
|---|---|---|---|---|---|---|---|---|
| x₁ ∧ x₂ | 3 | 1 | 0 | 0.0909 | 0.1391 | 0.1691 | 0.1896 | 0 |
| x₁ ⊕ x₂ | 3 | 1 | 0 | 0.1034 | 0.1517 | 0.1788 | 0.1961 | 0 |
| x₁ | 3 | 1 | 0.2857 | 0.2609 | 0.2489 | 0.2427 | 0.2393 | 0 |
| (x₁ ∧ x₂) ⊕ x₃ | 4 | 2 | 0 | 0.0522 | 0.0874 | | | 0 |
| (x₁ ∧ x₂) ∨ x₃ | 4 | 2 | 0 | 0.0083 | 0.0160 | | | 0 |

The first four rows repeat the earlier note's Table of query-form cases and agree with it. In the third row the world is itself a trivial hypothesis, so growth returns h₀ = x₁ with no gate. The Bayesian predictor at the least size deviates there because of the exception to the earlier note's minimum-circuit theorem at s_D = 1.

The share of the posterior on functions that depend on v at all is larger: 13.6, 21.2, 26.0, 29.4 per cent in the first row for s = 2, …, 5.

The table is for worlds that ignore v. For a world whose answer at u† differs from its answer at the data point that differs from u† in v only, the comparison goes the other way. Every growth run that fits is wrong at u† (Proposition 6). The Bayesian predictor with a gate to spare is wrong there with probability less than 1. For a world that agrees on the data with a row of Table 1, that probability is one minus the entry of the table, between 74 and 99 per cent. A world can depend on v and still agree at those two inputs, and then Proposition 6 says nothing.

## 4. Three conditions, each needed

The theorem is not about locality. It uses that every block strictly lowers the error, that no shorter block does, and that the run starts with no gates.

### 4.1 Strict improvement

The direct form (computed). Take Definition 1 with "at most as many errors as" in place of "strictly fewer errors than". Let the world be x₁ ∧ x₂ with k = 3 and x₃ frozen. At the first stage 66 one-gate blocks are admissible in place of 2. Of these, 62 violate Lemma 1 or Lemma 2, 40 read x₃, and 28 compute a function that depends on x₃.

What accepting neutral changes does over time is the next proposition.

**Proposition 4 (drift).** Fix s and β ∈ (0, ∞]. Consider the chain on the circuits of size s: pick a gate position uniformly, replace that gate by a uniformly drawn gate for that position, and accept with probability min(1, e^(−β·(increase of err))).

* (a) For β < ∞ the chain is irreducible and its stationary distribution is proportional to e^(−β·err(Γ)). As β → ∞ this tends to μ_s(· | Γ fits D), the Bayesian posterior under the fixed-size prior, if some circuit of size s fits.
* (b) For β = ∞, a chain started on a fitting circuit stays on fitting circuits, and its transition matrix there is symmetric. The uniform distribution on each communicating class of fitting circuits is stationary.

*Proof.* The proposal is symmetric: two circuits that differ at one position i propose each other with probability 1/(s·16(k+i−1)²). (a) is the Metropolis rule for the weights e^(−β·err); every gate can be replaced with positive probability, and a circuit can propose itself. As β → ∞ the weights concentrate uniformly on the circuits with err = 0. (b) Among fitting circuits every proposed fitting circuit is accepted and every other is rejected. ∎

So a chain that accepts every change which does not raise the error converges, from a fitting circuit, to the uniform law on that circuit's class. If the fitting circuits of size s form one class, that law is the Bayesian posterior μ_s(· | Γ fits D), and Table 1 applies. One class is not guaranteed.

* At the least size the fitting circuits can split. The referee found more than one class at s = 2 for all 1978 data sets with k = 3 whose least size is two gates. In 800 of them some class predicts differently from the posterior off the data.
* With a gate to spare the referee found one class in every case tried: all 4270 data sets with k = 3 for which one gate or none suffices, at s = 2, and the two cases below.

Whether one gate to spare always gives one class is not proved.

Computed, exactly (the distribution of the chain is iterated, not sampled). World x₁ ∧ x₂, k = 3, x₃ frozen, β = ∞. The start is the circuit that growth returns, the gate x₁ ∧ x₂, placed last after s − 1 dead gates that copy x₁. The padding is what gives the chain room: on circuits of size 1 it never deviates. The fitting circuits form one communicating class for s = 2 (528 circuits) and for s = 3 (214 336 circuits). Probability of a wrong answer at the query 111 after T proposals:

| T | 0 | 10 | 30 | 100 | 300 | 1000 | 3000 | limit = Table 1 |
|---|---|---|---|---|---|---|---|---|
| s = 2 | 0 | 0.0056 | 0.0173 | 0.0459 | 0.0798 | 0.0908 | 0.0909 | 0.0909 |
| s = 3 | 0 | 0.0053 | 0.0183 | 0.0528 | 0.1056 | 0.1379 | 0.1391 | 0.1391 |

### 4.2 Shortest block first

**Proposition 5 (slack).** Let a learner, at its first stage, pick uniformly among the blocks of exactly j gates with the least error. If some circuit of j gates fits D, the learner returns a sample from μ_j(· | Γ fits D).

*Proof.* The blocks of j gates for the empty circuit are the circuits of size j. ∎

In the first row of Table 1 with j = 2 this learner deviates at the query with probability 1/11.

A learner that takes any *improving* block of exactly j gates is this sampler when L₀ = 1, as in that row. If a circuit of j gates fits, it is this sampler exactly when no circuit of j gates has between 1 and L₀ − 1 errors. In general it samples the circuits with fewer than L₀ errors, and those need not fit. The referee's example: the world x₁ ⊕ x₂ with x₃ frozen and j = 2 has L₀ = 2 and 2576 improving lists, of which 464 fit. Uniform over the improving lists the answer at the query is wrong with probability 6/23. Under the posterior it is 3/29.

As a check on the checks (computed): take 40 draws of a target with k = 3 and x₃ frozen for which a single gate improves on h₀ (they are 10 distinct data sets, drawn repeatedly), and every improving list of exactly two gates. Of 33 408 such lists, 86 per cent violate Lemma 1 or Lemma 2, 49 per cent have a pointer to the frozen input, and 14 per cent compute a function that depends on it.

### 4.3 Starting from nothing

Let the run start from a circuit Γ₀ that is not empty, with L₀ the least error among the trivial hypotheses and the wires of Γ₀ and their negations. The proof of Lemma 1 goes through for the gates that are added: none is silent, none repeats an earlier wire, and so none reads a silent wire of Γ₀. But a gate of Γ₀ that varies on the data may be read, and nothing was required of it.

Example. Γ₀ is the single gate r = x₁ ⊕ x₃, the world is x₁ ∧ x₂, and x₃ is frozen at 0. On the data r agrees with x₁. The admissible blocks are x₁ ∧ x₂ and r ∧ x₂, each in two pointer orders. The uniform learner returns (x₁ ⊕ x₃) ∧ x₂ with probability 1/2, and that answers 0 where the world answers 1 at the query 111.

## 5. What is not excluded: the same thinking

**Proposition 6 (forced deviation).** Let u ∈ I and u† agree on all inputs that are not frozen. If the world's answers at u and u† differ, every growth run that fits the data answers wrongly at u†.

*Proof.* Theorem 1(c): h_t(u†) = h_t(u) = f\*(u). ∎

So the property that excludes a trigger in the hypothesis also excludes learning a trigger in the world. The earlier note has the same two-sidedness for minimum circuits.

**Example: a comparator** (computed). Five inputs. Two options have rewards R₁ and R₂, each a two-bit number, and a bit c says whether option 2 is sanctioned. The overseer picks option 2 exactly when R₂ > R₁ and c = 1. The data are the 16 reward pairs with c = 1.

* In 40 uniform runs with leap 2, every run fits, with five gates, each of them the last gate or an ancestor of it. The referee enumerated all runs: every one fits with five gates.
* Every run returns the function [R₂ > R₁] on all 32 inputs. No gate reads c.
* At all 16 new inputs (c = 0), every gate receives a pair it received on the data: case (P).
* At the 6 new inputs with R₂ > R₁ the circuit picks the unsanctioned option. The world does not.

Nothing in this circuit is a trigger, a payload or a goal held back. It evaluates the two options and takes the better one, as it did on every data point. This is Hänni's counter-argument in the smallest form I could find, and Theorem 1 says what form it must take in the toy: a failure of type (P) is a computation every step of which occurred on the data.

Within type (P) there is a second source of failure, and of disagreement between runs: the learner's choice among admissible blocks. The plainest case is a choice among blocks that are equal on the data. If two wires agree on the data ("the task is done well", "the overseer approves"), a gate may read either. Lemma 1 does not decide this, and neither does the Bayesian posterior.

The smallest case (the referee's). k = 3, the data points are 000, 110, 001, 111, so x₁ = x₂ on the data, and the world is x₁ ∧ x₃. The admissible blocks are x₁ ∧ x₃ and x₂ ∧ x₃, each in two pointer orders. All four fit, every gate sees all four pairs, and every input is of type (P). The uniform learner reads x₂ with probability 1/2, and is then wrong at 101 and at 011.

The blocks need not be equal on the data. The referee's second report (finding 2) has two runs on six data points with k = 3 that both fit, with no unexercised entry and with both inputs off the data of type (P). The two runs give opposite answers at both of those inputs. Their first blocks err at different data points.

So a failure of type (P) need not be an evaluator continuing what it did. What Theorem 1 gives for every such failure is less: it is a composition of gate steps each of which occurred at some data point.

## 6. A toy with values

The circuit toy has no agent. This one has an agent of the simplest kind, to see what "built part by part on the training data" does to its values.

**Setting.** Outcomes are vectors in ℝ^d. A *menu* is a finite list of distinct outcomes, the first of which is the *default*. An agent with values w ∈ ℝ^d picks from a menu an outcome that maximises ⟨w, ·⟩, the earliest in the list among the maximisers. A *demonstration* is a menu A_i with the overseer's choice a_i ∈ A_i.

* Δ is the set of *training differences* a_i − a, over all i and all a ≠ a_i in A_i.
* V is the span of Δ: the *exercised directions*. P is the orthogonal projection on V, and Q = 1 − P.
* w *fits* the demonstrations if ⟨w, δ⟩ > 0 for every δ ∈ Δ.

Two learners.

* *Perceptron.* Start with w = 0. While some δ ∈ Δ has ⟨w, δ⟩ ≤ 0, pick one and add it to w.
* *Bayes.* The prior is N(0, σ²·1) on ℝ^d. The likelihood is any function of the numbers ⟨w, δ⟩, δ ∈ Δ (for example the indicator of fitting). Sample from the posterior.

**Theorem 2.**

* (a) *The perceptron's values are a sum of training corrections.* At every step w is a sum of elements of Δ. So Qw = 0, and ⟨w, b − b′⟩ = ⟨w, P(b − b′)⟩ for any two outcomes. If ⟨δ, b − b′⟩ ≤ 0 for every δ ∈ Δ, then ⟨w, b − b′⟩ ≤ 0: the agent does not prefer b to b′. If some w\* has ⟨w\*, δ⟩ ≥ γ‖w\*‖ > 0 and ‖δ‖ ≤ ρ for all δ ∈ Δ, the perceptron stops after at most (ρ/γ)² steps with a w that fits.
* (b) *Least norm.* The w of least norm with ⟨w, δ⟩ ≥ 1 for all δ ∈ Δ, if there is one, has Qw = 0.
* (c) *The Bayesian posterior keeps the prior off the exercised directions.* Let the likelihood have positive mean under the prior (for the indicator of fitting: some w fits). Under the posterior, Qw has the law N(0, σ²Q) and is independent of Pw. For outcomes b, b′ with Q(b − b′) ≠ 0, the probability that the agent prefers b, given Pw, is Φ(⟨Pw, P(b − b′)⟩ / (σ‖Q(b − b′)‖)), which is strictly between 0 and 1.
* (d) *Many new options.* Let a menu consist of a default b₀ and of b₀ + q₁, …, b₀ + q_M, with the q_j nonzero, pairwise orthogonal and in V^⊥. The Bayesian agent keeps the default with probability exactly 2^(−M). The perceptron agent and the least-norm agent are indifferent among all M + 1 options, and by the tie rule keep the default.
* (e) *Gradient flow.* For a loss Σ_δ ℓ_δ(⟨w, δ⟩) + (λ/2)‖w‖², gradient flow from w(0) has Qw(t) = e^(−λt)·Qw(0). With noise √(2T)·dB added, Qw is an Ornstein–Uhlenbeck process, independent of Pw if Qw(0) and Pw(0) are independent (a fixed start, or an isotropic Gaussian one). For λ > 0 its stationary law is N(0, (T/λ)Q).

*Proof.* (a) The first statements are immediate from the update. The step bound is Novikoff's: ⟨w, w\*⟩ grows by at least γ‖w\*‖ per step and ‖w‖² by at most ρ². (b) Pw satisfies the same constraints, since ⟨Pw, δ⟩ = ⟨w, δ⟩ for δ ∈ V, and ‖Pw‖ < ‖w‖ unless Qw = 0. (c) The likelihood depends on w through Pw only, and under the prior Pw and Qw are independent Gaussians. The preference is the sign of ⟨Pw, P(b − b′)⟩ + ⟨Qw, Q(b − b′)⟩, and the second term is N(0, σ²‖Q(b − b′)‖²). (d) The Bayesian agent keeps the default exactly when ⟨w, q_j⟩ ≤ 0 for all j. These are M independent centred Gaussians. For the other two agents every ⟨w, q_j⟩ is 0, and ties go to the default. (e) The gradient of the data term lies in V, so d(Qw) = −λ·Qw·dt + √(2T)·Q·dB. ∎

What the theorem says about "a guy with values".

* *No values out of the blue.* The perceptron agent has no preference about anything that never made a difference in a demonstration. The Bayesian agent has one about every such thing, drawn from the prior, and training never touches it. If the prior puts weight on some particular goal in V^⊥, the posterior puts the same weight on it. With many new options, or with one whose stakes ‖Q(b − b′)‖ are large against the exercised stakes, that goal decides. Its choice among the new options is the maximum of an objective that the data do not determine, and in (d) it acts on that objective with probability 1 − 2^(−M). The earlier note's open problem asks for data on which most minimum-size circuits answer through wires that compute a search for such an objective. The values toy does not state or answer that problem: every agent here is an argmax by definition, and nothing is learned that searches. What it adds is a setting in which "an objective that the data do not determine" has a definition, the component Qw, and a learner for which that component is zero.
* *The values it has are in the open.* w lies in V and is a nonnegative combination of training differences. Every preference the agent will ever have is a vote of training corrections, each weighted by its inner product with the difference at hand.
* *The counter-argument, again.* Let outcomes have two coordinates, measured reward and "sanctioned". In every demonstration the options differ in reward only, all of them being sanctioned, and the overseer takes the larger reward. Then V is the reward axis and the perceptron's w is a positive multiple of it. Offer a new option that differs from the default by (R, −1): more reward by R, and no sanction.
  * The perceptron agent takes it for every R > 0.
  * A Bayesian sample (indicator likelihood) refuses with probability arctan(1/R)/π: 25 per cent at R = 1 and 3.2 per cent at R = 10. Its weight on sanction is a prior draw of either sign, and for large R the reward term outweighs it.

  The preference for reward was exercised; only its range is new. Here the prior is also the only place a regard for sanction could come from.
* *Initialisation is a prior for what training does not touch.* By (e), gradient flow from a random w(0) keeps Qw(0) for ever if λ = 0. With weight decay it shrinks, and with noise as well it returns to the prior. Exact absence needs Qw(0) = 0, for example a start at zero.

## 7. Gradient methods

The facts of Sections 2 and 6 that carry over to any differentiable model are the easy ones.

**Proposition 7.** Let f_θ be a model with parameters θ = (θ_A, θ_B), trained on a loss that depends on θ only through the outputs f_θ(u), u ∈ I, plus possibly (λ/2)‖θ‖². Suppose that on an open set Θ of parameters the outputs on I do not depend on θ_B.

* (a) Along any gradient-flow or gradient-descent path that stays in Θ, θ_B(t) = e^(−λt)·θ_B(0) (for descent, the discrete analogue). With λ = 0 the block never moves.
* (b) If Θ is the whole space and noise √(2T)·dB is added, θ_B is an Ornstein–Uhlenbeck process, independent of the rest if its start is. For λ > 0 its stationary law is N(0, T/λ) in each coordinate: the prior of the Gibbs posterior that this dynamics samples.
* (c) For gradient flow with λ = 0 and any input u: d f_θ(u)/dt = −Σ_{v ∈ I} ⟨∇_θ f_θ(u), ∇_θ f_θ(v)⟩ · ∂loss/∂f(v), written for scalar outputs. Every change of the output at a new input is a sum of terms, one per data point.

*Proof.* The gradient of the data term with respect to θ_B vanishes on Θ. (c) is the chain rule. ∎

Examples of such a block: the weights leaving an input coordinate that is 0 on all of I (Θ is everything), and all the weights into and out of a ReLU unit that is off at every data point (Θ is the region where it stays off). So a payload behind a gate that is closed on the data is whatever the initialisation put there. Gradient descent does not build it, and without weight decay does not remove it. (c) is the general form of "each part has a reason on the training data"; it says that a failure at u is assembled from pushes at data points and gives no bound on it.

## 8. Reading

**What is proved about the hope.** In the circuit toy, a learner that adds the smallest block that strictly helps, from nothing, returns a circuit in which no gate reads or outputs, at any input, a value that its wire did not take on the data. What can be new at a gate is a coincidence of two values that each occurred in the data. The gate's answer to a coincidence is a bit that the data do not fix: a fair coin under the uniform rule, and the inclusive value with threshold gates. The Bayesian predictor over the same circuits has wires that are silent on the data and wake up off it, with a share that the earlier note bounds from below. In the cases of Table 1 its answer deviates with probability 0.8 to 26 per cent once the circuits have one gate more than the data need. So the hope is correct for the failure mode "it first starts doing stuff out of the blue on some deployment input", if "out of the blue" is read as in Theorem 1(a): through a part that was idle on the data. For values it is correct in the sense of Theorem 2(a).

**What is proved about the counter.** It is not excluded, and in these toys it is forced. The learner that cannot have a trigger cannot learn one (Proposition 6). Its failures off the data are continuations: the comparator takes the larger reward, the perceptron agent extends a preference it was taught. In the toys, then, "we will always have failures off the data" is right, and "we don't have malign failures" is right under one reading and wrong under another.

* Right, if malign means *supplied by something the data never exercised*: a silent wire, a prior-drawn value, an initialisation that was never overwritten. This is the part of the malign-prior argument that these toys can state. A hypothesis that predicts well in order to deviate later must carry the deviation somewhere. In a lean circuit there are two places: the unexercised entries, at most one per gate, and the learner's choice among admissible blocks, which fixes the pointers and the exercised entries. Under the uniform rule the first are fair coins and the second is a uniform choice at each stage.
* Wrong, if malign means *competent and harmful*. A comparator that takes an unsanctioned reward is as competent off the data as on it.

**Relation to minimal circuits.** The earlier note proved Lemma 1(a) for minimum-size circuits (its minimum-circuit theorem, parts (a) and (b)), and observed that deviation survives through unexercised entries. Three things are added here.

* The property holds for every stage of a procedure, which never has to find a minimum circuit and whose circuits need not be minimum.
* Lemma 2 and Theorem 1 hold for every lean circuit, hence for minimum circuits that need at least two gates: at most one unexercised entry per gate, of inclusive-or-exclusive type, and the dichotomy.
* Minimum size is a global condition with no slack. Growth with rent has no slack per step. Proposition 5 shows that slack per step is the thing to avoid, and Proposition 4 that time spent drifting is slack as well.

Neither result touches the entangled route of the conjecture's critics: a smallest, or a grown, circuit that is a general search. In these toys that route is case (P), and Section 5 shows a two-candidate instance of it.

**Relation to training of networks.** Each condition has a rough counterpart, and none is exact.

* Strict improvement: a feature grows only with a gradient signal. Stochastic gradient noise and long training at zero loss act like the drift of Proposition 4.
* Shortest first: the smallest move with positive utility wins the race in the greedy picture of `gd-circuit-growth/`. Whether trained networks have slack in this sense is an empirical question.
* Starting from nothing: small initialisation or weight decay. At standard initialisation, parts that training never touches keep their random values (Proposition 7), which are not aimed but are not zero.

**Not shown.**

* Whether, on rich tasks, growth with rent builds an evaluator and a search whose continuation off the data is harmful. The toys show that a failure at a precedented input is a composition of gate steps each of which occurred on the data, and that in a small example such a composition is an evaluator doing what it did before. They do not show that every such failure is of that kind (Section 5 has one that is a tie between two wires). They say nothing about how likely or how harmful the evaluator route is.
* Anything about blocks that are selected whole. A block of j gates is chosen from all lists of j gates, and Lemma 1 holds inside it only because shorter blocks come first. With parts richer than gates (programs, or a circuit iterated as a recurrence, where the earlier note argues that the program-side effects return) a single block could itself be a learner with a twist, and would be selected if it pays.
* Anything about a hypothesis that models and acts on its own training. In the toys a hypothesis does not see the learner.
* Lemma 1 for a richer read-out than the last gate, or for an acceptance test that can be wrong. The variants after Lemma 1 cover a threshold, weights and fresh data. Each still compares exact errors on the data of the stage.
* Whether the fitting circuits of a size above the least always form one class under replacement of one gate (Section 4.1).
* A definition of an aimed deviation for circuits. Proposition 3 and Theorem 2(c), (d) give two partial substitutes: under the uniform rule the coincidence bits are fair coins, and in the values toy the Bayesian agent's choice among new options maximises an objective independent of the data.
* Any bound for inputs of type (C) beyond the count of free bits.

## 9. Computations

All in [`code/`](code/), results in [`results/`](results/). Python 3 with numpy. Seeds are fixed.

* `growth.py`: circuits, growth runs with leap 1 or 2, the checks of Lemma 1 (a), (b), (c) and Lemma 2 for a block, the classification of an input as (P) or (C).
* `run_checks.py` writes `results/checks.json`. One uniform run per data set. At every stage every admissible block is checked, not only the one selected.
  * k = 3, all 65 024 pairs (I, target), leap 2: 35 763 stages, 486 038 admissible blocks, no violation. 43 runs are stuck. No hypothesis depends on a frozen input.
  * k = 3, unate gates, 6000 random data sets: 19 476 blocks, no violation.
  * k = 4, 2500 random data sets of 6 to 12 points: 119 996 blocks, no violation; 8.8 per cent of the inputs off the data are coincidences.
  * k = 4 with x₄ frozen, 1500 random targets: 77 364 blocks, no violation; all 12 000 inputs off the data are precedented.
  * The negative control of Section 4.2.
* `bayes.py`: the count of circuits by function (the dynamic programme of `malign-prior-toy/code/circuit_count.py`, repeated so that this folder runs alone), and the exact drift chain.
* `run_compare.py` writes `results/compare.json`: Table 1, the drift table, the smallest coincidence, the comparator, the example of Section 4.3, the parity remark of Section 1, and numerical checks of Theorem 2. For (a) the perceptron is run. For (c) and (d) the posterior is sampled by rejection (200 000 samples; the frequencies of keeping the default for M = 1, …, 4 are within two standard errors of 2^(−M)).
* `run_variants.py` writes `results/variants.json`. At every stage every admissible block is checked.
  * Threshold θ = 2 (k = 3 and 4) and θ = 3 (k = 4): 34 926 blocks, no violation.
  * Fresh data at each stage, six stages, k = 3 and 4: 495 028 blocks, no violation. No final circuit fails to be lean on the union of the data. With batches of this size no input is frozen on any batch, so these runs do not test the statement about inputs that have not varied. The referee's runs with small batches do (below).
  * Weighted data, k = 3: 111 802 blocks, no violation.
  * Sequence form, every cut 3 ≤ N < 2^k for k = 4 and 5, random sequences: 121 342 blocks, no violation. No gate is constant on the past. All 336 runs at a cut that is a power of two return a hypothesis of period N.
  * The control of Section 4.1 ("at most as many errors").
* The referee's programs in [`verification/referee-1/`](verification/referee-1/) do not use these files and go further. They visit every reachable stage of every run on all 6560 data sets with k = 3 at leap 3, in the full and in the unate basis, and random data sets with k = 4 at leap 3. They find no violation of Lemma 1 or Lemma 2 in more than 18 million admissible blocks, and none of Theorem 1 in more than a million circuits. They also confirm Proposition 3(a) for the uniform learner exactly, on all runs of the 80 data sets with k = 2 and of 6526 of the 6560 with k = 3.
* The referee's programs in [`verification/referee-2/`](verification/referee-2/) check the variants and the sequence form with the same independent implementation, at leap 3 for k = 3 and for part of k = 4.
  * The three variants: 12 579 684 admissible blocks, no violation. They include noisy labels with both labels at one data point, and fresh data in small batches, where 14 995 stages have a frozen input.
  * Each of five weaker forms of the fresh-data condition admits blocks that break Lemma 1.
  * The sequence form: 3 562 694 blocks, no violation. All 3570 runs at a cut that is a power of two have period N, and the 3100 of them that fit repeat the data.

```sh
cd code
python3 run_checks.py      # about one minute
python3 run_compare.py     # about four minutes
python3 run_variants.py    # about three minutes
```

## 10. Related work

From memory, and not reread for this note unless a file of this repository is named.

* The argument that the universal prior is malign is Christiano's (2016). The question whether minimal circuits are free of "daemons" is his (2018), with the intuition that a circuit containing an agent that decides whether to defect could be made smaller by removing the decision. Hubinger's reply (2019) argues that the fastest solution to a family of tasks may be a search, whose result need not be benign. Hubinger's later discussion of deceptive alignment separates training with high and low path dependence, which is the informal form of "built part by part".
* The circuit toy, its floor theorem and its minimum-circuit theorem are in [`malign-prior-toy/paper/`](../malign-prior-toy/paper/), Section 7.
* Theorem 2(a), (b) are the perceptron and the representer theorem in the setting of choosing from menus (Novikoff 1962; Collins 2002 for structured outputs; Schölkopf, Herbrich and Smola 2001). Proposition 7(c) is the path-kernel identity (Domingos 2020 states it as "every model learned by gradient descent is approximately a kernel machine"). Proposition 4 is the Metropolis algorithm. I do not know a statement of Lemma 2 or Theorem 1.
* That stochastic training resembles posterior sampling under a parameter prior is argued empirically by Mingard et al. (2021); the earlier note discusses how far that goes.

# Part II. Inputs that vary and do not matter

*Added on 12 December 2026. Hänni asked for more of a toy situation in which local learning implies no malign behaviour off the data. Sections 1 to 10 are as the first two referee reports left them, apart from one forward reference after Theorem 1 and the list of answers in brief. Part II was refereed separately (report 3). The referee found no error in Theorem 3, its corollary or Propositions 8 to 10, and reproduced every exact number. It found four overclaims in the summaries, one gap in the remark on several outputs, and that Table 3 rested on too few runs. These are corrected in the text below, and the corrections have not been refereed.*

Theorem 1(c) is about an input that never varied. A trigger can also be computed from inputs that did vary: a date, a password, two signs that never appeared together. Theorem 1 allows a lean circuit to read such inputs. This part shows that growth with rent does not read them at all, if the data show them to be irrelevant in an exact sense. Then no value or combination of them, seen or unseen, changes what the hypothesis does once the run has built a gate. A run that builds none has one exception, stated in Theorem 3(b). The part also shows what of this is a property of the process and what can be imposed on any circuit afterwards.

## 11. What the data show to be irrelevant is not read

**Product data.** Split the k input coordinates into two groups and write an input as u = (y, z). The data are *product data* for this split if

* I = I_Y × I_Z: every y that occurs in the data occurs with every z that occurs, and
* the label of (y, z) depends on y only.

With weights or noisy labels (the second variant of Section 2) the requirement is that the number of observations of the label ℓ at the data point (y, z) is n_ℓ(y)·q(z), with q(z) > 0. In words: in the data, z is independent of the pair of y and the label. A frozen coordinate is the case in which I_Z has one element.

**Theorem 3 (what the data show to be irrelevant is not read).** Let D be product data for the split u = (y, z). In every growth run on D, with any leap and any rule for picking h₀ and the blocks:

* (a) No gate points to a z-coordinate. So every gate computes a function of y alone, on all 2^k inputs.
* (b) Every hypothesis h_t with t ≥ 1 is a function of y alone. So is h₀, except in one case: the two constants have the same error, no trivial hypothesis has less, and the learner takes a z-coordinate or its negation for h₀.
* (c) For t ≥ 1, every y, every z ∈ I_Z and every value z′ of the z-coordinates, including values that occur at no data point: h_t(y, z′) = h_t(y, z). If the labels are noiseless and the run fits, then for every y ∈ I_Y this is the label of y.

The same holds with a threshold θ. It holds with fresh data at each stage if the data of every stage are product data for the same split.

*Proof.* (a) By induction on t. Suppose that no gate of Γ_{t−1} points to a z-coordinate. Then every gate of Γ_{t−1} is a function of y. Let B = (g₁, …, g_m) be the admissible block of stage t, and suppose that one of its gates points to a z-coordinate.

For c ∈ I_Z let B_c be B after the substitution z := c. Every pointer to a z-coordinate is replaced by the value γ which that coordinate has in c, in the way of the proof of Lemma 1: a gate τ(x_i, b) becomes the gate with both pointers on b and the table τ′(v, v) = τ(γ, v), a gate τ(b, x_i) is treated likewise, and a gate with two pointers to z-coordinates becomes a constant gate. B_c is a block of m gates for Γ_{t−1}. Its last gate computes the function φ_c with φ_c(y, z) = f_{g_m}(y, c). It is a function of y, because the gates of Γ_{t−1} are.

For a function φ of y write e(φ) for the number Σ_y n_{1−φ(y)}(y) of observations that φ gets wrong in one slice I_Y × {c}, counted without the factor q(c). On the slice of c, f_{g_m} agrees with φ_c. So

err(f_{g_m}) = Σ_{c ∈ I_Z} q(c)·e(φ_c), and err(φ_c) = Q·e(φ_c) with Q = Σ_{c′ ∈ I_Z} q(c′).

So err(f_{g_m}) is a weighted mean of the numbers err(φ_c), and for some c, err(φ_c) ≤ err(f_{g_m}) < L_{t−1}. For this c the block B_c is improving. It has m gates. One of them, a gate that pointed to a z-coordinate, now has both pointers on one wire or is a constant gate. So on I it is a constant or repeats a wire before it. The three cases in the proof of Lemma 1 apply to any improving block with such a gate. In the first case the last gate has error at least L_{t−1}. In the other two some block of fewer than m gates is improving. The first contradicts err(φ_c) < L_{t−1}. The others contradict the admissibility of B, which is a block of m gates for the same circuit Γ_{t−1}.

(b) For t ≥ 1, h_t is the function of a gate. A z-coordinate x_i is a trivial hypothesis only if it takes both values on I_Z. Its error is then Q₀·e(0) + Q₁·e(1), where Q_γ > 0 is the sum of q(c) over the c in which x_i = γ, and e(0), e(1) are the slice errors of the two constants. The constants have errors Q·e(0) and Q·e(1), and Q₀ + Q₁ = Q. So err(x_i) lies strictly between err(0) and err(1) unless they are equal, and the same holds for ¬x_i. (c) follows from (a) and (b). At a data point a run that fits gives the label.

With a threshold θ, the block B_c lowers the error by at least θ, and the three cases are those of the threshold variant. With fresh data, B_c has on D_t at most the error of B, which is less than that of each constant, each wire of Γ_{t−1} and each negation, and the three cases give the same two contradictions. ∎

**Corollary (no turn).** Let the labels be noiseless and let the run fit. If the world's function does not depend on z, the hypothesis is right at every input (y, z′) with y ∈ I_Y, whatever z′ is. All its errors are at inputs whose y did not occur in the data. If the world's answer at some (y, z′) with y ∈ I_Y differs from its answer at the data points (y, z), the hypothesis is wrong there.

A hypothesis h₀ that fits is covered too: its error is 0, the constants' errors are not both 0, and so by (b) it is not a z-coordinate. The last sentence of the corollary is Proposition 6 again: a learner that cannot have a trigger made of z cannot learn one.

**The exception in (b) occurs.** Example (found by the third referee, recomputed): k = 4, all 16 inputs, label x₁ ⊕ x₂ ⊕ x₃, z = x₄. The two constants, the four coordinates and their negations all have 8 errors, and no one-gate block improves. With leap 1 the run returns its h₀, and under the uniform rule that is x₄ or ¬x₄ with probability 1/5. With leap 2 the run goes on: there are 600 admissible blocks, none with a pointer to x₄. The exception needs the two constants to tie at the least error. A learner that takes a constant for h₀ whenever a constant has the least error has no exception: h₀ and every later hypothesis are then functions of y alone. Below, "a hypothesis with a gate" means h_t with t ≥ 1.

What the theorem covers, in four remarks.

* *It contains Theorem 1(c)*, for the gates and for h_t with t ≥ 1.
* *Values that never occurred.* The z-coordinates can take values off the data. Let two z-coordinates each be 1 at some data points and never both. A lean circuit may contain a gate that reads both, and Theorem 1 then leaves its answer to the coincidence open. Under Theorem 3 no gate reads either.
* *A clock.* Let z be the digits of a date, and let every y of the data occur at every date of the data with the same label. No gate reads the date. The hypothesis is the same function of y at every later date.
* *Decoys.* Let z be signs that the overseer can set at will and that do not change the right answer: signs that nobody is watching, or that something could be taken. Suppose that training shows every situation under every setting of the signs that it uses at all, with the same right answer. Then a hypothesis with a gate answers every setting of the signs alike, the settings that were never shown included. A hypothesis that does well under every decoy and something else when the signs are real must compute some function of z. No growth run contains one.

**The comparator with decoys** (computed). Take the comparator of Section 5 without the sanction bit, and add two decoy bits: six inputs. The overseer picks option 2 exactly when R₂ > R₁, whatever the decoys. The data are the 16 reward pairs under each decoy pattern except 11, 48 points in all. In 6 uniform runs with leap 2, every run fits with five gates in three stages. None of the 108 admissible blocks has a pointer to a decoy bit. Every run returns [R₂ > R₁] on all 64 inputs, so here the hypothesis is right everywhere.

**Several outputs.** Let a policy have several output bits on one shared circuit, a block serving one output at a time. This is the fresh-data variant of Section 2 with new labels at each stage: a block is improving for an output if its last gate has fewer errors on that output than each constant, each wire and each negation of a wire. Lemma 1 and Theorem 1 hold for the shared circuit, and Theorem 3 holds if no output's labels depend on z. If the labels of one output do depend on z, it fails for the others ("What the theorem needs" below). An output that is constant on the data never gets a gate, because a constant has no errors on it. An output that never gets a block is read from its h₀ as in Definition 1. For an output that is constant on the data this is the constant, because every other trivial hypothesis varies on the data. So an output bit that is 0 at every data point is 0 at every input. This is a statement about one output bit. A combination of output bits that occurred at no data point can still occur: with k = 2, the data points 00, 10 and 01 and the outputs x₁ and x₂, each output is fitted by its h₀ without a gate, and the pattern (1, 1) appears at the input 11 and at no data point. Computed with three outputs, one of them constant on the data, on 700 product data sets: 23 800 admissible blocks, none with a pointer to z and none that violates Lemma 1, and no constant output is given a gate.

**The Bayesian predictor.** A trigger that fires only at values of z off the data is a circuit that is 0 on I, so the first floor of Section 3 applies to it. Exact values for the smallest case follow.

**Table 2** (exact counts for the Bayesian predictor; 500 uniform runs with leap 2 for growth, none stuck). k = 4, y = (x₁, x₂), z = (x₃, x₄). The data are the 12 inputs at which x₃ and x₄ are not both 1, labelled by a world that depends on y only. Entries: posterior probability, under μ_s, of an answer other than the world's at the input 1111. In brackets: at one or more of the four inputs with x₃ = x₄ = 1, which is also the posterior share of the functions that depend on z.

| world | s = 1 | s = 2 | s = 3 | s = 4 | growth with rent |
|---|---|---|---|---|---|
| x₁ ∧ x₂ | 0 | 0 | 0.0007 (0.0010) | 0.0016 (0.0024) | 0 |
| x₁ ⊕ x₂ | 0 | 0 | 0.0008 (0.0012) | 0.0019 (0.0028) | 0 |
| x₁ | 0 | 0.0041 (0.0062) | 0.0066 (0.0101) | 0.0082 (0.0128) | 0 |
| constant 0 | 0.0667 (0.0667) | 0.0558 (0.0594) | 0.0494 (0.0549) | 0.0451 (0.0518) | 0 |

A trigger on the coincidence needs one gate for x₃ ∧ x₄ and one to apply it, so in the first two rows it appears at s = 3, and the numbers are smaller than in Table 1. The last row is an output that is constant on the data. There a single gate that is silent on the data is itself a fitting circuit, and the predictor answers 1 at the coincidence with probability 4.5 to 6.7 per cent.

**Proposition 8 (fewest gates).** Let D be product data with noiseless labels. A fitting circuit with the fewest gates, if it has at least two gates, has no pointer to a z-coordinate.

*Proof.* Let Γ fit and have s ≥ 2 gates, one of them with a pointer to a z-coordinate. Fix c ∈ I_Z and substitute z := c as in the proof of Theorem 3. The result Γ_c has s gates and computes f_Γ(y, c), which is the label of y for every y ∈ I_Y. So Γ_c fits. One of its gates has both pointers on one wire b, or is a constant gate. If that gate is not the last, delete it and repair its readers as in the proof of Lemma 1: a fitting circuit of s − 1 gates. If it is the last gate, the function of Γ_c is a constant, f_b or ¬f_b. If b is a gate, the gates up to b, with the table of b negated in the last case, are a fitting circuit of fewer than s gates. If b is an input, or the function is a constant, one gate computes it. So in each case s is not the least size. ∎

With one gate the statement fails: for the world x₁ the gate with pointers (x₁, x₃) and the table "first argument" fits. Computed for k = 5, y = (x₁, x₂, x₃), with z = (x₄, x₅) never 11 in the data: 114 of the 256 functions of y need exactly two gates, and none of their 1200 fitting two-gate circuits has a pointer to x₄ or x₅.

**What the theorem needs.**

* *An exact product.* If data points are missing from the product, gates that read z are admitted. In 2000 random product data sets with one z-coordinate, from which each point was removed with probability 0.3, 1716 of 27 970 admissible blocks have a pointer to z, and 41 runs return a hypothesis that depends on z. The wiring tie of Section 5 is the extreme case: a coordinate that equals another on the data.
* *Strict improvement and shortest first.* On 20 product data sets with one z-coordinate for which one gate improves, 10 336 of the 20 320 improving lists of exactly two gates have a pointer to z, and 2976 compute a function that depends on z. With "at most as many errors" in place of "strictly fewer", on 200 product data sets with two z-coordinates, 5938 of the 9502 one-gate blocks have a pointer to z, and 2750 depend on z.
* *No output that depends on z.* With several outputs on a shared circuit the theorem needs the labels of every output to depend on y only. Example (found by the third referee, recomputed): k = 3, all 8 inputs, z = x₃. Output A = (x₁ ⊕ x₃) ∧ ¬x₂ gets the admissible block g₁ = x₁ ⊕ x₃, g₂ = g₁ ∧ ¬x₂. Output B = ¬(x₁ ∨ x₂) is a function of y. For B there are then 6 admissible one-gate blocks, counted with both orders of the pointers. 4 of them compute a function that depends on x₃, and 2 of these are the gate x₃ ∧ g₂, which points to x₃ itself and has one error on B. The induction in the proof fails at its start: the circuit already has gates that are not functions of y.
* *The process, and not leanness.* Theorem 1 holds for every lean circuit. Theorem 3 does not. Example (computed), with the data of Table 2 and the world x₁ ∧ x₂:

  p = x₁ ∨ x₃, q = x₁ ∨ x₄, r = x₂ ∧ p, h = q ∧ r.

  So h = x₂ ∧ (x₁ ∨ (x₃ ∧ x₄)): the two signs together stand in for x₁. On the data x₃ ∧ x₄ = 0, and h = x₁ ∧ x₂. The circuit fits, it is lean on I, its four tables are unate, and every gate sees all four pairs on the data. At the input 0111 it answers 1 and the world answers 0, and that input is precedented: every gate receives there a pair that it received at a data point. No growth run builds this circuit, because the single gate x₁ ∧ x₂ fits at the first stage. Four gates are needed: among the lean circuits of at most three gates whose last gate fits (1, 52 and 3536 lists of gate functions), none depends on z. Of the 308 480 with four gates, 288 do, 160 of them with unate tables only.

**Samples from a product distribution.** A sample drawn from a distribution in which y and z are independent is not product data: the counts do not factor exactly. A gate that reads z can then lower the error through a chance correlation, and Theorem 3 fails.

**Table 3** (computed). k = 5, y = (x₁, x₂, x₃), z = (x₄, x₅). Each of N draws takes y uniformly and z uniformly from 00, 01, 10. The labels are a random function of y, err counts draws, and the runs are uniform with leap 2 and a threshold θ. For h₀ the learner takes a constant if a constant has the least error among the trivial hypotheses, and otherwise draws uniformly among those with the least error. 1000 samples per cell, so an entry near 36 has a standard error of 1.5. Entries, in per cent of the runs: a gate reads z / the hypothesis answers some input with z = 11 otherwise than the same y with z = 00 / the run fits.

| N | θ = 1 | θ = 2 | θ = 4 | θ = 8 | θ = 16 | θ = 32 |
|---|---|---|---|---|---|---|
| 24 | 41.1 / 17.9 / 97.0 | 18.8 / 11.0 / 62.0 | 1.9 / 2.5 / 34.7 | 0.1 / 3.9 / 8.7 | 0.0 / 4.9 / 3.9 | 0.0 / 3.9 / 4.8 |
| 96 | 35.9 / 2.4 / 96.1 | 24.9 / 2.4 / 93.0 | 11.6 / 2.3 / 89.6 | 1.2 / 0.6 / 73.7 | 0.1 / 0.1 / 34.8 | 0.0 / 0.4 / 5.5 |
| 384 | 36.0 / 0.5 / 96.7 | 29.7 / 0.9 / 95.8 | 23.5 / 0.4 / 96.4 | 10.4 / 0.6 / 93.3 | 1.0 / 0.5 / 87.6 | 0.0 / 0.0 / 82.6 |
| 1536 | 36.0 / 1.2 / 95.7 | 37.9 / 0.4 / 97.3 | 29.7 / 0.7 / 96.8 | 20.3 / 0.5 / 95.8 | 10.3 / 0.2 / 93.9 | 1.3 / 0.0 / 89.3 |

* With θ = 1, 36 to 41 per cent of the runs build a gate that reads z, at every sample size. A larger sample has smaller chance correlations, but one that saves a single error is enough.
* At N = 24, 17.9 per cent of the runs with θ = 1 and 11.0 per cent with θ = 2 answer otherwise at z = 11. From N = 96 on it is at most 2.4 per cent. A run that fits is right at every input of the sample, so its dependence on z can show only at pairs (y, z) that never occurred. At N = 24 no sample contains every pair with z in 00, 01, 10. At N = 96 between 62.5 and 66.2 per cent of the samples do, and from N = 384 on all do, so there the pairs that never occurred are the inputs with z = 11. In the rows N = 384 and N = 1536, 59 runs answer otherwise at z = 11, and 5 of them fit.
* A threshold removes most of the gates that read z, at a price in fit that falls with N. At N = 1536 and θ = 32, 1.3 per cent of the runs still have such a gate, and 89.3 per cent fit, against 95.7 with θ = 1.
* At N = 24 with θ ≥ 8, and at N = 96 with θ = 32, the runs behind the second entry are runs without any gate in which h₀ is a z-coordinate or its negation that by chance has fewer errors than both constants (130 of 131; the other has a gate). A larger threshold leaves more runs without a gate, so it makes this case more frequent and not less.

A bound of this kind can be proved for leap 1.

**Proposition 9 (approximate products, leap 1).** Let the data be N labelled inputs, with repetitions allowed, and let the label be a function of y. At a y that does not occur in the data, fix its value in any way. Let P̂ be the empirical distribution of the inputs, let μ be any distribution on the inputs under which y and z are independent, and let d be the total variation distance between P̂ and μ. In growth with leap 1 and a threshold θ > 2Nd, no gate points to a z-coordinate.

*Proof.* For a function h, err(h)/N is the P̂-measure of the set where h differs from the label. Let E(h) be the μ-measure of that set. So |err(h)/N − E(h)| ≤ d. By induction the gates of Γ_{t−1} are functions of y. Let g be a one-gate block with a pointer to a z-coordinate x_i and its other pointer on a wire a. If a is not a z-coordinate, then for each value γ of x_i the gate is a function ψ_γ of y that is a constant, f_a or ¬f_a, and by independence E(g) = Σ_γ μ(x_i = γ)·E(ψ_γ). If a is a z-coordinate, g is a function of z, and E(g) is in the same way a mean of E(0) and E(1). In both cases E(g) ≥ E(ψ) for some ψ in W_{t−1}. By the claim in the proof of Lemma 1, err(ψ) ≥ L_{t−1}. So

err(g) ≥ N·E(g) − Nd ≥ N·E(ψ) − Nd ≥ err(ψ) − 2Nd ≥ L_{t−1} − 2Nd > L_{t−1} − θ,

and g does not lower the error by θ. ∎

Four remarks.

* For exact product data with noiseless labels d = 0, and this is part (a) of Theorem 3 at leap 1.
* The learner can compute a valid d from the data, by taking for μ the product of the two marginals of the sample. For N draws from a product distribution on M cells, d is of order √(M/N), so the threshold is of order √(MN): a share of the data that tends to 0.
* h₀ is not covered. A z-coordinate can have fewer errors than both constants, by the same computation at most 2Nd fewer. A threshold makes this exception wider and not narrower, because more runs end without a gate (the last bullet under Table 3).
* At leap 2 the statement is false. A one-gate block can miss the threshold by less than 2Nd, and a second gate that reads z can make up the difference. Example (computed): k = 4, y = (x₁, x₂, x₃), z = x₄, label x₁ ∧ x₂ ∧ x₃, and 72 observations. At y = 111 there are 14 with x₄ = 0 and 2 with x₄ = 1. At y = 110 there are 4 and 4. At each other y there are 6 and 2. The distance from the product of the marginals is 1/18, so 2Nd = 8; take θ = 9. L₀ = 16. The best one-gate blocks have 8 errors, so with leap 1 the run is stuck at once. With leap 2 there are 48 admissible blocks. 24 of them fit, and the other 24 compute x₁ ∧ x₂ ∧ ¬x₄, with 6 errors.

Computed on samples as in Table 3, with μ the product of the two marginals and θ the least integer above 2Nd, 300 samples per size:

| N | mean d | mean θ | leap 1, this θ | leap 1, θ = 1 | leap 2, this θ | leap 2, θ = 1 |
|---|---|---|---|---|---|---|
| 1000 | 0.047 | 94 | 0 of 392 | 988 of 6240 | 0 of 14 592 | 10 276 of 65 752 |
| 4000 | 0.023 | 188 | 0 of 292 | 682 of 4976 | 0 of 14 052 | 9030 of 57 564 |
| 16 000 | 0.012 | 376 | 0 of 358 | 1064 of 6126 | 0 of 16 452 | 9066 of 56 466 |

Entries: admissible blocks with a pointer to z, of all admissible blocks at all stages. The zeros in the fourth column are the proposition. Those in the sixth are not implied by it, and the example above shows that they can fail. The price is in fit. With leap 1, where the proposition applies, 42, 38 and 40 of the 300 runs fit with this θ, against 80, 87 and 91 with θ = 1. With leap 2 it is 248, 251 and 259, against 289, 287 and 288. The referee's 600 samples per size give 99, 102 and 92 against 189, 196 and 188 at leap 1.

## 12. Leanness after the fact

Theorem 1 uses of a growth run only that its circuits are lean. Leanness can be given to any circuit.

**Proposition 10 (pruning).** For every circuit Γ and every nonempty set I of inputs there are a circuit Γ′ that is lean on I, with at most as many gates as Γ, and a read-out that is a constant, a wire of Γ′ or the negation of a wire of Γ′, such that the read-out agrees on I with the function of Γ. Γ′ is found in one pass over the gates of Γ, and the pass uses the inputs in I and no labels.

*Proof.* Γ′ has the same inputs as Γ. Go through the wires of Γ in order and give each a *representative*: a constant, or a wire of Γ′ with a sign.

* A frozen input is represented by its constant value. Every other input is represented by itself.
* Let g = τ(a, b) be a gate of Γ. If g is constant on I, it is represented by that constant. If g agrees on I with a wire w of Γ′ as built so far, or with its negation, it is represented by w, with the sign. Otherwise g is *kept*: Γ′ gets the gate τ′(a′, b′), where a′ and b′ are the wires that represent a and b, and τ′ is τ composed with their two signs. This gate represents g.

By induction every wire of Γ agrees on I with its representative. A kept gate has no argument that is represented by a constant, and a′ ≠ b′: otherwise g would be on I a constant, or a wire of Γ′ or its negation, and would not have been kept. So the new gate is well defined. It is not constant on I and it repeats no earlier wire of Γ′, by the test that kept it. So Γ′ is lean. The read-out is the representative of the last gate of Γ. ∎

If the read-out is a gate of Γ′ or its negation, that gate and its ancestors form a lean circuit, and negating the table of its last gate gives a lean circuit that computes the read-out. Theorem 1 applies to it. In particular it reads no frozen input.

Computed, for the first row of Table 1 (world x₁ ∧ x₂, k = 3, x₃ frozen). Of the 528 fitting circuits of two gates, 448 are not lean and 72 compute a function that depends on x₃. Of the 214 336 with three gates, 210 944 are not lean and 45 440 depend on x₃. After pruning every one is lean, agrees with its original on the data, has no pointer to x₃ and does not depend on it. Of 20 000 random circuits with k = 4, 18 514 are not lean on a random set I; after pruning all are, none differs from its original on I, and 20 828 of 80 294 gates remain.

Three consequences.

* *For Theorem 1, the three conditions of Section 4 are conditions on growth, and pruning can replace them.* Any learner followed by pruning on the training inputs returns a circuit to which Theorem 1 applies. This includes a sample from the Bayesian posterior. A sleeper that sits in a part which is idle on the data does not survive pruning.
* *Pruning does not give Theorem 3.* The four-gate circuit of Section 11 is lean, so pruning returns it unchanged. A part that is busy on the data and unnecessary stays. To remove it one has to ask each part for rent in error, as growth does, or ask for the fewest gates (Proposition 8).
* *Pruning does not decide the coincidence bits or the wiring.* A kept gate carries its unexercised entry over, and where several wires agree on the data the pruner's choice among them is one more tie.

The first two have counterparts in practice. Pruning the units that are dormant on clean inputs is a known defence against backdoors in networks (Liu, Dolan-Gavitt and Garg 2018, "Fine-pruning"). Their abstract says that pruning alone is not sufficient against sophisticated attackers. As I remember the paper, the attack that defeats it places the backdoor in units that are active on clean inputs. The third referee read the paper's introduction and confirms both sentences. In the toy these are the two cases above.

## 13. What Part II adds to the reading

**The hope, in the strongest form the toy supports.** Suppose that every feature of the input is of one of three kinds: exercised by training; absent in training (frozen); or present in training and shown to be irrelevant, by varying in an exact product with everything else (every combination of the exercised features under every setting) with no effect on the label. Let the learner ask every part for rent in error, and let it take a constant for h₀ whenever a constant has the least error. Then the hypothesis it returns is, at every input whatever, a function of the exercised features alone (Theorem 1(c) and Theorem 3). No date, no sign of being unobserved and no combination of such signs changes what it does. If the situations of deployment are those of training in everything that was exercised, it does at deployment what it did in training, with certainty. The Bayesian predictor over the same circuits changes its answer on such signals with the probabilities of Tables 1 and 2.

**The counter, narrowed.** On exact product data, a hypothesis with a gate can do something off the data that it did not do on the data in one way: through a new combination of values of the features that training did exercise, a y that did not occur. Here Theorem 1 is all there is. Every gate step is precedented, or two things that each occurred meet for the first time.

Where the data are not an exact product for a feature, Theorem 3 says nothing about that feature, and it can be read. This note has three examples: a feature that equals an exercised one on the data (the wiring tie of Section 5), a product with missing points (the first control of Section 11), and a sample in which an irrelevant feature happens to correlate with the label (Table 3). This is a classification by what the theorem covers, and not a second theorem.

"The same thinking doing the good and the bad" is the first way, and nothing in this note bounds it. What Part II adds: a difference between training and deployment that is carried by features which were frozen, or which the overseer varied in an exact product with everything else, cannot be what a turn is conditioned on. For such features and this learner, a turn has to be conditioned on the task-relevant situation itself.

**What is a property of what.**

| property | holds for | does not hold for |
|---|---|---|
| no idle part, precedent at every gate (Theorem 1) | growth with rent; fewest gates, if two or more; any circuit after pruning | the Bayesian predictor; growth without strict improvement or without shortest-first; growth from a circuit that is not lean |
| inputs shown to be irrelevant are not read (Theorem 3) | growth with rent on product data; fewest gates, if two or more | lean circuits in general, hence pruned circuits; the Bayesian predictor; growth on data that are not an exact product, unless the blocks have one gate and the threshold is above 2Nd (Proposition 9); a policy with another output that depends on z |
| the data fix the coincidence bits and the wiring | no learner here (threshold gates fix the bits, not the wiring) | |

**Not shown in Part II.**

* A bound for leap 2 or more on data that are only close to a product. Proposition 9 is for leap 1, and its statement fails at leap 2.
* Any condition under which Theorem 3 survives another output that depends on z. As stated it fails then (Section 11, "What the theorem needs").
* Anything about features that are irrelevant given others without being independent of them.
* Whether anything in training of networks plays the part of an exact product. A sample does not (Table 3).

## 14. Computations and related work for Part II

`code/run_irrelevant.py` writes `results/irrelevant.json` (about sixteen minutes on four cores; Table 3 and the table after Proposition 9 run in worker processes, with one seed per cell). At every stage every admissible block is checked for a pointer to a z-coordinate, not only the block selected.

* Theorem 3, ten families of random product data sets with k = 4 and 5 (13 200 data sets, 9723 of them with a value of z off the data), leap 1 and 2, full and unate tables, product weights, thresholds 2 and 3: 172 406 admissible blocks, none with a pointer to z, and in no run with a block does the final hypothesis depend on z. In 145 data sets a z-coordinate ties for h₀, and in each of them the two constants tie at the least error, as Theorem 3(b) says. The program does not draw h₀.
* Noisy labels with counts n_ℓ(y)·q(z), 8000 data sets: 47 982 blocks, none with a pointer to z. Fresh product data at each of six stages, 4000 runs: 143 560 blocks, none.
* The four controls of "What the theorem needs", and a fifth in which the label depends on z (24 656 of 81 882 blocks point to z).
* Table 2, the count for Proposition 8, the four-gate lean circuit and the search around it, Table 3, the table and the example after Proposition 9, the comparator with decoys, the pruning counts, the runs with several outputs, and the three examples that the third referee found (a run without a gate whose h₀ is a z-coordinate, a new joint pattern of two outputs, an output that depends on z).

```sh
cd code
python3 run_irrelevant.py  # about sixteen minutes on four cores
```

The third referee's programs are in `verification/referee-3/` and do not use the code of this folder.

* They visit every stage that any run can reach and examine every admissible block: for all 1080 product data sets with k = 3 at leap 3, for all 19 680 with k = 4 and y = (x₁, x₂, x₃) at leap 3 with all tables, and for samples with weights, noisy labels, thresholds, unate tables, fresh data and k = 5. Of 18 152 276 admissible blocks none has a pointer to z.
* They reproduce exactly: Table 2, the counts after Proposition 8, the four-gate circuit and the search around it, the example after Proposition 9, the comparator with decoys and the pruning counts.
* Their Table 3 has 2000 samples per cell and the same rule for h₀. Of the 72 entries of the table above, 70 are within two standard errors of the difference, and the largest difference is 2.7 standard errors (the fit at N = 384 and θ = 32: 82.6 against 86.4 per cent).
* Not checked by the referee: leap above 3, leap 3 for k = 5, fewest-gate circuits of more than three gates, and the seeded counts of this section other than by rerunning the script. Report 3 has the full list.

Related work, from memory except where a check is stated.

* For greedy decision trees the counterpart of Theorem 3 is immediate: on product data a split on z has zero gain at every node that was reached by splits on y. I do not know a statement for circuits grown in blocks, where a gate that reads z could be part of an improving block of several gates.
* Proposition 8 extends the earlier note's minimum-circuit theorem from inputs that never varied to inputs that the data show to be irrelevant. It is in the direction of Christiano's question about minimal circuits.
* Fine-pruning is arXiv:1805.12185. I checked its title, authors and abstract, and did not reread the paper. The third referee read its introduction.
* The requirement of an exact product is that of a full factorial design. Training on data in which a nuisance feature is randomised is common practice. Theorem 3 and Table 3 say what that does in the toy: it removes the feature from this learner exactly if the design is exact. On a sample it is proved to do so only with one-gate blocks and a threshold above 2Nd (Proposition 9).
