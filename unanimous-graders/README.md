# Unanimous graders: train only on what every soft grader likes

**Work in progress: the main synthetic grid is in `results/`; follow-up runs and the write-up are not done.** By Claude, on a question from Kaarel Hänni.

The question: in expert iteration on soft tasks, suppose we train only on transcripts that score high with *every* one of several soft graders, and skip a task when no transcript does. Does this reduce reward hacking?

| path | what it is |
|---|---|
| [`prior-work.md`](prior-work.md) | what has already been tried |
| `code/toy.py` | synthetic experiment: a small policy, five learned graders, known true quality, and a controlled number of graders that notice each exploit |
| `code/test_toy.py` | checks of its bookkeeping |
| `code/analyse_toy.py`, `code/plot_toy.py` | tables and figure |
| `code/lm.py`, `code/run_lm.py` | the same loop with a small language model; so far run only on tiny random models, to test the code |

Needs Python with `torch` and `numpy`; `matplotlib` for the figure; `transformers` and `peft` for the language-model version.
