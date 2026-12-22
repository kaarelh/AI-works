# Has anyone trained models on edits to their chain of thought?

Search done 22 December 2026: about a dozen web searches over arXiv, OpenReview, LessWrong and the Alignment Forum. For the papers in the first table I read the abstract and the training objective, not the whole paper. A search like this can miss things, especially unpublished lab work.

**Short answer.** Training the *final answer* to respond to an edited chain has been done several times since 2024. I found one method that trains the *claims in between* after an edit, and it does not train them towards the right update. I found nothing that trains the next claims towards what follows from the edit, checks that claims which should not change stay put, or asks where a rewarded bias goes once this is trained.

## Closest work

| method | what is edited | what is trained | what is missing relative to the question |
|---|---|---|---|
| FRODO, [Paul et al. 2024](https://arxiv.org/abs/2402.13950) | the whole chain is swapped for a counterfactual one written by an LLM | the counterfactual **answer** given that chain, plus a margin between the original answer under the two chains | next claims |
| CSR, [Shihab, Akter & Sharma 2025](https://arxiv.org/abs/2509.01544) | an operator in the chain, such as + to − | the answer is penalised for **staying the same** | the right new answer; next claims |
| FRIT, now LIFT, [Swaroop et al. 2025, revised Oct 2026](https://arxiv.org/abs/2509.13334) | one step is replaced by a related but irrelevant fact | the current version puts loss on the **reasoning after the edit**: the model's own regenerated continuation, kept if it lowers the original answer's probability. For high-scoring traces the original correct answer is appended | the right update. The target is any continuation that was disrupted, and the appended answer can contradict the edited chain |
| CoSR, [Basu & Chakraborty 2026](https://arxiv.org/abs/2603.22816) | one step is dropped | RL reward when the answer **changes** | the right new answer; next claims |
| SGR-DPO, [Somov et al. 2026](https://arxiv.org/abs/2603.16475) | an item in a rubric, checklist or execution trace | the final decision that **follows from the edit** is preferred to the original one | next claims. Of these, it has the clearest standard for the right answer |
| CASE, [Wang et al. 2026](https://arxiv.org/abs/2607.18820) | the whole chain is swapped for a counterfactual one | loss on the counterfactual **answer** only, by design; plus masking the question from the answer | next claims |

## Same aim, other means

* **Cause by construction.** CausalCoT ([McMillan et al. 2026](https://arxiv.org/abs/2610.31639)) shows each step only the steps it depends on. Jia, Benton & Easley ([2026](https://arxiv.org/abs/2605.24286)) mask or perturb the route from prompt to answer during RL.
* **Edit the input, not the chain.** Counterfactual Simulation Training ([Hase & Potts 2026](https://arxiv.org/abs/2602.20710)) rewards chains that let a simulator predict the model's answers to changed questions.
* **Edit activations, not text.** Interchange intervention training ([Geiger et al. 2021](https://arxiv.org/abs/2112.00826)) swaps an internal variable and trains the output that a causal model says should follow. The idea in question is this method with the chain's claims as the variables.
* **Fix steps for accuracy.** Intervention Training ([Yang et al. 2026](https://arxiv.org/abs/2601.14209)) trains a model to replace its own wrong steps. The aim is better answers, not dependence between steps.

## How large is the problem in real models?

* Firke & Walte ([2026](https://arxiv.org/abs/2612.11852)) corrupted one arithmetic step in 499 chains across six architectures. The final answer was still right in 75 to 95% of cases. In a human audit, 86% of the survivals were genuine self-correction; the share that silently bridged over the error ran from 5 to 53% by model.
* Yee et al. ([2024](https://arxiv.org/abs/2405.15092)) separate open from silent recovery and find that different factors drive them.

So the reasonable response to an edit is sometimes to follow it and sometimes to object to it. Silently ignoring it is the unfaithful one.
