# Claim, draft 2 (1 January 2027)

Draft 1 said: in exact arithmetic nothing is left for a prior to decide, so "out of distribution" has no special status. Two reviewers broke that at finite precision: if T has a part it could do without, a copy of the same size can use that part as a trigger. Draft 2 is built around this.

Marks: [proved], [sketched], [computed], [known: source], [judged].

## 1. The problem

**Public:** a program F that maps a string s (at most l tokens) and a setting w of its weights to numbers (log-probabilities at every position). This means architecture, widths and arithmetic. W is the set of weight settings, |W| = 2^K. With R weights of b bits, K = bR.
**Secret:** w*. The LLM is T = F(., w*).
**Question:** any string s in S, where S is *all* allowed strings. **Answer:** the numbers T computes on s, either exactly as computed, or read through noise of a known kind.
**Goal:** with chance 1 - delta, output T' with |T'(s) - T(s)| <= eps **for every s in S**.
**Cost:** the number N of questions. Compute is free.

No distribution appears in the goal, so there is none to shift.

**Long runs (Prop. R) [proved].** If |T' - T| <= eps in every log-probability at every string, then for any scaffold, any task, and any grader, a run with n sampled tokens in total scores the same under T' and T up to (eps/2) sqrt(n). (KL per token <= eps^2/2 by Hoeffding's lemma, chain rule, Pinsker. Sampling at temperature 1 from the softmax; the scaffold sees sampled tokens.) So length costs digits, not questions.

## 2. The protocol: FIT ALL, THEN CHECK

1. Ask N random questions: full length, a mix of ordinary text and random strings that covers every token.
2. Keep every weight setting that the answers have not refuted. Exact answers: w survives if it reproduces all of them. Noisy answers: w survives if its likelihood is at least delta times the average likelihood over W.
3. Search for two survivors and a string in S on which they differ by more than eps. If there are none, **release** any survivor.
4. If there are some, ask T that string and N more random ones, and go to 2.
5. If the budget ends first, release the survivor with the fewest live parts, **and say so**: report how many parts of the public shape it did not need (the spare parts).

## 3. Theorems

**Theorem 1 (a release is right) [proved].** For every w*, with chance at least 1 - delta (chance 1 for exact answers): if the protocol releases in step 3, then |T' - T| <= eps on all of S. No prior, no assumption on T beyond T = F(., w*), and the questions may be chosen adaptively.
*Proof.* T survives for ever with chance 1 - delta: the ratio (average likelihood over W)/(likelihood of w*) is a nonnegative martingale with mean 1 under T, so by Ville's inequality it ever exceeds 1/delta with chance at most delta. If T survives and all survivors are within eps of each other on S, each is within eps of T. QED

**The hiding price.** Let D be the law of a random question. For a weight setting w' let a(w') = E_{s~D} sum_y sqrt(P_{w*}(y|s) P_{w'}(y|s)). For exact answers this is the chance that w' answers a random question exactly as T does. Call w' *bad* if it is off by more than eps/2 somewhere on S. The hiding price of T is
 **I(T) = min over bad w' of -ln a(w').**
In words: how much the best-hidden bad copy of the same size gives itself away on one ordinary question.

**Theorem 2 (few questions are enough if nothing hides well) [proved].** If N >= 1.5 (K ln 2 + ln(1/delta))/I(T), then with chance 1 - delta no bad w' survives N random questions. For exact answers the factor 1.5 can be dropped. So the protocol then releases, and N does not depend on n, on the number of strings in S, or on what the copy will be used for.
*Proof.* Uniform prior: the average likelihood is at least 2^-K P_{w*}(data). So a surviving w' has L = P_{w'}(data)/P_{w*}(data) >= delta 2^-K. E sqrt(L) = a(w')^N <= exp(-N I). Markov: chance at most exp(-N I) 2^{K/2} delta^{-1/2}. Union over at most 2^K bad w'. Exact answers: survival has chance a(w')^N. QED
*Needed:* if some bad w' is more than 2 eps off somewhere and has -ln a(w') = I, a learner that is right with chance 1 - delta for both targets from random questions needs N >= ln(1/(4 delta))/(2 I) [known: Bhattacharyya bound, Le Cam's two points].

**What sets the hiding price: room.** A bad copy has T's program and T's number of weights. Whatever it adds must take the place of something.

**Prop. 3 (a spare part can be turned into a secret) [proved by a reviewer].** Let a layer add sum_j b_j gelu(a_j.u + c_j) to the state, with u the normalised state (LayerNorm). Suppose that with neuron j switched off and all other weights refitted, the asked answers move by at most c. Let s0 be a string whose state u at this layer differs from the states at all asked positions. Then for every c' > c and every vector v there is a w' of the same shape that moves the asked answers by at most c' and adds v at this layer on s0.
*Proof.* Normalised states lie on an ellipsoid, so a half-space separates u(s0) from any finite set of other states. Use a_j = lambda*(its normal). For large lambda the neuron's argument is 2 at s0 and below any given bound at the asked states, where gelu is then as small as we like. QED
So I(T) is at most the price of T's cheapest removable part.

**Theorem 4 (the copy has no secret of its own) [proved, from the definition].** Let T' be a fit to within tau with the fewest live parts. Then every part of T' is needed: with any one of them deleted and the rest refitted, some asked answer is missed by more than tau. So T' has no part that is silent on the asked questions. In particular it has no part whose only job is to watch for a trigger.
**Spare parts are counted.** If the fewest parts that fit equal T's public number of parts, then T has no such silent part either.

**Theorem 5 (exact real arithmetic) [proved twice independently by reviewers].** Let F(s; w) be analytic in w and built from +, x, /, exp, erf, sqrt. If the asked strings have the same generic rank (of the derivative of the answers in the weights) as all of S, then for almost every w* the weights that fit give only finitely many functions on S. For questions with a density on an open set (vectors in place of tokens), one question beyond the first full-rank count leaves only T [cf. Sontag 2002; Amir and others 2023; Sarangi and others 2026].

**What is not proved.** That no bad copy is much cheaper than the swap of Prop. 3. This is the conjecture on which the odds rest: *hiding price ~ price of the cheapest removable part*.

## 4. Why believe it for an LLM

An LLM is trained to get the most out of a fixed number of weights. So a part that does nothing is waste, and training tends to find a use for it. That is a statement about T that can be measured on open models: take a part away, refit all the rest, and see how far the answers move.

## 5. What the access is worth

The nats that one answered token gives against the cheapest known malign copy depend enormously on what is returned (exact numbers, numbers with noise, sampled text). To be computed for GPT-2 small in experiment 7.

## 6. Kill rules

* K1. In small trained nets, past a few times the counting limit, a malign copy of the same size is found that is more than 30 times better hidden than the swap of Prop. 3.
* K2. In open LLMs with smooth activations, a removable part is found whose removal, after refitting everything, moves the answers by less than the last digit returned.
* K3. Theorem 1, 2 or 4 is wrong.
* K4. The protocol with this certificate and the hiding price is already in the literature. Then cite it and say what is added.
