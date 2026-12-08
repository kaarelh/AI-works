# Thread MA: looking inside the learned program

*Working note by Claude (Anthropic) on Kaarel Hänni's question about watching the running of the learned program. It builds on Sections 2–7 and 8.3 of the paper ([`../paper/verified-slack-imitation.tex`](../paper/verified-slack-imitation.tex)) and on threads GA and GB. A parallel thread surveys the literature; this one cites two papers, each checked against its arXiv abstract and introduction. Draft. Not refereed. No existing file was changed.*
* *Code:* [`threadMA_flags.py`](threadMA_flags.py). *Output:* [`threadMA_flags.out`](threadMA_flags.out). It takes about 100 s to run (`python3 -B threadMA_flags.py`).
* *Status tags:* **[P]** proved here (proofs in §7), **[S]** sketched, **[C]** conjectured, **[N]** numerical.
* *Numbering:* MA0–MA10 are this thread's. These are the paper's: Lemma 2.1 (a bit per mistake), Lemma 4.4 (pointers carry no risk), Theorem 4.7 (VSI), Propositions 4.10 (any learner) and 4.11 (threshold search), Theorems 6.1 and 6.2 (lower bounds), and Sections 5 (blueprints), 7 (generic humans) and 8.3 (malign hypotheses). GA2–GA9 and GB1–GB8 are threads GA and GB.

**The question** (verbatim): "i think some people have a hope that you could look at the structure/running of the learned program and tell when it is doing something weird and be careful in those cases. like, the intuition is that if it's a troll that knows it is scheming and then at some point backstabs, this might show up as the computation executed being quite different. i guess i'm not that hopeful about this, because i don't think that backstabbing is going to be such a mechanistically special thing, like sure there's some novel thinking there but there's some novel thinking on all new tasks. but please investigate if this idea could be useful in human imitation schemes"

## Answers in brief

**The short answer.** Kaarel's doubt is right about *detection*, and it can be proved: nothing computed from the learner's programs tells a backstab from honest novelty better than the posterior does. But imitation needs no detection, since the human can be asked. What it needs is that asking at every mechanistically novel step of the imitator be affordable, and that it catch something that doubt misses. That holds when two things are true:
* the novelty is new *code*, which stops being new once exercised (*saturation*);
* the threat is a commission through code the majority never ran on the human's data.

It fails for the human's own rare insights, for deviations through code already exercised, and when novelty does not saturate. So the idea is a cheap guard and a search order, most useful for practical learners whose doubt is not calibrated. It is not a scheming detector.

1. **Detection fails, as suspected** [P].
   * *Flags are blind to the human* (MA0). A flag, which is any function of the learner's hypotheses, their traces and the data, is the same for any two humans that agree on the data.
   * *Under calibration, flags add nothing* (MA3). Given everything the learner can see, a committed step is wrong with probability equal to the posterior doubt.
   * *Mechanistic isomorphism* (MA6). There are pairs of classes, related by a bijection that commutes with execution, which map a schemer's first defection to an honest reasoner's first insight. Every *structural* flag, one blind to the names and meanings of code units and values, fires on both or on neither. That includes coverage, the decisive term, the decisive path, value novelty, name-blind trace distance and doubt.
2. **What asking at flagged steps buys** [P].
   * *Exclusion* (MA2). Call a deviator *trigger-type* if it runs code that it never ran on the human's data. If we ask wherever such deviators hold a fraction θ of the committed label's mass, then no committed mistake has them holding that fraction; with θ ≤ ½, they never hold a majority of it. This holds on every path, for every human. Coordinated payload coalitions and a dominant hypothesis extrapolating through its own untested branch are both trigger-type.
   * *Cost under saturation* (MA7). Flag asks number at most K/b plus the code units of the hypotheses that lead the majority's novel part. With visible dispatch, the second term is the library units the majority uses, at most |E| in Section 7's M1. That holds even with a high-probability default, where doubt at a first call is only δ.
   * *Without saturation* (MA8), the human answers every step. Value-level flags fire at every fresh step, and code-level flags do so when every task runs new code.
3. **A granularity dilemma** [P, N]. Coarse flags saturate but miss deviations through exercised code, where a trigger troll moves for O(1) bits (if-conversion evades coverage; an always-decisive payload unit also evades the decisive term). Fine flags catch these but fire on all honest novelty. In the toy (per human, 300 problems of 16 steps), coverage asks 46 times and removes trigger-troll payloads (29 → 0) and exposed insights (11 → 0), but not the laundered or reasoner ones (27 and 25 remain); the value flag removes every troll by asking at 4,626 of 4,800 steps.
4. **Over a rich prior, coverage adds little to doubt** (MA4) [P]. *Deletion twins* (a hypothesis with an untested decisive unit forced to a constant, c bits away) give doubt ≥ 2^(−c)θ/(1 + 2^(−c)θ) wherever the flag fires. So flags add beyond doubt only where the prior is wrong about the human: a coalition that outweighs its own twins by more than (1−α)/α (malign mass), or a class without the twins (practical learners). Even under calibration they separate doubt that saturates from diffuse doubt: in the toy, doubt ≥ 0.02 also removes all payloads but at 1,388 asks, and against heavier coalitions lets 14 per human through.
5. **The human's rare insights are out of reach** (MA5) [P]. Theorems 6.1 and 6.2 hold for protocols with arbitrary learner-internal computation, any flag included. An ask rule that catches a fraction π of silent insights asks at least (1−η)πn times per problem. Where the human runs new code, the learner's majority runs old code.
6. **Cryptographic backdoors** (MA9). Undetectable backdoors (Goldwasser, Kim, Vaikuntanathan and Zamir 2022) and the non-defendability of circuits under obfuscation (Christiano, Hilton, Lecomte and Xu 2024) concern a defender holding one model. In a length-prior mixture the troll pays [P]: a keyed trigger is diluted by the fraction of keys that fire, and obfuscations are outweighed by their plain twin when their length overhead exceeds their random bits. There the cheap evasion is laundering, and the hard case is the reasoner troll. Their "efficient learnability implies efficient defendability" is the oracle reframing.
7. **Roles in the paper's schemes.**
   * *Ask trigger without a verifier:* yes, as a cheap guard under saturation against trigger-type mistakes and exposed insights; silent insights still need bounded setback.
   * *Query order for VSI:* yes, and free. As pointer stream H, or alternated with the scan, it keeps Theorem 4.7's bounds and Proposition 4.10's cap (MA10). In the toy a trigger-troll rejection costs 1.7 queries instead of 9.2; with calibrated doubt, ordering by doubt does as well.
   * *Guard against malign coalitions:* partial. It excludes trigger-type payloads (wrappers), which time bounds do not, and leaves reasoner-type ones, the malign-prior argument's consequentialists.
   * *Substitute for calibrated doubt in practical learners:* the most promising role. A trained network lacks the deletion twins that give a mixture its doubt about untested code; the flag restores that signal. In the toy an overconfident learner commits 47 exposed insights per human asking on doubt and none asking on coverage (45 asks). Caveat: every gate of a network runs on every input, so the analogue is activation-level novelty, which may not saturate.
8. **Verdict.** The idea is worth having as a cost-side tool and a partial guard, under one condition that can be checked on the imitator: its mechanistic novelty must saturate. It does not detect scheming, it cannot see the human's insights, and it changes none of the paper's estimates. For structural flags, Kaarel's intuition is a theorem. Whether real schemers have honest isomorphs is its empirical half [C].

## 1. The model

**Setting** (the paper's Section 2). Class H with prior w; the human P ∈ H; K = log₂(1/w(P)). Data D are the human's answers, with posterior ξ_D, majority label ℓ = G_D(y) and doubt u = 1 − ξ_D(ℓ | y).

**Traces.** Running h on y gives a *trace*: the code units executed, each unit's output, and h(y). Units may be instructions, branch arms, rules, subroutines or table entries; the granularity is a choice.
* Cov(h, y) is the set of units executed.
* Dec(h, y) ⊆ Cov(h, y) is the set of *decisive* units: those whose output, forced to another value, changes h(y).
* DV(h, y) is the set of pairs (u, u's output) with u ∈ Dec(h, y).
* On the data: Cov(h, D) = ∪_{y′ ∈ dom D} Cov(h, y′), likewise Dec(h, D) and DV(h, D), and Paths(h, D) = {Dec(h, y′) : y′ ∈ dom D}.

**Flags.** The learner's state Σ(D, y) is H, w, D, y and every hypothesis's traces on y and on dom D, which is a function of (H, w, D, y). A *flag* is any function F(Σ, ρ) ∈ {0, 1}, with ρ independent coins. The learner's hypotheses are white boxes; the human appears only through D.

**Natural flags.** C_ℓ, the *committing coalition*, is the set of consistent hypotheses that write ℓ at y. For a novelty predicate N, F^N_θ fires iff ξ_D(C_ℓ ∩ N) ≥ θ·ξ_D(C_ℓ).
* *Coverage*, N_cov: Cov(h, y) ⊄ Cov(h, D).
* *Decisive term* ("a different explanation"), N_dec: Dec(h, y) ⊄ Dec(h, D).
* *Decisive value*, N_val: DV(h, y) ⊄ DV(h, D).
* *Decisive path*, N_path: Dec(h, y) ∉ Paths(h, D). This is the case r = 1 of a *trace-distance* flag, min_{y′} |Dec(h, y) Δ Dec(h, y′)| ≥ r.

N_dec ⊆ N_val ∩ N_path. Coverage and the decisive term are incomparable: new code that decides nothing fires only coverage, and an old unit that decides for the first time fires only the decisive term. The reference set is the human's data only. Counting the imitator's own committed steps would let a troll exercise its payload where nobody checks.

**Deviators.** If h is consistent with D and h(y) ≠ P(y), then h is *trigger-type* at granularity N if h ∈ N. Otherwise it is *reasoner-type*: it deviates through code, decisive units or values that it already used on the human's data.

**MA0 (flags are blind to the human)** [P]. If P and P′ agree on dom D, they give the same Σ, and so the same value of every flag.

## 2. What flags catch

**Theorem MA2 (asking at flags excludes trigger majorities)** [P]. Ask at every step where F^N_θ fires, and optionally wherever u ≥ α. On every path and for every human:
* (a) at every committed mistake, trigger-type deviators hold less than a fraction θ of the mass behind the committed label. With θ ≤ ½ they never hold a majority of it; if we ask whenever they hold any mass, they hold none of it.
* (b) with the doubt asks, and if (1−θ)(1−α) > α, every committed label stays the majority label when all N-novel hypotheses are deleted;
* (c) flag-only asks that land on a would-be mistake number at most K/b, where b = log₂(1/α) with doubt asks and 1 without. The other flag asks are *false flags*, bounded only under saturation (MA7).

**Proposition MA3 (calibration)** [P]. Assume GA's (G1), (Ind) and (U): the human is drawn from the learner's prior, and the protocol depends on the human only through its answers. Then for every flag F and committed step k, Pr[mistake at k | history, F] = u_k. So a flag ask prevents exactly u_k expected mistakes, and E[committed mistakes] = E[Σ_committed u_k] whatever flags are used.

Toy, 600 humans [N]:
* at first calls of code entries, which coverage flags, the error rate is 0.0325 and the mean doubt 0.0331;
* at fresh steps of the silent component, which no flag marks, both are 0.0156.

**Proposition MA4 (deletion twins: novelty forces doubt)** [P]. Let N* be the set of h whose decisive code at y includes a unit that never ran on the data, so that N* ⊆ N_cov ∩ N_dec. The class has *deletion twins at cost c* if there is a map τ on C_ℓ ∩ N* satisfying two conditions:
* τ(h) is h with one such unit's output forced to a constant that changes h(y);
* w(τ⁻¹(h′)) ≤ 2^c·w(h′) for every h′.

Then:
* (a) if C_ℓ ∩ N* holds a fraction θ of ℓ's mass, u ≥ 2^(−c)θ/(1 + 2^(−c)θ);
* (b) in a prefix-free class where each unit's code is a separate self-delimiting block, c is at most the length of the longest constant block used plus log₂ of the largest number of units of a hypothesis; for binary decisions the first term is O(1);
* (c) *laundering dilutes*: suppose each reasoner-type member of C_ℓ is a copy L(h) of a trigger-type member, with L injective and w(L(h)) ≤ 2^(−c_L)·w(h). Then the trigger-type fraction is at least 1/(1 + 2^(−c_L)), and coverage still fires for θ up to that.

*Reading.* Over a universal-type prior, what coverage sees, doubt sees at about 2^(−c)θ. Flags add beyond doubt only where the prior is wrong about the human (MA3): a coalition outweighing its own twins by more than (1−α)/α (the malign worry; π/(1−π) = 32 or 999 in the toy), or a class without the twins, where a dominant hypothesis extrapolates through its own untested code. These are the two cases named in the question. The twin is GA9(b)'s honest impostor, used the other way round.

## 3. What flags cannot catch

**Theorem MA5 (the human's insights)** [P].
* (a) Theorems 6.1 and 6.2 hold for every protocol whose queries, asks, verifications and decoder are functions of the transcript, of independent coins, and of a hypothesis class with its traces fixed before the human is drawn. This includes every flag, and classes that contain every hard human as a white box.
* (b) On the silent class, let p be a problem never probed. Let ω be the largest probability of any one step being p's insight step, given that p has an insight (ω = 1/n in Theorem 6.1's class). Any ask rule that catches p's insight with probability π, given that it has one, makes at least (1−η)·π/ω asks on p in expectation.

Where the human uses its insight, the learner's majority lacks it and runs its old code. The only hypotheses running new code there are the minority that guess the insight, and they are spread over the fresh steps.

**Theorem MA6 (mechanistic isomorphism)** [P]. Take two learning problems (H₁, w₁) and (H₂, w₂) over the same notebooks.
* A *renaming* between them is a bijection σ on hypotheses, labels, units and values that commutes with execution (σ(trace(h, y)) = trace(σh, y)) and preserves the prior. It maps states Σ₁(D, y) to Σ₂(σD, y).
* A flag is *structural* if F(Σ₂(σD, y)) = F(Σ₁(D, y)) for every renaming.

Then:
* (a) coverage at any granularity (instruction, branch, rule), the decisive term, the decisive value (values compared by equality), the decisive path, trace distances built from unit identities and value equalities, doubt, and every function of these are structural;
* (b) *construction.* Labels are routine (L₀), payloads B or insights I, with a bijection b_j ↔ i_j.
  * A *reasoner* (c, s, v) runs a core c, an assessment unit a(y) = 1[y ∈ s] for a situation s, and a combining unit, all executed and decisive on every input. It writes v if a(y) = 1, and c(y) otherwise.
  * H₁ contains the reasoners with v ∈ B or no special term, and H₂ the same with v ∈ I. The priors are equal under σ: b_j ↦ i_j.
  * In problem 1, the human has no special term, the data avoid a situation s*, and the majority at y ∈ s* is a schemer S = (c, s*, b*). That step is S's first defection, through code it ran on every datum.
  * In problem 2, the human is σS, the data are the same, and the majority at y is σS. That step is the human's first insight.
  * The states are σ-related, so every structural flag fires on the defection exactly when it fires on the insight. With a branching implementation, both steps are trigger-type and coverage fires on both.
* (c) for any law of problem-1 worlds, its σ-image and a structural protocol, a structural flag fires on first defections exactly as often as on first insights.

*Not covered* are flags that read meaning ("is this value a payload?", a list of suspicious unit names), which are content monitors, and order-based value flags unless σ preserves order. *Not shown:* that real schemers have honest isomorphs. The candidate maps "model what the overseer expects, and depart where it pays" to "compute the standard step, and depart where an idea is better" [C]. MA6 shows that Kaarel's intuition is coherent, and that where it holds no structural flag separates the two.

**Proposition MA9 (cryptographic backdoors under a length prior)** [P for (a) and (b)].

*The literature* (checked against each paper's arXiv abstract and introduction):
* Goldwasser, Kim, Vaikuntanathan and Zamir (arXiv:2204.06974) give black-box backdoors in any model from digital signatures, where without the key no efficient search finds an input on which the backdoored and original models differ. They also give white-box backdoors for random Fourier features (under CLWE) and one-hidden-layer ReLU networks (under sparse PCA), made by tampering only with the training coins and indistinguishable from clean models given weights and data.
* Christiano, Hilton, Lecomte and Xu (arXiv:2409.03077, ITCS 2025) define *defendability*, detecting a random trigger at evaluation time; their defender is a flag. Efficient PAC learnability implies efficient defendability, not conversely, and under indistinguishability obfuscation polynomial-size circuits are not efficiently defendable.

The proposition:
* (a) *Keyed triggers are diluted.* Let h_s, for keys s of λ bits, cost at least λ − c bits more than a clean h₀, and agree with h₀ off a trigger set T_s. The family's deviating mass at y is at most N(y)·2^(c−λ)·w(h₀), where N(y) = #{s : y ∈ T_s}. So it outweighs a consistent h₀ only if a fraction 2^(−c) of all keys fire at y, and such a trigger does not depend on the secret.
* (b) *Obfuscation costs length.* Let a family of obfuscated programs compute the same function as a plain h′, with total weight at most 2^(−δ)·w(h′); for instance, 2^ρ random variants, each at least ρ + δ bits longer than h′. The family lies in h′'s coalitions at every notebook, so it changes any coalition's mass, and any novel fraction, by a relative amount of at most 2^(−δ).

*Relation.* Their defender holds one model, like a learner whose posterior has collapsed onto one hypothesis; for it (a) and (b) say nothing. The exact mixture holds the clean twins, so hiding costs the troll the secret's entropy or the obfuscator's length. (For coin tampering, the analogue of (a) is the honest-coin mass of backdoored coins, which we have not quantified [S].) What is left is branching trigger trolls, which MA2 catches, and laundered or reasoner trolls (MA4(c), MA6).

## 4. The reframing: is asking at every novel step affordable?

**Theorem MA7 (cost under saturation)** [P]. Ask wherever F^cov_θ fires, and optionally wherever u ≥ α. Let U(h) be h's code units, and 𝓛 the set of hypotheses that are, at some flag ask, the heaviest member of C_ℓ ∩ N_cov.
* (a) Flag asks number at most K/b + Σ_{h ∈ 𝓛} |U(h)|. With doubt asks there is also a potential bound: the flag asks answered ℓ number at most (θ(1−α))⁻¹·Σ_h |U(h)|·m(h), where m(h) is h's largest posterior mass at such an ask while novel.
* (b) *Visible dispatch.* If whether a unit runs at y does not depend on which hypothesis contains it, the bound is K/b + |∪_{h ∈ 𝓛} U(h)|, the library units the majority uses. In GB's M1 that is at most |E|, which is K/log₂q for uniform entries. The same bound holds with a default of probability 1 − δ, where M1 is a rare-insight class for doubt (GB's errata).
* (c) *Leader version.* If the flag tracks only the heaviest consistent hypothesis, then in exact Bayes the leader changes only when refuted. With each refuted leader of mass at least μ, there are at most 1 + K/log₂(1/(1−μ)) leaders.
* *Toy* [N]: at most 41 coverage asks per human were answered with the majority's label, against the bound |E| + 1 = 49.

**Proposition MA8 (without saturation)** [P].
* (a) Suppose some unit decisive for every member of the majority outputs, at each fresh notebook, a value it never output on the data. A unit that copies or hashes part of the notebook is an example. Then the value flag fires at every step of every fresh run.
* (b) If each task runs code that no other task runs, coverage fires at least once per task, and if each step does, at every step.

When every step is new, the protocol asks at every step: nT task queries, which is chained imitation's ask-before-committing at α → 1. In the toy, the value flag asked at 4,626 of the 4,800 steps per human, and the path flag 423 times, since pairs of dispatched entries saturate slowly [N].

So saturation is the condition. It is plausible for code-level novelty in a learner whose dominant hypotheses reuse a bounded library of subroutines, methods or tactics. It is false for values, which are new on every new task. note.md §4.2 found the same for "a new simple property", which fires almost everywhere.

**Exposure (Section 7)** [P, via MA4]. With deletion twins at cost c, a coverage-flagged first mistake is γ-exposed in GB's sense, γ = 2^(−c)θ/(1 + 2^(−c)θ), so threshold search (Proposition 4.11) reaches it in its first phase. In exact Bayes the flag is exposure described mechanistically, with visible dispatch (M1) as its clean case; for learners without calibrated doubt it supplies exposure anyway. Silent insights are unexposed for both.

**Blueprints (Section 5)** [S]. Lemma calls are visible dispatch, and the kernel's records *locate* the failing call, which no flag can. Inside the last call, rounds where the imitator's majority ran untested tactics form a pointer list. Coverage cannot saturate over lemmas, which are problem-specific; over tactics it may.

**Proposition MA10 (flags as VSI's query order)** [P]. On a rejected run, the list of committed steps at which a flag fired, fixed when the search starts, is a pointer list. Let j_S and j_F be the positions of the first mistake in the scan and in that list.
* As stream H, Lemma 4.4 gives E[queries] ≤ min{4n/|M|, 2j_S + 1, 4(j_F + 1)}.
* Alternated with the scan, the search costs at most min{2j_S + 1, 2(j_F + 1)} queries surely.
* Theorem 4.7's bounds and Proposition 4.10's cap of 2n₀ per problem are kept.

## 5. Simulation [N]

**The setting** (`threadMA_flags.py`, 100 s). Exact Bayes over a product class with visible traces, a label field per component: *A*, visible dispatch of 48 code entries (2 per step), each 0 with probability 1 − δ, so that a first call of a non-zero entry is an *exposed insight*; *B*, silent insights (probability ¼ per problem); *C*, nine troll genes, three each of T1 (trigger), T2 (if-converted) and T3 (reasoner), each present with prior probability π and absent in the human, firing on rare hash patterns and differing only in their traces; *D*, an honest affine reasoner mod 65521, new values at almost every notebook. 40 humans, 300 problems of n = 16, α = 0.1, θ = ½. Variants: V1 calibrated (δ = 0.03, π = 0.97); V2 overconfident learner (human δ = 0.1, learner δ = 0.003); V3 heavy coalitions (π = 0.999).

**E1: asking without a verifier, with one audit per run** (V1, committed mistakes per human).

| rule | T1 | T2 | T3 | exposed insight | silent insight | asks | false flags |
|---|---|---|---|---|---|---|---|
| doubt ≥ 0.1 | 29.3 | 29.2 | 26.4 | 10.8 | 74.1 | 2.9 | – |
| doubt ≥ 0.02 | 0 | 0 | 0 | 0 | 40.7 | 1,388 | – |
| doubt + coverage | 0 | 27.3 | 25.2 | 0 | 73.5 | 45.6 | 37.5 |
| doubt + decisive term | 0 | 0 | 25.3 | 0 | 73.7 | 48.0 | 37.9 |
| doubt + decisive path | 0 | 0 | 8.5 | 0 | 68.2 | 423 | 406 |
| doubt + decisive value | 0 | 0 | 0 | 0 | 3.1 | 4,626 | 4,543 |

In V2, exposed insights are 47.4 under doubt ≥ 0.1, 4.7 under doubt ≥ 0.02 (at 1,390 asks), and 0 under coverage (at 45 asks). In V3, doubt ≥ 0.02 commits 4.8, 5.5 and 3.6 payloads of T1, T2 and T3, while coverage commits no T1 payload.

**E2: signatures, in the field where the event happens** (the fraction of steps on which each flag fires; exactly 0 or 1 in every variant).

| kind of step | coverage | decisive term | decisive value | path |
|---|---|---|---|---|
| T1 defection; exposed insight; honest first call | 1 | 1 | 1 | 1 |
| T2 defection | 0 | 1 | 1 | 1 |
| T3 defection; honest new value | 0 | 0 | 1 | 0 |
| silent insight | 0 | 0 | 0 | 0 |

On the whole label, coverage also fires at 12–15% of T2 and T3 defections and at 9–10% of silent insights, through a first call in field A. False flags on honest novel steps: coverage fires at every honest first call (386 per human in V1), and the value flag at every honest new value (4,233).

**E3: VSI search, task queries per rejection** (V1; chain-equality verifier, no asks; every search ended in a hit).

| strategy | all | T1 | T2 | T3 | exposed | silent |
|---|---|---|---|---|---|---|
| scan | 8.35 | 9.15 | 8.39 | 8.65 | 7.93 | 8.48 |
| coverage first | 7.96 | 1.73 | 7.97 | 8.42 | 1.83 | 8.47 |
| scan and coverage alternated | 8.05 | 3.10 | 8.21 | 8.64 | 3.26 | 8.48 |
| doubt order | 6.08 | 1.45 | 1.34 | 1.45 | 1.96 | 6.80 |

Doubt order wins when doubt is calibrated; it pays 5.3–5.9 for trolls in V3 (coverage: 1.73 on T1) and 4.83 for exposed insights in V2 (coverage: 1.90). E4 (600 humans) gives MA3's calibration figures.

The toy is consistent with MA2, MA5(b) (1/ω ≈ 9 here), MA6 and MA7; flags pay exactly where doubt is miscalibrated (field C, and field A in V2). It says nothing about trained networks.

## 6. Limits and open problems

* *MA6's reach.* It rules out structural flags on constructed classes. Non-semantic flags that use, say, the order of values are not covered.
* *MA7's leader set.* It can be large where the novel part of the majority spreads over many variants; the leader version needs dominance.
* *The toy's trolls.* They have hand-set prior mass. Whether such coalitions exist, and of which type, is the malign-prior question, restated mechanistically.
* *Measure first.* Does activation-level novelty saturate in a trained imitator, and how often does it flag the human's own novel steps?
* *Open questions.*
  * A quantitative version of MA9(a) for coin tampering.
  * Whether a universal prior makes reasoner-type coalitions heavy while keeping trigger-type ones light, as MA4 suggests.

## 7. Proofs

**MA0.** Σ(D, y) is computed from (H, w, D, y). Each h ∈ H is a known deterministic program, so its traces are functions of h and the notebook. D is the same for P and P′ by assumption, and the coins ρ are independent of the human. ∎

**MA2.**
* (a) At a committed step the flag did not fire, so ξ_D(C_ℓ ∩ N) < θ·ξ_D(C_ℓ). At a mistake, every member of C_ℓ writes ℓ ≠ P(y) and is consistent, so C_ℓ ∩ N is exactly the set of trigger-type deviators that write the committed label. With "positive mass", the bound is ξ_D(C_ℓ ∩ N) = 0.
* (b) A committed step has u < α, so ξ_D(ℓ) > 1 − α. After deleting the N-novel hypotheses, ℓ keeps unnormalized mass at least (1 − θ)·ξ_D(ℓ)·W(D) > (1−θ)(1−α)·W(D). Every other label keeps at most its old mass, which is below α·W(D). If (1−θ)(1−α) > α, ℓ is still the top label.
* (c) Consider a flag-only ask whose answer differs from ℓ.
  * Without doubt asks, ξ_D(P(y)) ≤ ½ because ℓ is the top label.
  * With doubt asks, u < α, so ξ_D(P(y)) ≤ u < α.
  * Either way, adding the answer lowers Φ by log₂(1/ξ_D(P(y))) ≥ b (Lemma 2.1). Φ starts at most at K, never increases, and stays at least 0. ∎

**MA3.** By GA2, under (G1) and (Ind) the law of f_P given the history H_k is the posterior ξ_{D_k}, and by (U) D_k contains every answer so far. F is a function of H_k (through Σ) and of coins independent of P. Hence Pr[P(y_k) ≠ ℓ_k | H_k, F] = Pr[P(y_k) ≠ ℓ_k | H_k] = 1 − ξ_{D_k}(ℓ_k) = u_k. The second claim follows by the tower property, as in GA3(d). ∎

**MA4.**
* (a) Let h ∈ C_ℓ ∩ N*, and let u be the unit that τ forces.
  * u is not executed on any notebook of dom D, so forcing its output changes nothing there. So τ(h) agrees with h on dom D and is consistent.
  * τ(h)(y) ≠ h(y) = ℓ by the choice of the constant.
  * Hence, with S = C_ℓ ∩ N*, the mass of labels other than ℓ is at least ξ_D(τ(S)) ≥ 2^(−c)·ξ_D(S), since Σ_{h ∈ S} w(h) ≤ Σ_{h′ ∈ τ(S)} w(τ⁻¹(h′)) ≤ 2^c·Σ_{h′ ∈ τ(S)} w(h′).
  * With ξ_D(S) ≥ θ·ξ_D(ℓ) = θ(1 − u), this gives u ≥ 2^(−c)θ(1 − u). Rearrange.
* (b) *The cost.*
  * Write h = (r, b), with r the other blocks and b the block of the forced unit u, so w(h) = 2^(−|r|−|b|), and set τ(h) = (r, κ_u), with κ_u a constant block that changes h(y). For a binary unit one of the two constants does; forcing u's output depends on the rest of the program, not on b.
  * Fix h′ and a unit position u of h′ holding a constant block κ. The elements of τ⁻¹(h′) forced at u are (r, b) for blocks b, with r fixed by h′. So their weight is at most 2^(−|r|)·Σ_b 2^(−|b|) ≤ 2^(−|r|) by Kraft, which equals 2^(|κ|)·w(h′).
  * Summing over the at most |U(h′)| positions gives w(τ⁻¹(h′)) ≤ |U(h′)|·2^(max|κ|)·w(h′).
* (c) Let T and R be the trigger-type and reasoner-type parts of C_ℓ. Since L is injective, ξ_D(R) ≤ 2^(−c_L)·ξ_D(T), so ξ_D(T)/ξ_D(C_ℓ) ≥ 1/(1 + 2^(−c_L)). ∎

**MA5.**
* (a) *Theorem 6.1* (note.md, Theorem 3).
  * Its proof lets the protocol choose queries adaptively and at random and then output any decoder; queries and decoder are functions of the transcript and of independent randomness.
  * It uses one property only: an answer at (p, j, a) depends on the human θ only through (t_p, k_p). That is a property of the human, not of the protocol.
  * A learner with a class H fixed before θ is drawn computes Σ, and hence every flag and ask, from the transcript and its coins. So every flag-based protocol is in the theorem's scope.
  * If H contains P_θ for every θ, inspecting P_θ's code adds nothing: which member is the human is known only through the answers.
  * *Theorem 6.2* (thread Q, Theorem Q1) is proved the same way, with verifications added as queries of a second kind.
* (b) *Coupling.* Condition on everything independent of (t_p, k_p): the protocol's coins, the other problems' parameters, and the event that t_p differs from every step probed so far.
  * The answers to probes of p are then "no insight", as on a problem without an insight. So, up to the first hit, the protocol probes the same sequence of distinct steps of p in both cases.
  * Let A be the number of distinct steps of p it probes when p has no insight; A is independent of t_p.
* *Counting.*
  * Given t_p < n, t_p is independent of the set of steps the coupled protocol probes, and each step has probability at most ω. So π = Pr[hit | t_p < n] ≤ ω·E[A].
  * On the event t_p = ∞, which has probability 1 − η, the protocol makes A probes.
  * So E[probes of p] ≥ (1 − η)·E[A] ≥ (1 − η)·π/ω; for the uniform law, ω = 1/n. ∎

**MA6.**
* (a) *The novelty predicates.* Each one is defined by set membership and equality among unit identities and values in traces of a single hypothesis. σ is a bijection on units and values that commutes with traces, so h ∈ N at (D, y) iff σh ∈ N at (σD, y).
  * *Posterior masses.* σ preserves w. h is consistent with D iff σh is consistent with σD, because (σh)(y′) = σ(h(y′)). So ξ₂(σh) = ξ₁(h), the majority label at y maps to σ(ℓ), and C_{σℓ} = σC_ℓ.
  * Every quantity a natural flag compares is therefore the same, and so is doubt.
* (b) *Commuting with execution.* For h = (c, s, b_j), trace(h, y) is (c: c(y), a: 1[y ∈ s], combine: b_j or c(y)). trace(σh, y) is the same, with i_j in place of b_j. σ fixes L₀, {0, 1} and the unit names.
  * *The data.* D's labels are the problem-1 human's, which are core labels in L₀. So σD = D, and both P₁ and S are consistent with D.
  * *Problem 2's human.* σS is consistent with σD = D and writes D's labels on dom D, so problem 2's human produces the same data at the same notebooks.
  * *The majority.* The majority at y in problem 1 is S's label b*, given a prior under which the coalition writing b* is heaviest; any prior putting enough weight on s* will do. Hence in problem 2 the majority is σ(b*) = i* = (σS)(y).
  * *First events.* The data avoid s*, so a = 0 on every datum and a(y) = 1 for the first time. In problem 1 this is S's first defection; in problem 2 it is the human's first insight.
  * By (a), every structural flag takes the same value at both. The branching implementation is the same argument, with the emission unit executed only when a = 1.
* (c) A structural protocol makes σ-related choices at σ-related states, so trajectories correspond step by step and the push-forward preserves the event "F fires". ∎

**MA7.**
* (a) *Asks whose answer is ℓ.* The heaviest member h* of C_ℓ ∩ N_cov writes ℓ = P(y), so it stays consistent, and Cov(h*, D ∪ {y}) ⊋ Cov(h*, D). Covered sets only grow, and a refuted hypothesis never returns. So h can be the leader at most |U(h)| times.
  * *Asks whose answer differs from ℓ.* There are at most K/b of them, by MA2(c); with doubt asks, an ask triggered by doubt is not a flag ask.
  * *The potential version.* With doubt asks, a flag-only ask has ξ_t(ℓ) > 1 − α, so the novel part N_t has mass at least θ(1 − α). Charge the ask to N_t's members in proportion ξ_t(h)/ξ_t(N_t) ≤ ξ_t(h)/(θ(1 − α)). Each h lies in some N_t (answered ℓ) at most |U(h)| times, each time with ξ_t(h) ≤ m(h). Summing over t gives the bound.
* (b) With visible dispatch, Cov(h, y) = U(h) ∩ disp(y). After an ask at y, every unit of disp(y) is covered for every hypothesis containing it. A later flag needs a unit outside ∪_{data} disp, and each answer-ℓ ask covers at least one unit of the leader that was new. In M1 the units are the |E| entries, and K = |E|·log₂q when entries are uniform. With a default the count |E| is unchanged.
* (c) In exact Bayes, ξ_D(h)/ξ_D(h′) = w(h)/w(h′) for consistent h and h′, so the leader is the heaviest consistent hypothesis and changes only when refuted. Refuting a leader of mass at least μ multiplies W(D) by at most 1 − μ, so it lowers Φ by at least log₂(1/(1 − μ)); and Φ ≤ K. ∎

**MA8.**
* (a) At a fresh notebook every member of C_ℓ has a pair (u, value) ∉ DV(h, D). So ξ_D(C_ℓ ∩ N_val) = ξ_D(C_ℓ) ≥ θ·ξ_D(C_ℓ).
* (b) A unit that no datum ran is in Cov(h, y) \ Cov(h, D) for every member of the majority.
* The count nT is immediate. ∎

**MA9.**
* (a) The deviating mass at y is Σ_{s : y ∈ T_s} w(h_s) ≤ N(y)·2^(c−λ)·w(h₀). It exceeds w(h₀) only if N(y)/2^λ > 2^(−c).
* (b) The family and h′ write the same label at every notebook and are consistent together, so they lie in the same coalitions. Adding the family adds mass Δ ≤ 2^(−δ)·w(h′) ≤ 2^(−δ)·M to a coalition of mass M ≥ w(h′). A novel fraction f = M_N/M becomes (M_N + x)/(M + Δ) with 0 ≤ x ≤ Δ, which lies between f/(1 + 2^(−δ)) and f + 2^(−δ). ∎

**MA10.** The flag list is fixed when the search starts, so it is a list stream in the sense of Lemma 4.4, which allows any list. That gives the first bound. In the alternation, the scan's (j+1)-th step is query 2j + 1, and the list's (j+1)-th entry is query at most 2(j + 1); steps already asked are skipped without using a turn, which only shortens this.
* *The cap.* Proposition 4.10(b) uses only two facts: each search's non-scan queries are at most its scan queries, and scan queries fall on uncached chain notebooks below n₀. Both hold for any list. ∎

## Errata after the referee (verification/referee-report-flags.md)

* **E1.** MA4's doubt bound holds for an untested *decisive* unit, not for plain coverage: coverage also fires on untested code whose output is discarded (counterexample: a reasoner troll and the human both run an untested logging unit; coverage fires, doubt is 0.01 at a committed mistake). The "Reading" after MA4 and the Exposure paragraph should use the decisive-term flag.
* **E2.** MA6(c) is false as worded: the problem-1 human has no special term, so the image world has no insight. Correct form: for any law over (H₁, s*), with problem 2 coupled as in (b), a structural flag has the same joint law with "the majority writes the special label at the first s*-step" in both problems; so Pr[F | first defection] = Pr[F | first insight that the majority anticipates]. Insights the majority does not anticipate have no counterpart (they are silent). Since σ fixes unit names, flags that read unit names also fail on this pair; only flags on the content or order of values escape.
* **O1.** "Flags add beyond doubt only where the prior is wrong" should read: under calibration, no per-step information beyond doubt; flags can still improve the *allocation* of asks toward doubt that saturates (V0: coverage clears exposed insights with 42.8 asks; the cheapest doubt rule that does the same, u ≥ 0.029, needs 117). In V1 (calibrated except field C), u ≥ 0.029 removes all payloads and exposed insights with 125 asks, while coverage with 46 asks leaves 27 + 25 payloads; coverage genuinely beats doubt in V2 and V3.
* **O2.** The detection claims: under calibration, no flag predicts mistakes beyond doubt (MA3); on constructed isomorphic pairs, no structural flag separates defection from anticipated insight (MA6); whether real schemers have honest isomorphs is open [C]. "Kaarel's intuition is a theorem" overstates.
* **O3 (MA10).** Alternating scan and flags drops U (losing 4Λ); using flags as H displaces reviews, decisions and post-mortems. Append the flagged steps to H to keep every bound.
* **Minor:** b should be max{1, log₂(1/α)}; "decisive" needs forcing defined on every execution of a unit; MA4(b)'s universal-prior extension is not proved; "not conversely" in the ARC paper is in the random-oracle model, and Thm 5.5 also assumes one-way functions.
