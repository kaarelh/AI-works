# When answers are text only: a fallback for situations you can list

From the reviewing session that took the angle "text only". I rechecked the proof line by line. It gives less than `../note.md`: an average guarantee in each listed situation, not correctness on every input.

**Setting.** T is deterministic: same context, same reply. (Greedy decoding, or the dice are part of the question.) The learner has a prior π over models, and the models with exactly T's replies have weight at least 2^−K. With a public formula and R weights of b bits, the uniform prior gives K = bR.

A **situation** is a public random procedure that outputs a question. It may run the current copy. Examples: "draw a task of this family, let the *copy* make all n calls of the scaffold, output a random one of them"; "the same, with false replies planted"; "a call that a public rule flags as critical". Let m ≥ 2 be the number of listed situations, and err_j(c) the chance that copy c replies differently from T in situation j, *when c itself is driving*.

**Protocol.** ρ is the prior restricted to the models that gave all of T's replies so far. The copy c always writes the next token that is heaviest under ρ. Give each situation weight u_j = 1, and put γ = 0.29. In each of N rounds:
1. Pick situation j with chance p_j = (1 − γ)·u_j/Σu + γ/m, and draw its question against the current copy.
2. Ask T. If the copy would have replied differently, multiply u_j by exp(γ/(m·p_j)).
3. Remove the models whose reply differs from T's.

Afterwards use the copy of a uniformly random round, frozen.

**Theorem.** For every T, and every situation j on the list: **E err_j ≤ (2K + 6.9·m·ln m)/N.**

So the size of T and the number of situations *add*. Listing a million strange situations costs little next to K. The number of calls n per run does not appear.

*Proof.* (a) *At most K mistakes.* Suppose the copy's reply differs from T's. At the first token where they differ, the text before is common to both. T's token there isn't the heaviest, so models that write it weigh at most 1/2. Every model with T's whole reply writes it. So step 3 leaves at most half the weight. T's own models, of weight 2^−K, are never removed.

(b) *The choice of situations.* Let g_{t,j} be the error chance in situation j in round t given the past, G_j = E Σ_t g_{t,j}, and G* the largest G_j. Let M ≤ K be the number of mistakes seen, X_t = 1 if round t shows one, and ĝ_{t,j} = X_t·1[j picked]/p_{t,j}, whose mean given the past is g_{t,j}. Put η = γ/m, so ηĝ ≤ 1. Let U = Σu and q_j = u_j/U ≤ p_j/(1 − γ). From e^z ≤ 1 + z + (e − 2)z² for z ≤ 1,

 ln(U_{t+1}/U_t) ≤ η Σ_j q_j ĝ_{t,j} + (e − 2)η² Σ_j q_j ĝ²_{t,j}.

The first sum is at most X_t/(1 − γ). The second has conditional mean at most Σ_j g_{t,j}/(1 − γ). On the other side Σ_t ln(U_{t+1}/U_t) ≥ η Σ_t ĝ_{t,j} − ln m for every j. Take means, use Σ_j G_j ≤ m·G*, and multiply by (1 − γ)/η:

 (1 − γ)·G_j ≤ E M + (e − 2)γ·G* + (m ln m)/γ.

For the j with the largest G_j this is (1 − (e − 1)γ)·G* ≤ E M + (m ln m)/γ. With γ = 1/(2(e − 1)) ≈ 0.29: G* ≤ 2·E M + 4(e − 1)·m ln m. Divide by N. ∎

(The bandit is Exp3 [known: Auer and others 2002]; (a) is the halving argument. Learning one rule for many fixed distributions at the price of a sum is known as multi-distribution learning [Haghtalab, Jordan, Zhao 2022, arXiv 2210.12529]. Here the situations may be driven by the copy.)

**Long runs.** Suppose a run survives unflagged bad calls in this sense: any policy that replies as T on flagged calls loses at most κ times the share of its own calls that differ from T's. List the two situations "a random call of the copy's run" and "a random flagged call" for each job, with at most C flagged calls per run. Then the copy's expected loss on the job exceeds T's by at most (κ + (1 + κ)C)·(2K + 6.9·m ln m)/N. There is no n. Without some such forgiveness the factor n is needed in general.

**What it doesn't give.** In each listed situation a small share of replies may be wrong, and wrong on purpose. Outside the list nothing is promised without trusting the prior.
