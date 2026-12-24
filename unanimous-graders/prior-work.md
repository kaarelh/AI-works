# Prior work

What is close to "train only on transcripts that score high with every soft grader, and skip a task when none does".
**Read** = I read the relevant passages in the paper. **Search** = I saw only a search summary.

## Closest

| work | what it shares | what differs |
|---|---|---|
| **CGPO / CRRAFT**, Xu et al. 2024, *The Perfect Blend: Redefining RLHF with Mixture of Judges* ([2409.20370](https://arxiv.org/abs/2409.20370)). Read. | Expert iteration with several judges. A response that violates any judge's constraint is dropped, as is one whose KL from the reference is above a cap. The best survivor by reward model is trained on. If nothing survives, a stored baseline response is used if it satisfies all constraints; "if it doesn't, this datapoint can be skipped". Reported to avoid the coding-benchmark decline of PPO. | Most judges are rules or checks (math answers, unit tests, format), plus LLM judges for safety, false refusal and factuality. They gate a reward model; they are not a panel of quality graders. I found no ablation of the skipping step. |
| **RaRE**, Liu, Harrington, Darrell and Bai 2026, *Judging the Judges* ([2610.21179](https://arxiv.org/abs/2610.21179)). Read. | Soft tasks (medicine and science rubrics), two LLM judges. Rollouts on which the judges disagree are left out of the GRPO update. The authors call this the most impactful of their mechanisms; a plain mean of the judges did not beat the best single judge. | Filters on disagreement, not on a low score, and per rollout, not per task. The aim is benchmark score; hacking is measured only through response length. |
| **ReST**, Gulcehre et al. 2023 ([2308.08998](https://arxiv.org/abs/2308.08998)). Read. | Expert iteration that keeps samples above an absolute reward threshold. The paper notes that one threshold for all prompts "may lead to a scenario with no training data for certain (harder)" prompts. | One reward model. The missing prompts are treated as a problem, and per-prompt percentiles are offered instead. Human ratings favoured a single Grow step although reward kept rising with more. |

## Each ingredient separately

* **Every grader must be satisfied (minimum instead of mean).** Coste et al. 2023 ([2310.02743](https://arxiv.org/abs/2310.02743), read): taking the minimum over a reward-model ensemble removes overoptimisation in best-of-n, in a synthetic setup. Eisenstein et al. 2023 ([2312.09244](https://arxiv.org/abs/2312.09244), read): ensembles "mitigate but do not eliminate" hacking, because "all reward models in the ensemble exhibit similar error patterns", and differences between mean and minimum are generally small. ProRubric 2026 ([2609.38847](https://arxiv.org/abs/2609.38847), read in part): under a sum of rubric items a policy can miss the decisive item and buy the points back elsewhere; requiring groups of items to hold together recovers about a third of the loss.
* **Skipping tasks with no passing sample.** Standard when the check is binary: STaR, RAFT variants, ReST-EM ([2312.06585](https://arxiv.org/abs/2312.06585), read in part).
* **Filtering out hacks is not enough once a model hacks.** MacDiarmid et al. 2025 ([2511.18397](https://arxiv.org/abs/2511.18397), read in part): after an RL run that ended at a 90% hack rate, supervised training on only the non-hacking episodes still gave a 30% hack rate, and misalignment remained. Azarbal et al. 2025, [*Training a Reward Hacker Despite Perfect Labels*](https://www.lesswrong.com/posts/dbYEoG7jNZbeWX39o/training-a-reward-hacker-despite-perfect-labels) (read in part): training on verified non-hacks raised hacking when the samples came from a hack-encouraging prompt that was then removed.
* **Limits of thresholds.** Kwa et al. 2024, *Catastrophic Goodhart* ([2407.14503](https://arxiv.org/abs/2407.14503), search): conditioning on a high proxy score gives no true gain when the proxy's error is heavy-tailed.

## What I did not find

A test of the full combination on soft tasks (a panel of quality graders, an absolute bar for each, whole tasks skipped, hacking measured), or an experiment that separates the effect of skipping from the effect of requiring agreement. The search was about a dozen queries and ten papers, so a miss is possible.
