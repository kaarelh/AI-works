# Proofs

For `../note.md`. Same numbering. Everything here is [proved] unless a source is named. Checked by separate Claude sessions, not by a person.

**Notation.** S: all allowed contexts (finite). W: all settings of the weights (finite, 2^K of them). F(s; w): all log-probabilities the formula gives at context s. T = F(·; w*). Every answer is right to within η in every number. *Survivors*: the settings within η of all answers so far.

## Theorem 1: length costs digits, not questions

*If |T' − T| ≤ ε in every number at every context, then for any scaffold, task and grader with scores in [0, 1], and runs in which the model samples n tokens in all, the mean scores differ by at most (ε/2)√n.*

At one token, X = ln(q/p) lies in [−ε, ε], where p and q are T's and T''s chances, and E_p e^X = 1. Hoeffding's lemma gives 1 ≤ e^(E_p X + ε²/2), so KL(p‖q) = −E_p X ≤ ε²/2. Divergences add up along the run (chain rule; whatever the scaffold does is the same function of the past in both runs). So KL ≤ nε²/2 for whole runs, and Pinsker's inequality bounds the total variation by √(nε²/4). ∎

(Tokens are sampled from the softmax. At temperature τ replace ε by ε/τ. For greedy decoding there is no such bound: near ties can flip.)

## Theorem 2: never wrong

*If all survivors are within ε of each other at every context, each of them is within ε of T at every context.*

w* is a survivor, since the answers are right to within η. ∎

**The same for noisy answers, text included.** Let an answer to question s be drawn from a known law with density f(y; F(s; w*)). Let L_t(w) be the likelihood of the first t answers under setting w. Keep w as long as L_t(w) ≥ δ × (average of L_t over W). *Then with chance at least 1 − δ, T is never removed, at any time and for any way of choosing the next question from the past.* 

The ratio (average of L_t over W)/L_t(w*) starts at 1, and under T its expected value given the past never grows. By Ville's inequality it ever exceeds 1/δ with chance at most δ. ∎

So the protocol is safe with any kind of answer. Only the number of questions depends on it.

## Lemma 3: the loop ends

*If η ≤ ε/2, every failed check removes a survivor. So there are at most 2^K, and at most |S|, failed checks, whatever F and T are.*

Two survivors differ by more than ε at the place asked. The answer there can't be within η ≤ ε/2 of both. At an asked place all survivors are within 2η ≤ ε of each other, so no place is asked twice. ∎ (All old answers are kept when finer ones are taken.)

## Theorem 4: how many questions

*Call w' bad if it is more than ε/2 off T in some number at some context. Let a(w') be the chance that w' agrees with the answer to one random question. Ask N random questions, then only at places of disagreement. Let η ≤ ε/4. If Σ a(w')^N ≤ δ(M + 1), the sum running over the different bad functions, then with chance at least 1 − δ the protocol releases after at most N + M questions.*

The mean number of bad functions that survive N random questions is Σ a(w')^N. By Markov's inequality more than M survive with chance at most δ. If two survivors differ by more than ε somewhere, one of them is more than ε/2 off T there, so more than ε/2 − η ≥ η off the answer, and asking there removes it. When no bad function is left, all survivors are within ε/2 of T, so within ε of each other. ∎

*Corollary.* Let I = min over bad w' of −ln a(w'), the *hiding price*. N = (K ln 2 + ln 1/δ)/I random questions are enough even with M = 0.

**What N depends on.** Not on what the copy will be used for. It does depend on ε: smaller ε makes more settings bad. At a fixed number of digits I falls to 0 as ε shrinks. As long runs need ε of order 1/√n, they need ½·log₁₀ n more digits.

## Theorem 5: no off switch in a smooth net, in exact arithmetic

*Let F be computed in exact real arithmetic (only the answers are rounded), and real-analytic in its input on a connected open set Ω of blends (each token replaced by a weighted mean of token vectors). Draw one question from a density on Ω. With probability 1 there is a number of digits at which this one answer leaves only settings that equal T on all of Ω.* [core known: Sontag 2002, math/0111135; Amir and others 2023, 2306.06529]

Let w be a setting that isn't the same function as T. Some number of F(·; w) − T is analytic on Ω and not identically zero, so its zeros have measure zero. W is finite, so with probability 1 the question misses the zeros for all such w at once. Each of them is then off by some positive amount. Take enough digits to see the smallest one. ∎

(Blends with all weights positive form a connected open set, and the plain strings are its corners. So two functions that differ on a plain string differ on Ω, by continuity. For plain strings only, see `token-theorem.md`. In 32-bit arithmetic the theorem fails: GPT-2's activation is exactly 0 below about −5.5, so a detector can be silent bit for bit.)

## Theorem 6: in the linear regime no context is special

*Setting.* Near T the answers are linear in the change Δ of the weights: number i at context s moves by g_{s,i}·Δ. Let ρ be the number of independent directions of Δ that move any answer.

*There is a law ξ on contexts, found by computation, such that for every Δ, every context s and every number i:  (g_{s,i}·Δ)² ≤ ρ · E_{s'~ξ} Σ_j (g_{s',j}·Δ)².* [known: Kiefer and Wolfowitz 1960]

Let M(ξ) = E_ξ Σ_j g gᵀ, and choose ξ to maximise det M on the ρ directions. Shift a little weight from ξ to a single context s. The derivative of ln det M is tr(M⁻¹ Σ_j g_{s,j} g_{s,j}ᵀ) − ρ, and at the maximum it is at most 0. So g_{s,i}ᵀ M⁻¹ g_{s,i} ≤ ρ for every s and i. By Cauchy and Schwarz (g·Δ)² ≤ (gᵀM⁻¹g)(ΔᵀMΔ). ∎

*Two consequences.* (1) A change that moves *some* number at *some* context by 1 moves an average asked answer by at least 1/ρ in sum of squares. (2) With independent errors of standard deviation σ and N questions spread like ξ (Nξ(s) whole; otherwise up to rounding), the least-squares fit is off by at most σ√(ρ/N) (standard deviation) at every number of every context. On an average asked number it is off by σ√(ρ/(Np)), with p numbers per answer. So the strangest context costs a factor √p over the average one, and no more.

(ξ depends on T, so it is computed at the current best fit and updated. Errors that are not independent, such as rounding, need not average out.)

*A limit for every list.* For any list with m answered numbers in all, let H be the inverse of Σ g gᵀ on the ρ directions. The m values gᵀHg add up to tr(H·Σ g gᵀ) = ρ, so some asked number has gᵀHg ≥ ρ/m. The cheapest change that moves this number by e has sum of squares e²/(gᵀHg) ≤ e²m/ρ, so a root mean square of at most e/√ρ over the list. ∎ (In the linear regime, and if the weights can be moved finely enough. If the list leaves a direction free, a change can be invisible altogether.) Between this limit, e/√ρ, and what ξ guarantees, e/√(ρp), there is a gap of √p; the small nets in `../tests.md` sit near e/√(ρp). So in a net with 10¹² weights something can be off by 1 while the asked numbers move by 1e-6 or much less (rms), whatever was asked. With independent errors this doesn't matter, as m is then also large; with errors that don't average out it does.

## Proposition 7: a spare part can become a secret

*Let a layer add neurons of the form v·GELU(a·x + b), with x the normalised state. Suppose one of them can be switched off and the other weights refitted so that every asked answer moves by at most c. Let s₀ be a context whose state x in the refitted net is not in the convex hull of the states at the asked positions. If W allows weights that large, the freed neuron can be rebuilt so that the asked answers move no further, to any precision, and the next-token law at s₀ is as close as we like to any law the output layer can give.*

A point outside the hull of finitely many points is cut off by a plane. Point the neuron along its normal with a large weight, and choose the bias so that its input is 2 at s₀ and very negative at the others. There GELU and SiLU are as small as we like, and later layers, being continuous, hardly react at finitely many positions. At s₀ take v large: the later layers add bounded terms only, so v decides. ∎

*When is s₀ outside the hull?* Always, if the states are distinct and lie on an ellipsoid, which is strictly convex. LayerNorm gives that, up to the small constant under its root. In GPT-2 small the states are within 5e-6 of it, and all distinct states tested were separated [computed by a reviewer]. Nets without biases (Llama style) need a plane through the origin; in SmolLM2-135M one existed in 4 of 4 tries [computed by a reviewer]. A detector that is silent on m random states is also silent on most new ones: a half-space in d dimensions that misses m random points has chance of order (d/m)·ln m [known: Vapnik and Chervonenkis].

**Proposition 7b: then no protocol can be certain.** *Suppose W allows large weights, and some setting with one neuron switched off reproduces all answers so far. Then step 4 can't pass while some context has a state outside the hull of the asked ones. No other protocol that is right for every T in the class can stop either.*

The setting with the neuron off, and the same with a detector of s₀, both survive and differ at s₀ by as much as the output layer allows (more than 2ε is enough). Any protocol gets the same answers from both, so it returns the same copy, and that can't be close to both. ∎ So if T has one truly spare neuron, certainty costs about one question per context. And if the check passes, no neuron was spare.

## Proposition 8: what the smallest fit gives

*Among the survivors take one with the fewest active parts (neurons, heads). Then no active part can be switched off, with the rest refitted within W, without some asked answer coming out wrong.*

Otherwise there would be a survivor with fewer active parts. ∎ This excludes idle parts only. A busy part, or all weights together, can also carry a trigger.

**Proposition 8b: certainty up to spare parts.** *Let m be the smallest number of active parts of any survivor, and suppose all survivors with m active parts agree within ε everywhere. Suppose T with its spare parts switched off, and the rest refitted, is a survivor with m active parts; call it T⁻. Then each of them is within ε of T⁻ at every context.*

T⁻ is one of them. ∎ (A swapped copy has as many parts as T, so it can't block this check.)

## Theorem 9: hidden dice cost n times K

*For every n and K there is a class of 2^K targets with this property. Let answers be tokens sampled with dice you don't see. Suppose a protocol gives, for every T in the class and with chance 1 − δ, a copy whose mean score is within λ of T's for every scaffold and grader on runs of n tokens. Then it needs, on average, at least about (1 − 2δ)²·n·K/(2 ln(1/(1 − 2λ))) answered tokens. For λ = δ = 0.1 that is 1.43·n·K.*

The class: K contexts, none the beginning of another, and at each of them one coin with chance ½ + a or ½ − a. The K signs are the secret. Everything else is known. The squared Hellinger distance of the two coins is h² = 1 − √(1 − 4a²) ≈ 2a². Choose a so that h² is just above ln(1/(1 − 2λ))/n.

Let T_i be T with coin i flipped. A scaffold that sends context i again and again sees two laws of runs with total variation at least 1 − (1 − h²)^n > 2λ. So no copy is within λ of both T and T_i for all graders. Hence "the copy is within λ of T" has chance at least 1 − δ under T and at most δ under T_i, and the two laws of the whole transcript are at least 1 − 2δ apart in total variation. 

Only answers at context i tell T from T_i. By the chain rule, which also holds when questions are chosen step by step, their divergence is E_T[N_i]·KL, N_i the number of answers at context i and KL = 2a·ln((1 + 2a)/(1 − 2a)) ≈ 8a² ≈ 4h². Pinsker: E_T[N_i]·4h² ≥ 2(1 − 2δ)². So E_T[N_i] ≥ (1 − 2δ)²/(2h²). Add up over the K coins. ∎ ("About" is for the ≈, exact as n grows.)

(The bound holds for every T in this class. The class is made on purpose. That an LLM's weights can hold such a list of coins is plausible, as they can memorise a few bits per weight, but not shown here.)

## Text with dice you choose

Suppose T returns one token, found by comparing a number u that *you* send with the running sum of its next-token chances in a fixed order. Each question tells whether a chosen running sum is above or below u. Halving the interval gives d decimals of that sum in d·log₂10 ≈ 3.3·d questions. ∎ For d digits of the *logarithm* of a chance p it takes about 3.3·(2d + log₁₀(1/p)), as p is the gap between two running sums.

If every u is aimed at the middle of the values the survivors still allow, a question gives about one bit. *In the setting of Theorem 5 at most K + 2m one-token questions are enough, m the number of running sums looked at.* Halving finds the value of one running sum among the values of the M survivors in at most log₂(M/M') + 2 steps, where M' of them share the true value. Add up over the sums. ∎ (In a toy with K = 18: 15.5 questions on average, at most 18.) That about K are enough at a fixed number of digits is judged. A random u gives far less.
