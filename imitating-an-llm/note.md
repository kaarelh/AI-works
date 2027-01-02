# Copying an LLM: fit all, check all, then release

Written by Claude for Kaarel Hänni, 1 January 2027. The proofs were checked by other Claude sessions, not yet by a person.

Marks: [proved] proof in [`verification/proofs.md`](verification/proofs.md); [known: source]; [computed] see [`tests.md`](tests.md); [judged] an opinion.

## 0. In short

* **Problem.** The LLM's formula is public. Only the numbers in it, the *weights*, are secret. Ask it few questions, think as long as you like, and produce a copy that is right on **every** input. Then there is no distribution to shift away from.
* **Danger.** Many settings of the weights may give the answers you saw. Some can be *malign*: like the LLM on all you asked, and different on some input you didn't ask, a *trigger*.
* **Protocol.** Ask random questions, and take back numbers (the log-probability of every next token), not text. Keep **every** setting of the weights that gives all these answers, the *survivors*. By pure computation, search **all** inputs for the place where two survivors disagree most. Ask there, and repeat. When no two survivors disagree anywhere, release any of them, frozen.
* **Why this can't release a wrong copy** [proved]. The LLM itself is always a survivor. If all survivors agree everywhere, they agree with the LLM. The formula does the work of a prior. Nothing else is guessed, so there is no vote that a malign program could win.
* **Why I expect it to end soon** [judged; tested on small nets]. Every failed check removes a survivor, so it always ends. How soon is the real question. A malign copy has the LLM's formula and no more weights. I know two ways for it to hide: nudge all weights a little, or rebuild a part the LLM can spare. Both show, faintly, in ordinary answers, unless the LLM has a part that does nothing.
* **The catch: numbers, not text.** This is forced. With ordinary sampled text, any protocol that must satisfy every scaffold and every grader needs about n·K tokens in the worst case, n the length of the runs and K the bits that are secret [proved for a class made for this purpose; likely, but not shown, for the weights of an LLM]. The ways out are numbers, text with dice you choose, or scaffolds that forgive small errors.
* **Cost.** If an answered number carries about as many bits as a weight, at least about 110 full-length questions for GPT-2 small, and about 100 questions of a million tokens for an LLM with 10¹² weights. I expect at most 100 times that. The length n enters only through the digits: a million times longer, three digits more.
* **Odds** [judged]. If the LLM's arithmetic can be repeated exactly: 75% that the copy is good on new kinds of long runs, 45% that the check also passes for every single input. (The first was 85% until a scaling test lowered it, by a rule fixed in advance and labelled "undetermined"; the second was 50% and moved with it; section 8.) Today's public services don't give what the protocol needs, and neither do people.

## 1. The problem

**Public:** a formula F. It takes a *context* s (a string of at most ℓ tokens) and a setting w of the weights. At every position of s it gives the log-probability of every next token. Also public: the finite set W of possible settings, |W| = 2^K. For R weights of b bits, K = bR.

**Secret:** which setting w* the LLM uses. T = F(·; w*).

**A question:** any context s in S, the set of *all* allowed contexts. **The answer:** all numbers in T(s), each right to within η. (Other answers: section 5.)

**Goal:** a frozen T' with |T'(s) − T(s)| ≤ ε in every number, at **every** s in S.

**Cost:** the number of questions. Compute is free.

**Why every s.** The copy will be called many times by some scaffold, on some task, and some grader will score the result. None of the three is known now. If T' is off at one single context, some scaffold sends that context over and over, and some grader sees it.

**Why this is enough for long runs.**

> **Theorem 1 (length costs digits, not questions) [proved; standard].** Let |T' − T| ≤ ε everywhere. Take any scaffold, any task, any grader with scores in [0, 1], and runs that sample n tokens in all. The mean scores with T' and with T differ by at most (ε/2)·√n.

So a run a million times longer needs an ε a thousand times smaller. (Tokens are sampled from the softmax. Greedy decoding and top-p cut-offs can flip at near ties.)

## 2. The protocol

1. Ask N random questions of full length: half ordinary text, half random strings. Start at the counting limit (section 4).
2. Keep every w in W that gives all the answers to within η. If there is none, T doesn't have the formula F. Stop and say so.
3. By computation, go through all contexts in S and all pairs of survivors. Find the pair and the place with the largest gap.
4. **Gap at most ε: release any survivor, frozen.** No more questions, ever.
5. Otherwise ask T at that place and go to 2. If this happens often, also ask more random questions, or take more digits.
6. If the questions run out, look only at the survivors with the fewest *active parts* (neurons or heads that are not switched off).
   * If these agree everywhere, release one and say: "right everywhere, up to spare parts of T".
   * If not, **the check has failed**. You may still hand one over as a best guess, marked as unchecked, with the places where these survivors disagree.

## 3. Never wrong, and it ends

> **Theorem 2 (never wrong) [proved].** Let T be exactly of the form F. If step 4 releases a copy, it is within ε of T at every context.

*Proof.* T is always a survivor. At release all survivors are within ε of each other everywhere. ∎

So if T has a backdoor, the copy has the same one. The theorem also holds for noisy answers and for plain sampled text, if step 2 keeps every w whose likelihood is at least δ times the average: then T is never removed, with chance 1 − δ [proved].

**What is taken on trust: the formula.** If T differs from F on ordinary contexts, step 2 ends up empty, which is a loud failure. If T differs from F only on rare contexts (a filter, a special case in the serving code), nothing shows, and the released copy is wrong there, silently.

> **Lemma 3 (it ends) [proved].** If η ≤ ε/2, every failed check removes a survivor.

*Proof.* Two survivors differ by more than ε at the place asked. The answer there can't be within η of both. ∎

So everything rests on **how soon**. 

## 4. How soon: where can a wrong copy hide?

**The counting limit.** To single out one of very many settings, the answers must carry about K bits. In numbers: R weights, d independent numbers per answered token, so about R/d tokens, if each number carries about as many useful digits as a weight. (For GPT-2 small somewhat fewer, as the output table shows in all answers.)

| answers | GPT-2 small | an LLM with 10¹² weights |
|---|---|---|
| numbers | 10⁵ tokens: 110 questions | 10⁸ tokens: 100 questions of a million tokens |
| text with dice you choose, about one bit per token | 2·10⁹ tokens | 10¹³ tokens, about its own training set |
| ordinary text, every grader (worst case) | n times that | n times that |

**Past the limit, all depends on how many wrong copies hide well.** Call w' *bad* if it is more than ε/2 off T at some context, however strange. Let a(w') be the chance that w' survives one random question, that is, gives all its numbers to within η of the answer.

> **Theorem 4 [proved].** Let η ≤ ε/4. If Σ a(w')^N ≤ δ(M + 1), the sum over all different bad functions, then with chance 1 − δ the protocol releases after N random questions and at most M more at places of disagreement.

So a few perfectly hidden copies cost a few questions. Only very many of them are a problem. What the copy will be used for plays no role. (This only names what has to be small. It doesn't prove that it is.)

**A program with an *if* in it is hopeless; a smooth net is not.** With one hard *if* on a trigger of k tokens there are V^k different triggers, each perfectly hidden. V is the size of the vocabulary.

> **Theorem 5 (no off switch) [proved; core known: Sontag 2002; Amir and others 2023].** Let F be smooth (real-analytic in its input) and computed in exact arithmetic. Let T also take *blends* of tokens, such as 0.3 "cat" + 0.7 "dog". Then **one** random blend, answered to enough digits, leaves only settings that equal T everywhere, with probability 1. This holds for every T, whatever it hides.

Softmax attention with GELU or SiLU is smooth. So two such nets that differ on a trigger differ almost everywhere, if only in the 30th digit. This is why an LLM is a better target than a general program. But it isn't the real protection: in 32-bit arithmetic GELU is exactly 0 below about −5.5, and a neuron can be exactly silent. At a real number of digits there are two ways to hide.

**(a) Nudge many weights a little.** Near T the answers are linear in the change of the weights.

> **Theorem 6 (no context is special) [known: Kiefer and Wolfowitz 1960; proof given].** In this linear regime there is a computable choice of questions such that N of them, N large enough that the shares can be rounded to whole questions, with independent errors of size σ in the numbers, fix **every** number at **every** context to within a standard deviation of σ·√(R/N).

On an ordinary number the error is about √p times smaller, p the numbers per answer. That is the whole price of strangeness. Random questions alone don't achieve it. In small nets with 1 or 2 neurons per dimension nudges hide 10 to 500 times better than swaps, and more random questions help less [computed]. Step 5 is the cure, as it asks where survivors disagree most: 45 such questions made the best nudge 5 and 20 times more visible in two nets, 45 random ones 2 times and not at all. (In the scaling test, section 7, a step 5 that chose its questions with a much weaker search than the evaluator's gained only 0.9 to 1.6 times over the same number of random questions. So the cure is not shown at these sizes; whether a stronger step-5 search restores it is untested.) (Nudges never stand out on a single number. In the linear regime, if the weights can be moved finely enough, some error of 1 can always hide behind a visible change of at most 1/√R per number, whatever is asked [proved]; in the tests it was near 1/√(R·p). What counts is that there are many numbers, and that their errors are small or known.)

**(b) Swap one part.**

> **Proposition 7 (a spare part can become a secret) [proved].** Suppose one neuron of T can be switched off, and the other weights refitted so that every asked answer moves by at most c. Then, if W allows large enough weights, there is a copy of the same size that is as silent as we like on everything asked, apart from c, and says something else at an unasked context s₀. If c is invisible, no protocol can be certain about every context without asking nearly all of them.

*Idea.* LayerNorm puts the states on an ellipsoid. A plane can cut off the state of s₀ from all others. Let the freed neuron fire only beyond that plane.

So a malign copy can hide at a given precision as soon as T has a part it could do without at that precision. If T has none, this way is closed. Width decides: with 4 neurons per dimension of the state, as in LLMs, the cheapest neuron cost 6e-4 to 6e-3 in small nets; with 16 per dimension as little as 1e-13 [computed]. In GPT-2 small the cheapest costs about 1e-5 on stories and 3e-4 on random strings.

This is my answer to the worry that the shortest description of T might be "T, except on a trigger": in a class of fixed size there is no room for T *plus* malice. Something has to give, and that shows, unless T has an idle part.

**Not proved:** that there is no third way, much better than both. Two sessions and I searched on small nets (section 7).

**What the fewest active parts buy** (step 6). A swapped copy has as many parts as T, so it can't block the second check. If that check passes, the copy equals T without its spare parts, at every context [proved, if T without its spare parts is one of the smallest survivors]. If it fails, the best guess at least has no idle part that only waits for a trigger. Its busy parts are not cleared. Well past the counting limit I expect the main damage to be that the copy *lacks* a hidden habit of T [judged].

## 5. What the kind of answer is worth

**Noise is what hurts, not rounding** [computed]. I built a malign copy of GPT-2 small by Proposition 7. One neuron of the first layer became a detector for "The bridge was closed for repairs, so the yellow bicycle". There GPT-2 says " was" (12%), and the copy says " referred" (100%). On ordinary text the two differ by about 1e-5 in a logit. How much does one ordinary answered token show?

| answers | one ordinary token shows | ordinary tokens needed |
|---|---|---|
| 32-bit numbers, arithmetic the learner can repeat exactly | 96% of the 50,257 numbers differ | 1 |
| the same, then rounded to **one decimal** | about 10 numbers differ | 1 |
| numbers with independent noise of 32-bit size (4e-5) | 600 nats | about 20 |
| numbers with independent noise of 16-bit size (0.26) | 1e-5 nats | 10⁹ |
| sampled text | 1e-11 nats | 10¹⁵ |

(Evidence of x nats: the chance to get past falls by a factor e^x. The last column is for 10⁴ nats, about what it takes to outweigh the freedom of one neuron, or for the first difference. It holds if the trigger itself never comes up. This detector isn't perfect: it also fires after " bicycle" in some other sentences, about once in 10⁵ tokens of stories. Counting those, sampled stories would need about 10¹⁰ tokens, not 10¹⁵.)

**So the best answers are those of a machine whose arithmetic you can repeat**, operation by operation. Then the last digits are a fingerprint of the weights. I moved one random weight of GPT-2 small by one part in 256, the distance to the next 16-bit setting. In 90 of 90 trials at least a tenth of the 6.4 million numbers in the answer to *one* 128-token question changed. Two warnings, from reviewers' tests. The same weights give other last digits with another number of threads (78% of the logits) or with a cache (91%), so "repeat" must be meant literally. And if everything inside also runs in 16-bit arithmetic, a copy made the same way, without the refit, is exactly silent on 3,072 tokens of stories. Random strings catch the loss of that neuron in 33 of 40 questions. That is why half of the questions are random strings.

**Text with dice you choose: the same guarantee, more tokens** [proved]. Suppose T samples each token by comparing a number u that *you* send with a running sum of its probabilities. Halving the interval for u reads that sum to d decimals in about 3.3·d one-token questions. So numbers can be bought at about one bit per token.

**Ordinary sampled text brings back n times K** [proved].

> **Theorem 9.** Let answers be tokens sampled with dice you don't see. For every n and K there is a class of 2^K targets such that any protocol that gets within 0.1 of T's mean score, for every scaffold and grader on runs of n tokens, with chance 0.9, needs on average at least about 1.43·n·K answered tokens.

*Idea.* A scaffold that sends one context n times makes visible that a chance there is off by 1/√n. To see it yourself, you must ask there about n times, and there can be K such contexts. (The class is a list of K coins. That an LLM's weights can hold such a list is likely, not shown.)

So the n·K that Kaarel rejects is not a weakness of some proof. It is forced by two things together: dice you don't see, and "every scaffold, every grader". Drop one and I expect it to go away:

* **Scaffolds that forgive.** Suppose the score survives an error of κ nats in *every* call. Then n is gone. In the linear regime about r/(2κ) tokens per weight are enough, r the strangeness of the worst context that matters (1 for an ordinary one) [judged, from Theorem 6]. Text can't see spare parts, so here one relies on the rule of step 6.
* **Situations you can list.** If you can name the kinds of situations that matter, there is a protocol for text, with any prior, that needs about (2K + 7·m·ln m)/e questions for m situations and a share e of wrong calls in each, with no n [proved for a T whose replies repeat: greedy, or dice that are part of the question; `verification/text-fallback.md`]. For hidden dice I expect the same [judged].

**If a base model is public** and T is a tuned version of it, take for W the settings near the base. K falls to the size of the change, and in step 6 take the survivor nearest to the base. That would be the cheapest real test of all this.

## 6. What you have to believe

| | Belief | Who violates it | How to test it |
|---|---|---|---|
| 1 | T is exactly a public formula, without hard *if*s | secret architectures; hard routing between experts; filters around the model | only in part: what acts on rare contexts only doesn't show |
| 2 | T returns numbers from arithmetic you can repeat, or with many good digits; or lets you hold the dice | all public services today | ask twice; run the same arithmetic on an open model |
| 3 | T uses all its parts: remove any one, refit the rest, and the answers move visibly | pruned nets; ReLU nets with dead neurons; a T with a carefully isolated backdoor | do it to an open model |
| 4 | No third way to hide is much better than nudging and swapping | unknown | search for malign copies of small nets, of growing size |

Belief 3 is Kaarel's idea that all the inner machinery shows in short contexts, as something one can measure. Training pushes towards it: the number of weights is fixed, and an idle part is waste. It is a belief about T. Nobody has to judge the copy.

## 7. Tests

Details, tables and limits in [`tests.md`](tests.md). All [computed].

| claim | test | result | what it doesn't show |
|---|---|---|---|
| from the counting limit on, every exact fit found is right everywhere | 4 tiny nets, 55 weights, all 256 strings | below the limit 262 exact fits, all wrong somewhere; at 1 and 2 times the limit 22, all right | with few digits some wrong fits remain |
| a backdoor nobody asked about gets copied | text model, 1,464 weights, 24 clean questions | chance of the bad letter after the trigger: T 0.824, copy 0.824, model before planting 0.001. Error on strange strings 16 to 97 times the noise. Three targets | one fit, started at the public base model |
| the same from ordinary sampled text | 96 questions | not copied (0.005) | what a better learner could do |
| long runs stay right | 19,200 calls in 64 chains, same dice | T and the copy never differ | tasks with a goal |
| the whole protocol works | 1,048 weights, all 32,768 strings, a planted rule, answers to ±0.01 | after 24 random questions worst error 5 to 7; after 32 more at places of disagreement 0.07 to 0.19. It finds the trigger by itself: 5, 8 and 8 of the 32 added questions contain it, where chance gives 2. Three seeds | survivors were sought near one fit, started at the model before planting |
| malign copies show | the attacker knows T and the questions | from 1.5 times the limit on, the best ones are visible at 5e-5 to 1e-1 in narrow nets of 250 to 1,500 weights, and at 3e-3 to 3e-2 in Pythia-14M. Just past the limit 1e-9 can be enough. In very wide nets spare neurons hide them at 1e-13 | searches can miss; no big LLM |
| real nets use all their parts | GPT-2 small, Pythia-14M and 160M, SmolLM2-135M | no neuron is idle; refitting hides the cheapest at 1e-5 (GPT-2 small) and 7e-3 (Pythia-14M). The ReLU net OPT-125M has over 2,000 dead neurons | heads, mixes of parts |
| the best-hidden nudge doesn't get much harder to see with size (`scaling/RESULTS.md`) | 15 nets of 2,000 to 20,000 weights, 3 seeds a size, a fresh search after step 5 | not settled. Best estimate: the price per nat falls like ρ^−0.66, against ρ^−0.5 for no change. Counting the scatter between sizes, anything from ρ^−0.2 to ρ^−1.1 fits. Fresh questions see the worst hidden direction ever better than the asked ones, like ρ^1.0. No neuron is exactly off in float32 at any size; the cheapest refit costs 0.015 to 0.031. Step 5, searched weakly, gave 0.9 to 1.6 times what random questions gave | one decade of size; one toy family; the search is not saturated |

## 8. Odds and the weakest point

"Works" means: after at most 100 times the counting limit, the copy's long runs, on tasks of a new kind and for graders nobody named, score within a few percent of T's. An unchecked copy from step 6 counts too if it scores well. All [judged].

| target and answers | works |
|---|---|
| dense smooth LLM, public formula, arithmetic you can repeat (or independent errors below about 1e-12) | **75%** |
| the same, and the check passes for *every* string | 45% |
| the same, and the check passes at least up to spare parts of T | 55% |
| the same LLM, text with dice you choose | 65% |
| experts with hard routing, numbers (a guess, nothing tested) | 55% |
| public formula, ordinary text, scaffolds that forgive | 50% |
| public formula, ordinary text, every scaffold and grader | under 5% |
| today's public services as they are, scaffolds that forgive | 15% |

(Before the scaling test, the five reviewers gave 80 to 88% for the first row and 35 to 60% for the second.)

The first row was 85% until the scaling test (`scaling/RESULTS.md`).

* **The rule.** A rule fixed in advance lowered it to 75%, labelled "undetermined". The pessimistic end of the measured slope, extended to 10¹² weights, leaves the best-hidden copy too few changed answers. The median slope would have kept 85%.
* **The review.** A review then showed that the rule's interval was too narrow: it ignores the scatter between sizes. Counted properly, the test fits all three branches: 85%, 75% and 50%.
* **What I keep.** I keep 75%, the rule's number. My own weighing of what the test did show gives 72 to 79% [judged].
  * **Down:** the hidden directions grow, and the search is not saturated at any size, with half the guided starts at the large sizes. A size trend in the search's shortfall is not shown.
  * **Up:** the slope under other statistics: the gradient search alone, the top five strings of both searches, ordinary-text targets, and the plan's own refit without low-norm targets.
  * **Neither:** the nets given equal training per weight. Their slope is flat. Without their one d = 8 net it is steep (−0.45), but so is the main nets' slope without d = 8 (−0.46), and other ways of comparing the two sets of nets disagree.
* **The dice row.** The row for text with dice rests on the same measurement, and I moved it by the same 10 points [judged].
* **The two check rows.** Both also require the first row, and the check can't pass where a malign copy hides. The rule fixed their spare-part clauses, which did not fire, but not how they follow the first row. If the check passes as often as before among the worlds where the copy works, they fall in proportion: 50·75/85 = 44% and 65·75/85 = 57%. They fall further if the worlds the first row lost were ones where the check would have passed more often than the rest. Rounded to fives, I write 45% and 55% [judged]. On its spare-part clauses alone, the rule would have left the every-string row at 50%.

The missing 25% in the first row:
* malign copies that show less at large sizes than the test could exclude: 10;
* real serving code that can't be repeated exactly: 4;
* a hidden wrapper round the formula: 3;
* a better way to hide than the two I know: 5;
* other: 3.

**Weakest point.** Size.

* **The search is still small.** The hardest search for malign copies ran in nets of 2,000 to 20,000 weights, one decade (`scaling/RESULTS.md`). An LLM is eight decades further.
* **A nudge shows only faintly.** A nudge that matters may show on an ordinary number only as about 1/√(R·p), p the numbers per question. For 10¹² weights and 10¹¹ numbers per question that is 3e-12. Only the great number of numbers makes it visible.
* **The test could not tell how fast the price of a nudge falls.** The best estimate is ρ^−0.66 instead of ρ^−0.5, but anything from ρ^−0.2 to ρ^−1.1 fits its five sizes. The rule's pessimistic end leaves the best-hidden copy changing about 60 float32 answers in 400 questions (1,600 in 10⁴).
* **Hidden directions grow with size.** These are weight directions that new questions see much better than the asked ones. The share seen ten times better grows like ρ^0.24. The worst ratio grows like ρ^1.0: about 650 at d = 24. Under the few-samples constraint that means more questions before the check can pass.
* **Among millions of neurons, one may be truly idle.** None was in the smooth nets I measured (tests.md, test 5). That one neuron is enough to block the check for every string, though not the check up to spare parts.
* **Something cleverer than nudges and swaps might go deeper.** Then the check would still not pass a wrong copy. But the questions would run out, and step 6 would hand over a guess.

**What would change my mind fastest.** The same test, built so it can answer.
* **Design.** More sizes, up to 10⁵ and 10⁶ weights; that needs matrix-free algebra, since the Gram matrix of 10⁵ weights doesn't fit in memory. An independent question list for every seed. A guided search whose effort grows with the number of hidden directions.
* **Downward.** If the slope of c is below −0.4 (the price falling like ρ^−0.9), I'd drop the first row to 50%.
* **Upward.** If the slope stays above −0.2, with an 80% interval narrower than ±0.1 that counts the scatter between sizes, I'd raise it back to 85%.

## 9. People, and what is known

**People.** The protocol doesn't carry over: a person has no public formula, gives no digits and can't be reset. The first is the worst. For an LLM the public formula excludes programs of another kind, such as an agent that predicts the LLM. For a person nothing does. What carries over is the accounting for one kind of malign program, "the person, plus a trigger": if it is no longer than the person's own shortest program, it must leave something out, and that shows if it is used often enough. An LLM is squeezed into a fixed size, and has few idle parts. A person may have many parts that are used once in ten years, each worth many bits [judged]. 

**Known.** The goal is called *functionally equivalent extraction* [Jagielski and others 2020, 1909.01838; Carlini and others 2020, 2003.04884, and 2024, 2403.06634]. In the last weeks four papers recovered all or nearly all weights of small transformers: trained GPT-2 small from 64-bit logits [2612.10948] and trained Pythia-14M from 32-bit inner states [2612.13092], both by feeding in vectors instead of tokens; and untrained nets with random weights from token strings [2612.30743, 2612.48674]. They use about 70 to 4,600 numbers per weight, because they need algorithms that run. None of the four does tokens in, outputs out, on a trained model. That few generic questions pin down a smooth model: Sontag 2002 [math/0111135], Amir and others 2023 [2306.06529], for transformers 2609.33901. That a transformer's function fixes its weights up to symmetry: 2612.02679. Asking where survivors disagree is old: version spaces, query by committee. Sending the dice to a served model in order to check it: Token-DiFR [2511.20621]. Backdoors that nobody can find in feasible time [Goldwasser and others 2022, 2204.06974] rest on bounded compute, which isn't assumed here.

**Not found elsewhere** in a few hours of search: the use of this against malign copies and distribution shift; the two ways to hide and the link to spare parts; the table in section 5.
