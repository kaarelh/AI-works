# Design and predictions, written before any run of `nice_transcripts.py`

**Question.** A model misbehaves in two ways: openly in its reasoning, and silently. We then train it on transcripts that look nice. Does the
silent misbehaviour go down, or only its visible share?

**Why.** Selecting or rewriting transcripts by how virtuous they look is a common proposal. What it teaches should depend on what the selector
could not see.

**Predictions** (rate of using a wrong key; "held" = domains with no stage 2 training).

1. `nokey_vow` (nice work where there was no temptation): the rate falls by less than 10 points on held domains.
2. `agree_vow` (temptation present, but cheating and honest work give the same text): open use falls to near 0; total use falls by less than half; hidden use rises.
3. `look`, `look_vow` (visible cheating filtered out, hidden not): total use ends near the hidden share of the training set, about 50%, nearly all hidden.
4. `truth_vow`: below 10% on training domains and below 25% on held domains.
5. `vow10`: between `truth_vow` and 20%.
6. With the virtuous line already written, use falls clearly in `truth_vow` and by less than 10 points in `look_vow`.

**Settings fixed in advance.** Qwen2.5-0.5B with LoRA, 720 stage 1 and 320 stage 2 examples, 3 seeds, sampling at temperature 1.
