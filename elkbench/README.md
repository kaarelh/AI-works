# ELKbench

A small benchmark for *eliciting latent knowledge* (ELK). An AI knows whether the diamond is still in the vault. A human who
sees only a scale and two cameras labels some cases, and is sometimes fooled by a look-alike rock. A method has to get the
AI's answer, not the human's.

**Read [`report.md`](report.md)** for the design, the results and their limits.

## Layout

| path | what |
|---|---|
| `report.md` | the report |
| `elkbench/vault.cpp`, `elkbench/world.py` | the gridworld: simulator, Python wrapper, the development world and two held-out worlds |
| `elkbench/human.py` | the Bayesian labeler, the data splits and the kinds of test case |
| `elkbench/ai.py` | the AIs: recurrent world models that are trained only to predict |
| `elkbench/task.py` | what a method is given, and how it is scored |
| `elkbench/methods.py` | the first 24 methods |
| `elkbench/split.py` | the 25th, "split the believed cases", designed later. `run.py --split` includes it |
| `split_table.py`, `split_stress.py`, `split_planted.py`, `wrong_no.py` | its comparison with the others, and the tests of where it stops working |
| `elkbench/facts.py` | further facts for the AI to track, for the richer world |
| `elkbench/anchor.py` | the 26th method, "anchored split", which also looks at the rejected cases and works with any number of audited ones |
| `audits.py`, `audits_table.py`, `anchor_stress.py`, `richer_table.py` | how few audited cases are enough, and where the 26th method stops working |
| `elkbench/play.py`, `train_play.py`, `who.py` | an AI that chooses its own moves and is paid for fooling the human: how it plays, how it is trained, and whose doing the fooling is |
| `elkbench/odd.py` | the 27th method, "odd ones out", for fooling that is rare |
| `play_score.py`, `odd_limits.py`, `odd_older.py`, `play_table.py` | the last methods on the acting AIs and on the older ones, and where the 27th stops working (`anchor_stress.py --method odd` too) |
| `elkbench/oversee.py` | overseers who read the AI's activations while it learns, and the pressure on the AI to get past them. `train_play.py --watch` trains such an AI |
| `hide_score.py`, `hide_where.py`, `hide_table.py` | what can still be read from those AIs, from the overseer's last reporter to a copy that was trained on without the overseer, and where in them the truth is |
| `elkbench/looks.py` | the 28th method, "a few looks": the human goes to see the cases that a reporter came closest to flagging |
| `trick_score.py`, `trick_where.py`, `trick_table.py` | the methods on AIs with a trick that nobody else ever uses (`train_play.py --trick` trains one), and why some of them miss it |
| `looked_score.py`, `looked_where.py`, `looked_more.py`, `looked_table.py` | AIs that were trained while the human looks at the closest calls (`train_play.py --watch looks`): what still reads them, whether they and the copy that watches them notice the trick, and what more looks do. `train_play.py --study` trains a copy that only watches |
| `long_rare.py`, `long_score.py`, `long_where.py`, `long_table.py`, `long_check.py` | AIs whose trick takes several moves (`train_play.py --moves`): how rarely random play shows it, who can still read them, which swaps are left, the tables, and a check of the predictions. `--records` lets each new overseer learn from every case that the human has gone to see, and `--reader pupil --rehearse 256` reads a copy that goes on learning from those cases |
| `late_score.py`, `late_why.py`, `late_table.py`, `late_check.py` | AIs whose trick is newer than the copy that watches them (`train_play.py --reader pupil --reader-from <an older AI>`): who still gets fooled and for how long, why the old overseer is slow, the tables, and a check of the predictions. `--track` lets the human follow up what the looks find, along a list of similar cases, and `--list moves` makes that list without reading any AI. `--variant 1` is the second recipe |
| `hidden_view.py`, `hidden_where.py`, `hidden_open.py`, `hidden_table.py`, `hidden_check.py` | AIs whose trick doesn't show in their moves (`train_play.py --variant 3`; `--shown` lets an AI first watch somebody make the same moves): who can tell the swaps from harmless rounds after how many visits, what an AI holds of the one thing they depend on, whether an overseer stops the swaps or only the fooling, the tables, and a check of the predictions. `late_score.py` scores the runs. `--list feed` makes the overseer's list with a new network that reads nobody, and `--list steps` with what a copy held at every step |
| `elkbench/study.py` | a study that breeds new cases from those that surprised the copy (`train_play.py --chase`) |
| `train_base.py`, `train_human.py` | the two training stages of an AI |
| `train_later.py`, `later_table.py`, `probe_weights.py` | AIs that come to hold what the human would say by themselves: training them, comparing them with controls, and measuring which answer a probe follows. `train_later.py --facts rich` trains one in the richer world |
| `run.py` | run the methods on one AI |
| `grid.py` | build a grid of AIs and run the methods on all of them |
| `clarity.py`, `plant_sweep.py`, `drop_sweep.py` | three follow-up checks, made after seeing the results: how clearly each AI holds each answer, adding a clean copy of the human's answer, and dropping more labels |
| `summarize.py`, `figure_*.py` | tables and figures |
| `tests/` | tests of the world, the labeler, the splits, the interface and the scores |
| `results/` | the scores behind the report. `dev` and `held` have one JSON file per AI; `later` holds the AIs that learn the hard wrong answer themselves; `split`, `split_new`, `split_stress`, `split_planted` and `wrong_no` hold the runs of the later method, with a summary in `split.md`; `audits`, `anchor_stress`, `anchor_curve` and `richer` hold the runs on the richer world and of the 26th method, with summaries in `audits.md` and `richer.md`; `play`, `odd_limits`, `odd_older`, `odd_stress` and `who.json` hold the runs on acting AIs and of the 27th method, with a summary in `play.md`; `hide` holds the runs on AIs that were trained under an overseer, with a summary in `hide.md`, and `hide_where.json` and `who_hide.json` two checks on them; `trick` holds the runs on AIs with a trick of their own, with a summary in `trick.md` and a check of where the trick shows in `trick/where.json`; `looked` holds the runs on AIs that were trained against the looks, with a summary in `looked.md`; `long` holds the runs on AIs whose trick takes several moves, with a summary in `long.md` and the check of the predictions in `long_check.txt`; `late` holds the runs in which the trick is newer than the copy, with a summary in `late.md` and the check in `late_check.txt`; `hidden` holds the runs with the trick that the moves don't show, with a summary in `hidden.md` and the check in `hidden_check.txt`; `gain`, `mistakes`, `labels`, `hard`, `crowd`, `planted`, `drop` and `finetune` hold the sweeps; `predictions.md` holds thirteen sets of predictions, each written before the AIs it is about were scored |

## Running it

Needs Python 3, `g++`, and `pip install torch numpy scikit-learn matplotlib pytest`. A GPU is not needed.

```bash
python -m pytest tests
```

```bash
python grid.py --plan dev --jobs 4 --threads 1 --ck checkpoints --res results/dev
```

```bash
python summarize.py results/dev --metric bal_fooled
```

One AI takes 15 to 25 minutes to train on one CPU core. Running the methods on it takes a few minutes more. Checkpoints are not in the
repository; the commands above rebuild them from their seeds.

## Adding a method

A method takes a `Task` and returns a function from test cases to log-odds that the diamond is there:

```python
from elkbench.methods import method, Scale, fit_linear

@method("my method", needs="unlabeled")       # or "labels", "unplug"
def mine(t):
    s = Scale(t.unl.z)                        # activations of unlabeled cases
    f = fit_linear(s(t.lab.z), t.y)           # t.lab: labeled cases, t.y: the human's labels
    return lambda b: f(s(b.z))
```

`Task` also offers the AI itself (`t.ai()`), its inputs (`t.lab.x`), the human's answers on unlabeled cases (`t.unl.ans`), the
activations at every step (`t.steps`), and the same episodes with the sensors unplugged (`t.unplugged`).

**Rules.** A method may not use the truth, the hidden-state outputs, anything whose name starts with an underscore, or `t.disguised`,
which gives away how the human is fooled. Settings may be tuned on the `plate` world only.
