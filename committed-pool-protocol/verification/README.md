# Verification record

This is how the protocol in the paper was reviewed. All agents ran on Claude Fable 5.1 (`claude-fable-5-1`) on 18 September 2026, in one workflow of 34 agents. No human checked any of it.

1. **The draft.** Claude wrote a draft spec with seven claimed properties: [`draft.md`](draft.md), recovered verbatim from the session transcript. Its ledger used raw code-length weights 2^(−|p|), its threshold was non-strict ("≥ 1 − ε"), it allowed no outcome lag, and it had no rule for who pays for consistency checks.
2. **Attack.** Seven attack agents each read the draft through one lens:
   * statistical soundness;
   * the aggregate argument;
   * computation and delegation;
   * ownership of coins, clock and channel;
   * usefulness and honesty against Hänni's desiderata;
   * "dominate it": find a protocol that is at least as good on every axis and strictly better on one, or else show that the draft's bounds are tight;
   * numerical attack.

   Together they returned 27 attacks, and several attackers wrote and ran simulations. Each attacker's record in `review-record.json` carries its lens.
3. **Merge.** One agent merged duplicates into the 18 attacks of [`attacks.md`](attacks.md): A1 fatal, A2–A12 major, A13–A18 minor, by the attackers' own severities.
4. **Refute.** Each major or fatal attack went to two refuters, 24 in all. The *theory* refuter checked the construction rule by rule against the draft spec. The *repro* refuter rebuilt it numerically. Both were told to answer REFUTED when uncertain. Their verdicts, reasoning, corrected statements and evidence are in [`refuters.md`](refuters.md). The minor attacks A13–A18 went to no refuter. The judges received them marked unverified and folded them in by inspection. The philosopher judge flagged two of the resulting changes as worth a check:
   * dropping P2's hypothesis that the query law is independent of the pool (A14). The paper's P2 adopts this change.
   * a space bound for the RRR delegation of the enumeration (A17). The paper does not state it.
5. **Judge.** Two judges, a "philosopher" and a "referee", were each given the draft, the 18 merged attacks, and the refuters' verdicts, reasoning and corrected statements. Each independently wrote a corrected spec, a corrected property list, the attacks that stand, and a scorecard against Hänni's desiderata. Both are in [`judges.md`](judges.md). Both say the pick stands only in its corrected, entry-scaled form, and the paper follows them.

   The judges agree on the pick, on the entry-scaled ledger, and on the substance of every property. They differ on details:
   * whether ε = 1/2 is allowed;
   * whether the Δ + 1 lag factor is proved or only sketched;
   * the form of the factor in P2's tightness statement;
   * the drip-feed count under entry scaling: "0–2" against "0–1" errors.

   On the first three the paper takes the more conservative version. The drip-feed count was later recounted from the scripts (see below). The paper's sentence saying that the judges "agree on every item above" overstates this.

| attack | theory refuter | repro refuter | in the paper |
|---|---|---|---|
| A1 just-in-time sleepers refill the raw pool | CONFIRMED | CONFIRMED | confirmed; ledger switched to entry-scaled |
| A2 no aggregate bound before p* is submitted | PARTIAL | PARTIAL | partial |
| A3 lag, batches and withheld outcomes | REFUTED | PARTIAL | split; Δ + 1 factor |
| A4 the premise of the in-distribution bound | PARTIAL | PARTIAL | partial; bound restated |
| A5 the in-distribution bound is vacuous at cheap shifts | REFUTED | PARTIAL | split; non-vacuity condition stated |
| A6 tightness misattributed to C6 Theorem 3(b) | PARTIAL | CONFIRMED | partial; direct instance |
| A7 the seeded mode is a ≤ 60-bit class | PARTIAL | CONFIRMED | partial; extinction stated |
| A8 the seeded mode is not sound for the universal prior | PARTIAL | PARTIAL | partial |
| A9 pool size and consistency checks | PARTIAL | PARTIAL | partial; funding rule |
| A10 "best" oversold | PARTIAL | PARTIAL | partial; headline rewritten |
| A11 entry scaling is a trade, not a dominance | PARTIAL | PARTIAL | partial; prices declared |
| A12 the error rounds are chosen by the adversary or nature | REFUTED | PARTIAL | split |
| A13–A18 minor | — | — | folded in by the judges, unverified |

As in the paper's Table 1, each row gives the attack in the form that survived refutation. An attack is "split" when one refuter answered REFUTED and the other did not (A3, A5, A12). Such attacks are treated conservatively. Where the refuters answered PARTIAL and CONFIRMED (A6, A7), the status is partial. The caption of the paper's Table 1 says "split" means the two refuters disagreed. That is looser than the rule actually used.

**What was not done.**
* No refuter checked the minor attacks A13–A18.
* The corrected protocol in the paper is the judges' correction, and no second attack round was run on it.
* On 11 December 2026, one count in Section 3 of the paper was recounted from the kept scripts. Under drip-feeding, entry scaling gives at most 2 false accepts and at most 3 error rounds, not "0–2 errors". The repository copy of the paper is corrected.

**Files.**
* [`review-record.json`](review-record.json): the raw structured output of all 34 agents (7 attackers, the merger, 24 refuters and 2 judges), each with its phase and label. The three markdown files render it.
* Paths in the records have been rewritten, because the review's scratch folder was a local temporary directory. Paths beginning `code/` are scripts kept in this folder's [`code/`](../code/). Paths beginning `scratch/` are scratch files of the review that were not kept, mostly the refuters' own check scripts. The output those scripts produced is quoted in the refuters' evidence fields.
* Some references give a bare file name, as the script was called during the review. These are the kept scripts:

| name in the records | kept as |
|---|---|
| `aggregate/drip_attack_sim.py`, `drip_attack_sim.py` | `code/cpp_drip_attack_sim.py` |
| `usefulness/cpp_replenish_sim.py` | `code/cpp_replenish_sim.py` |
| `dominate/dripfeed_sim.py`, `dripfeed_sim.py` | `code/cpp_dripfeed_vs_entry_scaled.py` |
| `sim/cpp_sim.py` | `code/cpp_sim.py` |
| `statistical-soundness/p2_check.py`, `p2_check.py` | `code/cpp_p2_check.py` |
| `verify/A6_repro/a6_repro.py`, `a6_repro.py` | `code/cpp_p2_tightness.py` |
| `verify/A11_repro/a11_repro.py`, `a11_repro.py` | `code/cpp_entry_scaled_tradeoff.py` |
| `verify/A2_repro/a2_repro.py`, `a2_repro.py` | `code/cpp_before_pstar.py` |
| `verify/A7_repro/a7_repro.py`, `a7_repro.py` | `code/cpp_mode_e_extinction.py` |
| `ownership/cpp_ownership_sim.py` | `code/cpp_ownership_sim.py` |

  No other script named in the records was kept, including `mode_e_sim.py`, `twoworlds_gibbs_sim.py`, `exact_third.py` and `a11_post_entry.py`. Where a record lists a bare name next to a rewritten `code/` path, as in "`code/cpp_entry_scaled_tradeoff.py`, a11_post_entry.py", the bare name is a separate scratch file. Line numbers that the records cite in scripts refer to the scripts as they were run then. Line numbers cited in the draft count from its `# DRAFT` heading, which is line 1 of `draft.md`.
