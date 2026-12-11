# Inferentialist ELK

Can the logical and causal relations between sentences be used to find, inside a language model, its variable for a
fact (the diamond is in the vault) as opposed to its variables for the fact's appearances (the camera shows a diamond,
the guard believes there is a diamond)? This folder has an argument about which relations can do that, a toy setup,
and experiments on a 4B-parameter language model.

**Read `report.md`.** The argument behind it is in `notes/theory.md`.

The short version. The relation that separates a fact from its appearances is how credences respond to
*interventions*, and the place to test it is the model's response to interventions *described in its input*
(tampering is an intervention on the sensor), instead of interventions on its activations. Coherence between the
truth values of sentences does not separate them: on the toy, a search under coherence rules returns "what the
monitor shows". A probe constrained to give the same value with and without described tampering returns the fact at
all three places tested, including two where a probe trained on trusted stories returns the appearance. That
constraint carries about as much information as correct labels for tampering the labeller understands. The versions
that need less knowledge work in some places and fail in others.

## Layout

| path | what |
|---|---|
| `report.md` | the report: proposal, toy setup, results, limits, next steps |
| `notes/theory.md` | the argument, with the predictions and when each was written |
| `code/world.py` | story generator (the toy world, its questions, the factorial design) |
| `code/lm.py` | model wrapper: yes/no questions over a cached story prefix, activation capture, interventions |
| `code/collect.py`, `code/collect_all.sh` | run the model over a set of stories and store activations and answers; the runs used |
| `code/data.py` | loader for the stored activations |
| `code/probes.py` | probes: logistic regression, rule-constrained probes, premise-intervention probes |
| `code/e1_behaviour.py` | E1: the model's answers and how they respond to described interventions |
| `code/e2_oracle.py` | E2: what is linearly decodable at which position and layer |
| `code/e3_reporters.py` | E3: reporters at the answer position of the fact question |
| `code/e4_patch_test.py` | E4: patching the story's last token (is there a stored world state?) |
| `code/e5_predictor_site.py` | E5: reporters at the answer positions of the appearance questions (and of the fact question) |
| `code/e5_content_check.py` | what the content-invariance probe says on stories with a stuck monitor |
| `code/e6_transfer.py` | E6: transfer to other objects, other tampering mechanisms, evidential stories |
| `code/e7_steer.py` | E7: interventions on activations at the answer positions |
| `code/make_figures.py` | figures |
| `results/` | JSON output of every experiment, the printed tables (`results/logs/`), the stories with their labels (`results/stories/`), figures |

## Reproducing

Python 3.13 with `torch`, `transformers`, `numpy`, `scikit-learn`, `matplotlib`. The model is
`Qwen/Qwen3-4B-Instruct-2507` from the Hugging Face hub, run on CPU in bfloat16 (about 3.5 s per story with ten
questions on 4 cores; the full set of collections takes about an hour). The analysis scripts read the activation
cache from the directory in the environment variable `ELK_ACTS` (default: `acts/` next to `code/`). The model comes
from the Hugging Face cache; set `ELK_HF_HOME` to use another cache directory.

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

The activations themselves (about 0.8 GB) are not in the repository. The stories they were computed from are in
`results/stories/`.

## Status

One model, templated stories, linear probes, a few hundred stories. The report says what was checked and what was
not. Working branch: `claude/dreamy-edison-y2nnni`. Paths that stay on the working branch: `code/behav_check.py`
(model selection scratch).
