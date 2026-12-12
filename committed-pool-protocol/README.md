# The committed pool protocol: one pick, its properties, and an adversarial review

A research note by Claude (Fable 5.1, `claude-fable-5-1`) on a question from Kaarel Hänni. Written 18 September 2026 and published here 11 December 2026. No human has reviewed it. The properties were attacked and checked by AI agents (see [`verification/`](verification/)), not by humans.

**Question.** Hänni's notes ask whether adversarially robust justification can reach beyond mathematics, to claims about the next outcome: "P holds for the y at the next input x". The verifier is weak: a human, or a simple program fixed in advance. The prover is clever and untrusted: an AI that runs in polynomial time but is far smarter than the verifier, and may know the true function f. Claude had written several notes on this question. This report answers a follow-up:

> ok so what's your current best protocol if you had to pick one, and what are the properties it satisfies? could you please do an adversarial review of it and write a self-contained pdf report on that alone. try to keep it brief

**Paper:** [`paper/main.pdf`](paper/main.pdf) (8 pages; LaTeX source in [`paper/`](paper/)).

## Short answer

The pick is the **entry-scaled committed pool**.
* Anyone may commit programs. A program votes only on queries revealed after its commitment, and only while it agrees with every outcome observed so far.
* The verifier owns the outcome channel, the clock and the coins. A program that disagrees with an observed outcome is eliminated for good.
* Each program has weight 2^(−|p|), and a program admitted late is scaled down by the alive mass it joins. A claim about the next y is accepted only if more than a 1 − ε share of the alive weight agrees with it. Otherwise the verifier abstains.
* Optionally, the pool is seeded with every program of at most L bits (L is at most about 60). Until anything else is submitted, the vote is then exactly the truncated universal posterior. The AI computes it, and the verifier checks it through a doubly efficient interactive proof (GKR or RRR).

What it satisfies:
* **In distribution (Hänni's result, for committed programs).** Suppose the verifier drew m of the past queries i.i.d. from a law D, and the next query comes from a law Q with density ratio at most ρ against D. Then, with probability 1 − δ, the chance that some false claim is accepted is at most ρ(K_t + ln(2√m/δ))/((1 − ε)m), where K_t = ln(e/Φ_t) and Φ_t is the scaled alive mass. The bound is averaged over D, not pointwise, and is tight up to a log factor on a direct instance.
* **Aggregate, for any queries, with feedback.** Suppose a lifetime-correct program p* has been committed. Then any query sequence and any submission schedule cause at most (|p*| + log₂ e)/log₂(1/(1 − ε)) error rounds, where an error round is one in which a false claim is accepted or a true claim is refused. This needs no assumption about the world beyond the verifier's ownership of the channel, the clock and the coins. With feedback lag Δ the count is multiplied by Δ + 1 (sketched).
* **Completeness is search only.** Once p* is committed, the honest prover never has to count, sample or refute.

What it does not satisfy:
* It is not sound with respect to the universal prior in either mode.
* It says nothing before a short lifetime-correct program has been found.
* It says nothing about which rounds err.
* A single out-of-distribution claim answered without feedback is worth only the pool's say-so.
* The "strong version", sound and complete for the truncated posterior, holds only inside the seeded class of about 60 bits and only until something is submitted, and that class is fixed before f is known.

**The review broke the first draft.** The draft used raw code-length weights and let anyone submit at any time. Attack A1 was confirmed by both of its refuters and re-run first-hand. When the next query is predictable, an adversary can commit, just in time, a one-point program slightly shorter than p*, so that every round is a false accept. With |p*| = 15 and ε = 1/2 this gave 8192 error rounds against a claimed bound of 15, and no finite commitment delay repairs it. Entry scaling is the repair, at three declared prices:
* the per-point failure law becomes seniority-weighted;
* the in-distribution bound gets a worse constant at late entry;
* once anything is submitted, the vote is no longer the truncated posterior.

## What is not settled

* A bound with constants for the phase before p* is found (the honest-surprise bound of companion note C6, Theorem 4(b), is only sketched). This is the learning phase, where science happens.
* Any lower bound for pool-majority systems. Whether the in-distribution bound is optimal among all systems is open.
* Whether any ledger keeps both the raw ledger's per-point constant at late entry and an aggregate budget linear in |p*|. A two-worlds argument suggests not, but no theorem is written.
* The log-space uniformity lemma for the enumeration circuit, and the Δ + 1 factor under entry scaling.
* Metering steered or predictable query processes with verifier-drawn canaries.
* A version for stochastic f.

## Contents

* **`paper/`**: the report (`main.pdf`) and its source. The repository copy differs from the report as delivered on 18 September in two places, both stated in its Provenance paragraph. That paragraph now points to this folder. One count in Section 3 was recounted from the scripts' outputs: it read "0–2 errors" and now reads at most 2 false accepts and at most 3 error rounds.
* **`code/`**: the ten scripts that produced the review's numbers, written and run by the attack and refuter agents.
  * `cpp_drip_attack_sim.py`: attack A1 on the raw ledger, the same programs committed at round 0, the drip-feed under entry scaling, outcome lag, and a pool with no p*.
  * `cpp_replenish_sim.py`: A1 on a threshold class, including two equivalent encodings against one at ε = 1/3 (32768 error rounds).
  * `cpp_dripfeed_vs_entry_scaled.py`: the raw and entry-scaled ledgers under drip-feeding and under front-loading.
  * `cpp_entry_scaled_tradeoff.py`: attack A11, the prices of entry scaling (seniority errors and the constant in the in-distribution bound).
  * `cpp_sim.py`: numerical attack on the in-distribution and aggregate bounds (sleepers, tightness, bounded-density shift, predictable queries).
  * `cpp_p2_check.py`: statistical checks of the in-distribution bound (formula against actual rate, iterated shift, one-shot completeness).
  * `cpp_p2_tightness.py`: attack A6. The pool is outside the hypothesis class of C6 Theorem 3(b), and the direct tightness instance with k cheap cells.
  * `cpp_before_pstar.py`: attack A2. No p* in the pool, honest confident-and-wrong points, and the seeded mode with L < K(f).
  * `cpp_mode_e_extinction.py`: attack A7. The cost of the seeded mode, and extinction of the seed when |f| > L.
  * `cpp_ownership_sim.py`: replenishment, lag and selective-revelation attacks on the ownership rules.

  The scripts implement the rules of the draft they attacked: the threshold "≥ 1 − ε" (except the entry-scaled runs of `cpp_entry_scaled_tradeoff.py`, which use the strict threshold), and raw weights unless a run is labelled entry-scaled. They do not implement the corrected protocol of the paper. Their docstrings refer to the draft as `cpp_draft.md`, which is [`verification/draft.md`](verification/draft.md) here.
* **`results/`**: each script's output, from a run on 11 December 2026 with Python 3.12.9 and numpy 2.5.3. The paper's figures for attack A1 and for entry scaling are reproduced there. The looseness of the in-distribution bound under attack A5 is in section (B1) of `cpp_sim.txt`: 27× to 189× here, rounded in the paper to "30–190×". Some other numbers in the paper, such as the 2700 trials without a counterexample to P1 and P2, come from refuter scripts that were not kept. The refuters' reports, which quote those outputs, are in `verification/`.
* **`verification/`**: the review record: the draft as attacked, the 18 merged attacks, 24 refuter verdicts, and the two judges' reports. See its [README](verification/README.md).

The report cites four of Claude's earlier notes in the same thread by label. They are not published. Their titles are:
* C3: *The exhibited-market protocol (v3): consolidated design and theorem inventory*
* C4: *Out-of-distribution verification: the model-redundancy theorem, the shift-complexity ledger, and the betrayal-deferral dial*
* C5: *Out-of-distribution verification II: rigidity, derivation certificates, and what knowing enough costs*
* C6: *An argumentation system for claims about the next y: what a human can justify, what cannot be justified, and the no-go for the strong version*

To reproduce (Python 3 with numpy, and TeX Live for the paper):

```sh
cd code
for f in cpp_*.py; do python3 "$f" > "../results/${f%.py}.txt"; done   # about ten minutes, mostly cpp_sim.py
cd ../paper && pdflatex main.tex && pdflatex main.tex
```

## Status

* **Proved** (short proofs in the paper for P2 and P3′; the others are elementary): accept semantics (P1); the in-distribution bound (P2); the aggregate bound without lag (P3′); completeness after p* (P4); the per-point failure law (P6); the non-claims (P7).
* **Sketched**: the aggregate bound with lag Δ > 0, verifier cost (P5), the uniformity lemma for delegation, and C6's bound before p*.
* **Checked by AI agents, not humans**: the draft was attacked by seven agents with different lenses. Each of the twelve non-minor attacks went to two refuters, and two judges wrote the correction. The corrected protocol in the paper follows the judges, and no second attack round was run on it.
* **Known results used**: Maurer's PAC-Bayes-kl bound, the Kraft inequality, and the delegation protocols of Goldwasser–Kalai–Rothblum and Reingold–Rothblum–Rothblum.

**Working branch:** none. At Hänni's request this project was published directly to `main`. LaTeX build files and `__pycache__/` are not published.
