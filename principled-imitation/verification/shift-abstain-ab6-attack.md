# Attack on Ab6 (Theorem 7.11 of `proofs/shift-abstain.md` and Theorem Ab6 of the note)

This is an adversarial reading of the material that the lead added after the two reports on Ab5:

* Section 7.5 of `proofs/shift-abstain.md`: Setting 7.11, the rule RBat_ε, Theorem 7.11 with items 1 to 6 and its proof, Corollary 7.12 and Remark 7.13.
* Section 8.8 of that file, its row in the table of Section 0.1, and its Section 12.9.
* In `research/sections/shift-abstain.md`, Section 7.4 after Proposition Ab5: Theorem Ab6 with (a) to (c), its proof, "The price, and what it buys", and "What it does not say" (i) to (v).
* The sentences on Ab6 elsewhere in the note. I found these by assembling the note in the scratchpad: `research/sections/intro.md`, answer 6, the bullet "On a batch known in advance"; `open.md`, question 8; `related-work-final.md`.

I wrote my own script, `verification/code/shift-abstain_ab6_attack.py`, without reading the lead's script `proofs/code/shift-abstain_batch_runs.py`. I read only the lead's saved output, to compare it with Section 8.8. My output is `verification/code/shift-abstain_ab6_attack.out` (fixed seed, 64 seconds, well under 1 GB). Part letters below refer to that output.

**Verdict.** I found no counterexample to any item of Theorem 7.11 or to Corollary 7.12 as stated in the proof file. The proofs are correct. The one exception is a strict inequality in item 3 that reads 0 < 0 when the loop makes no step. Theorem 5.5(b) of `proofs/one-mind.md` gives exactly what items 3 and 4 use, with the version space restricted to H_b and the mixture over all of H. Item 5(b) re-runs the four steps of that proof correctly for the second rehearsal. The result is consistent with N2, with Theorem 4.5, with N4 and with N1.

No finding is FATAL. One finding is MAJOR: a summary sentence of the note, which says that a fresh task "is refused with probability below 4L·(b ln 2 + ln(1/δ))/(ε·n)". Read naturally, that sentence is false. There are three MINOR findings and five WORDING findings.

## Findings

### MAJOR 1. "A task drawn afresh … is refused with probability below …": the refused set belongs to a batch, and a fresh task that is submitted is refused far more often

**Sentences.**

* `research/sections/intro.md`, answer 6, bullet "On a batch known in advance": "With probability at least 1 − 2δ over the rehearsal, a task drawn afresh from the rehearsed law is refused with probability below 4L·(b ln 2 + ln(1/δ))/(ε·n)."
* Corollary 7.12 says "a task drawn from D₀ with fresh coins, independently of the batch, is refused with probability below ε′". The note's "The price, and what it buys" says "a task drawn afresh from the rehearsed law, independently of the batch, is refused with probability below ε′". These two have the qualifier but still say "is refused". The note's Ab6(b) says "This bounds the chance that one further task, drawn from D₀ independently of the batch, is refused"; the sentences after it there limit the claim correctly.

**What is wrong.** Item 3 is a statement about the set R of a given batch: a pair drawn independently of that batch lies in R with small probability. A task outside the batch is not processed by the rule. A task that is submitted is processed as part of some batch, and that batch has its own R, which contains it far more often. The summary sentence has neither the qualifier "independently of the batch" nor the words "the set depends on the batch". In its natural reading, it says that a fresh task submitted to the system is seldom refused. Item 3 does not say that, and it is false.

**Counterexample (part B3).** Take the class and the scaffold of N2: N = 1000 cells, L = 2, b = log₂(N + 2), δ = 0.1, mixture-driven rehearsal, human f₀. Submit a fresh task from D₀ as a batch of one task, with ε = 0.99.

| rounds n | the task is refused (frequency) | bound 2γ_Π/ε | mass of R |
|---|---|---|---|
| 400 | 0.915 | 0.186 | 0.0018 |
| 2000 | 0.215 | 0.037 | 0.0004 |

The same happens for every batch with ε·m < 1, as Ab6(b) and Remark 7.13(ii) say. The theorem is limited correctly; the summary sentence is not.

**Replacement** (intro, answer 6):

> With probability at least 1 − 2δ over the rehearsal, the set of tasks that the rule refuses for a given batch has probability below 4L·(b ln 2 + ln(1/δ))/(ε·n) under the rehearsed law; this bounds the chance that a task drawn afresh, independently of the batch, falls in that set, not the share of the batch that is refused, which for a small batch can be nearly all of it.

In Corollary 7.12 and in the note's price paragraph, replace "is refused with probability below ε′" with "lies in the set refused for that batch with probability below ε′".

### MINOR 1. "The rule refuses exactly those tasks" (the guard), and "tasks for which the rehearsal did not prepare are refused"

**Sentences.**

* Note, "What it does not say" (ii): "In a toy system with a guard on tasks that the rehearsal never drew, the rule refuses exactly those tasks (`proofs/shift-abstain.md`, Section 8.8)."
* Remark 7.13(i): "… a guard on tasks outside the rehearsed law is not refuted by the rehearsal, and the rule refuses exactly those tasks".
* Intro, answer 6: "tasks for which the rehearsal did not prepare are refused, possibly all of them".
* Price paragraph: "a task that the rehearsal did not prepare for is refused and not answered wrongly, up to the rate ε".

**What is wrong.** The rule refuses the guarded tasks only when they fill more than ε·m positions of the batch. Otherwise it delivers the run of h on every one of them. If the human is the guard, every one of those delivered runs is unfaithful, and they make up the whole budget ε·m. In Section 8.8(D), 23 of the 40 tasks are guarded and ε ≤ 0.3, so 23 > ε·m. That is why the lead's run refuses exactly those tasks. The sentences generalise one run.

**Counterexample (part F, my own toy).** Tasks a ∈ {0, …, 7}. The scaffold asks (a, 0), then ((a + y₁) mod 8, 1). The human answers the parity of a. The guard answers the opposite parity at (a, 0) for a ≥ 4 and agrees with the human everywhere else. A rehearsal on tasks a < 4 never asks an input (a, 0) with a ≥ 4, so the guard is in V with certainty.

* A batch of 40 tasks with 23 guarded tasks and ε = 0.6: nothing is refused. If the human is the guard, all 23 guarded runs are delivered unfaithful.
* With 12 guarded tasks and ε = 0.3: nothing is refused, and 12 runs are delivered unfaithful.

Item 1 holds in both cases.

**Replacement** (note (ii)):

> In a toy system with a guard on tasks that the rehearsal never drew, the rule refuses exactly those tasks when they fill more than a fraction ε of the batch (`proofs/shift-abstain.md`, Section 8.8); when they fill less, it delivers them, and if the human is the guard they are the unfaithful runs that (a) allows.

Make the same change in Remark 7.13(i). In the intro, write: "tasks for which the rehearsal did not prepare are refused when they fill more than ε·m positions of the batch, possibly all of them; otherwise they are delivered and may be the ε·m wrong ones". In the price paragraph, write "is refused, or counted among the at most ε·m unfaithful runs".

### MINOR 2. Item 3 has the factor 2T where T + 1 is true; the strict inequality fails at T = 0; the price can be halved

**Sentences.** Item 3: "On 𝓔_Π, for every batch of tasks, (D₀ × λ)(R) < 2T·γ_Π < 2γ_Π/ε". The proof: "(D₀ × λ)(R) ≤ Σ_{t≤T} (D₀ × λ)(Δ_Π(c_t)) < 2T·γ_Π".

**What is wrong.**

1. *The strict inequality.* If T = 0, then R = ∅ and "0 < 0" is false. My script found 17,222 batches with T = 0 (part B1). The conclusion "< 2γ_Π/ε" still holds.
2. *The factor.* Write U(g) := {(z, ρ) : τ_g(z, ρ) ≠ τ_f(z, ρ)}. Then Δ_Π(c) ⊆ U(c) ∪ U(h), so R ⊆ U(h) ∪ U(c₁) ∪ … ∪ U(c_T). The proof counts U(h) T times; it needs to be counted only once. On 𝓔_Π this gives (D₀ × λ)(R) < (T + 1)·γ_Π. T is an integer below 1/ε, so T + 1 ≤ ⌈1/ε⌉.

**Checks (part B1).**

* The bound mass(R) ≤ Σ_t u(c_t) + u(h) held on every batch tried on every reachable version space of 420 exact rehearsal chains.
* It is attained: with h equal to the human and k members that are each wrong on one task of their own, mass(R) = k/(k + 1), while 2T·max u = 2k/(k + 1).

**Replacement** (item 3, second sentence):

> On 𝓔_Π, for every batch of tasks, R ⊆ U(h) ∪ U(c₁) ∪ … ∪ U(c_T), where U(g) is the set of pairs on which τ_g ≠ τ_f. Hence R = ∅ if T = 0, and otherwise (D₀ × λ)(R) < (T + 1)·γ_Π ≤ ⌈1/ε⌉·γ_Π < (1/ε + 1)·γ_Π ≤ 2γ_Π/ε.

Corollary 7.12 can then take n ≥ 2L·⌈1/ε⌉·(b ln 2 + ln(1/δ))/ε′ rounds. That is half of 4L·(b ln 2 + ln(1/δ))/(ε·ε′) when 1/ε is an integer; for ε = 0.1 it is 2000·L·(b ln 2 + ln(1/δ)) against 4000·L·(b ln 2 + ln(1/δ)). If the lead keeps the present constant, it is enough to replace "< 2T·γ_Π" with "≤ 2T·γ_Π" in item 3 and in its proof.

### MINOR 3. Hidden assumptions about what the rule must know and do before it delivers anything

**Sentences.** The rule: "Deliver the run τ_h(z_i, ρ_i) for i ∈ S …". Setting 7.11: "(In use the tasks are given, and the rule draws the coins ρ_i itself before it delivers anything.)" The note's block has no counterpart of Ab5's "(iii) The batch must be known before any of it is answered".

**What is wrong.** The guarantees need three things that the note's block for Ab6 does not state.

1. All m tasks, and all their coins, must be fixed before any run is delivered. The counts of the loop use the whole batch. Example 7.9(c) shows that the obvious rule for one task at a time fails for inputs, and nothing is proved for tasks that arrive one at a time.
2. The rule must compute, offline, the complete run of every member of V on every pair, before any run is carried out. So a run must be a function of (z, ρ) and the answers alone, and computing it must have no effect. This holds for the closed scaffolds of the model. It fails for a scaffold whose steps act on the world or read from it.
3. Items 3 and 4 need coins drawn from λ, independently of everything else. Item 1 does not. If the coins are not the rule's own, for instance because a user can choose them or retry with other coins, items 3 and 4 do not apply.

The rule needs neither the task law D₀ nor n. It needs the bound b, as stated.

**Replacement.** Add to the note's "What it does not say":

> (vi) The batch, with its coins, must be fixed before any run is delivered, and the rule computes the whole run of every member of V on every task before it carries out any of them; so each run must be computable without side effects, as in a closed system. (b) needs coins that the rule draws itself.

### WORDING 1. Remark 7.13(ii): the qualifier "for a class that can change one input at a time" is not needed

**Sentence.** "… a task is refused whenever two members of V answer its run differently: for a class that can change one input at a time that is every task whose run meets, under h, an input at which some member of V differs from h."

**What is wrong.** The equivalence holds for every class. If c ∈ V differs from h at an input of τ_h, take the first such call: c's run follows h's up to that call and differs there. Conversely, the first call at which τ_c and τ_h differ is a call of τ_h at which c ≠ h. Part A2 checked this on all ordered classes of up to four functions on four scaffolds and found no failure. "Whenever" should also be "exactly when", as item 1 says.

**Replacement:**

> … a task is refused exactly when two members of V make different runs on it, that is, for every class, exactly when the run of h on it meets an input at which some member of V differs from h.

### WORDING 2. Remark 7.13(v): "each member that is not refuted is unfaithful with a probability of about L/N"

**What is wrong.** The human is a member that is never refuted, and its probability is 0. If the human is f_j, an unrefuted f_i with i ≠ j has u = 1 − (1 − 2/N)^L, which is about 2L/N (part E: 0.187 at N = 30, L = 3).

**Replacement:**

> On the class and the scaffold of N2, with N cells of equal mass, each member other than the human that is not refuted is unfaithful with a probability between about L/N and 2L/N, whatever n is, until its cell is asked; the bound of item 3 does not use this.

### WORDING 3. The price paragraph: the comparison with R1 uses δ for two things, and credits Ab6 with "one program"

**Sentence.** "Against R1, whose price L·K ln 2/δ is smaller, this buys three things: … and the delivered runs are those of one program."

**What is wrong.**

1. In the same paragraph δ is the confidence of the rehearsal, in n = 4L·(b ln 2 + ln(1/δ))/(ε·ε′). In "L·K ln 2/δ" it is a failure probability.
2. One program is not what the batch rule buys over R1. R6(b) already gives it, without refusals, at the price 2L·(K ln 2 + ln(1/δ))/n for the heaviest member that fits. The rule delivers the runs of that same kind of member.

**Replacement:**

> Against R1, whose price for an unfaithful-run probability ε′ is L·K ln 2/ε′, smaller, and against R6(b), which already gives one program, this buys two things: the unfaithful runs are bounded on every batch of tasks, with certainty, and not in expectation over tasks from D₀; and a task that the rehearsal did not prepare for is refused when such tasks fill more than ε·m positions of the batch.

### WORDING 4. The table of Section 0.1: "for a batch"

The row says "the set of pairs (z, ρ) that the rule refuses for a batch has probability below …". The event holds for all batches at once, and that is what Ab6(b) uses. Replace with "for every batch, the set of pairs (z, ρ) that the rule refuses for it has probability below …".

### WORDING 5. Section 12.9 ends with "Who checked the section is recorded below."

Nothing follows; the file ends there. Also, `research/orchestration/compile_referee_round.py`, row F4 of the reader, already says that Ab6 was "examined by two referees each (reports … shift-abstain-ab6-*.md)". That should be true before the record is compiled. Replace with a list of the reports that exist, or with "No report covers it yet" until they do.

## What I attacked and could not break

* **Item 1 and item 2, abstract and exhaustive (part A1).** The cases were:
  * ordered version spaces of 1 to 4 members with arbitrary run labels on up to 2 distinct pairs, and 1 to 3 members on 3 pairs (members with equal runs or equal functions included);
  * every human in V, and every choice of h (the theorem fixes h as the first member; the proof works for any choice);
  * every batch with repeated pairs up to length 6 (5 on 3 pairs);
  * every value of ⌊ε·m⌋, at and between the integers.

  That makes 4,292,372 cases with no violation of: at most ε·m unfaithful delivered runs; T < 1/ε, T ≤ m and T ≤ |V| − 1; the refused positions are exactly those in R; and for ε·m < 1, the delivered positions are exactly those on which V is unanimous and none is unfaithful. The bound ε·m is attained (ratio 1.0000). "Every other delivered run is the run that the human system makes" is exactly right: a delivered run either is τ_f or differs from it. Two members that are the same function, or that make the same runs, have the same Δ_Π, and only one of them can be taken.
* **Items 1 and 2 on concrete scaffolds (part A2).** I used four scaffolds whose next question depends on the task, on the coin and on the answers, with runs of lengths 1 to 3; one has no coins and one has a single task. On each I tried every ordered class of up to three functions of three inputs (repeats allowed) and 300 random classes of four, every human, h first or last, every batch of length up to 4 over the pairs, and ε on a grid of 20 values: 5,506,560 cases, no violation. Every V can arise, because a rehearsal can end with no question asked.
* **Item 3 (parts B1, B2).**
  * The claim (D₀ × λ)(Δ_Π(c)) ≤ u(c) + u(h) held for every c on every reachable version space.
  * I computed exact mixture-driven rehearsals as Markov chains on the set of asked inputs: 70 random instances with adaptive scaffolds and classes of 4 to 8 functions with random weights (W ≤ 1), mixture over all of H, V restricted to H_b with b ≥ K (sometimes b > K), δ = 0.45 and 0.2, n = 5, 20 and 60. The probability that some member of V has u ≥ γ_Π was at most 0.001 times 2δ. For the per-member bound of Theorem 5.5(b) it was at most 0.006 times 2δ.
  * The restriction to H_b only weakens the event, and ln(1/w(g)) ≤ b ln 2 and K ≤ b give γ_Π.
  * Item 3 is correctly limited to a task drawn independently of the batch (MAJOR 1 is about other sentences).
* **Item 4 (part C).**
  * I computed exactly, by dynamic programming over the counts, the probability of a refusal for i.i.d. batches. The cases were 300, with 1 to 3 members besides h, every p_c ≤ ε/e² and ε·m ≥ b ln 2 + ln(1/δ′). The largest ratio to δ′ was 0.085.
  * The proof uses p_c < 2γ_Π ≤ ε/e², which is exactly "ε ≥ 2e²·γ_Π"; the note's 14.8 is above 2e² = 14.78.
  * The count is right: |H_b| ≤ 2^b, so at most 2^b − 1 members differ from h.
  * The binomial step needs the pairs to be independent draws from D₀ × λ and independent of the rehearsal, and item 4 says so.
* **Item 5(b) (part D).**
  * I computed the second rehearsal exactly, from a reachable posterior, for 240 cells, half of them with one pair repeated m times; δ″ = 0.45 and 0.2, n′ = 3, 10 and 30. The bad event never occurred for the bound of item 5(b) (ratio 0.0000) and occurred at most 0.01 times 2δ″ for the per-member form.
  * I checked Steps 1 to 4 by hand. Step 2 needs w_D(f) ≥ w(f), which holds because ξ(D) ≤ W ≤ 1. Step 3 needs only that the asked call is uniform on {1, …, L}.
  * What "the first such member answers the whole batch" promises is right and no more: fewer than ε·m unfaithful runs, and no refusals because no rule is run. RBat run again may still refuse: in an instance with ε·m = 2.5, it refuses 4 of 5 positions although every member that fits is unfaithful at fewer than ε·m positions (part D). Neither text claims otherwise.
* **Corollary 7.12** follows from item 3, and **Remark 7.13(iii) and (iv)** are right. For outcomes, items 1 to 4 hold with the same proofs.
* **Consistency with the lower bounds (part E), on the class and the scaffold of N2** (N = 24, L = 3, the weights of N2, h = f₀).
  * Under every member, I estimated σ(f), the expected fraction of a batch of m i.i.d. tasks that is delivered with an outcome other than the human's, and a, the expected refused fraction under f₀, for n = 0 to 48 and four pairs (m, ε). Through the reduction from r runs to one run of N2d, the inequality of the proof of Theorem 4.5, Σ_c σ(f_c) + L·σ(f₀) ≥ (N − n)·p − L·a, held in all 20 settings. At n = 0, when nothing is refused, it holds with equality in expectation; the estimates differ by 0.001 there.
  * So the rule trades silent failures for refusals exactly within the limit of Theorem 4.5. Proposition N4 is met: with ε·m < 1 it refuses wherever a member that fits differs. N1 is met: a task whose run meets an unasked cell is answered only within the budget ε·m.
  * The stated price does not undercut N2; it is far above what this class needs. Item 4 needs n ≥ 4e²·L·(b ln 2 + ln(1/δ))/ε (9,928 rounds at ε = 0.05). Asking all 24 cells settles the human. The inequality of the proof of N2 asks for at least 12.7 questions for a failure of 0.05 per run. No sentence of the note claims more on this class.
* **Remark 7.13(i)** ("Item 1 … holds for every batch of tasks, from any source, and with certainty") is right under the standing hypotheses: f ∈ H, f deterministic, b ≥ K. **Remark 7.13(ii)** on batches of one task is right, up to WORDING 1. The note's "the tasks may come from anywhere" ((a), "for tasks from anywhere") is right for item 1.
* "No further question is needed as long as the check of (c) passes" is right. It is item 5(a): the guarantee is then at most ε·m unfaithful runs, with certainty.
* "The delivered runs are those of one program" is right: they are runs of h. WORDING 3 is only about crediting this to the batch rule.
* The case with no coins and the case of a batch that repeats one pair are covered by A1, A2 and D.

## What I did not look at

* The proof of Theorem 5.5 in full: I read its four steps and checked the ones that item 5(b) re-runs, but I did not re-check Lemma 1.5 of `proofs/one-mind.md` or (E2) and (E3).
* Whether the scaffold model of `proofs/one-mind.md` is the same as Section 1.1 of `proofs/shift-abstain.md`. I took from the text that it is the same for functions, which never abstain.
* The lead's script and the numbers of Section 8.8 (A) to (C). I did not reproduce them; I compared only the statement of (D) with my own guard.
* Item 6 beyond the remark that it follows from items 1 to 3.
* Theorem 7.6 and Ab5 themselves, beyond what Theorem 7.11 uses. The two earlier reports cover them.
* Bounds for scaffolds with stochastic humans, and the compute needed by the rule.
* Literature: I made no search for prior work on a batch rule over whole runs. The note says that no search was made.
