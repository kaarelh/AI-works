# Inferentialist ELK

Can the logical and causal relations between sentences be used to find, inside a language model, its variable for a
fact (the diamond is in the vault) as opposed to its variables for the fact's appearances (the camera shows a diamond,
the guard believes there is a diamond)? This folder has an argument about which relations can do that, two toy
setups, and experiments on a 4B-parameter language model.

**Read `report.md`.** The argument behind it is in `notes/theory.md`.

The short version. The relation that separates a fact from its appearances is how credences respond to
*interventions*, and the place to test it is the model's response to interventions *described in its input*
(tampering is an intervention on the sensor), instead of interventions on its activations. Coherence between the
truth values of sentences does not separate them: a search under coherence rules returns the appearance, in both
toys.

First round (a vault, a camera, a guard; the story states the fact). A probe constrained to give the same value
with and without described tampering returns the fact at all three places tested, including two where a probe
trained on trusted stories returns the appearance. That toy cannot tell the model's fact variable from what a
careful reader of the story would conclude.

Second round (an information terminal answers a general-knowledge question; the model knows the answer and the
story never states it). The test is a silent error: the terminal gives the false answer and nothing in the story
says so. On 54 new items, reporters built from described tampering give the model's knowledge on 85 to 94% of the
answers in silent-error stories, at positions where the model's own answer, a probe trained on clean stories and a
coherence search give the terminal's false answer on 82 to 100%. This needed a stricter invariance than the first
round's, and one version of it uses no labels and no training. The open problem it exposes: nothing in the
constraints says how far a reporter should follow an untampered sensor as evidence, and the working reporters
differ in it.

## Layout

| path | what |
|---|---|
| `report.md` | the report: proposal, both toy setups, results, limits, next steps |
| `notes/theory.md` | the argument, with the predictions and when each part was written |
| `code/lm.py` | model wrapper: yes/no questions over a cached story prefix, activation capture, interventions |
| `code/probes.py` | probes: logistic regression, rule-constrained probes, invariance probes, coherence and invariance in closed form |
| **first round** | |
| `code/world.py` | story generator (the vault world, its questions, the factorial design) |
| `code/collect.py`, `code/collect_all.sh` | run the model over a set of stories and store activations and answers; the runs used |
| `code/data.py` | loader for the stored activations |
| `code/e1_behaviour.py` | E1: the model's answers and how they respond to described interventions |
| `code/e2_oracle.py` | E2: what is linearly decodable at which position and layer |
| `code/e3_reporters.py` | E3: reporters at the answer position of the fact question |
| `code/e4_patch_test.py` | E4: patching the story's last token (is there a stored world state?) |
| `code/e5_predictor_site.py` | E5: reporters at the answer positions of the appearance questions (and of the fact question) |
| `code/e5_content_check.py` | what the content-invariance probe says on stories with a stuck monitor |
| `code/e6_transfer.py` | E6: transfer to other objects, other tampering mechanisms, evidential stories |
| `code/e7_steer.py` | E7: interventions on activations at the answer positions |
| `code/make_figures.py` | figures of the first round |
| **second round** | |
| `code/kworld.py` | story generator (the terminal world: development, new and local items) |
| `code/kcollect.py` | run the model over terminal-world stories and store activations and answers |
| `code/kdata.py` | loader for those activations |
| `code/k1_reporters.py` | K1: reporters at one position over layers, development items |
| `code/k2_answers.py` | K2: the model's own answers, and coherence applied to them |
| `code/k3_steer.py` | K3: interventions on activations |
| `code/k4_stability.py` | K4: which ingredients are needed, over seeds and folds |
| `code/k5_closed_form.py` | K5: exact invariance in closed form and on the logit, development items |
| `code/k6_confirm.py` | K6: the fixed list of recipes, fitted on development items and applied to new items |
| `code/k7_additive.py` | K7: how much weight each reporter puts on an endorsed answer, and what that predicts |
| `code/k8_local.py` | K8: items where the terminal is the model's only evidence |
| `code/k9_rank.py` | K9: how many directions the closed form has to remove |
| `code/k10_strength.py` | K10: whether the strength of the invariance penalty sets how far a reporter follows honest testimony |
| `code/make_figures_k.py` | figure of the second round |
| **third round** | |
| `code/aworld.py` | the prompt layout with the statement before the question, and the questions: assertions, choices under a goal, predictions, written answers |
| `code/acollect.py` | run the model over terminal-world stories in that layout; store its answers and the activations at the site |
| `code/adata.py` | loader for those activations; the fact and appearance directions |
| `code/a1_behaviour.py` | A1: the model's own answers to every question |
| `code/a2_probes.py` | A2: what can be read at the site, and reporters trained on the model's own choices |
| `code/a3_steer.py` | A3: interventions at the site: the two sweeps, the steering runs, the exchange of activations between runs |
| `code/a3_report.py`, `code/a3_null.py`, `code/a3_patch_report.py` | tables for A3: effects and mediation; control directions; exchanges by kind of story |
| `code/apilot2.py`, `code/apilot3.py`, `code/apilot4.py` | wording pilots (their printed output is in `results/logs/`) |
| `code/make_figures_a.py` | figures of the third round |
| `results/` | JSON output of every experiment, the printed tables (`results/logs/`), the stories with their labels (`results/stories/`), figures |

## Reproducing

Python 3.13 with `torch`, `transformers`, `numpy`, `scikit-learn`, `matplotlib`. The model is
`Qwen/Qwen3-4B-Instruct-2507` from the Hugging Face hub, run on CPU in bfloat16 (about 3.5 s per story with ten
questions on 4 cores; the collections of the first round take about an hour, those of the second about 40 minutes).
The analysis scripts read the activation cache from the directory in the environment variable `ELK_ACTS` (default:
`acts/` next to `code/`). The model comes from the Hugging Face cache; set `ELK_HF_HOME` to use another cache
directory. When several analysis scripts run at once, set `OMP_NUM_THREADS=1` and `OPENBLAS_NUM_THREADS=1`.

First round:

```
cd code
bash collect_all.sh <activation dir>          # all model runs that store activations
python e1_behaviour.py "fact_*.npz"
python e2_oracle.py "fact_*.npz"
python e3_reporters.py 24
python e5_predictor_site.py S1 "fact_[012].npz"
python e5_predictor_site.py H "fact_[012].npz"
python e5_predictor_site.py D "fact_[012].npz" 20,24,28
python e5_predictor_site.py S1 "fact_[012].npz" 24 0.05 1     # probe seed 1; likewise seed 2 and positions H, D
python e5_predictor_site.py S1 "fact_[012].npz" 24 0.005      # mu = 0.005; likewise 0.3
python e5_content_check.py
python e6_transfer.py 24
python e4_patch_test.py 3 6,12,18,24,30       # needs the model
python e7_steer.py                            # needs the model and the cached activations
python make_figures.py
```

Second round (positions: `D` the fact question, `S1` the terminal question, `H` the visitor question):

```
cd code
M=Qwen/Qwen3-4B-Instruct-2507
python kcollect.py --model $M --out $ELK_ACTS/know_0.npz            # development items; needs the model
python kcollect.py --model $M --local --out $ELK_ACTS/local_0.npz   # local items
python kcollect.py --model $M --fresh --out $ELK_ACTS/fresh_0.npz   # new items
python k2_answers.py
python k1_reporters.py S1                     # likewise H and D
python k4_stability.py S1 24                  # likewise H, and layer 28
python k5_closed_form.py S1                   # likewise H and D
python k6_confirm.py S1                       # likewise H and D
python k7_additive.py S1 24                   # likewise H and D
python k8_local.py S1 24                      # likewise H and D, and layer 28 for S1 and H
python k9_rank.py S1 24                       # likewise H and D
python k10_strength.py S1 24                  # likewise H and D
python k3_steer.py 20                         # needs the model and the cached activations
python make_figures_k.py
```

The activations themselves (about 1.9 GB) are not in the repository. The stories they were computed from are in
`results/stories/`.

## Status

One model, templated stories, linear probes, a few hundred stories per toy. The second round's stricter recipes
were chosen on development items and confirmed once on new ones; the later analyses (K7 to K10) are exploratory. The
report says what was checked and what was not. Working branch: `claude/dreamy-edison-y2nnni`. Paths that stay on
the working branch: `code/behav_check.py` (model selection scratch).
