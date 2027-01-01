# Claim, draft 1 (1 January 2027). Written before the proofs were attacked and before the experiments.

## 0. Idea in three sentences
An LLM is a short public program F (the forward pass) with R secret real constants w* (the weights), and the forward pass has no "if": it is an analytic function of its inputs and its weights. So don't predict T, *solve for it*: ask until the answers, read to many digits, overdetermine the constants. Then nothing is left for a prior to decide, malign copies are refuted like all others, and "out of distribution" has no special status, since an analytic function that agrees with T to all digits on generic contexts agrees with it everywhere.

## 1. Problem LLM-COPY
* Public: F : S x W -> R^p. S = allowed contexts (say all token strings of at most l tokens), W a box in R^R, F(s;w) = the logits at all positions of s (numbers per answer: p).
* Secret: w* in W. T = F(.;w*).
* The learner picks s in S and gets T(s) rounded to precision eta. Unlimited compute. Cost = number of questions.
* Goal: with chance 1-delta output T' with sup over ALL s in S of |T'(s)-T(s)|_inf <= eps.
The goal names no distribution: that is what "even out of distribution" means here. Consequence for long runs (Prop. R): if T is sampled from, any scaffold, any tasks, any grader, named or not, n tokens in all: TV(run of T', run of T) <= (eps/2) sqrt(n).
Variants: (V2) F unknown; (V3) answers are sampled text only; (V4) F has ifs (ReLU, top-k routing).

## 2. Protocol FIT-AND-CHALLENGE
1. Ask N0 random contexts (ordinary text and random token strings), N0*p >= 2R.
2. Let W_t = all w that reproduce every answer so far to within rounding, and have no more live parts than the smallest such w.
3. If two members of W_t differ by more than eps at some s in S (search ALL of S and W_t), ask T at the worst such s and go to 2. Otherwise release any member.

## 3. Claims
**Prop R.** as above. Proof: KL per token <= eps^2/2 (Hoeffding's lemma, log-ratio range 2 eps), chain rule, Pinsker.
**Thm 1 (if-free programs, every hypothesis, no prior).** X open connected in R^m. Countably many codes c, F_c : X x R^{R_c} -> R^p real analytic, R_c <= R. N >= 2R+1 questions x_i iid from any law with a density on X. Then with probability 1, for all c,c',w,w': agreement at x_1..x_N implies agreement on all of X. (For one fixed T whose weights were drawn from a law with a density, R+1 suffice.) Proof by dimension count; for one code this is Sontag 2002.
**Thm 2 (no room, programs with ifs, tokens allowed).** Fixed contexts x_1..x_N of any kind. rho = generic rank of w -> (F(x_i;w))_i. For almost every w*, no program whatever (countably many codes, ifs allowed, piecewise C^1 in its constants) with fewer than rho real constants reproduces T's answers. So a copy, malign or not, has to contain all of T that shows, and malice can only sit in the code.
**Thm 3 (the weights cancel).** Hypothesis (c,u): prefix code c, weight 2^-|c|, constants u uniform on b-bit grids. T = (c*,u*), u* uniform, and the answers y pin c* (all u that fit agree on S). Then E[posterior odds of hypotheses that differ from T somewhere on S] <= sum_c 2^{|c*|-|c|} pi_c, pi_c = chance that c with random constants passes for some member of the c* family on all asked contexts and differs from it somewhere on S. R, K, N and the length of runs do not appear: malign risk sits in the few thousand bits of the forward pass, not in the 10^12 bits of the weights. With public code the sum is 0.
**Thm 4 (sound, whatever happens).** If no network smaller than T reproduces T's answers ("T has no idle part"), a released copy is within eps of T on all of S. No prior, no genericity. If T has idle parts, the copy is within eps of every smallest fit, such as T with the idle parts deleted (when deleting them changes no asked answer).
**Thm 5 (the worst context is no worse than the average one).** Linearised at w*, J_s = dF(s;w*)/dw. There is a law D* on at most rho(rho+1)/2 contexts with sup_s tr(J_s M^-1 J_s^T) = rho, M = E_{D*} J^T J (Kiefer-Wolfowitz 1960). So least squares with independent errors of size eta per number, N questions from D*, has expected squared error summed over an answer <= eta^2 rho/N at EVERY context. Sampled text: KL per token <= rho/(2N) at every context, the same as the in-distribution rate.
**Thm 6 (what can't be dropped).** One idle threshold unit in T, or an "if", brings back a needle: about |S| questions. And about rho/p questions are needed by any protocol, since the answers must carry rho reals.
**Sizes.** numbers per answer = d * length. GPT-2 small: 1.24e8/(768*1024) = 158 contexts. 1e12 weights, d = 1e4, 1e5 tokens: 1,000 contexts.

## 4. What is assumed about a real LLM, and how to test it
A1 logits are returned, with some digits. A2 forward pass public. A3 no idle parts at precision eta. A4 no "near needles": twins that match T to within eta on the asked contexts and differ by eps somewhere. In exact arithmetic A4 is Thm 1; at finite precision it is a claim about conditioning.
Tests: (a) tiny transformers, all contexts enumerable, all fits found by restarts: is there a threshold at N*p ~ R past which every fit is right everywhere? (b) a model with a planted backdoor: does a copy fitted to clean answers only have the backdoor? (c) search for malign twins by optimisation: smallest visible error against N. (d) census of idle parts in real open models.

## 5. Kill rules
* K1: past N*p = 4R there are fits, to 1e-6, that differ from T by more than 0.1 at some enumerable context, in more than 10% of targets without idle parts. Then A4 is false at the scale we can check.
* K2: in real LLMs with smooth activations more than 1% of neurons are idle at 1e-5 on ordinary contexts. Then A3 is false as stated.
* K3: Thm 1, 2 or 3 is wrong as stated.
* K4: the claim is known in this form: then cite and say what is added.
