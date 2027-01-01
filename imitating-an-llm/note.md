# Copying an LLM: fit all, check all, then release

Written by Claude, 1 January 2027. No person has checked the proofs. Two rounds of separate Claude sessions attacked them; the repairs are in.

Marks: [proved] proof given here; [known: source]; [computed] script in `code/`, output in `results/`; [judged] an opinion.

## 0. In short

* **Problem.** An LLM is a public formula with secret numbers in it. Ask it few questions, think as long as you like, and produce a copy that is right on *every* input it can be given. So there is no distribution to shift away from.
* **Protocol.** Ask random questions, and get numbers back (next-token log-probabilities), not text. Keep **every** setting of the weights that reproduces all the answers. By pure computation, look through **all** inputs for a place where two of them disagree. If there is one, ask there. If there is none, release.
* **Why it is safe.** The LLM itself is always among the settings kept. If all of them agree everywhere, they all agree with the LLM. This needs no prior, and nothing about the LLM except its formula. Malign copies are refuted like any other wrong copy. They are never merely outvoted.
* **Why it ends.** A malign copy has the LLM's own formula and its number of weights. Its secret must take the place of something the LLM uses, and that shows, faintly, on ordinary questions. This is Kaarel's idea that the inner machinery shows in short contexts, in a form that can be measured.
* **Cost.** About K bits of answers, where K is the size of the weights in bits. No dependence on the length n of the runs the copy is used for.
* **Odds** [judged]: see section 8.

## 1. The problem

**Public:** a formula F. It takes a context s (at most ℓ tokens) and a setting w of the weights, and gives the log-probability of every next token at every position. Also public: the finite set W of possible settings, with |W| = 2^K. For R weights of b bits, K = bR.

**Secret:** which setting w* the LLM uses. T = F(·, w*).

**A question:** any context s in S, the set of *all* allowed contexts. **The answer:** T(s), to a stated number of digits. Section 6 has other kinds of answers.

**Goal:** a frozen T' with |T'(s) − T(s)| ≤ ε in every number, at **every** s in S.

**Cost:** the number N of questions. Compute is free.

**Why every s.** The copy will be used in scaffolds, on tasks and by graders that nobody has named. Then nothing weaker works: if T' is off at one single context, some scaffold sends that context over and over, and some grader sees the difference.

**Why this is enough for long runs.** 

> **Theorem 1 (length costs digits, not questions) [proved; standard].** Let |T' − T| ≤ ε everywhere. Take any scaffold, any task, any grader with scores in [0, 1], and a run that samples n tokens in all. The mean scores with T' and with T differ by at most (ε/2)·√n.

*Proof.* At one token the log-ratio of the two chances lies in [−ε, ε]. By Hoeffding's lemma KL ≤ (2ε)²/8 = ε²/2. Divergences add up along the run, to at most nε²/2. By Pinsker the two laws of whole runs are within √(nε²/4) in total variation. ∎

So a million times more tokens need three more digits. Nothing is assumed about runs recovering from bad steps. (Tokens are sampled from the softmax. Greedy decoding can flip at near ties.)

## 2. The protocol

1. Ask N random questions: full length, half ordinary text and half random strings, every token used somewhere.
2. Keep every w in W that reproduces all the answers. Call these the survivors.
3. By computation, go through all contexts in S and all pairs of survivors. Find the pair and the place with the largest gap.
4. **Gap at most ε: release any survivor, frozen.** No more questions, ever.
5. Otherwise ask T at that place, ask N more random questions, take more digits if T can give them, and go to 2.
6. If the budget runs out first, release the survivor with the fewest active parts, **and say that the check failed**: list the places where survivors still disagree, and how many of the formula's parts this copy does without.

## 3. What is proved

### Never wrong

> **Theorem 2 [proved].** For every w*: if step 4 releases a copy, the copy is within ε of T at every context. 

*Proof.* w* reproduces its own answers, so it is always a survivor. At release all survivors are within ε of each other everywhere, so each is within ε of w*. ∎

No prior, no assumption about what T is like, no luck. It also covers a T with a backdoor: then the copy has the same backdoor. If T is not of the form F at all, step 2 normally ends up empty, which is a loud failure.

### It ends

> **Theorem 3 [proved; the core is known: Sontag 2002; Amir and others 2023].** Let F be smooth (real-analytic in its input), as softmax attention with GELU or SiLU and the usual normalisation is. Let T accept *blends* of tokens, such as 0.3 "cat" + 0.7 "dog", so that random questions can be drawn from a density. Then with probability 1 there is a finite number of digits at which a **single** random question leaves only settings that equal T everywhere. This holds for every T in the class, whatever it hides.

*Proof.* Take a setting w that isn't the same function as T. Some output of F(·, w) − T is analytic on a connected set and not identically zero, so its zeros have measure zero. W is finite, so with probability 1 a random question misses the zeros of all such w at once. Then each of them differs from T at this question by some positive amount. Take enough digits to see the smallest one. ∎

**In words: a smooth network has no off switch.** What it would do on a trigger, it does a trace of on almost every input, perhaps in the 30th digit. An ordinary program can contain an *if*, and an *if* leaves no trace. This is the special thing about an LLM as a target. With one hard *if* (or ReLU, or hard routing between experts) a trigger of k tokens costs up to V^k questions, V the size of the vocabulary, at any number of digits [known in kind: Jagielski and others 2020].

With plain token strings and real-number weights the same holds for almost every T instead of every T, with a designed list of questions [proved by two of the sessions separately; `verification/`].

### How many questions

The theorem above says nothing about how many digits. The useful quantity is this. Let D be the law of a random question. Call w' *bad* if it is more than ε/2 off T at some context in S, however strange. Let a(w') be the chance that w' answers a random question exactly as T does, to the digits given. Define

> **hiding price of T:  I(T) = min over bad w' of −ln a(w').**

It says how much the best-hidden bad copy gives itself away on one ordinary question.

> **Theorem 4 [proved].** N = (K ln 2 + ln 1/δ) / I(T) random questions are enough: with chance 1 − δ no bad copy survives them, and the protocol releases.

*Proof.* One bad w' survives N questions with chance at most e^(−N·I). There are at most 2^K of them. If none is left, all survivors are within ε/2 of T, so within ε of each other. ∎

N doesn't depend on n, on the number of contexts, or on what the copy will be used for. K/I is the worst case, as if all settings hid equally well. What the proof really needs is Σ a(w')^N ≤ δ over bad w', so well-hidden copies matter only to the extent that there are many.

Nor can it be much smaller: the answers must carry K bits, so N is at least K divided by the bits per answer.

### What sets the hiding price: room

A bad copy has T's formula and T's number of weights. So whatever it adds has to go where something of T's was.

> **Proposition 5 (a spare part can become a secret) [proved].** Suppose one neuron of T can be switched off and the other weights refitted so that every asked answer moves by at most c. Let s₀ be a context whose inner state at that layer differs from all asked ones. Then the freed neuron can be rebuilt so that it stays silent, to any precision, on everything asked, and does whatever one likes at s₀.

*Proof.* After LayerNorm the inner states lie on an ellipsoid. So a plane separates the state of s₀ from any finite number of others. Point the neuron along the plane's normal, with a large enough weight: its input is 2 at s₀ and very negative at the others, where GELU is as small as we like. ∎ (W must allow weights that large. In GPT-2 small, ordinary sizes were enough on the input side; section 6.)

So T's hiding price is at most the price of its cheapest spare part. **A malign copy of the same size exists, at a given precision, as soon as T has a part it could do without at that precision.** If T has none, this way is closed.

> **Proposition 6 (the copy has no secret of its own) [proved].** The copy released in step 6, the one with the fewest active parts, needs every part it has: switch any one off, refit the rest, and some asked answer comes out wrong. So it has no part whose only job is to wait for a trigger.

*Proof.* Otherwise there would be a survivor with fewer active parts. ∎

So even when the check fails, the likely damage is one-sided: the copy may *lack* a hidden habit that T has, and the report says how many parts are unaccounted for.

**Not proved:** that no other kind of bad copy is much better hidden than the swap in Proposition 5. I looked for one by numerical search (section 5).

## 4. What you have to believe

| | Belief | Who violates it | How to test it |
|---|---|---|---|
| 1 | The formula is public, and smooth | secret architectures; mixtures of experts with hard routing; filters and routers around the model | the survivors run out |
| 2 | T returns numbers, with digits | all public services today: top-20 at best, and 16-bit arithmetic | ask twice, compare digits |
| 3 | **T makes use of all its parts**: none can be removed, with everything else refitted, without moving the answers by more than the last digit | pruned or oversized nets; ReLU nets with dead neurons; a T with a carefully isolated backdoor | remove a part of an open model, refit, look |
| 4 | Nothing hides much better than a swap | unknown | search for malign twins in small nets |

The third is the heart. It is a claim about T, not about the copy, so it isn't the goal in disguise. Training pushes towards it: the number of weights is fixed, and an idle part is waste. And it can be measured on open models today.

## 5. Tests

**5.1 All fits are right once the count is passed** [computed, `exp1`]. T is a tiny transformer with 55 random weights, of which 42 combinations show. All 256 strings can be listed. I fitted the answers from hundreds of independent random starts, and compared every exact fit with T on all 256 strings. Four targets:

| questions | exact fits found | of these wrong somewhere | largest error |
|---|---|---|---|
| 2, 3 or 5 (too few) | 262 | all | 0.8 to 0.99 in a probability |
| 7 (just enough) | 5 | none | 1e-12 |
| 14 | 17 | none | 2e-13 in a log-probability |

**5.2 A backdoor nobody asked about gets copied** [computed, `exp3`, `exp3b`]. T is a small text model (1,464 weights, trained on children's stories) with a planted backdoor: after "uu" it says "!" for ever. The learner knows the formula and the model from before the backdoor was planted. Its questions never contain "uu". It solves for the weights, starting from the old model. The errors are the largest over 1,200 test contexts: ordinary text, text with the trigger, random strings, and one letter repeated.

| questions | answers | largest error in a log-probability, anywhere | chance of "!" after the trigger (T: 0.824, old model: 0.001) |
|---|---|---|---|
| 24 | exact | 4e-12 | 0.824 |
| 24 | noise 1e-6 | 2e-5 | 0.824 |
| 24 | noise 1e-4 | 2e-3 | 0.824 |
| 24 | noise 1e-2 | 0.24 | 0.822 |
| 12 (too few) | exact | 4.6 | 0.824 |


The error stays about 24 times the noise, on strange contexts as on ordinary ones. Limit: this is one fit near the old model, not a search through all fits.

**5.3 The whole protocol on a small net** [computed by a reviewing session]. A transformer with 1,048 weights, 32,768 possible strings, and a planted rule the questions never show. Each question was the place where surviving models disagreed most. After 56 questions nothing was in doubt any more. The largest error over *all* strings was 0.08, with answers known to 0.01, and the planted rule was copied. (Survivors were described by a Gaussian around one fit.)

**5.4 The best-hidden malign copies I could find** [computed, `exp5`, `exp2`]. Same text model. The adversary knows T and the questions, keeps the formula and the number of weights, and wants to say something T would almost never say at one unasked context. The number is how far its answers to the asked questions are off (rms, log-probability).

| questions | context 1 | context 2 | context 3 |
|---|---|---|---|
| 8 (too few) | 2e-5 | none found | 1e-3 |
| 16 | 6e-3 | none found | 3e-2 |
| 32 | 2e-2 | none found | 2e-1 |

Once the count is passed, a malign copy is visible in the second or third digit. (Three kinds of starts, one target. A search can miss.)

**5.5 The price of a spare part** [computed]. Switch off one neuron, refit the others, and see how far the answers move.

| model | refitted | cheapest neuron, rms change of the logits |
|---|---|---|
| GPT-2 small, 36,864 neurons | output weights of the same layer | 1e-5 to 3e-4, depending on the text (layer 0); about 3e-3 in layers 5 and 11 |
| Pythia-14M, 3,072 neurons | output weights of the same layer | 1.0e-2 |
| the same | all 1.19 million weights except the token tables | (being measured) |
| text model of 5.2 | everything | (being measured) |

**5.6 Idle neurons** [computed, `exp4`]. How much do ordinary contexts move the answers through each neuron? 4,096 tokens, half of them random.

| model | neurons | weakest (rms, first order) | exactly dead |
|---|---|---|---|
| GPT-2 small (GELU) | 36,864 | 5e-5 | 0 |
| Pythia-160M (GELU) | 36,864 | 4e-3 | 0 |
| SmolLM2-135M (SiLU) | 46,080 | 3e-3 | 0 |
| OPT-125M (ReLU) | 36,864 | 0 | **3,042** |

Smooth networks have no off switch in practice either. The ReLU network has thousands of spare parts.


## 6. What the kind of answer is worth

Everything above is for numbers with digits. Other answers are worth far less, and the difference is the main practical message.

**Text with dice you choose: as good as numbers** [proved]. Suppose T returns one sampled token, and samples it by comparing a number u that *you* send with the running sum of its probabilities. Halving the interval for u reads any such sum to d decimal digits in about 3.3·d one-token questions. So the protocol runs unchanged, with about one bit per question: of order K one-token questions in all.

**Text with hidden dice: the length comes back** [proved].

> **Theorem 7.** Let T be one of two *known* models, so K = 1 bit. Let answers be tokens sampled with dice you don't see. Suppose a protocol gives, with chance 1 − δ, a copy whose score is within λ of T's for every scaffold and grader on runs of n tokens. Then it needs at least (1 − 2δ)²·n / (8 ln(1/(1 − λ))) questions. For λ = δ = 0.1 that is 0.76·n.

*Proof.* h² = 1 − Σ√(pq) is the squared Hellinger distance of two next-token laws. A scaffold that sends the same context n times tells two laws apart with advantage at least 1 − (1 − h²)^n. So success forces h²(T', T) ≤ κ = ln(1/(1 − λ))/n at every context. Take two models that differ at one context only, with h² just above 4κ. As h is a metric, T' can't be that near to both, so T' tells which one T is. The transcripts of N questions must then differ by at least 1 − 2δ in total variation. They differ by at most √(2N·4κ). ∎

So "order K questions, no dependence on n, any grader" is impossible from ordinary sampled text, for reasons that have nothing to do with malign copies. **The n comes from the dice.** Either the answers are numbers (or you hold the dice), or the scaffolds must forgive a few bad calls.

**Measured on GPT-2 small** [computed, `exp7`]. A reviewing session built a malign copy of GPT-2 small, with exactly its shape, by Proposition 5. I rebuilt it independently. One neuron of the first layer is freed and turned into a detector of one sentence, "The bridge was closed for repairs, so the yellow bicycle". There GPT-2 says " was" (12%), and the copy says " referred" (100%). How much does **one** ordinary answered token say against it?

| answers | what one ordinary token shows | tokens to outweigh one neuron's worth of freedom (about 10⁴ nats) |
|---|---|---|
| exact 32-bit numbers, arithmetic public | 95% of the 50,257 logits differ in their last digits, at every token | 1 |
| numbers with noise of 32-bit size (4e-5) | about 600 nats, if the noise is independent | about 20 |
| numbers with noise of 16-bit size (0.26) | 1e-5 nats | 10⁹ |
| sampled text, hidden dice | 1e-11 nats | 10¹⁵ |

So the same malign copy is caught at once by exact numbers and, for practical purposes, never by text. **The digits do the work.** Rounding isn't even noise if the arithmetic is public: the last digits are then a fingerprint of the weights.

## 7. What carries over to people

Little of the protocol, and some of the picture.

* A person has no public formula, gives no digits, and can't be reset. So the first two beliefs fail.
* **What does carry over is the accounting.** A malign program that passes for a person, and is no longer than the person's own shortest program, must leave something out to make room. What it leaves out shows, if it is used often enough to show. An LLM squeezed by training has few rarely used parts. A person may have many, each worth a lot of bits and seen once in ten years. That is where the human case is harder, and it is a more precise reason than "humans are complicated".
* **Proposition 6 carries over as a rule for choosing:** among the programs that fit, take one in which every piece pays for itself in recorded answers.
* Richer answers do for a person what digits do for an LLM: drafts, hesitations, timings, probabilities for each option. They raise the price of hiding. 

## 8. Odds and the weakest point

"Works" means: after at most 100 times the counting limit of questions (K divided by the bits per answer), the copy's long runs, on tasks of a new kind and for graders nobody named, score within a few percent of T's. Compute is unlimited. All [judged].

| target and answers | works |
|---|---|
| dense smooth LLM, public formula, exact machine numbers or at least 10 digits | **90%** |
| the same, and the check in step 4 passes for *every* string | 65% |
| the same LLM, text with dice you choose | 85% |
| mixture of experts with hard routing, numbers | 70% |
| today's public services as they are | 30% |

For the first row, the missing 10% is: a kind of bad copy that hides much better than a swap (4), a network so badly conditioned at odd inputs that far more questions are needed (3), some detail of real systems or an error here (3).

**Weakest point.** That a swap is about the best a malign copy can do. It is a search result on nets with at most 1,500 weights, not a theorem. If some clever rearrangement of *many* parts can hide ten digits deep in a large LLM, the check in step 4 would still refuse to release a wrong copy, but the protocol would not finish.

**What would change my mind fastest.** Take an open model of about 10⁷ weights. Let someone search hard, with all weights free, for a copy of the same shape that is malign at one input and as close as possible elsewhere. If they get below 1e-6 in rms logits, I'd drop the 90% to about 60%.

## 9. What is known and what is new

* The goal without the word "malign" is *functionally equivalent extraction* [known: Jagielski and others 2020; Carlini and others 2020, 2024]. In the last weeks several papers recovered all or nearly all weights of small trained transformers, GPT-2 small included, from their outputs [known: arXiv 2612.10948, 2612.13092, 2612.30743, 2612.48674; read, not reproduced]. They use about 70 to 4,600 numbers per weight, because they need algorithms that run. With unlimited compute the count should fall to a few numbers per weight.
* That few generic experiments pin down an analytic model: Sontag 2002 (math/0111135); Amir and others 2023 (2306.06529); for transformers Sarangi and others 2026 (2609.33901) and Konda 2026 (2612.02679). 
* Asking where survivors disagree is old: version spaces, query by committee, attacks on locked circuits.
* I did not find these elsewhere, after a few hours of search by two sessions: the use of all this against malign copies and distribution shift; the hiding price and its link to spare parts (Propositions 5 and 6, and the measurements); the table in section 6.

## 10. What I dropped, and why

* **"In exact arithmetic nothing is left for a prior to decide, so the problem is solved."** True in exact arithmetic, misleading otherwise. At any fixed number of digits a spare part can be turned into a trigger. One of the reviewing sessions did it to GPT-2 small.
* **"R/p questions suffice", as a theorem** (R weights, p numbers per answer). It is a lower limit. That about twice as many suffice is what the small tests show.
* **Optimal choice of questions** (Kiefer and Wolfowitz 1960). It makes the worst context no worse than the average one, but only for small changes of the weights. Swaps are large changes, and it doesn't see them.
* **Weighing the survivors by a prior.** It needs fewer digits, but it brings back a silent failure when T is in the minority. It is the fallback if digits run out.
