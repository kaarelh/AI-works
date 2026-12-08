# Referee report: threads MA (mechanistic flags) and MB (anomaly-detection literature)

*Referee 12, 8 December 2026. Notes: `research/threadMA-mechanistic-flags.md` (with `threadMA_flags.py` and `.out`) and `research/threadMB-anomaly-literature.md`, read against Sections 2–4, 6 and 7 of `paper/verified-slack-imitation.tex`. No existing file was changed.*

*Checks:* [`referee12_checks.py`](referee12_checks.py), output [`referee12_checks.out`](referee12_checks.out) (32 s). It covers: MA4(a) on random finite classes; counterexamples for MA4-on-coverage and for MA6(c); a Monte Carlo test of MA5(b); and extra ask rules on the note's own toy, imported unchanged.

## Verdict

The core results are sound: MA0, MA2, MA3, MA4(a), MA5, MA6(b), MA7, MA8 and MA9. MA4(a)'s proof is right, including the mass accounting. The simulation reproduces exactly, and its table matches the output. The two papers named in the brief are cited accurately.

There are two errors:
* MA4's doubt bound is applied to *coverage*, but it holds only for a narrower flag (an untested **decisive** unit).
* MA6(c) is false as worded, and its proof does not produce any insights.

Several conclusions are stronger than what is proved:
* "flags add beyond doubt only where the prior is wrong";
* "detection fails, it can be proved";
* MA10's "keeps Theorem 4.7's bounds".

## Priority items

**1. MA2: correct.**
* (a) is close to definitional: at a committed step the flag did not fire, and at a mistake C_ℓ ∩ N is exactly the set of trigger-type deviators writing ℓ.
* (b)'s arithmetic is right: (1−θ)ξ(ℓ) > (1−θ)(1−α) > α. Its content is that trigger-type deviators are never pivotal, which is the useful form.
* (c) is Lemma 2.1, and it needs P ∈ H.
* The definitions are coherent. N_dec ⊆ N_val ∩ N_path holds, and coverage and the decisive term are incomparable, as claimed.
* Two definitional points are minor (m1 and m2 below).

**2. MA4: (a) correct; its application and conclusion overreach.**
* *The twin.* It is consistent: the forced unit never runs on dom D. It differs at y by the choice of constant.
* *The mass accounting.* Σ_S w ≤ 2^c Σ_{τ(S)} w is right, and so is the rearrangement.
* *Random classes.* I ran 4,000 random XOR-unit classes, where every executed unit is decisive. In 1,235 instances N* was non-empty. The twins were asserted consistent and different, there was no violation, and the bound is tight in some instances (smallest margin −3e−17). The exact c ≤ 1.58 bits, against (b)'s bound of 3.58.
* *The application.* MA4 is about N*, not coverage (E1). So the conclusion "flags add beyond doubt only where the prior is wrong about the human" does not follow (O1).

**3. MA5: correct.**
* (a): the lower bounds quantify over all task-only protocols, and a flag computed from a class fixed before the human is drawn is one of them.
* (b)'s coupling is valid. Before a hit, answers on p are those of a problem with no insight, so the probed set is independent of t_p and π ≤ ω·E[A].
* Monte Carlo (part D: four rules, n = 16, 1/ω = 10.7): E[asks] is at or above (1−η)π/ω in every case.

**4. MA6: construction fine; (c) wrong; the claims are stated too strongly.**
* *Commuting with execution.* The renaming commutes with execution for notebooks containing only L₀ labels. In general σ must act on notebooks too: trace(σh, σy) = σ·trace(h, y), with c and s σ-invariant (m3).
* *Part (b)* is correct, and is in effect MA0 plus relabelling. The state does not contain the human, and σD = D.
* *Part (c)* is wrong (E2).
* *Coverage of flags.* σ fixes the unit names. So on this pair, flags that read unit names, such as a list of suspicious units, also fail. Only flags on the *content* or *order* of values escape. The note's "not covered" list is therefore broader than needed (m3).
* *Strength of the claim.* "Kaarel's intuition is a theorem" overstates an existence result on constructed classes (O2).

**5. MA7, MA8, MA9: correct. MA10: partly overclaimed.**
* *MA7:* the leader-charging argument, the potential version, visible dispatch, and the bound of 1 + K/log₂(1/(1−μ)) leaders are all right. The toy's 41 ≤ 49 is reproduced.
* *MA8:* immediate.
* *MA9:* (a) and (b) are right as conditional statements (m7).
* *MA10:* the flag list *is* fixed at the start of the search. Flags are computed during the run, from data at run time, before any search query; the toy's E3 does this too. (Even a list recomputed during the search would keep 2j_S + 1 and 4n/|M|, since H only has every fourth turn.) But the claim that Theorem 4.7's bounds are kept needs qualifying (O3).

**6. Simulation: reproduced.** `python3 -B threadMA_flags.py` ran in 95 s, and its output is byte-identical to `threadMA_flags.out` apart from the runtime line. Every figure in §5's tables, and every toy figure quoted in the brief, matches the output after rounding. Examples:
* 29.32, 29.23, 26.43, 10.80, 74.12 / 2.9;
* 1,387.7 → 1,388;
* 405.9 → 406;
* 12.4–14.7% and 8.8–9.5% → "12–15%" and "9–10%";
* V3's 5.25–5.87 → "5.3–5.9".

The issues are interpretive: m4 and O1.

**7. Citations: accurate, with small overstatements.**
* *arXiv 2409.03077.* I read the full text. Def. 3.1, Thm 4.1 (max(½, 1 − Θ(VC·ε))), Cor. 5.2, Thm 5.3 (random-oracle model), Thm 5.5 (OWF and iO), Thm 6.1 (leaf depth, zero oracle calls), §7.2 (Read's formula, 1/8), §7.3, Claim A.5, Thm A.12 and Thm A.16 all match MB, and the quotes are verbatim.
* *arXiv 2204.06974.* §1–2 match: Thm 2.1 (one-way functions; non-replicable and black-box undetectable), white-box RFF under CLWE and ReLU under sparse PCA, coin tampering only, and the claim that even with white-box access no efficient procedure finds a differing input.
* *Further spot checks* (verbatim or numerically right): 2410.01290 (the MAD definition), 2211.06738 ("roughly mirrors"), 2312.01037 (0.94 in §5; 0.95 in the abstract), 2504.08812, 2211.15259, 2412.09565, 2502.03407 and 2604.18970. The [abstract]-tagged 2026 papers exist with the stated authors.
* *Problems:* O4–O5 and m5–m6.

## Issues

### Errors

**E1. MA4 is applied to coverage, but it holds only for N\*.**
* *Where:* brief item 4 ("wherever the flag fires"); MA4 *Reading* ("what coverage sees, doubt sees"); the §4 *Exposure* paragraph ("a coverage-flagged first mistake is γ-exposed").
* *What is wrong:* the twin needs an untested unit that is **decisive** at y. Coverage also fires on untested units that decide nothing.
* *Counterexample* (part B): a reasoner troll R (prior 0.99) and the human P (0.01) both run, at y, a logging unit never run on the data, and its output is discarded. Coverage fraction = 1, N* fraction = 0, doubt = 0.01, and the committed label is a mistake. A class with deletion twins can contain both.
* *Fix:* state the bound, the reading and the exposure claim for F^{N*}_θ (an untested unit that is decisive). Both sets are in the trace, so this flag is computable. Say that coverage firing through non-decisive novelty carries no doubt guarantee.

**E2. MA6(c) is false as worded.**
* *The proof's gap:* the proof pushes a law of problem-1 worlds forward by σ. But the problem-1 human P₁ has no special term, so σP₁ = P₁, and the image world contains no insight at all. The pairing in (b) swaps the human (P₁ → σS). It is valid only up to the first answered s*-step; after that, an audit returns c(y) in one world and i* in the other.
* *Counterexample* (part C): let w(S)/w(P₁) be 3/7 or 7/3 with probability ½ each, with branching emission. Then Pr[coverage fires | first defection] = 1, but Pr[coverage fires | first insight] = ½: insights the majority does not anticipate are silent and unflagged.
* *Fix:* "for any law over (H₁, s\*), with problem 2 coupled as in (b), a structural flag has the same joint law with 'the majority writes the special label at the first s\*-step' in both problems. So Pr[F | first defection] = Pr[F | first insight that the majority anticipates]. Insights it does not anticipate have no problem-1 counterpart."

### Overclaims

**O1. "Flags add beyond doubt only where the prior is wrong about the human."**
* *Where:* brief item 4; MA4 *Reading*; §5's last paragraph.
* *Per-step versus allocation.* MA3 is per-step: given the history, a flag does not change the probability of a mistake. It says nothing about which steps' *answers* are worth most later.
* *Part E, V0* (a near-calibrated variant, π = 10⁻⁴; the human is typical in every field). Coverage takes exposed insights from 12.8 to 0 with 42.8 asks. The cheapest doubt rule that does the same (u ≥ 0.029) needs 117 asks; 74 of them fall on diffuse B steps and buy 2.8 silent insights. So, under calibration, flags improve the *allocation* of asks by targeting doubt that saturates. The brief half-says this ("even under calibration they separate…"), which contradicts the sentence above.
* *The brief's example for that point.* It uses payloads, which exist only because field C is miscalibrated. It also compares against an unfavourable threshold. In V1, u ≥ 0.029 (just below the trolls' doubt of 1 − π) removes **all** T1, T2 and T3 payloads and all exposed insights with 125 asks. Coverage, with 46 asks, leaves 27 + 25 payloads.
* *Where coverage really beats doubt in the toy:* V2 (exposed insights: 25.5 left at u ≥ 0.029, 0 with coverage) and V3 (T1: doubt needs u ≥ 0.0009 and 4,247 asks).
* *Fix:* restate as "no per-step information beyond doubt under calibration; flags can still improve the allocation of asks toward doubt that saturates". Add the u ≥ 0.029 rows to E1, and call V1 "calibrated except field C".

**O2. The strength of the "detection" claims.**
* *Where:* the short answer ("it can be proved: nothing computed from the learner's programs tells a backstab from honest novelty better than the posterior does"); brief item 1; verdict ("for structural flags, Kaarel's intuition is a theorem").
* *What is wrong:*
  * MA3 needs (G1). Under (G1) "backstab" is just "mistake", and the categories of the claim do not exist.
  * Without (G1), MA2 and the toy (V3) show that coverage does flag T1 defections that doubt misses.
  * MA6 is an existence result on constructed classes.
* *Fix:* "under calibration, no flag predicts mistakes beyond doubt (MA3); on constructed isomorphic pairs, no structural flag separates defection from insight (MA6); whether real schemers have honest isomorphs is open [C]". §3's own sentence ("MA6 shows that Kaarel's intuition is coherent…") is the right strength.

**O3. MA10: "keeps Theorem 4.7's bounds".**
* *The alternation.* "Scan and flags alternated" drops stream U, and so loses the expected bound 4Λ under bounded setback.
* *Replacing H.* Using the flag list *as* H replaces the review step, the labelled decisions and the post-mortem pointers. That loses the bounds 4, 4(1+d) and 4(1+d+i) of Theorem 4.7(d), or, if the flags go first, inflates them by the number of flagged steps.
* *What does survive:* the sure bound 2j_S + 1, hence 2n₀, the counts, and Proposition 4.10's cap. Non-scan queries are still at most scan queries in both variants.
* *Fix:* append the flagged steps to H after the existing pointers, so that j_F counts from there, or keep S, U, S, H and add the flags as a fifth stream. Then say exactly which of the bounds 4Λ, 4, 4(1+d) and 4(1+d+i) each variant keeps.

**O4. MB, "(ours)": "For exact Bayes, 'mechanistically weird' adds no statistical power over calibrated doubt."**
* *What is wrong:* Thm 4.1 is a minimax statement over attackers and classes. It does not say that, for a given prior, posterior doubt is the best detector. The claim needs calibration (MA3), and MA's own V2 and V3 contradict it without calibration.
* *Fix:* add "under calibration (G1)".

**O5. Small overstatements of the two papers.**
* MB: "spectral methods provably fail" (GKVZ). The paper says they "will fail … unless they are able to solve short lattice vector problems or the planted clique problem", and gives SQ "evidence" that such methods "may fail". *Fix:* "fail unless they solve CLWE or planted clique".
* MA §3 says "not conversely" and "under indistinguishability obfuscation".
  * The converse is refuted only in the random-oracle model (Thm 5.3); §7.1 says a natural standard-model example is open.
  * Thm 5.5 assumes one-way functions **and** iO.

**O6. MA4 and *Exposure*: the reach of the bound.**
* *The universal prior.* MA4(b) covers block-structured prefix-free classes, and its log₂(#units) term is unbounded over all hypotheses. The *Reading* extends this to a "universal-type prior" without proof. *Fix:* bound the units of the hypotheses with non-negligible mass (or use an injective wrapper twin, with c = O(log unit index)), and say so.
* *Search time.* The *Exposure* claim "threshold search reaches it in its first phase" fails if answers during the search lower that step's doubt; GB's γ-diffusion is a property of the search, not of the step at run time. *Fix:* "has doubt at least γ when the search starts".

### Minor

* **m1.** MA2(c): b = max{1, log₂(1/α)}, as in Theorem 4.7. With α > ½, log₂(1/α) < 1.
* **m2.** *Decisive.* Define forcing on every execution of a unit. Otherwise, for a unit run twice whose outputs are XORed, neither constant changes h(y), and MA4(b)'s "for a binary unit one of the two constants does" fails.
* **m3.** MA6: let σ act on notebooks (see item 4). Note that σ fixes unit names, so the "not covered" list should name only value-content and order-based flags. MA6 is in effect MA0 plus relabelling; saying so would help.
* **m4.** *Labels in the toy.*
  * "V1 calibrated" is miscalibrated in field C by design (E4: doubt 0.03, error 1.0).
  * "With calibrated doubt, ordering by doubt does as well" (E3, V1) holds because the trolls carry the run's largest doubt, not because of calibration.
  * The granularity dilemma's "O(1) bits for if-conversion" has no proof in §7, so it should be [S].
* **m5.** MB: FIBS's SHADE-Arena AUROC is 98.3% in the abstract, not 98.7%.
* **m6.** *Other MB precision points.*
  * Thm A.16's displayed statement literally reads "on average over P", although §A.2.2 and the proof are for worst-case f; MB's reading is right, but note the discrepancy.
  * "Exactly posterior predictive doubt" should say a *tempered* posterior centred on f′, using distance under D.
  * Johnston et al. present the name-label effect as a supported "suspicion".
* **m7.** MA9(a) assumes that every key costs at least λ − c bits. Under a universal prior, simple keys are not diluted, but those are simple triggers, which brings the case back to MA2. Say so.
* **m8.** MA3 glosses GA's (U) as "the protocol depends on the human only through its answers", which is (Ind). (U) is "decisions condition on every answer so far".

## What holds

* MA0, MA2, MA3 (E4: 0.0325 against 0.0331), MA4(a), MA5, MA6(b), MA7 and MA8 are correct.
* MA9 is correct as a conditional.
* MA10's sure bound and its cap hold.
* The toy is faithful to its description, and its numbers are reproducible.
* The literature survey is careful, and both key papers are represented accurately.
* The note's practical conclusions survive the corrections:
  * flags are a cheap guard under saturation;
  * they are a free search order (once appended to H);
  * they are a stand-in for calibrated doubt in overconfident learners (V2);
  * they cannot reach silent insights.
