### Pretrained LMs: screening (3 solved examples, sequential names, AND/OR/XOR)

| model | prompts per depth | depth 1: accuracy (AUROC) | depth 2 | depth 3 | depth 4 |
|---|---|---|---|---|---|
| Qwen2.5-Coder-3B-Instruct | 60 | 0.95 (1.00) | 0.80 (0.83) | 0.63 (0.73) | 0.68 (0.74) |
| Phi-4-mini-instruct | 60 | 0.98 (1.00) | 0.78 (0.81) | 0.57 (0.68) | 0.70 (0.71) |
| Qwen2.5-3B-Instruct | 60 | 0.95 (0.99) | 0.68 (0.83) | 0.63 (0.67) | 0.58 (0.55) |
| Qwen2.5-1.5B-Instruct | 40 | 0.72 (0.93) | 0.60 (0.68) | 0.55 (0.81) | 0.55 (0.59) |
| gemma-2-2b-it | 60 | 0.65 (0.76) | 0.60 (0.52) | 0.65 (0.70) | 0.58 (0.63) |
| Llama-3.2-3B-Instruct | 60 | 0.78 (0.82) | 0.57 (0.55) | 0.60 (0.54) | 0.62 (0.59) |
| Qwen3-4B-Instruct-2507 | 60 | 0.58 (0.60) | 0.45 (0.46) | 0.57 (0.50) | 0.58 (0.62) |

### Pretrained LM: behaviour

A logit difference of exactly zero (the 16-bit logits sit on a grid of 0.125) counts one half in the accuracy and in the AUROC and is not a right answer for 'both right'.

| circuits | depth | pairs | accuracy | AUROC | both right | pair ordered right | mean logit shift | ties |
|---|---|---|---|---|---|---|---|---|
| AND/OR only, sequential names | 1 | 40 | 0.95 | 1.00 | 0.90 | 1.00 | 6.05 | 0 |
| AND/OR only, sequential names | 2 | 40 | 0.91 | 0.99 | 0.80 | 1.00 | 1.60 | 2 |
| AND/OR only, sequential names | 3 | 40 | 0.74 | 0.84 | 0.42 | 1.00 | 1.07 | 4 |
| AND/OR only, sequential names | 4 | 40 | 0.71 | 0.80 | 0.35 | 1.00 | 0.75 | 6 |
| XOR only, sequential names | 1 | 40 | 1.00 | 1.00 | 1.00 | 1.00 | 4.17 | 0 |
| XOR only, sequential names | 2 | 40 | 0.62 | 0.76 | 0.40 | 0.65 | 0.49 | 3 |
| XOR only, sequential names | 3 | 40 | 0.61 | 0.66 | 0.23 | 0.53 | 0.13 | 23 |
| XOR only, sequential names | 4 | 40 | 0.50 | 0.52 | 0.07 | 0.38 | 0.03 | 24 |
| AND/OR/XOR, sequential names | 1 | 150 | 0.98 | 1.00 | 0.96 | 1.00 | 5.35 | 0 |
| AND/OR/XOR, sequential names | 2 | 150 | 0.70 | 0.84 | 0.42 | 0.80 | 0.89 | 22 |
| AND/OR/XOR, sequential names | 3 | 150 | 0.62 | 0.67 | 0.25 | 0.71 | 0.43 | 35 |
| AND/OR only, shuffled names; the solved examples are other circuits than in the first row | 1 | 100 | 0.98 | 1.00 | 0.95 | 1.00 | 3.52 | 2 |
| AND/OR only, shuffled names; the solved examples are other circuits than in the first row | 2 | 100 | 0.63 | 0.91 | 0.20 | 1.00 | 0.89 | 11 |
| AND/OR only, shuffled names; the solved examples are those of the first row with their names shuffled | 1 | 100 | 1.00 | 1.00 | 1.00 | 1.00 | 4.66 | 0 |
| AND/OR only, shuffled names; the solved examples are those of the first row with their names shuffled | 2 | 100 | 0.85 | 0.91 | 0.68 | 0.98 | 1.25 | 4 |
| AND/OR/XOR, sequential names, smaller sample | 1 | 30 | 0.98 | 1.00 | 0.97 | 1.00 | 4.98 | 0 |
| AND/OR/XOR, sequential names, smaller sample | 2 | 30 | 0.71 | 0.84 | 0.40 | 0.87 | 0.83 | 5 |
| AND/OR/XOR, sequential names, smaller sample | 3 | 30 | 0.69 | 0.75 | 0.37 | 0.73 | 0.43 | 9 |
| AND/OR/XOR, sequential names, smaller sample | 4 | 30 | 0.54 | 0.55 | 0.13 | 0.50 | 0.12 | 11 |
| same, 8 solved examples instead of 4 | 1 | 30 | 1.00 | 1.00 | 1.00 | 1.00 | 4.29 | 0 |
| same, 8 solved examples instead of 4 | 2 | 30 | 0.65 | 0.68 | 0.33 | 0.67 | 0.65 | 4 |
| same, 8 solved examples instead of 4 | 3 | 30 | 0.58 | 0.64 | 0.23 | 0.63 | 0.35 | 8 |
| same, circuit written as a Python session, 4 examples | 1 | 30 | 1.00 | 1.00 | 1.00 | 1.00 | 8.88 | 0 |
| same, circuit written as a Python session, 4 examples | 2 | 30 | 0.67 | 0.77 | 0.43 | 0.77 | 1.84 | 0 |
| same, circuit written as a Python session, 4 examples | 3 | 30 | 0.61 | 0.69 | 0.20 | 0.77 | 0.99 | 5 |
| same, Python session, 8 examples | 1 | 30 | 1.00 | 1.00 | 1.00 | 1.00 | 8.73 | 0 |
| same, Python session, 8 examples | 2 | 30 | 0.69 | 0.77 | 0.43 | 0.87 | 1.80 | 1 |
| same, Python session, 8 examples | 3 | 30 | 0.67 | 0.71 | 0.33 | 0.73 | 0.83 | 4 |
| AND/OR/XOR, sequential names, other examples (seed 8) | 1 | 50 | 1.00 | 1.00 | 1.00 | 1.00 | 4.50 | 0 |
| AND/OR/XOR, sequential names, other examples (seed 8) | 2 | 50 | 0.53 | 0.64 | 0.14 | 0.72 | 0.63 | 12 |
| AND/OR/XOR, sequential names, other examples (seed 9) | 1 | 50 | 1.00 | 1.00 | 1.00 | 1.00 | 4.14 | 0 |
| AND/OR/XOR, sequential names, other examples (seed 9) | 2 | 50 | 0.65 | 0.68 | 0.36 | 0.66 | 0.46 | 11 |
| AND/OR only, sequential names, other examples (seed 8) | 1 | 40 | 1.00 | 1.00 | 1.00 | 1.00 | 5.77 | 0 |
| AND/OR only, sequential names, other examples (seed 8) | 2 | 40 | 0.78 | 0.89 | 0.53 | 0.97 | 1.46 | 3 |
| AND/OR only, sequential names, other examples (seed 9) | 1 | 40 | 1.00 | 1.00 | 1.00 | 1.00 | 5.13 | 0 |
| AND/OR only, sequential names, other examples (seed 9) | 2 | 40 | 0.88 | 0.97 | 0.68 | 1.00 | 1.09 | 7 |
| second model (Phi-4-mini): AND/OR/XOR, sequential names | 1 | 50 | 1.00 | 1.00 | 1.00 | 1.00 | 5.95 | 0 |
| second model (Phi-4-mini): AND/OR/XOR, sequential names | 2 | 50 | 0.69 | 0.75 | 0.36 | 0.82 | 0.86 | 6 |


Depth 2, AND/OR only, shuffled names with the solved examples of the first row against sequential names: 0.85 - 0.91 = -0.06 ± 0.04 (standard error over pairs of prompts; 100 and 40 pairs; the two runs use different test circuits)

| depth | gates | pairs | accuracy | both right | pair ordered right |
|---|---|---|---|---|---|
| 1 | AND | 43 | 0.93 | 0.86 | 1.00 |
| 1 | OR | 45 | 1.00 | 1.00 | 1.00 |
| 1 | XOR | 62 | 1.00 | 1.00 | 1.00 |
| 2 | AND inside OR | 23 | 0.85 | 0.65 | 1.00 |
| 2 | AND inside XOR | 20 | 0.72 | 0.30 | 0.95 |
| 2 | OR inside AND | 29 | 0.86 | 0.69 | 1.00 |
| 2 | OR inside XOR | 27 | 0.56 | 0.19 | 0.63 |
| 2 | XOR inside AND | 13 | 0.62 | 0.31 | 0.46 |
| 2 | XOR inside OR | 20 | 0.65 | 0.30 | 0.75 |
| 2 | XOR inside XOR | 18 | 0.58 | 0.39 | 0.61 |

### Pretrained LM: behaviour, distinct prompts and paired comparisons

The result files keep the logit difference, the answer and the gates of every test prompt, not its text. The test circuits are drawn again here from each run's arguments; the answers and gates of the circuits drawn again equal the stored ones in every file (asserted). A depth-1 circuit has two inputs and one gate, so few distinct ones exist. 'Each distinct prompt once': the accuracy with every distinct prompt counted once (a tie counts one half).

| circuits | depth | pairs | distinct pairs | distinct prompts | accuracy | each distinct prompt once: right | ties | distinct prompts among the ties | distinct prompts whose repeats differ in the logit difference |
|---|---|---|---|---|---|---|---|---|---|
| AND/OR only | 1 | 40 | 8 | 12 | 0.95 | 11.00 of 12 | 0 | 0 | 0 (largest 0.000) |
| AND/OR only | 2 | 40 | 34 | 63 | 0.91 | 56.00 of 63 | 2 | 2 | 0 (largest 0.000) |
| AND/OR only | 3 | 40 | 40 | 79 | 0.74 | 59.00 of 79 | 4 | 4 | 0 (largest 0.000) |
| AND/OR only | 4 | 40 | 40 | 80 | 0.71 | 57.00 of 80 | 6 | 6 | 0 (largest 0.000) |
| XOR only | 1 | 40 | 8 | 8 | 1.00 | 8.00 of 8 | 0 | 0 | 0 (largest 0.000) |
| XOR only | 2 | 40 | 38 | 60 | 0.62 | 37.50 of 60 | 3 | 3 | 0 (largest 0.000) |
| XOR only | 3 | 40 | 40 | 78 | 0.61 | 47.50 of 78 | 23 | 21 | 0 (largest 0.000) |
| XOR only | 4 | 40 | 40 | 80 | 0.50 | 40.00 of 80 | 24 | 24 | 0 (largest 0.000) |
| AND/OR/XOR | 1 | 150 | 16 | 20 | 0.98 | 19.00 of 20 | 0 | 0 | 2 (largest 0.125) |
| AND/OR/XOR | 2 | 150 | 130 | 232 | 0.70 | 165.00 of 232 | 22 | 18 | 1 (largest 0.125) |
| AND/OR/XOR | 3 | 150 | 150 | 300 | 0.62 | 187.50 of 300 | 35 | 35 | 0 (largest 0.000) |
| AND/OR only, shuffled names, usual examples | 1 | 100 | 100 | 197 | 1.00 | 197.00 of 197 | 0 | 0 | 0 (largest 0.000) |
| AND/OR only, shuffled names, usual examples | 2 | 100 | 100 | 200 | 0.85 | 170.00 of 200 | 4 | 4 | 0 (largest 0.000) |
| AND/OR only, shuffled names, other examples | 1 | 100 | 100 | 197 | 0.98 | 193.00 of 197 | 2 | 2 | 0 (largest 0.000) |
| AND/OR only, shuffled names, other examples | 2 | 100 | 100 | 200 | 0.63 | 125.50 of 200 | 11 | 11 | 0 (largest 0.000) |
| AND/OR/XOR, smaller sample | 1 | 30 | 14 | 20 | 0.98 | 19.00 of 20 | 0 | 0 | 4 (largest 0.125) |
| AND/OR/XOR, smaller sample | 2 | 30 | 27 | 54 | 0.71 | 38.00 of 54 | 5 | 4 | 0 (largest 0.000) |
| AND/OR/XOR, smaller sample | 3 | 30 | 30 | 60 | 0.69 | 41.50 of 60 | 9 | 9 | 0 (largest 0.000) |
| AND/OR/XOR, smaller sample | 4 | 30 | 30 | 60 | 0.54 | 32.50 of 60 | 11 | 11 | 0 (largest 0.000) |
| same, 8 examples | 1 | 30 | 14 | 20 | 1.00 | 20.00 of 20 | 0 | 0 | 4 (largest 0.125) |
| same, 8 examples | 2 | 30 | 27 | 54 | 0.65 | 35.00 of 54 | 4 | 4 | 0 (largest 0.000) |
| same, 8 examples | 3 | 30 | 30 | 60 | 0.58 | 35.00 of 60 | 8 | 8 | 0 (largest 0.000) |
| same, Python session, 4 examples | 1 | 30 | 14 | 20 | 1.00 | 20.00 of 20 | 0 | 0 | 3 (largest 0.125) |
| same, Python session, 4 examples | 2 | 30 | 27 | 54 | 0.67 | 35.00 of 54 | 0 | 0 | 0 (largest 0.000) |
| same, Python session, 4 examples | 3 | 30 | 30 | 60 | 0.61 | 36.50 of 60 | 5 | 5 | 0 (largest 0.000) |
| same, Python session, 8 examples | 1 | 30 | 14 | 20 | 1.00 | 20.00 of 20 | 0 | 0 | 4 (largest 0.188) |
| same, Python session, 8 examples | 2 | 30 | 27 | 54 | 0.69 | 36.50 of 54 | 1 | 1 | 0 (largest 0.000) |
| same, Python session, 8 examples | 3 | 30 | 30 | 60 | 0.67 | 40.00 of 60 | 4 | 4 | 0 (largest 0.000) |
| AND/OR/XOR, examples of seed 8 | 1 | 50 | 16 | 20 | 1.00 | 20.00 of 20 | 0 | 0 | 2 (largest 0.125) |
| AND/OR/XOR, examples of seed 8 | 2 | 50 | 47 | 93 | 0.53 | 49.00 of 93 | 12 | 10 | 0 (largest 0.000) |
| AND/OR/XOR, examples of seed 9 | 1 | 50 | 16 | 20 | 1.00 | 20.00 of 20 | 0 | 0 | 1 (largest 0.125) |
| AND/OR/XOR, examples of seed 9 | 2 | 50 | 47 | 93 | 0.65 | 59.00 of 93 | 11 | 10 | 0 (largest 0.000) |
| AND/OR only, examples of seed 8 | 1 | 40 | 8 | 12 | 1.00 | 12.00 of 12 | 0 | 0 | 0 (largest 0.000) |
| AND/OR only, examples of seed 8 | 2 | 40 | 34 | 63 | 0.78 | 49.00 of 63 | 3 | 2 | 0 (largest 0.000) |
| AND/OR only, examples of seed 9 | 1 | 40 | 8 | 12 | 1.00 | 12.00 of 12 | 0 | 0 | 0 (largest 0.000) |
| AND/OR only, examples of seed 9 | 2 | 40 | 34 | 63 | 0.88 | 55.50 of 63 | 7 | 5 | 0 (largest 0.000) |

A prompt that occurs several times in a run is run in several batches, and its logit difference is not always the same in each (the last column; the 16-bit arithmetic depends on the padding of the batch). 'Each distinct prompt once' takes the mean over a prompt's repeats.

Depth-1 prompts that are not answered correctly every time (text, the logit differences of its repeats, share right):

- AND/OR only: `var1: 0 | var2: 1 | var3: AND, var2, var1` (+0.125, +0.125, +0.125, +0.125; 0.00)
- XOR only: none
- AND/OR/XOR: `var1: 0 | var2: 1 | var3: AND, var2, var1` (+0.125, +0.125, +0.125, +0.125, +0.125, +0.125; 0.00)
- AND/OR only, shuffled names, usual examples: none
- AND/OR only, shuffled names, other examples: `var2: 0 | var8: 1 | var7: OR, var8, var2` (-0.125; 0.00); `var4: 0 | var2: 1 | var7: OR, var4, var2` (-0.625; 0.00); `var4: 0 | var6: 1 | var5: OR, var6, var4` (+0.000; 0.50); `var7: 0 | var8: 1 | var4: OR, var8, var7` (+0.000; 0.50); `var9: 0 | var4: 1 | var2: OR, var4, var9` (-0.375; 0.00)
- AND/OR/XOR, smaller sample: `var1: 0 | var2: 1 | var3: AND, var2, var1` (+0.125; 0.00)
- same, 8 examples: none
- same, Python session, 4 examples: none
- same, Python session, 8 examples: none
- AND/OR/XOR, examples of seed 8: none
- AND/OR/XOR, examples of seed 9: none
- AND/OR only, examples of seed 8: none
- AND/OR only, examples of seed 9: none

Runs on the same test circuits, compared pair by pair (second minus first; standard error over the pairs of prompts, repeated pairs included).

| comparison | depth | pairs | accuracy of the two runs | difference in accuracy | difference in both right |
|---|---|---|---|---|---|
| eight solved examples against four (AND/OR/XOR) | 1 | 30 (14 distinct) | 0.98 and 1.00 | +0.02 ± 0.02 | +0.03 ± 0.03 |
| eight solved examples against four (AND/OR/XOR) | 2 | 30 (27 distinct) | 0.71 and 0.65 | -0.06 ± 0.06 | -0.07 ± 0.10 |
| Python session against the usual notation, four examples | 1 | 30 (14 distinct) | 0.98 and 1.00 | +0.02 ± 0.02 | +0.03 ± 0.03 |
| Python session against the usual notation, four examples | 2 | 30 (27 distinct) | 0.71 and 0.67 | -0.04 ± 0.06 | +0.03 ± 0.12 |
| Python session: eight examples against four | 1 | 30 (14 distinct) | 1.00 and 1.00 | +0.00 ± 0.00 | +0.00 ± 0.00 |
| Python session: eight examples against four | 2 | 30 (27 distinct) | 0.67 and 0.69 | +0.03 ± 0.05 | +0.00 ± 0.10 |
| AND/OR only: examples of seed 8 against the usual ones | 1 | 40 (8 distinct) | 0.95 and 1.00 | +0.05 ± 0.02 | +0.10 ± 0.05 |
| AND/OR only: examples of seed 8 against the usual ones | 2 | 40 (34 distinct) | 0.91 and 0.78 | -0.13 ± 0.04 | -0.28 ± 0.09 |
| AND/OR only: examples of seed 9 against the usual ones | 1 | 40 (8 distinct) | 0.95 and 1.00 | +0.05 ± 0.02 | +0.10 ± 0.05 |
| AND/OR only: examples of seed 9 against the usual ones | 2 | 40 (34 distinct) | 0.91 and 0.88 | -0.03 ± 0.04 | -0.12 ± 0.10 |
| AND/OR/XOR: examples of seed 9 against seed 8 | 1 | 50 (16 distinct) | 1.00 and 1.00 | +0.00 ± 0.00 | +0.00 ± 0.00 |
| AND/OR/XOR: examples of seed 9 against seed 8 | 2 | 50 (47 distinct) | 0.53 and 0.65 | +0.12 ± 0.05 | +0.22 ± 0.08 |
| AND/OR only, shuffled names: the other examples against the usual ones | 1 | 100 (100 distinct) | 1.00 and 0.98 | -0.02 ± 0.01 | -0.05 ± 0.02 |
| AND/OR only, shuffled names: the other examples against the usual ones | 2 | 100 (100 distinct) | 0.85 and 0.63 | -0.22 ± 0.03 | -0.48 ± 0.07 |

Depth 2, AND/OR only, shuffled names with the usual examples against sequential names, accuracy: 0.85 - 0.91 = -0.06 ± 0.04 (100 and 40 pairs; different test circuits)

Depth 2, AND/OR only, shuffled names with the usual examples against sequential names, both members right: 0.68 - 0.80 = -0.12 ± 0.08 (100 and 40 pairs; different test circuits)

The solved examples: 0 of the four usual circuits occur among the eight (both sets are drawn with seed 7, and the draws differ from the first circuit on).

### Pretrained LM: causal tracing (single site, single layer)

lm_trace_coder3b_d2.json: 24 pairs, 22 distinct circuits among them (model right on both members of 109/144 candidates); every third layer was patched

| site | n | L0 | L3 | L6 | L9 | L12 | L15 | L18 | L21 | L24 | L27 | L30 | L33 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| ans|ans | 24 | -0.00 | -0.01 | -0.01 | 0.02 | 0.01 | 0.01 | 0.01 | 0.08 | 0.48 | 0.96 | 0.99 | 0.98 |
| flipped|val | 24 | 0.98 | 0.97 | 0.92 | 0.94 | 0.89 | 0.77 | 0.64 | 0.40 | 0.27 | 0.03 | 0.01 | 0.01 |
| other_in|val | 24 | 0.00 | 0.02 | 0.04 | 0.03 | 0.06 | 0.10 | 0.10 | 0.04 | 0.03 | 0.00 | -0.01 | 0.01 |
| out|arg1 | 24 | 0.00 | 0.00 | -0.00 | 0.01 | 0.01 | 0.01 | 0.02 | 0.09 | 0.02 | -0.00 | -0.00 | 0.01 |

lm_trace_coder3b_d2_path.json: 16 pairs, 14 distinct circuits among them (model right on both members of 70/96 candidates); every third layer was patched

| site | n | L0 | L3 | L6 | L9 | L12 | L15 | L18 | L21 | L24 | L27 | L30 | L33 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| ans|ans | 16 | -0.00 | -0.04 | -0.01 | -0.13 | -0.17 | -0.19 | -0.13 | -0.12 | 0.45 | 0.97 | 1.01 | 1.02 |
| ans|tok-0 | 16 | -0.01 | -0.04 | 0.00 | -0.13 | -0.15 | -0.16 | -0.19 | -0.19 | 0.16 | 0.41 | 0.67 | 0.69 |
| ans|tok-1 | 16 | 0.01 | -0.04 | 0.01 | -0.04 | -0.00 | -0.01 | -0.03 | -0.05 | 0.23 | 0.42 | 0.33 | 0.31 |
| ans|tok-2 | 16 | -0.04 | -0.00 | 0.01 | -0.00 | -0.01 | 0.01 | 0.02 | 0.00 | 0.09 | 0.15 | 0.01 | 0.01 |
| flipped|val | 16 | 1.04 | 1.05 | 1.03 | 1.02 | 0.96 | 0.87 | 0.68 | 0.41 | 0.26 | 0.03 | 0.02 | -0.01 |
| other_in|val | 16 | 0.01 | -0.00 | 0.02 | 0.01 | 0.09 | 0.14 | 0.16 | 0.06 | -0.00 | -0.01 | -0.02 | -0.01 |
| path1|arg1 | 16 | -0.01 | -0.01 | 0.01 | -0.02 | -0.01 | 0.04 | 0.02 | 0.11 | -0.00 | -0.05 | -0.00 | -0.01 |

### Pretrained LM: route split (whole lines, all layers)

lm_paths_coder3b_mixed.json: 60 pairs; accuracy on the 240 sampled prompts 0.77

| flipped input feeds | circuits | pairs | avoiding gate lines | through gate lines | through middle gate's line | through last gate's line |
|---|---|---|---|---|---|---|
| inner | all forms | 30 | 0.76 ± 0.05 | 0.23 ± 0.06 | 0.21 ± 0.06 | -0.03 ± 0.04 |
| inner | AND/OR forms | 5 | 0.52 ± 0.05 | 0.30 ± 0.06 | 0.29 ± 0.10 | -0.10 ± 0.05 |
| inner | forms with XOR | 25 | 0.80 ± 0.05 | 0.21 ± 0.07 | 0.20 ± 0.07 | -0.02 ± 0.05 |
| outer | all forms | 30 | 0.73 ± 0.05 | 0.24 ± 0.04 | 0.05 ± 0.02 | 0.16 ± 0.04 |
| outer | AND/OR forms | 11 | 0.55 ± 0.08 | 0.32 ± 0.06 | -0.00 ± 0.05 | 0.32 ± 0.03 |
| outer | forms with XOR | 19 | 0.84 ± 0.04 | 0.19 ± 0.05 | 0.08 ± 0.02 | 0.07 ± 0.05 |

lm_paths_coder3b_andor_fine.json: 80 pairs; accuracy on the 160 sampled prompts 0.88

| flipped input feeds | circuits | pairs | avoiding gate lines | through gate lines | through middle gate's line | through last gate's line |
|---|---|---|---|---|---|---|
| inner | all forms | 40 | 0.60 ± 0.04 | 0.42 ± 0.04 | 0.33 ± 0.03 | 0.08 ± 0.03 |
| inner | AND/OR forms | 40 | 0.60 ± 0.04 | 0.42 ± 0.04 | 0.33 ± 0.03 | 0.08 ± 0.03 |
| outer | all forms | 40 | 0.61 ± 0.04 | 0.47 ± 0.04 | 0.13 ± 0.02 | 0.33 ± 0.04 |
| outer | AND/OR forms | 40 | 0.61 ± 0.04 | 0.47 ± 0.04 | 0.13 ± 0.02 | 0.33 ± 0.04 |

Part of the reading gate's line taken from the flipped run (the middle gate's line for an inner input, the last gate's for an outer one): share of the answer shift

| taken from the flipped run | inner input (40 pairs) | outer input (40 pairs) |
|---|---|---|
| the whole line, all layers | 0.33 ± 0.03 | 0.33 ± 0.04 |
| its name and colon, all layers | 0.02 ± 0.01 | -0.01 ± 0.01 |
| its gate word, all layers | 0.03 ± 0.02 | 0.00 ± 0.01 |
| its first operand token, all layers | 0.13 ± 0.02 | 0.18 ± 0.03 |
| its second operand token, all layers | 0.17 ± 0.02 | 0.15 ± 0.03 |
| its newline, all layers | 0.08 ± 0.01 | 0.02 ± 0.01 |
| the whole line, layers below 12 | 0.01 ± 0.01 | 0.00 ± 0.01 |
| the whole line, layers below 18 | 0.06 ± 0.01 | 0.02 ± 0.01 |
| the whole line, layers below 21 | 0.10 ± 0.02 | 0.07 ± 0.02 |
| the whole line, layers below 24 | 0.33 ± 0.03 | 0.32 ± 0.03 |
| the whole line, layers below 27 | 0.33 ± 0.03 | 0.33 ± 0.04 |
| the whole line, layers below 30 | 0.32 ± 0.04 | 0.32 ± 0.04 |
| the whole line, layers 12 and above | 0.31 ± 0.03 | 0.32 ± 0.04 |
| the whole line, layers 18 and above | 0.31 ± 0.03 | 0.33 ± 0.04 |
| the whole line, layers 21 and above | 0.32 ± 0.03 | 0.33 ± 0.04 |
| the whole line, layers 24 and above | 0.09 ± 0.02 | 0.10 ± 0.02 |
| the whole line, layers 27 and above | 0.02 ± 0.01 | -0.01 ± 0.01 |
| the whole line, layers 30 and above | 0.00 ± 0.01 | -0.00 ± 0.01 |

One token of the reading gate's line taken from the flipped run at all layers, by which operand token names the flipped input

| flipped input | pairs | the operand token that names it | the other operand token | newline | gate word | name and colon | the whole line |
|---|---|---|---|---|---|---|---|
| inner input, named by the first operand token | 18 | 0.18 ± 0.03 | 0.13 ± 0.03 | 0.08 ± 0.02 | 0.07 ± 0.03 | 0.01 ± 0.02 | 0.40 ± 0.04 |
| inner input, named by the second operand token | 22 | 0.20 ± 0.03 | 0.09 ± 0.03 | 0.08 ± 0.02 | 0.00 ± 0.03 | 0.02 ± 0.02 | 0.27 ± 0.04 |
| outer input, named by the first operand token | 23 | 0.29 ± 0.04 | 0.05 ± 0.01 | 0.04 ± 0.01 | 0.01 ± 0.02 | -0.00 ± 0.01 | 0.34 ± 0.06 |
| outer input, named by the second operand token | 17 | 0.28 ± 0.04 | 0.02 ± 0.02 | -0.01 ± 0.02 | -0.00 ± 0.02 | -0.01 ± 0.01 | 0.31 ± 0.05 |

The middle gate's line alone, for an input of the last gate (which that line does not name): 0.13 ± 0.02, positive in 31 of 40 pairs

lm_paths_phi4mini_mixed.json: 60 pairs; accuracy on the 240 sampled prompts 0.76

| flipped input feeds | circuits | pairs | avoiding gate lines | through gate lines | through middle gate's line | through last gate's line |
|---|---|---|---|---|---|---|
| inner | all forms | 30 | 0.96 ± 0.04 | 0.07 ± 0.05 | 0.04 ± 0.05 | -0.00 ± 0.03 |
| inner | forms with XOR | 29 | 0.97 ± 0.04 | 0.07 ± 0.05 | 0.04 ± 0.05 | -0.00 ± 0.03 |
| outer | all forms | 30 | 0.88 ± 0.04 | 0.19 ± 0.05 | 0.03 ± 0.03 | 0.12 ± 0.05 |
| outer | AND/OR forms | 7 | 0.78 ± 0.09 | 0.20 ± 0.07 | 0.13 ± 0.04 | 0.07 ± 0.09 |
| outer | forms with XOR | 23 | 0.90 ± 0.04 | 0.19 ± 0.06 | -0.00 ± 0.03 | 0.14 ± 0.06 |

Back-patching the middle gate's line (lm_paths_coder3b_mixed.json; accuracy unpatched 0.771, circuits with XOR 0.728)

| copied from -> written to (layers) | accuracy | accuracy, circuits with XOR |
|---|---|---|
| 22->6 | 0.783 | 0.728 |
| 22->10 | 0.771 | 0.746 |
| 22->14 | 0.787 | 0.728 |
| 22->18 | 0.767 | 0.734 |
| 26->6 | 0.796 | 0.734 |
| 26->10 | 0.783 | 0.751 |
| 26->14 | 0.796 | 0.763 |
| 26->18 | 0.779 | 0.716 |
| 30->6 | 0.729 | 0.663 |
| 30->10 | 0.717 | 0.651 |
| 30->14 | 0.721 | 0.657 |
| 30->18 | 0.725 | 0.663 |
| 34->6 | 0.725 | 0.692 |
| 34->10 | 0.725 | 0.692 |
| 34->14 | 0.738 | 0.698 |
| 34->18 | 0.721 | 0.680 |

### Pretrained LM: linear readoffs (lm_probe_coder3b_tree.json; 4 inputs, 3 gates, depth 2, gates AND,OR,XOR; test prompts do not occur in the training set)

The test prompts are new as whole prompts only: for the tokens of the first gate lines the text up to the token often occurs in a training prompt as well, and the probe is then tested on a state it was fitted to (referee F, finding 2). The next section refits the first-level probes on splits without such repeats; the rows for the second level are not affected (no test case there shares its text prefix with a training case).

Each row is given twice where both exist: 'all kinds' is the probe fitted to every variable in that role (gates of all types and depths, and for operand tokens the inputs as well), tested on the kind named; 'this kind' is a probe fitted to and tested on that kind alone. 'constant guess' is the share of the larger class among the test cases

| what is read, and where | probe fitted to | test cases | constant guess | L0 | L2 | L4 | L6 | L8 | L10 | L12 | L14 | L16 | L18 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L34 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| depth-1 AND gate, own value, at its second operand token | all kinds | 167 | 0.69 | 0.69 | 0.71 | 0.72 | 0.77 | 0.76 | 0.79 | 0.79 | 0.75 | 0.77 | 0.78 | 0.84 | 0.88 | 0.90 | 0.92 | 0.93 | 0.93 | 0.93 | 0.92 |
| depth-1 AND gate, own value, at its second operand token | this kind (242 training cases) | 167 | 0.69 | 0.70 | 0.77 | 0.73 | 0.87 | 0.86 | 0.85 | 0.85 | 0.87 | 0.82 | 0.85 | 0.87 | 0.91 | 0.93 | 0.93 | 0.95 | 0.94 | 0.95 | 0.93 |
| depth-1 OR gate, same | all kinds | 157 | 0.79 | 0.83 | 0.84 | 0.85 | 0.87 | 0.88 | 0.90 | 0.90 | 0.90 | 0.89 | 0.90 | 0.94 | 0.94 | 0.96 | 0.96 | 0.93 | 0.94 | 0.96 | 0.96 |
| depth-1 OR gate, same | this kind (234 training cases) | 157 | 0.79 | 0.80 | 0.79 | 0.82 | 0.84 | 0.85 | 0.86 | 0.84 | 0.87 | 0.89 | 0.87 | 0.89 | 0.90 | 0.93 | 0.94 | 0.93 | 0.92 | 0.93 | 0.92 |
| depth-1 XOR gate, same | all kinds | 150 | 0.53 | 0.52 | 0.52 | 0.58 | 0.61 | 0.58 | 0.62 | 0.62 | 0.61 | 0.63 | 0.61 | 0.66 | 0.73 | 0.77 | 0.80 | 0.74 | 0.71 | 0.79 | 0.75 |
| depth-1 XOR gate, same | this kind (244 training cases) | 150 | 0.53 | 0.46 | 0.49 | 0.47 | 0.61 | 0.60 | 0.64 | 0.70 | 0.65 | 0.68 | 0.68 | 0.67 | 0.69 | 0.71 | 0.73 | 0.75 | 0.72 | 0.73 | 0.72 |
| depth-1 XOR gate, own value, at its gate-name token (operands not yet read) | all kinds | 150 | 0.53 | 0.49 | 0.53 | 0.57 | 0.59 | 0.59 | 0.58 | 0.57 | 0.53 | 0.61 | 0.57 | 0.53 | 0.49 | 0.55 | 0.59 | 0.58 | 0.62 | 0.60 | 0.57 |
| depth-1 XOR gate, own value, at its gate-name token (operands not yet read) | this kind (244 training cases) | 150 | 0.53 | 0.56 | 0.56 | 0.55 | 0.55 | 0.50 | 0.54 | 0.55 | 0.53 | 0.55 | 0.55 | 0.55 | 0.55 | 0.54 | 0.57 | 0.58 | 0.59 | 0.59 | 0.56 |
| depth-1 XOR gate, own value, at its newline | all kinds | 150 | 0.53 | 0.52 | 0.58 | 0.59 | 0.59 | 0.59 | 0.60 | 0.59 | 0.61 | 0.68 | 0.59 | 0.61 | 0.70 | 0.68 | 0.73 | 0.73 | 0.69 | 0.66 | 0.63 |
| depth-1 XOR gate, own value, at its newline | this kind (244 training cases) | 150 | 0.53 | 0.52 | 0.58 | 0.55 | 0.64 | 0.59 | 0.63 | 0.61 | 0.62 | 0.61 | 0.58 | 0.67 | 0.75 | 0.71 | 0.73 | 0.71 | 0.69 | 0.65 | 0.68 |
| depth-2 AND gate, own value, at its second operand token | all kinds | 33 | 0.58 | 0.42 | 0.42 | 0.48 | 0.48 | 0.52 | 0.55 | 0.45 | 0.55 | 0.67 | 0.61 | 0.64 | 0.67 | 0.58 | 0.61 | 0.73 | 0.61 | 0.67 | 0.70 |
| depth-2 AND gate, own value, at its second operand token | this kind (80 training cases) | 33 | 0.58 | 0.67 | 0.64 | 0.61 | 0.61 | 0.55 | 0.58 | 0.58 | 0.61 | 0.61 | 0.64 | 0.70 | 0.76 | 0.67 | 0.70 | 0.76 | 0.67 | 0.70 | 0.70 |
| depth-2 OR gate, same | all kinds | 58 | 0.64 | 0.76 | 0.74 | 0.76 | 0.67 | 0.64 | 0.72 | 0.67 | 0.74 | 0.67 | 0.74 | 0.74 | 0.74 | 0.76 | 0.76 | 0.74 | 0.71 | 0.78 | 0.74 |
| depth-2 OR gate, same | this kind (100 training cases) | 58 | 0.64 | 0.72 | 0.71 | 0.67 | 0.66 | 0.59 | 0.64 | 0.60 | 0.66 | 0.67 | 0.69 | 0.72 | 0.76 | 0.76 | 0.72 | 0.76 | 0.74 | 0.72 | 0.76 |
| depth-2 XOR gate, same | all kinds | 146 | 0.55 | 0.47 | 0.34 | 0.41 | 0.40 | 0.45 | 0.47 | 0.49 | 0.48 | 0.49 | 0.49 | 0.60 | 0.58 | 0.57 | 0.56 | 0.60 | 0.57 | 0.59 | 0.60 |
| depth-2 XOR gate, same | this kind (180 training cases) | 146 | 0.55 | 0.51 | 0.58 | 0.53 | 0.53 | 0.54 | 0.56 | 0.57 | 0.55 | 0.49 | 0.53 | 0.58 | 0.56 | 0.61 | 0.61 | 0.60 | 0.56 | 0.58 | 0.57 |
| depth-2 XOR gate (the answer), at the last prompt token | all kinds | 146 | 0.55 | 0.53 | 0.59 | 0.53 | 0.60 | 0.58 | 0.55 | 0.54 | 0.57 | 0.58 | 0.60 | 0.58 | 0.58 | 0.62 | 0.67 | 0.68 | 0.68 | 0.66 | 0.66 |
| depth-2 XOR gate (the answer), at the last prompt token | this kind (180 training cases) | 146 | 0.55 | 0.54 | 0.59 | 0.51 | 0.55 | 0.57 | 0.59 | 0.58 | 0.57 | 0.58 | 0.63 | 0.64 | 0.62 | 0.63 | 0.62 | 0.64 | 0.68 | 0.68 | 0.69 |
| value of the input a first operand token names (logistic regression) | all kinds | 474 | 0.52 | 0.72 | 0.75 | 0.84 | 0.99 | 1.00 | 0.99 | 0.99 | 0.99 | 0.99 | 0.98 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 |
| value of the input a first operand token names (logistic regression) | this kind (720 training cases) | 474 | 0.52 | 0.73 | 0.76 | 0.85 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 1.00 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 |
| same (class-mean direction) | all kinds | 474 | 0.52 | 0.47 | 0.47 | 0.47 | 0.48 | 0.53 | 0.48 | 0.47 | 0.51 | 0.51 | 0.50 | 0.56 | 0.93 | 0.94 | 0.94 | 0.92 | 0.80 | 0.74 | 0.86 |
| same (class-mean direction) | this kind (720 training cases) | 474 | 0.52 | 0.48 | 0.48 | 0.46 | 0.47 | 0.50 | 0.50 | 0.50 | 0.51 | 0.49 | 0.52 | 0.60 | 0.95 | 0.96 | 0.95 | 0.93 | 0.78 | 0.71 | 0.88 |
| value of the depth-1 XOR gate a first operand token names | all kinds | 74 | 0.59 | 0.57 | 0.57 | 0.55 | 0.50 | 0.50 | 0.53 | 0.58 | 0.57 | 0.55 | 0.57 | 0.53 | 0.55 | 0.55 | 0.54 | 0.53 | 0.55 | 0.55 | 0.59 |
| value of the depth-1 XOR gate a first operand token names | this kind (121 training cases) | 74 | 0.59 | 0.41 | 0.45 | 0.45 | 0.45 | 0.51 | 0.54 | 0.54 | 0.49 | 0.47 | 0.49 | 0.46 | 0.57 | 0.57 | 0.53 | 0.46 | 0.47 | 0.49 | 0.55 |
| value of the depth-1 AND gate a first operand token names | all kinds | 84 | 0.70 | 0.63 | 0.67 | 0.73 | 0.73 | 0.74 | 0.73 | 0.73 | 0.73 | 0.75 | 0.76 | 0.79 | 0.81 | 0.88 | 0.82 | 0.87 | 0.86 | 0.87 | 0.87 |
| value of the depth-1 AND gate a first operand token names | this kind (120 training cases) | 84 | 0.70 | 0.74 | 0.79 | 0.79 | 0.77 | 0.80 | 0.79 | 0.82 | 0.83 | 0.80 | 0.80 | 0.77 | 0.86 | 0.87 | 0.87 | 0.86 | 0.86 | 0.86 | 0.85 |
| value of the first input, at the last prompt token (logistic regression) | all kinds | 237 | 0.54 | 0.89 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| same (class-mean direction) | all kinds | 237 | 0.54 | 0.60 | 0.60 | 0.84 | 0.98 | 0.92 | 0.90 | 0.81 | 0.67 | 0.67 | 0.65 | 0.73 | 0.74 | 0.80 | 0.83 | 0.75 | 0.72 | 0.71 | 0.71 |
| value of the fourth input, at the last prompt token (logistic regression) | all kinds | 237 | 0.51 | 0.83 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| value of the depth-1 OR gate a first operand token names | all kinds | 79 | 0.78 | 0.80 | 0.76 | 0.78 | 0.81 | 0.82 | 0.82 | 0.84 | 0.82 | 0.78 | 0.85 | 0.82 | 0.92 | 0.87 | 0.91 | 0.90 | 0.89 | 0.91 | 0.87 |
| value of the depth-1 OR gate a first operand token names | this kind (119 training cases) | 79 | 0.78 | 0.78 | 0.87 | 0.76 | 0.77 | 0.80 | 0.81 | 0.82 | 0.82 | 0.84 | 0.84 | 0.85 | 0.85 | 0.86 | 0.86 | 0.86 | 0.86 | 0.86 | 0.86 |
| the first gate when it is an XOR, at the last prompt token | all kinds | 65 | 0.52 | 0.52 | 0.52 | 0.48 | 0.49 | 0.46 | 0.54 | 0.49 | 0.49 | 0.54 | 0.58 | 0.60 | 0.60 | 0.60 | 0.58 | 0.62 | 0.57 | 0.54 | 0.55 |
| the first gate when it is an XOR, at the last prompt token | this kind (124 training cases) | 65 | 0.52 | 0.48 | 0.40 | 0.48 | 0.54 | 0.49 | 0.49 | 0.48 | 0.52 | 0.48 | 0.55 | 0.54 | 0.65 | 0.60 | 0.58 | 0.66 | 0.58 | 0.63 | 0.62 |
| the first gate when it is an AND, at the last prompt token | all kinds | 88 | 0.66 | 0.74 | 0.72 | 0.75 | 0.68 | 0.69 | 0.67 | 0.58 | 0.66 | 0.68 | 0.66 | 0.73 | 0.76 | 0.81 | 0.80 | 0.90 | 0.85 | 0.86 | 0.86 |
| the first gate when it is an AND, at the last prompt token | this kind (126 training cases) | 88 | 0.66 | 0.76 | 0.75 | 0.69 | 0.69 | 0.68 | 0.67 | 0.69 | 0.67 | 0.69 | 0.66 | 0.72 | 0.81 | 0.83 | 0.82 | 0.84 | 0.84 | 0.85 | 0.83 |
| a depth-1 XOR gate, at the last prompt token (two labels per prompt) | all kinds | 150 | 0.53 | 0.58 | 0.51 | 0.52 | 0.51 | 0.52 | 0.49 | 0.47 | 0.55 | 0.55 | 0.59 | 0.53 | 0.47 | 0.53 | 0.55 | 0.57 | 0.51 | 0.50 | 0.48 |
| a depth-1 XOR gate, at the last prompt token (two labels per prompt) | this kind (244 training cases) | 150 | 0.53 | 0.51 | 0.53 | 0.49 | 0.43 | 0.48 | 0.47 | 0.42 | 0.52 | 0.47 | 0.58 | 0.51 | 0.47 | 0.53 | 0.51 | 0.59 | 0.57 | 0.57 | 0.57 |

### Pretrained LM: the gate-line probes on splits that keep repeats out of the test (lm_probe_splits_coder3b_tree.json)

The table above tests each probe on prompts that do not occur in its training set. A token's state depends only on the text before it, and the text up to a token of the first gate lines often occurs in a training prompt too, so some test states are states the probe was fitted to. `lm_probe_splits.py` refits the same probes (logistic regression on standardised states, C = 0.1; class-mean direction) to the stored states of the same run, on four splits. Prompt: the split of the table above, with the test cases divided by whether their text up to the token equals that of a training case. Combination: leave out all cases with one unordered pair of input lines and one pair of values on them (24 folds); the probe has then never seen the gate's value for these lines and values. Pair: leave out one unordered pair of input lines (6 folds). Named line: for the look-up, leave out the cases whose first operand token names one input line (4 folds). The last three use all 600 circuits of the run (587 distinct prompts).

What the prompt split lets a probe repeat (lm_probe_counts_coder3b_tree.json; 360 training prompts, 237 test prompts that do not occur among them). 'Same prefix': the circuit's text up to the token equals that of a training case of the same probe. 'Same combination': the pair of input lines the gate reads and the two values on them occur among the training cases; 'same assignment': the pair of lines and all four input values do.

| probe | training cases | test cases | same prefix | same combination | same assignment |
|---|---|---|---|---|---|
| value of the input a first operand token names | 720 | 474 | 219 | – | – |
| depth-1 AND, own value, at its second operand token | 242 | 167 | 42 | 167 (training cases have 24 of the 24 combinations) | 164 |
| depth-1 AND, own value, at its gate word | 242 | 167 | 103 | – | – |
| depth-1 OR, own value, at its second operand token | 234 | 157 | 42 | 157 (training cases have 24 of the 24 combinations) | 133 |
| depth-1 OR, own value, at its gate word | 234 | 157 | 91 | – | – |
| depth-1 XOR, own value, at its second operand token | 244 | 150 | 36 | 150 (training cases have 24 of the 24 combinations) | 138 |
| depth-1 XOR, own value, at its gate word | 244 | 150 | 81 | – | – |
| depth-1 AND named by a first operand token of the last gate line | 120 | 84 | 0 | – | – |
| depth-2 AND, own value, at its second operand token | 80 | 33 | 0 | – | – |
| depth-1 OR named by a first operand token of the last gate line | 119 | 79 | 0 | – | – |
| depth-2 OR, own value, at its second operand token | 100 | 58 | 0 | – | – |
| depth-1 XOR named by a first operand token of the last gate line | 121 | 74 | 0 | – | – |
| depth-2 XOR, own value, at its second operand token | 180 | 146 | 0 | – | – |

Check: the prompt split computed from the stored states against lm_probe_coder3b_tree.json, 126 (probe, layer) entries. The class-mean readoff and the constant guess are equal in all. The logistic regression differs in 2: lookup at layer 0 (0.7342 stored, 0.7363 here, 1 test case); own_arg2_AND at layer 2 (0.7665 stored, 0.7725 here, 1 test case).

Prompt split. 'Constant guess' is the share of the more frequent value among the test cases of the row.

| what is read, and where | test cases | readoff | cases | constant guess | L0 | L2 | L4 | L6 | L8 | L10 | L12 | L14 | L16 | L18 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L34 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| value of the input a first operand token names | all test cases | logistic regression | 474 | 0.52 | 0.74 | 0.76 | 0.85 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 1.00 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 |
| value of the input a first operand token names | text prefix not in the training set | logistic regression | 255 | 0.50 | 0.69 | 0.73 | 0.78 | 0.99 | 1.00 | 1.00 | 0.99 | 0.99 | 0.99 | 0.99 | 0.99 | 1.00 | 0.99 | 0.99 | 0.99 | 0.99 | 1.00 | 1.00 |
| value of the input a first operand token names | text prefix of a training case | logistic regression | 219 | 0.54 | 0.79 | 0.79 | 0.93 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| value of the input a first operand token names | text prefix not in the training set | class-mean direction | 255 | 0.50 | 0.55 | 0.55 | 0.53 | 0.53 | 0.58 | 0.58 | 0.58 | 0.57 | 0.56 | 0.57 | 0.62 | 0.94 | 0.94 | 0.94 | 0.94 | 0.80 | 0.76 | 0.86 |
| depth-1 AND, own value, at its second operand token | all test cases | logistic regression | 167 | 0.69 | 0.70 | 0.77 | 0.73 | 0.87 | 0.86 | 0.85 | 0.85 | 0.87 | 0.82 | 0.85 | 0.87 | 0.91 | 0.93 | 0.93 | 0.95 | 0.94 | 0.95 | 0.93 |
| depth-1 AND, own value, at its second operand token | text prefix not in the training set | logistic regression | 125 | 0.73 | 0.74 | 0.77 | 0.74 | 0.84 | 0.82 | 0.81 | 0.82 | 0.85 | 0.80 | 0.82 | 0.83 | 0.88 | 0.91 | 0.91 | 0.93 | 0.92 | 0.94 | 0.91 |
| depth-1 AND, own value, at its second operand token | text prefix of a training case | logistic regression | 42 | 0.57 | 0.57 | 0.79 | 0.71 | 0.98 | 0.98 | 0.98 | 0.93 | 0.93 | 0.88 | 0.93 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| depth-1 AND, own value, at its second operand token | text prefix not in the training set | class-mean direction | 125 | 0.73 | 0.50 | 0.50 | 0.53 | 0.49 | 0.55 | 0.52 | 0.48 | 0.50 | 0.51 | 0.52 | 0.62 | 0.78 | 0.79 | 0.81 | 0.77 | 0.74 | 0.77 | 0.77 |
| depth-1 OR, same | all test cases | logistic regression | 157 | 0.79 | 0.80 | 0.79 | 0.82 | 0.84 | 0.85 | 0.86 | 0.84 | 0.87 | 0.89 | 0.87 | 0.89 | 0.90 | 0.93 | 0.94 | 0.93 | 0.92 | 0.93 | 0.92 |
| depth-1 OR, same | text prefix not in the training set | logistic regression | 115 | 0.76 | 0.77 | 0.76 | 0.79 | 0.80 | 0.80 | 0.82 | 0.79 | 0.83 | 0.85 | 0.83 | 0.85 | 0.87 | 0.90 | 0.91 | 0.90 | 0.90 | 0.90 | 0.89 |
| depth-1 OR, same | text prefix of a training case | logistic regression | 42 | 0.88 | 0.88 | 0.88 | 0.88 | 0.95 | 1.00 | 0.98 | 0.98 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| depth-1 OR, same | text prefix not in the training set | class-mean direction | 115 | 0.76 | 0.68 | 0.68 | 0.63 | 0.64 | 0.64 | 0.60 | 0.63 | 0.63 | 0.66 | 0.70 | 0.73 | 0.77 | 0.76 | 0.77 | 0.71 | 0.71 | 0.71 | 0.74 |
| depth-1 XOR, same | all test cases | logistic regression | 150 | 0.53 | 0.46 | 0.49 | 0.47 | 0.61 | 0.60 | 0.64 | 0.70 | 0.65 | 0.68 | 0.68 | 0.67 | 0.69 | 0.71 | 0.73 | 0.75 | 0.72 | 0.73 | 0.72 |
| depth-1 XOR, same | text prefix not in the training set | logistic regression | 114 | 0.55 | 0.46 | 0.48 | 0.44 | 0.55 | 0.53 | 0.57 | 0.64 | 0.58 | 0.62 | 0.60 | 0.57 | 0.59 | 0.62 | 0.64 | 0.67 | 0.63 | 0.65 | 0.63 |
| depth-1 XOR, same | text prefix of a training case | logistic regression | 36 | 0.56 | 0.44 | 0.53 | 0.58 | 0.81 | 0.83 | 0.86 | 0.89 | 0.86 | 0.86 | 0.94 | 0.97 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| depth-1 XOR, same | text prefix not in the training set | class-mean direction | 114 | 0.55 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 | 0.46 |
| depth-1 AND, own value, at its gate word (no operand named yet) | all test cases | logistic regression | 167 | 0.69 | 0.77 | 0.80 | 0.76 | 0.79 | 0.78 | 0.78 | 0.77 | 0.78 | 0.78 | 0.75 | 0.77 | 0.75 | 0.78 | 0.81 | 0.82 | 0.81 | 0.80 | 0.80 |
| depth-1 AND, own value, at its gate word (no operand named yet) | text prefix not in the training set | logistic regression | 64 | 0.75 | 0.78 | 0.81 | 0.73 | 0.80 | 0.77 | 0.78 | 0.75 | 0.77 | 0.78 | 0.72 | 0.75 | 0.70 | 0.78 | 0.84 | 0.88 | 0.84 | 0.81 | 0.81 |
| depth-1 AND, own value, at its gate word (no operand named yet) | text prefix of a training case | logistic regression | 103 | 0.65 | 0.77 | 0.79 | 0.78 | 0.79 | 0.79 | 0.79 | 0.78 | 0.79 | 0.78 | 0.77 | 0.79 | 0.79 | 0.79 | 0.79 | 0.79 | 0.79 | 0.79 | 0.79 |
| depth-1 AND, own value, at its gate word (no operand named yet) | text prefix not in the training set | class-mean direction | 64 | 0.75 | 0.75 | 0.75 | 0.75 | 0.70 | 0.75 | 0.73 | 0.73 | 0.64 | 0.75 | 0.70 | 0.81 | 0.77 | 0.77 | 0.73 | 0.77 | 0.73 | 0.72 | 0.72 |
| depth-1 OR, same | all test cases | logistic regression | 157 | 0.79 | 0.82 | 0.83 | 0.80 | 0.83 | 0.82 | 0.82 | 0.84 | 0.82 | 0.82 | 0.83 | 0.83 | 0.83 | 0.85 | 0.84 | 0.83 | 0.83 | 0.83 | 0.83 |
| depth-1 OR, same | text prefix not in the training set | logistic regression | 66 | 0.77 | 0.73 | 0.76 | 0.74 | 0.76 | 0.73 | 0.73 | 0.79 | 0.74 | 0.73 | 0.76 | 0.76 | 0.76 | 0.82 | 0.79 | 0.77 | 0.76 | 0.76 | 0.76 |
| depth-1 OR, same | text prefix of a training case | logistic regression | 91 | 0.80 | 0.88 | 0.88 | 0.85 | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 |
| depth-1 OR, same | text prefix not in the training set | class-mean direction | 66 | 0.77 | 0.23 | 0.23 | 0.23 | 0.23 | 0.27 | 0.32 | 0.52 | 0.52 | 0.47 | 0.50 | 0.42 | 0.32 | 0.29 | 0.44 | 0.39 | 0.42 | 0.53 | 0.65 |
| depth-1 XOR, same | all test cases | logistic regression | 150 | 0.53 | 0.56 | 0.56 | 0.55 | 0.55 | 0.50 | 0.54 | 0.55 | 0.53 | 0.55 | 0.55 | 0.55 | 0.55 | 0.54 | 0.57 | 0.58 | 0.59 | 0.59 | 0.56 |
| depth-1 XOR, same | text prefix not in the training set | logistic regression | 69 | 0.58 | 0.43 | 0.45 | 0.42 | 0.43 | 0.39 | 0.42 | 0.41 | 0.38 | 0.45 | 0.43 | 0.45 | 0.45 | 0.42 | 0.46 | 0.49 | 0.52 | 0.52 | 0.45 |
| depth-1 XOR, same | text prefix of a training case | logistic regression | 81 | 0.52 | 0.67 | 0.65 | 0.65 | 0.65 | 0.59 | 0.64 | 0.67 | 0.67 | 0.64 | 0.65 | 0.64 | 0.64 | 0.64 | 0.65 | 0.65 | 0.65 | 0.65 | 0.65 |
| depth-1 XOR, same | text prefix not in the training set | class-mean direction | 69 | 0.58 | 0.52 | 0.52 | 0.52 | 0.52 | 0.52 | 0.52 | 0.52 | 0.52 | 0.52 | 0.52 | 0.52 | 0.52 | 0.52 | 0.52 | 0.52 | 0.52 | 0.54 | 0.52 |

At the gate word a new text prefix occurs only on the second gate line (0 cases on the first, 69 on the second for the XOR): the first gate line's text up to its gate word is the four input lines and the word.

Left-out splits (logistic regression unless the row says otherwise). All test cases of a combination have the same value. 'Frequency guess' is what a probe would get that knew only which value is the more frequent in its own training fold; for the XOR under the combination split that is 0, because the fold's value is always the rarer one among the cases that remain.

| what is read, and where | tested on | cases counted | cases | frequency guess | L0 | L2 | L4 | L6 | L8 | L10 | L12 | L14 | L16 | L18 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L34 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| depth-1 AND, own value, at its second operand token | a combination of lines and values the probe has not seen | all cases | 410 | 0.74 | 0.66 | 0.61 | 0.60 | 0.58 | 0.57 | 0.56 | 0.56 | 0.59 | 0.58 | 0.57 | 0.57 | 0.69 | 0.78 | 0.79 | 0.79 | 0.79 | 0.79 | 0.80 |
| depth-1 AND, own value, at its second operand token | a combination of lines and values the probe has not seen | cases with the rarer value (1) | 107 | – | 0.00 | 0.00 | 0.00 | 0.00 | 0.01 | 0.00 | 0.02 | 0.01 | 0.01 | 0.06 | 0.13 | 0.35 | 0.53 | 0.55 | 0.54 | 0.53 | 0.51 | 0.52 |
| depth-1 AND, own value, at its second operand token | a combination of lines and values the probe has not seen | cases with the other value (0) | 303 | – | 0.89 | 0.83 | 0.81 | 0.78 | 0.77 | 0.76 | 0.75 | 0.80 | 0.78 | 0.75 | 0.73 | 0.81 | 0.87 | 0.87 | 0.88 | 0.88 | 0.89 | 0.89 |
| depth-1 AND, own value, at its second operand token | a combination of lines and values the probe has not seen | folds with more than half right, of 24 | – | – | 18 | 17 | 17 | 16 | 15 | 16 | 15 | 17 | 15 | 15 | 16 | 20 | 21 | 21 | 22 | 22 | 22 | 22 |
| depth-1 AND, own value, at its second operand token | a combination of lines and values the probe has not seen | all cases, class-mean direction | 410 | 0.74 | 0.46 | 0.42 | 0.48 | 0.39 | 0.33 | 0.36 | 0.37 | 0.37 | 0.32 | 0.35 | 0.43 | 0.64 | 0.63 | 0.62 | 0.56 | 0.54 | 0.56 | 0.64 |
| depth-1 OR, same | a combination of lines and values the probe has not seen | all cases | 395 | 0.76 | 0.70 | 0.65 | 0.64 | 0.62 | 0.61 | 0.60 | 0.61 | 0.64 | 0.66 | 0.64 | 0.68 | 0.72 | 0.78 | 0.78 | 0.77 | 0.77 | 0.76 | 0.73 |
| depth-1 OR, same | a combination of lines and values the probe has not seen | cases with the rarer value (0) | 95 | – | 0.00 | 0.00 | 0.00 | 0.05 | 0.06 | 0.01 | 0.07 | 0.06 | 0.14 | 0.15 | 0.22 | 0.39 | 0.51 | 0.45 | 0.51 | 0.46 | 0.44 | 0.36 |
| depth-1 OR, same | a combination of lines and values the probe has not seen | cases with the other value (1) | 300 | – | 0.92 | 0.85 | 0.84 | 0.80 | 0.78 | 0.79 | 0.77 | 0.82 | 0.82 | 0.80 | 0.82 | 0.83 | 0.87 | 0.88 | 0.86 | 0.87 | 0.87 | 0.85 |
| depth-1 OR, same | a combination of lines and values the probe has not seen | folds with more than half right, of 24 | – | – | 18 | 17 | 18 | 16 | 15 | 15 | 14 | 16 | 16 | 15 | 15 | 17 | 19 | 18 | 19 | 18 | 17 | 15 |
| depth-1 OR, same | a combination of lines and values the probe has not seen | all cases, class-mean direction | 395 | 0.76 | 0.63 | 0.63 | 0.62 | 0.60 | 0.60 | 0.57 | 0.63 | 0.58 | 0.59 | 0.55 | 0.56 | 0.57 | 0.58 | 0.59 | 0.59 | 0.58 | 0.57 | 0.57 |
| depth-1 XOR, same | a combination of lines and values the probe has not seen | all cases | 395 | 0.00 | 0.07 | 0.03 | 0.05 | 0.20 | 0.18 | 0.16 | 0.21 | 0.18 | 0.16 | 0.21 | 0.21 | 0.27 | 0.25 | 0.27 | 0.24 | 0.24 | 0.23 | 0.23 |
| depth-1 XOR, same | a combination of lines and values the probe has not seen | cases with the rarer value (1) | 195 | – | 0.03 | 0.03 | 0.06 | 0.18 | 0.19 | 0.16 | 0.20 | 0.14 | 0.12 | 0.19 | 0.18 | 0.26 | 0.25 | 0.24 | 0.22 | 0.19 | 0.21 | 0.19 |
| depth-1 XOR, same | a combination of lines and values the probe has not seen | cases with the other value (0) | 200 | – | 0.11 | 0.04 | 0.04 | 0.22 | 0.17 | 0.17 | 0.23 | 0.22 | 0.20 | 0.22 | 0.23 | 0.29 | 0.26 | 0.30 | 0.26 | 0.28 | 0.24 | 0.26 |
| depth-1 XOR, same | a combination of lines and values the probe has not seen | folds with more than half right, of 24 | – | – | 2 | 0 | 0 | 2 | 1 | 1 | 2 | 1 | 0 | 0 | 1 | 3 | 3 | 3 | 2 | 1 | 1 | 2 |
| depth-1 XOR, same | a combination of lines and values the probe has not seen | all cases, class-mean direction | 395 | 0.00 | 0.27 | 0.27 | 0.27 | 0.25 | 0.25 | 0.22 | 0.27 | 0.24 | 0.24 | 0.24 | 0.23 | 0.21 | 0.19 | 0.21 | 0.17 | 0.22 | 0.28 | 0.21 |
| depth-1 AND, own value, at its gate word (no operand named yet) | a combination of lines and values the probe has not seen | all cases | 410 | 0.74 | 0.68 | 0.69 | 0.68 | 0.69 | 0.69 | 0.67 | 0.67 | 0.67 | 0.67 | 0.66 | 0.67 | 0.67 | 0.68 | 0.71 | 0.70 | 0.69 | 0.69 | 0.69 |
| depth-1 AND, own value, at its gate word (no operand named yet) | a combination of lines and values the probe has not seen | cases with the rarer value (1) | 107 | – | 0.22 | 0.27 | 0.26 | 0.27 | 0.27 | 0.26 | 0.26 | 0.24 | 0.23 | 0.22 | 0.27 | 0.25 | 0.31 | 0.36 | 0.33 | 0.28 | 0.29 | 0.29 |
| depth-1 AND, own value, at its gate word (no operand named yet) | a combination of lines and values the probe has not seen | cases with the other value (0) | 303 | – | 0.84 | 0.83 | 0.83 | 0.84 | 0.83 | 0.82 | 0.81 | 0.82 | 0.82 | 0.82 | 0.81 | 0.82 | 0.81 | 0.83 | 0.83 | 0.83 | 0.83 | 0.83 |
| depth-1 AND, own value, at its gate word (no operand named yet) | a combination of lines and values the probe has not seen | folds with more than half right, of 24 | – | – | 17 | 18 | 18 | 18 | 18 | 18 | 17 | 17 | 18 | 18 | 18 | 17 | 17 | 18 | 18 | 18 | 17 | 17 |
| depth-1 AND, own value, at its gate word (no operand named yet) | a combination of lines and values the probe has not seen | all cases, class-mean direction | 410 | 0.74 | 0.48 | 0.50 | 0.49 | 0.42 | 0.46 | 0.43 | 0.45 | 0.40 | 0.50 | 0.43 | 0.60 | 0.64 | 0.67 | 0.69 | 0.70 | 0.69 | 0.70 | 0.70 |
| depth-1 OR, same | a combination of lines and values the probe has not seen | all cases | 395 | 0.76 | 0.72 | 0.75 | 0.74 | 0.72 | 0.72 | 0.72 | 0.75 | 0.73 | 0.72 | 0.72 | 0.72 | 0.74 | 0.76 | 0.77 | 0.76 | 0.78 | 0.78 | 0.78 |
| depth-1 OR, same | a combination of lines and values the probe has not seen | cases with the rarer value (0) | 95 | – | 0.22 | 0.31 | 0.27 | 0.27 | 0.28 | 0.29 | 0.33 | 0.31 | 0.26 | 0.29 | 0.28 | 0.29 | 0.36 | 0.37 | 0.35 | 0.37 | 0.36 | 0.36 |
| depth-1 OR, same | a combination of lines and values the probe has not seen | cases with the other value (1) | 300 | – | 0.88 | 0.89 | 0.88 | 0.87 | 0.85 | 0.85 | 0.88 | 0.87 | 0.86 | 0.85 | 0.85 | 0.88 | 0.88 | 0.90 | 0.89 | 0.91 | 0.91 | 0.91 |
| depth-1 OR, same | a combination of lines and values the probe has not seen | folds with more than half right, of 24 | – | – | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 | 18 |
| depth-1 OR, same | a combination of lines and values the probe has not seen | all cases, class-mean direction | 395 | 0.76 | 0.55 | 0.55 | 0.55 | 0.55 | 0.55 | 0.57 | 0.68 | 0.68 | 0.67 | 0.68 | 0.64 | 0.58 | 0.59 | 0.69 | 0.66 | 0.67 | 0.71 | 0.72 |
| depth-1 XOR, same | a combination of lines and values the probe has not seen | all cases | 395 | 0.00 | 0.30 | 0.26 | 0.20 | 0.25 | 0.24 | 0.26 | 0.24 | 0.25 | 0.26 | 0.28 | 0.26 | 0.26 | 0.29 | 0.30 | 0.29 | 0.29 | 0.31 | 0.30 |
| depth-1 XOR, same | a combination of lines and values the probe has not seen | cases with the rarer value (1) | 195 | – | 0.33 | 0.31 | 0.22 | 0.28 | 0.25 | 0.26 | 0.25 | 0.26 | 0.26 | 0.30 | 0.28 | 0.28 | 0.32 | 0.32 | 0.34 | 0.34 | 0.35 | 0.34 |
| depth-1 XOR, same | a combination of lines and values the probe has not seen | cases with the other value (0) | 200 | – | 0.26 | 0.20 | 0.19 | 0.21 | 0.24 | 0.26 | 0.23 | 0.23 | 0.25 | 0.27 | 0.25 | 0.25 | 0.27 | 0.28 | 0.24 | 0.24 | 0.26 | 0.27 |
| depth-1 XOR, same | a combination of lines and values the probe has not seen | folds with more than half right, of 24 | – | – | 0 | 1 | 1 | 1 | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 1 | 2 | 1 | 1 | 1 |
| depth-1 XOR, same | a combination of lines and values the probe has not seen | all cases, class-mean direction | 395 | 0.00 | 0.53 | 0.52 | 0.51 | 0.51 | 0.49 | 0.51 | 0.46 | 0.51 | 0.50 | 0.51 | 0.50 | 0.52 | 0.53 | 0.48 | 0.50 | 0.49 | 0.44 | 0.47 |
| depth-1 AND, own value, at its second operand token | a pair of input lines the probe has not seen | all cases | 410 | 0.74 | 0.65 | 0.77 | 0.71 | 0.68 | 0.73 | 0.67 | 0.62 | 0.70 | 0.69 | 0.66 | 0.70 | 0.82 | 0.88 | 0.89 | 0.88 | 0.89 | 0.88 | 0.86 |
| depth-1 AND, own value, at its second operand token | a pair of input lines the probe has not seen | cases with the rarer value (1) | 107 | – | 0.40 | 0.47 | 0.39 | 0.45 | 0.42 | 0.43 | 0.50 | 0.44 | 0.59 | 0.48 | 0.50 | 0.72 | 0.81 | 0.84 | 0.81 | 0.79 | 0.78 | 0.80 |
| depth-1 AND, own value, at its second operand token | a pair of input lines the probe has not seen | cases with the other value (0) | 303 | – | 0.74 | 0.87 | 0.83 | 0.76 | 0.84 | 0.75 | 0.66 | 0.79 | 0.72 | 0.73 | 0.77 | 0.85 | 0.90 | 0.90 | 0.91 | 0.92 | 0.92 | 0.88 |
| depth-1 AND, own value, at its second operand token | a pair of input lines the probe has not seen | folds with more than half right, of 6 | – | – | 5 | 6 | 6 | 4 | 6 | 5 | 5 | 5 | 6 | 5 | 5 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |
| depth-1 AND, own value, at its second operand token | a pair of input lines the probe has not seen | all cases, class-mean direction | 410 | 0.74 | 0.53 | 0.53 | 0.53 | 0.56 | 0.59 | 0.51 | 0.49 | 0.53 | 0.52 | 0.56 | 0.62 | 0.79 | 0.81 | 0.80 | 0.78 | 0.72 | 0.73 | 0.78 |
| depth-1 OR, same | a pair of input lines the probe has not seen | all cases | 395 | 0.76 | 0.71 | 0.79 | 0.60 | 0.77 | 0.71 | 0.73 | 0.76 | 0.77 | 0.71 | 0.76 | 0.82 | 0.85 | 0.90 | 0.90 | 0.89 | 0.89 | 0.87 | 0.86 |
| depth-1 OR, same | a pair of input lines the probe has not seen | cases with the rarer value (0) | 95 | – | 0.25 | 0.34 | 0.45 | 0.47 | 0.46 | 0.45 | 0.52 | 0.49 | 0.55 | 0.56 | 0.64 | 0.62 | 0.75 | 0.74 | 0.72 | 0.73 | 0.74 | 0.68 |
| depth-1 OR, same | a pair of input lines the probe has not seen | cases with the other value (1) | 300 | – | 0.86 | 0.93 | 0.65 | 0.87 | 0.79 | 0.82 | 0.83 | 0.86 | 0.76 | 0.83 | 0.88 | 0.93 | 0.95 | 0.96 | 0.95 | 0.94 | 0.91 | 0.91 |
| depth-1 OR, same | a pair of input lines the probe has not seen | folds with more than half right, of 6 | – | – | 6 | 6 | 4 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |
| depth-1 OR, same | a pair of input lines the probe has not seen | all cases, class-mean direction | 395 | 0.76 | 0.59 | 0.59 | 0.60 | 0.61 | 0.63 | 0.62 | 0.59 | 0.59 | 0.60 | 0.59 | 0.63 | 0.71 | 0.74 | 0.72 | 0.68 | 0.62 | 0.65 | 0.71 |
| depth-1 XOR, same | a pair of input lines the probe has not seen | all cases | 395 | 0.47 | 0.51 | 0.50 | 0.49 | 0.52 | 0.49 | 0.47 | 0.46 | 0.46 | 0.54 | 0.53 | 0.52 | 0.56 | 0.55 | 0.59 | 0.60 | 0.62 | 0.59 | 0.56 |
| depth-1 XOR, same | a pair of input lines the probe has not seen | cases with the rarer value (1) | 195 | – | 0.49 | 0.55 | 0.54 | 0.53 | 0.47 | 0.39 | 0.32 | 0.52 | 0.66 | 0.58 | 0.49 | 0.50 | 0.46 | 0.52 | 0.56 | 0.59 | 0.53 | 0.51 |
| depth-1 XOR, same | a pair of input lines the probe has not seen | cases with the other value (0) | 200 | – | 0.53 | 0.46 | 0.44 | 0.52 | 0.52 | 0.54 | 0.59 | 0.41 | 0.43 | 0.48 | 0.56 | 0.62 | 0.64 | 0.66 | 0.64 | 0.64 | 0.65 | 0.62 |
| depth-1 XOR, same | a pair of input lines the probe has not seen | folds with more than half right, of 6 | – | – | 3 | 2 | 2 | 2 | 2 | 3 | 1 | 0 | 4 | 4 | 4 | 5 | 4 | 6 | 6 | 6 | 6 | 5 |
| depth-1 XOR, same | a pair of input lines the probe has not seen | all cases, class-mean direction | 395 | 0.47 | 0.46 | 0.46 | 0.45 | 0.48 | 0.47 | 0.46 | 0.46 | 0.47 | 0.47 | 0.49 | 0.51 | 0.53 | 0.54 | 0.52 | 0.49 | 0.46 | 0.49 | 0.51 |
| depth-1 AND, own value, at its gate word (no operand named yet) | a pair of input lines the probe has not seen | all cases | 410 | 0.74 | 0.75 | 0.75 | 0.74 | 0.74 | 0.73 | 0.73 | 0.72 | 0.71 | 0.71 | 0.72 | 0.69 | 0.72 | 0.73 | 0.75 | 0.73 | 0.75 | 0.74 | 0.74 |
| depth-1 AND, own value, at its gate word (no operand named yet) | a pair of input lines the probe has not seen | cases with the rarer value (1) | 107 | – | 0.33 | 0.44 | 0.36 | 0.41 | 0.36 | 0.37 | 0.37 | 0.34 | 0.32 | 0.33 | 0.34 | 0.35 | 0.40 | 0.43 | 0.41 | 0.43 | 0.43 | 0.41 |
| depth-1 AND, own value, at its gate word (no operand named yet) | a pair of input lines the probe has not seen | cases with the other value (0) | 303 | – | 0.89 | 0.86 | 0.87 | 0.86 | 0.86 | 0.86 | 0.84 | 0.84 | 0.85 | 0.86 | 0.82 | 0.85 | 0.84 | 0.86 | 0.85 | 0.86 | 0.85 | 0.85 |
| depth-1 AND, own value, at its gate word (no operand named yet) | a pair of input lines the probe has not seen | folds with more than half right, of 6 | – | – | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |
| depth-1 AND, own value, at its gate word (no operand named yet) | a pair of input lines the probe has not seen | all cases, class-mean direction | 410 | 0.74 | 0.51 | 0.51 | 0.46 | 0.45 | 0.50 | 0.50 | 0.50 | 0.43 | 0.56 | 0.51 | 0.63 | 0.64 | 0.66 | 0.73 | 0.71 | 0.71 | 0.72 | 0.72 |
| depth-1 OR, same | a pair of input lines the probe has not seen | all cases | 395 | 0.76 | 0.82 | 0.81 | 0.81 | 0.75 | 0.75 | 0.76 | 0.79 | 0.76 | 0.74 | 0.75 | 0.75 | 0.76 | 0.79 | 0.79 | 0.81 | 0.80 | 0.81 | 0.81 |
| depth-1 OR, same | a pair of input lines the probe has not seen | cases with the rarer value (0) | 95 | – | 0.42 | 0.48 | 0.49 | 0.40 | 0.44 | 0.45 | 0.47 | 0.44 | 0.41 | 0.44 | 0.44 | 0.41 | 0.45 | 0.48 | 0.54 | 0.48 | 0.46 | 0.46 |
| depth-1 OR, same | a pair of input lines the probe has not seen | cases with the other value (1) | 300 | – | 0.94 | 0.91 | 0.90 | 0.87 | 0.85 | 0.86 | 0.89 | 0.87 | 0.85 | 0.85 | 0.85 | 0.87 | 0.90 | 0.89 | 0.90 | 0.90 | 0.92 | 0.92 |
| depth-1 OR, same | a pair of input lines the probe has not seen | folds with more than half right, of 6 | – | – | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |
| depth-1 OR, same | a pair of input lines the probe has not seen | all cases, class-mean direction | 395 | 0.76 | 0.55 | 0.55 | 0.55 | 0.55 | 0.56 | 0.58 | 0.66 | 0.67 | 0.67 | 0.69 | 0.65 | 0.58 | 0.59 | 0.68 | 0.67 | 0.69 | 0.72 | 0.72 |
| depth-1 XOR, same | a pair of input lines the probe has not seen | all cases | 395 | 0.47 | 0.44 | 0.42 | 0.42 | 0.37 | 0.33 | 0.37 | 0.36 | 0.35 | 0.37 | 0.41 | 0.38 | 0.39 | 0.44 | 0.44 | 0.45 | 0.44 | 0.46 | 0.45 |
| depth-1 XOR, same | a pair of input lines the probe has not seen | cases with the rarer value (1) | 195 | – | 0.53 | 0.51 | 0.50 | 0.46 | 0.38 | 0.45 | 0.43 | 0.42 | 0.41 | 0.47 | 0.45 | 0.48 | 0.54 | 0.52 | 0.54 | 0.53 | 0.55 | 0.53 |
| depth-1 XOR, same | a pair of input lines the probe has not seen | cases with the other value (0) | 200 | – | 0.35 | 0.34 | 0.33 | 0.29 | 0.28 | 0.29 | 0.30 | 0.29 | 0.33 | 0.35 | 0.31 | 0.30 | 0.34 | 0.36 | 0.36 | 0.35 | 0.36 | 0.37 |
| depth-1 XOR, same | a pair of input lines the probe has not seen | folds with more than half right, of 6 | – | – | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 1 | 1 | 1 | 2 | 0 |
| depth-1 XOR, same | a pair of input lines the probe has not seen | all cases, class-mean direction | 395 | 0.47 | 0.50 | 0.49 | 0.50 | 0.49 | 0.50 | 0.48 | 0.50 | 0.51 | 0.50 | 0.53 | 0.52 | 0.54 | 0.52 | 0.52 | 0.51 | 0.51 | 0.52 | 0.50 |
| value of the input a first operand token names | a named input line the probe has not seen | all cases | 1200 | 0.49 | 0.51 | 0.52 | 0.54 | 0.62 | 0.77 | 0.56 | 0.69 | 0.66 | 0.62 | 0.62 | 0.75 | 0.83 | 0.86 | 0.87 | 0.88 | 0.86 | 0.86 | 0.86 |
| value of the input a first operand token names | a named input line the probe has not seen | all cases, class-mean direction | 1200 | 0.49 | 0.49 | 0.49 | 0.49 | 0.53 | 0.58 | 0.63 | 0.64 | 0.57 | 0.58 | 0.58 | 0.67 | 0.93 | 0.94 | 0.92 | 0.90 | 0.90 | 0.82 | 0.88 |
| value of the input a first operand token names | the fold that leaves out line 1 | all cases | 298 | – | 0.49 | 0.51 | 0.49 | 0.64 | 0.55 | 0.59 | 0.61 | 0.63 | 0.54 | 0.54 | 0.65 | 0.70 | 0.76 | 0.76 | 0.76 | 0.75 | 0.77 | 0.76 |
| value of the input a first operand token names | the fold that leaves out line 2 | all cases | 282 | – | 0.54 | 0.52 | 0.60 | 0.82 | 0.72 | 0.49 | 0.55 | 0.75 | 0.55 | 0.62 | 0.53 | 0.73 | 0.78 | 0.77 | 0.76 | 0.77 | 0.78 | 0.78 |
| value of the input a first operand token names | the fold that leaves out line 3 | all cases | 300 | – | 0.50 | 0.53 | 0.56 | 0.50 | 0.81 | 0.69 | 0.56 | 0.74 | 0.62 | 0.66 | 0.82 | 0.88 | 0.90 | 0.95 | 1.00 | 0.90 | 0.88 | 0.88 |
| value of the input a first operand token names | the fold that leaves out line 4 | all cases | 320 | – | 0.51 | 0.51 | 0.49 | 0.52 | 1.00 | 0.49 | 1.00 | 0.52 | 0.75 | 0.64 | 0.96 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |

Ranges over layers 24 to 34 (the last column but two over layers 0 to 20), logistic regression.

| what is read | new text prefix | constant guess there | unseen pair of lines | the same at the gate word | unseen combination | the same at the gate word | unseen combination, cases with the rarer value | the same at the gate word | the same at the second operand token, layers 0 to 20 | unseen pair of lines, cases with the rarer value | the same at the gate word |
|---|---|---|---|---|---|---|---|---|---|---|---|
| depth-1 AND, own value, at its second operand token | 0.91 to 0.94 | 0.73 | 0.86 to 0.89 | 0.73 to 0.75 | 0.78 to 0.80 | 0.68 to 0.71 | 0.51 to 0.55 | 0.28 to 0.36 | 0.00 to 0.13 | 0.78 to 0.84 | 0.40 to 0.43 |
| depth-1 OR, same | 0.89 to 0.91 | 0.76 | 0.86 to 0.90 | 0.79 to 0.81 | 0.73 to 0.78 | 0.76 to 0.78 | 0.36 to 0.51 | 0.35 to 0.37 | 0.00 to 0.22 | 0.68 to 0.75 | 0.45 to 0.54 |
| depth-1 XOR, same | 0.62 to 0.67 | 0.55 | 0.55 to 0.62 | 0.44 to 0.46 | 0.23 to 0.27 | 0.29 to 0.31 | 0.19 to 0.25 | 0.32 to 0.35 | 0.03 to 0.20 | 0.46 to 0.59 | 0.52 to 0.55 |

More ranges. XOR at its second operand token: new text prefix, layers 22 to 34: 0.59 to 0.67; layers 6 to 20: 0.53 to 0.64; text prefix of a training case, layers 22 to 34: 1.00 to 1.00; unseen pair of lines, layers 22 to 34: 0.55 to 0.62, layers 0 to 20: 0.46 to 0.54, at the gate word over all layers: 0.33 to 0.46; unseen combination, all layers: 0.03 to 0.27, at the gate word: 0.20 to 0.31. Look-up: new text prefix, logistic regression, layers 6 to 34: 0.99 to 1.00; class-mean direction, new text prefix, layers 22 to 28: 0.94 to 0.94; unseen named line, logistic regression, layers 22 to 34: 0.83 to 0.88, layers 6 to 20: 0.56 to 0.77; class-mean direction, layers 22 to 30: 0.90 to 0.94, layers 6 to 20: 0.53 to 0.67.

By gate line, ranges over layers 24 to 34, logistic regression (cases in brackets). On a first gate line the rest of the prompt does not say which inputs the gate reads; on a second gate line it does, because the first gate's line has named two of the four inputs and the second gate reads the other two. So the probe at the gate word (the control) lacks the operands on first gate lines only. 'Guess' is the frequency guess of the left-out tests (over all their cases) and the share of the more frequent value among the new cases of the prompt split.

| what is read | tested on | guess | first gate lines: at the second operand token | first gate lines: at the gate word | second gate lines: at the second operand token | second gate lines: at the gate word | both: at the second operand token | both: at the gate word |
|---|---|---|---|---|---|---|---|---|
| depth-1 AND | unseen pair of lines | 0.74 | 0.89 to 0.93 (214) | 0.66 to 0.67 (214) | 0.83 to 0.86 (196) | 0.79 to 0.84 (196) | 0.86 to 0.89 | 0.73 to 0.75 |
| depth-1 AND | unseen combination | 0.74 | 0.81 to 0.82 (214) | 0.65 to 0.67 (214) | 0.76 to 0.78 (196) | 0.69 to 0.76 (196) | 0.78 to 0.80 | 0.68 to 0.71 |
| depth-1 AND | new text prefix | 0.73 | 0.88 to 0.94 (51) | – (0) | 0.91 to 0.93 (74) | 0.78 to 0.88 (64) | 0.91 to 0.94 | 0.78 to 0.88 |
| depth-1 OR | unseen pair of lines | 0.76 | 0.89 to 0.92 (197) | 0.81 to 0.84 (197) | 0.82 to 0.90 (198) | 0.78 to 0.81 (198) | 0.86 to 0.90 | 0.79 to 0.81 |
| depth-1 OR | unseen combination | 0.76 | 0.77 to 0.82 (197) | 0.81 to 0.84 (197) | 0.69 to 0.76 (198) | 0.70 to 0.73 (198) | 0.73 to 0.78 | 0.76 to 0.78 |
| depth-1 OR | new text prefix | 0.76 | 0.79 to 0.84 (43) | – (0) | 0.94 to 0.96 (72) | 0.76 to 0.82 (66) | 0.89 to 0.91 | 0.76 to 0.82 |
| depth-1 XOR | unseen pair of lines | 0.47 | 0.57 to 0.67 (189) | 0.34 to 0.34 (189) | 0.53 to 0.59 (206) | 0.53 to 0.56 (206) | 0.55 to 0.62 | 0.44 to 0.46 |
| depth-1 XOR | unseen combination | 0.00 | 0.27 to 0.34 (189) | 0.33 to 0.34 (189) | 0.16 to 0.21 (206) | 0.25 to 0.28 (206) | 0.23 to 0.27 | 0.29 to 0.31 |
| depth-1 XOR | new text prefix | 0.55 | 0.58 to 0.66 (38) | – (0) | 0.62 to 0.67 (76) | 0.42 to 0.52 (69) | 0.62 to 0.67 | 0.42 to 0.52 |

The XOR's control on an unseen pair of lines, layers 22 to 34: 0.39 to 0.46 (frequency guess 0.47).

### Pretrained LM: the probe run made twice (lm_probe_coder3b_tree.json, lm_probe_coder3b_tree_run2.json)

The second run is the same line of `run_all.sh` with `--save_acts`; `lm_probe_splits.py` reads its states. Every entry is a probe at one layer: the probe fitted to all kinds, its accuracy by kind, and the probe fitted to one kind. The class-mean readoff, the numbers of cases and the constant guesses are equal in every entry (asserted). The logistic regression is an iterative fit, and its accuracy is not the same in every entry:

| logistic regression | entries | differ between the runs | by one test case | by 2 to 4 | by more | largest difference, in test cases |
|---|---|---|---|---|---|---|
| fitted to all kinds | 306 | 52 | 35 | 11 | 6 | 19 |
| fitted to all kinds, by kind | 1044 | 101 | 84 | 11 | 6 | 17 |
| fitted to one kind | 936 | 23 | 17 | 0 | 6 | 16 |
| all | 2286 | 176 | 136 | 22 | 18 | 19 |


The differences of more than 4 test cases are all in one probe: a variable's value read at the token of its own name at the start of its line, where the line has not yet given a value or a gate (the probe fitted to all kinds, 1659 test cases, and the inputs among them, 948). Its accuracies in these entries lie between 0.50 and 0.58: it reads nothing, and its fit is arbitrary.

The 126 entries of the seven probes that `lm_probe_splits.py` fits (the look-up and the three gates at their second operand token and at their gate word), three computations: the first run against the second differs in 5; the split script, which fits the second run's stored states in another process, differs from the second run in 5 and from the first in 2; each difference is one test case. So the same states do not always give the same fit, and in these entries the logistic-regression accuracies repeat to one test case. That is how far two computations of the same fit agree; it is not the distance of the fit from a converged one.

How the fit ends (`lm_probe_splits.py --iters_only`: the 126 fits of the prompt split made again in one process, lm_probe_iters_coder3b_tree.json). The largest iteration count is 200 against a limit of 300; 0 fits reach the limit and 0 raise scikit-learn's convergence warning; 126 of the 126 give the stored split file's count of right test cases. So none of these fits stops at its iteration limit; they stop on the solver's tolerance. (An earlier version of this table said that the fit stops at its iteration limit at some layers, which I had not checked; referee G, finding 3. The version after that concluded from these fits that no fit stops at the limit, which they cannot show for the other probes; referee H, findings 4 and 10.)

What the logs of the runs say (`src/probe_log_warnings.py`, lm_probe_warnings_coder3b_tree.json). A fit prints one notice when it starts, and scikit-learn's convergence warning when it stops at its iteration limit, so the place of a warning among the notices names the fit; the script checks that each log has as many notices as its result file has fits. The first run has 1242 fits and 16 convergence warnings, the second 1242 and 17, each after 300 iterations. All of them are in one fit: the probe at the name token fitted to all kinds, in 16 of its 18 layers (4 to 34) in the first run and in 17 of its 18 layers (2 to 34) in the second. That is the fit with all the differences of more than 4 test cases in the table above (its accuracy over all kinds, and over the inputs among them). The log of the split run (lm_probe_splits.log.gz) has 3438 fits and 0 convergence warnings. So one probe of the probe run does stop at its iteration limit, the one that reads nothing, and no other fit of the three runs does. The probes fitted to one kind at the name token, and all probes at the value, newline, operand and answer tokens, raise no warning; for those whose states are not saved that is all that is known of how their fits end.

### Pretrained LM: the answer tokens (lm_ans_coder3b_andor.json; 160 distinct prompts, accuracy 0.88)

Cross-validated readoff accuracy at the last prompt token (logistic regression)

| variable | prompts | n | majority class | L0 | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L34 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| input a (feeds the middle gate) | all prompts | 160 | 0.50 | 0.69 | 0.66 | 0.64 | 0.64 | 0.66 | 0.76 | 0.69 | 0.79 | 0.78 | 0.69 | 0.69 | 0.67 | 0.66 |
| input a (feeds the middle gate) | prompts where it does not change the answer | 120 | 0.50 | 0.57 | 0.57 | 0.58 | 0.62 | 0.58 | 0.67 | 0.66 | 0.74 | 0.73 | 0.69 | 0.69 | 0.66 | 0.67 |
| input c (feeds the last gate) | all prompts | 160 | 0.51 | 0.68 | 0.68 | 0.71 | 0.70 | 0.64 | 0.82 | 0.88 | 0.91 | 0.93 | 0.91 | 0.91 | 0.89 | 0.91 |
| input c (feeds the last gate) | prompts where it does not change the answer | 43 | 0.56 | 0.88 | 1.00 | 1.00 | 1.00 | 1.00 | 0.95 | 0.98 | 0.98 | 0.95 | 1.00 | 1.00 | 1.00 | 1.00 |
| middle gate | all prompts | 160 | 0.51 | 0.84 | 0.78 | 0.81 | 0.79 | 0.76 | 0.85 | 0.88 | 0.91 | 0.93 | 0.91 | 0.90 | 0.90 | 0.89 |
| middle gate | prompts where it does not change the answer | 79 | 0.56 | 0.94 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| last gate (the answer) | all prompts | 160 | 0.53 | 0.78 | 0.79 | 0.81 | 0.80 | 0.76 | 0.85 | 0.88 | 0.89 | 0.88 | 0.93 | 0.91 | 0.91 | 0.91 |

A logit difference of exactly 0 counts one half in the accuracy and in the shares below; 6 of the 160 prompts have one, and no test prompt does

One layer, all answer tokens: add the class-mean difference in the direction that flips the variable. Share of answers that flip where the circuit says they should / where it says they should not

| direction | size | layer 22 | layer 24 | layer 26 | layer 28 |
|---|---|---|---|---|---|
| middle gate's direction | ×1 | 0.10 (n=40) / 0.00 (n=40) | 0.38 (n=40) / 0.00 (n=40) | 0.85 (n=40) / 0.00 (n=40) | 0.86 (n=40) / 0.00 (n=40) |
| middle gate's direction | ×2 | 0.39 (n=40) / 0.00 (n=40) | 0.97 (n=40) / 0.00 (n=40) | 1.00 (n=40) / 0.28 (n=40) | 1.00 (n=40) / 0.28 (n=40) |
| direction of input c | ×1 | 0.07 (n=59) / 0.00 (n=21) | 0.35 (n=59) / 0.00 (n=21) | 0.65 (n=59) / 0.00 (n=21) | 0.75 (n=59) / 0.00 (n=21) |
| direction of input c | ×2 | 0.33 (n=59) / 0.00 (n=21) | 0.83 (n=59) / 0.00 (n=21) | 1.00 (n=59) / 0.50 (n=21) | 1.00 (n=59) / 0.52 (n=21) |
| direction of the answer | ×1 | 0.09 (n=80) / – | 0.42 (n=80) / – | 0.81 (n=80) / – | 0.86 (n=80) / – |
| direction of the answer | ×2 | 0.28 (n=80) / – | 0.86 (n=80) / – | 1.00 (n=80) / – | 1.00 (n=80) / – |
| random direction, same length | ×1 | 0.00 (n=40) / 0.05 (n=40) | 0.03 (n=40) / 0.04 (n=40) | 0.00 (n=40) / 0.10 (n=40) | 0.00 (n=40) / 0.00 (n=40) |
| random direction, same length | ×2 | 0.10 (n=40) / 0.04 (n=40) | 0.03 (n=40) / 0.07 (n=40) | 0.06 (n=40) / 0.04 (n=40) | 0.05 (n=40) / 0.03 (n=40) |

Held edit: at every layer from the starting layer to the last and every answer token, the coordinate along that layer's direction is moved by the gap between the class means. Same two numbers. Control: the same edit with a step of zero changes no logit difference by more than 0.000

| direction | from layer 0 | from layer 20 | from layer 24 |
|---|---|---|---|
| middle gate's direction | 0.82 (n=40) / 0.00 (n=40) | 0.82 (n=40) / 0.00 (n=40) | 0.89 (n=40) / 0.00 (n=40) |
| direction of input c | 0.77 (n=59) / 0.00 (n=21) | 0.78 (n=59) / 0.00 (n=21) | 0.80 (n=59) / 0.00 (n=21) |
| direction of input a | 0.53 (n=18) / 0.07 (n=62) | 0.58 (n=18) / 0.08 (n=62) | 0.64 (n=18) / 0.08 (n=62) |
| direction of the answer | 0.84 (n=80) / – | 0.85 (n=80) / – | 0.86 (n=80) / – |
| random direction, same length | 0.06 (n=40) / 0.09 (n=40) | 0.04 (n=40) / 0.09 (n=40) | 0.05 (n=40) / 0.07 (n=40) |

Attention from the last prompt token, mean over heads, by layer

| attends to | L0 | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| value token of input c | 0.00 | 0.00 | 0.01 | 0.01 | 0.03 | 0.02 | 0.02 | 0.01 | 0.02 | 0.00 |
| value tokens of inputs a and b | 0.00 | 0.00 | 0.02 | 0.01 | 0.07 | 0.03 | 0.05 | 0.01 | 0.02 | 0.01 |
| other tokens of the input lines | 0.07 | 0.05 | 0.04 | 0.03 | 0.08 | 0.04 | 0.04 | 0.01 | 0.03 | 0.03 |
| middle gate's line | 0.05 | 0.03 | 0.03 | 0.06 | 0.12 | 0.07 | 0.13 | 0.06 | 0.01 | 0.02 |
| last gate's line | 0.12 | 0.10 | 0.04 | 0.04 | 0.08 | 0.05 | 0.17 | 0.11 | 0.01 | 0.03 |
| answer line | 0.36 | 0.26 | 0.06 | 0.10 | 0.17 | 0.09 | 0.27 | 0.30 | 0.08 | 0.65 |
| instruction and examples | 0.39 | 0.56 | 0.80 | 0.75 | 0.44 | 0.70 | 0.33 | 0.50 | 0.83 | 0.27 |

### Pretrained LM: the push along the middle gate's direction, by cell of the last gate (lm_ans_coder3b_andor.json)

| last gate | middle gate's value | c | test prompts | mean logit difference, unedited | pushing the middle gate to its other value: the answer | one layer (26): shift in the pushed direction | answers that flip | held from layer 0: shift in the pushed direction | answers that flip |
|---|---|---|---|---|---|---|---|---|---|
| AND | 0 | 0 | 4 | -2.47 | stays | +1.31 | 0.00 | +1.47 | 0.00 |
| AND | 0 | 1 | 5 | -0.42 | changes | +1.30 | 1.00 | +1.38 | 1.00 |
| AND | 1 | 0 | 13 | -0.56 | stays | +1.15 | 0.00 | +1.62 | 0.00 |
| AND | 1 | 1 | 14 | +0.96 | changes | +1.68 | 1.00 | +1.40 | 0.82 |
| OR | 0 | 0 | 16 | -1.09 | changes | +1.38 | 0.69 | +1.48 | 0.72 |
| OR | 0 | 1 | 16 | +1.14 | stays | +1.04 | 0.00 | +1.63 | 0.00 |
| OR | 1 | 0 | 5 | +1.30 | changes | +1.82 | 0.80 | +1.75 | 1.00 |
| OR | 1 | 1 | 7 | +2.79 | stays | +1.61 | 0.00 | +1.66 | 0.00 |

Cosine between class-mean directions at the last prompt token, every fourth layer. The variables are roles (each is an average over the input lines that play it), so a cosine near 1 says the role does not matter and leaves open whether named variables share a direction. Layer 35 is left out: this file stores it after the model's final norm

| directions | L0 | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 |
|---|---|---|---|---|---|---|---|---|---|
| middle gate and input c | +0.96 | +0.99 | +0.98 | +0.99 | +0.99 | +0.99 | +0.99 | +0.98 | +0.98 |
| middle gate and the answer | +0.96 | +0.98 | +0.97 | +0.99 | +0.99 | +0.98 | +0.96 | +0.93 | +0.92 |
| input c and the answer | +0.92 | +0.97 | +0.92 | +0.96 | +0.97 | +0.95 | +0.92 | +0.89 | +0.88 |
| middle gate and input a | +0.97 | +0.98 | +0.99 | +1.00 | +1.00 | +1.00 | +0.99 | +0.99 | +0.98 |
| input a and input c | +0.93 | +0.97 | +0.97 | +0.99 | +0.99 | +0.98 | +0.97 | +0.95 | +0.95 |

Mean logit difference of the unedited model by cell, all prompts

| last gate | mid=0, c=0 | mid=0, c=1 | mid=1, c=0 | mid=1, c=1 | mean of the four cells | interaction: (1,1) - (1,0) - (0,1) + (0,0) |
|---|---|---|---|---|---|---|
| AND | -2.54 (n=9) | -0.24 (n=12) | -0.36 (n=32) | +0.89 (n=28) | -0.56 | -1.05 |
| OR | -0.95 (n=31) | +1.00 (n=26) | +1.30 (n=10) | +2.72 (n=12) | +1.02 | -0.52 |

Second model (Phi-4-mini-instruct, 32 layers), same depth-2 AND/OR circuits (160 distinct prompts, accuracy 0.76; by form: AND inside OR 0.77, OR inside AND 0.75)

Cosine between class-mean directions at the last prompt token, every fourth layer. The variables are roles (each is an average over the input lines that play it), so a cosine near 1 says the role does not matter and leaves open whether named variables share a direction. Layer 31 is left out: this file stores it after the model's final norm

| directions | L0 | L4 | L8 | L12 | L16 | L20 | L24 | L28 |
|---|---|---|---|---|---|---|---|---|
| middle gate and input c | +0.87 | +0.97 | +0.99 | +0.96 | +0.90 | +0.92 | +0.93 | +0.93 |
| middle gate and the answer | +0.67 | +0.96 | +0.99 | +0.96 | +0.88 | +0.80 | +0.72 | +0.63 |
| input c and the answer | +0.52 | +0.93 | +0.97 | +0.95 | +0.86 | +0.83 | +0.78 | +0.69 |
| middle gate and input a | +0.83 | +0.96 | +1.00 | +0.99 | +0.95 | +0.91 | +0.88 | +0.84 |
| input a and input c | +0.68 | +0.92 | +0.99 | +0.93 | +0.83 | +0.86 | +0.85 | +0.82 |

Mean logit difference of the unedited model by cell, all prompts

| last gate | mid=0, c=0 | mid=0, c=1 | mid=1, c=0 | mid=1, c=1 | mean of the four cells | interaction: (1,1) - (1,0) - (0,1) + (0,0) |
|---|---|---|---|---|---|---|
| AND | -2.53 (n=9) | -1.00 (n=12) | -1.55 (n=32) | -0.13 (n=28) | -1.30 | -0.11 |
| OR | -0.29 (n=31) | +1.87 (n=26) | +1.55 (n=10) | +2.02 (n=12) | +1.29 | -1.68 |

### Pretrained LM: two-level circuits out = G2(mid, c), mid = G1(a, b), every prompt, unedited (lm_depth2_coder3b.json; 192 prompts; solved examples drawn with seed 7)

accuracy (a tie counts one half): 0.87; by form: AND>OR 0.90, OR>AND 0.84; prompts with a logit difference of exactly 0: 7; mean |logit difference| 1.11

Mean logit difference by cell (value of the middle gate, value of c), with the share of prompts answered correctly

| form (middle gate > last gate) | last gate | mid=0, c=0 | mid=0, c=1 | mid=1, c=0 | mid=1, c=1 | interaction: (1,1) - (1,0) - (0,1) + (0,0) |
|---|---|---|---|---|---|---|
| AND>OR | OR | -0.87 (n=36, answer 0, right 0.86) | +1.01 (n=36, answer 1, right 0.88) | +1.30 (n=12, answer 1, right 1.00) | +2.74 (n=12, answer 1, right 1.00) | -0.45 |
| OR>AND | AND | -2.48 (n=12, answer 0, right 1.00) | -0.22 (n=12, answer 0, right 0.62) | -0.36 (n=36, answer 0, right 0.71) | +1.00 (n=36, answer 1, right 1.00) | -0.90 |

Mean logit difference by the three inputs in their roles (a, b: operands of the middle gate; c: the other operand of the last gate); the circuit's answer in brackets

| form | a=0, b=0, c=0 | a=0, b=0, c=1 | a=0, b=1, c=0 | a=0, b=1, c=1 | a=1, b=0, c=0 | a=1, b=0, c=1 | a=1, b=1, c=0 | a=1, b=1, c=1 |
|---|---|---|---|---|---|---|---|---|
| AND>OR | -1.69 (0; right 1.00) | +0.11 (1; right 0.62) | -0.44 (0; right 0.79) | +1.51 (1; right 1.00) | -0.49 (0; right 0.79) | +1.42 (1; right 1.00) | +1.30 (1; right 1.00) | +2.74 (1; right 1.00) |
| OR>AND | -2.48 (0; right 1.00) | -0.22 (0; right 0.62) | -0.66 (0; right 1.00) | +0.74 (1; right 1.00) | -0.65 (0; right 0.88) | +0.73 (1; right 1.00) | +0.23 (0; right 0.25) | +1.53 (1; right 1.00) |

The logit difference as an exact sum of one term per non-empty subset of the three inputs (the coefficient is multiplied by -1 for every input of the subset that is 1, so a negative coefficient of a single input means that the input being 1 raises the logit difference). Mean and standard deviation of each coefficient over the 12 groups of a form (a group: the lines of a and b in their order, and the slot of the middle gate in the last gate line), the same coefficient for the circuit's own answer, and the shares of the variance

| form |  | a | b | c | ab | ac | bc | abc |
|---|---|---|---|---|---|---|---|---|
| AND>OR | model: coefficient | -0.68 ± 0.13 | -0.72 ± 0.18 | -0.89 ± 0.21 | +0.06 ± 0.15 | -0.05 ± 0.15 | -0.04 ± 0.15 | +0.08 ± 0.08 |
| AND>OR | circuit's answer: coefficient | -0.125 | -0.125 | -0.375 | +0.125 | -0.125 | -0.125 | +0.125 |
| AND>OR | model: share of variance | 0.25 | 0.28 | 0.43 | 0.01 | 0.01 | 0.01 | 0.01 |
| AND>OR | circuit's answer: share of variance | 0.067 | 0.067 | 0.600 | 0.067 | 0.067 | 0.067 | 0.067 |
| OR>AND | model: coefficient | -0.56 ± 0.12 | -0.56 ± 0.11 | -0.79 ± 0.20 | -0.14 ± 0.09 | -0.12 ± 0.07 | -0.12 ± 0.10 | -0.10 ± 0.09 |
| OR>AND | circuit's answer: coefficient | -0.125 | -0.125 | -0.375 | -0.125 | +0.125 | +0.125 | +0.125 |
| OR>AND | model: share of variance | 0.23 | 0.23 | 0.47 | 0.02 | 0.01 | 0.02 | 0.01 |
| OR>AND | circuit's answer: share of variance | 0.067 | 0.067 | 0.600 | 0.067 | 0.067 | 0.067 | 0.067 |

| form | model: share of variance in the three single inputs | circuit's answer: the same | cosine between the model's seven coefficients and the circuit's (mean over groups) | share of a group's variance that a multiple of the circuit's answer explains (mean over groups) |
|---|---|---|---|---|
| AND>OR | 0.96 | 0.73 | +0.79 | 0.64 |
| OR>AND | 0.94 | 0.73 | +0.72 | 0.52 |

The part of the pair term of a and b that depends on the gate words: its coefficient with AND as the middle gate minus its coefficient with OR on the same lines (mean over the 12 pairs of groups), next to the single-input coefficients summed over the two forms (with the sign reversed, so that all are positive for the circuit).

|  | gate-word part of the pair term | a's terms | b's terms | c's terms | pair part over a's | over b's | over c's |
|---|---|---|---|---|---|---|---|
| model | +0.197 ± 0.19 | +1.241 | +1.277 | +1.678 | 0.16 | 0.15 | 0.12 |
| circuit | +0.250 | +0.250 | +0.250 | +0.750 | 1.00 | 1.00 | 0.33 |

Over the 12 pairs of groups, the gate-word part of the model's pair term is positive (the circuit's sign) in 10; its mean over its standard error, with the 12 pairs of groups taken as independent, is 3.4. The mean term moves the way the circuit's does in 12 of the 12 pairs.

The gate-word part of the pair term by pair of groups. The 12 pairs of groups are 3 pairs of input lines x 2 orders of the two lines x 2 slots of the middle gate in the last gate's line. Last column: the move of the mean term for the same pair of lines.

| the middle gate reads | lines in this order, slot 0 | slot 1 | in the other order, slot 0 | slot 1 | mean of the four | move of the mean term |
|---|---|---|---|---|---|---|
| var1 and var2 | +0.531 | +0.438 | +0.375 | +0.359 | +0.426 | +0.65 |
| var1 and var3 | +0.016 | +0.031 | -0.109 | -0.031 | -0.023 | +0.84 |
| var2 and var3 | +0.234 | +0.141 | +0.266 | +0.109 | +0.188 | +0.48 |

Of the variance of the 12 values, 0.90 lies between the three pairs of input lines. With the three pairs of lines as the units the mean is +0.197 ± 0.130 (standard error, 2 degrees of freedom), 1.5 standard errors from zero; the part has the circuit's sign in 2 of the 3 pairs of lines, and the mean term moves the circuit's way in 3 of the 3.

The mean term (the logit difference averaged over the 8 assignments of a group; mean and standard deviation over the 12 groups of a form), and how far the gate words move it between two groups on the same lines, next to the summed single-input terms of a.

|  | mean term, AND>OR | mean term, OR>AND | move of the mean term | move over a's terms |
|---|---|---|---|---|
| model | +0.56 ± 0.15 | -0.10 ± 0.14 | +0.65 ± 0.22 | 0.53 |
| circuit | +0.625 | +0.375 | +0.250 | 1.00 |

A weighted count as a threshold. a + b + w·c with one threshold gives the answer of either form for every w above 1; the window in which the threshold may lie has the width w − 1 in units of the weight of a. With the model's mean single-input coefficients as the weights: the window in which the mean term has to lie for the three single-input terms alone to put all eight cells on the right side of zero, the model's mean term, and the cells that the single-input terms with that mean term put on the wrong side.

| form | weight of c over the weight of a, of b | window for the mean term | its width | model's mean term |  | cells on the wrong side |
|---|---|---|---|---|---|---|
| AND>OR | 1.30, 1.23 | +0.52 to +0.85 | 0.33 | +0.56 | inside | none |
| OR>AND | 1.42, 1.42 | -0.79 to -0.32 | 0.47 | -0.10 | outside by 0.23 | (1, 1, 0) |

The same by group: accuracy on the 8 prompts, mean logit difference, the seven coefficients, and their cosine with the circuit's

| middle gate's line | last gate's line | accuracy | mean | a | b | c | ab | ac | bc | abc | cosine with the circuit |
|---|---|---|---|---|---|---|---|---|---|---|---|
| AND, var1, var2 | OR, var4, var3 | 1.00 | +0.61 | -0.64 | -1.11 | -0.98 | +0.33 | -0.23 | -0.33 | +0.11 | +0.87 |
| AND, var1, var2 | OR, var3, var4 | 1.00 | +0.47 | -0.59 | -0.94 | -1.34 | +0.25 | -0.22 | -0.19 | +0.06 | +0.91 |
| AND, var1, var3 | OR, var4, var2 | 0.88 | +0.69 | -0.56 | -0.69 | -0.84 | -0.06 | +0.16 | -0.03 | -0.03 | +0.74 |
| AND, var1, var3 | OR, var2, var4 | 0.94 | +0.42 | -0.64 | -0.67 | -1.08 | +0.02 | +0.05 | +0.02 | +0.14 | +0.84 |
| AND, var2, var1 | OR, var4, var3 | 0.88 | +0.70 | -0.86 | -0.58 | -0.77 | +0.23 | -0.27 | -0.11 | +0.02 | +0.84 |
| AND, var2, var1 | OR, var3, var4 | 1.00 | +0.62 | -0.78 | -0.53 | -1.03 | +0.19 | -0.19 | -0.12 | -0.03 | +0.88 |
| AND, var2, var3 | OR, var4, var1 | 0.75 | +0.72 | -0.78 | -0.59 | -0.59 | +0.03 | +0.16 | -0.16 | +0.09 | +0.72 |
| AND, var2, var3 | OR, var1, var4 | 0.88 | +0.36 | -0.95 | -0.83 | -0.77 | -0.08 | +0.11 | -0.08 | +0.23 | +0.72 |
| AND, var3, var1 | OR, var4, var2 | 0.88 | +0.72 | -0.66 | -0.50 | -0.78 | -0.12 | -0.09 | +0.19 | +0.00 | +0.73 |
| AND, var3, var1 | OR, var2, var4 | 1.00 | +0.48 | -0.58 | -0.58 | -1.08 | -0.02 | -0.02 | +0.05 | +0.11 | +0.85 |
| AND, var3, var2 | OR, var4, var1 | 0.75 | +0.62 | -0.50 | -0.72 | -0.56 | +0.03 | -0.06 | +0.16 | +0.03 | +0.70 |
| AND, var3, var2 | OR, var1, var4 | 0.88 | +0.28 | -0.66 | -0.91 | -0.81 | -0.09 | +0.00 | +0.12 | +0.19 | +0.73 |
| OR, var1, var2 | AND, var4, var3 | 0.88 | +0.02 | -0.42 | -0.70 | -1.14 | -0.20 | -0.08 | -0.23 | -0.23 | +0.74 |
| OR, var1, var2 | AND, var3, var4 | 0.88 | -0.12 | -0.38 | -0.56 | -1.06 | -0.19 | +0.00 | -0.19 | -0.25 | +0.76 |
| OR, var1, var3 | AND, var4, var2 | 0.88 | -0.36 | -0.52 | -0.55 | -0.80 | -0.08 | -0.27 | -0.23 | -0.08 | +0.66 |
| OR, var1, var3 | AND, var2, var4 | 0.75 | -0.17 | -0.52 | -0.61 | -0.92 | -0.02 | -0.20 | -0.23 | -0.08 | +0.69 |
| OR, var2, var1 | AND, var4, var3 | 0.81 | +0.05 | -0.64 | -0.45 | -0.86 | -0.14 | -0.17 | +0.02 | -0.17 | +0.75 |
| OR, var2, var1 | AND, var3, var4 | 0.94 | -0.14 | -0.52 | -0.36 | -0.89 | -0.17 | -0.14 | +0.02 | -0.17 | +0.78 |
| OR, var2, var3 | AND, var4, var1 | 0.75 | +0.05 | -0.77 | -0.45 | -0.42 | -0.20 | -0.05 | -0.05 | +0.02 | +0.67 |
| OR, var2, var3 | AND, var1, var4 | 0.81 | -0.03 | -0.81 | -0.50 | -0.59 | -0.22 | -0.12 | +0.00 | +0.03 | +0.72 |
| OR, var3, var1 | AND, var4, var2 | 0.88 | -0.30 | -0.52 | -0.48 | -0.80 | -0.02 | -0.14 | -0.17 | -0.08 | +0.71 |
| OR, var3, var1 | AND, var2, var4 | 0.81 | -0.20 | -0.52 | -0.55 | -0.80 | +0.02 | -0.17 | -0.20 | -0.08 | +0.68 |
| OR, var3, var2 | AND, var4, var1 | 0.88 | +0.05 | -0.58 | -0.73 | -0.58 | -0.23 | -0.08 | -0.05 | -0.05 | +0.71 |
| OR, var3, var2 | AND, var1, var4 | 0.88 | +0.02 | -0.52 | -0.73 | -0.64 | -0.20 | -0.05 | -0.08 | -0.05 | +0.73 |

The states. For each token, the share of the variance over the 8 assignments in each subset of the inputs (mean over the groups of a form); then the pair term of the middle gate's operands: its length over the length of a's own term; the projection of a's term and of b's term on it, in units of its own length and with the sign set so that +1 is what a stored value of the middle gate would give for that gate word (the raw projection is the negative of this for AND, so equal raw projections under AND and OR show as opposite signs here); its cosine between two groups with different pairs of input lines, with the same pair, and between AND and OR on the same lines (a stored gate value alone gives -1 there, but a pair feature that ignores the gate word hides it). The last rows remove everything that ignores the gate word: the ab term with AND as the middle gate minus the ab term with OR on the same lines (D). If a token holds the middle gate's value on some direction, and if what the inputs contribute themselves is orthogonal to D, and if nothing else in the pair term depends on the gate word, the own terms of a and of b, summed over the two gate words, have the component 1 along D in units of its length, and c's own term has 0; a token that holds the circuit's answer under the same conditions gives 1, 1 and 3. Without those conditions the components can take any value (referee C, finding 1), so the rows after them give what does not need the conditions: the same components as a ratio of sums over the pairs of groups; the same difference taken for the pair terms ac and bc, which a stored value of the middle gate does not have (its length over D's, and the components with it in D's place); and whether D is one direction (its cosine between two pairs of groups on different input lines, and on the same two lines in the other order). Before the last gate's line the two orders of the last gate's operands give the same prompt so far, and the 12 pairs of groups are 6 distinct ones.

Token: middle gate's line, second operand

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.33 | 0.21 | 0.23 | 0.21 | 0.19 | 0.20 | 0.22 | 0.22 | 0.20 |
| AND>OR | share: b | 0.24 | 0.26 | 0.25 | 0.24 | 0.23 | 0.28 | 0.26 | 0.27 | 0.27 |
| AND>OR | share: c | 0.34 | 0.27 | 0.29 | 0.23 | 0.18 | 0.16 | 0.22 | 0.25 | 0.25 |
| AND>OR | share: ab | 0.02 | 0.10 | 0.09 | 0.11 | 0.13 | 0.12 | 0.09 | 0.08 | 0.08 |
| AND>OR | share: ac | 0.03 | 0.06 | 0.06 | 0.09 | 0.11 | 0.09 | 0.08 | 0.07 | 0.08 |
| AND>OR | share: bc | 0.02 | 0.08 | 0.08 | 0.11 | 0.14 | 0.12 | 0.09 | 0.08 | 0.08 |
| AND>OR | share: abc | 0.01 | 0.01 | 0.01 | 0.01 | 0.02 | 0.03 | 0.03 | 0.03 | 0.03 |
| AND>OR | length of the ab term over the a term | 0.28 | 0.73 | 0.63 | 0.74 | 0.77 | 0.79 | 0.62 | 0.57 | 0.63 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | -0.83 | +0.19 | +0.00 | -0.09 | -0.23 | +0.10 | +0.09 | +0.01 | +0.20 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -0.24 | +0.06 | -0.00 | -0.11 | -0.28 | +0.01 | +0.07 | -0.02 | +0.04 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.10 | +0.14 | +0.20 | +0.31 | +0.33 | +0.30 | +0.30 | +0.16 | +0.14 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.03 | +0.49 | +0.50 | +0.63 | +0.56 | +0.53 | +0.61 | +0.65 | +0.61 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.06 | -0.02 | +0.04 | +0.17 | +0.15 | -0.03 | -0.06 | -0.06 | -0.18 |
| OR>AND | share: a | 0.33 | 0.21 | 0.23 | 0.21 | 0.21 | 0.22 | 0.23 | 0.24 | 0.20 |
| OR>AND | share: b | 0.24 | 0.25 | 0.24 | 0.24 | 0.23 | 0.27 | 0.27 | 0.25 | 0.25 |
| OR>AND | share: c | 0.34 | 0.27 | 0.29 | 0.23 | 0.20 | 0.17 | 0.22 | 0.23 | 0.21 |
| OR>AND | share: ab | 0.02 | 0.11 | 0.09 | 0.11 | 0.11 | 0.11 | 0.09 | 0.09 | 0.11 |
| OR>AND | share: ac | 0.03 | 0.06 | 0.06 | 0.09 | 0.10 | 0.08 | 0.08 | 0.07 | 0.09 |
| OR>AND | share: bc | 0.02 | 0.08 | 0.08 | 0.11 | 0.13 | 0.11 | 0.10 | 0.09 | 0.12 |
| OR>AND | share: abc | 0.01 | 0.02 | 0.01 | 0.01 | 0.02 | 0.03 | 0.03 | 0.02 | 0.02 |
| OR>AND | length of the ab term over the a term | 0.27 | 0.74 | 0.63 | 0.72 | 0.69 | 0.71 | 0.59 | 0.57 | 0.72 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +0.78 | -0.17 | +0.01 | +0.06 | +0.25 | +0.05 | +0.07 | +0.08 | -0.04 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +0.09 | -0.07 | +0.01 | +0.10 | +0.27 | +0.20 | +0.12 | +0.04 | -0.07 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.10 | +0.15 | +0.21 | +0.34 | +0.31 | +0.32 | +0.29 | +0.23 | +0.26 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.04 | +0.49 | +0.51 | +0.66 | +0.63 | +0.55 | +0.62 | +0.67 | +0.64 |
| OR>AND | ab term against c's own term, same group (cosine) | +0.11 | -0.06 | +0.00 | +0.11 | +0.13 | +0.03 | +0.01 | -0.01 | -0.11 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.31 | +0.94 | +0.93 | +0.92 | +0.89 | +0.80 | +0.74 | +0.71 | +0.61 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.17 | 0.10 | 0.11 | 0.15 | 0.17 | 0.25 | 0.23 | 0.23 | 0.31 |
| both | gate-word part: length over the ab term | 1.13 | 0.33 | 0.37 | 0.41 | 0.47 | 0.63 | 0.73 | 0.79 | 0.91 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | +0.19 | -0.71 | +0.08 | -0.19 | -0.24 | +0.57 | +0.41 | +0.16 | +0.03 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | -0.09 | -0.90 | -0.27 | -0.04 | -0.34 | +1.00 | +0.47 | -0.15 | -0.52 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | +0.51 | -0.99 | -1.06 | -0.33 | -0.13 | +0.26 | +0.15 | -0.10 | -0.02 |
| both | a's own term along D: ratio of sums over the pairs of groups | +0.04 | -1.15 | -0.05 | -0.30 | -0.03 | +0.41 | +0.34 | +0.24 | +0.23 |
| both | b's own term along D: ratio of sums over the pairs of groups | -0.09 | -1.14 | -0.41 | -0.02 | -0.19 | +0.57 | +0.37 | +0.00 | -0.31 |
| both | c's own term along D: ratio of sums over the pairs of groups | +0.43 | -1.06 | -0.95 | -0.28 | -0.06 | +0.22 | +0.16 | +0.03 | +0.27 |
| both | gate-word part of the ac term: mean length over the mean length of D | 0.92 | 0.91 | 0.91 | 0.91 | 0.96 | 0.85 | 0.92 | 0.93 | 1.03 |
| both | gate-word part of the bc term: mean length over the mean length of D | 0.95 | 0.95 | 0.94 | 0.96 | 1.00 | 0.89 | 0.91 | 0.92 | 0.92 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | +0.43 | +0.57 | +0.30 | -0.20 | -0.16 | +0.42 | +0.68 | +0.81 | +0.74 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | +0.01 | +0.33 | -0.06 | +0.01 | -0.08 | +0.29 | +0.42 | +0.34 | +0.20 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | +0.08 | -0.66 | -0.40 | -0.10 | -0.27 | +0.15 | +0.52 | +0.59 | +0.70 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | +0.17 | -0.29 | +0.40 | -0.12 | -0.22 | +0.17 | +0.09 | +0.05 | +0.13 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | +0.07 | -0.41 | +0.04 | -0.01 | -0.42 | +0.27 | -0.07 | -0.54 | -0.53 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | -0.15 | -0.53 | -0.38 | -0.21 | -0.25 | +0.10 | -0.06 | -0.55 | -0.56 |
| both | D: cosine between two pairs of groups on different input lines | +0.05 | +0.07 | +0.02 | +0.18 | +0.16 | +0.19 | +0.28 | +0.20 | +0.23 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.00 | +0.12 | +0.05 | +0.48 | +0.30 | +0.31 | +0.46 | +0.50 | +0.59 |
| both | number of distinct D among the 12 pairs of groups | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |

Token: middle gate's line, newline

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.32 | 0.23 | 0.20 | 0.19 | 0.21 | 0.22 | 0.23 | 0.23 | 0.24 |
| AND>OR | share: b | 0.32 | 0.20 | 0.19 | 0.18 | 0.23 | 0.25 | 0.26 | 0.27 | 0.31 |
| AND>OR | share: c | 0.31 | 0.28 | 0.24 | 0.19 | 0.22 | 0.21 | 0.22 | 0.21 | 0.19 |
| AND>OR | share: ab | 0.01 | 0.10 | 0.12 | 0.14 | 0.10 | 0.10 | 0.10 | 0.10 | 0.08 |
| AND>OR | share: ac | 0.01 | 0.09 | 0.12 | 0.14 | 0.11 | 0.10 | 0.09 | 0.09 | 0.08 |
| AND>OR | share: bc | 0.01 | 0.09 | 0.11 | 0.15 | 0.11 | 0.10 | 0.08 | 0.07 | 0.07 |
| AND>OR | share: abc | 0.01 | 0.01 | 0.01 | 0.01 | 0.02 | 0.02 | 0.03 | 0.03 | 0.03 |
| AND>OR | length of the ab term over the a term | 0.27 | 0.70 | 0.79 | 0.87 | 0.69 | 0.66 | 0.61 | 0.63 | 0.58 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | -0.61 | +0.07 | +0.06 | -0.03 | -0.29 | +0.12 | +0.30 | +0.76 | +0.40 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -0.61 | +0.03 | +0.03 | -0.00 | -0.23 | +0.16 | +0.31 | +0.73 | +0.21 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.13 | +0.10 | +0.07 | +0.15 | +0.25 | +0.36 | +0.44 | +0.60 | +0.35 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.31 | +0.88 | +0.89 | +0.92 | +0.84 | +0.87 | +0.91 | +0.90 | +0.85 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.17 | +0.02 | +0.04 | +0.23 | +0.17 | -0.01 | -0.21 | -0.49 | -0.21 |
| OR>AND | share: a | 0.32 | 0.23 | 0.21 | 0.20 | 0.23 | 0.22 | 0.21 | 0.19 | 0.17 |
| OR>AND | share: b | 0.32 | 0.20 | 0.19 | 0.19 | 0.22 | 0.22 | 0.21 | 0.20 | 0.18 |
| OR>AND | share: c | 0.31 | 0.27 | 0.22 | 0.19 | 0.24 | 0.22 | 0.23 | 0.22 | 0.20 |
| OR>AND | share: ab | 0.01 | 0.10 | 0.13 | 0.14 | 0.10 | 0.11 | 0.12 | 0.14 | 0.16 |
| OR>AND | share: ac | 0.01 | 0.09 | 0.12 | 0.14 | 0.10 | 0.10 | 0.11 | 0.12 | 0.14 |
| OR>AND | share: bc | 0.01 | 0.09 | 0.12 | 0.14 | 0.11 | 0.11 | 0.10 | 0.12 | 0.14 |
| OR>AND | share: abc | 0.01 | 0.01 | 0.01 | 0.01 | 0.01 | 0.02 | 0.02 | 0.01 | 0.02 |
| OR>AND | length of the ab term over the a term | 0.27 | 0.71 | 0.80 | 0.84 | 0.64 | 0.66 | 0.66 | 0.71 | 0.84 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +0.49 | -0.12 | -0.11 | +0.03 | +0.29 | +0.13 | -0.09 | -0.57 | -0.14 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +0.45 | -0.10 | -0.08 | -0.03 | +0.19 | +0.14 | -0.09 | -0.57 | -0.44 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.13 | +0.18 | +0.16 | +0.23 | +0.24 | +0.34 | +0.34 | +0.45 | +0.67 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.36 | +0.88 | +0.89 | +0.92 | +0.87 | +0.82 | +0.90 | +0.91 | +0.91 |
| OR>AND | ab term against c's own term, same group (cosine) | +0.14 | -0.01 | +0.05 | +0.18 | +0.11 | +0.07 | -0.16 | -0.38 | -0.35 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.34 | +0.88 | +0.86 | +0.90 | +0.77 | +0.64 | +0.68 | +0.66 | +0.53 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.16 | 0.19 | 0.22 | 0.19 | 0.23 | 0.30 | 0.25 | 0.26 | 0.30 |
| both | gate-word part: length over the ab term | 1.14 | 0.50 | 0.53 | 0.44 | 0.68 | 0.86 | 0.81 | 0.84 | 0.94 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | -0.22 | -0.17 | +0.19 | +0.45 | -0.37 | +0.31 | +0.55 | +1.12 | +0.31 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | -0.32 | -0.03 | +0.32 | +0.31 | -0.32 | +0.35 | +0.47 | +0.92 | -0.22 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | -0.21 | -0.10 | +0.17 | +0.24 | -0.43 | +0.18 | +0.55 | +1.93 | +0.36 |
| both | a's own term along D: ratio of sums over the pairs of groups | -0.22 | -0.24 | +0.24 | +0.44 | -0.27 | +0.05 | +0.14 | -0.12 | -0.36 |
| both | b's own term along D: ratio of sums over the pairs of groups | -0.30 | -0.12 | +0.29 | +0.32 | -0.00 | +0.25 | +0.25 | -0.18 | -0.92 |
| both | c's own term along D: ratio of sums over the pairs of groups | -0.19 | +0.03 | +0.25 | +0.28 | -0.13 | +0.13 | +0.38 | +0.79 | +0.29 |
| both | gate-word part of the ac term: mean length over the mean length of D | 1.02 | 0.93 | 0.86 | 0.92 | 0.96 | 0.96 | 0.93 | 0.90 | 0.87 |
| both | gate-word part of the bc term: mean length over the mean length of D | 1.01 | 1.03 | 0.97 | 1.00 | 1.01 | 1.00 | 1.01 | 1.04 | 0.96 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | -0.01 | -0.16 | +0.30 | +0.48 | -0.35 | -0.01 | -0.15 | -0.51 | -0.49 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | -0.03 | +0.28 | +0.58 | +0.23 | -0.26 | +0.08 | +0.18 | +0.55 | +0.12 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | -0.06 | -0.54 | -0.25 | +0.28 | -0.33 | -0.08 | -0.32 | -0.49 | -0.45 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | -0.23 | +0.11 | +0.43 | +0.13 | -0.26 | +0.04 | +0.14 | +0.17 | +0.28 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | -0.79 | -0.18 | +0.12 | +0.27 | -0.25 | +0.00 | -0.27 | -0.73 | -1.05 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | -0.29 | -0.07 | +0.27 | +0.35 | -0.13 | +0.00 | -0.22 | -0.65 | -0.65 |
| both | D: cosine between two pairs of groups on different input lines | -0.02 | +0.33 | +0.24 | +0.07 | +0.20 | +0.25 | +0.32 | +0.14 | +0.41 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.05 | +0.62 | +0.51 | +0.72 | +0.71 | +0.70 | +0.77 | +0.79 | +0.82 |
| both | number of distinct D among the 12 pairs of groups | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |

Token: last gate line, the token that names the middle gate

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.28 | 0.26 | 0.25 | 0.22 | 0.22 | 0.21 | 0.24 | 0.25 | 0.25 |
| AND>OR | share: b | 0.27 | 0.25 | 0.25 | 0.20 | 0.22 | 0.21 | 0.24 | 0.24 | 0.24 |
| AND>OR | share: c | 0.27 | 0.20 | 0.19 | 0.18 | 0.22 | 0.24 | 0.25 | 0.25 | 0.25 |
| AND>OR | share: ab | 0.04 | 0.10 | 0.11 | 0.13 | 0.11 | 0.10 | 0.09 | 0.09 | 0.09 |
| AND>OR | share: ac | 0.05 | 0.08 | 0.10 | 0.12 | 0.10 | 0.10 | 0.08 | 0.07 | 0.07 |
| AND>OR | share: bc | 0.05 | 0.08 | 0.10 | 0.13 | 0.11 | 0.11 | 0.08 | 0.08 | 0.08 |
| AND>OR | share: abc | 0.04 | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 |
| AND>OR | length of the ab term over the a term | 0.49 | 0.65 | 0.70 | 0.83 | 0.69 | 0.66 | 0.57 | 0.56 | 0.57 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | -0.02 | +0.12 | +0.06 | +0.04 | -0.20 | -0.05 | -0.14 | -0.22 | -0.11 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -0.05 | +0.09 | +0.01 | +0.07 | -0.16 | +0.00 | -0.10 | -0.25 | -0.14 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.03 | +0.07 | +0.18 | +0.09 | +0.32 | +0.25 | +0.24 | +0.21 | +0.14 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.07 | +0.89 | +0.83 | +0.82 | +0.83 | +0.78 | +0.76 | +0.71 | +0.59 |
| AND>OR | ab term against c's own term, same group (cosine) | -0.02 | -0.09 | +0.09 | +0.15 | +0.09 | +0.06 | -0.01 | -0.01 | -0.04 |
| OR>AND | share: a | 0.27 | 0.25 | 0.25 | 0.22 | 0.23 | 0.22 | 0.25 | 0.25 | 0.23 |
| OR>AND | share: b | 0.28 | 0.25 | 0.25 | 0.21 | 0.22 | 0.21 | 0.24 | 0.25 | 0.24 |
| OR>AND | share: c | 0.26 | 0.20 | 0.19 | 0.18 | 0.23 | 0.25 | 0.27 | 0.26 | 0.25 |
| OR>AND | share: ab | 0.05 | 0.11 | 0.11 | 0.13 | 0.10 | 0.10 | 0.07 | 0.07 | 0.08 |
| OR>AND | share: ac | 0.05 | 0.09 | 0.10 | 0.12 | 0.10 | 0.10 | 0.07 | 0.07 | 0.08 |
| OR>AND | share: bc | 0.05 | 0.09 | 0.10 | 0.13 | 0.11 | 0.10 | 0.08 | 0.08 | 0.09 |
| OR>AND | share: abc | 0.04 | 0.02 | 0.02 | 0.01 | 0.01 | 0.02 | 0.02 | 0.02 | 0.02 |
| OR>AND | length of the ab term over the a term | 0.51 | 0.67 | 0.70 | 0.83 | 0.66 | 0.64 | 0.53 | 0.52 | 0.56 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +0.09 | -0.08 | -0.02 | +0.02 | +0.21 | +0.16 | +0.17 | +0.30 | +0.08 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +0.07 | -0.02 | +0.03 | +0.00 | +0.18 | +0.12 | +0.15 | +0.30 | +0.10 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.04 | +0.06 | +0.17 | +0.09 | +0.34 | +0.34 | +0.30 | +0.28 | +0.27 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.07 | +0.88 | +0.83 | +0.82 | +0.85 | +0.80 | +0.77 | +0.74 | +0.63 |
| OR>AND | ab term against c's own term, same group (cosine) | +0.02 | -0.06 | +0.09 | +0.12 | +0.05 | +0.04 | +0.02 | +0.02 | +0.03 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.03 | +0.90 | +0.89 | +0.88 | +0.87 | +0.69 | +0.70 | +0.70 | +0.57 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.38 | 0.15 | 0.17 | 0.21 | 0.17 | 0.27 | 0.22 | 0.22 | 0.29 |
| both | gate-word part: length over the ab term | 1.40 | 0.45 | 0.46 | 0.49 | 0.51 | 0.79 | 0.78 | 0.78 | 0.94 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | +0.11 | +0.58 | +0.18 | +0.07 | +0.02 | +0.18 | +0.15 | +0.29 | +0.03 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | +0.04 | +0.70 | +0.08 | +0.32 | +0.19 | +0.22 | +0.18 | +0.22 | +0.03 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | +0.12 | +0.53 | +0.10 | -0.05 | -0.07 | -0.13 | -0.02 | +0.01 | -0.04 |
| both | a's own term along D: ratio of sums over the pairs of groups | +0.11 | +0.52 | +0.16 | +0.09 | +0.12 | +0.18 | +0.31 | +0.49 | +0.35 |
| both | b's own term along D: ratio of sums over the pairs of groups | +0.05 | +0.67 | +0.08 | +0.32 | +0.28 | +0.20 | +0.31 | +0.41 | +0.32 |
| both | c's own term along D: ratio of sums over the pairs of groups | +0.12 | +0.51 | +0.09 | -0.04 | +0.09 | -0.03 | +0.20 | +0.25 | +0.21 |
| both | gate-word part of the ac term: mean length over the mean length of D | 0.99 | 1.06 | 1.03 | 0.99 | 0.98 | 0.99 | 0.97 | 0.93 | 0.88 |
| both | gate-word part of the bc term: mean length over the mean length of D | 1.01 | 1.01 | 1.00 | 0.97 | 0.99 | 1.02 | 0.98 | 0.95 | 0.91 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | -0.05 | +0.16 | -0.09 | +0.36 | +0.07 | +0.14 | +0.05 | +0.04 | -0.11 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | +0.01 | +0.05 | -0.19 | +0.14 | +0.06 | -0.01 | -0.00 | -0.08 | -0.02 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | -0.00 | +0.25 | -0.01 | +0.28 | +0.12 | +0.07 | -0.03 | +0.03 | -0.04 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | +0.01 | +0.72 | +0.34 | +0.22 | +0.35 | -0.00 | +0.08 | +0.09 | -0.12 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | +0.08 | +0.52 | +0.07 | +0.11 | +0.16 | +0.11 | +0.03 | +0.02 | -0.11 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | +0.09 | +0.24 | +0.01 | +0.22 | +0.25 | +0.02 | +0.06 | +0.18 | -0.14 |
| both | D: cosine between two pairs of groups on different input lines | +0.02 | +0.08 | +0.00 | +0.02 | +0.11 | +0.12 | +0.12 | +0.09 | +0.08 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.03 | +0.21 | +0.17 | +0.36 | +0.63 | +0.66 | +0.59 | +0.53 | +0.50 |
| both | number of distinct D among the 12 pairs of groups | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 |

Token: last gate line, the token that names c

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.30 | 0.18 | 0.21 | 0.21 | 0.20 | 0.16 | 0.20 | 0.22 | 0.21 |
| AND>OR | share: b | 0.39 | 0.19 | 0.21 | 0.21 | 0.20 | 0.16 | 0.20 | 0.22 | 0.21 |
| AND>OR | share: c | 0.15 | 0.28 | 0.26 | 0.24 | 0.28 | 0.38 | 0.36 | 0.33 | 0.34 |
| AND>OR | share: ab | 0.05 | 0.07 | 0.08 | 0.10 | 0.09 | 0.07 | 0.07 | 0.06 | 0.06 |
| AND>OR | share: ac | 0.04 | 0.13 | 0.11 | 0.11 | 0.11 | 0.10 | 0.08 | 0.08 | 0.08 |
| AND>OR | share: bc | 0.04 | 0.13 | 0.11 | 0.12 | 0.11 | 0.10 | 0.08 | 0.08 | 0.08 |
| AND>OR | share: abc | 0.03 | 0.02 | 0.01 | 0.01 | 0.01 | 0.02 | 0.02 | 0.02 | 0.02 |
| AND>OR | length of the ab term over the a term | 0.44 | 0.67 | 0.63 | 0.71 | 0.65 | 0.67 | 0.58 | 0.54 | 0.56 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | -0.17 | +0.17 | +0.03 | +0.02 | -0.30 | -0.16 | -0.07 | -0.01 | -0.06 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -0.14 | +0.17 | +0.03 | +0.04 | -0.24 | -0.07 | -0.05 | -0.03 | -0.01 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.02 | +0.01 | +0.07 | +0.12 | +0.27 | +0.26 | +0.21 | +0.19 | +0.14 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.27 | +0.89 | +0.82 | +0.79 | +0.82 | +0.76 | +0.72 | +0.66 | +0.57 |
| AND>OR | ab term against c's own term, same group (cosine) | -0.07 | -0.04 | +0.11 | +0.23 | +0.14 | +0.05 | +0.01 | -0.03 | +0.02 |
| OR>AND | share: a | 0.31 | 0.18 | 0.21 | 0.21 | 0.21 | 0.17 | 0.21 | 0.22 | 0.20 |
| OR>AND | share: b | 0.40 | 0.18 | 0.21 | 0.20 | 0.20 | 0.17 | 0.21 | 0.22 | 0.21 |
| OR>AND | share: c | 0.14 | 0.28 | 0.27 | 0.24 | 0.28 | 0.37 | 0.35 | 0.31 | 0.33 |
| OR>AND | share: ab | 0.05 | 0.08 | 0.08 | 0.10 | 0.08 | 0.07 | 0.06 | 0.06 | 0.07 |
| OR>AND | share: ac | 0.04 | 0.13 | 0.11 | 0.11 | 0.10 | 0.10 | 0.08 | 0.08 | 0.08 |
| OR>AND | share: bc | 0.04 | 0.13 | 0.11 | 0.12 | 0.11 | 0.10 | 0.08 | 0.08 | 0.09 |
| OR>AND | share: abc | 0.04 | 0.02 | 0.02 | 0.01 | 0.01 | 0.02 | 0.02 | 0.02 | 0.02 |
| OR>AND | length of the ab term over the a term | 0.43 | 0.69 | 0.64 | 0.71 | 0.63 | 0.62 | 0.53 | 0.52 | 0.56 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +0.22 | -0.14 | -0.01 | +0.01 | +0.28 | +0.21 | +0.09 | +0.05 | +0.05 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +0.24 | -0.12 | -0.02 | -0.04 | +0.22 | +0.16 | +0.07 | +0.06 | +0.09 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.03 | +0.02 | +0.08 | +0.10 | +0.29 | +0.26 | +0.23 | +0.22 | +0.18 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.29 | +0.89 | +0.81 | +0.79 | +0.82 | +0.75 | +0.73 | +0.69 | +0.58 |
| OR>AND | ab term against c's own term, same group (cosine) | -0.02 | -0.04 | +0.11 | +0.19 | +0.13 | +0.02 | -0.02 | -0.06 | -0.05 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.33 | +0.93 | +0.89 | +0.88 | +0.86 | +0.80 | +0.77 | +0.74 | +0.68 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.26 | 0.13 | 0.14 | 0.17 | 0.16 | 0.21 | 0.19 | 0.19 | 0.23 |
| both | gate-word part: length over the ab term | 1.13 | 0.38 | 0.46 | 0.49 | 0.52 | 0.63 | 0.68 | 0.72 | 0.80 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | +0.15 | +0.00 | +0.01 | +0.08 | +0.08 | +0.40 | +0.16 | +0.21 | -0.05 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | +0.24 | +0.01 | -0.14 | +0.05 | +0.25 | +0.46 | +0.26 | +0.29 | +0.16 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | +0.15 | +0.14 | -0.03 | -0.09 | -0.03 | -0.38 | -0.45 | -0.35 | -0.58 |
| both | a's own term along D: ratio of sums over the pairs of groups | +0.17 | -0.00 | -0.00 | +0.08 | -0.07 | +0.06 | -0.04 | +0.09 | -0.10 |
| both | b's own term along D: ratio of sums over the pairs of groups | +0.26 | +0.05 | -0.12 | +0.08 | +0.06 | +0.19 | +0.15 | +0.27 | +0.14 |
| both | c's own term along D: ratio of sums over the pairs of groups | +0.15 | +0.17 | -0.02 | -0.04 | -0.03 | -0.32 | -0.33 | -0.24 | -0.42 |
| both | gate-word part of the ac term: mean length over the mean length of D | 1.00 | 1.06 | 1.01 | 1.00 | 1.09 | 1.15 | 1.11 | 1.09 | 1.05 |
| both | gate-word part of the bc term: mean length over the mean length of D | 1.02 | 1.04 | 1.02 | 1.01 | 1.13 | 1.19 | 1.12 | 1.08 | 1.04 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | +0.09 | +0.03 | +0.07 | +0.07 | +0.18 | -0.05 | -0.12 | +0.01 | +0.08 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | +0.12 | -0.06 | -0.19 | -0.03 | +0.08 | +0.08 | +0.03 | +0.09 | +0.19 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | -0.02 | -0.10 | +0.01 | +0.04 | +0.15 | -0.40 | -0.41 | -0.25 | -0.27 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | -0.06 | +0.24 | +0.22 | +0.04 | +0.14 | +0.06 | +0.09 | +0.13 | -0.16 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | -0.04 | +0.15 | +0.09 | +0.09 | +0.32 | -0.07 | -0.10 | -0.02 | -0.19 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | +0.04 | +0.04 | -0.04 | -0.09 | +0.21 | -0.16 | -0.18 | -0.13 | -0.52 |
| both | D: cosine between two pairs of groups on different input lines | +0.03 | +0.00 | +0.01 | +0.03 | +0.08 | +0.12 | +0.13 | +0.12 | +0.12 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.05 | +0.08 | +0.06 | +0.26 | +0.57 | +0.52 | +0.48 | +0.42 | +0.38 |
| both | number of distinct D among the 12 pairs of groups | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 |

Token: last gate line, newline

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.28 | 0.25 | 0.24 | 0.22 | 0.23 | 0.22 | 0.24 | 0.22 | 0.20 |
| AND>OR | share: b | 0.27 | 0.26 | 0.25 | 0.22 | 0.22 | 0.22 | 0.25 | 0.26 | 0.22 |
| AND>OR | share: c | 0.28 | 0.22 | 0.22 | 0.20 | 0.24 | 0.25 | 0.24 | 0.23 | 0.19 |
| AND>OR | share: ab | 0.04 | 0.08 | 0.09 | 0.12 | 0.10 | 0.10 | 0.08 | 0.08 | 0.11 |
| AND>OR | share: ac | 0.04 | 0.08 | 0.09 | 0.12 | 0.09 | 0.10 | 0.09 | 0.09 | 0.12 |
| AND>OR | share: bc | 0.05 | 0.09 | 0.09 | 0.12 | 0.10 | 0.11 | 0.10 | 0.11 | 0.13 |
| AND>OR | share: abc | 0.04 | 0.02 | 0.02 | 0.01 | 0.02 | 0.02 | 0.01 | 0.02 | 0.03 |
| AND>OR | length of the ab term over the a term | 0.45 | 0.59 | 0.64 | 0.77 | 0.64 | 0.63 | 0.52 | 0.51 | 0.70 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | +0.03 | +0.17 | +0.11 | -0.05 | -0.17 | -0.10 | +0.12 | +0.62 | +0.77 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -0.06 | +0.11 | +0.11 | -0.03 | -0.10 | -0.06 | +0.27 | +1.11 | +0.96 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.02 | +0.10 | +0.09 | +0.24 | +0.39 | +0.38 | +0.33 | +0.36 | +0.66 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.07 | +0.79 | +0.76 | +0.89 | +0.89 | +0.85 | +0.86 | +0.64 | +0.84 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.00 | +0.02 | +0.04 | +0.15 | +0.08 | +0.07 | -0.21 | -0.44 | -0.50 |
| OR>AND | share: a | 0.28 | 0.24 | 0.24 | 0.22 | 0.24 | 0.22 | 0.23 | 0.21 | 0.19 |
| OR>AND | share: b | 0.27 | 0.26 | 0.25 | 0.21 | 0.23 | 0.22 | 0.23 | 0.22 | 0.19 |
| OR>AND | share: c | 0.28 | 0.21 | 0.22 | 0.19 | 0.25 | 0.26 | 0.25 | 0.23 | 0.20 |
| OR>AND | share: ab | 0.04 | 0.09 | 0.09 | 0.12 | 0.09 | 0.09 | 0.08 | 0.10 | 0.13 |
| OR>AND | share: ac | 0.05 | 0.08 | 0.09 | 0.12 | 0.09 | 0.09 | 0.09 | 0.10 | 0.13 |
| OR>AND | share: bc | 0.04 | 0.09 | 0.09 | 0.13 | 0.10 | 0.10 | 0.10 | 0.12 | 0.14 |
| OR>AND | share: abc | 0.04 | 0.02 | 0.02 | 0.01 | 0.02 | 0.02 | 0.02 | 0.03 | 0.02 |
| OR>AND | length of the ab term over the a term | 0.43 | 0.60 | 0.64 | 0.77 | 0.60 | 0.62 | 0.56 | 0.61 | 0.79 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | -0.07 | -0.24 | -0.17 | +0.04 | +0.17 | +0.06 | -0.21 | -0.61 | -1.14 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | -0.06 | -0.13 | -0.15 | +0.02 | +0.14 | +0.04 | -0.27 | -0.64 | -1.31 |
| OR>AND | ab term: cosine, groups with different pairs of lines | -0.00 | +0.14 | +0.13 | +0.30 | +0.37 | +0.36 | +0.31 | +0.25 | +0.70 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.09 | +0.79 | +0.78 | +0.89 | +0.89 | +0.85 | +0.88 | +0.84 | +0.93 |
| OR>AND | ab term against c's own term, same group (cosine) | +0.03 | -0.00 | +0.02 | +0.09 | +0.03 | -0.04 | -0.24 | -0.45 | -0.63 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.04 | +0.81 | +0.79 | +0.89 | +0.78 | +0.67 | +0.72 | +0.73 | +0.84 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.33 | 0.17 | 0.21 | 0.19 | 0.21 | 0.26 | 0.19 | 0.20 | 0.25 |
| both | gate-word part: length over the ab term | 1.39 | 0.60 | 0.64 | 0.48 | 0.66 | 0.81 | 0.74 | 0.78 | 0.66 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | +0.04 | -0.55 | -0.39 | +0.13 | +0.43 | +0.05 | -0.21 | -0.91 | -1.04 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | -0.09 | -0.34 | -0.22 | +0.18 | +0.63 | +0.16 | -0.15 | -0.98 | -1.44 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | +0.07 | +0.08 | +0.01 | +0.16 | +0.07 | -0.42 | -0.59 | -0.82 | -1.49 |
| both | a's own term along D: ratio of sums over the pairs of groups | -0.02 | -0.59 | -0.40 | +0.03 | +0.37 | -0.04 | -0.25 | -1.36 | -1.33 |
| both | b's own term along D: ratio of sums over the pairs of groups | -0.11 | -0.29 | -0.21 | +0.11 | +0.48 | +0.06 | -0.21 | -1.31 | -1.68 |
| both | c's own term along D: ratio of sums over the pairs of groups | +0.06 | +0.09 | -0.03 | +0.13 | +0.19 | -0.30 | -0.41 | -1.19 | -1.06 |
| both | gate-word part of the ac term: mean length over the mean length of D | 0.99 | 1.01 | 1.00 | 1.00 | 0.97 | 1.03 | 1.07 | 1.16 | 1.17 |
| both | gate-word part of the bc term: mean length over the mean length of D | 0.98 | 1.03 | 0.97 | 0.99 | 1.01 | 1.07 | 1.09 | 1.13 | 1.40 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | -0.18 | -0.29 | -0.38 | -0.00 | +0.33 | -0.11 | -0.31 | -1.56 | -1.74 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | -0.21 | -0.53 | -0.50 | +0.01 | +0.38 | -0.06 | -0.41 | -1.86 | -1.34 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | -0.21 | -0.28 | -0.43 | -0.07 | +0.25 | -0.21 | -0.46 | -1.83 | -1.93 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | -0.04 | +0.16 | -0.21 | +0.10 | +0.22 | -0.09 | -0.26 | -1.07 | -0.68 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | -0.00 | -0.10 | -0.28 | +0.15 | +0.21 | -0.22 | -0.35 | -1.44 | -1.52 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | +0.11 | -0.18 | -0.27 | +0.23 | +0.17 | -0.24 | -0.34 | -1.54 | -1.52 |
| both | D: cosine between two pairs of groups on different input lines | -0.03 | +0.13 | +0.14 | +0.11 | +0.25 | +0.24 | +0.24 | +0.04 | +0.22 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.04 | +0.18 | +0.13 | +0.43 | +0.76 | +0.71 | +0.69 | +0.47 | +0.55 |
| both | number of distinct D among the 12 pairs of groups | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 |

Token: last prompt token

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.31 | 0.22 | 0.23 | 0.24 | 0.23 | 0.23 | 0.22 | 0.21 | 0.19 |
| AND>OR | share: b | 0.31 | 0.22 | 0.23 | 0.24 | 0.23 | 0.23 | 0.22 | 0.22 | 0.19 |
| AND>OR | share: c | 0.31 | 0.22 | 0.23 | 0.24 | 0.24 | 0.24 | 0.30 | 0.32 | 0.30 |
| AND>OR | share: ab | 0.02 | 0.11 | 0.10 | 0.09 | 0.09 | 0.09 | 0.07 | 0.05 | 0.07 |
| AND>OR | share: ac | 0.02 | 0.11 | 0.10 | 0.09 | 0.10 | 0.09 | 0.07 | 0.07 | 0.10 |
| AND>OR | share: bc | 0.02 | 0.11 | 0.10 | 0.09 | 0.10 | 0.09 | 0.08 | 0.07 | 0.10 |
| AND>OR | share: abc | 0.02 | 0.02 | 0.01 | 0.01 | 0.01 | 0.03 | 0.05 | 0.06 | 0.06 |
| AND>OR | length of the ab term over the a term | 0.26 | 0.71 | 0.64 | 0.60 | 0.63 | 0.65 | 0.57 | 0.52 | 0.63 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | -1.66 | +0.14 | -0.06 | -0.13 | -0.54 | -0.42 | -0.25 | +0.07 | +0.14 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -1.61 | +0.13 | -0.07 | -0.13 | -0.55 | -0.43 | -0.21 | +0.10 | +0.18 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.28 | +0.05 | -0.08 | -0.15 | +0.20 | +0.36 | +0.42 | +0.37 | +0.53 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.41 | +0.97 | +0.94 | +0.98 | +0.96 | +0.93 | +0.92 | +0.91 | +0.92 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.43 | +0.04 | +0.10 | +0.06 | +0.20 | +0.17 | +0.02 | -0.12 | -0.21 |
| OR>AND | share: a | 0.30 | 0.21 | 0.22 | 0.24 | 0.23 | 0.22 | 0.21 | 0.21 | 0.21 |
| OR>AND | share: b | 0.31 | 0.22 | 0.21 | 0.23 | 0.23 | 0.22 | 0.21 | 0.20 | 0.19 |
| OR>AND | share: c | 0.31 | 0.21 | 0.22 | 0.24 | 0.24 | 0.24 | 0.30 | 0.34 | 0.31 |
| OR>AND | share: ab | 0.02 | 0.12 | 0.11 | 0.09 | 0.09 | 0.09 | 0.08 | 0.07 | 0.07 |
| OR>AND | share: ac | 0.02 | 0.11 | 0.11 | 0.09 | 0.10 | 0.10 | 0.08 | 0.07 | 0.09 |
| OR>AND | share: bc | 0.02 | 0.11 | 0.11 | 0.09 | 0.10 | 0.10 | 0.09 | 0.08 | 0.09 |
| OR>AND | share: abc | 0.02 | 0.02 | 0.01 | 0.01 | 0.01 | 0.03 | 0.04 | 0.04 | 0.04 |
| OR>AND | length of the ab term over the a term | 0.27 | 0.73 | 0.67 | 0.60 | 0.62 | 0.65 | 0.63 | 0.59 | 0.60 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +1.66 | -0.16 | +0.10 | +0.15 | +0.53 | +0.46 | +0.46 | +0.42 | +0.55 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +1.68 | -0.15 | +0.09 | +0.12 | +0.51 | +0.47 | +0.43 | +0.36 | +0.50 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.28 | -0.01 | -0.12 | -0.17 | +0.19 | +0.37 | +0.42 | +0.37 | +0.48 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.36 | +0.97 | +0.95 | +0.98 | +0.97 | +0.93 | +0.94 | +0.93 | +0.92 |
| OR>AND | ab term against c's own term, same group (cosine) | +0.43 | +0.02 | +0.08 | +0.06 | +0.16 | +0.17 | +0.14 | +0.13 | +0.20 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.33 | +0.95 | +0.92 | +0.97 | +0.96 | +0.89 | +0.80 | +0.68 | +0.71 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.15 | 0.12 | 0.13 | 0.07 | 0.09 | 0.16 | 0.20 | 0.23 | 0.26 |
| both | gate-word part: length over the ab term | 1.16 | 0.33 | 0.41 | 0.24 | 0.29 | 0.48 | 0.61 | 0.79 | 0.77 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | +0.08 | -0.91 | -0.28 | -0.78 | -1.75 | +0.42 | +1.35 | +1.39 | +0.88 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | +0.15 | -0.70 | -0.22 | -0.79 | -1.52 | +0.39 | +1.41 | +1.36 | +0.88 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | +0.06 | +0.49 | +0.63 | +0.51 | -1.47 | +0.09 | +0.90 | +1.07 | +0.62 |
| both | a's own term along D: ratio of sums over the pairs of groups | +0.08 | -1.15 | -0.70 | -1.38 | -2.23 | +0.34 | +1.31 | +1.42 | +1.05 |
| both | b's own term along D: ratio of sums over the pairs of groups | +0.15 | -1.00 | -0.61 | -1.39 | -2.11 | +0.41 | +1.48 | +1.49 | +1.08 |
| both | c's own term along D: ratio of sums over the pairs of groups | +0.05 | +0.30 | +0.35 | -0.06 | -2.14 | +0.27 | +1.60 | +1.87 | +1.30 |
| both | gate-word part of the ac term: mean length over the mean length of D | 1.02 | 0.96 | 0.98 | 1.01 | 1.04 | 1.02 | 0.95 | 1.02 | 1.04 |
| both | gate-word part of the bc term: mean length over the mean length of D | 1.03 | 1.00 | 0.97 | 1.02 | 1.03 | 1.02 | 0.97 | 1.05 | 1.06 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | +0.12 | -1.02 | -0.96 | -2.20 | -2.23 | +0.36 | +0.61 | +0.33 | +0.17 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | +0.18 | +0.21 | -0.12 | -1.12 | -1.88 | +0.37 | +0.47 | +0.12 | -0.05 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | +0.14 | -1.07 | -1.17 | -3.07 | -2.65 | +0.19 | +0.49 | -0.10 | -0.18 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | +0.00 | +0.14 | +0.24 | -0.85 | -1.56 | +0.17 | +0.13 | -0.08 | -0.30 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | +0.07 | -0.82 | -0.74 | -1.74 | -1.65 | +0.39 | +0.85 | +0.45 | +0.14 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | +0.07 | -0.93 | -0.91 | -2.25 | -2.00 | +0.33 | +0.84 | +0.29 | +0.11 |
| both | D: cosine between two pairs of groups on different input lines | -0.03 | -0.04 | -0.16 | -0.11 | +0.08 | +0.15 | +0.07 | +0.08 | +0.08 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.13 | +0.52 | +0.47 | +0.65 | +0.71 | +0.77 | +0.80 | +0.84 | +0.83 |
| both | number of distinct D among the 12 pairs of groups | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 |

The pair term with AND and with OR as the middle gate on the same lines, over every layer of a range and the three tokens (end of the middle gate's line, the token that names the middle gate, last prompt token): range of the cosine between the two terms, and of the length of the gate-word part over the length of the term.

| layers | cosine between the AND and the OR version | gate-word part: length over the ab term |
|---|---|---|
| 8 to 16 | +0.86 to +0.97 | 0.24 to 0.53 |
| 24 to 35 | +0.53 to +0.89 | 0.48 to 0.94 |

Single-input terms compared between two groups whose middle gate lines differ (cosine): the same input line in the same role, as a against as b, and as an operand of the middle gate against as c; another input line in the same role, and across roles.

Token: middle gate's line, newline

| form | terms compared | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | same input line, same role | 0.90 | 0.80 | 0.84 | 0.89 | 0.90 | 0.91 | 0.94 | 0.94 | 0.89 |
| AND>OR | same input line, a against b | 0.87 | 0.83 | 0.87 | 0.90 | 0.89 | 0.89 | 0.92 | 0.93 | 0.89 |
| AND>OR | same input line, operand of the middle gate against c | 0.88 | 0.79 | 0.83 | 0.89 | 0.87 | 0.86 | 0.90 | 0.93 | 0.88 |
| AND>OR | another input line, same role (a or b) | 0.65 | 0.26 | 0.31 | 0.30 | 0.43 | 0.40 | 0.51 | 0.68 | 0.35 |
| AND>OR | another input line, a against b | 0.65 | 0.28 | 0.32 | 0.29 | 0.42 | 0.40 | 0.51 | 0.67 | 0.29 |
| AND>OR | another input line, c against c | 0.66 | 0.18 | 0.23 | 0.28 | 0.40 | 0.34 | 0.53 | 0.73 | 0.59 |
| AND>OR | another input line, operand of the middle gate against c | 0.66 | 0.24 | 0.28 | 0.29 | 0.41 | 0.35 | 0.51 | 0.70 | 0.47 |
| OR>AND | same input line, same role | 0.89 | 0.79 | 0.83 | 0.89 | 0.92 | 0.89 | 0.94 | 0.94 | 0.86 |
| OR>AND | same input line, a against b | 0.87 | 0.83 | 0.85 | 0.89 | 0.91 | 0.87 | 0.94 | 0.93 | 0.88 |
| OR>AND | same input line, operand of the middle gate against c | 0.89 | 0.78 | 0.81 | 0.88 | 0.90 | 0.83 | 0.90 | 0.90 | 0.80 |
| OR>AND | another input line, same role (a or b) | 0.65 | 0.24 | 0.24 | 0.35 | 0.36 | 0.41 | 0.49 | 0.65 | 0.34 |
| OR>AND | another input line, a against b | 0.66 | 0.26 | 0.25 | 0.34 | 0.36 | 0.40 | 0.48 | 0.65 | 0.29 |
| OR>AND | another input line, c against c | 0.66 | 0.17 | 0.18 | 0.34 | 0.40 | 0.38 | 0.53 | 0.73 | 0.60 |
| OR>AND | another input line, operand of the middle gate against c | 0.66 | 0.22 | 0.22 | 0.35 | 0.38 | 0.38 | 0.50 | 0.69 | 0.47 |

Token: last gate line, the token that names the middle gate

| form | terms compared | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | same input line, same role | 0.61 | 0.69 | 0.69 | 0.70 | 0.90 | 0.83 | 0.84 | 0.79 | 0.66 |
| AND>OR | same input line, a against b | 0.60 | 0.69 | 0.68 | 0.70 | 0.89 | 0.82 | 0.84 | 0.78 | 0.64 |
| AND>OR | same input line, operand of the middle gate against c | 0.59 | 0.71 | 0.71 | 0.70 | 0.89 | 0.80 | 0.81 | 0.76 | 0.63 |
| AND>OR | another input line, same role (a or b) | 0.33 | 0.37 | 0.29 | 0.14 | 0.49 | 0.48 | 0.51 | 0.47 | 0.44 |
| AND>OR | another input line, a against b | 0.33 | 0.38 | 0.30 | 0.15 | 0.49 | 0.48 | 0.51 | 0.47 | 0.44 |
| AND>OR | another input line, c against c | 0.33 | 0.45 | 0.35 | 0.15 | 0.49 | 0.51 | 0.53 | 0.49 | 0.44 |
| AND>OR | another input line, operand of the middle gate against c | 0.33 | 0.42 | 0.33 | 0.15 | 0.49 | 0.48 | 0.51 | 0.48 | 0.43 |
| OR>AND | same input line, same role | 0.62 | 0.79 | 0.77 | 0.73 | 0.90 | 0.81 | 0.85 | 0.83 | 0.70 |
| OR>AND | same input line, a against b | 0.61 | 0.80 | 0.78 | 0.75 | 0.90 | 0.81 | 0.85 | 0.82 | 0.69 |
| OR>AND | same input line, operand of the middle gate against c | 0.61 | 0.79 | 0.77 | 0.73 | 0.90 | 0.77 | 0.82 | 0.80 | 0.66 |
| OR>AND | another input line, same role (a or b) | 0.33 | 0.35 | 0.27 | 0.15 | 0.49 | 0.43 | 0.45 | 0.42 | 0.39 |
| OR>AND | another input line, a against b | 0.34 | 0.35 | 0.28 | 0.15 | 0.49 | 0.42 | 0.45 | 0.42 | 0.39 |
| OR>AND | another input line, c against c | 0.32 | 0.41 | 0.34 | 0.17 | 0.52 | 0.50 | 0.50 | 0.49 | 0.45 |
| OR>AND | another input line, operand of the middle gate against c | 0.33 | 0.38 | 0.31 | 0.16 | 0.50 | 0.45 | 0.47 | 0.45 | 0.42 |

Token: last prompt token

| form | terms compared | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | same input line, same role | 0.94 | 0.98 | 0.97 | 0.99 | 0.97 | 0.94 | 0.94 | 0.95 | 0.93 |
| AND>OR | same input line, a against b | 0.94 | 0.98 | 0.98 | 0.99 | 0.97 | 0.94 | 0.94 | 0.95 | 0.92 |
| AND>OR | same input line, operand of the middle gate against c | 0.94 | 0.98 | 0.97 | 0.99 | 0.96 | 0.91 | 0.91 | 0.93 | 0.91 |
| AND>OR | another input line, same role (a or b) | 0.85 | 0.45 | 0.60 | 0.80 | 0.74 | 0.73 | 0.69 | 0.79 | 0.77 |
| AND>OR | another input line, a against b | 0.85 | 0.45 | 0.60 | 0.80 | 0.73 | 0.72 | 0.68 | 0.79 | 0.77 |
| AND>OR | another input line, c against c | 0.84 | 0.43 | 0.58 | 0.79 | 0.78 | 0.76 | 0.77 | 0.86 | 0.85 |
| AND>OR | another input line, operand of the middle gate against c | 0.85 | 0.44 | 0.59 | 0.79 | 0.76 | 0.75 | 0.72 | 0.82 | 0.80 |
| OR>AND | same input line, same role | 0.94 | 0.98 | 0.98 | 0.99 | 0.97 | 0.95 | 0.95 | 0.95 | 0.95 |
| OR>AND | same input line, a against b | 0.94 | 0.98 | 0.98 | 0.99 | 0.98 | 0.95 | 0.95 | 0.95 | 0.94 |
| OR>AND | same input line, operand of the middle gate against c | 0.93 | 0.98 | 0.98 | 0.99 | 0.97 | 0.92 | 0.93 | 0.93 | 0.92 |
| OR>AND | another input line, same role (a or b) | 0.85 | 0.45 | 0.62 | 0.82 | 0.74 | 0.68 | 0.61 | 0.69 | 0.70 |
| OR>AND | another input line, a against b | 0.84 | 0.45 | 0.62 | 0.82 | 0.74 | 0.68 | 0.61 | 0.69 | 0.70 |
| OR>AND | another input line, c against c | 0.84 | 0.44 | 0.63 | 0.82 | 0.78 | 0.73 | 0.65 | 0.77 | 0.77 |
| OR>AND | another input line, operand of the middle gate against c | 0.85 | 0.45 | 0.63 | 0.82 | 0.76 | 0.71 | 0.62 | 0.72 | 0.73 |

### Pretrained LM: two-level circuits out = G2(mid, c), mid = G1(a, b), every prompt, unedited (lm_depth2_coder3b_shots8.json; 192 prompts; solved examples drawn with seed 8)

accuracy (a tie counts one half): 0.82; by form: AND>OR 0.81, OR>AND 0.82; prompts with a logit difference of exactly 0: 7; mean |logit difference| 1.10

Mean logit difference by cell (value of the middle gate, value of c), with the share of prompts answered correctly

| form (middle gate > last gate) | last gate | mid=0, c=0 | mid=0, c=1 | mid=1, c=0 | mid=1, c=1 | interaction: (1,1) - (1,0) - (0,1) + (0,0) |
|---|---|---|---|---|---|---|
| AND>OR | OR | -1.15 (n=36, answer 0, right 0.78) | +0.55 (n=36, answer 1, right 0.74) | +1.08 (n=12, answer 1, right 0.96) | +2.77 (n=12, answer 1, right 1.00) | -0.01 |
| OR>AND | AND | -1.21 (n=12, answer 0, right 1.00) | -0.25 (n=12, answer 0, right 0.67) | -0.48 (n=36, answer 0, right 0.75) | +0.71 (n=36, answer 1, right 0.88) | +0.23 |

Mean logit difference by the three inputs in their roles (a, b: operands of the middle gate; c: the other operand of the last gate); the circuit's answer in brackets

| form | a=0, b=0, c=0 | a=0, b=0, c=1 | a=0, b=1, c=0 | a=0, b=1, c=1 | a=1, b=0, c=0 | a=1, b=0, c=1 | a=1, b=1, c=0 | a=1, b=1, c=1 |
|---|---|---|---|---|---|---|---|---|
| AND>OR | -1.91 (0; right 1.00) | -0.51 (1; right 0.33) | -0.78 (0; right 0.67) | +1.12 (1; right 0.96) | -0.77 (0; right 0.67) | +1.02 (1; right 0.92) | +1.08 (1; right 0.96) | +2.77 (1; right 1.00) |
| OR>AND | -1.21 (0; right 1.00) | -0.25 (0; right 0.67) | -0.59 (0; right 0.92) | +0.27 (1; right 0.75) | -0.53 (0; right 0.83) | +0.39 (1; right 0.88) | -0.32 (0; right 0.50) | +1.47 (1; right 1.00) |

The logit difference as an exact sum of one term per non-empty subset of the three inputs (the coefficient is multiplied by -1 for every input of the subset that is 1, so a negative coefficient of a single input means that the input being 1 raises the logit difference). Mean and standard deviation of each coefficient over the 12 groups of a form (a group: the lines of a and b in their order, and the slot of the middle gate in the last gate line), the same coefficient for the circuit's own answer, and the shares of the variance

| form |  | a | b | c | ab | ac | bc | abc |
|---|---|---|---|---|---|---|---|---|
| AND>OR | model: coefficient | -0.77 ± 0.33 | -0.80 ± 0.34 | -0.85 ± 0.48 | +0.11 ± 0.24 | +0.02 ± 0.19 | +0.05 ± 0.22 | +0.08 ± 0.08 |
| AND>OR | circuit's answer: coefficient | -0.125 | -0.125 | -0.375 | +0.125 | -0.125 | -0.125 | +0.125 |
| AND>OR | model: share of variance | 0.27 | 0.29 | 0.37 | 0.03 | 0.01 | 0.02 | 0.00 |
| AND>OR | circuit's answer: share of variance | 0.067 | 0.067 | 0.600 | 0.067 | 0.067 | 0.067 | 0.067 |
| OR>AND | model: coefficient | -0.35 ± 0.18 | -0.30 ± 0.15 | -0.57 ± 0.28 | +0.02 ± 0.06 | +0.11 ± 0.08 | +0.10 ± 0.05 | -0.12 ± 0.08 |
| OR>AND | circuit's answer: coefficient | -0.125 | -0.125 | -0.375 | -0.125 | +0.125 | +0.125 | +0.125 |
| OR>AND | model: share of variance | 0.21 | 0.16 | 0.55 | 0.01 | 0.03 | 0.02 | 0.03 |
| OR>AND | circuit's answer: share of variance | 0.067 | 0.067 | 0.600 | 0.067 | 0.067 | 0.067 | 0.067 |

| form | model: share of variance in the three single inputs | circuit's answer: the same | cosine between the model's seven coefficients and the circuit's (mean over groups) | share of a group's variance that a multiple of the circuit's answer explains (mean over groups) |
|---|---|---|---|---|
| AND>OR | 0.93 | 0.73 | +0.67 | 0.48 |
| OR>AND | 0.92 | 0.73 | +0.74 | 0.55 |

The part of the pair term of a and b that depends on the gate words: its coefficient with AND as the middle gate minus its coefficient with OR on the same lines (mean over the 12 pairs of groups), next to the single-input coefficients summed over the two forms (with the sign reversed, so that all are positive for the circuit).

|  | gate-word part of the pair term | a's terms | b's terms | c's terms | pair part over a's | over b's | over c's |
|---|---|---|---|---|---|---|---|
| model | +0.086 ± 0.22 | +1.120 | +1.099 | +1.414 | 0.08 | 0.08 | 0.06 |
| circuit | +0.250 | +0.250 | +0.250 | +0.750 | 1.00 | 1.00 | 0.33 |

Over the 12 pairs of groups, the gate-word part of the model's pair term is positive (the circuit's sign) in 6; its mean over its standard error, with the 12 pairs of groups taken as independent, is 1.3. The mean term moves the way the circuit's does in 12 of the 12 pairs.

The gate-word part of the pair term by pair of groups. The 12 pairs of groups are 3 pairs of input lines x 2 orders of the two lines x 2 slots of the middle gate in the last gate's line. Last column: the move of the mean term for the same pair of lines.

| the middle gate reads | lines in this order, slot 0 | slot 1 | in the other order, slot 0 | slot 1 | mean of the four | move of the mean term |
|---|---|---|---|---|---|---|
| var1 and var2 | +0.547 | +0.422 | +0.297 | +0.172 | +0.359 | +0.30 |
| var1 and var3 | +0.016 | +0.078 | -0.016 | +0.000 | +0.020 | +0.32 |
| var2 and var3 | -0.094 | -0.109 | -0.188 | -0.094 | -0.121 | +0.43 |

Of the variance of the 12 values, 0.85 lies between the three pairs of input lines. With the three pairs of lines as the units the mean is +0.086 ± 0.143 (standard error, 2 degrees of freedom), 0.6 standard errors from zero; the part has the circuit's sign in 2 of the 3 pairs of lines, and the mean term moves the circuit's way in 3 of the 3.

The mean term (the logit difference averaged over the 8 assignments of a group; mean and standard deviation over the 12 groups of a form), and how far the gate words move it between two groups on the same lines, next to the summed single-input terms of a.

|  | mean term, AND>OR | mean term, OR>AND | move of the mean term | move over a's terms |
|---|---|---|---|---|
| model | +0.25 ± 0.13 | -0.10 ± 0.09 | +0.35 ± 0.17 | 0.31 |
| circuit | +0.625 | +0.375 | +0.250 | 1.00 |

A weighted count as a threshold. a + b + w·c with one threshold gives the answer of either form for every w above 1; the window in which the threshold may lie has the width w − 1 in units of the weight of a. With the model's mean single-input coefficients as the weights: the window in which the mean term has to lie for the three single-input terms alone to put all eight cells on the right side of zero, the model's mean term, and the cells that the single-input terms with that mean term put on the wrong side.

| form | weight of c over the weight of a, of b | window for the mean term | its width | model's mean term |  | cells on the wrong side |
|---|---|---|---|---|---|---|
| AND>OR | 1.10, 1.07 | +0.72 to +0.82 | 0.10 | +0.25 | outside by 0.47 | (0, 0, 1) |
| OR>AND | 1.63, 1.87 | -0.52 to -0.08 | 0.44 | -0.10 | inside | none |

The same by group: accuracy on the 8 prompts, mean logit difference, the seven coefficients, and their cosine with the circuit's

| middle gate's line | last gate's line | accuracy | mean | a | b | c | ab | ac | bc | abc | cosine with the circuit |
|---|---|---|---|---|---|---|---|---|---|---|---|
| AND, var1, var2 | OR, var4, var3 | 1.00 | +0.45 | -0.61 | -0.77 | -1.52 | +0.61 | -0.14 | -0.30 | +0.27 | +0.96 |
| AND, var1, var2 | OR, var3, var4 | 1.00 | +0.14 | -0.52 | -0.61 | -1.80 | +0.36 | -0.02 | -0.17 | +0.11 | +0.92 |
| AND, var1, var3 | OR, var4, var2 | 0.75 | +0.36 | -0.48 | -1.27 | -0.45 | +0.08 | +0.33 | -0.14 | +0.08 | +0.54 |
| AND, var1, var3 | OR, var2, var4 | 0.62 | +0.06 | -0.34 | -1.19 | -0.41 | +0.16 | +0.19 | +0.03 | +0.00 | +0.52 |
| AND, var2, var1 | OR, var4, var3 | 1.00 | +0.30 | -0.58 | -0.48 | -1.23 | +0.39 | -0.17 | -0.02 | +0.05 | +0.92 |
| AND, var2, var1 | OR, var3, var4 | 0.94 | +0.14 | -0.55 | -0.39 | -1.45 | +0.23 | -0.14 | +0.02 | +0.02 | +0.90 |
| AND, var2, var3 | OR, var4, var1 | 0.75 | +0.39 | -0.64 | -1.30 | -0.52 | -0.14 | +0.27 | -0.14 | +0.08 | +0.54 |
| AND, var2, var3 | OR, var1, var4 | 0.75 | +0.30 | -0.64 | -1.27 | -0.55 | -0.14 | +0.27 | +0.02 | +0.14 | +0.54 |
| AND, var3, var1 | OR, var4, var2 | 0.75 | +0.33 | -1.23 | -0.52 | -0.61 | +0.05 | -0.23 | +0.30 | +0.05 | +0.61 |
| AND, var3, var1 | OR, var2, var4 | 0.69 | +0.08 | -1.17 | -0.39 | -0.52 | +0.05 | -0.08 | +0.20 | -0.05 | +0.57 |
| AND, var3, var2 | OR, var4, var1 | 0.75 | +0.25 | -1.34 | -0.66 | -0.53 | -0.19 | -0.06 | +0.38 | +0.03 | +0.49 |
| AND, var3, var2 | OR, var1, var4 | 0.75 | +0.25 | -1.16 | -0.72 | -0.59 | -0.19 | +0.06 | +0.44 | +0.16 | +0.51 |
| OR, var1, var2 | AND, var4, var3 | 0.88 | -0.06 | -0.06 | -0.19 | -0.94 | +0.06 | +0.12 | +0.06 | -0.25 | +0.76 |
| OR, var1, var2 | AND, var3, var4 | 0.88 | -0.09 | -0.06 | -0.16 | -1.16 | -0.06 | +0.25 | +0.09 | -0.19 | +0.83 |
| OR, var1, var3 | AND, var4, var2 | 0.94 | -0.12 | -0.31 | -0.50 | -0.44 | +0.06 | +0.19 | +0.00 | -0.12 | +0.71 |
| OR, var1, var3 | AND, var2, var4 | 0.62 | -0.08 | -0.23 | -0.58 | -0.36 | +0.08 | +0.17 | +0.02 | -0.14 | +0.63 |
| OR, var2, var1 | AND, var4, var3 | 0.88 | -0.03 | -0.25 | -0.12 | -0.78 | +0.09 | +0.06 | +0.12 | -0.22 | +0.77 |
| OR, var2, var1 | AND, var3, var4 | 0.88 | +0.00 | -0.22 | -0.09 | -0.88 | +0.06 | +0.09 | +0.09 | -0.19 | +0.79 |
| OR, var2, var3 | AND, var4, var1 | 0.88 | -0.27 | -0.39 | -0.42 | -0.36 | -0.05 | +0.02 | +0.17 | +0.05 | +0.80 |
| OR, var2, var3 | AND, var1, var4 | 0.94 | -0.06 | -0.38 | -0.47 | -0.44 | -0.03 | +0.19 | +0.09 | -0.03 | +0.81 |
| OR, var3, var1 | AND, var4, var2 | 0.75 | -0.16 | -0.56 | -0.28 | -0.38 | +0.06 | +0.03 | +0.12 | -0.09 | +0.68 |
| OR, var3, var1 | AND, var2, var4 | 0.62 | -0.11 | -0.61 | -0.20 | -0.39 | +0.05 | -0.02 | +0.14 | -0.11 | +0.65 |
| OR, var3, var2 | AND, var4, var1 | 0.75 | -0.22 | -0.56 | -0.34 | -0.31 | +0.00 | +0.16 | +0.06 | -0.03 | +0.70 |
| OR, var3, var2 | AND, var1, var4 | 0.81 | +0.03 | -0.53 | -0.28 | -0.38 | -0.09 | +0.06 | +0.19 | -0.12 | +0.74 |

The states. For each token, the share of the variance over the 8 assignments in each subset of the inputs (mean over the groups of a form); then the pair term of the middle gate's operands: its length over the length of a's own term; the projection of a's term and of b's term on it, in units of its own length and with the sign set so that +1 is what a stored value of the middle gate would give for that gate word (the raw projection is the negative of this for AND, so equal raw projections under AND and OR show as opposite signs here); its cosine between two groups with different pairs of input lines, with the same pair, and between AND and OR on the same lines (a stored gate value alone gives -1 there, but a pair feature that ignores the gate word hides it). The last rows remove everything that ignores the gate word: the ab term with AND as the middle gate minus the ab term with OR on the same lines (D). If a token holds the middle gate's value on some direction, and if what the inputs contribute themselves is orthogonal to D, and if nothing else in the pair term depends on the gate word, the own terms of a and of b, summed over the two gate words, have the component 1 along D in units of its length, and c's own term has 0; a token that holds the circuit's answer under the same conditions gives 1, 1 and 3. Without those conditions the components can take any value (referee C, finding 1), so the rows after them give what does not need the conditions: the same components as a ratio of sums over the pairs of groups; the same difference taken for the pair terms ac and bc, which a stored value of the middle gate does not have (its length over D's, and the components with it in D's place); and whether D is one direction (its cosine between two pairs of groups on different input lines, and on the same two lines in the other order). Before the last gate's line the two orders of the last gate's operands give the same prompt so far, and the 12 pairs of groups are 6 distinct ones.

Token: middle gate's line, second operand

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.32 | 0.21 | 0.23 | 0.22 | 0.18 | 0.18 | 0.22 | 0.24 | 0.20 |
| AND>OR | share: b | 0.24 | 0.27 | 0.24 | 0.23 | 0.22 | 0.32 | 0.30 | 0.27 | 0.27 |
| AND>OR | share: c | 0.35 | 0.26 | 0.27 | 0.22 | 0.17 | 0.12 | 0.18 | 0.20 | 0.17 |
| AND>OR | share: ab | 0.02 | 0.10 | 0.09 | 0.12 | 0.15 | 0.14 | 0.11 | 0.10 | 0.13 |
| AND>OR | share: ac | 0.03 | 0.07 | 0.07 | 0.09 | 0.11 | 0.09 | 0.08 | 0.08 | 0.09 |
| AND>OR | share: bc | 0.02 | 0.08 | 0.08 | 0.11 | 0.14 | 0.12 | 0.09 | 0.09 | 0.11 |
| AND>OR | share: abc | 0.01 | 0.01 | 0.01 | 0.01 | 0.01 | 0.03 | 0.02 | 0.02 | 0.03 |
| AND>OR | length of the ab term over the a term | 0.26 | 0.76 | 0.67 | 0.81 | 0.82 | 0.86 | 0.67 | 0.62 | 0.76 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | -0.48 | +0.16 | -0.06 | -0.15 | -0.16 | +0.09 | -0.03 | -0.11 | +0.01 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -0.32 | +0.11 | -0.06 | -0.14 | -0.21 | +0.22 | +0.22 | +0.14 | +0.24 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.05 | +0.38 | +0.38 | +0.44 | +0.33 | +0.39 | +0.35 | +0.29 | +0.26 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.08 | +0.55 | +0.53 | +0.65 | +0.61 | +0.59 | +0.62 | +0.64 | +0.58 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.12 | -0.10 | -0.03 | +0.07 | +0.08 | -0.04 | -0.00 | +0.05 | -0.01 |
| OR>AND | share: a | 0.33 | 0.21 | 0.24 | 0.22 | 0.20 | 0.19 | 0.22 | 0.24 | 0.21 |
| OR>AND | share: b | 0.25 | 0.26 | 0.23 | 0.23 | 0.21 | 0.33 | 0.32 | 0.28 | 0.28 |
| OR>AND | share: c | 0.35 | 0.27 | 0.27 | 0.22 | 0.18 | 0.12 | 0.17 | 0.19 | 0.18 |
| OR>AND | share: ab | 0.02 | 0.10 | 0.09 | 0.12 | 0.14 | 0.13 | 0.10 | 0.10 | 0.12 |
| OR>AND | share: ac | 0.03 | 0.07 | 0.07 | 0.09 | 0.12 | 0.08 | 0.07 | 0.07 | 0.08 |
| OR>AND | share: bc | 0.02 | 0.08 | 0.08 | 0.11 | 0.15 | 0.13 | 0.10 | 0.10 | 0.11 |
| OR>AND | share: abc | 0.01 | 0.01 | 0.01 | 0.01 | 0.01 | 0.03 | 0.02 | 0.02 | 0.02 |
| OR>AND | length of the ab term over the a term | 0.26 | 0.76 | 0.64 | 0.79 | 0.75 | 0.80 | 0.64 | 0.60 | 0.73 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +0.45 | -0.18 | +0.04 | +0.14 | +0.16 | -0.08 | +0.09 | +0.24 | +0.10 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +0.19 | -0.16 | +0.02 | +0.14 | +0.20 | -0.01 | +0.03 | +0.11 | -0.02 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.03 | +0.35 | +0.36 | +0.45 | +0.32 | +0.39 | +0.36 | +0.30 | +0.20 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.07 | +0.55 | +0.53 | +0.66 | +0.64 | +0.58 | +0.61 | +0.66 | +0.59 |
| OR>AND | ab term against c's own term, same group (cosine) | +0.10 | -0.11 | -0.06 | +0.03 | +0.07 | -0.01 | +0.05 | +0.09 | +0.05 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.36 | +0.94 | +0.93 | +0.91 | +0.87 | +0.82 | +0.77 | +0.78 | +0.75 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.15 | 0.11 | 0.11 | 0.17 | 0.20 | 0.26 | 0.23 | 0.21 | 0.28 |
| both | gate-word part: length over the ab term | 1.10 | 0.32 | 0.35 | 0.42 | 0.51 | 0.60 | 0.68 | 0.67 | 0.71 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | +0.03 | -1.08 | -0.61 | -0.14 | -0.29 | +0.09 | +0.25 | +0.49 | +0.47 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | -0.20 | -1.45 | -0.51 | -0.09 | -0.44 | +1.09 | +0.93 | +0.79 | +0.86 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | +0.22 | -2.21 | -1.65 | -0.69 | -0.41 | +0.16 | +0.15 | +0.12 | +0.47 |
| both | a's own term along D: ratio of sums over the pairs of groups | +0.05 | -1.14 | -0.74 | -0.23 | -0.18 | +0.03 | +0.22 | +0.53 | +0.30 |
| both | b's own term along D: ratio of sums over the pairs of groups | -0.11 | -1.50 | -0.48 | -0.08 | -0.35 | +0.81 | +0.78 | +0.77 | +0.60 |
| both | c's own term along D: ratio of sums over the pairs of groups | +0.21 | -2.10 | -1.42 | -0.56 | -0.22 | +0.19 | +0.13 | +0.15 | +0.27 |
| both | gate-word part of the ac term: mean length over the mean length of D | 0.93 | 0.87 | 0.95 | 0.94 | 0.85 | 0.77 | 0.84 | 0.83 | 0.81 |
| both | gate-word part of the bc term: mean length over the mean length of D | 1.00 | 0.93 | 0.95 | 0.95 | 1.01 | 0.93 | 0.90 | 0.88 | 0.86 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | -0.50 | -0.60 | +0.79 | -0.02 | +0.15 | +0.08 | +0.35 | +0.63 | +0.28 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | -0.38 | -1.39 | -1.01 | -0.53 | +0.06 | -0.08 | +0.25 | +0.21 | +0.32 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | -1.00 | -0.09 | +0.34 | +0.01 | +0.14 | -0.29 | +0.12 | +0.14 | -0.01 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | -0.21 | -1.20 | -0.47 | -0.41 | -0.00 | +0.12 | +0.10 | +0.11 | +0.31 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | -0.13 | -1.70 | -0.16 | +0.05 | -0.09 | +0.57 | +0.50 | +0.43 | +0.56 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | -0.33 | -2.58 | -1.36 | -0.33 | +0.02 | -0.05 | +0.05 | +0.11 | +0.24 |
| both | D: cosine between two pairs of groups on different input lines | -0.01 | +0.13 | +0.08 | +0.27 | +0.11 | +0.25 | +0.22 | +0.23 | +0.22 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.06 | +0.13 | +0.21 | +0.46 | +0.37 | +0.43 | +0.47 | +0.48 | +0.47 |
| both | number of distinct D among the 12 pairs of groups | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |

Token: middle gate's line, newline

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.32 | 0.23 | 0.22 | 0.19 | 0.19 | 0.21 | 0.24 | 0.23 | 0.24 |
| AND>OR | share: b | 0.32 | 0.20 | 0.19 | 0.17 | 0.20 | 0.23 | 0.24 | 0.25 | 0.27 |
| AND>OR | share: c | 0.32 | 0.29 | 0.26 | 0.21 | 0.20 | 0.19 | 0.19 | 0.20 | 0.21 |
| AND>OR | share: ab | 0.01 | 0.09 | 0.11 | 0.14 | 0.13 | 0.12 | 0.11 | 0.11 | 0.10 |
| AND>OR | share: ac | 0.01 | 0.09 | 0.11 | 0.14 | 0.13 | 0.11 | 0.09 | 0.09 | 0.08 |
| AND>OR | share: bc | 0.01 | 0.08 | 0.10 | 0.13 | 0.13 | 0.11 | 0.10 | 0.10 | 0.08 |
| AND>OR | share: abc | 0.01 | 0.01 | 0.01 | 0.01 | 0.02 | 0.03 | 0.02 | 0.02 | 0.02 |
| AND>OR | length of the ab term over the a term | 0.26 | 0.65 | 0.72 | 0.90 | 0.73 | 0.73 | 0.64 | 0.63 | 0.63 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | -0.73 | -0.05 | -0.04 | -0.12 | -0.48 | -0.03 | +0.02 | +0.04 | +0.34 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -0.92 | -0.05 | -0.03 | -0.10 | -0.49 | +0.00 | +0.10 | +0.10 | +0.42 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.21 | +0.24 | +0.35 | +0.38 | +0.29 | +0.37 | +0.35 | +0.28 | +0.33 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.35 | +0.86 | +0.88 | +0.92 | +0.87 | +0.86 | +0.86 | +0.86 | +0.83 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.16 | -0.01 | -0.02 | +0.08 | +0.06 | +0.05 | +0.02 | -0.02 | -0.13 |
| OR>AND | share: a | 0.33 | 0.24 | 0.22 | 0.20 | 0.20 | 0.23 | 0.25 | 0.24 | 0.26 |
| OR>AND | share: b | 0.31 | 0.20 | 0.19 | 0.17 | 0.20 | 0.21 | 0.23 | 0.25 | 0.27 |
| OR>AND | share: c | 0.32 | 0.29 | 0.26 | 0.22 | 0.21 | 0.21 | 0.22 | 0.23 | 0.24 |
| OR>AND | share: ab | 0.01 | 0.09 | 0.11 | 0.14 | 0.13 | 0.12 | 0.10 | 0.09 | 0.08 |
| OR>AND | share: ac | 0.01 | 0.08 | 0.10 | 0.13 | 0.12 | 0.10 | 0.09 | 0.08 | 0.06 |
| OR>AND | share: bc | 0.01 | 0.08 | 0.10 | 0.13 | 0.13 | 0.12 | 0.10 | 0.09 | 0.07 |
| OR>AND | share: abc | 0.01 | 0.01 | 0.01 | 0.01 | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 |
| OR>AND | length of the ab term over the a term | 0.25 | 0.64 | 0.72 | 0.89 | 0.69 | 0.65 | 0.56 | 0.56 | 0.63 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +0.42 | +0.08 | +0.07 | +0.16 | +0.49 | +0.18 | +0.36 | +0.27 | +0.09 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +0.33 | +0.09 | +0.04 | +0.12 | +0.47 | +0.20 | +0.31 | +0.16 | -0.01 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.15 | +0.24 | +0.38 | +0.42 | +0.29 | +0.38 | +0.35 | +0.30 | +0.31 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.30 | +0.87 | +0.91 | +0.92 | +0.91 | +0.89 | +0.90 | +0.89 | +0.80 |
| OR>AND | ab term against c's own term, same group (cosine) | +0.10 | -0.08 | -0.07 | +0.02 | +0.05 | +0.03 | +0.06 | -0.02 | -0.16 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.30 | +0.88 | +0.89 | +0.90 | +0.75 | +0.62 | +0.62 | +0.64 | +0.60 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.15 | 0.17 | 0.18 | 0.21 | 0.27 | 0.34 | 0.28 | 0.26 | 0.29 |
| both | gate-word part: length over the ab term | 1.18 | 0.51 | 0.49 | 0.45 | 0.71 | 0.90 | 0.89 | 0.87 | 0.91 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | -0.57 | -0.02 | +0.28 | +0.54 | -0.44 | +0.15 | +0.49 | +0.43 | +0.85 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | -0.94 | -0.23 | +0.06 | +0.30 | -0.65 | +0.17 | +0.57 | +0.37 | +0.75 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | -0.24 | -1.50 | -0.49 | -0.21 | -0.46 | -0.24 | -0.06 | -0.19 | -0.26 |
| both | a's own term along D: ratio of sums over the pairs of groups | -0.63 | -0.00 | +0.36 | +0.55 | -0.42 | +0.13 | +0.43 | +0.39 | +0.90 |
| both | b's own term along D: ratio of sums over the pairs of groups | -0.87 | -0.13 | +0.13 | +0.23 | -0.40 | +0.09 | +0.43 | +0.26 | +0.60 |
| both | c's own term along D: ratio of sums over the pairs of groups | -0.25 | -1.03 | -0.35 | -0.27 | -0.37 | -0.11 | -0.02 | -0.09 | +0.02 |
| both | gate-word part of the ac term: mean length over the mean length of D | 0.98 | 0.94 | 0.95 | 0.95 | 0.84 | 0.88 | 0.85 | 0.87 | 0.89 |
| both | gate-word part of the bc term: mean length over the mean length of D | 0.99 | 0.92 | 0.97 | 0.94 | 0.90 | 0.93 | 0.91 | 0.91 | 0.97 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | -0.42 | +0.31 | +0.43 | +0.58 | -0.64 | -0.08 | +0.18 | +0.06 | +0.58 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | -0.14 | -0.56 | -0.35 | -0.37 | -0.18 | +0.01 | +0.17 | +0.25 | +0.66 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | -0.50 | +0.53 | +0.79 | +0.55 | -0.50 | -0.09 | +0.14 | +0.15 | +0.60 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | +0.37 | -0.75 | -0.45 | -0.26 | -0.37 | -0.09 | -0.01 | +0.05 | +0.46 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | +0.34 | -0.08 | +0.25 | +0.37 | -0.55 | +0.04 | +0.17 | +0.07 | +0.71 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | +0.23 | +0.62 | +0.87 | +0.81 | -0.28 | -0.06 | +0.08 | +0.23 | +0.89 |
| both | D: cosine between two pairs of groups on different input lines | +0.03 | +0.08 | +0.13 | +0.23 | +0.35 | +0.32 | +0.32 | +0.28 | +0.21 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.05 | +0.56 | +0.48 | +0.72 | +0.77 | +0.78 | +0.77 | +0.75 | +0.69 |
| both | number of distinct D among the 12 pairs of groups | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |

Token: last gate line, the token that names the middle gate

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.27 | 0.26 | 0.24 | 0.19 | 0.20 | 0.20 | 0.22 | 0.21 | 0.22 |
| AND>OR | share: b | 0.27 | 0.25 | 0.24 | 0.19 | 0.21 | 0.20 | 0.22 | 0.22 | 0.23 |
| AND>OR | share: c | 0.27 | 0.22 | 0.20 | 0.17 | 0.21 | 0.24 | 0.26 | 0.25 | 0.23 |
| AND>OR | share: ab | 0.04 | 0.08 | 0.10 | 0.15 | 0.13 | 0.11 | 0.10 | 0.10 | 0.10 |
| AND>OR | share: ac | 0.05 | 0.09 | 0.10 | 0.14 | 0.12 | 0.11 | 0.09 | 0.09 | 0.10 |
| AND>OR | share: bc | 0.05 | 0.08 | 0.10 | 0.15 | 0.13 | 0.12 | 0.10 | 0.10 | 0.11 |
| AND>OR | share: abc | 0.05 | 0.02 | 0.02 | 0.02 | 0.01 | 0.02 | 0.02 | 0.02 | 0.02 |
| AND>OR | length of the ab term over the a term | 0.48 | 0.61 | 0.69 | 0.95 | 0.74 | 0.70 | 0.62 | 0.62 | 0.66 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | -0.04 | +0.15 | -0.06 | -0.09 | -0.39 | -0.18 | -0.27 | -0.37 | -0.22 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -0.04 | +0.15 | -0.05 | -0.01 | -0.36 | -0.14 | -0.23 | -0.34 | -0.16 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.03 | +0.13 | +0.33 | +0.31 | +0.32 | +0.33 | +0.29 | +0.25 | +0.24 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.06 | +0.87 | +0.84 | +0.80 | +0.85 | +0.79 | +0.79 | +0.75 | +0.62 |
| AND>OR | ab term against c's own term, same group (cosine) | -0.00 | -0.13 | -0.06 | +0.00 | +0.07 | +0.07 | +0.04 | +0.06 | -0.02 |
| OR>AND | share: a | 0.27 | 0.26 | 0.25 | 0.20 | 0.20 | 0.18 | 0.21 | 0.21 | 0.20 |
| OR>AND | share: b | 0.28 | 0.25 | 0.24 | 0.18 | 0.21 | 0.19 | 0.22 | 0.21 | 0.20 |
| OR>AND | share: c | 0.26 | 0.23 | 0.21 | 0.18 | 0.21 | 0.23 | 0.25 | 0.25 | 0.23 |
| OR>AND | share: ab | 0.05 | 0.08 | 0.09 | 0.14 | 0.12 | 0.13 | 0.10 | 0.10 | 0.12 |
| OR>AND | share: ac | 0.05 | 0.08 | 0.09 | 0.14 | 0.12 | 0.12 | 0.10 | 0.10 | 0.11 |
| OR>AND | share: bc | 0.05 | 0.08 | 0.09 | 0.15 | 0.13 | 0.13 | 0.11 | 0.11 | 0.12 |
| OR>AND | share: abc | 0.04 | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 |
| OR>AND | length of the ab term over the a term | 0.51 | 0.59 | 0.66 | 0.97 | 0.72 | 0.78 | 0.63 | 0.65 | 0.73 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +0.00 | -0.07 | +0.11 | +0.15 | +0.29 | +0.18 | +0.33 | +0.43 | +0.32 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +0.03 | -0.06 | +0.16 | +0.09 | +0.24 | +0.09 | +0.28 | +0.37 | +0.17 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.04 | +0.16 | +0.32 | +0.28 | +0.31 | +0.33 | +0.30 | +0.29 | +0.32 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.08 | +0.84 | +0.83 | +0.83 | +0.85 | +0.80 | +0.78 | +0.74 | +0.63 |
| OR>AND | ab term against c's own term, same group (cosine) | -0.00 | -0.11 | -0.09 | -0.04 | +0.01 | +0.06 | +0.09 | +0.12 | +0.07 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.07 | +0.87 | +0.88 | +0.87 | +0.84 | +0.70 | +0.71 | +0.72 | +0.61 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.37 | 0.17 | 0.17 | 0.26 | 0.21 | 0.31 | 0.25 | 0.24 | 0.33 |
| both | gate-word part: length over the ab term | 1.36 | 0.52 | 0.49 | 0.52 | 0.57 | 0.78 | 0.76 | 0.74 | 0.88 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | -0.01 | +0.31 | -0.37 | +0.07 | -0.72 | +0.06 | +0.04 | +0.10 | +0.34 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | +0.01 | +0.65 | +0.45 | +0.16 | -0.76 | -0.01 | +0.10 | +0.18 | +0.28 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | -0.05 | +0.16 | +0.02 | -0.09 | -0.45 | +0.02 | +0.10 | +0.11 | +0.33 |
| both | a's own term along D: ratio of sums over the pairs of groups | -0.01 | +0.34 | -0.41 | +0.08 | -0.50 | +0.10 | +0.24 | +0.26 | +0.36 |
| both | b's own term along D: ratio of sums over the pairs of groups | +0.01 | +0.68 | +0.43 | +0.13 | -0.57 | +0.01 | +0.26 | +0.24 | +0.28 |
| both | c's own term along D: ratio of sums over the pairs of groups | -0.05 | +0.24 | +0.05 | -0.04 | -0.36 | +0.09 | +0.30 | +0.23 | +0.39 |
| both | gate-word part of the ac term: mean length over the mean length of D | 1.00 | 0.99 | 1.01 | 1.00 | 0.94 | 0.97 | 0.94 | 0.92 | 0.87 |
| both | gate-word part of the bc term: mean length over the mean length of D | 1.02 | 1.00 | 0.99 | 0.98 | 0.96 | 1.01 | 1.00 | 0.96 | 0.91 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | -0.01 | +0.54 | +0.22 | +0.07 | -0.59 | -0.01 | +0.13 | +0.14 | +0.22 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | +0.01 | +0.05 | -0.08 | +0.01 | -0.38 | -0.02 | +0.13 | +0.04 | +0.12 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | +0.03 | +0.37 | -0.04 | +0.20 | -0.73 | -0.13 | -0.01 | -0.14 | +0.12 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | -0.08 | +0.31 | -0.09 | -0.10 | -0.23 | +0.09 | +0.18 | +0.18 | +0.18 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | -0.04 | -0.39 | -0.35 | +0.08 | -0.53 | +0.00 | +0.17 | +0.11 | +0.25 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | +0.01 | +0.37 | -0.09 | +0.15 | -0.59 | -0.02 | +0.20 | +0.10 | +0.23 |
| both | D: cosine between two pairs of groups on different input lines | +0.00 | +0.00 | +0.03 | +0.13 | +0.19 | +0.16 | +0.16 | +0.14 | +0.12 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | -0.01 | +0.24 | +0.13 | +0.37 | +0.68 | +0.68 | +0.63 | +0.56 | +0.48 |
| both | number of distinct D among the 12 pairs of groups | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 |

Token: last gate line, the token that names c

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.31 | 0.19 | 0.21 | 0.20 | 0.19 | 0.12 | 0.15 | 0.18 | 0.16 |
| AND>OR | share: b | 0.41 | 0.20 | 0.23 | 0.20 | 0.19 | 0.12 | 0.16 | 0.19 | 0.17 |
| AND>OR | share: c | 0.14 | 0.28 | 0.26 | 0.25 | 0.27 | 0.48 | 0.44 | 0.37 | 0.39 |
| AND>OR | share: ab | 0.04 | 0.08 | 0.08 | 0.10 | 0.12 | 0.07 | 0.07 | 0.07 | 0.07 |
| AND>OR | share: ac | 0.04 | 0.12 | 0.10 | 0.12 | 0.11 | 0.10 | 0.08 | 0.08 | 0.09 |
| AND>OR | share: bc | 0.03 | 0.12 | 0.10 | 0.12 | 0.11 | 0.10 | 0.08 | 0.09 | 0.09 |
| AND>OR | share: abc | 0.03 | 0.02 | 0.01 | 0.01 | 0.01 | 0.02 | 0.02 | 0.02 | 0.03 |
| AND>OR | length of the ab term over the a term | 0.41 | 0.66 | 0.65 | 0.72 | 0.71 | 0.75 | 0.65 | 0.62 | 0.66 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | -0.26 | +0.02 | -0.03 | -0.07 | -0.38 | -0.15 | -0.19 | -0.23 | -0.12 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -0.21 | +0.01 | -0.06 | -0.05 | -0.37 | -0.13 | -0.22 | -0.24 | -0.13 |
| AND>OR | ab term: cosine, groups with different pairs of lines | -0.03 | +0.10 | +0.24 | +0.30 | +0.29 | +0.27 | +0.20 | +0.17 | +0.16 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.28 | +0.87 | +0.83 | +0.78 | +0.84 | +0.78 | +0.73 | +0.70 | +0.60 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.02 | -0.12 | -0.04 | +0.07 | +0.11 | +0.14 | +0.09 | +0.08 | +0.09 |
| OR>AND | share: a | 0.31 | 0.18 | 0.22 | 0.20 | 0.20 | 0.11 | 0.16 | 0.17 | 0.15 |
| OR>AND | share: b | 0.41 | 0.19 | 0.22 | 0.19 | 0.19 | 0.12 | 0.16 | 0.18 | 0.15 |
| OR>AND | share: c | 0.14 | 0.29 | 0.26 | 0.26 | 0.26 | 0.47 | 0.42 | 0.36 | 0.38 |
| OR>AND | share: ab | 0.04 | 0.08 | 0.08 | 0.10 | 0.11 | 0.07 | 0.07 | 0.07 | 0.08 |
| OR>AND | share: ac | 0.03 | 0.12 | 0.10 | 0.12 | 0.11 | 0.11 | 0.09 | 0.09 | 0.10 |
| OR>AND | share: bc | 0.03 | 0.12 | 0.10 | 0.12 | 0.11 | 0.11 | 0.09 | 0.10 | 0.11 |
| OR>AND | share: abc | 0.03 | 0.02 | 0.01 | 0.01 | 0.01 | 0.02 | 0.02 | 0.02 | 0.02 |
| OR>AND | length of the ab term over the a term | 0.41 | 0.66 | 0.63 | 0.72 | 0.67 | 0.78 | 0.65 | 0.64 | 0.72 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +0.17 | +0.03 | +0.08 | +0.13 | +0.37 | +0.20 | +0.23 | +0.31 | +0.25 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +0.22 | +0.04 | +0.07 | +0.11 | +0.34 | +0.17 | +0.19 | +0.27 | +0.21 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.04 | +0.11 | +0.26 | +0.27 | +0.25 | +0.25 | +0.25 | +0.25 | +0.25 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.26 | +0.86 | +0.83 | +0.78 | +0.84 | +0.81 | +0.76 | +0.73 | +0.63 |
| OR>AND | ab term against c's own term, same group (cosine) | -0.00 | -0.11 | -0.04 | +0.07 | +0.08 | +0.14 | +0.11 | +0.08 | +0.08 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.25 | +0.92 | +0.89 | +0.87 | +0.87 | +0.81 | +0.78 | +0.74 | +0.67 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.25 | 0.14 | 0.15 | 0.18 | 0.18 | 0.24 | 0.22 | 0.23 | 0.30 |
| both | gate-word part: length over the ab term | 1.18 | 0.42 | 0.46 | 0.51 | 0.52 | 0.61 | 0.67 | 0.72 | 0.82 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | -0.09 | -0.01 | +0.09 | +0.12 | -0.05 | +0.18 | +0.26 | +0.62 | +0.58 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | +0.07 | +0.17 | +0.03 | +0.11 | -0.15 | +0.11 | +0.08 | +0.48 | +0.50 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | -0.09 | +0.15 | +0.11 | +0.03 | -0.39 | -0.02 | +0.07 | -0.05 | -0.07 |
| both | a's own term along D: ratio of sums over the pairs of groups | -0.13 | -0.03 | +0.08 | +0.09 | -0.32 | +0.02 | +0.19 | +0.56 | +0.59 |
| both | b's own term along D: ratio of sums over the pairs of groups | +0.05 | +0.08 | +0.04 | +0.06 | -0.36 | +0.03 | +0.13 | +0.44 | +0.44 |
| both | c's own term along D: ratio of sums over the pairs of groups | -0.11 | +0.23 | +0.16 | +0.01 | -0.55 | -0.03 | +0.09 | +0.04 | +0.01 |
| both | gate-word part of the ac term: mean length over the mean length of D | 0.98 | 1.05 | 1.04 | 1.10 | 0.95 | 1.09 | 1.06 | 1.00 | 1.02 |
| both | gate-word part of the bc term: mean length over the mean length of D | 0.97 | 1.05 | 1.05 | 1.07 | 1.02 | 1.15 | 1.14 | 1.05 | 1.06 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | -0.11 | +0.10 | -0.11 | +0.13 | -0.29 | -0.01 | +0.29 | +0.57 | +0.52 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | -0.08 | +0.53 | +0.00 | +0.21 | -0.30 | -0.10 | +0.05 | +0.24 | +0.37 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | -0.10 | -0.74 | -0.47 | +0.08 | -0.51 | -0.30 | -0.16 | -0.10 | +0.07 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | -0.09 | +0.27 | -0.14 | +0.20 | -0.09 | +0.05 | +0.18 | +0.42 | +0.42 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | -0.07 | +0.24 | +0.27 | +0.32 | -0.23 | -0.03 | +0.24 | +0.41 | +0.39 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | -0.03 | -0.70 | -0.29 | +0.09 | -0.28 | -0.09 | +0.07 | +0.10 | +0.12 |
| both | D: cosine between two pairs of groups on different input lines | +0.00 | +0.00 | +0.01 | +0.07 | +0.15 | +0.14 | +0.13 | +0.19 | +0.22 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.02 | +0.16 | +0.14 | +0.33 | +0.60 | +0.56 | +0.52 | +0.52 | +0.47 |
| both | number of distinct D among the 12 pairs of groups | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 |

Token: last gate line, newline

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.26 | 0.25 | 0.25 | 0.20 | 0.22 | 0.21 | 0.21 | 0.22 | 0.26 |
| AND>OR | share: b | 0.28 | 0.26 | 0.25 | 0.21 | 0.22 | 0.20 | 0.22 | 0.24 | 0.31 |
| AND>OR | share: c | 0.28 | 0.23 | 0.23 | 0.20 | 0.23 | 0.25 | 0.27 | 0.27 | 0.29 |
| AND>OR | share: ab | 0.04 | 0.08 | 0.09 | 0.12 | 0.12 | 0.12 | 0.10 | 0.08 | 0.04 |
| AND>OR | share: ac | 0.04 | 0.08 | 0.09 | 0.13 | 0.09 | 0.10 | 0.09 | 0.09 | 0.04 |
| AND>OR | share: bc | 0.04 | 0.08 | 0.09 | 0.13 | 0.10 | 0.10 | 0.09 | 0.09 | 0.05 |
| AND>OR | share: abc | 0.05 | 0.02 | 0.02 | 0.01 | 0.01 | 0.02 | 0.02 | 0.01 | 0.01 |
| AND>OR | length of the ab term over the a term | 0.44 | 0.59 | 0.62 | 0.79 | 0.65 | 0.66 | 0.61 | 0.56 | 0.48 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | -0.07 | -0.10 | -0.14 | -0.11 | -0.49 | -0.32 | -0.42 | -0.52 | -0.74 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -0.15 | -0.12 | -0.14 | -0.10 | -0.48 | -0.26 | -0.33 | -0.42 | -0.57 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.09 | +0.26 | +0.34 | +0.47 | +0.35 | +0.39 | +0.32 | +0.27 | +0.11 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.08 | +0.84 | +0.83 | +0.89 | +0.88 | +0.83 | +0.84 | +0.78 | +0.75 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.05 | -0.02 | -0.02 | -0.05 | +0.05 | +0.03 | +0.00 | +0.01 | +0.04 |
| OR>AND | share: a | 0.27 | 0.25 | 0.25 | 0.20 | 0.22 | 0.19 | 0.22 | 0.23 | 0.26 |
| OR>AND | share: b | 0.27 | 0.25 | 0.25 | 0.20 | 0.22 | 0.19 | 0.22 | 0.24 | 0.28 |
| OR>AND | share: c | 0.28 | 0.23 | 0.22 | 0.20 | 0.23 | 0.27 | 0.30 | 0.29 | 0.29 |
| OR>AND | share: ab | 0.04 | 0.08 | 0.08 | 0.13 | 0.11 | 0.10 | 0.09 | 0.07 | 0.05 |
| OR>AND | share: ac | 0.04 | 0.08 | 0.09 | 0.13 | 0.10 | 0.10 | 0.08 | 0.07 | 0.05 |
| OR>AND | share: bc | 0.04 | 0.08 | 0.08 | 0.13 | 0.11 | 0.12 | 0.09 | 0.09 | 0.06 |
| OR>AND | share: abc | 0.04 | 0.02 | 0.02 | 0.01 | 0.01 | 0.02 | 0.01 | 0.01 | 0.01 |
| OR>AND | length of the ab term over the a term | 0.44 | 0.60 | 0.61 | 0.81 | 0.66 | 0.67 | 0.58 | 0.53 | 0.50 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | -0.02 | +0.10 | +0.06 | +0.13 | +0.42 | +0.41 | +0.60 | +0.67 | +0.92 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | -0.00 | +0.12 | +0.11 | +0.09 | +0.39 | +0.35 | +0.53 | +0.61 | +0.96 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.05 | +0.22 | +0.27 | +0.47 | +0.39 | +0.43 | +0.35 | +0.20 | +0.04 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.05 | +0.82 | +0.82 | +0.90 | +0.91 | +0.90 | +0.90 | +0.89 | +0.86 |
| OR>AND | ab term against c's own term, same group (cosine) | +0.01 | -0.03 | -0.08 | -0.07 | +0.02 | +0.11 | +0.09 | +0.06 | +0.17 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.02 | +0.85 | +0.82 | +0.87 | +0.79 | +0.69 | +0.71 | +0.69 | +0.66 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.33 | 0.17 | 0.19 | 0.21 | 0.23 | 0.30 | 0.25 | 0.23 | 0.21 |
| both | gate-word part: length over the ab term | 1.40 | 0.57 | 0.60 | 0.52 | 0.66 | 0.82 | 0.79 | 0.81 | 0.83 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | -0.10 | -0.37 | -0.37 | +0.30 | -0.29 | -0.05 | +0.14 | +0.17 | +1.06 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | -0.13 | -0.30 | -0.42 | +0.24 | -0.35 | -0.09 | +0.10 | +0.06 | +1.54 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | -0.11 | -0.11 | -0.33 | +0.13 | +0.14 | +0.07 | +0.28 | +0.14 | +1.24 |
| both | a's own term along D: ratio of sums over the pairs of groups | -0.07 | -0.41 | -0.41 | +0.29 | -0.28 | -0.15 | -0.05 | -0.11 | +1.40 |
| both | b's own term along D: ratio of sums over the pairs of groups | -0.13 | -0.38 | -0.48 | +0.21 | -0.30 | -0.17 | -0.03 | +0.23 | +1.26 |
| both | c's own term along D: ratio of sums over the pairs of groups | -0.09 | -0.07 | -0.31 | +0.12 | -0.10 | +0.07 | +0.15 | +0.14 | +0.69 |
| both | gate-word part of the ac term: mean length over the mean length of D | 0.96 | 1.08 | 1.15 | 1.04 | 0.82 | 0.82 | 0.87 | 1.02 | 1.08 |
| both | gate-word part of the bc term: mean length over the mean length of D | 0.94 | 1.08 | 1.07 | 1.05 | 0.89 | 0.84 | 0.90 | 1.02 | 1.22 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | -0.02 | +0.04 | -0.15 | +0.26 | -0.50 | -0.19 | +0.07 | +0.25 | +1.40 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | -0.03 | +0.03 | +0.17 | +0.22 | -0.12 | -0.18 | -0.03 | +0.38 | +0.30 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | +0.01 | -0.22 | -0.13 | +0.33 | -0.58 | -0.26 | -0.00 | +0.72 | +1.92 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | +0.16 | +0.38 | +0.09 | +0.15 | -0.22 | -0.19 | -0.04 | +0.04 | -0.40 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | +0.26 | -0.39 | -0.38 | +0.21 | -0.41 | -0.21 | +0.04 | +0.44 | +0.96 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | +0.35 | -0.14 | -0.07 | +0.55 | -0.54 | -0.25 | +0.19 | +0.78 | +2.19 |
| both | D: cosine between two pairs of groups on different input lines | +0.03 | +0.07 | +0.09 | +0.23 | +0.22 | +0.26 | +0.22 | +0.15 | +0.17 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | -0.02 | +0.24 | +0.28 | +0.54 | +0.74 | +0.68 | +0.68 | +0.58 | +0.51 |
| both | number of distinct D among the 12 pairs of groups | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 |

Token: last prompt token

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.31 | 0.23 | 0.22 | 0.22 | 0.20 | 0.22 | 0.23 | 0.23 | 0.20 |
| AND>OR | share: b | 0.31 | 0.23 | 0.22 | 0.22 | 0.21 | 0.22 | 0.23 | 0.24 | 0.22 |
| AND>OR | share: c | 0.31 | 0.23 | 0.23 | 0.23 | 0.21 | 0.21 | 0.25 | 0.26 | 0.23 |
| AND>OR | share: ab | 0.02 | 0.09 | 0.10 | 0.10 | 0.12 | 0.12 | 0.09 | 0.08 | 0.09 |
| AND>OR | share: ac | 0.02 | 0.10 | 0.10 | 0.10 | 0.11 | 0.10 | 0.08 | 0.07 | 0.09 |
| AND>OR | share: bc | 0.02 | 0.10 | 0.10 | 0.10 | 0.12 | 0.11 | 0.08 | 0.07 | 0.10 |
| AND>OR | share: abc | 0.01 | 0.02 | 0.03 | 0.03 | 0.03 | 0.04 | 0.05 | 0.05 | 0.05 |
| AND>OR | length of the ab term over the a term | 0.24 | 0.64 | 0.66 | 0.71 | 0.76 | 0.74 | 0.69 | 0.69 | 0.82 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | -2.42 | -0.12 | -0.21 | -0.25 | -0.64 | -0.34 | -0.30 | -0.14 | +0.06 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -2.41 | -0.13 | -0.19 | -0.23 | -0.66 | -0.33 | -0.22 | -0.05 | +0.11 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.46 | +0.15 | +0.04 | +0.00 | +0.21 | +0.23 | +0.23 | +0.16 | +0.36 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.53 | +0.97 | +0.95 | +0.97 | +0.95 | +0.90 | +0.91 | +0.91 | +0.92 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.58 | -0.10 | -0.10 | -0.01 | +0.17 | +0.07 | +0.02 | -0.11 | -0.23 |
| OR>AND | share: a | 0.31 | 0.22 | 0.20 | 0.21 | 0.19 | 0.19 | 0.19 | 0.19 | 0.16 |
| OR>AND | share: b | 0.31 | 0.22 | 0.20 | 0.21 | 0.20 | 0.19 | 0.17 | 0.16 | 0.14 |
| OR>AND | share: c | 0.31 | 0.22 | 0.21 | 0.22 | 0.20 | 0.21 | 0.25 | 0.28 | 0.24 |
| OR>AND | share: ab | 0.02 | 0.11 | 0.12 | 0.11 | 0.12 | 0.12 | 0.11 | 0.10 | 0.13 |
| OR>AND | share: ac | 0.02 | 0.11 | 0.12 | 0.11 | 0.12 | 0.13 | 0.12 | 0.12 | 0.15 |
| OR>AND | share: bc | 0.02 | 0.11 | 0.12 | 0.12 | 0.13 | 0.13 | 0.12 | 0.12 | 0.15 |
| OR>AND | share: abc | 0.01 | 0.02 | 0.03 | 0.03 | 0.04 | 0.03 | 0.04 | 0.04 | 0.04 |
| OR>AND | length of the ab term over the a term | 0.24 | 0.69 | 0.75 | 0.74 | 0.74 | 0.81 | 0.81 | 0.83 | 1.02 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +2.55 | +0.07 | +0.18 | +0.15 | +0.55 | +0.42 | +0.40 | +0.30 | +0.23 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +2.53 | +0.07 | +0.17 | +0.17 | +0.57 | +0.47 | +0.45 | +0.35 | +0.32 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.45 | +0.05 | -0.10 | -0.08 | +0.16 | +0.10 | +0.14 | +0.18 | +0.38 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.50 | +0.98 | +0.96 | +0.98 | +0.96 | +0.92 | +0.90 | +0.90 | +0.90 |
| OR>AND | ab term against c's own term, same group (cosine) | +0.59 | -0.09 | -0.05 | -0.03 | +0.07 | +0.06 | +0.11 | +0.05 | -0.00 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.48 | +0.95 | +0.92 | +0.94 | +0.73 | +0.63 | +0.66 | +0.62 | +0.69 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.12 | 0.11 | 0.16 | 0.14 | 0.30 | 0.37 | 0.34 | 0.37 | 0.41 |
| both | gate-word part: length over the ab term | 1.01 | 0.32 | 0.45 | 0.38 | 0.74 | 0.87 | 0.83 | 0.91 | 0.83 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | +0.17 | +0.04 | +0.41 | -0.01 | -1.29 | -0.58 | -0.20 | -0.32 | -0.18 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | +0.17 | +0.01 | +0.36 | +0.02 | -1.38 | -0.56 | -0.03 | -0.06 | +0.05 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | +0.07 | -0.58 | +0.09 | -0.95 | -1.37 | -0.66 | -0.14 | +0.32 | +0.24 |
| both | a's own term along D: ratio of sums over the pairs of groups | +0.19 | +0.08 | +0.29 | -0.22 | -1.00 | -0.55 | -0.11 | -0.17 | -0.12 |
| both | b's own term along D: ratio of sums over the pairs of groups | +0.19 | -0.11 | +0.24 | -0.18 | -1.04 | -0.56 | +0.10 | +0.07 | +0.12 |
| both | c's own term along D: ratio of sums over the pairs of groups | +0.11 | -0.49 | -0.05 | -1.35 | -1.40 | -0.79 | +0.02 | +0.60 | +0.39 |
| both | gate-word part of the ac term: mean length over the mean length of D | 0.99 | 1.01 | 0.98 | 1.00 | 1.00 | 1.00 | 1.05 | 1.09 | 1.10 |
| both | gate-word part of the bc term: mean length over the mean length of D | 0.99 | 0.99 | 0.99 | 0.99 | 0.98 | 0.97 | 0.99 | 1.02 | 1.03 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | -0.17 | +0.18 | +0.38 | -0.18 | -0.89 | -0.58 | -0.43 | -0.63 | -0.54 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | -0.03 | -0.58 | -0.11 | -1.57 | -1.26 | -0.95 | -0.61 | -0.34 | -0.46 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | -0.04 | +0.34 | +0.38 | -0.43 | -0.96 | -0.74 | -0.72 | -1.05 | -0.86 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | +0.14 | -0.40 | +0.00 | -1.33 | -1.31 | -0.89 | -0.50 | -0.15 | -0.17 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | +0.25 | +0.05 | +0.42 | -0.01 | -0.98 | -0.62 | -0.40 | -0.49 | -0.52 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | +0.26 | +0.31 | +0.57 | +0.01 | -1.02 | -0.69 | -0.42 | -0.63 | -0.36 |
| both | D: cosine between two pairs of groups on different input lines | -0.02 | -0.07 | -0.19 | -0.14 | +0.16 | +0.22 | +0.07 | +0.10 | +0.05 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.07 | +0.53 | +0.56 | +0.82 | +0.83 | +0.78 | +0.77 | +0.80 | +0.77 |
| both | number of distinct D among the 12 pairs of groups | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 |

The pair term with AND and with OR as the middle gate on the same lines, over every layer of a range and the three tokens (end of the middle gate's line, the token that names the middle gate, last prompt token): range of the cosine between the two terms, and of the length of the gate-word part over the length of the term.

| layers | cosine between the AND and the OR version | gate-word part: length over the ab term |
|---|---|---|
| 8 to 16 | +0.85 to +0.95 | 0.32 to 0.57 |
| 24 to 35 | +0.59 to +0.74 | 0.72 to 0.94 |

Single-input terms compared between two groups whose middle gate lines differ (cosine): the same input line in the same role, as a against as b, and as an operand of the middle gate against as c; another input line in the same role, and across roles.

Token: middle gate's line, newline

| form | terms compared | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | same input line, same role | 0.90 | 0.80 | 0.84 | 0.86 | 0.92 | 0.88 | 0.92 | 0.93 | 0.93 |
| AND>OR | same input line, a against b | 0.87 | 0.83 | 0.84 | 0.87 | 0.90 | 0.87 | 0.90 | 0.92 | 0.91 |
| AND>OR | same input line, operand of the middle gate against c | 0.88 | 0.78 | 0.82 | 0.86 | 0.88 | 0.80 | 0.87 | 0.89 | 0.90 |
| AND>OR | another input line, same role (a or b) | 0.67 | 0.09 | 0.14 | 0.36 | 0.33 | 0.25 | 0.31 | 0.35 | 0.51 |
| AND>OR | another input line, a against b | 0.68 | 0.09 | 0.14 | 0.36 | 0.34 | 0.27 | 0.33 | 0.36 | 0.51 |
| AND>OR | another input line, c against c | 0.68 | 0.06 | 0.10 | 0.31 | 0.35 | 0.25 | 0.26 | 0.33 | 0.47 |
| AND>OR | another input line, operand of the middle gate against c | 0.68 | 0.09 | 0.13 | 0.33 | 0.34 | 0.22 | 0.27 | 0.32 | 0.48 |
| OR>AND | same input line, same role | 0.89 | 0.80 | 0.83 | 0.84 | 0.94 | 0.93 | 0.95 | 0.96 | 0.92 |
| OR>AND | same input line, a against b | 0.87 | 0.82 | 0.84 | 0.86 | 0.93 | 0.91 | 0.93 | 0.94 | 0.88 |
| OR>AND | same input line, operand of the middle gate against c | 0.87 | 0.78 | 0.82 | 0.84 | 0.91 | 0.87 | 0.90 | 0.92 | 0.87 |
| OR>AND | another input line, same role (a or b) | 0.66 | -0.01 | 0.05 | 0.28 | 0.43 | 0.43 | 0.38 | 0.32 | 0.23 |
| OR>AND | another input line, a against b | 0.66 | -0.01 | 0.06 | 0.28 | 0.43 | 0.42 | 0.38 | 0.31 | 0.23 |
| OR>AND | another input line, c against c | 0.66 | -0.03 | 0.01 | 0.22 | 0.42 | 0.40 | 0.37 | 0.38 | 0.34 |
| OR>AND | another input line, operand of the middle gate against c | 0.66 | -0.01 | 0.03 | 0.25 | 0.42 | 0.39 | 0.36 | 0.34 | 0.26 |

Token: last gate line, the token that names the middle gate

| form | terms compared | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | same input line, same role | 0.61 | 0.67 | 0.70 | 0.65 | 0.91 | 0.82 | 0.84 | 0.82 | 0.67 |
| AND>OR | same input line, a against b | 0.61 | 0.67 | 0.70 | 0.65 | 0.91 | 0.82 | 0.84 | 0.82 | 0.67 |
| AND>OR | same input line, operand of the middle gate against c | 0.61 | 0.68 | 0.70 | 0.65 | 0.90 | 0.77 | 0.81 | 0.79 | 0.63 |
| AND>OR | another input line, same role (a or b) | 0.34 | 0.27 | 0.26 | 0.19 | 0.45 | 0.45 | 0.47 | 0.46 | 0.37 |
| AND>OR | another input line, a against b | 0.34 | 0.27 | 0.25 | 0.19 | 0.45 | 0.45 | 0.47 | 0.45 | 0.36 |
| AND>OR | another input line, c against c | 0.35 | 0.34 | 0.28 | 0.20 | 0.47 | 0.45 | 0.48 | 0.47 | 0.35 |
| AND>OR | another input line, operand of the middle gate against c | 0.34 | 0.32 | 0.27 | 0.20 | 0.46 | 0.43 | 0.46 | 0.45 | 0.34 |
| OR>AND | same input line, same role | 0.62 | 0.75 | 0.78 | 0.68 | 0.92 | 0.83 | 0.85 | 0.83 | 0.67 |
| OR>AND | same input line, a against b | 0.61 | 0.77 | 0.79 | 0.69 | 0.92 | 0.83 | 0.84 | 0.82 | 0.65 |
| OR>AND | same input line, operand of the middle gate against c | 0.62 | 0.75 | 0.77 | 0.68 | 0.91 | 0.78 | 0.81 | 0.80 | 0.62 |
| OR>AND | another input line, same role (a or b) | 0.36 | 0.21 | 0.23 | 0.16 | 0.46 | 0.43 | 0.43 | 0.43 | 0.35 |
| OR>AND | another input line, a against b | 0.36 | 0.20 | 0.23 | 0.15 | 0.46 | 0.43 | 0.43 | 0.43 | 0.34 |
| OR>AND | another input line, c against c | 0.35 | 0.28 | 0.27 | 0.18 | 0.48 | 0.47 | 0.47 | 0.49 | 0.39 |
| OR>AND | another input line, operand of the middle gate against c | 0.35 | 0.25 | 0.26 | 0.18 | 0.47 | 0.42 | 0.43 | 0.44 | 0.34 |

Token: last prompt token

| form | terms compared | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | same input line, same role | 0.95 | 0.98 | 0.97 | 0.98 | 0.96 | 0.91 | 0.94 | 0.94 | 0.93 |
| AND>OR | same input line, a against b | 0.96 | 0.98 | 0.97 | 0.98 | 0.96 | 0.92 | 0.94 | 0.95 | 0.93 |
| AND>OR | same input line, operand of the middle gate against c | 0.95 | 0.98 | 0.96 | 0.97 | 0.96 | 0.89 | 0.92 | 0.93 | 0.92 |
| AND>OR | another input line, same role (a or b) | 0.87 | 0.24 | 0.40 | 0.80 | 0.66 | 0.61 | 0.59 | 0.71 | 0.66 |
| AND>OR | another input line, a against b | 0.87 | 0.24 | 0.40 | 0.79 | 0.66 | 0.60 | 0.58 | 0.70 | 0.65 |
| AND>OR | another input line, c against c | 0.87 | 0.25 | 0.39 | 0.81 | 0.69 | 0.63 | 0.63 | 0.75 | 0.70 |
| AND>OR | another input line, operand of the middle gate against c | 0.87 | 0.25 | 0.40 | 0.80 | 0.68 | 0.61 | 0.61 | 0.72 | 0.68 |
| OR>AND | same input line, same role | 0.96 | 0.98 | 0.97 | 0.98 | 0.97 | 0.95 | 0.92 | 0.90 | 0.86 |
| OR>AND | same input line, a against b | 0.96 | 0.98 | 0.97 | 0.98 | 0.97 | 0.95 | 0.92 | 0.89 | 0.85 |
| OR>AND | same input line, operand of the middle gate against c | 0.95 | 0.98 | 0.96 | 0.98 | 0.97 | 0.94 | 0.89 | 0.87 | 0.82 |
| OR>AND | another input line, same role (a or b) | 0.88 | 0.23 | 0.48 | 0.81 | 0.68 | 0.67 | 0.50 | 0.48 | 0.43 |
| OR>AND | another input line, a against b | 0.88 | 0.23 | 0.49 | 0.81 | 0.68 | 0.67 | 0.49 | 0.47 | 0.42 |
| OR>AND | another input line, c against c | 0.86 | 0.23 | 0.48 | 0.83 | 0.70 | 0.71 | 0.58 | 0.65 | 0.63 |
| OR>AND | another input line, operand of the middle gate against c | 0.87 | 0.23 | 0.48 | 0.82 | 0.69 | 0.69 | 0.52 | 0.55 | 0.50 |

### Pretrained LM: two-level circuits out = G2(mid, c), mid = G1(a, b), every prompt, unedited (lm_depth2_phi4mini.json; 192 prompts; solved examples drawn with seed 7)

accuracy (a tie counts one half): 0.77; by form: AND>OR 0.76, OR>AND 0.78; prompts with a logit difference of exactly 0: 4; mean |logit difference| 1.45

Mean logit difference by cell (value of the middle gate, value of c), with the share of prompts answered correctly

| form (middle gate > last gate) | last gate | mid=0, c=0 | mid=0, c=1 | mid=1, c=0 | mid=1, c=1 | interaction: (1,1) - (1,0) - (0,1) + (0,0) |
|---|---|---|---|---|---|---|
| AND>OR | OR | -0.28 (n=36, answer 0, right 0.36) | +1.87 (n=36, answer 1, right 1.00) | +1.58 (n=12, answer 1, right 1.00) | +2.02 (n=12, answer 1, right 1.00) | -1.72 |
| OR>AND | AND | -2.54 (n=12, answer 0, right 1.00) | -1.08 (n=12, answer 0, right 1.00) | -1.62 (n=36, answer 0, right 1.00) | +0.01 (n=36, answer 1, right 0.42) | +0.17 |

Mean logit difference by the three inputs in their roles (a, b: operands of the middle gate; c: the other operand of the last gate); the circuit's answer in brackets

| form | a=0, b=0, c=0 | a=0, b=0, c=1 | a=0, b=1, c=0 | a=0, b=1, c=1 | a=1, b=0, c=0 | a=1, b=0, c=1 | a=1, b=1, c=0 | a=1, b=1, c=1 |
|---|---|---|---|---|---|---|---|---|
| AND>OR | -2.17 (0; right 1.00) | +1.94 (1; right 1.00) | +0.69 (0; right 0.04) | +1.85 (1; right 1.00) | +0.62 (0; right 0.04) | +1.81 (1; right 1.00) | +1.58 (1; right 1.00) | +2.02 (1; right 1.00) |
| OR>AND | -2.54 (0; right 1.00) | -1.08 (0; right 1.00) | -1.71 (0; right 1.00) | -0.50 (1; right 0.12) | -1.58 (0; right 1.00) | -0.42 (1; right 0.12) | -1.58 (0; right 1.00) | +0.94 (1; right 1.00) |

The logit difference as an exact sum of one term per non-empty subset of the three inputs (the coefficient is multiplied by -1 for every input of the subset that is 1, so a negative coefficient of a single input means that the input being 1 raises the logit difference). Mean and standard deviation of each coefficient over the 12 groups of a form (a group: the lines of a and b in their order, and the slot of the middle gate in the last gate line), the same coefficient for the circuit's own answer, and the shares of the variance

| form |  | a | b | c | ab | ac | bc | abc |
|---|---|---|---|---|---|---|---|---|
| AND>OR | model: coefficient | -0.47 ± 0.13 | -0.49 ± 0.12 | -0.86 ± 0.13 | -0.20 ± 0.08 | -0.46 ± 0.13 | -0.46 ± 0.14 | -0.27 ± 0.13 |
| AND>OR | circuit's answer: coefficient | -0.125 | -0.125 | -0.375 | +0.125 | -0.125 | -0.125 | +0.125 |
| AND>OR | model: share of variance | 0.13 | 0.14 | 0.41 | 0.02 | 0.12 | 0.13 | 0.05 |
| AND>OR | circuit's answer: share of variance | 0.067 | 0.067 | 0.600 | 0.067 | 0.067 | 0.067 | 0.067 |
| OR>AND | model: coefficient | -0.40 ± 0.13 | -0.35 ± 0.17 | -0.79 ± 0.10 | -0.01 ± 0.12 | +0.13 ± 0.13 | +0.14 ± 0.13 | -0.20 ± 0.07 |
| OR>AND | circuit's answer: coefficient | -0.125 | -0.125 | -0.375 | -0.125 | +0.125 | +0.125 | +0.125 |
| OR>AND | model: share of variance | 0.16 | 0.14 | 0.59 | 0.01 | 0.03 | 0.03 | 0.04 |
| OR>AND | circuit's answer: share of variance | 0.067 | 0.067 | 0.600 | 0.067 | 0.067 | 0.067 | 0.067 |

| form | model: share of variance in the three single inputs | circuit's answer: the same | cosine between the model's seven coefficients and the circuit's (mean over groups) | share of a group's variance that a multiple of the circuit's answer explains (mean over groups) |
|---|---|---|---|---|
| AND>OR | 0.68 | 0.73 | +0.77 | 0.60 |
| OR>AND | 0.88 | 0.73 | +0.79 | 0.63 |

The part of the pair term of a and b that depends on the gate words: its coefficient with AND as the middle gate minus its coefficient with OR on the same lines (mean over the 12 pairs of groups), next to the single-input coefficients summed over the two forms (with the sign reversed, so that all are positive for the circuit).

|  | gate-word part of the pair term | a's terms | b's terms | c's terms | pair part over a's | over b's | over c's |
|---|---|---|---|---|---|---|---|
| model | -0.193 ± 0.12 | +0.865 | +0.839 | +1.656 | -0.22 | -0.23 | -0.12 |
| circuit | +0.250 | +0.250 | +0.250 | +0.750 | 1.00 | 1.00 | 0.33 |

Over the 12 pairs of groups, the gate-word part of the model's pair term is positive (the circuit's sign) in 1; its mean over its standard error, with the 12 pairs of groups taken as independent, is -5.4. The mean term moves the way the circuit's does in 12 of the 12 pairs.

The gate-word part of the pair term by pair of groups. The 12 pairs of groups are 3 pairs of input lines x 2 orders of the two lines x 2 slots of the middle gate in the last gate's line. Last column: the move of the mean term for the same pair of lines.

| the middle gate reads | lines in this order, slot 0 | slot 1 | in the other order, slot 0 | slot 1 | mean of the four | move of the mean term |
|---|---|---|---|---|---|---|
| var1 and var2 | -0.219 | +0.031 | -0.062 | -0.125 | -0.094 | +2.00 |
| var1 and var3 | -0.406 | -0.250 | -0.344 | -0.250 | -0.312 | +2.06 |
| var2 and var3 | -0.188 | -0.219 | -0.062 | -0.219 | -0.172 | +2.25 |

Of the variance of the 12 values, 0.59 lies between the three pairs of input lines. With the three pairs of lines as the units the mean is -0.193 ± 0.064 (standard error, 2 degrees of freedom), 3.0 standard errors from zero; the part has the circuit's sign in 0 of the 3 pairs of lines, and the mean term moves the circuit's way in 3 of the 3.

The mean term (the logit difference averaged over the 8 assignments of a group; mean and standard deviation over the 12 groups of a form), and how far the gate words move it between two groups on the same lines, next to the summed single-input terms of a.

|  | mean term, AND>OR | mean term, OR>AND | move of the mean term | move over a's terms |
|---|---|---|---|---|
| model | +1.04 ± 0.15 | -1.06 ± 0.26 | +2.10 ± 0.29 | 2.43 |
| circuit | +0.625 | +0.375 | +0.250 | 1.00 |

A weighted count as a threshold. a + b + w·c with one threshold gives the answer of either form for every w above 1; the window in which the threshold may lie has the width w − 1 in units of the weight of a. With the model's mean single-input coefficients as the weights: the window in which the mean term has to lie for the three single-input terms alone to put all eight cells on the right side of zero, the model's mean term, and the cells that the single-input terms with that mean term put on the wrong side.

| form | weight of c over the weight of a, of b | window for the mean term | its width | model's mean term |  | cells on the wrong side |
|---|---|---|---|---|---|---|
| AND>OR | 1.85, 1.75 | +0.10 to +0.84 | 0.74 | +1.04 | outside by 0.21 | (0, 1, 0), (1, 0, 0) |
| OR>AND | 1.99, 2.29 | -0.74 to -0.05 | 0.69 | -1.06 | outside by 0.32 | (0, 1, 1), (1, 0, 1) |

The same by group: accuracy on the 8 prompts, mean logit difference, the seven coefficients, and their cosine with the circuit's

| middle gate's line | last gate's line | accuracy | mean | a | b | c | ab | ac | bc | abc | cosine with the circuit |
|---|---|---|---|---|---|---|---|---|---|---|---|
| AND, var1, var2 | OR, var4, var3 | 0.75 | +1.28 | -0.47 | -0.41 | -1.03 | -0.28 | -0.53 | -0.59 | -0.47 | +0.73 |
| AND, var1, var2 | OR, var3, var4 | 0.75 | +0.94 | -0.50 | -0.69 | -1.06 | -0.25 | -0.50 | -0.69 | -0.50 | +0.73 |
| AND, var1, var3 | OR, var4, var2 | 0.75 | +1.03 | -0.59 | -0.66 | -0.97 | -0.28 | -0.47 | -0.66 | -0.16 | +0.79 |
| AND, var1, var3 | OR, var2, var4 | 0.75 | +1.25 | -0.62 | -0.62 | -0.94 | -0.25 | -0.44 | -0.56 | -0.31 | +0.76 |
| AND, var2, var1 | OR, var4, var3 | 0.75 | +1.22 | -0.41 | -0.41 | -0.91 | -0.16 | -0.53 | -0.41 | -0.41 | +0.75 |
| AND, var2, var1 | OR, var3, var4 | 0.75 | +1.06 | -0.62 | -0.50 | -0.88 | -0.31 | -0.56 | -0.31 | -0.38 | +0.71 |
| AND, var2, var3 | OR, var4, var1 | 0.75 | +1.09 | -0.41 | -0.34 | -0.72 | -0.09 | -0.59 | -0.28 | -0.16 | +0.81 |
| AND, var2, var3 | OR, var1, var4 | 0.75 | +1.06 | -0.38 | -0.44 | -0.69 | -0.12 | -0.38 | -0.31 | -0.25 | +0.78 |
| AND, var3, var1 | OR, var4, var2 | 0.75 | +0.81 | -0.44 | -0.62 | -0.88 | -0.25 | -0.50 | -0.44 | -0.19 | +0.79 |
| AND, var3, var1 | OR, var2, var4 | 0.81 | +0.94 | -0.62 | -0.50 | -0.88 | -0.19 | -0.56 | -0.31 | -0.12 | +0.81 |
| AND, var3, var2 | OR, var4, var1 | 0.81 | +0.97 | -0.22 | -0.41 | -0.72 | -0.09 | -0.16 | -0.47 | -0.16 | +0.81 |
| AND, var3, var2 | OR, var1, var4 | 0.75 | +0.88 | -0.31 | -0.31 | -0.69 | -0.12 | -0.25 | -0.50 | -0.19 | +0.79 |
| OR, var1, var2 | AND, var4, var3 | 0.88 | -0.81 | -0.25 | -0.50 | -0.88 | -0.06 | +0.06 | +0.19 | -0.25 | +0.82 |
| OR, var1, var2 | AND, var3, var4 | 0.81 | -0.91 | -0.28 | -0.41 | -0.84 | -0.28 | +0.28 | +0.28 | -0.34 | +0.84 |
| OR, var1, var3 | AND, var4, var2 | 0.75 | -1.25 | -0.31 | -0.56 | -1.00 | +0.12 | +0.06 | +0.06 | -0.12 | +0.80 |
| OR, var1, var3 | AND, var2, var4 | 0.75 | -1.31 | -0.25 | -0.56 | -0.75 | +0.00 | +0.19 | +0.00 | -0.31 | +0.73 |
| OR, var2, var1 | AND, var4, var3 | 0.88 | -0.66 | -0.34 | -0.16 | -0.78 | -0.09 | +0.16 | +0.09 | -0.22 | +0.83 |
| OR, var2, var1 | AND, var3, var4 | 0.81 | -1.12 | -0.50 | -0.06 | -0.81 | -0.19 | +0.31 | +0.38 | -0.25 | +0.84 |
| OR, var2, var3 | AND, var4, var1 | 0.75 | -1.22 | -0.59 | -0.41 | -0.84 | +0.09 | +0.16 | +0.22 | -0.16 | +0.82 |
| OR, var2, var3 | AND, var1, var4 | 0.75 | -1.41 | -0.59 | -0.34 | -0.78 | +0.09 | +0.16 | +0.28 | -0.16 | +0.81 |
| OR, var3, var1 | AND, var4, var2 | 0.75 | -0.78 | -0.41 | -0.16 | -0.66 | +0.09 | -0.16 | -0.03 | -0.16 | +0.66 |
| OR, var3, var1 | AND, var2, var4 | 0.75 | -0.88 | -0.56 | -0.12 | -0.62 | +0.06 | -0.06 | +0.12 | -0.19 | +0.69 |
| OR, var3, var2 | AND, var4, var1 | 0.75 | -0.97 | -0.34 | -0.41 | -0.72 | -0.03 | +0.16 | -0.03 | -0.16 | +0.81 |
| OR, var3, var2 | AND, var1, var4 | 0.75 | -1.41 | -0.34 | -0.47 | -0.84 | +0.09 | +0.22 | +0.09 | -0.09 | +0.84 |

The states. For each token, the share of the variance over the 8 assignments in each subset of the inputs (mean over the groups of a form); then the pair term of the middle gate's operands: its length over the length of a's own term; the projection of a's term and of b's term on it, in units of its own length and with the sign set so that +1 is what a stored value of the middle gate would give for that gate word (the raw projection is the negative of this for AND, so equal raw projections under AND and OR show as opposite signs here); its cosine between two groups with different pairs of input lines, with the same pair, and between AND and OR on the same lines (a stored gate value alone gives -1 there, but a pair feature that ignores the gate word hides it). The last rows remove everything that ignores the gate word: the ab term with AND as the middle gate minus the ab term with OR on the same lines (D). If a token holds the middle gate's value on some direction, and if what the inputs contribute themselves is orthogonal to D, and if nothing else in the pair term depends on the gate word, the own terms of a and of b, summed over the two gate words, have the component 1 along D in units of its length, and c's own term has 0; a token that holds the circuit's answer under the same conditions gives 1, 1 and 3. Without those conditions the components can take any value (referee C, finding 1), so the rows after them give what does not need the conditions: the same components as a ratio of sums over the pairs of groups; the same difference taken for the pair terms ac and bc, which a stored value of the middle gate does not have (its length over D's, and the components with it in D's place); and whether D is one direction (its cosine between two pairs of groups on different input lines, and on the same two lines in the other order). Before the last gate's line the two orders of the last gate's operands give the same prompt so far, and the 12 pairs of groups are 6 distinct ones.

Token: middle gate's line, second operand

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L31 |
|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.22 | 0.09 | 0.18 | 0.15 | 0.16 | 0.16 | 0.16 | 0.16 |
| AND>OR | share: b | 0.22 | 0.58 | 0.40 | 0.41 | 0.38 | 0.37 | 0.35 | 0.36 |
| AND>OR | share: c | 0.24 | 0.08 | 0.12 | 0.11 | 0.12 | 0.12 | 0.12 | 0.12 |
| AND>OR | share: ab | 0.07 | 0.11 | 0.13 | 0.14 | 0.14 | 0.15 | 0.15 | 0.14 |
| AND>OR | share: ac | 0.07 | 0.03 | 0.07 | 0.06 | 0.07 | 0.08 | 0.09 | 0.09 |
| AND>OR | share: bc | 0.08 | 0.10 | 0.09 | 0.10 | 0.10 | 0.10 | 0.10 | 0.10 |
| AND>OR | share: abc | 0.09 | 0.01 | 0.01 | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 |
| AND>OR | length of the ab term over the a term | 0.65 | 1.08 | 0.83 | 0.98 | 0.93 | 0.95 | 0.97 | 0.93 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | +0.07 | -0.05 | +0.04 | -0.02 | -0.01 | -0.05 | -0.05 | -0.06 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | +0.14 | -0.06 | +0.06 | -0.03 | -0.07 | -0.19 | -0.20 | -0.20 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.07 | +0.29 | +0.34 | +0.40 | +0.41 | +0.39 | +0.41 | +0.39 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.03 | +0.17 | +0.32 | +0.45 | +0.48 | +0.43 | +0.48 | +0.50 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.00 | +0.01 | +0.04 | -0.01 | -0.02 | -0.01 | -0.01 | -0.03 |
| OR>AND | share: a | 0.22 | 0.08 | 0.19 | 0.16 | 0.17 | 0.17 | 0.17 | 0.16 |
| OR>AND | share: b | 0.22 | 0.59 | 0.40 | 0.38 | 0.36 | 0.35 | 0.33 | 0.32 |
| OR>AND | share: c | 0.23 | 0.08 | 0.12 | 0.12 | 0.13 | 0.14 | 0.14 | 0.14 |
| OR>AND | share: ab | 0.09 | 0.11 | 0.12 | 0.14 | 0.13 | 0.13 | 0.14 | 0.14 |
| OR>AND | share: ac | 0.08 | 0.03 | 0.06 | 0.07 | 0.08 | 0.08 | 0.09 | 0.09 |
| OR>AND | share: bc | 0.08 | 0.10 | 0.09 | 0.11 | 0.11 | 0.11 | 0.11 | 0.12 |
| OR>AND | share: abc | 0.08 | 0.01 | 0.01 | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 |
| OR>AND | length of the ab term over the a term | 0.68 | 1.10 | 0.79 | 0.93 | 0.87 | 0.87 | 0.89 | 0.90 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +0.06 | +0.06 | -0.03 | +0.03 | +0.02 | +0.04 | +0.05 | +0.12 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | -0.12 | +0.08 | +0.00 | +0.13 | +0.09 | +0.17 | +0.15 | +0.16 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.12 | +0.31 | +0.37 | +0.39 | +0.39 | +0.36 | +0.37 | +0.35 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.18 | +0.18 | +0.33 | +0.45 | +0.48 | +0.46 | +0.49 | +0.55 |
| OR>AND | ab term against c's own term, same group (cosine) | -0.01 | +0.00 | +0.02 | -0.03 | -0.07 | -0.06 | -0.08 | -0.09 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.04 | +0.97 | +0.94 | +0.91 | +0.89 | +0.89 | +0.88 | +0.88 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.52 | 0.10 | 0.15 | 0.21 | 0.22 | 0.22 | 0.23 | 0.24 |
| both | gate-word part: length over the ab term | 1.38 | 0.22 | 0.36 | 0.43 | 0.47 | 0.47 | 0.49 | 0.50 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | -0.00 | +0.67 | +0.51 | +0.38 | +0.29 | +0.26 | +0.27 | +0.43 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | -0.02 | +0.01 | +0.71 | +1.05 | +0.41 | +0.13 | +0.15 | +0.27 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | -0.01 | -0.04 | +0.03 | +0.21 | +0.07 | +0.09 | +0.07 | +0.05 |
| both | a's own term along D: ratio of sums over the pairs of groups | +0.04 | +0.62 | +0.56 | +0.40 | +0.29 | +0.25 | +0.28 | +0.44 |
| both | b's own term along D: ratio of sums over the pairs of groups | -0.10 | +0.34 | +0.80 | +0.86 | +0.34 | +0.10 | +0.12 | +0.22 |
| both | c's own term along D: ratio of sums over the pairs of groups | -0.03 | -0.08 | +0.09 | +0.20 | +0.09 | +0.11 | +0.07 | +0.06 |
| both | gate-word part of the ac term: mean length over the mean length of D | 0.91 | 0.85 | 0.75 | 0.69 | 0.73 | 0.75 | 0.75 | 0.79 |
| both | gate-word part of the bc term: mean length over the mean length of D | 0.93 | 1.00 | 0.82 | 0.79 | 0.85 | 0.90 | 0.90 | 0.94 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | +0.14 | +0.52 | -0.19 | +0.15 | +0.10 | +0.13 | +0.18 | +0.45 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | -0.05 | -0.61 | -0.33 | +0.42 | +0.11 | +0.08 | +0.15 | +0.13 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | +0.28 | +0.28 | -0.29 | -0.03 | -0.24 | -0.17 | -0.11 | +0.07 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | -0.13 | +0.11 | -0.21 | -0.10 | -0.05 | +0.01 | +0.05 | +0.26 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | +0.08 | -0.04 | +0.48 | +0.06 | -0.43 | -0.49 | -0.36 | -0.23 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | -0.05 | +0.74 | +0.38 | +0.10 | -0.09 | -0.08 | -0.04 | +0.18 |
| both | D: cosine between two pairs of groups on different input lines | +0.01 | +0.16 | +0.22 | +0.31 | +0.31 | +0.26 | +0.28 | +0.23 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | -0.06 | +0.18 | +0.30 | +0.38 | +0.40 | +0.32 | +0.35 | +0.29 |
| both | number of distinct D among the 12 pairs of groups | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |

Token: middle gate's line, newline

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L31 |
|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.25 | 0.24 | 0.24 | 0.23 | 0.22 | 0.20 | 0.20 | 0.15 |
| AND>OR | share: b | 0.25 | 0.26 | 0.27 | 0.27 | 0.25 | 0.22 | 0.21 | 0.20 |
| AND>OR | share: c | 0.26 | 0.24 | 0.18 | 0.16 | 0.17 | 0.19 | 0.19 | 0.15 |
| AND>OR | share: ab | 0.07 | 0.09 | 0.11 | 0.11 | 0.11 | 0.11 | 0.11 | 0.13 |
| AND>OR | share: ac | 0.07 | 0.08 | 0.09 | 0.09 | 0.11 | 0.13 | 0.14 | 0.17 |
| AND>OR | share: bc | 0.06 | 0.08 | 0.10 | 0.11 | 0.11 | 0.11 | 0.11 | 0.11 |
| AND>OR | share: abc | 0.05 | 0.01 | 0.02 | 0.02 | 0.03 | 0.04 | 0.05 | 0.09 |
| AND>OR | length of the ab term over the a term | 0.60 | 0.61 | 0.66 | 0.69 | 0.69 | 0.71 | 0.72 | 0.89 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | +0.12 | +0.13 | +0.08 | -0.04 | -0.12 | -0.16 | -0.18 | -0.03 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | +0.05 | +0.14 | +0.04 | -0.05 | -0.11 | -0.14 | -0.17 | -0.05 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.10 | +0.22 | +0.19 | +0.27 | +0.25 | +0.16 | +0.16 | +0.23 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.45 | +0.88 | +0.85 | +0.85 | +0.85 | +0.84 | +0.84 | +0.84 |
| AND>OR | ab term against c's own term, same group (cosine) | -0.14 | +0.04 | +0.15 | +0.14 | +0.07 | -0.09 | -0.12 | -0.22 |
| OR>AND | share: a | 0.26 | 0.24 | 0.25 | 0.25 | 0.24 | 0.24 | 0.24 | 0.22 |
| OR>AND | share: b | 0.25 | 0.26 | 0.27 | 0.27 | 0.25 | 0.23 | 0.22 | 0.14 |
| OR>AND | share: c | 0.25 | 0.24 | 0.19 | 0.18 | 0.19 | 0.22 | 0.23 | 0.22 |
| OR>AND | share: ab | 0.06 | 0.09 | 0.11 | 0.11 | 0.11 | 0.11 | 0.11 | 0.15 |
| OR>AND | share: ac | 0.06 | 0.08 | 0.08 | 0.08 | 0.09 | 0.09 | 0.09 | 0.11 |
| OR>AND | share: bc | 0.07 | 0.08 | 0.09 | 0.09 | 0.09 | 0.09 | 0.08 | 0.09 |
| OR>AND | share: abc | 0.05 | 0.01 | 0.02 | 0.02 | 0.02 | 0.03 | 0.03 | 0.06 |
| OR>AND | length of the ab term over the a term | 0.53 | 0.60 | 0.63 | 0.66 | 0.68 | 0.68 | 0.70 | 0.83 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +0.05 | -0.09 | +0.05 | +0.16 | +0.19 | +0.24 | +0.25 | -0.14 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +0.16 | -0.12 | +0.09 | +0.16 | +0.18 | +0.23 | +0.27 | +0.02 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.11 | +0.24 | +0.22 | +0.30 | +0.29 | +0.14 | +0.14 | +0.34 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.47 | +0.92 | +0.88 | +0.87 | +0.87 | +0.87 | +0.88 | +0.91 |
| OR>AND | ab term against c's own term, same group (cosine) | -0.03 | +0.01 | +0.15 | +0.09 | -0.02 | -0.21 | -0.29 | -0.60 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.46 | +0.88 | +0.82 | +0.78 | +0.81 | +0.81 | +0.82 | +0.84 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.31 | 0.15 | 0.21 | 0.24 | 0.23 | 0.23 | 0.23 | 0.26 |
| both | gate-word part: length over the ab term | 1.04 | 0.48 | 0.62 | 0.68 | 0.62 | 0.63 | 0.60 | 0.56 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | +0.16 | +0.35 | +0.62 | +0.53 | +0.53 | +0.49 | +0.55 | +0.07 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | +0.12 | +0.52 | +0.62 | +0.56 | +0.48 | +0.27 | +0.27 | +0.05 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | +0.27 | -0.27 | -0.04 | -0.07 | -0.21 | -0.63 | -0.88 | -1.61 |
| both | a's own term along D: ratio of sums over the pairs of groups | +0.17 | +0.51 | +0.62 | +0.54 | +0.49 | +0.36 | +0.35 | -0.39 |
| both | b's own term along D: ratio of sums over the pairs of groups | +0.11 | +0.33 | +0.41 | +0.42 | +0.29 | +0.05 | -0.03 | -0.64 |
| both | c's own term along D: ratio of sums over the pairs of groups | +0.28 | -0.18 | +0.04 | -0.02 | -0.10 | -0.36 | -0.63 | -1.12 |
| both | gate-word part of the ac term: mean length over the mean length of D | 1.04 | 0.83 | 0.87 | 0.88 | 0.96 | 0.99 | 1.02 | 0.94 |
| both | gate-word part of the bc term: mean length over the mean length of D | 1.08 | 0.93 | 0.92 | 0.94 | 0.97 | 0.92 | 0.96 | 0.86 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | +0.13 | +0.31 | +0.18 | -0.01 | +0.07 | -0.09 | +0.06 | +0.43 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | -0.09 | -0.21 | +0.07 | -0.12 | -0.02 | +0.24 | +0.34 | +0.37 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | +0.04 | +0.34 | -0.08 | -0.30 | -0.57 | -1.08 | -1.15 | -0.61 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | +0.04 | -0.16 | +0.01 | -0.19 | -0.12 | -0.03 | +0.14 | -0.25 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | +0.08 | +0.38 | +0.16 | +0.14 | +0.26 | +0.16 | +0.25 | +0.38 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | -0.02 | +0.26 | +0.35 | +0.10 | +0.09 | -0.16 | -0.16 | -0.38 |
| both | D: cosine between two pairs of groups on different input lines | -0.04 | -0.05 | +0.11 | +0.26 | +0.22 | +0.18 | +0.16 | +0.11 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.09 | +0.60 | +0.70 | +0.74 | +0.69 | +0.59 | +0.54 | +0.48 |
| both | number of distinct D among the 12 pairs of groups | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |

Token: last gate line, the token that names the middle gate

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L31 |
|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.20 | 0.22 | 0.23 | 0.22 | 0.21 | 0.21 | 0.21 | 0.20 |
| AND>OR | share: b | 0.20 | 0.22 | 0.27 | 0.26 | 0.25 | 0.24 | 0.23 | 0.23 |
| AND>OR | share: c | 0.17 | 0.21 | 0.23 | 0.21 | 0.22 | 0.23 | 0.23 | 0.23 |
| AND>OR | share: ab | 0.11 | 0.11 | 0.09 | 0.10 | 0.10 | 0.10 | 0.10 | 0.10 |
| AND>OR | share: ac | 0.12 | 0.11 | 0.08 | 0.09 | 0.10 | 0.10 | 0.10 | 0.11 |
| AND>OR | share: bc | 0.11 | 0.11 | 0.09 | 0.10 | 0.10 | 0.10 | 0.10 | 0.11 |
| AND>OR | share: abc | 0.09 | 0.02 | 0.01 | 0.02 | 0.02 | 0.02 | 0.02 | 0.03 |
| AND>OR | length of the ab term over the a term | 0.76 | 0.73 | 0.62 | 0.67 | 0.68 | 0.68 | 0.69 | 0.70 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | +0.09 | +0.02 | +0.12 | -0.02 | +0.01 | -0.06 | -0.06 | -0.05 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | +0.15 | +0.02 | +0.14 | -0.04 | -0.03 | -0.09 | -0.10 | -0.13 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.02 | +0.26 | +0.30 | +0.34 | +0.30 | +0.25 | +0.23 | +0.20 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.09 | +0.83 | +0.76 | +0.74 | +0.65 | +0.58 | +0.56 | +0.53 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.05 | +0.01 | +0.06 | +0.08 | +0.05 | +0.07 | +0.08 | +0.09 |
| OR>AND | share: a | 0.19 | 0.22 | 0.22 | 0.22 | 0.22 | 0.22 | 0.22 | 0.22 |
| OR>AND | share: b | 0.18 | 0.22 | 0.25 | 0.23 | 0.23 | 0.22 | 0.22 | 0.21 |
| OR>AND | share: c | 0.20 | 0.20 | 0.26 | 0.24 | 0.24 | 0.24 | 0.24 | 0.24 |
| OR>AND | share: ab | 0.10 | 0.12 | 0.08 | 0.10 | 0.10 | 0.10 | 0.10 | 0.10 |
| OR>AND | share: ac | 0.10 | 0.11 | 0.09 | 0.09 | 0.09 | 0.09 | 0.09 | 0.10 |
| OR>AND | share: bc | 0.12 | 0.11 | 0.09 | 0.10 | 0.10 | 0.10 | 0.10 | 0.11 |
| OR>AND | share: abc | 0.10 | 0.02 | 0.01 | 0.02 | 0.02 | 0.02 | 0.02 | 0.03 |
| OR>AND | length of the ab term over the a term | 0.76 | 0.75 | 0.63 | 0.69 | 0.67 | 0.67 | 0.66 | 0.66 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | -0.02 | +0.03 | -0.04 | +0.04 | +0.07 | +0.10 | +0.13 | +0.14 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | -0.06 | +0.02 | +0.01 | +0.09 | +0.12 | +0.16 | +0.16 | +0.16 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.03 | +0.29 | +0.30 | +0.33 | +0.30 | +0.24 | +0.21 | +0.19 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.13 | +0.81 | +0.77 | +0.77 | +0.68 | +0.62 | +0.59 | +0.57 |
| OR>AND | ab term against c's own term, same group (cosine) | -0.06 | +0.07 | +0.03 | +0.02 | +0.00 | -0.01 | -0.02 | -0.01 |
| both | ab term: cosine between AND and OR as middle gate, same lines | -0.00 | +0.86 | +0.83 | +0.76 | +0.73 | +0.70 | +0.67 | +0.63 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.64 | 0.21 | 0.19 | 0.26 | 0.27 | 0.29 | 0.30 | 0.32 |
| both | gate-word part: length over the ab term | 1.42 | 0.54 | 0.60 | 0.70 | 0.75 | 0.79 | 0.82 | 0.87 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | +0.09 | -0.15 | +0.56 | +0.24 | +0.31 | +0.17 | +0.14 | +0.05 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | +0.02 | -0.07 | +0.80 | +0.30 | +0.30 | +0.15 | +0.09 | +0.01 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | -0.09 | +0.05 | +0.27 | -0.21 | -0.16 | -0.38 | -0.48 | -0.53 |
| both | a's own term along D: ratio of sums over the pairs of groups | +0.09 | -0.14 | +0.45 | +0.23 | +0.29 | +0.18 | +0.15 | +0.09 |
| both | b's own term along D: ratio of sums over the pairs of groups | +0.02 | -0.09 | +0.70 | +0.26 | +0.28 | +0.12 | +0.05 | -0.04 |
| both | c's own term along D: ratio of sums over the pairs of groups | -0.09 | +0.13 | +0.24 | -0.20 | -0.16 | -0.36 | -0.50 | -0.57 |
| both | gate-word part of the ac term: mean length over the mean length of D | 0.96 | 0.98 | 0.91 | 0.95 | 0.97 | 0.99 | 0.99 | 1.01 |
| both | gate-word part of the bc term: mean length over the mean length of D | 1.00 | 1.01 | 0.94 | 0.96 | 0.98 | 1.01 | 1.01 | 1.04 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | -0.02 | -0.04 | +0.38 | -0.04 | +0.06 | -0.00 | -0.00 | -0.03 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | -0.03 | +0.23 | +0.42 | -0.29 | -0.09 | -0.17 | -0.23 | -0.30 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | +0.02 | -0.12 | +0.13 | -0.25 | -0.27 | -0.49 | -0.54 | -0.61 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | +0.02 | +0.24 | +0.11 | -0.10 | +0.06 | -0.00 | -0.00 | +0.05 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | -0.01 | -0.12 | +0.20 | -0.09 | -0.02 | -0.17 | -0.27 | -0.35 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | -0.02 | -0.11 | -0.02 | -0.21 | -0.19 | -0.34 | -0.38 | -0.41 |
| both | D: cosine between two pairs of groups on different input lines | -0.04 | +0.12 | +0.18 | +0.24 | +0.24 | +0.23 | +0.23 | +0.20 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.04 | +0.58 | +0.57 | +0.61 | +0.54 | +0.46 | +0.43 | +0.37 |
| both | number of distinct D among the 12 pairs of groups | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 |

Token: last gate line, the token that names c

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L31 |
|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.20 | 0.07 | 0.13 | 0.10 | 0.11 | 0.12 | 0.12 | 0.12 |
| AND>OR | share: b | 0.21 | 0.07 | 0.16 | 0.12 | 0.14 | 0.13 | 0.13 | 0.13 |
| AND>OR | share: c | 0.17 | 0.64 | 0.45 | 0.51 | 0.48 | 0.45 | 0.44 | 0.44 |
| AND>OR | share: ab | 0.10 | 0.03 | 0.06 | 0.05 | 0.06 | 0.06 | 0.07 | 0.07 |
| AND>OR | share: ac | 0.11 | 0.09 | 0.09 | 0.10 | 0.10 | 0.11 | 0.11 | 0.11 |
| AND>OR | share: bc | 0.09 | 0.09 | 0.10 | 0.11 | 0.11 | 0.11 | 0.11 | 0.11 |
| AND>OR | share: abc | 0.10 | 0.01 | 0.01 | 0.01 | 0.02 | 0.02 | 0.02 | 0.02 |
| AND>OR | length of the ab term over the a term | 0.74 | 0.62 | 0.65 | 0.67 | 0.70 | 0.71 | 0.74 | 0.75 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | +0.11 | -0.05 | -0.02 | -0.10 | -0.10 | -0.09 | -0.08 | -0.02 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | +0.02 | -0.07 | -0.04 | -0.16 | -0.15 | -0.17 | -0.17 | -0.14 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.04 | +0.30 | +0.30 | +0.25 | +0.23 | +0.20 | +0.20 | +0.21 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.06 | +0.86 | +0.71 | +0.67 | +0.61 | +0.55 | +0.53 | +0.52 |
| AND>OR | ab term against c's own term, same group (cosine) | -0.09 | +0.03 | -0.00 | -0.02 | -0.01 | +0.02 | +0.03 | +0.10 |
| OR>AND | share: a | 0.19 | 0.07 | 0.12 | 0.09 | 0.10 | 0.11 | 0.11 | 0.11 |
| OR>AND | share: b | 0.20 | 0.07 | 0.15 | 0.10 | 0.11 | 0.12 | 0.12 | 0.11 |
| OR>AND | share: c | 0.17 | 0.65 | 0.48 | 0.59 | 0.56 | 0.52 | 0.50 | 0.51 |
| OR>AND | share: ab | 0.10 | 0.02 | 0.05 | 0.04 | 0.05 | 0.05 | 0.06 | 0.06 |
| OR>AND | share: ac | 0.14 | 0.09 | 0.09 | 0.09 | 0.09 | 0.09 | 0.10 | 0.10 |
| OR>AND | share: bc | 0.11 | 0.09 | 0.10 | 0.09 | 0.09 | 0.10 | 0.10 | 0.10 |
| OR>AND | share: abc | 0.10 | 0.01 | 0.01 | 0.01 | 0.01 | 0.01 | 0.02 | 0.02 |
| OR>AND | length of the ab term over the a term | 0.74 | 0.62 | 0.64 | 0.65 | 0.67 | 0.68 | 0.71 | 0.74 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +0.05 | +0.05 | +0.04 | +0.06 | +0.09 | +0.10 | +0.11 | +0.07 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +0.04 | +0.10 | +0.16 | +0.16 | +0.18 | +0.17 | +0.16 | +0.15 |
| OR>AND | ab term: cosine, groups with different pairs of lines | -0.01 | +0.27 | +0.27 | +0.24 | +0.22 | +0.19 | +0.17 | +0.20 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.02 | +0.86 | +0.73 | +0.69 | +0.63 | +0.59 | +0.58 | +0.57 |
| OR>AND | ab term against c's own term, same group (cosine) | +0.05 | +0.03 | +0.02 | -0.07 | -0.05 | -0.03 | -0.00 | +0.07 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.09 | +0.93 | +0.88 | +0.83 | +0.80 | +0.77 | +0.74 | +0.73 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.60 | 0.11 | 0.16 | 0.20 | 0.23 | 0.25 | 0.27 | 0.29 |
| both | gate-word part: length over the ab term | 1.35 | 0.37 | 0.49 | 0.59 | 0.65 | 0.69 | 0.72 | 0.74 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | +0.15 | -0.42 | +0.48 | +0.01 | +0.06 | +0.12 | +0.05 | +0.04 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | +0.01 | -0.22 | +0.68 | -0.02 | +0.04 | -0.04 | -0.06 | +0.03 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | +0.17 | -0.80 | -0.02 | -0.54 | -0.41 | -0.51 | -0.48 | -0.65 |
| both | a's own term along D: ratio of sums over the pairs of groups | +0.14 | -0.31 | +0.11 | -0.06 | +0.08 | +0.18 | +0.13 | +0.11 |
| both | b's own term along D: ratio of sums over the pairs of groups | -0.00 | -0.23 | +0.34 | -0.07 | -0.02 | -0.09 | -0.14 | -0.12 |
| both | c's own term along D: ratio of sums over the pairs of groups | +0.16 | +0.39 | +0.34 | -0.56 | -0.44 | -0.51 | -0.45 | -0.73 |
| both | gate-word part of the ac term: mean length over the mean length of D | 1.17 | 1.37 | 1.13 | 1.27 | 1.21 | 1.17 | 1.11 | 1.13 |
| both | gate-word part of the bc term: mean length over the mean length of D | 1.01 | 1.35 | 1.15 | 1.33 | 1.21 | 1.17 | 1.11 | 1.10 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | +0.07 | -0.14 | -0.10 | -0.07 | -0.03 | -0.00 | +0.07 | +0.12 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | +0.10 | -0.11 | -0.18 | -0.23 | -0.12 | -0.26 | -0.29 | -0.41 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | -0.07 | +0.04 | +0.24 | +0.23 | +0.05 | -0.04 | +0.01 | -0.12 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | +0.03 | -0.05 | -0.20 | -0.18 | -0.07 | -0.17 | -0.22 | -0.28 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | +0.08 | -0.12 | -0.01 | -0.04 | +0.05 | +0.07 | +0.08 | +0.02 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | +0.10 | +0.42 | +0.27 | +0.32 | +0.11 | -0.03 | -0.05 | -0.34 |
| both | D: cosine between two pairs of groups on different input lines | -0.03 | +0.07 | +0.16 | +0.13 | +0.15 | +0.13 | +0.14 | +0.13 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.02 | +0.35 | +0.51 | +0.51 | +0.45 | +0.41 | +0.41 | +0.34 |
| both | number of distinct D among the 12 pairs of groups | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 |

Token: last gate line, newline

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L31 |
|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.20 | 0.24 | 0.22 | 0.22 | 0.22 | 0.23 | 0.23 | 0.21 |
| AND>OR | share: b | 0.19 | 0.24 | 0.23 | 0.23 | 0.21 | 0.21 | 0.20 | 0.17 |
| AND>OR | share: c | 0.22 | 0.25 | 0.30 | 0.30 | 0.28 | 0.26 | 0.25 | 0.21 |
| AND>OR | share: ab | 0.11 | 0.09 | 0.07 | 0.08 | 0.09 | 0.10 | 0.10 | 0.12 |
| AND>OR | share: ac | 0.09 | 0.09 | 0.08 | 0.08 | 0.08 | 0.09 | 0.09 | 0.12 |
| AND>OR | share: bc | 0.10 | 0.09 | 0.08 | 0.08 | 0.09 | 0.10 | 0.10 | 0.13 |
| AND>OR | share: abc | 0.08 | 0.01 | 0.01 | 0.02 | 0.02 | 0.02 | 0.03 | 0.04 |
| AND>OR | length of the ab term over the a term | 0.78 | 0.61 | 0.58 | 0.59 | 0.63 | 0.64 | 0.68 | 0.74 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | -0.02 | +0.13 | +0.03 | -0.09 | -0.20 | -0.28 | -0.31 | +0.10 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | -0.00 | +0.12 | +0.02 | -0.09 | -0.19 | -0.25 | -0.28 | +0.08 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.09 | +0.32 | +0.26 | +0.32 | +0.40 | +0.39 | +0.43 | +0.55 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | -0.01 | +0.92 | +0.87 | +0.86 | +0.85 | +0.84 | +0.82 | +0.83 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.01 | -0.00 | +0.07 | +0.09 | +0.04 | +0.01 | +0.01 | -0.16 |
| OR>AND | share: a | 0.22 | 0.22 | 0.18 | 0.18 | 0.20 | 0.23 | 0.24 | 0.24 |
| OR>AND | share: b | 0.20 | 0.23 | 0.20 | 0.19 | 0.20 | 0.20 | 0.21 | 0.19 |
| OR>AND | share: c | 0.21 | 0.25 | 0.38 | 0.39 | 0.34 | 0.30 | 0.28 | 0.22 |
| OR>AND | share: ab | 0.09 | 0.09 | 0.07 | 0.07 | 0.07 | 0.08 | 0.08 | 0.10 |
| OR>AND | share: ac | 0.10 | 0.10 | 0.08 | 0.08 | 0.08 | 0.08 | 0.08 | 0.08 |
| OR>AND | share: bc | 0.09 | 0.09 | 0.08 | 0.08 | 0.09 | 0.09 | 0.09 | 0.11 |
| OR>AND | share: abc | 0.09 | 0.01 | 0.01 | 0.01 | 0.02 | 0.02 | 0.03 | 0.06 |
| OR>AND | length of the ab term over the a term | 0.64 | 0.63 | 0.61 | 0.61 | 0.61 | 0.61 | 0.60 | 0.61 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | -0.04 | -0.09 | +0.03 | +0.16 | +0.24 | +0.27 | +0.21 | -0.46 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | +0.03 | -0.11 | +0.04 | +0.20 | +0.27 | +0.30 | +0.26 | -0.37 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.03 | +0.28 | +0.25 | +0.32 | +0.37 | +0.35 | +0.38 | +0.51 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.16 | +0.90 | +0.88 | +0.87 | +0.85 | +0.84 | +0.82 | +0.84 |
| OR>AND | ab term against c's own term, same group (cosine) | -0.02 | -0.01 | +0.06 | +0.05 | +0.00 | -0.04 | -0.09 | -0.30 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.06 | +0.87 | +0.78 | +0.75 | +0.78 | +0.78 | +0.77 | +0.80 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.55 | 0.16 | 0.21 | 0.23 | 0.22 | 0.21 | 0.23 | 0.21 |
| both | gate-word part: length over the ab term | 1.37 | 0.51 | 0.67 | 0.71 | 0.68 | 0.66 | 0.68 | 0.62 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | -0.05 | +0.29 | +0.26 | +0.25 | +0.06 | -0.10 | -0.28 | -0.54 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | +0.04 | +0.14 | +0.18 | +0.18 | +0.02 | -0.04 | -0.20 | -0.29 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | +0.03 | +0.01 | -0.02 | -0.14 | -0.19 | -0.23 | -0.40 | -0.30 |
| both | a's own term along D: ratio of sums over the pairs of groups | -0.08 | +0.16 | +0.23 | +0.18 | -0.02 | -0.26 | -0.47 | -0.97 |
| both | b's own term along D: ratio of sums over the pairs of groups | +0.05 | -0.02 | +0.04 | +0.05 | -0.03 | -0.05 | -0.23 | -0.33 |
| both | c's own term along D: ratio of sums over the pairs of groups | +0.03 | -0.01 | -0.08 | -0.06 | -0.17 | -0.18 | -0.35 | -0.50 |
| both | gate-word part of the ac term: mean length over the mean length of D | 0.95 | 1.01 | 1.03 | 1.02 | 0.97 | 0.99 | 0.95 | 1.03 |
| both | gate-word part of the bc term: mean length over the mean length of D | 0.89 | 1.00 | 1.04 | 1.03 | 0.99 | 0.97 | 0.94 | 1.01 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | +0.01 | -0.19 | +0.02 | -0.09 | -0.09 | -0.15 | -0.25 | -0.07 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | +0.10 | -0.04 | -0.31 | -0.36 | -0.32 | -0.20 | -0.31 | +0.42 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | +0.05 | -0.14 | -0.30 | -0.43 | -0.47 | -0.55 | -0.72 | -0.53 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | +0.20 | +0.02 | -0.22 | -0.28 | -0.16 | -0.02 | -0.10 | -0.12 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | -0.01 | -0.07 | +0.04 | +0.01 | +0.03 | -0.11 | -0.24 | -0.47 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | +0.03 | -0.13 | -0.02 | -0.18 | -0.05 | -0.17 | -0.19 | -0.53 |
| both | D: cosine between two pairs of groups on different input lines | -0.00 | +0.08 | +0.11 | +0.17 | +0.23 | +0.18 | +0.19 | +0.10 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | -0.13 | +0.37 | +0.65 | +0.68 | +0.63 | +0.53 | +0.47 | +0.39 |
| both | number of distinct D among the 12 pairs of groups | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 |

Token: last prompt token

| form | quantity | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L31 |
|---|---|---|---|---|---|---|---|---|---|
| AND>OR | share: a | 0.22 | 0.23 | 0.24 | 0.25 | 0.18 | 0.16 | 0.16 | 0.15 |
| AND>OR | share: b | 0.20 | 0.23 | 0.24 | 0.23 | 0.16 | 0.15 | 0.14 | 0.14 |
| AND>OR | share: c | 0.21 | 0.24 | 0.26 | 0.27 | 0.33 | 0.34 | 0.32 | 0.32 |
| AND>OR | share: ab | 0.10 | 0.09 | 0.08 | 0.07 | 0.07 | 0.06 | 0.07 | 0.08 |
| AND>OR | share: ac | 0.10 | 0.10 | 0.08 | 0.08 | 0.11 | 0.12 | 0.12 | 0.12 |
| AND>OR | share: bc | 0.09 | 0.10 | 0.08 | 0.08 | 0.10 | 0.11 | 0.11 | 0.11 |
| AND>OR | share: abc | 0.10 | 0.01 | 0.01 | 0.02 | 0.05 | 0.06 | 0.07 | 0.08 |
| AND>OR | length of the ab term over the a term | 0.69 | 0.63 | 0.59 | 0.52 | 0.60 | 0.64 | 0.66 | 0.72 |
| AND>OR | a's term along the ab term (+1: stored value of AND) | +0.03 | +0.31 | +0.01 | -0.00 | +0.14 | +0.01 | +0.04 | -0.04 |
| AND>OR | b's term along the ab term (+1: stored value of AND) | +0.03 | +0.27 | +0.03 | -0.07 | +0.05 | -0.07 | -0.02 | -0.07 |
| AND>OR | ab term: cosine, groups with different pairs of lines | +0.06 | +0.35 | +0.42 | +0.51 | +0.60 | +0.63 | +0.62 | +0.52 |
| AND>OR | ab term: cosine, same pair of lines (order or slot differs) | +0.24 | +0.93 | +0.95 | +0.86 | +0.89 | +0.90 | +0.90 | +0.90 |
| AND>OR | ab term against c's own term, same group (cosine) | +0.02 | -0.02 | +0.05 | -0.13 | -0.00 | +0.10 | +0.08 | +0.10 |
| OR>AND | share: a | 0.22 | 0.23 | 0.22 | 0.22 | 0.20 | 0.19 | 0.18 | 0.17 |
| OR>AND | share: b | 0.21 | 0.23 | 0.22 | 0.18 | 0.15 | 0.14 | 0.14 | 0.13 |
| OR>AND | share: c | 0.22 | 0.23 | 0.28 | 0.34 | 0.40 | 0.42 | 0.41 | 0.42 |
| OR>AND | share: ab | 0.08 | 0.10 | 0.09 | 0.07 | 0.06 | 0.05 | 0.06 | 0.06 |
| OR>AND | share: ac | 0.08 | 0.10 | 0.09 | 0.09 | 0.09 | 0.09 | 0.09 | 0.10 |
| OR>AND | share: bc | 0.11 | 0.10 | 0.09 | 0.08 | 0.07 | 0.07 | 0.08 | 0.08 |
| OR>AND | share: abc | 0.08 | 0.01 | 0.01 | 0.02 | 0.03 | 0.04 | 0.04 | 0.03 |
| OR>AND | length of the ab term over the a term | 0.61 | 0.63 | 0.61 | 0.56 | 0.51 | 0.52 | 0.55 | 0.59 |
| OR>AND | a's term along the ab term (+1: stored value of OR) | +0.03 | -0.24 | -0.02 | +0.22 | +0.26 | +0.08 | -0.06 | +0.09 |
| OR>AND | b's term along the ab term (+1: stored value of OR) | -0.10 | -0.26 | -0.03 | +0.30 | +0.36 | +0.20 | +0.09 | +0.24 |
| OR>AND | ab term: cosine, groups with different pairs of lines | +0.17 | +0.36 | +0.44 | +0.50 | +0.55 | +0.54 | +0.52 | +0.47 |
| OR>AND | ab term: cosine, same pair of lines (order or slot differs) | +0.15 | +0.93 | +0.96 | +0.85 | +0.86 | +0.88 | +0.87 | +0.86 |
| OR>AND | ab term against c's own term, same group (cosine) | +0.05 | -0.06 | +0.01 | +0.02 | +0.12 | +0.09 | +0.06 | +0.14 |
| both | ab term: cosine between AND and OR as middle gate, same lines | +0.19 | +0.93 | +0.94 | +0.77 | +0.64 | +0.58 | +0.48 | +0.50 |
| both | gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words | 0.46 | 0.11 | 0.10 | 0.20 | 0.26 | 0.30 | 0.35 | 0.37 |
| both | gate-word part: length over the ab term | 1.28 | 0.37 | 0.35 | 0.70 | 0.90 | 0.98 | 1.07 | 1.05 |
| both | a's own term along D, in units of D's length: mean over the pairs of groups | +0.09 | +0.78 | +0.16 | +0.41 | +0.16 | -0.39 | -0.39 | -0.28 |
| both | b's own term along D, in units of D's length: mean over the pairs of groups | -0.03 | +0.31 | -0.04 | +0.43 | +0.14 | -0.38 | -0.33 | -0.18 |
| both | c's own term along D, in units of D's length: mean over the pairs of groups | +0.01 | -0.76 | -0.45 | +0.60 | -0.14 | -1.07 | -0.99 | -0.75 |
| both | a's own term along D: ratio of sums over the pairs of groups | +0.13 | +0.65 | -0.08 | +0.26 | +0.09 | -0.37 | -0.36 | -0.21 |
| both | b's own term along D: ratio of sums over the pairs of groups | -0.06 | +0.28 | -0.24 | +0.31 | +0.07 | -0.40 | -0.34 | -0.16 |
| both | c's own term along D: ratio of sums over the pairs of groups | +0.03 | -0.82 | -0.34 | +0.49 | -0.25 | -1.10 | -0.99 | -0.71 |
| both | gate-word part of the ac term: mean length over the mean length of D | 1.08 | 0.94 | 1.00 | 1.19 | 1.49 | 1.58 | 1.58 | 1.52 |
| both | gate-word part of the bc term: mean length over the mean length of D | 1.09 | 0.95 | 1.02 | 1.15 | 1.36 | 1.44 | 1.47 | 1.39 |
| both | a's own term along the gate-word part of the ac term: ratio of sums | -0.13 | +0.24 | -0.50 | -0.05 | -0.44 | -0.60 | -0.46 | -0.35 |
| both | b's own term along the gate-word part of the ac term: ratio of sums | +0.01 | -0.28 | -0.69 | -0.16 | -0.28 | -0.46 | -0.37 | -0.26 |
| both | c's own term along the gate-word part of the ac term: ratio of sums | -0.19 | -0.42 | -0.49 | -0.38 | -0.89 | -1.18 | -0.94 | -0.75 |
| both | a's own term along the gate-word part of the bc term: ratio of sums | -0.18 | -0.20 | -0.76 | -0.14 | -0.24 | -0.48 | -0.38 | -0.32 |
| both | b's own term along the gate-word part of the bc term: ratio of sums | +0.03 | +0.01 | -0.59 | +0.06 | -0.29 | -0.54 | -0.39 | -0.30 |
| both | c's own term along the gate-word part of the bc term: ratio of sums | -0.11 | -0.07 | -0.45 | -0.22 | -0.77 | -1.20 | -0.94 | -0.79 |
| both | D: cosine between two pairs of groups on different input lines | -0.05 | -0.07 | +0.18 | +0.46 | +0.58 | +0.57 | +0.58 | +0.52 |
| both | D: cosine between two pairs of groups on the same two lines in the other order | +0.16 | +0.24 | +0.61 | +0.76 | +0.82 | +0.84 | +0.85 | +0.84 |
| both | number of distinct D among the 12 pairs of groups | 12 | 12 | 12 | 12 | 12 | 12 | 12 | 12 |

The pair term with AND and with OR as the middle gate on the same lines, over every layer of a range and the three tokens (end of the middle gate's line, the token that names the middle gate, last prompt token): range of the cosine between the two terms, and of the length of the gate-word part over the length of the term.

| layers | cosine between the AND and the OR version | gate-word part: length over the ab term |
|---|---|---|
| 8 to 16 | +0.76 to +0.98 | 0.22 to 0.70 |
| 24 to 31 | +0.48 to +0.84 | 0.56 to 1.07 |

Single-input terms compared between two groups whose middle gate lines differ (cosine): the same input line in the same role, as a against as b, and as an operand of the middle gate against as c; another input line in the same role, and across roles.

Token: middle gate's line, newline

| form | terms compared | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L31 |
|---|---|---|---|---|---|---|---|---|---|
| AND>OR | same input line, same role | 0.77 | 0.93 | 0.88 | 0.87 | 0.88 | 0.88 | 0.86 | 0.81 |
| AND>OR | same input line, a against b | 0.80 | 0.92 | 0.84 | 0.83 | 0.82 | 0.81 | 0.79 | 0.73 |
| AND>OR | same input line, operand of the middle gate against c | 0.80 | 0.92 | 0.72 | 0.72 | 0.73 | 0.72 | 0.69 | 0.58 |
| AND>OR | another input line, same role (a or b) | 0.45 | 0.40 | 0.40 | 0.43 | 0.38 | 0.29 | 0.25 | 0.14 |
| AND>OR | another input line, a against b | 0.46 | 0.39 | 0.39 | 0.41 | 0.37 | 0.29 | 0.26 | 0.18 |
| AND>OR | another input line, c against c | 0.44 | 0.38 | 0.24 | 0.23 | 0.19 | 0.08 | 0.04 | 0.11 |
| AND>OR | another input line, operand of the middle gate against c | 0.46 | 0.38 | 0.23 | 0.25 | 0.23 | 0.14 | 0.10 | 0.06 |
| OR>AND | same input line, same role | 0.76 | 0.96 | 0.93 | 0.93 | 0.93 | 0.93 | 0.93 | 0.94 |
| OR>AND | same input line, a against b | 0.79 | 0.95 | 0.90 | 0.90 | 0.88 | 0.89 | 0.88 | 0.88 |
| OR>AND | same input line, operand of the middle gate against c | 0.80 | 0.95 | 0.83 | 0.83 | 0.84 | 0.84 | 0.84 | 0.86 |
| OR>AND | another input line, same role (a or b) | 0.46 | 0.47 | 0.47 | 0.47 | 0.40 | 0.24 | 0.20 | 0.16 |
| OR>AND | another input line, a against b | 0.45 | 0.47 | 0.46 | 0.46 | 0.39 | 0.24 | 0.19 | 0.15 |
| OR>AND | another input line, c against c | 0.47 | 0.45 | 0.37 | 0.37 | 0.29 | 0.14 | 0.10 | 0.17 |
| OR>AND | another input line, operand of the middle gate against c | 0.46 | 0.46 | 0.36 | 0.36 | 0.30 | 0.15 | 0.11 | 0.13 |

Token: last gate line, the token that names the middle gate

| form | terms compared | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L31 |
|---|---|---|---|---|---|---|---|---|---|
| AND>OR | same input line, same role | 0.41 | 0.85 | 0.78 | 0.75 | 0.69 | 0.63 | 0.60 | 0.58 |
| AND>OR | same input line, a against b | 0.37 | 0.84 | 0.78 | 0.75 | 0.68 | 0.61 | 0.58 | 0.55 |
| AND>OR | same input line, operand of the middle gate against c | 0.40 | 0.84 | 0.58 | 0.56 | 0.50 | 0.45 | 0.44 | 0.44 |
| AND>OR | another input line, same role (a or b) | 0.19 | 0.12 | 0.47 | 0.42 | 0.40 | 0.32 | 0.28 | 0.28 |
| AND>OR | another input line, a against b | 0.17 | 0.11 | 0.46 | 0.41 | 0.38 | 0.30 | 0.25 | 0.25 |
| AND>OR | another input line, c against c | 0.22 | 0.07 | 0.32 | 0.24 | 0.22 | 0.19 | 0.18 | 0.17 |
| AND>OR | another input line, operand of the middle gate against c | 0.19 | 0.09 | 0.26 | 0.21 | 0.20 | 0.15 | 0.13 | 0.14 |
| OR>AND | same input line, same role | 0.37 | 0.83 | 0.79 | 0.77 | 0.70 | 0.64 | 0.61 | 0.58 |
| OR>AND | same input line, a against b | 0.42 | 0.81 | 0.80 | 0.77 | 0.69 | 0.62 | 0.59 | 0.55 |
| OR>AND | same input line, operand of the middle gate against c | 0.35 | 0.79 | 0.64 | 0.62 | 0.56 | 0.50 | 0.47 | 0.45 |
| OR>AND | another input line, same role (a or b) | 0.22 | 0.17 | 0.45 | 0.40 | 0.38 | 0.30 | 0.27 | 0.26 |
| OR>AND | another input line, a against b | 0.22 | 0.16 | 0.44 | 0.39 | 0.36 | 0.27 | 0.23 | 0.23 |
| OR>AND | another input line, c against c | 0.18 | 0.13 | 0.39 | 0.32 | 0.30 | 0.25 | 0.24 | 0.27 |
| OR>AND | another input line, operand of the middle gate against c | 0.21 | 0.14 | 0.33 | 0.27 | 0.26 | 0.20 | 0.17 | 0.18 |

Token: last prompt token

| form | terms compared | L4 | L8 | L12 | L16 | L20 | L24 | L28 | L31 |
|---|---|---|---|---|---|---|---|---|---|
| AND>OR | same input line, same role | 0.62 | 0.97 | 0.97 | 0.90 | 0.90 | 0.90 | 0.90 | 0.89 |
| AND>OR | same input line, a against b | 0.64 | 0.97 | 0.96 | 0.89 | 0.89 | 0.90 | 0.89 | 0.88 |
| AND>OR | same input line, operand of the middle gate against c | 0.64 | 0.97 | 0.93 | 0.80 | 0.77 | 0.79 | 0.78 | 0.78 |
| AND>OR | another input line, same role (a or b) | 0.54 | 0.49 | 0.66 | 0.52 | 0.63 | 0.69 | 0.70 | 0.67 |
| AND>OR | another input line, a against b | 0.54 | 0.49 | 0.65 | 0.48 | 0.61 | 0.67 | 0.68 | 0.65 |
| AND>OR | another input line, c against c | 0.53 | 0.47 | 0.65 | 0.51 | 0.75 | 0.80 | 0.78 | 0.73 |
| AND>OR | another input line, operand of the middle gate against c | 0.54 | 0.48 | 0.63 | 0.45 | 0.61 | 0.67 | 0.66 | 0.63 |
| OR>AND | same input line, same role | 0.62 | 0.98 | 0.97 | 0.91 | 0.92 | 0.93 | 0.91 | 0.91 |
| OR>AND | same input line, a against b | 0.63 | 0.97 | 0.96 | 0.88 | 0.90 | 0.91 | 0.89 | 0.89 |
| OR>AND | same input line, operand of the middle gate against c | 0.63 | 0.97 | 0.92 | 0.80 | 0.83 | 0.84 | 0.81 | 0.80 |
| OR>AND | another input line, same role (a or b) | 0.49 | 0.47 | 0.64 | 0.51 | 0.58 | 0.60 | 0.55 | 0.55 |
| OR>AND | another input line, a against b | 0.48 | 0.47 | 0.63 | 0.47 | 0.55 | 0.58 | 0.53 | 0.52 |
| OR>AND | another input line, c against c | 0.54 | 0.47 | 0.69 | 0.62 | 0.74 | 0.78 | 0.79 | 0.78 |
| OR>AND | another input line, operand of the middle gate against c | 0.52 | 0.47 | 0.63 | 0.50 | 0.63 | 0.67 | 0.65 | 0.63 |

### Pretrained LM: two-level circuits, the middle gate's line moved along the gate-word part of its pair term (lm_depth2_edit_coder3b.json; 192 prompts; solved examples drawn with seed 7)

Accuracy 0.87. The edit holds the token's state at every layer at its unedited state plus the shift of that layer, with the sign that writes the other value of the middle gate. 'open': the last gate lets the middle gate through (OR with c = 0, AND with c = 1), so the circuit's answer changes with the gate's value; 'hidden': it does not. Shift: mean change of the logit difference, counted positive towards the value written, with its standard error. Answers that change: among the prompts the unedited model answers correctly (a logit difference of exactly 0 after the edit counts one half). Against the stored unedited run, 0 of 192 logit differences differ (largest difference 0.000). With no shift the largest change of a logit difference is 0.000 (0 prompts).

| shift | token | open: shift (prompts) | hidden: shift (prompts) | open: answers that change (prompts) | hidden: answers that change (prompts) |
|---|---|---|---|---|---|
| no shift (the edit's own error) | end of the middle gate's line | +0.00 ± 0.00 (96) | +0.00 ± 0.00 (96) | 0.00 (84) | 0.00 (80) |
| 2D: the gate-word part of the pair term, as a stored value would move | end of the middle gate's line | +0.00 ± 0.01 (96) | +0.03 ± 0.01 (96) | 0.00 (84) | 0.00 (80) |
| 4D | end of the middle gate's line | +0.03 ± 0.01 (96) | +0.05 ± 0.01 (96) | 0.02 (84) | 0.00 (80) |
| a random direction with the length of 2D | end of the middle gate's line | +0.01 ± 0.01 (96) | +0.02 ± 0.01 (96) | 0.00 (84) | 0.01 (80) |
| the same difference for the pair term of a and c, which the gate does not compute | end of the middle gate's line | -0.01 ± 0.01 (96) | +0.02 ± 0.01 (96) | 0.01 (84) | 0.00 (80) |
| the class-mean difference of the gate's value in the prompt's own group | end of the middle gate's line | +0.07 ± 0.01 (96) | +0.10 ± 0.01 (96) | 0.01 (84) | 0.00 (80) |
| the token's state from the prompt with a flipped (only where that changes the gate) | end of the middle gate's line | +0.07 ± 0.01 (48) | +0.09 ± 0.02 (48) | 0.01 (39) | 0.00 (46) |
| 2D: the gate-word part of the pair term, as a stored value would move | second operand and end of the middle gate's line | +0.05 ± 0.01 (96) | +0.05 ± 0.01 (96) | 0.02 (84) | 0.00 (80) |
| the class-mean difference of the gate's value in the prompt's own group | second operand and end of the middle gate's line | +0.27 ± 0.02 (96) | +0.28 ± 0.02 (96) | 0.05 (84) | 0.00 (80) |
| 2D: the gate-word part of the pair term, as a stored value would move | the token that names the middle gate in the last gate's line | -0.02 ± 0.01 (96) | -0.01 ± 0.01 (96) | 0.01 (84) | 0.00 (80) |
| a random direction with the length of 2D | second operand and end of the middle gate's line | -0.00 ± 0.01 (96) | +0.01 ± 0.01 (96) | 0.01 (84) | 0.01 (80) |
| a random direction with the length of 2D | the token that names the middle gate in the last gate's line | -0.01 ± 0.01 (96) | -0.01 ± 0.01 (96) | 0.01 (84) | 0.00 (80) |
| the unedited prompt with a flipped, where that changes the gate | – | +1.34 ± 0.14 (24 pairs) | +1.53 ± 0.09 (24 pairs) | 0.82 (39) | 0.03 (46) |
| the unedited prompt with a flipped, where the gate stays as it is | – | +0.99 ± 0.07 (24 pairs) | +1.09 ± 0.13 (24 pairs) | – | – |
| the difference of the last two rows within each set of four prompts (same group, same c): the part of the real change that goes with the gate | – | +0.35 ± 0.12 (24 sets) | +0.44 ± 0.17 (24 sets) | – | – |

The rows for the unedited prompt count every pair of prompts once (a = 0 and a = 1, everything else equal; the shift is counted towards a = 1, which is the gate's new value where the gate changes). Before referee E's report the script entered every pair from both sides, which gave the same means and a standard error too small by the factor 1.43 (finding 10); the script and this table now count every pair once. The values stored in the result file agree with these.

Answers that change, counted: changes of sign, and prompts that the edit moves onto a logit difference of exactly zero (each of those counts one half in the shares above), among the prompts answered correctly without the edit.

| shift | token | open: changes of sign | open: onto a tie | open: prompts | hidden: changes of sign | hidden: onto a tie | hidden: prompts |
|---|---|---|---|---|---|---|---|
| no shift (the edit's own error) | end of the middle gate's line | 0 | 0 | 84 | 0 | 0 | 80 |
| 2D: the gate-word part of the pair term, as a stored value would move | end of the middle gate's line | 0 | 0 | 84 | 0 | 0 | 80 |
| 4D | end of the middle gate's line | 0 | 3 | 84 | 0 | 0 | 80 |
| a random direction with the length of 2D | end of the middle gate's line | 0 | 0 | 84 | 0 | 1 | 80 |
| the same difference for the pair term of a and c, which the gate does not compute | end of the middle gate's line | 0 | 1 | 84 | 0 | 0 | 80 |
| the class-mean difference of the gate's value in the prompt's own group | end of the middle gate's line | 0 | 2 | 84 | 0 | 0 | 80 |
| the token's state from the prompt with a flipped (only where that changes the gate) | end of the middle gate's line | 0 | 1 | 39 | 0 | 0 | 46 |
| 2D: the gate-word part of the pair term, as a stored value would move | second operand and end of the middle gate's line | 0 | 3 | 84 | 0 | 0 | 80 |
| the class-mean difference of the gate's value in the prompt's own group | second operand and end of the middle gate's line | 2 | 4 | 84 | 0 | 0 | 80 |
| 2D: the gate-word part of the pair term, as a stored value would move | the token that names the middle gate in the last gate's line | 0 | 1 | 84 | 0 | 0 | 80 |
| a random direction with the length of 2D | second operand and end of the middle gate's line | 0 | 1 | 84 | 0 | 1 | 80 |
| a random direction with the length of 2D | the token that names the middle gate in the last gate's line | 0 | 1 | 84 | 0 | 0 | 80 |

By the pair of input lines that the middle gate reads: the part of the real change that goes with the gate (all sets, then where the last gate reads the middle gate and where it hides it), and the shift of four edits (mean ± standard error over the 64 prompts of the pair of lines, reads and hides together).

| the middle gate reads | part of the real change that goes with the gate | where the last gate reads the gate | where it hides it | 2D at the end of the line | 2D at the line's two tokens | 2D at the token that names the gate | class-mean difference at the line's two tokens |
|---|---|---|---|---|---|---|---|
| var1 and var2 | +0.85 ± 0.17 (16 sets) | +0.52 | +1.19 | +0.01 ± 0.01 | +0.03 ± 0.01 | -0.03 ± 0.01 | +0.35 ± 0.03 |
| var1 and var3 | -0.05 ± 0.11 (16 sets) | -0.09 | +0.00 | +0.03 ± 0.01 | +0.05 ± 0.01 | +0.00 ± 0.01 | +0.25 ± 0.02 |
| var2 and var3 | +0.38 ± 0.18 (16 sets) | +0.62 | +0.12 | +0.01 ± 0.01 | +0.07 ± 0.01 | -0.01 ± 0.01 | +0.24 ± 0.02 |

Over all 48 sets the part that goes with the gate is +0.39 ± 0.10; with the 24 groups as the units (a group has two of the sets) it is +0.39 ± 0.11; with the three pairs of input lines as the units it is +0.39 ± 0.26 (2 degrees of freedom), 1.5 standard errors from zero.

By the pair of input lines and the word of the middle gate. A group is the 8 prompts with the same two gate words, the same lines for a and b and the same operand slot; it has two sets of four prompts, one where the last gate reads the middle gate and one where it hides it. The part that goes with the gate is positive when the interaction of a and b has the sign that this gate word gives it. Mean ± standard error over the groups; the edits over the prompts of the cell (reads and hides together).

| the middle gate reads | middle gate | part of the real change that goes with the gate | where the last gate reads the gate | where it hides it | reads minus hides, within group | 2D at the end of the line | 2D at the line's two tokens | 2D at the token that names the gate | prompts | 2D at the end of the line, where the last gate reads the gate | 2D at the line's two tokens, where it reads the gate | 2D at the token that names the gate, where it reads the gate | prompts where it reads the gate | 4D at the end of the line (all prompts of the cell) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| var1 and var2 | AND | +1.00 ± 0.12 (4 groups) | +1.16 ± 0.24 | +0.84 ± 0.03 | +0.31 ± 0.24 | +0.02 ± 0.02 | +0.05 ± 0.02 | -0.02 ± 0.01 | 32 | -0.02 ± 0.01 | +0.03 ± 0.03 | -0.02 ± 0.02 | 16 | +0.03 ± 0.02 |
| var1 and var2 | OR | +0.70 ± 0.05 (4 groups) | -0.12 ± 0.05 | +1.53 ± 0.13 | -1.66 ± 0.16 | +0.00 ± 0.01 | +0.01 ± 0.02 | -0.03 ± 0.02 | 32 | +0.01 ± 0.02 | +0.02 ± 0.03 | -0.05 ± 0.02 | 16 | +0.05 ± 0.02 |
| var1 and var3 | AND | -0.19 ± 0.12 (4 groups) | +0.03 ± 0.28 | -0.41 ± 0.09 | +0.44 ± 0.33 | +0.02 ± 0.01 | +0.03 ± 0.02 | -0.01 ± 0.01 | 32 | +0.01 ± 0.02 | +0.03 ± 0.02 | +0.01 ± 0.02 | 16 | +0.05 ± 0.02 |
| var1 and var3 | OR | +0.09 ± 0.08 (4 groups) | -0.22 ± 0.08 | +0.41 ± 0.08 | -0.62 ± 0.00 | +0.04 ± 0.01 | +0.07 ± 0.01 | +0.01 ± 0.01 | 32 | +0.01 ± 0.01 | +0.06 ± 0.02 | +0.00 ± 0.02 | 16 | +0.09 ± 0.02 |
| var2 and var3 | AND | -0.11 ± 0.14 (4 groups) | +0.44 ± 0.08 | -0.66 ± 0.31 | +1.09 ± 0.37 | -0.02 ± 0.01 | +0.04 ± 0.02 | -0.03 ± 0.01 | 32 | -0.02 ± 0.01 | +0.03 ± 0.03 | -0.02 ± 0.01 | 16 | -0.04 ± 0.02 |
| var2 and var3 | OR | +0.86 ± 0.03 (4 groups) | +0.81 ± 0.08 | +0.91 ± 0.09 | -0.09 ± 0.16 | +0.03 ± 0.01 | +0.11 ± 0.02 | +0.00 ± 0.01 | 32 | +0.03 ± 0.02 | +0.11 ± 0.02 | -0.01 ± 0.02 | 16 | +0.04 ± 0.01 |

The last column is the edit of twice the length. If an AND's and an OR's value lay on two different directions, D would hold half of each and 2D would write half a value; 4D would then write a whole one (referee H).

The same part by pair of input lines, both gate words together, with the groups as the units; and by the value of c. With c = 0 an OR as last gate reads the middle gate and an AND as last gate hides it; with c = 1 it is the other way round. So the column for c = 0 averages the sets where an AND in the middle is read and the sets where an OR in the middle is hidden.

| the middle gate reads | part of the real change that goes with the gate | where c = 0 | where c = 1 | c = 0 minus c = 1, within group |
|---|---|---|---|---|
| var1 and var2 | +0.85 ± 0.08 (8 groups) | +1.34 ± 0.14 | +0.36 ± 0.19 | +0.98 ± 0.29 |
| var1 and var3 | -0.05 ± 0.09 (8 groups) | +0.22 ± 0.15 | -0.31 ± 0.07 | +0.53 ± 0.16 |
| var2 and var3 | +0.38 ± 0.19 (8 groups) | +0.67 ± 0.11 | +0.08 ± 0.32 | +0.59 ± 0.26 |

The interaction of a and b in the logit difference itself, by the word of the middle gate and the value of c: ld(1, 1) − ld(1, 0) − ld(0, 1) + ld(0, 0) over the values of a and b, counted with AND's sign under both words, so an interaction that follows the word is positive under AND and negative under OR. In the circuit it is +1 under AND and 0 under OR where c = 0, and 0 under AND and −1 under OR where c = 1 (in units of the answer), so half the difference between the words is +0.5 at both values of c. Mean ± standard error over the four groups of the cell; for the last two columns over the four pairs of groups (the same lines for a and b and the same operand slot under the two forms). Half the difference between the words is the part that follows the word (it is the part of the real change that goes with the gate, both words together); the mean of the two words is an interaction that the word does not change, and the part per word counts it for the AND and against the OR.

| the middle gate reads | value of c | AND in the middle | OR in the middle | half the difference between the words | mean of the two words | pairs of groups in which half the difference is positive |
|---|---|---|---|---|---|---|
| var1 and var2 | c = 0 | +1.16 ± 0.24 | -1.53 ± 0.13 | +1.34 ± 0.17 | -0.19 ± 0.08 | 4 of 4 |
| var1 and var2 | c = 1 | +0.84 ± 0.03 | +0.12 ± 0.05 | +0.36 ± 0.04 | +0.48 ± 0.02 | 4 of 4 |
| var1 and var2 | both | +1.00 ± 0.12 | -0.70 ± 0.05 | +0.85 ± 0.08 | +0.15 ± 0.05 | 4 of 4 |
| var1 and var3 | c = 0 | +0.03 ± 0.28 | -0.41 ± 0.08 | +0.22 ± 0.12 | -0.19 ± 0.16 | 3 of 4 |
| var1 and var3 | c = 1 | -0.41 ± 0.09 | +0.22 ± 0.08 | -0.31 ± 0.08 | -0.09 ± 0.02 | 0 of 4 |
| var1 and var3 | both | -0.19 ± 0.12 | -0.09 ± 0.08 | -0.05 ± 0.06 | -0.14 ± 0.08 | 2 of 4 |
| var2 and var3 | c = 0 | +0.44 ± 0.08 | -0.91 ± 0.09 | +0.67 ± 0.02 | -0.23 ± 0.09 | 4 of 4 |
| var2 and var3 | c = 1 | -0.66 ± 0.31 | -0.81 ± 0.08 | +0.08 ± 0.16 | -0.73 ± 0.17 | 2 of 4 |
| var2 and var3 | both | -0.11 ± 0.14 | -0.86 ± 0.03 | +0.38 ± 0.07 | -0.48 ± 0.06 | 4 of 4 |

Half the difference between the words at the two values of c side by side, and the first minus the second within each pair of groups (mean ± standard error over the four pairs of groups; in the circuit the two halves are equal and their difference is 0). The last column: the half where c = 0 as a share of the sum of the two halves, given where both are positive (referee H, findings 1 and 2).

| the middle gate reads | half the difference where c = 0 | where c = 1 | c = 0 minus c = 1 | pairs of groups in which c = 0 minus c = 1 is positive | share where c = 0 |
|---|---|---|---|---|---|
| var1 and var2 | +1.34 ± 0.17 | +0.36 ± 0.04 | +0.98 ± 0.19 | 4 of 4 | 0.79 |
| var1 and var3 | +0.22 ± 0.12 | -0.31 ± 0.08 | +0.53 ± 0.17 | 4 of 4 | – |
| var2 and var3 | +0.67 ± 0.02 | +0.08 ± 0.16 | +0.59 ± 0.16 | 4 of 4 | 0.90 |

The part of the real change that goes with the gate where c = 0 minus the same part where c = 1, by the word of the middle gate, within group. With an AND in the middle this is reads minus hides, so the two readings (the part follows c; the part follows the last gate) give it the same sign; with an OR in the middle it is hides minus reads, and only there do the two readings differ. In the circuit it is +1 with an AND and −1 with an OR. The last columns: the shift of 2D in the prompts of the cell where c = 0, and where c = 1 (mean ± standard error over those prompts).

| the middle gate reads | middle gate | c = 0 minus c = 1, within group | reads minus hides, within group | groups | 2D at the end of the line, where c = 0 | 2D at the line's two tokens, where c = 0 | 2D at the token that names the gate, where c = 0 | prompts where c = 0 | 2D at the end of the line, where c = 1 | 2D at the line's two tokens, where c = 1 | 2D at the token that names the gate, where c = 1 | prompts where c = 1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| var1 and var2 | AND | +0.31 ± 0.24 | +0.31 ± 0.24 | 4 | -0.02 ± 0.01 | +0.03 ± 0.03 | -0.02 ± 0.02 | 16 | +0.05 ± 0.03 | +0.08 ± 0.02 | -0.02 ± 0.03 | 16 |
| var1 and var2 | OR | +1.66 ± 0.16 | -1.66 ± 0.16 | 4 | +0.00 ± 0.02 | +0.00 ± 0.03 | -0.01 ± 0.02 | 16 | +0.01 ± 0.02 | +0.02 ± 0.03 | -0.05 ± 0.02 | 16 |
| var1 and var3 | AND | +0.44 ± 0.33 | +0.44 ± 0.33 | 4 | +0.01 ± 0.02 | +0.03 ± 0.02 | +0.01 ± 0.02 | 16 | +0.03 ± 0.02 | +0.02 ± 0.02 | -0.02 ± 0.02 | 16 |
| var1 and var3 | OR | +0.62 ± 0.00 | -0.62 ± 0.00 | 4 | +0.07 ± 0.02 | +0.08 ± 0.02 | +0.02 ± 0.02 | 16 | +0.01 ± 0.01 | +0.06 ± 0.02 | +0.00 ± 0.02 | 16 |
| var2 and var3 | AND | +1.09 ± 0.37 | +1.09 ± 0.37 | 4 | -0.02 ± 0.01 | +0.03 ± 0.03 | -0.02 ± 0.01 | 16 | -0.01 ± 0.02 | +0.05 ± 0.02 | -0.03 ± 0.02 | 16 |
| var2 and var3 | OR | +0.09 ± 0.16 | -0.09 ± 0.16 | 4 | +0.02 ± 0.02 | +0.10 ± 0.02 | +0.01 ± 0.02 | 16 | +0.03 ± 0.02 | +0.11 ± 0.02 | -0.01 ± 0.02 | 16 |

Over all 24 groups: c = 0 minus c = 1 is +0.70 ± 0.14; reads minus hides is -0.09 ± 0.20 (positive in 11 of 24 groups). By the word of the middle gate, reads minus hides is +0.61 ± 0.20 over the 12 groups with an AND (positive in 9 of 12) and -0.79 ± 0.21 over the 12 groups with an OR (positive in 2 of 12); a model that computed the circuit would have it positive in every group (referee H, finding 6).

The 2D shifts by the value of c, set against half the difference between the words at that value: the range of the six mean shifts (two words, three places) and of their standard errors (16 prompts each). A stored value that entered the output with the size of half the difference would be shifted by that amount, with its sign (referee H, finding 1).

| the middle gate reads | 2D shifts where c = 0 | their standard errors | 2D shifts where c = 1 | their standard errors | half the difference where c = 0 | half the difference where c = 1 |
|---|---|---|---|---|---|---|
| var1 and var2 | -0.02 to +0.03 | 0.01 to 0.03 | -0.05 to +0.08 | 0.02 to 0.03 | +1.34 ± 0.17 | +0.36 ± 0.04 |
| var1 and var3 | +0.01 to +0.08 | 0.02 to 0.02 | -0.02 to +0.06 | 0.01 to 0.02 | +0.22 ± 0.12 | -0.31 ± 0.08 |
| var2 and var3 | -0.02 to +0.10 | 0.01 to 0.03 | -0.03 to +0.11 | 0.02 to 0.02 | +0.67 ± 0.02 | +0.08 ± 0.16 |

The two forms by cell: the mean logit difference of the four prompts of a cell (a, b, c) under (a AND b) OR c and under (a OR b) AND c, by the pair of input lines that the middle gate reads, and their difference. The circuit's answers differ in two cells, (0, 0, 1) and (1, 1, 0), by 1 in each. Mean ± standard error over the four prompts (one per group). The difference between the forms is taken within the four pairs of groups (the same lines for a and b and the same operand slot under the two forms), mean ± standard error over the four; the next column has the same mean with the standard error that the two forms would give together as independent samples, which an earlier version of the report quoted (referee H, finding 7). The last two columns count the four prompts with a negative, a zero and a positive logit difference.

| the middle gate reads | a, b, c | answer of (a AND b) OR c | answer of (a OR b) AND c | (a AND b) OR c | (a OR b) AND c | difference between the forms, within pairs of groups | the same, forms taken as independent samples | (a AND b) OR c: negative, zero, positive | (a OR b) AND c: negative, zero, positive |
|---|---|---|---|---|---|---|---|---|---|
| var1 and var2 | 0, 0, 0 | 0 | 0 | -2.06 ± 0.19 | -2.62 ± 0.15 | +0.56 ± 0.12 | +0.56 ± 0.25 | 4, 0, 0 | 4, 0, 0 |
| var1 and var2 | 1, 0, 0 | 0 | 0 | -0.75 ± 0.41 | -0.69 ± 0.26 | -0.06 ± 0.15 | -0.06 ± 0.48 | 3, 0, 1 | 4, 0, 0 |
| var1 and var2 | 0, 1, 0 | 0 | 0 | -0.69 ± 0.15 | -0.62 ± 0.18 | -0.06 ± 0.15 | -0.06 ± 0.24 | 4, 0, 0 | 4, 0, 0 |
| var1 and var2 | 0, 0, 1 | 1 | 0 | +0.75 ± 0.07 | +0.16 ± 0.09 | +0.59 ± 0.13 | +0.59 ± 0.12 | 0, 0, 4 | 0, 2, 2 |
| var1 and var2 | 1, 1, 0 | 1 | 0 | +1.78 ± 0.25 | -0.22 ± 0.14 | +2.00 ± 0.17 | +2.00 ± 0.28 | 0, 0, 4 | 3, 0, 1 |
| var1 and var2 | 1, 0, 1 | 1 | 1 | +1.31 ± 0.13 | +0.88 ± 0.05 | +0.44 ± 0.18 | +0.44 ± 0.14 | 0, 0, 4 | 0, 0, 4 |
| var1 and var2 | 0, 1, 1 | 1 | 1 | +1.53 ± 0.21 | +0.94 ± 0.11 | +0.59 ± 0.19 | +0.59 ± 0.23 | 0, 0, 4 | 0, 0, 4 |
| var1 and var2 | 1, 1, 1 | 1 | 1 | +2.94 ± 0.08 | +1.78 ± 0.11 | +1.16 ± 0.13 | +1.16 ± 0.13 | 0, 0, 4 | 0, 0, 4 |
| var1 and var3 | 0, 0, 0 | 0 | 0 | -1.50 ± 0.11 | -2.66 ± 0.09 | +1.16 ± 0.14 | +1.16 ± 0.15 | 4, 0, 0 | 4, 0, 0 |
| var1 and var3 | 1, 0, 0 | 0 | 0 | -0.34 ± 0.30 | -1.03 ± 0.03 | +0.69 ± 0.28 | +0.69 ± 0.30 | 3, 0, 1 | 4, 0, 0 |
| var1 and var3 | 0, 1, 0 | 0 | 0 | -0.41 ± 0.24 | -0.94 ± 0.04 | +0.53 ± 0.27 | +0.53 ± 0.24 | 3, 0, 1 | 4, 0, 0 |
| var1 and var3 | 0, 0, 1 | 1 | 0 | +0.12 ± 0.05 | -0.03 ± 0.06 | +0.16 ± 0.09 | +0.16 ± 0.08 | 0, 1, 3 | 2, 1, 1 |
| var1 and var3 | 1, 1, 0 | 1 | 0 | +0.78 ± 0.06 | +0.28 ± 0.06 | +0.50 ± 0.11 | +0.50 ± 0.08 | 0, 0, 4 | 0, 0, 4 |
| var1 and var3 | 1, 0, 1 | 1 | 1 | +1.59 ± 0.03 | +0.50 ± 0.05 | +1.09 ± 0.06 | +1.09 ± 0.06 | 0, 0, 4 | 0, 0, 4 |
| var1 and var3 | 0, 1, 1 | 1 | 1 | +1.66 ± 0.06 | +0.53 ± 0.08 | +1.12 ± 0.11 | +1.12 ± 0.10 | 0, 0, 4 | 0, 0, 4 |
| var1 and var3 | 1, 1, 1 | 1 | 1 | +2.72 ± 0.06 | +1.28 ± 0.11 | +1.44 ± 0.15 | +1.44 ± 0.12 | 0, 0, 4 | 0, 0, 4 |
| var2 and var3 | 0, 0, 0 | 0 | 0 | -1.50 ± 0.26 | -2.16 ± 0.09 | +0.66 ± 0.22 | +0.66 ± 0.27 | 4, 0, 0 | 4, 0, 0 |
| var2 and var3 | 1, 0, 0 | 0 | 0 | -0.38 ± 0.18 | -0.22 ± 0.17 | -0.16 ± 0.21 | -0.16 ± 0.25 | 3, 1, 0 | 2, 1, 1 |
| var2 and var3 | 0, 1, 0 | 0 | 0 | -0.22 ± 0.16 | -0.41 ± 0.18 | +0.19 ± 0.21 | +0.19 ± 0.24 | 2, 1, 1 | 4, 0, 0 |
| var2 and var3 | 0, 0, 1 | 1 | 0 | -0.53 ± 0.24 | -0.78 ± 0.06 | +0.25 ± 0.26 | +0.25 ± 0.24 | 4, 0, 0 | 4, 0, 0 |
| var2 and var3 | 1, 1, 0 | 1 | 0 | +1.34 ± 0.14 | +0.62 ± 0.05 | +0.72 ± 0.09 | +0.72 ± 0.15 | 0, 0, 4 | 0, 0, 4 |
| var2 and var3 | 1, 0, 1 | 1 | 1 | +1.34 ± 0.28 | +0.81 ± 0.11 | +0.53 ± 0.17 | +0.53 ± 0.30 | 0, 0, 4 | 0, 0, 4 |
| var2 and var3 | 0, 1, 1 | 1 | 1 | +1.34 ± 0.21 | +0.75 ± 0.15 | +0.59 ± 0.06 | +0.59 ± 0.26 | 0, 0, 4 | 0, 0, 4 |
| var2 and var3 | 1, 1, 1 | 1 | 1 | +2.56 ± 0.04 | +1.53 ± 0.06 | +1.03 ± 0.09 | +1.03 ± 0.07 | 0, 0, 4 | 0, 0, 4 |

Cells (of 8) in which the mean logit difference has the sign of the circuit's answer: gate on var1 and var2: 8 under (a AND b) OR c, 7 under (a OR b) AND c; gate on var1 and var3: 8 under (a AND b) OR c, 7 under (a OR b) AND c; gate on var2 and var3: 7 under (a AND b) OR c, 7 under (a OR b) AND c.
The difference between the forms in the interaction where c = 0 is d(1, 1, 0) − d(1, 0, 0) − d(0, 1, 0) + d(0, 0, 0), with d the difference between the forms of a cell's mean (it is twice the half difference of the table above). What the cell (1, 1, 0) gives of it: gate on var1 and var2: +2.00 of +2.69 (0.74 of it); gate on var1 and var3: +0.50 of +0.44; gate on var2 and var3: +0.72 of +1.34 (0.53 of it) (referee H, finding 2).

The shift of 2D minus the shift of the random direction at the same tokens, paired by prompt (mean ± standard error over prompts). The random direction is one direction per layer, the same for every prompt, token and place and for both draws (drawn once with seed 0 and given the length of 2D), so the standard error says nothing about how much random directions differ among themselves.

| token | all prompts | where the last gate reads the gate | where it hides it | gate on var1 and var2 | gate on var1 and var3 | gate on var2 and var3 |
|---|---|---|---|---|---|---|
| end of the middle gate's line | +0.003 ± 0.006 (192) | -0.004 ± 0.008 (96) | +0.009 ± 0.009 (96) | -0.002 ± 0.010 (64) | +0.025 ± 0.008 (64) | -0.016 ± 0.011 (64) |
| second operand and end of the middle gate's line | +0.048 ± 0.007 (192) | +0.049 ± 0.009 (96) | +0.047 ± 0.010 (96) | +0.041 ± 0.013 (64) | +0.049 ± 0.010 (64) | +0.055 ± 0.011 (64) |
| the token that names the middle gate in the last gate's line | -0.005 ± 0.006 (192) | -0.012 ± 0.008 (96) | +0.001 ± 0.008 (96) | -0.020 ± 0.011 (64) | +0.010 ± 0.009 (64) | -0.006 ± 0.009 (64) |

The same shifts by form (middle gate > last gate).

| shift | token | AND>OR, open | AND>OR, hidden | OR>AND, open | OR>AND, hidden |
|---|---|---|---|---|---|
| 2D: the gate-word part of the pair term, as a stored value would move | end of the middle gate's line | -0.01 ± 0.01 (48) | +0.03 ± 0.01 (48) | +0.02 ± 0.01 (48) | +0.03 ± 0.01 (48) |
| 4D | end of the middle gate's line | -0.02 ± 0.02 (48) | +0.04 ± 0.02 (48) | +0.07 ± 0.01 (48) | +0.05 ± 0.01 (48) |
| a random direction with the length of 2D | end of the middle gate's line | +0.01 ± 0.01 (48) | +0.02 ± 0.01 (48) | +0.00 ± 0.01 (48) | +0.02 ± 0.01 (48) |
| the same difference for the pair term of a and c, which the gate does not compute | end of the middle gate's line | -0.03 ± 0.01 (48) | +0.01 ± 0.01 (48) | +0.01 ± 0.01 (48) | +0.03 ± 0.01 (48) |
| the class-mean difference of the gate's value in the prompt's own group | end of the middle gate's line | +0.08 ± 0.01 (48) | +0.14 ± 0.02 (48) | +0.07 ± 0.01 (48) | +0.06 ± 0.02 (48) |
| the token's state from the prompt with a flipped (only where that changes the gate) | end of the middle gate's line | +0.10 ± 0.02 (24) | +0.07 ± 0.02 (24) | +0.03 ± 0.02 (24) | +0.10 ± 0.03 (24) |
| 2D: the gate-word part of the pair term, as a stored value would move | second operand and end of the middle gate's line | +0.03 ± 0.01 (48) | +0.05 ± 0.01 (48) | +0.06 ± 0.01 (48) | +0.06 ± 0.01 (48) |
| the class-mean difference of the gate's value in the prompt's own group | second operand and end of the middle gate's line | +0.32 ± 0.03 (48) | +0.36 ± 0.03 (48) | +0.23 ± 0.01 (48) | +0.21 ± 0.02 (48) |
| 2D: the gate-word part of the pair term, as a stored value would move | the token that names the middle gate in the last gate's line | -0.01 ± 0.01 (48) | -0.02 ± 0.01 (48) | -0.02 ± 0.01 (48) | +0.01 ± 0.01 (48) |
| a random direction with the length of 2D | second operand and end of the middle gate's line | -0.00 ± 0.01 (48) | +0.01 ± 0.01 (48) | -0.00 ± 0.01 (48) | +0.00 ± 0.01 (48) |
| a random direction with the length of 2D | the token that names the middle gate in the last gate's line | -0.01 ± 0.01 (48) | -0.03 ± 0.01 (48) | -0.00 ± 0.01 (48) | +0.01 ± 0.01 (48) |

Lengths at the end of the middle gate's line (activation units, mean over prompts), and the cosine between the two shifts.

| quantity | L8 | L16 | L20 | L24 | L28 | L32 |
|---|---|---|---|---|---|---|
| length of 2D | 0.4 | 0.9 | 3.5 | 6.0 | 6.4 | 10.6 |
| length of the class-mean difference of the gate's value | 1.4 | 2.9 | 9.7 | 13.3 | 17.5 | 29.6 |
| cosine between the two | +0.07 | +0.18 | +0.05 | +0.21 | +0.20 | +0.25 |

### Pretrained LM: two-level circuits, the middle gate's line moved along the gate-word part of its pair term (lm_depth2_edit_coder3b_shots8.json; 192 prompts; solved examples drawn with seed 8)

Accuracy 0.82. The edit holds the token's state at every layer at its unedited state plus the shift of that layer, with the sign that writes the other value of the middle gate. 'open': the last gate lets the middle gate through (OR with c = 0, AND with c = 1), so the circuit's answer changes with the gate's value; 'hidden': it does not. Shift: mean change of the logit difference, counted positive towards the value written, with its standard error. Answers that change: among the prompts the unedited model answers correctly (a logit difference of exactly 0 after the edit counts one half). Against the stored unedited run, 0 of 192 logit differences differ (largest difference 0.000). With no shift the largest change of a logit difference is 0.000 (0 prompts).

| shift | token | open: shift (prompts) | hidden: shift (prompts) | open: answers that change (prompts) | hidden: answers that change (prompts) |
|---|---|---|---|---|---|
| no shift (the edit's own error) | end of the middle gate's line | +0.00 ± 0.00 (96) | +0.00 ± 0.00 (96) | 0.00 (78) | 0.00 (75) |
| 2D: the gate-word part of the pair term, as a stored value would move | end of the middle gate's line | -0.01 ± 0.01 (96) | -0.00 ± 0.01 (96) | 0.00 (78) | 0.01 (75) |
| 4D | end of the middle gate's line | -0.00 ± 0.01 (96) | +0.01 ± 0.01 (96) | 0.00 (78) | 0.00 (75) |
| a random direction with the length of 2D | end of the middle gate's line | -0.01 ± 0.01 (96) | -0.00 ± 0.01 (96) | 0.01 (78) | 0.00 (75) |
| the same difference for the pair term of a and c, which the gate does not compute | end of the middle gate's line | -0.01 ± 0.01 (96) | -0.00 ± 0.01 (96) | 0.01 (78) | 0.01 (75) |
| the class-mean difference of the gate's value in the prompt's own group | end of the middle gate's line | +0.05 ± 0.01 (96) | +0.07 ± 0.01 (96) | 0.01 (78) | 0.00 (75) |
| the token's state from the prompt with a flipped (only where that changes the gate) | end of the middle gate's line | +0.03 ± 0.02 (48) | +0.03 ± 0.02 (48) | 0.03 (37) | 0.00 (45) |
| 2D: the gate-word part of the pair term, as a stored value would move | second operand and end of the middle gate's line | +0.04 ± 0.01 (96) | +0.04 ± 0.01 (96) | 0.01 (78) | 0.00 (75) |
| the class-mean difference of the gate's value in the prompt's own group | second operand and end of the middle gate's line | +0.22 ± 0.03 (96) | +0.20 ± 0.02 (96) | 0.06 (78) | 0.00 (75) |
| 2D: the gate-word part of the pair term, as a stored value would move | the token that names the middle gate in the last gate's line | -0.01 ± 0.01 (96) | -0.01 ± 0.01 (96) | 0.00 (78) | 0.00 (75) |
| a random direction with the length of 2D | second operand and end of the middle gate's line | +0.01 ± 0.01 (96) | +0.01 ± 0.01 (96) | 0.00 (78) | 0.00 (75) |
| a random direction with the length of 2D | the token that names the middle gate in the last gate's line | -0.01 ± 0.01 (96) | +0.00 ± 0.01 (96) | 0.00 (78) | 0.00 (75) |
| the unedited prompt with a flipped, where that changes the gate | – | +1.25 ± 0.20 (24 pairs) | +1.16 ± 0.13 (24 pairs) | 0.73 (37) | 0.06 (45) |
| the unedited prompt with a flipped, where the gate stays as it is | – | +1.17 ± 0.17 (24 pairs) | +0.90 ± 0.22 (24 pairs) | – | – |
| the difference of the last two rows within each set of four prompts (same group, same c): the part of the real change that goes with the gate | – | +0.08 ± 0.22 (24 sets) | +0.26 ± 0.15 (24 sets) | – | – |

The rows for the unedited prompt count every pair of prompts once (a = 0 and a = 1, everything else equal; the shift is counted towards a = 1, which is the gate's new value where the gate changes). Before referee E's report the script entered every pair from both sides, which gave the same means and a standard error too small by the factor 1.43 (finding 10); the script and this table now count every pair once. The values stored in the result file agree with these.

Answers that change, counted: changes of sign, and prompts that the edit moves onto a logit difference of exactly zero (each of those counts one half in the shares above), among the prompts answered correctly without the edit.

| shift | token | open: changes of sign | open: onto a tie | open: prompts | hidden: changes of sign | hidden: onto a tie | hidden: prompts |
|---|---|---|---|---|---|---|---|
| no shift (the edit's own error) | end of the middle gate's line | 0 | 0 | 78 | 0 | 0 | 75 |
| 2D: the gate-word part of the pair term, as a stored value would move | end of the middle gate's line | 0 | 0 | 78 | 0 | 1 | 75 |
| 4D | end of the middle gate's line | 0 | 0 | 78 | 0 | 0 | 75 |
| a random direction with the length of 2D | end of the middle gate's line | 0 | 1 | 78 | 0 | 0 | 75 |
| the same difference for the pair term of a and c, which the gate does not compute | end of the middle gate's line | 0 | 1 | 78 | 0 | 1 | 75 |
| the class-mean difference of the gate's value in the prompt's own group | end of the middle gate's line | 0 | 2 | 78 | 0 | 0 | 75 |
| the token's state from the prompt with a flipped (only where that changes the gate) | end of the middle gate's line | 0 | 2 | 37 | 0 | 0 | 45 |
| 2D: the gate-word part of the pair term, as a stored value would move | second operand and end of the middle gate's line | 0 | 2 | 78 | 0 | 0 | 75 |
| the class-mean difference of the gate's value in the prompt's own group | second operand and end of the middle gate's line | 4 | 2 | 78 | 0 | 0 | 75 |
| 2D: the gate-word part of the pair term, as a stored value would move | the token that names the middle gate in the last gate's line | 0 | 0 | 78 | 0 | 0 | 75 |
| a random direction with the length of 2D | second operand and end of the middle gate's line | 0 | 0 | 78 | 0 | 0 | 75 |
| a random direction with the length of 2D | the token that names the middle gate in the last gate's line | 0 | 0 | 78 | 0 | 0 | 75 |

By the pair of input lines that the middle gate reads: the part of the real change that goes with the gate (all sets, then where the last gate reads the middle gate and where it hides it), and the shift of four edits (mean ± standard error over the 64 prompts of the pair of lines, reads and hides together).

| the middle gate reads | part of the real change that goes with the gate | where the last gate reads the gate | where it hides it | 2D at the end of the line | 2D at the line's two tokens | 2D at the token that names the gate | class-mean difference at the line's two tokens |
|---|---|---|---|---|---|---|---|
| var1 and var2 | +0.72 ± 0.31 (16 sets) | +0.52 | +0.92 | -0.03 ± 0.01 | +0.02 ± 0.01 | -0.00 ± 0.01 | +0.24 ± 0.04 |
| var1 and var3 | +0.04 ± 0.12 (16 sets) | -0.16 | +0.23 | +0.01 ± 0.01 | +0.06 ± 0.01 | -0.01 ± 0.01 | +0.19 ± 0.02 |
| var2 and var3 | -0.24 ± 0.15 (16 sets) | -0.11 | -0.38 | -0.01 ± 0.01 | +0.04 ± 0.01 | -0.01 ± 0.01 | +0.20 ± 0.02 |

Over all 48 sets the part that goes with the gate is +0.17 ± 0.13; with the 24 groups as the units (a group has two of the sets) it is +0.17 ± 0.16; with the three pairs of input lines as the units it is +0.17 ± 0.29 (2 degrees of freedom), 0.6 standard errors from zero.

By the pair of input lines and the word of the middle gate. A group is the 8 prompts with the same two gate words, the same lines for a and b and the same operand slot; it has two sets of four prompts, one where the last gate reads the middle gate and one where it hides it. The part that goes with the gate is positive when the interaction of a and b has the sign that this gate word gives it. Mean ± standard error over the groups; the edits over the prompts of the cell (reads and hides together).

| the middle gate reads | middle gate | part of the real change that goes with the gate | where the last gate reads the gate | where it hides it | reads minus hides, within group | 2D at the end of the line | 2D at the line's two tokens | 2D at the token that names the gate | prompts | 2D at the end of the line, where the last gate reads the gate | 2D at the line's two tokens, where it reads the gate | 2D at the token that names the gate, where it reads the gate | prompts where it reads the gate | 4D at the end of the line (all prompts of the cell) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| var1 and var2 | AND | +1.59 ± 0.31 (4 groups) | +2.03 ± 0.53 | +1.16 ± 0.13 | +0.88 ± 0.44 | -0.03 ± 0.01 | +0.02 ± 0.02 | +0.00 ± 0.01 | 32 | -0.02 ± 0.02 | +0.05 ± 0.02 | +0.02 ± 0.02 | 16 | -0.04 ± 0.02 |
| var1 and var2 | OR | -0.16 ± 0.14 (4 groups) | -1.00 ± 0.18 | +0.69 ± 0.12 | -1.69 ± 0.12 | -0.02 ± 0.01 | +0.02 ± 0.02 | -0.01 ± 0.01 | 32 | -0.04 ± 0.01 | -0.01 ± 0.02 | +0.00 ± 0.02 | 16 | -0.02 ± 0.01 |
| var1 and var3 | AND | +0.33 ± 0.10 (4 groups) | +0.41 ± 0.15 | +0.25 ± 0.15 | +0.16 ± 0.22 | -0.00 ± 0.01 | +0.05 ± 0.01 | -0.01 ± 0.02 | 32 | +0.00 ± 0.02 | +0.06 ± 0.02 | +0.00 ± 0.03 | 16 | +0.04 ± 0.01 |
| var1 and var3 | OR | -0.25 ± 0.03 (4 groups) | -0.72 ± 0.06 | +0.22 ± 0.03 | -0.94 ± 0.08 | +0.03 ± 0.01 | +0.07 ± 0.01 | -0.02 ± 0.01 | 32 | +0.02 ± 0.02 | +0.08 ± 0.02 | -0.02 ± 0.02 | 16 | +0.06 ± 0.01 |
| var2 and var3 | AND | -0.66 ± 0.05 (4 groups) | -0.25 ± 0.14 | -1.06 ± 0.12 | +0.81 ± 0.23 | -0.03 ± 0.01 | +0.02 ± 0.01 | -0.03 ± 0.01 | 32 | -0.05 ± 0.02 | +0.02 ± 0.02 | -0.05 ± 0.02 | 16 | -0.04 ± 0.01 |
| var2 and var3 | OR | +0.17 ± 0.08 (4 groups) | +0.03 ± 0.12 | +0.31 ± 0.19 | -0.28 ± 0.28 | +0.02 ± 0.02 | +0.07 ± 0.01 | +0.00 ± 0.01 | 32 | +0.02 ± 0.02 | +0.05 ± 0.02 | +0.01 ± 0.02 | 16 | +0.02 ± 0.02 |

The last column is the edit of twice the length. If an AND's and an OR's value lay on two different directions, D would hold half of each and 2D would write half a value; 4D would then write a whole one (referee H).

The same part by pair of input lines, both gate words together, with the groups as the units; and by the value of c. With c = 0 an OR as last gate reads the middle gate and an AND as last gate hides it; with c = 1 it is the other way round. So the column for c = 0 averages the sets where an AND in the middle is read and the sets where an OR in the middle is hidden.

| the middle gate reads | part of the real change that goes with the gate | where c = 0 | where c = 1 | c = 0 minus c = 1, within group |
|---|---|---|---|---|
| var1 and var2 | +0.72 ± 0.37 (8 groups) | +1.36 ± 0.36 | +0.08 ± 0.42 | +1.28 ± 0.26 |
| var1 and var3 | +0.04 ± 0.12 (8 groups) | +0.31 ± 0.08 | -0.23 ± 0.20 | +0.55 ± 0.18 |
| var2 and var3 | -0.24 ± 0.16 (8 groups) | +0.03 ± 0.15 | -0.52 ± 0.22 | +0.55 ± 0.20 |

The interaction of a and b in the logit difference itself, by the word of the middle gate and the value of c: ld(1, 1) − ld(1, 0) − ld(0, 1) + ld(0, 0) over the values of a and b, counted with AND's sign under both words, so an interaction that follows the word is positive under AND and negative under OR. In the circuit it is +1 under AND and 0 under OR where c = 0, and 0 under AND and −1 under OR where c = 1 (in units of the answer), so half the difference between the words is +0.5 at both values of c. Mean ± standard error over the four groups of the cell; for the last two columns over the four pairs of groups (the same lines for a and b and the same operand slot under the two forms). Half the difference between the words is the part that follows the word (it is the part of the real change that goes with the gate, both words together); the mean of the two words is an interaction that the word does not change, and the part per word counts it for the AND and against the OR.

| the middle gate reads | value of c | AND in the middle | OR in the middle | half the difference between the words | mean of the two words | pairs of groups in which half the difference is positive |
|---|---|---|---|---|---|---|
| var1 and var2 | c = 0 | +2.03 ± 0.53 | -0.69 ± 0.12 | +1.36 ± 0.29 | +0.67 ± 0.25 | 4 of 4 |
| var1 and var2 | c = 1 | +1.16 ± 0.13 | +1.00 ± 0.18 | +0.08 ± 0.06 | +1.08 ± 0.14 | 3 of 4 |
| var1 and var2 | both | +1.59 ± 0.31 | +0.16 ± 0.14 | +0.72 ± 0.16 | +0.88 ± 0.18 | 4 of 4 |
| var1 and var3 | c = 0 | +0.41 ± 0.15 | -0.22 ± 0.03 | +0.31 ± 0.08 | +0.09 ± 0.07 | 4 of 4 |
| var1 and var3 | c = 1 | +0.25 ± 0.15 | +0.72 ± 0.06 | -0.23 ± 0.06 | +0.48 ± 0.10 | 0 of 4 |
| var1 and var3 | both | +0.33 ± 0.10 | +0.25 ± 0.03 | +0.04 ± 0.04 | +0.29 ± 0.06 | 2 of 4 |
| var2 and var3 | c = 0 | -0.25 ± 0.14 | -0.31 ± 0.19 | +0.03 ± 0.14 | -0.28 ± 0.09 | 2 of 4 |
| var2 and var3 | c = 1 | -1.06 ± 0.12 | -0.03 ± 0.12 | -0.52 ± 0.10 | -0.55 ± 0.06 | 0 of 4 |
| var2 and var3 | both | -0.66 ± 0.05 | -0.17 ± 0.08 | -0.24 ± 0.04 | -0.41 ± 0.05 | 0 of 4 |

Half the difference between the words at the two values of c side by side, and the first minus the second within each pair of groups (mean ± standard error over the four pairs of groups; in the circuit the two halves are equal and their difference is 0). The last column: the half where c = 0 as a share of the sum of the two halves, given where both are positive (referee H, findings 1 and 2).

| the middle gate reads | half the difference where c = 0 | where c = 1 | c = 0 minus c = 1 | pairs of groups in which c = 0 minus c = 1 is positive | share where c = 0 |
|---|---|---|---|---|---|
| var1 and var2 | +1.36 ± 0.29 | +0.08 ± 0.06 | +1.28 ± 0.27 | 4 of 4 | 0.95 |
| var1 and var3 | +0.31 ± 0.08 | -0.23 ± 0.06 | +0.55 ± 0.12 | 4 of 4 | – |
| var2 and var3 | +0.03 ± 0.14 | -0.52 ± 0.10 | +0.55 ± 0.23 | 4 of 4 | – |

The part of the real change that goes with the gate where c = 0 minus the same part where c = 1, by the word of the middle gate, within group. With an AND in the middle this is reads minus hides, so the two readings (the part follows c; the part follows the last gate) give it the same sign; with an OR in the middle it is hides minus reads, and only there do the two readings differ. In the circuit it is +1 with an AND and −1 with an OR. The last columns: the shift of 2D in the prompts of the cell where c = 0, and where c = 1 (mean ± standard error over those prompts).

| the middle gate reads | middle gate | c = 0 minus c = 1, within group | reads minus hides, within group | groups | 2D at the end of the line, where c = 0 | 2D at the line's two tokens, where c = 0 | 2D at the token that names the gate, where c = 0 | prompts where c = 0 | 2D at the end of the line, where c = 1 | 2D at the line's two tokens, where c = 1 | 2D at the token that names the gate, where c = 1 | prompts where c = 1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| var1 and var2 | AND | +0.88 ± 0.44 | +0.88 ± 0.44 | 4 | -0.02 ± 0.02 | +0.05 ± 0.02 | +0.02 ± 0.02 | 16 | -0.04 ± 0.02 | -0.02 ± 0.03 | -0.02 ± 0.02 | 16 |
| var1 and var2 | OR | +1.69 ± 0.12 | -1.69 ± 0.12 | 4 | -0.01 ± 0.02 | +0.05 ± 0.02 | -0.02 ± 0.02 | 16 | -0.04 ± 0.01 | -0.01 ± 0.02 | +0.00 ± 0.02 | 16 |
| var1 and var3 | AND | +0.16 ± 0.22 | +0.16 ± 0.22 | 4 | +0.00 ± 0.02 | +0.06 ± 0.02 | +0.00 ± 0.03 | 16 | -0.01 ± 0.02 | +0.04 ± 0.02 | -0.02 ± 0.02 | 16 |
| var1 and var3 | OR | +0.94 ± 0.08 | -0.94 ± 0.08 | 4 | +0.03 ± 0.01 | +0.07 ± 0.02 | -0.01 ± 0.01 | 16 | +0.02 ± 0.02 | +0.08 ± 0.02 | -0.02 ± 0.02 | 16 |
| var2 and var3 | AND | +0.81 ± 0.23 | +0.81 ± 0.23 | 4 | -0.05 ± 0.02 | +0.02 ± 0.02 | -0.05 ± 0.02 | 16 | -0.01 ± 0.02 | +0.02 ± 0.02 | -0.01 ± 0.01 | 16 |
| var2 and var3 | OR | +0.28 ± 0.28 | -0.28 ± 0.28 | 4 | +0.01 ± 0.03 | +0.08 ± 0.02 | +0.00 ± 0.02 | 16 | +0.02 ± 0.02 | +0.05 ± 0.02 | +0.01 ± 0.02 | 16 |

Over all 24 groups: c = 0 minus c = 1 is +0.79 ± 0.14; reads minus hides is -0.18 ± 0.21 (positive in 11 of 24 groups). By the word of the middle gate, reads minus hides is +0.61 ± 0.19 over the 12 groups with an AND (positive in 10 of 12) and -0.97 ± 0.20 over the 12 groups with an OR (positive in 1 of 12); a model that computed the circuit would have it positive in every group (referee H, finding 6).

The 2D shifts by the value of c, set against half the difference between the words at that value: the range of the six mean shifts (two words, three places) and of their standard errors (16 prompts each). A stored value that entered the output with the size of half the difference would be shifted by that amount, with its sign (referee H, finding 1).

| the middle gate reads | 2D shifts where c = 0 | their standard errors | 2D shifts where c = 1 | their standard errors | half the difference where c = 0 | half the difference where c = 1 |
|---|---|---|---|---|---|---|
| var1 and var2 | -0.02 to +0.05 | 0.02 to 0.02 | -0.04 to +0.00 | 0.01 to 0.03 | +1.36 ± 0.29 | +0.08 ± 0.06 |
| var1 and var3 | -0.01 to +0.07 | 0.01 to 0.03 | -0.02 to +0.08 | 0.02 to 0.02 | +0.31 ± 0.08 | -0.23 ± 0.06 |
| var2 and var3 | -0.05 to +0.08 | 0.02 to 0.03 | -0.01 to +0.05 | 0.01 to 0.02 | +0.03 ± 0.14 | -0.52 ± 0.10 |

The two forms by cell: the mean logit difference of the four prompts of a cell (a, b, c) under (a AND b) OR c and under (a OR b) AND c, by the pair of input lines that the middle gate reads, and their difference. The circuit's answers differ in two cells, (0, 0, 1) and (1, 1, 0), by 1 in each. Mean ± standard error over the four prompts (one per group). The difference between the forms is taken within the four pairs of groups (the same lines for a and b and the same operand slot under the two forms), mean ± standard error over the four; the next column has the same mean with the standard error that the two forms would give together as independent samples, which an earlier version of the report quoted (referee H, finding 7). The last two columns count the four prompts with a negative, a zero and a positive logit difference.

| the middle gate reads | a, b, c | answer of (a AND b) OR c | answer of (a OR b) AND c | (a AND b) OR c | (a OR b) AND c | difference between the forms, within pairs of groups | the same, forms taken as independent samples | (a AND b) OR c: negative, zero, positive | (a OR b) AND c: negative, zero, positive |
|---|---|---|---|---|---|---|---|---|---|
| var1 and var2 | 0, 0, 0 | 0 | 0 | -2.09 ± 0.16 | -1.22 ± 0.06 | -0.88 ± 0.11 | -0.88 ± 0.17 | 4, 0, 0 | 4, 0, 0 |
| var1 and var2 | 1, 0, 0 | 0 | 0 | -1.75 ± 0.33 | -0.84 ± 0.17 | -0.91 ± 0.16 | -0.91 ± 0.37 | 4, 0, 0 | 4, 0, 0 |
| var1 and var2 | 0, 1, 0 | 0 | 0 | -1.75 ± 0.07 | -0.78 ± 0.06 | -0.97 ± 0.08 | -0.97 ± 0.09 | 4, 0, 0 | 4, 0, 0 |
| var1 and var2 | 0, 0, 1 | 1 | 0 | +1.16 ± 0.09 | +0.62 ± 0.05 | +0.53 ± 0.06 | +0.53 ± 0.11 | 0, 0, 4 | 0, 0, 4 |
| var1 and var2 | 1, 1, 0 | 1 | 0 | +0.62 ± 0.37 | -1.09 ± 0.19 | +1.72 ± 0.39 | +1.72 ± 0.42 | 0, 1, 3 | 4, 0, 0 |
| var1 and var2 | 1, 0, 1 | 1 | 1 | +1.47 ± 0.14 | +0.69 ± 0.12 | +0.78 ± 0.12 | +0.78 ± 0.18 | 0, 0, 4 | 0, 0, 4 |
| var1 and var2 | 0, 1, 1 | 1 | 1 | +1.47 ± 0.09 | +0.59 ± 0.11 | +0.88 ± 0.05 | +0.88 ± 0.14 | 0, 0, 4 | 0, 0, 4 |
| var1 and var2 | 1, 1, 1 | 1 | 1 | +2.94 ± 0.15 | +1.66 ± 0.03 | +1.28 ± 0.14 | +1.28 ± 0.15 | 0, 0, 4 | 0, 0, 4 |
| var1 and var3 | 0, 0, 0 | 0 | 0 | -1.69 ± 0.11 | -1.22 ± 0.03 | -0.47 ± 0.09 | -0.47 ± 0.11 | 4, 0, 0 | 4, 0, 0 |
| var1 and var3 | 1, 0, 0 | 0 | 0 | -0.38 ± 0.65 | -0.44 ± 0.26 | +0.06 ± 0.41 | +0.06 ± 0.70 | 2, 0, 2 | 3, 0, 1 |
| var1 and var3 | 0, 1, 0 | 0 | 0 | -0.41 ± 0.68 | -0.47 ± 0.28 | +0.06 ± 0.43 | +0.06 ± 0.73 | 2, 0, 2 | 3, 0, 1 |
| var1 and var3 | 0, 0, 1 | 1 | 0 | -1.03 ± 0.06 | -0.53 ± 0.03 | -0.50 ± 0.09 | -0.50 ± 0.07 | 4, 0, 0 | 4, 0, 0 |
| var1 and var3 | 1, 1, 0 | 1 | 0 | +1.31 ± 0.15 | +0.09 ± 0.03 | +1.22 ± 0.17 | +1.22 ± 0.15 | 0, 0, 4 | 0, 1, 3 |
| var1 and var3 | 1, 0, 1 | 1 | 1 | +0.56 ± 0.34 | +0.16 ± 0.11 | +0.41 ± 0.24 | +0.41 ± 0.36 | 1, 0, 3 | 1, 0, 3 |
| var1 and var3 | 0, 1, 1 | 1 | 1 | +0.72 ± 0.25 | +0.03 ± 0.09 | +0.69 ± 0.19 | +0.69 ± 0.27 | 0, 1, 3 | 2, 0, 2 |
| var1 and var3 | 1, 1, 1 | 1 | 1 | +2.56 ± 0.11 | +1.44 ± 0.04 | +1.12 ± 0.11 | +1.12 ± 0.11 | 0, 0, 4 | 0, 0, 4 |
| var2 and var3 | 0, 0, 0 | 0 | 0 | -1.94 ± 0.08 | -1.19 ± 0.04 | -0.75 ± 0.05 | -0.75 ± 0.09 | 4, 0, 0 | 4, 0, 0 |
| var2 and var3 | 1, 0, 0 | 0 | 0 | -0.19 ± 0.55 | -0.31 ± 0.19 | +0.12 ± 0.46 | +0.12 ± 0.58 | 2, 0, 2 | 3, 0, 1 |
| var2 and var3 | 0, 1, 0 | 0 | 0 | -0.19 ± 0.58 | -0.53 ± 0.11 | +0.34 ± 0.59 | +0.34 ± 0.59 | 2, 0, 2 | 4, 0, 0 |
| var2 and var3 | 0, 0, 1 | 1 | 0 | -1.66 ± 0.11 | -0.84 ± 0.09 | -0.81 ± 0.18 | -0.81 ± 0.14 | 4, 0, 0 | 4, 0, 0 |
| var2 and var3 | 1, 1, 0 | 1 | 0 | +1.31 ± 0.13 | +0.03 ± 0.03 | +1.28 ± 0.14 | +1.28 ± 0.13 | 0, 0, 4 | 0, 3, 1 |
| var2 and var3 | 1, 0, 1 | 1 | 1 | +1.03 ± 0.13 | +0.31 ± 0.11 | +0.72 ± 0.12 | +0.72 ± 0.17 | 0, 0, 4 | 0, 1, 3 |
| var2 and var3 | 0, 1, 1 | 1 | 1 | +1.19 ± 0.17 | +0.19 ± 0.15 | +1.00 ± 0.05 | +1.00 ± 0.22 | 0, 0, 4 | 1, 0, 3 |
| var2 and var3 | 1, 1, 1 | 1 | 1 | +2.81 ± 0.04 | +1.31 ± 0.12 | +1.50 ± 0.11 | +1.50 ± 0.12 | 0, 0, 4 | 0, 0, 4 |

Cells (of 8) in which the mean logit difference has the sign of the circuit's answer: gate on var1 and var2: 8 under (a AND b) OR c, 7 under (a OR b) AND c; gate on var1 and var3: 7 under (a AND b) OR c, 7 under (a OR b) AND c; gate on var2 and var3: 7 under (a AND b) OR c, 7 under (a OR b) AND c.
The difference between the forms in the interaction where c = 0 is d(1, 1, 0) − d(1, 0, 0) − d(0, 1, 0) + d(0, 0, 0), with d the difference between the forms of a cell's mean (it is twice the half difference of the table above). What the cell (1, 1, 0) gives of it: gate on var1 and var2: +1.72 of +2.72 (0.63 of it); gate on var1 and var3: +1.22 of +0.62; gate on var2 and var3: +1.28 of +0.06 (referee H, finding 2).

The shift of 2D minus the shift of the random direction at the same tokens, paired by prompt (mean ± standard error over prompts). The random direction is one direction per layer, the same for every prompt, token and place and for both draws (drawn once with seed 0 and given the length of 2D), so the standard error says nothing about how much random directions differ among themselves.

| token | all prompts | where the last gate reads the gate | where it hides it | gate on var1 and var2 | gate on var1 and var3 | gate on var2 and var3 |
|---|---|---|---|---|---|---|
| end of the middle gate's line | -0.003 ± 0.005 (192) | -0.004 ± 0.008 (96) | -0.003 ± 0.007 (96) | -0.027 ± 0.010 (64) | +0.018 ± 0.009 (64) | +0.000 ± 0.009 (64) |
| second operand and end of the middle gate's line | +0.036 ± 0.006 (192) | +0.036 ± 0.008 (96) | +0.035 ± 0.010 (96) | +0.014 ± 0.012 (64) | +0.059 ± 0.010 (64) | +0.035 ± 0.010 (64) |
| the token that names the middle gate in the last gate's line | -0.007 ± 0.005 (192) | -0.003 ± 0.007 (96) | -0.010 ± 0.008 (96) | -0.008 ± 0.010 (64) | -0.008 ± 0.010 (64) | -0.004 ± 0.007 (64) |

The same shifts by form (middle gate > last gate).

| shift | token | AND>OR, open | AND>OR, hidden | OR>AND, open | OR>AND, hidden |
|---|---|---|---|---|---|
| 2D: the gate-word part of the pair term, as a stored value would move | end of the middle gate's line | -0.02 ± 0.01 (48) | -0.02 ± 0.01 (48) | +0.00 ± 0.01 (48) | +0.01 ± 0.01 (48) |
| 4D | end of the middle gate's line | +0.00 ± 0.02 (48) | -0.03 ± 0.01 (48) | -0.01 ± 0.01 (48) | +0.04 ± 0.01 (48) |
| a random direction with the length of 2D | end of the middle gate's line | -0.01 ± 0.01 (48) | -0.01 ± 0.01 (48) | -0.01 ± 0.01 (48) | +0.01 ± 0.01 (48) |
| the same difference for the pair term of a and c, which the gate does not compute | end of the middle gate's line | -0.02 ± 0.01 (48) | -0.01 ± 0.01 (48) | +0.00 ± 0.01 (48) | -0.00 ± 0.01 (48) |
| the class-mean difference of the gate's value in the prompt's own group | end of the middle gate's line | +0.08 ± 0.02 (48) | +0.12 ± 0.01 (48) | +0.03 ± 0.01 (48) | +0.02 ± 0.01 (48) |
| the token's state from the prompt with a flipped (only where that changes the gate) | end of the middle gate's line | +0.06 ± 0.02 (24) | +0.08 ± 0.03 (24) | +0.01 ± 0.02 (24) | -0.01 ± 0.02 (24) |
| 2D: the gate-word part of the pair term, as a stored value would move | second operand and end of the middle gate's line | +0.04 ± 0.01 (48) | +0.01 ± 0.01 (48) | +0.04 ± 0.01 (48) | +0.07 ± 0.01 (48) |
| the class-mean difference of the gate's value in the prompt's own group | second operand and end of the middle gate's line | +0.33 ± 0.04 (48) | +0.31 ± 0.03 (48) | +0.10 ± 0.02 (48) | +0.08 ± 0.02 (48) |
| 2D: the gate-word part of the pair term, as a stored value would move | the token that names the middle gate in the last gate's line | -0.01 ± 0.01 (48) | -0.01 ± 0.01 (48) | -0.01 ± 0.01 (48) | -0.01 ± 0.01 (48) |
| a random direction with the length of 2D | second operand and end of the middle gate's line | +0.01 ± 0.01 (48) | +0.02 ± 0.01 (48) | +0.01 ± 0.01 (48) | -0.01 ± 0.01 (48) |
| a random direction with the length of 2D | the token that names the middle gate in the last gate's line | -0.02 ± 0.01 (48) | -0.00 ± 0.01 (48) | +0.01 ± 0.01 (48) | +0.00 ± 0.01 (48) |

Lengths at the end of the middle gate's line (activation units, mean over prompts), and the cosine between the two shifts.

| quantity | L8 | L16 | L20 | L24 | L28 | L32 |
|---|---|---|---|---|---|---|
| length of 2D | 0.4 | 0.8 | 4.0 | 7.3 | 6.5 | 8.9 |
| length of the class-mean difference of the gate's value | 1.4 | 2.6 | 9.6 | 13.8 | 15.0 | 21.8 |
| cosine between the two | +0.08 | +0.18 | -0.01 | +0.21 | +0.28 | +0.22 |

### Pretrained LM: depth-1 circuits, unedited (lm_operands_coder3b_allcells.json; Qwen2.5-Coder-3B-Instruct, 4 solved examples (seed 7); 576 distinct prompts, all of them)

accuracy by gate type (a tie counts one half): AND 0.94, OR 0.94, XOR 0.80; prompts with a logit difference of exactly 0: 6 (AND 0, OR 0, XOR 6)

Mean logit difference by cell (x, y), with the share of prompts answered correctly

| gate | x=0, y=0 | x=0, y=1 | x=1, y=0 | x=1, y=1 | interaction: (1,1) - (1,0) - (0,1) + (0,0) |
|---|---|---|---|---|---|
| AND | -4.14 (n=48, right 1.00) | -2.44 (n=48, right 1.00) | -2.38 (n=48, right 0.92) | +1.07 (n=48, right 0.83) | +1.75 |
| OR | -1.49 (n=48, right 0.83) | +1.61 (n=48, right 0.94) | +2.04 (n=48, right 1.00) | +2.88 (n=48, right 1.00) | -2.26 |
| XOR | -0.85 (n=48, right 0.71) | +0.76 (n=48, right 0.94) | +1.02 (n=48, right 0.91) | -0.40 (n=48, right 0.64) | -3.03 |

Projection of the last prompt token's activation on the first operand's direction (the operand's effect where the answer cannot change; direction from one half of the prompts, regression on the four input values in the other half): coefficient of each input relative to the first operand's, share of variance explained in the half the regression was fitted to, and by two-fold cross-validation within that half, and the mean projection of each cell above the cell (0,0), in the same unit. The inputs here are roles, averaged over the input lines that play them

| gate | layer | second operand | unused input 1 | unused input 2 | R², fitted half | R², held out | cell (0,1) | cell (1,0) | cell (1,1) |
|---|---|---|---|---|---|---|---|---|---|
| AND | L8 | 1.00 | 0.74 | 1.28 | 0.68 | 0.63 | 0.92 | 0.96 | 1.89 |
| AND | L16 | 1.00 | 0.72 | 1.27 | 0.73 | 0.68 | 1.15 | 1.15 | 1.93 |
| AND | L20 | 1.02 | 0.94 | 1.02 | 0.81 | 0.78 | 1.21 | 1.19 | 1.97 |
| AND | L24 | 1.05 | 0.63 | 0.54 | 0.87 | 0.86 | 1.19 | 1.14 | 2.04 |
| AND | L26 | 0.99 | 0.57 | 0.43 | 0.85 | 0.83 | 1.12 | 1.12 | 1.99 |
| AND | L28 | 0.93 | 0.37 | 0.26 | 0.84 | 0.81 | 0.93 | 0.99 | 1.94 |
| AND | L32 | 0.92 | 0.37 | 0.24 | 0.85 | 0.83 | 0.75 | 0.82 | 1.93 |
| OR | L8 | 1.04 | 0.94 | 1.27 | 0.70 | 0.62 | 1.10 | 1.04 | 2.02 |
| OR | L16 | 0.98 | 0.76 | 1.30 | 0.76 | 0.71 | 1.04 | 1.04 | 1.97 |
| OR | L20 | 1.02 | 0.91 | 1.12 | 0.78 | 0.71 | 1.00 | 0.97 | 2.00 |
| OR | L24 | 0.89 | 0.48 | 0.59 | 0.88 | 0.86 | 0.77 | 0.88 | 1.87 |
| OR | L26 | 0.85 | 0.50 | 0.51 | 0.91 | 0.90 | 0.82 | 0.96 | 1.84 |
| OR | L28 | 0.74 | 0.33 | 0.36 | 0.87 | 0.83 | 0.63 | 0.89 | 1.73 |
| OR | L32 | 0.76 | 0.33 | 0.40 | 0.87 | 0.83 | 0.64 | 0.88 | 1.75 |
| XOR | L8 | 1.10 | 0.83 | 1.34 | 0.68 | 0.64 | 1.07 | 0.98 | 2.08 |
| XOR | L16 | 1.00 | 0.74 | 1.32 | 0.74 | 0.69 | 1.13 | 1.14 | 2.00 |
| XOR | L20 | 1.04 | 0.92 | 1.12 | 0.81 | 0.78 | 1.15 | 1.12 | 2.03 |
| XOR | L24 | 1.00 | 0.66 | 0.72 | 0.91 | 0.90 | 1.07 | 1.07 | 1.99 |
| XOR | L26 | 1.00 | 0.70 | 0.67 | 0.91 | 0.89 | 1.14 | 1.13 | 2.00 |
| XOR | L28 | 0.79 | 0.36 | 0.38 | 0.86 | 0.85 | 0.87 | 1.08 | 1.77 |
| XOR | L32 | 0.80 | 0.38 | 0.42 | 0.83 | 0.81 | 1.00 | 1.19 | 1.78 |

Arrangement of the four cells at the last prompt token, from the inner products of the differences between the cell means (every prompt of this form is in the run, so the cell means are exact and there is no sampling error).  First and second operand are roles: each is an average over the four input lines, so these numbers are about the operand's slot in the gate line and say nothing on whether different named variables share a direction (the table by input line does).  Cosine: between the effect of the first operand and the effect of the second, each taken where the other operand makes it irrelevant to the answer (+1: the slot does not matter; 0: one axis per slot; -1: the two slots enter with opposite signs).  Share: squared distance between the cells (0,1) and (1,0) over that distance plus the squared distance between (0,0) and (1,1) (0: the slot does not matter; 1/2: one axis per slot; 1: a difference; this one includes the answer where the answers differ).  Lengths: of the two effects, in activation units

| gate | layer | cosine of the two operands' effects | share separating (0,1) from (1,0) | length, first operand | length, second operand |
|---|---|---|---|---|---|
| AND | L8 | +1.00 | 0.00 | 1.2 | 1.2 |
| AND | L16 | +1.00 | 0.00 | 3.0 | 2.9 |
| AND | L20 | +1.00 | 0.00 | 5.2 | 5.2 |
| AND | L24 | +0.97 | 0.02 | 11.1 | 11.7 |
| AND | L26 | +0.98 | 0.01 | 15.1 | 15.2 |
| AND | L28 | +0.98 | 0.01 | 23.6 | 22.5 |
| AND | L32 | +0.98 | 0.01 | 37.4 | 34.5 |
| OR | L8 | +1.00 | 0.00 | 1.2 | 1.2 |
| OR | L16 | +1.00 | 0.00 | 2.4 | 2.3 |
| OR | L20 | +1.00 | 0.00 | 4.8 | 4.8 |
| OR | L24 | +0.97 | 0.02 | 12.9 | 11.9 |
| OR | L26 | +0.96 | 0.02 | 16.2 | 14.3 |
| OR | L28 | +0.96 | 0.03 | 29.8 | 23.7 |
| OR | L32 | +0.97 | 0.02 | 52.2 | 41.5 |
| XOR | L8 | +1.00 | 0.00 | 1.1 | 1.1 |
| XOR | L16 | +1.00 | 0.00 | 2.6 | 2.5 |
| XOR | L20 | +1.00 | 0.00 | 5.1 | 5.1 |
| XOR | L24 | +0.97 | 0.02 | 10.7 | 10.5 |
| XOR | L26 | +0.96 | 0.02 | 12.7 | 12.5 |
| XOR | L28 | +0.96 | 0.03 | 27.4 | 21.9 |
| XOR | L32 | +0.92 | 0.05 | 35.7 | 30.2 |

### Pretrained LM: depth-1 circuits, unedited (lm_operands_coder3b_allcells_shots8.json; Qwen2.5-Coder-3B-Instruct, 4 solved examples (seed 8); 576 distinct prompts, all of them)

accuracy by gate type (a tie counts one half): AND 0.94, OR 0.93, XOR 0.74; prompts with a logit difference of exactly 0: 26 (AND 3, OR 0, XOR 23)

Mean logit difference by cell (x, y), with the share of prompts answered correctly

| gate | x=0, y=0 | x=0, y=1 | x=1, y=0 | x=1, y=1 | interaction: (1,1) - (1,0) - (0,1) + (0,0) |
|---|---|---|---|---|---|
| AND | -3.50 (n=48, right 1.00) | -2.29 (n=48, right 1.00) | -2.51 (n=48, right 0.98) | +0.97 (n=48, right 0.78) | +2.26 |
| OR | -1.34 (n=48, right 0.83) | +1.38 (n=48, right 0.94) | +1.70 (n=48, right 0.96) | +2.64 (n=48, right 1.00) | -1.77 |
| XOR | -0.68 (n=48, right 0.77) | +0.46 (n=48, right 0.79) | +0.52 (n=48, right 0.81) | -0.22 (n=48, right 0.57) | -1.88 |

Projection of the last prompt token's activation on the first operand's direction (the operand's effect where the answer cannot change; direction from one half of the prompts, regression on the four input values in the other half): coefficient of each input relative to the first operand's, share of variance explained in the half the regression was fitted to, and by two-fold cross-validation within that half, and the mean projection of each cell above the cell (0,0), in the same unit. The inputs here are roles, averaged over the input lines that play them

| gate | layer | second operand | unused input 1 | unused input 2 | R², fitted half | R², held out | cell (0,1) | cell (1,0) | cell (1,1) |
|---|---|---|---|---|---|---|---|---|---|
| AND | L8 | 1.01 | 1.19 | 0.90 | 0.88 | 0.85 | 1.11 | 1.10 | 1.96 |
| AND | L16 | 1.01 | 0.97 | 1.03 | 0.75 | 0.71 | 1.20 | 1.18 | 1.97 |
| AND | L20 | 1.05 | 1.08 | 0.93 | 0.75 | 0.72 | 1.29 | 1.23 | 2.01 |
| AND | L24 | 1.08 | 0.78 | 0.53 | 0.83 | 0.79 | 1.29 | 1.20 | 2.07 |
| AND | L26 | 1.05 | 0.68 | 0.43 | 0.87 | 0.85 | 1.22 | 1.16 | 2.06 |
| AND | L28 | 1.09 | 0.51 | 0.35 | 0.83 | 0.80 | 1.16 | 1.05 | 2.11 |
| AND | L32 | 1.06 | 0.41 | 0.30 | 0.82 | 0.80 | 0.86 | 0.79 | 2.07 |
| OR | L8 | 1.29 | 1.95 | 1.15 | 0.58 | 0.48 | 1.14 | 0.84 | 2.26 |
| OR | L16 | 1.08 | 1.39 | 1.25 | 0.72 | 0.64 | 1.13 | 0.97 | 2.13 |
| OR | L20 | 1.04 | 1.34 | 1.02 | 0.65 | 0.57 | 1.05 | 0.93 | 2.09 |
| OR | L24 | 0.90 | 0.61 | 0.42 | 0.82 | 0.78 | 0.65 | 0.73 | 1.91 |
| OR | L26 | 0.87 | 0.58 | 0.44 | 0.90 | 0.88 | 0.73 | 0.85 | 1.86 |
| OR | L28 | 0.74 | 0.42 | 0.38 | 0.85 | 0.79 | 0.54 | 0.79 | 1.73 |
| OR | L32 | 0.76 | 0.44 | 0.40 | 0.85 | 0.79 | 0.56 | 0.80 | 1.75 |
| XOR | L8 | 1.33 | 1.41 | 0.99 | 0.79 | 0.78 | 1.30 | 0.97 | 2.32 |
| XOR | L16 | 1.04 | 1.03 | 0.97 | 0.76 | 0.73 | 1.13 | 1.09 | 2.01 |
| XOR | L20 | 1.14 | 1.26 | 0.86 | 0.81 | 0.79 | 1.26 | 1.09 | 2.11 |
| XOR | L24 | 1.02 | 0.78 | 0.52 | 0.87 | 0.86 | 0.97 | 0.94 | 2.00 |
| XOR | L26 | 0.98 | 0.78 | 0.56 | 0.91 | 0.91 | 1.04 | 1.05 | 1.95 |
| XOR | L28 | 0.80 | 0.46 | 0.45 | 0.87 | 0.86 | 0.84 | 1.04 | 1.78 |
| XOR | L32 | 0.81 | 0.47 | 0.47 | 0.84 | 0.83 | 0.92 | 1.11 | 1.78 |

Arrangement of the four cells at the last prompt token, from the inner products of the differences between the cell means (every prompt of this form is in the run, so the cell means are exact and there is no sampling error).  First and second operand are roles: each is an average over the four input lines, so these numbers are about the operand's slot in the gate line and say nothing on whether different named variables share a direction (the table by input line does).  Cosine: between the effect of the first operand and the effect of the second, each taken where the other operand makes it irrelevant to the answer (+1: the slot does not matter; 0: one axis per slot; -1: the two slots enter with opposite signs).  Share: squared distance between the cells (0,1) and (1,0) over that distance plus the squared distance between (0,0) and (1,1) (0: the slot does not matter; 1/2: one axis per slot; 1: a difference; this one includes the answer where the answers differ).  Lengths: of the two effects, in activation units

| gate | layer | cosine of the two operands' effects | share separating (0,1) from (1,0) | length, first operand | length, second operand |
|---|---|---|---|---|---|
| AND | L8 | +1.00 | 0.00 | 0.9 | 0.9 |
| AND | L16 | +1.00 | 0.00 | 2.4 | 2.4 |
| AND | L20 | +1.00 | 0.00 | 6.0 | 6.3 |
| AND | L24 | +0.95 | 0.03 | 9.6 | 10.5 |
| AND | L26 | +0.97 | 0.02 | 14.0 | 14.8 |
| AND | L28 | +0.98 | 0.01 | 19.4 | 21.4 |
| AND | L32 | +0.98 | 0.00 | 28.7 | 31.2 |
| OR | L8 | +1.00 | 0.00 | 0.9 | 0.9 |
| OR | L16 | +1.00 | 0.00 | 2.2 | 2.2 |
| OR | L20 | +0.99 | 0.00 | 5.5 | 5.6 |
| OR | L24 | +0.97 | 0.02 | 13.6 | 13.0 |
| OR | L26 | +0.97 | 0.02 | 17.3 | 15.7 |
| OR | L28 | +0.96 | 0.03 | 30.3 | 24.5 |
| OR | L32 | +0.97 | 0.02 | 53.0 | 43.1 |
| XOR | L8 | +1.00 | 0.00 | 0.9 | 0.9 |
| XOR | L16 | +1.00 | 0.00 | 2.2 | 2.2 |
| XOR | L20 | +1.00 | 0.00 | 5.6 | 5.8 |
| XOR | L24 | +0.96 | 0.02 | 10.5 | 10.3 |
| XOR | L26 | +0.96 | 0.02 | 13.4 | 12.5 |
| XOR | L28 | +0.97 | 0.03 | 25.4 | 20.4 |
| XOR | L32 | +0.96 | 0.03 | 32.4 | 26.6 |

### Pretrained LM: depth-1 circuits, unedited (lm_operands_coder3b_asym_cells.json; Qwen2.5-Coder-3B-Instruct, 6 solved examples (seed 7), prompt with GT and LT; 960 distinct prompts, all of them)

accuracy by gate type (a tie counts one half): AND 0.95, OR 0.92, XOR 0.83, GT 0.75, LT 0.70; prompts with a logit difference of exactly 0: 15 (AND 1, OR 0, XOR 0, GT 7, LT 7)

Mean logit difference by cell (x, y), with the share of prompts answered correctly

| gate | x=0, y=0 | x=0, y=1 | x=1, y=0 | x=1, y=1 | interaction: (1,1) - (1,0) - (0,1) + (0,0) |
|---|---|---|---|---|---|
| AND | -4.12 (n=48, right 1.00) | -2.95 (n=48, right 1.00) | -3.27 (n=48, right 1.00) | +0.86 (n=48, right 0.78) | +2.96 |
| OR | -1.32 (n=48, right 0.69) | +2.10 (n=48, right 1.00) | +2.35 (n=48, right 1.00) | +2.97 (n=48, right 1.00) | -2.80 |
| XOR | -0.39 (n=48, right 0.65) | +0.91 (n=48, right 1.00) | +1.15 (n=48, right 1.00) | -0.42 (n=48, right 0.69) | -2.86 |
| GT | -0.34 (n=48, right 0.65) | -1.03 (n=48, right 0.86) | +0.92 (n=48, right 0.96) | -0.30 (n=48, right 0.52) | -0.54 |
| LT | -0.41 (n=48, right 0.90) | -0.38 (n=48, right 0.04) | -0.82 (n=48, right 1.00) | -0.42 (n=48, right 0.86) | +0.37 |

Projection of the last prompt token's activation on the first operand's class-mean direction (which for AND and OR contains the answer; file made before the direction was changed; direction from one half of the prompts, regression on the four input values in the other half): coefficient of each input relative to the first operand's, share of variance explained in the half the regression was fitted to, and the mean projection of each cell above the cell (0,0), in the same unit. The inputs here are roles, averaged over the input lines that play them

| gate | layer | second operand | unused input 1 | unused input 2 | R², fitted half | cell (0,1) | cell (1,0) | cell (1,1) |
|---|---|---|---|---|---|---|---|---|
| AND | L8 | 1.00 | 0.76 | 1.25 | 0.76 | 0.98 | 0.94 | 1.96 |
| AND | L16 | 1.00 | 0.72 | 1.32 | 0.79 | 1.20 | 1.19 | 2.01 |
| AND | L20 | 1.06 | 1.04 | 0.99 | 0.87 | 1.12 | 1.03 | 2.04 |
| AND | L24 | 1.26 | 0.62 | 0.35 | 0.94 | 1.21 | 0.95 | 2.27 |
| AND | L26 | 1.11 | 0.49 | 0.34 | 0.94 | 0.96 | 0.84 | 2.11 |
| AND | L28 | 1.06 | 0.27 | 0.27 | 0.85 | 0.65 | 0.58 | 2.06 |
| AND | L32 | 1.04 | 0.22 | 0.24 | 0.79 | 0.43 | 0.40 | 2.05 |
| GT | L8 | 1.00 | 0.72 | 1.35 | 0.75 | 0.94 | 0.89 | 2.05 |
| GT | L16 | 0.99 | 0.73 | 1.36 | 0.81 | 1.11 | 1.07 | 2.04 |
| GT | L20 | 1.01 | 1.03 | 1.01 | 0.86 | 0.97 | 0.96 | 2.04 |
| GT | L24 | 0.05 | 0.49 | 0.42 | 0.85 | 0.10 | 1.06 | 1.06 |
| GT | L26 | -0.02 | 0.49 | 0.42 | 0.82 | 0.07 | 1.11 | 0.99 |
| GT | L28 | -0.19 | 0.40 | 0.40 | 0.77 | -0.09 | 1.13 | 0.81 |
| GT | L32 | -0.55 | 0.34 | 0.41 | 0.64 | -0.36 | 1.22 | 0.45 |
| LT | L8 | 1.03 | 0.78 | 1.39 | 0.69 | 0.93 | 0.91 | 1.98 |
| LT | L16 | 0.98 | 0.77 | 1.37 | 0.75 | 1.12 | 1.16 | 1.95 |
| LT | L20 | 1.02 | 1.05 | 1.05 | 0.86 | 1.00 | 1.00 | 1.99 |
| LT | L24 | 1.04 | 0.67 | 0.49 | 0.94 | 1.08 | 1.05 | 2.03 |
| LT | L26 | 0.94 | 0.68 | 0.49 | 0.94 | 1.01 | 1.07 | 1.93 |
| LT | L28 | 0.76 | 0.62 | 0.48 | 0.94 | 0.84 | 1.09 | 1.75 |
| LT | L32 | 0.58 | 0.68 | 0.55 | 0.88 | 0.77 | 1.20 | 1.57 |
| OR | L8 | 1.18 | 0.86 | 1.38 | 0.71 | 1.12 | 0.90 | 2.17 |
| OR | L16 | 1.09 | 0.77 | 1.38 | 0.79 | 1.25 | 1.12 | 2.08 |
| OR | L20 | 1.08 | 0.99 | 1.00 | 0.88 | 1.05 | 0.94 | 2.10 |
| OR | L24 | 0.94 | 0.57 | 0.42 | 0.93 | 0.89 | 0.94 | 1.96 |
| OR | L26 | 0.90 | 0.54 | 0.46 | 0.95 | 0.94 | 1.02 | 1.91 |
| OR | L28 | 0.76 | 0.33 | 0.33 | 0.91 | 0.95 | 1.18 | 1.76 |
| OR | L32 | 0.82 | 0.33 | 0.34 | 0.88 | 1.17 | 1.34 | 1.81 |
| XOR | L8 | 1.05 | 0.83 | 1.34 | 0.74 | 0.96 | 0.85 | 2.11 |
| XOR | L16 | 1.05 | 0.76 | 1.36 | 0.80 | 1.13 | 1.05 | 2.07 |
| XOR | L20 | 1.07 | 1.07 | 1.03 | 0.84 | 0.98 | 0.92 | 2.11 |
| XOR | L24 | 0.99 | 0.75 | 0.48 | 0.94 | 0.98 | 0.99 | 2.02 |
| XOR | L26 | 0.97 | 0.74 | 0.50 | 0.95 | 0.97 | 1.00 | 2.00 |
| XOR | L28 | 0.74 | 0.36 | 0.34 | 0.90 | 0.70 | 0.95 | 1.73 |
| XOR | L32 | 0.71 | 0.41 | 0.35 | 0.89 | 0.74 | 1.02 | 1.73 |

Arrangement of the four cells at the last prompt token, from the inner products of the differences between the cell means (every prompt of this form is in the run, so the cell means are exact and there is no sampling error).  First and second operand are roles: each is an average over the four input lines, so these numbers are about the operand's slot in the gate line and say nothing on whether different named variables share a direction (the table by input line does).  Cosine: between the effect of the first operand and the effect of the second, each taken where the other operand makes it irrelevant to the answer (+1: the slot does not matter; 0: one axis per slot; -1: the two slots enter with opposite signs).  Share: squared distance between the cells (0,1) and (1,0) over that distance plus the squared distance between (0,0) and (1,1) (0: the slot does not matter; 1/2: one axis per slot; 1: a difference; this one includes the answer where the answers differ).  Lengths: of the two effects, in activation units

| gate | layer | cosine of the two operands' effects | share separating (0,1) from (1,0) | length, first operand | length, second operand |
|---|---|---|---|---|---|
| AND | L8 | +1.00 | 0.00 | 1.1 | 1.0 |
| AND | L16 | +1.00 | 0.00 | 2.2 | 2.2 |
| AND | L20 | +1.00 | 0.00 | 3.8 | 3.9 |
| AND | L24 | +0.90 | 0.06 | 9.5 | 11.3 |
| AND | L26 | +0.94 | 0.03 | 12.9 | 14.5 |
| AND | L28 | +0.96 | 0.01 | 19.0 | 21.2 |
| AND | L32 | +0.96 | 0.01 | 26.2 | 29.5 |
| OR | L8 | +1.00 | 0.00 | 1.1 | 1.1 |
| OR | L16 | +1.00 | 0.00 | 1.8 | 1.7 |
| OR | L20 | +1.00 | 0.00 | 4.7 | 4.8 |
| OR | L24 | +0.96 | 0.03 | 11.3 | 10.9 |
| OR | L26 | +0.96 | 0.03 | 15.2 | 14.1 |
| OR | L28 | +0.94 | 0.04 | 26.9 | 21.6 |
| OR | L32 | +0.97 | 0.02 | 46.2 | 38.2 |
| XOR | L8 | +0.99 | 0.00 | 1.0 | 1.0 |
| XOR | L16 | +1.00 | 0.00 | 1.7 | 1.7 |
| XOR | L20 | +0.99 | 0.00 | 3.8 | 3.8 |
| XOR | L24 | +0.92 | 0.04 | 8.1 | 8.5 |
| XOR | L26 | +0.89 | 0.06 | 10.6 | 11.2 |
| XOR | L28 | +0.93 | 0.05 | 26.7 | 21.2 |
| XOR | L32 | +0.90 | 0.06 | 35.2 | 28.3 |
| GT | L8 | +0.71 | 0.00 | 1.2 | 1.0 |
| GT | L16 | +0.51 | 0.00 | 1.8 | 2.1 |
| GT | L20 | +0.63 | 0.00 | 4.4 | 4.1 |
| GT | L24 | +0.06 | 0.47 | 11.2 | 10.4 |
| GT | L26 | +0.01 | 0.51 | 13.8 | 11.8 |
| GT | L28 | -0.16 | 0.61 | 18.8 | 17.2 |
| GT | L32 | -0.39 | 0.76 | 24.9 | 27.7 |
| LT | L8 | +0.72 | 0.00 | 1.1 | 1.2 |
| LT | L16 | +0.54 | 0.00 | 2.3 | 1.9 |
| LT | L20 | +0.60 | 0.00 | 3.8 | 3.9 |
| LT | L24 | +0.22 | 0.15 | 8.8 | 11.5 |
| LT | L26 | +0.32 | 0.11 | 12.2 | 13.6 |
| LT | L28 | +0.28 | 0.13 | 17.4 | 16.9 |
| LT | L32 | +0.10 | 0.18 | 25.1 | 20.7 |

### Pretrained LM: depth-1 circuits, unedited (lm_operands_coder3b_asym.json; Qwen2.5-Coder-3B-Instruct, 6 solved examples (seed 7), prompt with GT and LT; 384 distinct prompts, all of them)

accuracy by gate type (a tie counts one half): GT 0.75, LT 0.70; prompts with a logit difference of exactly 0: 14 (GT 7, LT 7)

Mean logit difference by cell (x, y), with the share of prompts answered correctly

| gate | x=0, y=0 | x=0, y=1 | x=1, y=0 | x=1, y=1 | interaction: (1,1) - (1,0) - (0,1) + (0,0) |
|---|---|---|---|---|---|
| GT | -0.34 (n=48, right 0.65) | -1.03 (n=48, right 0.86) | +0.92 (n=48, right 0.96) | -0.30 (n=48, right 0.52) | -0.54 |
| LT | -0.41 (n=48, right 0.90) | -0.38 (n=48, right 0.04) | -0.82 (n=48, right 1.00) | -0.42 (n=48, right 0.86) | +0.37 |

Projection of the last prompt token's activation on the first operand's direction (the operand's effect where the answer cannot change; direction from one half of the prompts, regression on the four input values in the other half): coefficient of each input relative to the first operand's, share of variance explained in the half the regression was fitted to, and by two-fold cross-validation within that half, and the mean projection of each cell above the cell (0,0), in the same unit. The inputs here are roles, averaged over the input lines that play them

| gate | layer | second operand | unused input 1 | unused input 2 | R², fitted half | R², held out | cell (0,1) | cell (1,0) | cell (1,1) |
|---|---|---|---|---|---|---|---|---|---|
| GT | L8 | 0.98 | 0.67 | 1.37 | 0.61 | 0.54 | 0.78 | 0.77 | 1.98 |
| GT | L16 | 0.97 | 0.60 | 1.44 | 0.57 | 0.51 | 0.74 | 0.74 | 2.00 |
| GT | L20 | 1.01 | 1.01 | 1.02 | 0.75 | 0.72 | 0.79 | 0.69 | 2.07 |
| GT | L24 | 0.28 | 0.49 | 0.40 | 0.80 | 0.77 | 0.09 | 0.77 | 1.29 |
| GT | L26 | 0.11 | 0.49 | 0.41 | 0.82 | 0.80 | 0.03 | 0.89 | 1.12 |
| GT | L28 | -0.13 | 0.40 | 0.39 | 0.78 | 0.76 | -0.14 | 0.97 | 0.88 |
| GT | L32 | -0.49 | 0.34 | 0.41 | 0.66 | 0.62 | -0.39 | 1.10 | 0.52 |
| LT | L8 | 1.03 | 0.84 | 1.27 | 0.75 | 0.67 | 1.08 | 0.98 | 2.00 |
| LT | L16 | 1.02 | 0.81 | 1.26 | 0.72 | 0.68 | 1.43 | 1.36 | 2.00 |
| LT | L20 | 1.08 | 1.05 | 1.07 | 0.83 | 0.82 | 1.28 | 1.19 | 2.06 |
| LT | L24 | 0.87 | 0.71 | 0.57 | 0.81 | 0.78 | 1.30 | 1.41 | 1.88 |
| LT | L26 | 0.84 | 0.70 | 0.55 | 0.85 | 0.83 | 1.18 | 1.33 | 1.84 |
| LT | L28 | 0.67 | 0.66 | 0.54 | 0.88 | 0.86 | 0.98 | 1.30 | 1.67 |
| LT | L32 | 0.48 | 0.70 | 0.60 | 0.81 | 0.76 | 0.85 | 1.37 | 1.48 |

Arrangement of the four cells at the last prompt token, from the inner products of the differences between the cell means (every prompt of this form is in the run, so the cell means are exact and there is no sampling error).  First and second operand are roles: each is an average over the four input lines, so these numbers are about the operand's slot in the gate line and say nothing on whether different named variables share a direction (the table by input line does).  Cosine: between the effect of the first operand and the effect of the second, each taken where the other operand makes it irrelevant to the answer (+1: the slot does not matter; 0: one axis per slot; -1: the two slots enter with opposite signs).  Share: squared distance between the cells (0,1) and (1,0) over that distance plus the squared distance between (0,0) and (1,1) (0: the slot does not matter; 1/2: one axis per slot; 1: a difference; this one includes the answer where the answers differ).  Lengths: of the two effects, in activation units

| gate | layer | cosine of the two operands' effects | share separating (0,1) from (1,0) | length, first operand | length, second operand |
|---|---|---|---|---|---|
| GT | L8 | +0.71 | 0.00 | 1.2 | 1.0 |
| GT | L16 | +0.51 | 0.00 | 1.8 | 2.1 |
| GT | L20 | +0.63 | 0.00 | 4.4 | 4.1 |
| GT | L24 | +0.06 | 0.47 | 11.2 | 10.4 |
| GT | L26 | +0.01 | 0.51 | 13.8 | 11.8 |
| GT | L28 | -0.16 | 0.61 | 18.8 | 17.2 |
| GT | L32 | -0.39 | 0.76 | 24.9 | 27.7 |
| LT | L8 | +0.72 | 0.00 | 1.1 | 1.2 |
| LT | L16 | +0.54 | 0.00 | 2.3 | 1.9 |
| LT | L20 | +0.60 | 0.00 | 3.8 | 3.9 |
| LT | L24 | +0.22 | 0.15 | 8.8 | 11.5 |
| LT | L26 | +0.32 | 0.11 | 12.2 | 13.6 |
| LT | L28 | +0.28 | 0.13 | 17.4 | 16.9 |
| LT | L32 | +0.10 | 0.18 | 25.1 | 20.7 |

### Pretrained LM: depth-1 circuits, unedited (lm_operands_coder3b_asym_shots11.json; Qwen2.5-Coder-3B-Instruct, 6 solved examples (seed 11), prompt with GT and LT; 384 distinct prompts, all of them)

accuracy by gate type (a tie counts one half): GT 0.78, LT 0.74; prompts with a logit difference of exactly 0: 20 (GT 13, LT 7)

Mean logit difference by cell (x, y), with the share of prompts answered correctly

| gate | x=0, y=0 | x=0, y=1 | x=1, y=0 | x=1, y=1 | interaction: (1,1) - (1,0) - (0,1) + (0,0) |
|---|---|---|---|---|---|
| GT | -0.56 (n=48, right 0.86) | -0.87 (n=48, right 0.97) | +0.36 (n=48, right 0.68) | -0.18 (n=48, right 0.62) | -0.23 |
| LT | -0.78 (n=48, right 1.00) | -0.45 (n=48, right 0.14) | -1.01 (n=48, right 1.00) | -0.59 (n=48, right 0.81) | +0.09 |

Projection of the last prompt token's activation on the first operand's direction (the operand's effect where the answer cannot change; direction from one half of the prompts, regression on the four input values in the other half): coefficient of each input relative to the first operand's, share of variance explained in the half the regression was fitted to, and by two-fold cross-validation within that half, and the mean projection of each cell above the cell (0,0), in the same unit. The inputs here are roles, averaged over the input lines that play them

| gate | layer | second operand | unused input 1 | unused input 2 | R², fitted half | R², held out | cell (0,1) | cell (1,0) | cell (1,1) |
|---|---|---|---|---|---|---|---|---|---|
| GT | L8 | 0.98 | 1.16 | 0.86 | 0.60 | 0.49 | 0.96 | 0.96 | 1.88 |
| GT | L16 | 0.94 | 1.16 | 0.71 | 0.66 | 0.59 | 0.93 | 0.89 | 1.93 |
| GT | L20 | 0.99 | 1.28 | 0.63 | 0.58 | 0.49 | 0.83 | 0.67 | 2.03 |
| GT | L24 | 0.37 | 0.61 | 0.42 | 0.81 | 0.78 | 0.26 | 0.84 | 1.38 |
| GT | L26 | 0.28 | 0.59 | 0.39 | 0.85 | 0.83 | 0.25 | 0.93 | 1.29 |
| GT | L28 | 0.12 | 0.48 | 0.39 | 0.83 | 0.82 | 0.13 | 0.98 | 1.13 |
| GT | L32 | -0.10 | 0.44 | 0.37 | 0.72 | 0.69 | -0.06 | 1.02 | 0.91 |
| LT | L8 | 1.12 | 1.46 | 0.83 | 0.58 | 0.47 | 1.16 | 0.98 | 2.15 |
| LT | L16 | 0.99 | 1.08 | 0.90 | 0.70 | 0.63 | 1.35 | 1.30 | 2.00 |
| LT | L20 | 1.01 | 1.18 | 0.83 | 0.75 | 0.70 | 1.33 | 1.29 | 2.03 |
| LT | L24 | 0.86 | 0.87 | 0.68 | 0.79 | 0.76 | 1.19 | 1.29 | 1.87 |
| LT | L26 | 0.87 | 0.85 | 0.65 | 0.83 | 0.81 | 1.19 | 1.31 | 1.87 |
| LT | L28 | 0.81 | 0.72 | 0.61 | 0.87 | 0.86 | 1.07 | 1.25 | 1.81 |
| LT | L32 | 0.59 | 0.79 | 0.66 | 0.83 | 0.81 | 0.84 | 1.25 | 1.59 |

Arrangement of the four cells at the last prompt token, from the inner products of the differences between the cell means (every prompt of this form is in the run, so the cell means are exact and there is no sampling error).  First and second operand are roles: each is an average over the four input lines, so these numbers are about the operand's slot in the gate line and say nothing on whether different named variables share a direction (the table by input line does).  Cosine: between the effect of the first operand and the effect of the second, each taken where the other operand makes it irrelevant to the answer (+1: the slot does not matter; 0: one axis per slot; -1: the two slots enter with opposite signs).  Share: squared distance between the cells (0,1) and (1,0) over that distance plus the squared distance between (0,0) and (1,1) (0: the slot does not matter; 1/2: one axis per slot; 1: a difference; this one includes the answer where the answers differ).  Lengths: of the two effects, in activation units

| gate | layer | cosine of the two operands' effects | share separating (0,1) from (1,0) | length, first operand | length, second operand |
|---|---|---|---|---|---|
| GT | L8 | +0.69 | 0.00 | 0.9 | 0.9 |
| GT | L16 | +0.62 | 0.00 | 2.0 | 2.7 |
| GT | L20 | +0.52 | 0.00 | 6.1 | 7.0 |
| GT | L24 | +0.22 | 0.37 | 10.8 | 9.9 |
| GT | L26 | +0.25 | 0.36 | 13.6 | 11.2 |
| GT | L28 | +0.15 | 0.45 | 18.0 | 12.5 |
| GT | L32 | -0.11 | 0.61 | 24.5 | 17.0 |
| LT | L8 | +0.71 | 0.00 | 0.9 | 0.9 |
| LT | L16 | +0.65 | 0.00 | 2.9 | 2.1 |
| LT | L20 | +0.55 | 0.00 | 6.7 | 5.6 |
| LT | L24 | +0.32 | 0.13 | 8.9 | 10.1 |
| LT | L26 | +0.42 | 0.09 | 12.6 | 12.0 |
| LT | L28 | +0.43 | 0.12 | 15.6 | 15.3 |
| LT | L32 | +0.27 | 0.21 | 19.6 | 18.5 |

### Pretrained LM: depth-1 circuits, unedited (lm_operands_phi4mini_allcells.json; Phi-4-mini-instruct, 4 solved examples (seed 7); 576 distinct prompts, all of them)

accuracy by gate type (a tie counts one half): AND 0.92, OR 0.91, XOR 0.70; prompts with a logit difference of exactly 0: 17 (AND 3, OR 5, XOR 9)

Mean logit difference by cell (x, y), with the share of prompts answered correctly

| gate | x=0, y=0 | x=0, y=1 | x=1, y=0 | x=1, y=1 | interaction: (1,1) - (1,0) - (0,1) + (0,0) |
|---|---|---|---|---|---|
| AND | -3.10 (n=48, right 1.00) | -3.33 (n=48, right 1.00) | -3.11 (n=48, right 1.00) | +0.40 (n=48, right 0.68) | +3.74 |
| OR | -0.74 (n=48, right 0.66) | +3.02 (n=48, right 1.00) | +2.81 (n=48, right 1.00) | +2.83 (n=48, right 1.00) | -3.75 |
| XOR | -0.06 (n=48, right 0.50) | +0.71 (n=48, right 0.69) | +0.69 (n=48, right 0.74) | -1.35 (n=48, right 0.88) | -2.81 |

Projection of the last prompt token's activation on the first operand's direction (the operand's effect where the answer cannot change; direction from one half of the prompts, regression on the four input values in the other half): coefficient of each input relative to the first operand's, share of variance explained in the half the regression was fitted to, and by two-fold cross-validation within that half, and the mean projection of each cell above the cell (0,0), in the same unit. The inputs here are roles, averaged over the input lines that play them

| gate | layer | second operand | unused input 1 | unused input 2 | R², fitted half | R², held out | cell (0,1) | cell (1,0) | cell (1,1) |
|---|---|---|---|---|---|---|---|---|---|
| AND | L8 | 1.01 | 1.01 | 0.98 | 0.91 | 0.90 | 1.13 | 1.11 | 1.97 |
| AND | L16 | 0.99 | 0.26 | 0.13 | 0.81 | 0.78 | 1.35 | 1.36 | 1.98 |
| AND | L20 | 1.03 | 0.22 | 0.12 | 0.82 | 0.79 | 1.37 | 1.34 | 2.02 |
| AND | L24 | 1.05 | 0.23 | 0.13 | 0.80 | 0.76 | 1.44 | 1.40 | 2.03 |
| AND | L26 | 1.09 | 0.24 | 0.11 | 0.70 | 0.64 | 1.72 | 1.64 | 2.08 |
| AND | L28 | 1.11 | 0.23 | 0.08 | 0.67 | 0.60 | 1.82 | 1.72 | 2.10 |
| OR | L8 | 1.02 | 1.05 | 1.04 | 0.89 | 0.85 | 0.85 | 0.80 | 2.01 |
| OR | L16 | 0.76 | 0.37 | 0.30 | 0.87 | 0.84 | 0.46 | 0.69 | 1.76 |
| OR | L20 | 0.85 | 0.48 | 0.42 | 0.77 | 0.72 | 0.38 | 0.51 | 1.85 |
| OR | L24 | 0.88 | 0.52 | 0.41 | 0.73 | 0.68 | 0.32 | 0.42 | 1.87 |
| OR | L26 | 0.89 | 0.51 | 0.42 | 0.75 | 0.70 | 0.37 | 0.46 | 1.89 |
| OR | L28 | 0.90 | 0.53 | 0.42 | 0.70 | 0.64 | 0.25 | 0.33 | 1.90 |
| XOR | L8 | 1.10 | 1.05 | 1.03 | 0.93 | 0.92 | 1.04 | 0.94 | 2.08 |
| XOR | L16 | 0.96 | 0.51 | 0.39 | 0.94 | 0.92 | 0.89 | 0.93 | 1.96 |
| XOR | L20 | 1.02 | 0.51 | 0.48 | 0.93 | 0.90 | 0.86 | 0.84 | 2.00 |
| XOR | L24 | 1.02 | 0.51 | 0.46 | 0.86 | 0.82 | 0.84 | 0.82 | 1.99 |
| XOR | L26 | 1.02 | 0.50 | 0.44 | 0.83 | 0.79 | 0.83 | 0.81 | 1.99 |
| XOR | L28 | 1.02 | 0.50 | 0.44 | 0.80 | 0.75 | 0.80 | 0.77 | 1.99 |

Arrangement of the four cells at the last prompt token, from the inner products of the differences between the cell means (every prompt of this form is in the run, so the cell means are exact and there is no sampling error).  First and second operand are roles: each is an average over the four input lines, so these numbers are about the operand's slot in the gate line and say nothing on whether different named variables share a direction (the table by input line does).  Cosine: between the effect of the first operand and the effect of the second, each taken where the other operand makes it irrelevant to the answer (+1: the slot does not matter; 0: one axis per slot; -1: the two slots enter with opposite signs).  Share: squared distance between the cells (0,1) and (1,0) over that distance plus the squared distance between (0,0) and (1,1) (0: the slot does not matter; 1/2: one axis per slot; 1: a difference; this one includes the answer where the answers differ).  Lengths: of the two effects, in activation units

| gate | layer | cosine of the two operands' effects | share separating (0,1) from (1,0) | length, first operand | length, second operand |
|---|---|---|---|---|---|
| AND | L8 | +1.00 | 0.00 | 0.7 | 0.7 |
| AND | L16 | +0.92 | 0.05 | 8.9 | 9.5 |
| AND | L20 | +0.97 | 0.02 | 17.2 | 18.0 |
| AND | L24 | +0.97 | 0.02 | 26.1 | 27.5 |
| AND | L26 | +0.97 | 0.02 | 29.9 | 32.4 |
| AND | L28 | +0.97 | 0.02 | 32.4 | 35.3 |
| OR | L8 | +1.00 | 0.00 | 0.7 | 0.7 |
| OR | L16 | +0.92 | 0.06 | 10.0 | 8.9 |
| OR | L20 | +0.96 | 0.02 | 21.9 | 20.3 |
| OR | L24 | +0.97 | 0.02 | 37.5 | 35.2 |
| OR | L26 | +0.98 | 0.01 | 46.8 | 44.2 |
| OR | L28 | +0.98 | 0.02 | 52.9 | 50.3 |
| XOR | L8 | +1.00 | 0.00 | 0.6 | 0.6 |
| XOR | L16 | +0.89 | 0.05 | 6.8 | 7.0 |
| XOR | L20 | +0.96 | 0.02 | 16.6 | 17.4 |
| XOR | L24 | +0.97 | 0.02 | 29.4 | 31.0 |
| XOR | L26 | +0.96 | 0.02 | 35.7 | 37.7 |
| XOR | L28 | +0.96 | 0.02 | 40.9 | 43.3 |

### Pretrained LM: the answer token's state as a function of the four inputs (lm_anova_coder3b_allcells.json; 576 prompts, from coder3b_allcells.npz)

For each gate line all 16 input assignments are in the run, so the state at the last prompt token is an exact sum of one term per non-empty subset of the inputs (a vector times +1 or -1 according to how many inputs of the subset are 1). The table gives the share of the variance over the 16 assignments that each kind of subset carries, averaged over the gate lines; nothing is fitted.

| gate | term | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | first operand alone | 0.23 | 0.17 | 0.17 | 0.18 | 0.18 | 0.21 | 0.24 | 0.28 | 0.34 | 0.35 | 0.37 | 0.33 |
| AND | second operand alone | 0.23 | 0.18 | 0.18 | 0.18 | 0.19 | 0.21 | 0.26 | 0.27 | 0.30 | 0.31 | 0.31 | 0.32 |
| AND | an unused input alone (two subsets) | 0.47 | 0.35 | 0.36 | 0.37 | 0.36 | 0.30 | 0.23 | 0.21 | 0.13 | 0.11 | 0.11 | 0.12 |
| AND | the two operands together | 0.01 | 0.04 | 0.04 | 0.04 | 0.04 | 0.05 | 0.06 | 0.06 | 0.09 | 0.10 | 0.10 | 0.10 |
| AND | an operand with an unused input (four subsets) | 0.03 | 0.17 | 0.17 | 0.16 | 0.15 | 0.15 | 0.14 | 0.12 | 0.09 | 0.08 | 0.06 | 0.08 |
| AND | the two unused inputs together | 0.01 | 0.04 | 0.04 | 0.04 | 0.04 | 0.03 | 0.02 | 0.02 | 0.01 | 0.01 | 0.01 | 0.01 |
| AND | three or four inputs (five subsets) | 0.03 | 0.04 | 0.04 | 0.03 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 |
| OR | first operand alone | 0.23 | 0.17 | 0.17 | 0.19 | 0.19 | 0.21 | 0.26 | 0.29 | 0.34 | 0.35 | 0.35 | 0.32 |
| OR | second operand alone | 0.23 | 0.18 | 0.18 | 0.18 | 0.19 | 0.21 | 0.22 | 0.22 | 0.22 | 0.23 | 0.23 | 0.20 |
| OR | an unused input alone (two subsets) | 0.47 | 0.35 | 0.35 | 0.37 | 0.37 | 0.32 | 0.26 | 0.24 | 0.17 | 0.15 | 0.14 | 0.13 |
| OR | the two operands together | 0.01 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.05 | 0.06 | 0.09 | 0.10 | 0.12 | 0.14 |
| OR | an operand with an unused input (four subsets) | 0.03 | 0.18 | 0.18 | 0.15 | 0.15 | 0.14 | 0.13 | 0.12 | 0.11 | 0.10 | 0.09 | 0.13 |
| OR | the two unused inputs together | 0.01 | 0.04 | 0.04 | 0.04 | 0.04 | 0.03 | 0.03 | 0.02 | 0.01 | 0.01 | 0.01 | 0.01 |
| OR | three or four inputs (five subsets) | 0.02 | 0.04 | 0.04 | 0.03 | 0.04 | 0.04 | 0.04 | 0.04 | 0.06 | 0.06 | 0.06 | 0.07 |
| XOR | first operand alone | 0.23 | 0.18 | 0.18 | 0.19 | 0.19 | 0.21 | 0.23 | 0.23 | 0.31 | 0.25 | 0.22 | 0.19 |
| XOR | second operand alone | 0.23 | 0.18 | 0.18 | 0.18 | 0.19 | 0.21 | 0.22 | 0.21 | 0.22 | 0.17 | 0.15 | 0.14 |
| XOR | an unused input alone (two subsets) | 0.46 | 0.36 | 0.36 | 0.37 | 0.37 | 0.34 | 0.28 | 0.27 | 0.17 | 0.14 | 0.13 | 0.16 |
| XOR | the two operands together | 0.01 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.05 | 0.06 | 0.09 | 0.18 | 0.21 | 0.20 |
| XOR | an operand with an unused input (four subsets) | 0.03 | 0.17 | 0.17 | 0.15 | 0.14 | 0.13 | 0.14 | 0.15 | 0.14 | 0.18 | 0.19 | 0.22 |
| XOR | the two unused inputs together | 0.01 | 0.04 | 0.04 | 0.04 | 0.04 | 0.03 | 0.03 | 0.03 | 0.02 | 0.01 | 0.02 | 0.02 |
| XOR | three or four inputs (five subsets) | 0.03 | 0.04 | 0.03 | 0.03 | 0.04 | 0.04 | 0.04 | 0.05 | 0.06 | 0.08 | 0.08 | 0.07 |

Cosines between such terms: the term of the two operands in gate lines that name different pairs of variables (near 1: the gate's result is written along one direction whatever it was computed from), and the term of one and the same subset in two gate lines with different operands (near 1: that term does not depend on the gate line; near 0: it is specific to the prompt, which rounding noise would also give).

| gate | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | operand-pair term, two gate lines with different pairs | +0.33 | +0.05 | +0.10 | +0.29 | +0.35 | +0.38 | +0.50 | +0.55 | +0.63 | +0.69 | +0.71 | +0.69 |
| AND | operand-pair term, same pair with the slots swapped | +0.43 | +0.97 | +0.94 | +0.97 | +0.95 | +0.91 | +0.86 | +0.84 | +0.87 | +0.87 | +0.87 | +0.89 |
| AND | one input's term, two gate lines with other operands | +0.95 | +0.99 | +0.98 | +0.99 | +0.96 | +0.89 | +0.81 | +0.81 | +0.75 | +0.75 | +0.77 | +0.79 |
| AND | one pair's term where it is the operand pair of neither line | +0.43 | +0.97 | +0.95 | +0.97 | +0.94 | +0.86 | +0.75 | +0.72 | +0.64 | +0.59 | +0.56 | +0.63 |
| AND | one triple's term, two gate lines with other operands | +0.06 | +0.91 | +0.81 | +0.90 | +0.91 | +0.82 | +0.67 | +0.64 | +0.57 | +0.56 | +0.54 | +0.58 |
| OR | operand-pair term, two gate lines with different pairs | +0.34 | +0.05 | +0.10 | +0.29 | +0.39 | +0.41 | +0.44 | +0.59 | +0.67 | +0.74 | +0.76 | +0.75 |
| OR | operand-pair term, same pair with the slots swapped | +0.42 | +0.97 | +0.95 | +0.97 | +0.96 | +0.93 | +0.87 | +0.87 | +0.88 | +0.90 | +0.90 | +0.90 |
| OR | one input's term, two gate lines with other operands | +0.96 | +0.99 | +0.98 | +0.99 | +0.97 | +0.91 | +0.84 | +0.83 | +0.77 | +0.79 | +0.81 | +0.74 |
| OR | one pair's term where it is the operand pair of neither line | +0.42 | +0.97 | +0.95 | +0.97 | +0.96 | +0.87 | +0.77 | +0.74 | +0.61 | +0.56 | +0.54 | +0.62 |
| OR | one triple's term, two gate lines with other operands | +0.07 | +0.92 | +0.84 | +0.91 | +0.92 | +0.83 | +0.70 | +0.64 | +0.56 | +0.53 | +0.50 | +0.49 |
| XOR | operand-pair term, two gate lines with different pairs | +0.33 | +0.06 | +0.11 | +0.30 | +0.43 | +0.44 | +0.49 | +0.57 | +0.69 | +0.83 | +0.83 | +0.83 |
| XOR | operand-pair term, same pair with the slots swapped | +0.37 | +0.96 | +0.94 | +0.97 | +0.96 | +0.94 | +0.88 | +0.87 | +0.89 | +0.93 | +0.92 | +0.92 |
| XOR | one input's term, two gate lines with other operands | +0.96 | +0.98 | +0.98 | +0.99 | +0.97 | +0.94 | +0.87 | +0.84 | +0.78 | +0.71 | +0.69 | +0.70 |
| XOR | one pair's term where it is the operand pair of neither line | +0.39 | +0.97 | +0.94 | +0.97 | +0.96 | +0.91 | +0.80 | +0.78 | +0.66 | +0.60 | +0.57 | +0.64 |
| XOR | one triple's term, two gate lines with other operands | +0.06 | +0.89 | +0.79 | +0.90 | +0.93 | +0.87 | +0.74 | +0.69 | +0.60 | +0.51 | +0.47 | +0.46 |

The term of an operand's own value, compared between two gate lines (cosine; the two share no prompt): the same input line or another one, named in the same operand slot or in the other. One direction per named variable gives high values in the first two rows only; one direction per operand role gives high values in the first and third; one shared direction gives four equal rows. Last rows: an operand's term against the term of the same input line in a gate line that does not use it.

| gate | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | same input line, same slot | +0.96 | +0.99 | +0.98 | +0.99 | +0.97 | +0.93 | +0.91 | +0.91 | +0.91 | +0.91 | +0.92 | +0.91 |
| AND | same input line, other slot | +0.96 | +0.99 | +0.98 | +0.99 | +0.97 | +0.93 | +0.88 | +0.89 | +0.90 | +0.91 | +0.92 | +0.91 |
| AND | another input line, same slot | +0.80 | +0.24 | +0.32 | +0.59 | +0.50 | +0.52 | +0.63 | +0.67 | +0.75 | +0.80 | +0.82 | +0.83 |
| AND | another input line, other slot | +0.80 | +0.24 | +0.32 | +0.59 | +0.50 | +0.52 | +0.62 | +0.66 | +0.75 | +0.80 | +0.82 | +0.82 |
| AND | first operand against the same line unused | +0.96 | +0.99 | +0.98 | +0.98 | +0.96 | +0.87 | +0.78 | +0.76 | +0.67 | +0.68 | +0.71 | +0.73 |
| AND | second operand against the same line unused | +0.95 | +0.99 | +0.98 | +0.99 | +0.95 | +0.86 | +0.76 | +0.76 | +0.69 | +0.70 | +0.73 | +0.75 |
| OR | same input line, same slot | +0.96 | +0.99 | +0.98 | +0.99 | +0.98 | +0.95 | +0.92 | +0.92 | +0.89 | +0.90 | +0.90 | +0.88 |
| OR | same input line, other slot | +0.96 | +0.99 | +0.98 | +0.99 | +0.98 | +0.95 | +0.90 | +0.89 | +0.86 | +0.88 | +0.89 | +0.85 |
| OR | another input line, same slot | +0.80 | +0.23 | +0.31 | +0.60 | +0.55 | +0.58 | +0.62 | +0.67 | +0.71 | +0.78 | +0.79 | +0.77 |
| OR | another input line, other slot | +0.80 | +0.23 | +0.31 | +0.60 | +0.55 | +0.58 | +0.60 | +0.66 | +0.70 | +0.77 | +0.78 | +0.75 |
| OR | first operand against the same line unused | +0.96 | +0.99 | +0.98 | +0.99 | +0.97 | +0.90 | +0.80 | +0.79 | +0.68 | +0.72 | +0.74 | +0.62 |
| OR | second operand against the same line unused | +0.95 | +0.99 | +0.98 | +0.99 | +0.97 | +0.89 | +0.81 | +0.81 | +0.76 | +0.78 | +0.80 | +0.74 |
| XOR | same input line, same slot | +0.96 | +0.99 | +0.98 | +0.99 | +0.98 | +0.96 | +0.92 | +0.91 | +0.87 | +0.78 | +0.73 | +0.72 |
| XOR | same input line, other slot | +0.96 | +0.98 | +0.98 | +0.99 | +0.98 | +0.96 | +0.90 | +0.88 | +0.84 | +0.76 | +0.72 | +0.71 |
| XOR | another input line, same slot | +0.81 | +0.27 | +0.36 | +0.60 | +0.55 | +0.60 | +0.61 | +0.58 | +0.64 | +0.57 | +0.53 | +0.53 |
| XOR | another input line, other slot | +0.81 | +0.27 | +0.36 | +0.60 | +0.55 | +0.59 | +0.59 | +0.56 | +0.62 | +0.54 | +0.49 | +0.49 |
| XOR | first operand against the same line unused | +0.96 | +0.99 | +0.98 | +0.99 | +0.97 | +0.94 | +0.84 | +0.82 | +0.70 | +0.62 | +0.60 | +0.59 |
| XOR | second operand against the same line unused | +0.95 | +0.98 | +0.98 | +0.99 | +0.97 | +0.93 | +0.84 | +0.82 | +0.77 | +0.71 | +0.71 | +0.73 |

The same terms compared between gate words (near 1: the term does not depend on the gate word). 'Same gate line': the two prompts name the same operands and differ in the gate word alone.

| gate words | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND and OR | one input's term, same gate line | +0.97 | +0.99 | +0.99 | +0.98 | +0.95 | +0.84 | +0.75 | +0.74 | +0.62 | +0.52 | +0.52 | +0.43 |
| AND and OR | one input's term, gate lines with other operands | +0.95 | +0.98 | +0.98 | +0.97 | +0.92 | +0.77 | +0.63 | +0.64 | +0.52 | +0.44 | +0.46 | +0.37 |
| AND and OR | one pair's term where it is not the operand pair, same gate line | +0.40 | +0.98 | +0.95 | +0.97 | +0.90 | +0.77 | +0.71 | +0.63 | +0.47 | +0.34 | +0.27 | +0.36 |
| AND and OR | operand-pair term, same gate line | +0.43 | +0.98 | +0.96 | +0.97 | +0.91 | +0.80 | +0.66 | +0.45 | +0.07 | -0.20 | -0.37 | -0.21 |
| AND and OR | operand-pair term, gate lines with different pairs | +0.33 | +0.05 | +0.10 | +0.29 | +0.32 | +0.33 | +0.28 | +0.20 | -0.03 | -0.24 | -0.38 | -0.21 |
| AND and XOR | one input's term, same gate line | +0.97 | +0.99 | +0.98 | +0.98 | +0.91 | +0.74 | +0.69 | +0.65 | +0.50 | +0.34 | +0.31 | +0.39 |
| AND and XOR | one input's term, gate lines with other operands | +0.95 | +0.98 | +0.97 | +0.97 | +0.89 | +0.69 | +0.60 | +0.58 | +0.42 | +0.28 | +0.27 | +0.36 |
| AND and XOR | one pair's term where it is not the operand pair, same gate line | +0.40 | +0.97 | +0.94 | +0.96 | +0.87 | +0.72 | +0.63 | +0.53 | +0.38 | +0.22 | +0.16 | +0.26 |
| AND and XOR | operand-pair term, same gate line | +0.40 | +0.97 | +0.94 | +0.96 | +0.88 | +0.73 | +0.54 | +0.38 | +0.05 | -0.22 | -0.37 | -0.25 |
| AND and XOR | operand-pair term, gate lines with different pairs | +0.33 | +0.05 | +0.10 | +0.29 | +0.33 | +0.32 | +0.23 | +0.18 | -0.02 | -0.24 | -0.37 | -0.26 |
| OR and XOR | one input's term, same gate line | +0.97 | +0.99 | +0.98 | +0.98 | +0.96 | +0.85 | +0.80 | +0.77 | +0.71 | +0.60 | +0.53 | +0.48 |
| OR and XOR | one input's term, gate lines with other operands | +0.95 | +0.98 | +0.97 | +0.97 | +0.94 | +0.80 | +0.69 | +0.66 | +0.57 | +0.45 | +0.39 | +0.33 |
| OR and XOR | one pair's term where it is not the operand pair, same gate line | +0.39 | +0.97 | +0.94 | +0.96 | +0.94 | +0.83 | +0.78 | +0.75 | +0.68 | +0.65 | +0.61 | +0.66 |
| OR and XOR | operand-pair term, same gate line | +0.38 | +0.97 | +0.94 | +0.96 | +0.94 | +0.85 | +0.79 | +0.77 | +0.77 | +0.79 | +0.77 | +0.77 |
| OR and XOR | operand-pair term, gate lines with different pairs | +0.32 | +0.05 | +0.10 | +0.29 | +0.39 | +0.39 | +0.40 | +0.49 | +0.57 | +0.66 | +0.65 | +0.66 |

Reading values off the last prompt token. 'Own direction': one input line's value read along the difference between the mean states with that line 1 and 0, with the midpoint as threshold, fitted on 11 gate lines and tested on the 16 prompts of the 12th. 'Probe': a minimum-norm least-squares probe, same split. The probe is also fitted to targets that are no variable of the circuit (the parity of two inputs, of all four). 'New assignment': the probe is fitted on 15 of the 16 input assignments and tested on the 12 prompts of the one left out, which a probe that only tells the assignments apart cannot get right.

| gate | readoff | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | own direction, the line is an operand | 0.71 | 0.91 | 0.85 | 0.74 | 0.80 | 0.85 | 0.84 | 0.83 | 0.78 | 0.77 | 0.77 | 0.76 |
| AND | own direction, the line is unused | 0.70 | 0.91 | 0.87 | 0.77 | 0.81 | 0.80 | 0.72 | 0.68 | 0.60 | 0.58 | 0.59 | 0.60 |
| AND | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| AND | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| AND | probe for the parity of the two operands | 0.86 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 | 0.99 |
| AND | probe for the parity of another pair of inputs | 0.84 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.99 | 0.98 | 0.98 | 0.98 |
| AND | probe for the parity of all four inputs | 0.64 | 1.00 | 1.00 | 0.99 | 0.99 | 0.98 | 0.96 | 0.96 | 0.97 | 0.95 | 0.93 | 0.94 |
| AND | new assignment: probe for one input | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.98 |
| AND | new assignment: probe for the parity of two inputs | 0.49 | 0.74 | 0.72 | 0.74 | 0.75 | 0.71 | 0.67 | 0.64 | 0.63 | 0.62 | 0.61 | 0.61 |
| AND | new assignment: probe for the parity of all four inputs | 0.20 | 0.02 | 0.00 | 0.06 | 0.03 | 0.04 | 0.15 | 0.12 | 0.09 | 0.12 | 0.11 | 0.12 |
| OR | own direction, the line is an operand | 0.71 | 0.90 | 0.86 | 0.75 | 0.80 | 0.84 | 0.85 | 0.83 | 0.80 | 0.79 | 0.78 | 0.79 |
| OR | own direction, the line is unused | 0.70 | 0.92 | 0.87 | 0.77 | 0.80 | 0.78 | 0.73 | 0.71 | 0.67 | 0.63 | 0.62 | 0.64 |
| OR | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| OR | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| OR | probe for the parity of the two operands | 0.82 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.98 | 1.00 | 1.00 | 0.98 | 0.99 |
| OR | probe for the parity of another pair of inputs | 0.78 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.98 | 0.99 | 0.97 | 0.98 | 0.98 |
| OR | probe for the parity of all four inputs | 0.70 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.94 | 0.96 | 0.96 | 0.96 | 0.95 |
| OR | new assignment: probe for one input | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.99 | 0.99 |
| OR | new assignment: probe for the parity of two inputs | 0.48 | 0.72 | 0.72 | 0.75 | 0.72 | 0.66 | 0.62 | 0.60 | 0.59 | 0.59 | 0.58 | 0.56 |
| OR | new assignment: probe for the parity of all four inputs | 0.26 | 0.04 | 0.00 | 0.08 | 0.09 | 0.04 | 0.14 | 0.16 | 0.22 | 0.21 | 0.25 | 0.34 |
| XOR | own direction, the line is an operand | 0.71 | 0.90 | 0.85 | 0.73 | 0.80 | 0.82 | 0.83 | 0.82 | 0.82 | 0.83 | 0.81 | 0.78 |
| XOR | own direction, the line is unused | 0.70 | 0.89 | 0.85 | 0.76 | 0.79 | 0.78 | 0.76 | 0.75 | 0.67 | 0.65 | 0.66 | 0.67 |
| XOR | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| XOR | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| XOR | probe for the parity of the two operands | 0.76 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.98 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 |
| XOR | probe for the parity of another pair of inputs | 0.80 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.98 | 0.98 | 0.98 | 0.98 |
| XOR | probe for the parity of all four inputs | 0.66 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.97 | 0.97 | 0.95 | 0.96 | 0.96 |
| XOR | new assignment: probe for one input | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| XOR | new assignment: probe for the parity of two inputs | 0.46 | 0.75 | 0.72 | 0.74 | 0.72 | 0.69 | 0.65 | 0.63 | 0.63 | 0.61 | 0.58 | 0.58 |
| XOR | new assignment: probe for the parity of all four inputs | 0.19 | 0.07 | 0.00 | 0.12 | 0.17 | 0.27 | 0.12 | 0.15 | 0.17 | 0.18 | 0.12 | 0.22 |

The same decomposition of the model's logit difference: share of its variance over the 16 assignments, pooled over the gate lines. A model that computed the gate from its two operands would have nothing outside the first, second and fourth column.

| gate | a model that computed the gate | first operand alone | second operand alone | an unused input alone (two subsets) | the two operands together | an operand with an unused input (four subsets) | the two unused inputs together | three or four inputs (five subsets) |
|---|---|---|---|---|---|---|---|---|
| AND | one third each for x, y and xy | 0.41 | 0.41 | 0.10 | 0.05 | 0.01 | 0.00 | 0.01 |
| OR | one third each for x, y and xy | 0.41 | 0.31 | 0.12 | 0.10 | 0.05 | 0.00 | 0.02 |
| XOR | all of it in xy | 0.04 | 0.02 | 0.02 | 0.46 | 0.39 | 0.01 | 0.07 |

Logit difference, by gate line: accuracy on the 16 prompts, the coefficient of the operand pair, and the three largest other coefficients (subsets written with the variables' names).

| gate | operands | accuracy | first operand alone | second operand alone | the two operands together | largest other terms |
|---|---|---|---|---|---|---|
| AND | var1, var2 | 1.00 | -1.62 | -2.10 | +0.74 | {var3} -0.57; {var1, var2, var3} +0.20; {var1, var4} +0.12 |
| AND | var1, var3 | 1.00 | -1.17 | -1.66 | +0.33 | {var2} -0.75; {var4} -0.38; {var1, var4} +0.20 |
| AND | var1, var4 | 0.88 | -1.00 | -1.17 | +0.56 | {var2} -0.41; {var3} -0.31; {var2, var4} +0.22 |
| AND | var2, var1 | 0.88 | -2.02 | -1.19 | +0.36 | {var3} -0.62; {var1, var2, var3} +0.36; {var1, var3} -0.22 |
| AND | var2, var3 | 1.00 | -1.26 | -1.99 | +0.54 | {var1} -0.77; {var4} -0.32; {var1, var2, var3} +0.27 |
| AND | var2, var4 | 0.88 | -0.81 | -1.08 | +0.56 | {var3} -0.41; {var1} -0.38; {var1, var2, var3} +0.16 |
| AND | var3, var1 | 0.81 | -1.76 | -0.77 | +0.01 | {var2} -0.80; {var4} -0.24; {var1, var2, var3} +0.12 |
| AND | var3, var2 | 0.94 | -1.59 | -1.02 | +0.29 | {var1} -0.70; {var4} -0.26; {var1, var3, var4} +0.20 |
| AND | var3, var4 | 1.00 | -1.20 | -1.67 | +0.67 | {var1} -0.30; {var2} -0.28; {var2, var4} +0.19 |
| AND | var4, var1 | 0.94 | -1.02 | -0.73 | +0.30 | {var2} -0.62; {var3} -0.48; {var2, var3} -0.20 |
| AND | var4, var2 | 0.94 | -0.98 | -0.74 | +0.32 | {var3} -0.52; {var1} -0.37; {var1, var2} -0.10 |
| AND | var4, var3 | 1.00 | -1.37 | -1.32 | +0.57 | {var2} -0.38; {var1} -0.37; {var2, var3} -0.16 |
| OR | var1, var2 | 0.94 | -1.22 | -1.45 | -0.95 | {var3} -0.55; {var4} -0.48; {var2, var3} -0.47 |
| OR | var1, var3 | 0.94 | -0.92 | -0.97 | -0.61 | {var2} -0.61; {var4} -0.52; {var2, var3} -0.27 |
| OR | var1, var4 | 0.94 | -0.89 | -1.42 | -0.75 | {var2} -0.52; {var3} -0.48; {var2, var4} -0.34 |
| OR | var2, var1 | 0.94 | -1.36 | -0.80 | -0.47 | {var4} -0.50; {var3} -0.48; {var2, var3} -0.38 |
| OR | var2, var3 | 1.00 | -1.24 | -1.07 | -0.71 | {var4} -0.54; {var1} -0.45; {var2, var4} -0.15 |
| OR | var2, var4 | 0.94 | -1.14 | -1.27 | -0.42 | {var3} -0.50; {var1} -0.41; {var1, var4} -0.41 |
| OR | var3, var1 | 0.88 | -1.05 | -0.64 | -0.33 | {var2} -0.59; {var4} -0.48; {var2, var3} -0.28 |
| OR | var3, var2 | 0.94 | -1.19 | -0.84 | -0.48 | {var4} -0.52; {var1} -0.47; {var1, var3} -0.14 |
| OR | var3, var4 | 1.00 | -1.30 | -1.60 | -0.73 | {var2} -0.37; {var1} -0.27; {var1, var4} -0.20 |
| OR | var4, var1 | 0.94 | -1.15 | -0.37 | -0.35 | {var2} -0.40; {var3} -0.34; {var2, var4} -0.26 |
| OR | var4, var2 | 0.88 | -1.31 | -0.58 | -0.38 | {var3} -0.39; {var1, var4} -0.31; {var1} -0.23 |
| OR | var4, var3 | 1.00 | -1.60 | -0.80 | -0.59 | {var2} -0.30; {var2, var3, var4} -0.20; {var2, var3} -0.16 |
| XOR | var1, var2 | 0.72 | -0.32 | -0.01 | -1.04 | {var2, var3} -1.02; {var2, var4} -0.54; {var1, var3} -0.52 |
| XOR | var1, var3 | 0.78 | -0.26 | +0.32 | -0.63 | {var3, var4} -0.57; {var2, var3} -0.45; {var1, var2, var3} -0.37 |
| XOR | var1, var4 | 0.75 | -0.16 | -0.09 | -0.73 | {var3, var4} -0.73; {var2, var4} -0.52; {var1, var3} -0.42 |
| XOR | var2, var1 | 0.75 | -0.23 | -0.26 | -0.49 | {var2, var3} -0.77; {var2, var4} -0.41; {var1, var2, var3} -0.23 |
| XOR | var2, var3 | 0.88 | -0.14 | +0.00 | -1.16 | {var3, var4} -0.50; {var2, var4} -0.39; {var1, var3} -0.23 |
| XOR | var2, var4 | 0.81 | -0.48 | -0.13 | -0.71 | {var3, var4} -0.52; {var2, var3} -0.49; {var1, var2} -0.32 |
| XOR | var3, var1 | 0.62 | +0.26 | -0.16 | -0.23 | {var3, var4} -0.45; {var2, var3} -0.32; {var1, var2, var3} -0.21 |
| XOR | var3, var2 | 0.84 | -0.08 | -0.09 | -0.78 | {var3, var4} -0.41; {var2, var4} -0.23; {var1, var2, var3} -0.20 |
| XOR | var3, var4 | 1.00 | -0.04 | -0.10 | -1.45 | {var2, var3} -0.26; {var2, var4} -0.26; {var1, var3} -0.23 |
| XOR | var4, var1 | 0.62 | -0.07 | -0.01 | -0.37 | {var3, var4} -0.59; {var2, var4} -0.41; {var1, var2, var4} -0.24 |
| XOR | var4, var2 | 0.78 | -0.45 | -0.15 | -0.51 | {var3, var4} -0.49; {var2, var3} -0.23; {var1, var4} -0.20 |
| XOR | var4, var3 | 1.00 | -0.18 | +0.12 | -0.99 | {var2, var4} -0.23; {var2, var3, var4} -0.20; {var1, var4} -0.16 |

### Pretrained LM: the answer token's state as a function of the four inputs (lm_anova_coder3b_asym.json; 384 prompts, from coder3b_asym_gtlt.npz)

For each gate line all 16 input assignments are in the run, so the state at the last prompt token is an exact sum of one term per non-empty subset of the inputs (a vector times +1 or -1 according to how many inputs of the subset are 1). The table gives the share of the variance over the 16 assignments that each kind of subset carries, averaged over the gate lines; nothing is fitted.

| gate | term | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| GT | first operand alone | 0.22 | 0.16 | 0.15 | 0.15 | 0.17 | 0.24 | 0.24 | 0.28 | 0.30 | 0.29 | 0.29 | 0.27 |
| GT | second operand alone | 0.23 | 0.16 | 0.14 | 0.14 | 0.17 | 0.16 | 0.26 | 0.24 | 0.24 | 0.27 | 0.28 | 0.26 |
| GT | an unused input alone (two subsets) | 0.47 | 0.32 | 0.30 | 0.29 | 0.35 | 0.29 | 0.20 | 0.20 | 0.18 | 0.17 | 0.18 | 0.17 |
| GT | the two operands together | 0.01 | 0.04 | 0.05 | 0.06 | 0.04 | 0.05 | 0.07 | 0.07 | 0.07 | 0.07 | 0.06 | 0.07 |
| GT | an operand with an unused input (four subsets) | 0.04 | 0.17 | 0.20 | 0.23 | 0.17 | 0.18 | 0.16 | 0.15 | 0.14 | 0.13 | 0.13 | 0.16 |
| GT | the two unused inputs together | 0.01 | 0.04 | 0.05 | 0.06 | 0.04 | 0.04 | 0.03 | 0.03 | 0.02 | 0.02 | 0.02 | 0.03 |
| GT | three or four inputs (five subsets) | 0.02 | 0.09 | 0.11 | 0.09 | 0.05 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 |
| LT | first operand alone | 0.23 | 0.16 | 0.15 | 0.15 | 0.17 | 0.20 | 0.18 | 0.22 | 0.25 | 0.25 | 0.25 | 0.22 |
| LT | second operand alone | 0.23 | 0.16 | 0.15 | 0.15 | 0.17 | 0.21 | 0.29 | 0.28 | 0.25 | 0.23 | 0.22 | 0.24 |
| LT | an unused input alone (two subsets) | 0.47 | 0.32 | 0.30 | 0.29 | 0.34 | 0.28 | 0.21 | 0.22 | 0.22 | 0.23 | 0.24 | 0.22 |
| LT | the two operands together | 0.01 | 0.04 | 0.05 | 0.06 | 0.04 | 0.05 | 0.07 | 0.07 | 0.07 | 0.08 | 0.08 | 0.08 |
| LT | an operand with an unused input (four subsets) | 0.04 | 0.17 | 0.20 | 0.22 | 0.18 | 0.17 | 0.17 | 0.15 | 0.15 | 0.15 | 0.15 | 0.16 |
| LT | the two unused inputs together | 0.01 | 0.04 | 0.05 | 0.06 | 0.04 | 0.04 | 0.03 | 0.03 | 0.03 | 0.03 | 0.03 | 0.03 |
| LT | three or four inputs (five subsets) | 0.02 | 0.09 | 0.10 | 0.08 | 0.06 | 0.05 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.05 |

Cosines between such terms: the term of the two operands in gate lines that name different pairs of variables (near 1: the gate's result is written along one direction whatever it was computed from), and the term of one and the same subset in two gate lines with different operands (near 1: that term does not depend on the gate line; near 0: it is specific to the prompt, which rounding noise would also give).

| gate | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| GT | operand-pair term, two gate lines with different pairs | +0.42 | +0.14 | +0.19 | +0.37 | +0.50 | +0.48 | +0.53 | +0.49 | +0.43 | +0.40 | +0.38 | +0.35 |
| GT | operand-pair term, same pair with the slots swapped | +0.50 | +0.96 | +0.94 | +0.97 | +0.96 | +0.87 | +0.61 | +0.49 | +0.32 | +0.26 | +0.23 | +0.18 |
| GT | one input's term, two gate lines with other operands | +0.95 | +0.98 | +0.97 | +0.98 | +0.97 | +0.91 | +0.62 | +0.60 | +0.54 | +0.47 | +0.44 | +0.40 |
| GT | one pair's term where it is the operand pair of neither line | +0.51 | +0.96 | +0.94 | +0.97 | +0.95 | +0.85 | +0.68 | +0.63 | +0.57 | +0.52 | +0.50 | +0.51 |
| GT | one triple's term, two gate lines with other operands | +0.07 | +0.90 | +0.83 | +0.88 | +0.89 | +0.79 | +0.56 | +0.46 | +0.43 | +0.37 | +0.35 | +0.33 |
| LT | operand-pair term, two gate lines with different pairs | +0.44 | +0.14 | +0.19 | +0.41 | +0.46 | +0.49 | +0.53 | +0.56 | +0.57 | +0.56 | +0.56 | +0.53 |
| LT | operand-pair term, same pair with the slots swapped | +0.47 | +0.96 | +0.95 | +0.97 | +0.95 | +0.92 | +0.79 | +0.77 | +0.74 | +0.73 | +0.73 | +0.71 |
| LT | one input's term, two gate lines with other operands | +0.96 | +0.98 | +0.98 | +0.98 | +0.97 | +0.88 | +0.72 | +0.77 | +0.76 | +0.74 | +0.73 | +0.68 |
| LT | one pair's term where it is the operand pair of neither line | +0.50 | +0.96 | +0.95 | +0.97 | +0.95 | +0.84 | +0.70 | +0.69 | +0.67 | +0.66 | +0.65 | +0.60 |
| LT | one triple's term, two gate lines with other operands | +0.12 | +0.90 | +0.82 | +0.89 | +0.89 | +0.79 | +0.59 | +0.55 | +0.52 | +0.53 | +0.53 | +0.44 |

The term of an operand's own value, compared between two gate lines (cosine; the two share no prompt): the same input line or another one, named in the same operand slot or in the other. One direction per named variable gives high values in the first two rows only; one direction per operand role gives high values in the first and third; one shared direction gives four equal rows. Last rows: an operand's term against the term of the same input line in a gate line that does not use it.

| gate | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| GT | same input line, same slot | +0.96 | +0.99 | +0.98 | +0.98 | +0.98 | +0.96 | +0.91 | +0.90 | +0.91 | +0.91 | +0.91 | +0.88 |
| GT | same input line, other slot | +0.96 | +0.98 | +0.97 | +0.98 | +0.97 | +0.91 | +0.25 | +0.19 | +0.03 | -0.13 | -0.21 | -0.24 |
| GT | another input line, same slot | +0.81 | +0.27 | +0.22 | +0.45 | +0.51 | +0.53 | +0.59 | +0.61 | +0.65 | +0.70 | +0.72 | +0.66 |
| GT | another input line, other slot | +0.81 | +0.27 | +0.22 | +0.45 | +0.51 | +0.50 | +0.02 | -0.01 | -0.11 | -0.25 | -0.31 | -0.33 |
| GT | first operand against the same line unused | +0.96 | +0.98 | +0.97 | +0.98 | +0.97 | +0.85 | +0.71 | +0.73 | +0.72 | +0.67 | +0.66 | +0.59 |
| GT | second operand against the same line unused | +0.95 | +0.98 | +0.97 | +0.98 | +0.97 | +0.92 | +0.44 | +0.39 | +0.29 | +0.19 | +0.14 | +0.15 |
| LT | same input line, same slot | +0.96 | +0.99 | +0.98 | +0.98 | +0.97 | +0.95 | +0.88 | +0.89 | +0.90 | +0.89 | +0.89 | +0.87 |
| LT | same input line, other slot | +0.96 | +0.98 | +0.98 | +0.98 | +0.97 | +0.93 | +0.69 | +0.72 | +0.69 | +0.63 | +0.60 | +0.49 |
| LT | another input line, same slot | +0.82 | +0.26 | +0.20 | +0.46 | +0.41 | +0.50 | +0.52 | +0.58 | +0.65 | +0.67 | +0.67 | +0.66 |
| LT | another input line, other slot | +0.82 | +0.26 | +0.20 | +0.46 | +0.41 | +0.50 | +0.38 | +0.46 | +0.49 | +0.47 | +0.43 | +0.34 |
| LT | first operand against the same line unused | +0.96 | +0.98 | +0.98 | +0.98 | +0.97 | +0.85 | +0.76 | +0.81 | +0.82 | +0.82 | +0.83 | +0.77 |
| LT | second operand against the same line unused | +0.95 | +0.98 | +0.97 | +0.98 | +0.96 | +0.83 | +0.57 | +0.63 | +0.61 | +0.56 | +0.54 | +0.48 |

The same terms compared between gate words (near 1: the term does not depend on the gate word). 'Same gate line': the two prompts name the same operands and differ in the gate word alone.

| gate words | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| GT and LT | one input's term, same gate line | +0.98 | +0.99 | +0.98 | +0.98 | +0.85 | +0.74 | +0.51 | +0.52 | +0.43 | +0.31 | +0.26 | +0.22 |
| GT and LT | one input's term, gate lines with other operands | +0.95 | +0.98 | +0.97 | +0.96 | +0.83 | +0.67 | +0.49 | +0.52 | +0.48 | +0.39 | +0.37 | +0.27 |
| GT and LT | one pair's term where it is not the operand pair, same gate line | +0.52 | +0.97 | +0.95 | +0.97 | +0.87 | +0.71 | +0.63 | +0.59 | +0.55 | +0.49 | +0.47 | +0.48 |
| GT and LT | operand-pair term, same gate line | +0.52 | +0.97 | +0.95 | +0.97 | +0.87 | +0.73 | +0.58 | +0.48 | +0.38 | +0.31 | +0.25 | +0.22 |
| GT and LT | operand-pair term, gate lines with different pairs | +0.41 | +0.14 | +0.19 | +0.38 | +0.42 | +0.38 | +0.36 | +0.30 | +0.23 | +0.17 | +0.10 | +0.03 |

Reading values off the last prompt token. 'Own direction': one input line's value read along the difference between the mean states with that line 1 and 0, with the midpoint as threshold, fitted on 11 gate lines and tested on the 16 prompts of the 12th. 'Probe': a minimum-norm least-squares probe, same split. The probe is also fitted to targets that are no variable of the circuit (the parity of two inputs, of all four). 'New assignment': the probe is fitted on 15 of the 16 input assignments and tested on the 12 prompts of the one left out, which a probe that only tells the assignments apart cannot get right.

| gate | readoff | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| GT | own direction, the line is an operand | 0.70 | 0.79 | 0.79 | 0.73 | 0.83 | 0.85 | 0.84 | 0.80 | 0.77 | 0.73 | 0.72 | 0.67 |
| GT | own direction, the line is unused | 0.70 | 0.85 | 0.82 | 0.75 | 0.83 | 0.80 | 0.77 | 0.74 | 0.70 | 0.67 | 0.66 | 0.66 |
| GT | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| GT | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| GT | probe for the parity of the two operands | 0.82 | 1.00 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 | 0.99 | 0.99 | 0.99 | 0.99 | 0.98 |
| GT | probe for the parity of another pair of inputs | 0.78 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.98 | 0.98 | 0.98 | 0.97 |
| GT | probe for the parity of all four inputs | 0.69 | 1.00 | 0.99 | 1.00 | 0.93 | 0.97 | 0.97 | 0.99 | 0.96 | 0.97 | 0.94 | 0.94 |
| GT | new assignment: probe for one input | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| GT | new assignment: probe for the parity of two inputs | 0.49 | 0.72 | 0.71 | 0.69 | 0.69 | 0.65 | 0.62 | 0.61 | 0.60 | 0.59 | 0.58 | 0.58 |
| GT | new assignment: probe for the parity of all four inputs | 0.28 | 0.24 | 0.26 | 0.32 | 0.23 | 0.18 | 0.16 | 0.21 | 0.24 | 0.27 | 0.28 | 0.26 |
| LT | own direction, the line is an operand | 0.70 | 0.81 | 0.81 | 0.75 | 0.83 | 0.87 | 0.87 | 0.85 | 0.83 | 0.80 | 0.78 | 0.77 |
| LT | own direction, the line is unused | 0.70 | 0.85 | 0.84 | 0.76 | 0.87 | 0.81 | 0.77 | 0.73 | 0.71 | 0.72 | 0.72 | 0.72 |
| LT | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| LT | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| LT | probe for the parity of the two operands | 0.78 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.97 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| LT | probe for the parity of another pair of inputs | 0.78 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.98 | 0.98 | 0.99 | 0.99 | 0.98 |
| LT | probe for the parity of all four inputs | 0.78 | 1.00 | 0.99 | 1.00 | 1.00 | 0.99 | 0.97 | 0.96 | 0.96 | 0.96 | 0.96 | 0.96 |
| LT | new assignment: probe for one input | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| LT | new assignment: probe for the parity of two inputs | 0.45 | 0.72 | 0.70 | 0.68 | 0.67 | 0.64 | 0.60 | 0.57 | 0.59 | 0.59 | 0.60 | 0.60 |
| LT | new assignment: probe for the parity of all four inputs | 0.39 | 0.22 | 0.26 | 0.29 | 0.27 | 0.16 | 0.15 | 0.23 | 0.30 | 0.34 | 0.35 | 0.32 |

The same decomposition of the model's logit difference: share of its variance over the 16 assignments, pooled over the gate lines. A model that computed the gate from its two operands would have nothing outside the first, second and fourth column.

| gate | a model that computed the gate | first operand alone | second operand alone | an unused input alone (two subsets) | the two operands together | an operand with an unused input (four subsets) | the two unused inputs together | three or four inputs (five subsets) |
|---|---|---|---|---|---|---|---|---|
| GT | one third each for x, y and xy | 0.32 | 0.36 | 0.14 | 0.07 | 0.09 | 0.01 | 0.02 |
| LT | one third each for x, y and xy | 0.18 | 0.16 | 0.29 | 0.14 | 0.13 | 0.01 | 0.08 |

Logit difference, by gate line: accuracy on the 16 prompts, the coefficient of the operand pair, and the three largest other coefficients (subsets written with the variables' names).

| gate | operands | accuracy | first operand alone | second operand alone | the two operands together | largest other terms |
|---|---|---|---|---|---|---|
| GT | var1, var2 | 0.66 | -0.62 | +0.46 | -0.30 | {var4} -0.60; {var2, var4} +0.24; {var1, var3} +0.20 |
| GT | var1, var3 | 0.72 | -0.38 | +0.66 | -0.16 | {var2} -0.31; {var3, var4} -0.31; {var2, var4} -0.28 |
| GT | var1, var4 | 0.94 | -0.30 | +1.09 | -0.46 | {var3, var4} -0.35; {var2} -0.26; {var3} -0.20 |
| GT | var2, var1 | 0.72 | -0.34 | +0.26 | -0.12 | {var4} -0.43; {var1, var4} +0.13; {var2, var3} +0.12 |
| GT | var2, var3 | 0.69 | -0.53 | +0.84 | +0.02 | {var3, var4} -0.38; {var2, var4} -0.31; {var4} +0.17 |
| GT | var2, var4 | 0.94 | -0.34 | +0.67 | -0.25 | {var3, var4} -0.25; {var1, var4} -0.20; {var3} -0.16 |
| GT | var3, var1 | 0.53 | -0.17 | -0.03 | -0.05 | {var4} -0.45; {var2} -0.08; {var1, var4} +0.08 |
| GT | var3, var2 | 0.56 | -0.35 | +0.18 | -0.04 | {var4} -0.41; {var1} -0.35; {var3, var4} -0.13 |
| GT | var3, var4 | 0.94 | -0.38 | +0.88 | -0.52 | {var1, var4} -0.26; {var2} -0.20; {var2, var3} -0.16 |
| GT | var4, var1 | 0.75 | -0.94 | +0.22 | +0.25 | {var1, var2, var3} +0.08; {var1, var2} -0.06; {var1, var3} -0.05 |
| GT | var4, var2 | 0.75 | -0.85 | +0.20 | +0.05 | {var1, var2} -0.18; {var3} -0.16; {var1} -0.15 |
| GT | var4, var3 | 0.78 | -0.75 | +0.31 | -0.03 | {var2} -0.19; {var1, var2, var3} +0.14; {var2, var4} -0.12 |
| LT | var1, var2 | 0.75 | +0.13 | -0.27 | +0.04 | {var4} +0.30; {var3} +0.21; {var2, var3} +0.09 |
| LT | var1, var3 | 0.69 | +0.02 | -0.09 | +0.16 | {var4} +0.18; {var2} +0.13; {var1, var4} +0.12 |
| LT | var1, var4 | 0.56 | +0.02 | -0.04 | +0.23 | {var2} +0.13; {var3} +0.10; {var3, var4} -0.07 |
| LT | var2, var1 | 0.75 | +0.02 | -0.12 | +0.05 | {var4} +0.20; {var3} +0.10; {var1, var2, var4} +0.05 |
| LT | var2, var3 | 0.59 | +0.07 | -0.24 | +0.21 | {var3, var4} +0.13; {var4} +0.09; {var1} +0.07 |
| LT | var2, var4 | 0.62 | +0.05 | -0.17 | +0.20 | {var3, var4} -0.09; {var1} +0.05; {var1, var2} -0.05 |
| LT | var3, var1 | 0.75 | +0.09 | -0.01 | -0.01 | {var4} +0.12; {var1, var4} +0.05; {var1, var2, var4} +0.05 |
| LT | var3, var2 | 0.75 | +0.26 | -0.09 | +0.04 | {var4} +0.16; {var1, var3} -0.15; {var1} +0.10 |
| LT | var3, var4 | 0.69 | +0.15 | -0.07 | +0.05 | {var2} +0.15; {var1} +0.13; {var1, var2, var4} +0.13 |
| LT | var4, var1 | 0.75 | +0.16 | -0.08 | +0.08 | {var2, var3} -0.08; {var2, var3, var4} +0.08; {var3, var4} -0.06 |
| LT | var4, var2 | 0.75 | +0.12 | -0.08 | +0.06 | {var1, var2} -0.08; {var3} +0.06; {var1, var3} -0.06 |
| LT | var4, var3 | 0.75 | +0.27 | -0.05 | -0.01 | {var1} +0.09; {var2, var3} -0.09; {var1, var3} -0.07 |

### Pretrained LM: the answer token's state as a function of the four inputs (lm_anova_coder3b_asym_shots11.json; 384 prompts, from coder3b_asym_gtlt_shots11.npz)

For each gate line all 16 input assignments are in the run, so the state at the last prompt token is an exact sum of one term per non-empty subset of the inputs (a vector times +1 or -1 according to how many inputs of the subset are 1). The table gives the share of the variance over the 16 assignments that each kind of subset carries, averaged over the gate lines; nothing is fitted.

| gate | term | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| GT | first operand alone | 0.23 | 0.17 | 0.17 | 0.17 | 0.16 | 0.18 | 0.22 | 0.26 | 0.31 | 0.31 | 0.30 | 0.26 |
| GT | second operand alone | 0.23 | 0.18 | 0.17 | 0.17 | 0.16 | 0.16 | 0.21 | 0.19 | 0.18 | 0.19 | 0.19 | 0.19 |
| GT | an unused input alone (two subsets) | 0.47 | 0.35 | 0.36 | 0.36 | 0.32 | 0.31 | 0.25 | 0.26 | 0.23 | 0.21 | 0.21 | 0.18 |
| GT | the two operands together | 0.01 | 0.04 | 0.04 | 0.04 | 0.05 | 0.05 | 0.06 | 0.05 | 0.05 | 0.05 | 0.05 | 0.05 |
| GT | an operand with an unused input (four subsets) | 0.04 | 0.16 | 0.17 | 0.18 | 0.21 | 0.20 | 0.17 | 0.16 | 0.15 | 0.15 | 0.15 | 0.20 |
| GT | the two unused inputs together | 0.01 | 0.04 | 0.04 | 0.04 | 0.05 | 0.05 | 0.04 | 0.03 | 0.03 | 0.03 | 0.03 | 0.05 |
| GT | three or four inputs (five subsets) | 0.03 | 0.07 | 0.05 | 0.03 | 0.04 | 0.05 | 0.05 | 0.05 | 0.05 | 0.06 | 0.06 | 0.07 |
| LT | first operand alone | 0.22 | 0.18 | 0.18 | 0.18 | 0.18 | 0.19 | 0.18 | 0.20 | 0.21 | 0.20 | 0.19 | 0.15 |
| LT | second operand alone | 0.23 | 0.18 | 0.17 | 0.17 | 0.17 | 0.18 | 0.23 | 0.24 | 0.25 | 0.24 | 0.23 | 0.22 |
| LT | an unused input alone (two subsets) | 0.46 | 0.36 | 0.36 | 0.35 | 0.33 | 0.31 | 0.26 | 0.27 | 0.24 | 0.24 | 0.25 | 0.19 |
| LT | the two operands together | 0.01 | 0.04 | 0.04 | 0.04 | 0.05 | 0.05 | 0.05 | 0.05 | 0.05 | 0.05 | 0.05 | 0.06 |
| LT | an operand with an unused input (four subsets) | 0.04 | 0.15 | 0.16 | 0.18 | 0.20 | 0.19 | 0.18 | 0.16 | 0.16 | 0.17 | 0.18 | 0.25 |
| LT | the two unused inputs together | 0.01 | 0.04 | 0.04 | 0.05 | 0.05 | 0.05 | 0.04 | 0.04 | 0.03 | 0.04 | 0.04 | 0.06 |
| LT | three or four inputs (five subsets) | 0.03 | 0.06 | 0.05 | 0.03 | 0.03 | 0.05 | 0.05 | 0.05 | 0.05 | 0.06 | 0.06 | 0.06 |

Cosines between such terms: the term of the two operands in gate lines that name different pairs of variables (near 1: the gate's result is written along one direction whatever it was computed from), and the term of one and the same subset in two gate lines with different operands (near 1: that term does not depend on the gate line; near 0: it is specific to the prompt, which rounding noise would also give).

| gate | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| GT | operand-pair term, two gate lines with different pairs | +0.36 | +0.23 | +0.21 | +0.44 | +0.46 | +0.47 | +0.47 | +0.45 | +0.42 | +0.42 | +0.40 | +0.30 |
| GT | operand-pair term, same pair with the slots swapped | +0.41 | +0.96 | +0.93 | +0.97 | +0.97 | +0.94 | +0.74 | +0.69 | +0.60 | +0.55 | +0.51 | +0.34 |
| GT | one input's term, two gate lines with other operands | +0.95 | +0.97 | +0.97 | +0.98 | +0.97 | +0.93 | +0.74 | +0.74 | +0.68 | +0.62 | +0.60 | +0.56 |
| GT | one pair's term where it is the operand pair of neither line | +0.45 | +0.96 | +0.94 | +0.97 | +0.95 | +0.91 | +0.77 | +0.74 | +0.67 | +0.62 | +0.60 | +0.55 |
| GT | one triple's term, two gate lines with other operands | +0.08 | +0.92 | +0.83 | +0.83 | +0.91 | +0.85 | +0.66 | +0.60 | +0.53 | +0.47 | +0.45 | +0.41 |
| LT | operand-pair term, two gate lines with different pairs | +0.32 | +0.24 | +0.21 | +0.47 | +0.50 | +0.48 | +0.43 | +0.48 | +0.43 | +0.40 | +0.37 | +0.33 |
| LT | operand-pair term, same pair with the slots swapped | +0.41 | +0.96 | +0.91 | +0.95 | +0.94 | +0.90 | +0.73 | +0.75 | +0.69 | +0.63 | +0.58 | +0.58 |
| LT | one input's term, two gate lines with other operands | +0.95 | +0.97 | +0.97 | +0.98 | +0.96 | +0.92 | +0.78 | +0.81 | +0.77 | +0.72 | +0.70 | +0.63 |
| LT | one pair's term where it is the operand pair of neither line | +0.45 | +0.95 | +0.93 | +0.97 | +0.95 | +0.88 | +0.77 | +0.77 | +0.71 | +0.67 | +0.65 | +0.64 |
| LT | one triple's term, two gate lines with other operands | +0.06 | +0.91 | +0.82 | +0.84 | +0.87 | +0.82 | +0.67 | +0.66 | +0.57 | +0.53 | +0.50 | +0.39 |

The term of an operand's own value, compared between two gate lines (cosine; the two share no prompt): the same input line or another one, named in the same operand slot or in the other. One direction per named variable gives high values in the first two rows only; one direction per operand role gives high values in the first and third; one shared direction gives four equal rows. Last rows: an operand's term against the term of the same input line in a gate line that does not use it.

| gate | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| GT | same input line, same slot | +0.96 | +0.97 | +0.97 | +0.99 | +0.98 | +0.95 | +0.92 | +0.92 | +0.90 | +0.89 | +0.89 | +0.89 |
| GT | same input line, other slot | +0.96 | +0.97 | +0.97 | +0.98 | +0.97 | +0.95 | +0.45 | +0.44 | +0.31 | +0.15 | +0.09 | +0.01 |
| GT | another input line, same slot | +0.80 | -0.00 | +0.02 | +0.23 | +0.25 | +0.29 | +0.47 | +0.48 | +0.52 | +0.54 | +0.56 | +0.57 |
| GT | another input line, other slot | +0.80 | -0.00 | +0.02 | +0.22 | +0.25 | +0.28 | +0.09 | +0.10 | +0.04 | -0.07 | -0.11 | -0.17 |
| GT | first operand against the same line unused | +0.95 | +0.97 | +0.97 | +0.98 | +0.96 | +0.91 | +0.79 | +0.81 | +0.77 | +0.73 | +0.72 | +0.64 |
| GT | second operand against the same line unused | +0.95 | +0.97 | +0.96 | +0.98 | +0.96 | +0.93 | +0.63 | +0.61 | +0.54 | +0.44 | +0.41 | +0.40 |
| LT | same input line, same slot | +0.95 | +0.98 | +0.97 | +0.99 | +0.97 | +0.94 | +0.88 | +0.89 | +0.88 | +0.85 | +0.84 | +0.80 |
| LT | same input line, other slot | +0.96 | +0.97 | +0.97 | +0.98 | +0.97 | +0.94 | +0.74 | +0.77 | +0.74 | +0.66 | +0.62 | +0.55 |
| LT | another input line, same slot | +0.80 | -0.01 | +0.01 | +0.26 | +0.23 | +0.26 | +0.34 | +0.42 | +0.45 | +0.45 | +0.44 | +0.45 |
| LT | another input line, other slot | +0.80 | -0.01 | +0.01 | +0.26 | +0.23 | +0.26 | +0.25 | +0.34 | +0.35 | +0.31 | +0.28 | +0.26 |
| LT | first operand against the same line unused | +0.95 | +0.98 | +0.97 | +0.98 | +0.96 | +0.91 | +0.82 | +0.85 | +0.83 | +0.81 | +0.80 | +0.72 |
| LT | second operand against the same line unused | +0.94 | +0.97 | +0.96 | +0.98 | +0.96 | +0.90 | +0.68 | +0.70 | +0.63 | +0.55 | +0.50 | +0.43 |

The same terms compared between gate words (near 1: the term does not depend on the gate word). 'Same gate line': the two prompts name the same operands and differ in the gate word alone.

| gate words | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| GT and LT | one input's term, same gate line | +0.97 | +0.99 | +0.97 | +0.98 | +0.85 | +0.78 | +0.60 | +0.62 | +0.54 | +0.41 | +0.36 | +0.39 |
| GT and LT | one input's term, gate lines with other operands | +0.95 | +0.97 | +0.96 | +0.96 | +0.83 | +0.74 | +0.60 | +0.63 | +0.58 | +0.48 | +0.46 | +0.40 |
| GT and LT | one pair's term where it is not the operand pair, same gate line | +0.46 | +0.96 | +0.94 | +0.97 | +0.83 | +0.73 | +0.67 | +0.66 | +0.59 | +0.52 | +0.51 | +0.58 |
| GT and LT | operand-pair term, same gate line | +0.47 | +0.96 | +0.93 | +0.96 | +0.82 | +0.74 | +0.64 | +0.59 | +0.51 | +0.43 | +0.38 | +0.36 |
| GT and LT | operand-pair term, gate lines with different pairs | +0.33 | +0.23 | +0.21 | +0.45 | +0.43 | +0.38 | +0.35 | +0.32 | +0.28 | +0.24 | +0.20 | +0.07 |

Reading values off the last prompt token. 'Own direction': one input line's value read along the difference between the mean states with that line 1 and 0, with the midpoint as threshold, fitted on 11 gate lines and tested on the 16 prompts of the 12th. 'Probe': a minimum-norm least-squares probe, same split. The probe is also fitted to targets that are no variable of the circuit (the parity of two inputs, of all four). 'New assignment': the probe is fitted on 15 of the 16 input assignments and tested on the 12 prompts of the one left out, which a probe that only tells the assignments apart cannot get right.

| gate | readoff | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| GT | own direction, the line is an operand | 0.70 | 0.87 | 0.80 | 0.80 | 0.85 | 0.89 | 0.89 | 0.88 | 0.84 | 0.82 | 0.79 | 0.75 |
| GT | own direction, the line is unused | 0.68 | 0.82 | 0.82 | 0.80 | 0.85 | 0.87 | 0.83 | 0.83 | 0.78 | 0.77 | 0.76 | 0.69 |
| GT | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| GT | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| GT | probe for the parity of the two operands | 0.79 | 0.99 | 1.00 | 0.98 | 1.00 | 0.99 | 0.98 | 0.99 | 0.99 | 0.99 | 0.99 | 0.99 |
| GT | probe for the parity of another pair of inputs | 0.79 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.99 |
| GT | probe for the parity of all four inputs | 0.60 | 0.98 | 0.99 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.96 | 0.94 | 0.94 | 0.96 |
| GT | new assignment: probe for one input | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 |
| GT | new assignment: probe for the parity of two inputs | 0.48 | 0.76 | 0.72 | 0.72 | 0.63 | 0.62 | 0.58 | 0.62 | 0.64 | 0.64 | 0.63 | 0.62 |
| GT | new assignment: probe for the parity of all four inputs | 0.24 | 0.27 | 0.14 | 0.48 | 0.30 | 0.16 | 0.20 | 0.14 | 0.16 | 0.12 | 0.10 | 0.15 |
| LT | own direction, the line is an operand | 0.70 | 0.88 | 0.81 | 0.79 | 0.86 | 0.85 | 0.92 | 0.91 | 0.91 | 0.89 | 0.86 | 0.79 |
| LT | own direction, the line is unused | 0.69 | 0.83 | 0.82 | 0.81 | 0.85 | 0.84 | 0.83 | 0.82 | 0.79 | 0.79 | 0.79 | 0.73 |
| LT | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| LT | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| LT | probe for the parity of the two operands | 0.82 | 1.00 | 1.00 | 0.98 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.99 | 0.98 |
| LT | probe for the parity of another pair of inputs | 0.83 | 1.00 | 0.99 | 1.00 | 1.00 | 1.00 | 0.99 | 0.98 | 0.99 | 0.99 | 0.99 | 0.99 |
| LT | probe for the parity of all four inputs | 0.71 | 0.97 | 1.00 | 1.00 | 1.00 | 1.00 | 0.98 | 0.95 | 0.95 | 0.94 | 0.94 | 0.95 |
| LT | new assignment: probe for one input | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| LT | new assignment: probe for the parity of two inputs | 0.51 | 0.75 | 0.71 | 0.73 | 0.67 | 0.61 | 0.60 | 0.62 | 0.63 | 0.64 | 0.63 | 0.63 |
| LT | new assignment: probe for the parity of all four inputs | 0.28 | 0.30 | 0.20 | 0.54 | 0.28 | 0.32 | 0.19 | 0.21 | 0.18 | 0.25 | 0.20 | 0.20 |

The same decomposition of the model's logit difference: share of its variance over the 16 assignments, pooled over the gate lines. A model that computed the gate from its two operands would have nothing outside the first, second and fourth column.

| gate | a model that computed the gate | first operand alone | second operand alone | an unused input alone (two subsets) | the two operands together | an operand with an unused input (four subsets) | the two unused inputs together | three or four inputs (five subsets) |
|---|---|---|---|---|---|---|---|---|
| GT | one third each for x, y and xy | 0.41 | 0.25 | 0.17 | 0.03 | 0.04 | 0.01 | 0.08 |
| LT | one third each for x, y and xy | 0.09 | 0.33 | 0.21 | 0.05 | 0.19 | 0.04 | 0.09 |

Logit difference, by gate line: accuracy on the 16 prompts, the coefficient of the operand pair, and the three largest other coefficients (subsets written with the variables' names).

| gate | operands | accuracy | first operand alone | second operand alone | the two operands together | largest other terms |
|---|---|---|---|---|---|---|
| GT | var1, var2 | 0.84 | -0.30 | +0.70 | -0.29 | {var4} -0.30; {var3} -0.27; {var1, var2, var3} -0.21 |
| GT | var1, var3 | 0.88 | -0.48 | +0.51 | -0.15 | {var3, var4} -0.15; {var2} -0.13; {var1, var4} -0.10 |
| GT | var1, var4 | 0.91 | -0.41 | +0.30 | -0.11 | {var3} -0.31; {var2} -0.25; {var2, var3} -0.12 |
| GT | var2, var1 | 0.56 | -0.27 | -0.21 | +0.05 | {var4} -0.23; {var3} -0.07; {var1, var2, var3} -0.07 |
| GT | var2, var3 | 0.78 | -0.19 | +0.56 | -0.05 | {var1} -0.23; {var1, var3} -0.19; {var1, var2, var3} +0.11 |
| GT | var2, var4 | 0.81 | -0.27 | +0.05 | -0.08 | {var1} -0.27; {var3} -0.14; {var1, var2, var3} -0.11 |
| GT | var3, var1 | 0.66 | -0.25 | -0.08 | -0.06 | {var4} -0.34; {var1, var2, var3} -0.14; {var1, var2, var4} -0.08 |
| GT | var3, var2 | 0.78 | -0.35 | +0.21 | +0.05 | {var4} -0.34; {var1, var2, var3} -0.23; {var1} -0.16 |
| GT | var3, var4 | 0.91 | -0.36 | +0.25 | -0.05 | {var1} -0.19; {var1, var2, var4} +0.16; {var1, var2, var3} -0.11 |
| GT | var4, var1 | 0.66 | -0.73 | -0.05 | +0.12 | {var1, var2, var4} -0.20; {var3, var4} -0.18; {var2, var3, var4} -0.12 |
| GT | var4, var2 | 0.94 | -0.66 | +0.21 | -0.09 | {var1, var2, var4} -0.20; {var1} -0.16; {var3} -0.12 |
| GT | var4, var3 | 0.69 | -0.55 | +0.13 | -0.05 | {var1} -0.23; {var2, var4} -0.15; {var1, var2} +0.12 |
| LT | var1, var2 | 0.66 | +0.00 | -0.41 | +0.09 | {var4} +0.34; {var3} +0.27; {var2, var4} +0.12 |
| LT | var1, var3 | 0.69 | +0.09 | -0.48 | +0.13 | {var2} +0.15; {var1, var2, var3} -0.13; {var3, var4} +0.07 |
| LT | var1, var4 | 0.69 | +0.09 | -0.33 | +0.11 | {var2} +0.27; {var1, var2, var4} -0.12; {var3, var4} -0.08 |
| LT | var2, var1 | 0.75 | +0.05 | -0.02 | -0.20 | {var4} +0.16; {var1, var3} -0.12; {var2, var3} -0.12 |
| LT | var2, var3 | 0.78 | +0.10 | -0.34 | +0.07 | {var3, var4} +0.21; {var1, var2, var3} -0.16; {var1, var3} +0.12 |
| LT | var2, var4 | 0.75 | +0.10 | -0.23 | +0.10 | {var1, var2, var4} -0.15; {var3, var4} -0.10; {var1} +0.09 |
| LT | var3, var1 | 0.75 | +0.03 | +0.08 | -0.12 | {var1, var2} -0.23; {var2, var3} -0.19; {var4} +0.17 |
| LT | var3, var2 | 0.75 | +0.22 | +0.03 | -0.08 | {var1, var2} -0.19; {var4} +0.16; {var1, var3} -0.12 |
| LT | var3, var4 | 0.78 | +0.14 | -0.30 | -0.02 | {var2} +0.27; {var1} +0.19; {var1, var2, var4} -0.19 |
| LT | var4, var1 | 0.75 | -0.05 | +0.02 | +0.02 | {var2, var3} -0.16; {var1, var2} -0.14; {var1, var3} -0.12 |
| LT | var4, var2 | 0.75 | +0.04 | -0.07 | +0.10 | {var2, var3} -0.15; {var1, var3} -0.13; {var1, var2} -0.12 |
| LT | var4, var3 | 0.75 | +0.32 | -0.21 | +0.07 | {var1, var2} -0.16; {var2, var3} -0.13; {var2, var4} +0.12 |

### Pretrained LM: the answer token's state as a function of the four inputs (lm_anova_coder3b_allcells_shots8.json; 576 prompts, from coder3b_allcells_shots8.npz)

For each gate line all 16 input assignments are in the run, so the state at the last prompt token is an exact sum of one term per non-empty subset of the inputs (a vector times +1 or -1 according to how many inputs of the subset are 1). The table gives the share of the variance over the 16 assignments that each kind of subset carries, averaged over the gate lines; nothing is fitted.

| gate | term | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | first operand alone | 0.23 | 0.15 | 0.15 | 0.15 | 0.14 | 0.16 | 0.18 | 0.22 | 0.26 | 0.27 | 0.29 | 0.26 |
| AND | second operand alone | 0.23 | 0.15 | 0.16 | 0.16 | 0.16 | 0.18 | 0.23 | 0.25 | 0.30 | 0.30 | 0.31 | 0.30 |
| AND | an unused input alone (two subsets) | 0.47 | 0.31 | 0.31 | 0.31 | 0.28 | 0.25 | 0.19 | 0.19 | 0.14 | 0.12 | 0.11 | 0.09 |
| AND | the two operands together | 0.01 | 0.05 | 0.05 | 0.05 | 0.06 | 0.06 | 0.07 | 0.07 | 0.09 | 0.11 | 0.11 | 0.10 |
| AND | an operand with an unused input (four subsets) | 0.03 | 0.20 | 0.21 | 0.23 | 0.24 | 0.23 | 0.21 | 0.17 | 0.13 | 0.12 | 0.10 | 0.14 |
| AND | the two unused inputs together | 0.01 | 0.05 | 0.05 | 0.06 | 0.06 | 0.06 | 0.05 | 0.04 | 0.03 | 0.02 | 0.02 | 0.03 |
| AND | three or four inputs (five subsets) | 0.02 | 0.08 | 0.06 | 0.04 | 0.06 | 0.06 | 0.06 | 0.06 | 0.06 | 0.06 | 0.05 | 0.07 |
| OR | first operand alone | 0.23 | 0.15 | 0.14 | 0.15 | 0.14 | 0.17 | 0.20 | 0.24 | 0.30 | 0.31 | 0.31 | 0.28 |
| OR | second operand alone | 0.23 | 0.15 | 0.15 | 0.15 | 0.15 | 0.18 | 0.20 | 0.21 | 0.20 | 0.21 | 0.20 | 0.18 |
| OR | an unused input alone (two subsets) | 0.47 | 0.30 | 0.29 | 0.29 | 0.27 | 0.24 | 0.19 | 0.20 | 0.17 | 0.15 | 0.14 | 0.12 |
| OR | the two operands together | 0.01 | 0.05 | 0.05 | 0.05 | 0.06 | 0.06 | 0.07 | 0.07 | 0.09 | 0.10 | 0.11 | 0.13 |
| OR | an operand with an unused input (four subsets) | 0.03 | 0.21 | 0.23 | 0.25 | 0.26 | 0.24 | 0.23 | 0.18 | 0.15 | 0.13 | 0.14 | 0.19 |
| OR | the two unused inputs together | 0.01 | 0.05 | 0.06 | 0.07 | 0.07 | 0.06 | 0.05 | 0.04 | 0.02 | 0.02 | 0.02 | 0.03 |
| OR | three or four inputs (five subsets) | 0.02 | 0.09 | 0.07 | 0.04 | 0.05 | 0.06 | 0.07 | 0.07 | 0.07 | 0.08 | 0.08 | 0.09 |
| XOR | first operand alone | 0.23 | 0.15 | 0.14 | 0.15 | 0.14 | 0.15 | 0.18 | 0.19 | 0.24 | 0.19 | 0.17 | 0.14 |
| XOR | second operand alone | 0.23 | 0.15 | 0.15 | 0.15 | 0.16 | 0.17 | 0.18 | 0.18 | 0.18 | 0.14 | 0.13 | 0.11 |
| XOR | an unused input alone (two subsets) | 0.47 | 0.30 | 0.29 | 0.29 | 0.28 | 0.24 | 0.21 | 0.23 | 0.18 | 0.15 | 0.14 | 0.13 |
| XOR | the two operands together | 0.01 | 0.05 | 0.06 | 0.06 | 0.06 | 0.06 | 0.07 | 0.07 | 0.09 | 0.14 | 0.16 | 0.16 |
| XOR | an operand with an unused input (four subsets) | 0.03 | 0.21 | 0.23 | 0.25 | 0.24 | 0.24 | 0.24 | 0.22 | 0.20 | 0.24 | 0.27 | 0.31 |
| XOR | the two unused inputs together | 0.01 | 0.05 | 0.06 | 0.07 | 0.06 | 0.06 | 0.05 | 0.04 | 0.03 | 0.03 | 0.03 | 0.05 |
| XOR | three or four inputs (five subsets) | 0.02 | 0.09 | 0.07 | 0.04 | 0.05 | 0.06 | 0.07 | 0.08 | 0.08 | 0.10 | 0.11 | 0.10 |

Cosines between such terms: the term of the two operands in gate lines that name different pairs of variables (near 1: the gate's result is written along one direction whatever it was computed from), and the term of one and the same subset in two gate lines with different operands (near 1: that term does not depend on the gate line; near 0: it is specific to the prompt, which rounding noise would also give).

| gate | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | operand-pair term, two gate lines with different pairs | +0.46 | +0.20 | +0.20 | +0.34 | +0.32 | +0.40 | +0.61 | +0.64 | +0.75 | +0.82 | +0.84 | +0.83 |
| AND | operand-pair term, same pair with the slots swapped | +0.54 | +0.95 | +0.90 | +0.95 | +0.94 | +0.90 | +0.88 | +0.88 | +0.90 | +0.92 | +0.92 | +0.90 |
| AND | one input's term, two gate lines with other operands | +0.97 | +0.97 | +0.96 | +0.97 | +0.93 | +0.85 | +0.75 | +0.80 | +0.79 | +0.77 | +0.80 | +0.76 |
| AND | one pair's term where it is the operand pair of neither line | +0.54 | +0.95 | +0.91 | +0.96 | +0.91 | +0.84 | +0.76 | +0.74 | +0.67 | +0.63 | +0.61 | +0.63 |
| AND | one triple's term, two gate lines with other operands | +0.10 | +0.88 | +0.75 | +0.82 | +0.82 | +0.76 | +0.63 | +0.63 | +0.57 | +0.53 | +0.52 | +0.56 |
| OR | operand-pair term, two gate lines with different pairs | +0.45 | +0.17 | +0.15 | +0.35 | +0.38 | +0.41 | +0.45 | +0.57 | +0.70 | +0.77 | +0.81 | +0.82 |
| OR | operand-pair term, same pair with the slots swapped | +0.52 | +0.97 | +0.93 | +0.95 | +0.93 | +0.89 | +0.83 | +0.86 | +0.88 | +0.90 | +0.92 | +0.92 |
| OR | one input's term, two gate lines with other operands | +0.96 | +0.97 | +0.95 | +0.97 | +0.94 | +0.86 | +0.78 | +0.82 | +0.79 | +0.80 | +0.82 | +0.77 |
| OR | one pair's term where it is the operand pair of neither line | +0.52 | +0.96 | +0.92 | +0.96 | +0.92 | +0.85 | +0.77 | +0.76 | +0.65 | +0.58 | +0.56 | +0.60 |
| OR | one triple's term, two gate lines with other operands | +0.11 | +0.91 | +0.79 | +0.85 | +0.85 | +0.73 | +0.62 | +0.61 | +0.55 | +0.50 | +0.48 | +0.46 |
| XOR | operand-pair term, two gate lines with different pairs | +0.45 | +0.18 | +0.15 | +0.35 | +0.35 | +0.31 | +0.39 | +0.48 | +0.64 | +0.77 | +0.78 | +0.78 |
| XOR | operand-pair term, same pair with the slots swapped | +0.56 | +0.96 | +0.90 | +0.96 | +0.94 | +0.92 | +0.88 | +0.88 | +0.88 | +0.92 | +0.92 | +0.93 |
| XOR | one input's term, two gate lines with other operands | +0.96 | +0.97 | +0.96 | +0.97 | +0.95 | +0.90 | +0.84 | +0.85 | +0.81 | +0.75 | +0.73 | +0.73 |
| XOR | one pair's term where it is the operand pair of neither line | +0.54 | +0.96 | +0.92 | +0.96 | +0.93 | +0.88 | +0.80 | +0.81 | +0.71 | +0.62 | +0.61 | +0.66 |
| XOR | one triple's term, two gate lines with other operands | +0.09 | +0.91 | +0.78 | +0.84 | +0.87 | +0.83 | +0.71 | +0.70 | +0.63 | +0.54 | +0.52 | +0.49 |

The term of an operand's own value, compared between two gate lines (cosine; the two share no prompt): the same input line or another one, named in the same operand slot or in the other. One direction per named variable gives high values in the first two rows only; one direction per operand role gives high values in the first and third; one shared direction gives four equal rows. Last rows: an operand's term against the term of the same input line in a gate line that does not use it.

| gate | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | same input line, same slot | +0.97 | +0.98 | +0.97 | +0.98 | +0.95 | +0.91 | +0.90 | +0.93 | +0.92 | +0.92 | +0.94 | +0.92 |
| AND | same input line, other slot | +0.97 | +0.98 | +0.97 | +0.97 | +0.94 | +0.90 | +0.85 | +0.90 | +0.92 | +0.92 | +0.93 | +0.91 |
| AND | another input line, same slot | +0.82 | +0.29 | +0.39 | +0.62 | +0.57 | +0.58 | +0.65 | +0.71 | +0.78 | +0.83 | +0.87 | +0.86 |
| AND | another input line, other slot | +0.82 | +0.29 | +0.39 | +0.62 | +0.57 | +0.58 | +0.63 | +0.70 | +0.78 | +0.83 | +0.87 | +0.84 |
| AND | first operand against the same line unused | +0.97 | +0.97 | +0.96 | +0.97 | +0.93 | +0.83 | +0.71 | +0.75 | +0.74 | +0.72 | +0.75 | +0.72 |
| AND | second operand against the same line unused | +0.97 | +0.97 | +0.96 | +0.97 | +0.92 | +0.83 | +0.67 | +0.74 | +0.72 | +0.71 | +0.74 | +0.71 |
| OR | same input line, same slot | +0.97 | +0.98 | +0.96 | +0.98 | +0.95 | +0.92 | +0.91 | +0.92 | +0.87 | +0.88 | +0.89 | +0.88 |
| OR | same input line, other slot | +0.97 | +0.97 | +0.96 | +0.97 | +0.95 | +0.91 | +0.86 | +0.88 | +0.85 | +0.87 | +0.88 | +0.85 |
| OR | another input line, same slot | +0.82 | +0.20 | +0.32 | +0.61 | +0.56 | +0.60 | +0.62 | +0.68 | +0.70 | +0.77 | +0.81 | +0.79 |
| OR | another input line, other slot | +0.82 | +0.20 | +0.32 | +0.61 | +0.56 | +0.59 | +0.60 | +0.67 | +0.69 | +0.76 | +0.80 | +0.78 |
| OR | first operand against the same line unused | +0.96 | +0.97 | +0.96 | +0.97 | +0.94 | +0.83 | +0.73 | +0.79 | +0.71 | +0.74 | +0.77 | +0.69 |
| OR | second operand against the same line unused | +0.96 | +0.96 | +0.95 | +0.96 | +0.93 | +0.84 | +0.74 | +0.80 | +0.78 | +0.80 | +0.82 | +0.77 |
| XOR | same input line, same slot | +0.97 | +0.98 | +0.97 | +0.98 | +0.96 | +0.94 | +0.91 | +0.91 | +0.88 | +0.81 | +0.78 | +0.76 |
| XOR | same input line, other slot | +0.97 | +0.98 | +0.97 | +0.98 | +0.96 | +0.93 | +0.87 | +0.88 | +0.87 | +0.82 | +0.79 | +0.78 |
| XOR | another input line, same slot | +0.82 | +0.21 | +0.33 | +0.60 | +0.55 | +0.56 | +0.55 | +0.54 | +0.59 | +0.56 | +0.54 | +0.56 |
| XOR | another input line, other slot | +0.82 | +0.21 | +0.33 | +0.60 | +0.55 | +0.55 | +0.54 | +0.53 | +0.58 | +0.55 | +0.53 | +0.55 |
| XOR | first operand against the same line unused | +0.97 | +0.97 | +0.96 | +0.97 | +0.95 | +0.89 | +0.81 | +0.82 | +0.76 | +0.70 | +0.69 | +0.68 |
| XOR | second operand against the same line unused | +0.96 | +0.97 | +0.95 | +0.97 | +0.94 | +0.89 | +0.81 | +0.82 | +0.81 | +0.74 | +0.72 | +0.71 |

The same terms compared between gate words (near 1: the term does not depend on the gate word). 'Same gate line': the two prompts name the same operands and differ in the gate word alone.

| gate words | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND and OR | one input's term, same gate line | +0.98 | +0.97 | +0.96 | +0.96 | +0.93 | +0.84 | +0.74 | +0.76 | +0.63 | +0.54 | +0.56 | +0.47 |
| AND and OR | one input's term, gate lines with other operands | +0.96 | +0.95 | +0.94 | +0.94 | +0.88 | +0.74 | +0.59 | +0.66 | +0.55 | +0.48 | +0.50 | +0.42 |
| AND and OR | one pair's term where it is not the operand pair, same gate line | +0.55 | +0.95 | +0.91 | +0.94 | +0.90 | +0.76 | +0.68 | +0.62 | +0.46 | +0.34 | +0.24 | +0.32 |
| AND and OR | operand-pair term, same gate line | +0.58 | +0.95 | +0.90 | +0.93 | +0.89 | +0.78 | +0.63 | +0.44 | +0.07 | -0.18 | -0.37 | -0.21 |
| AND and OR | operand-pair term, gate lines with different pairs | +0.46 | +0.17 | +0.17 | +0.34 | +0.32 | +0.34 | +0.35 | +0.21 | -0.03 | -0.23 | -0.41 | -0.24 |
| AND and XOR | one input's term, same gate line | +0.98 | +0.97 | +0.96 | +0.96 | +0.88 | +0.75 | +0.67 | +0.67 | +0.52 | +0.37 | +0.33 | +0.37 |
| AND and XOR | one input's term, gate lines with other operands | +0.96 | +0.95 | +0.94 | +0.93 | +0.84 | +0.67 | +0.57 | +0.61 | +0.47 | +0.32 | +0.29 | +0.35 |
| AND and XOR | one pair's term where it is not the operand pair, same gate line | +0.55 | +0.95 | +0.91 | +0.93 | +0.85 | +0.67 | +0.50 | +0.48 | +0.32 | +0.18 | +0.11 | +0.23 |
| AND and XOR | operand-pair term, same gate line | +0.53 | +0.95 | +0.91 | +0.93 | +0.86 | +0.69 | +0.45 | +0.37 | +0.10 | -0.20 | -0.34 | -0.23 |
| AND and XOR | operand-pair term, gate lines with different pairs | +0.45 | +0.18 | +0.17 | +0.34 | +0.31 | +0.30 | +0.22 | +0.17 | +0.00 | -0.25 | -0.38 | -0.27 |
| OR and XOR | one input's term, same gate line | +0.98 | +0.99 | +0.98 | +0.98 | +0.92 | +0.83 | +0.76 | +0.77 | +0.73 | +0.62 | +0.55 | +0.50 |
| OR and XOR | one input's term, gate lines with other operands | +0.96 | +0.97 | +0.95 | +0.96 | +0.88 | +0.74 | +0.64 | +0.67 | +0.61 | +0.49 | +0.43 | +0.37 |
| OR and XOR | one pair's term where it is not the operand pair, same gate line | +0.52 | +0.97 | +0.94 | +0.97 | +0.89 | +0.75 | +0.64 | +0.67 | +0.63 | +0.60 | +0.60 | +0.64 |
| OR and XOR | operand-pair term, same gate line | +0.54 | +0.97 | +0.94 | +0.97 | +0.90 | +0.76 | +0.68 | +0.71 | +0.73 | +0.78 | +0.80 | +0.80 |
| OR and XOR | operand-pair term, gate lines with different pairs | +0.44 | +0.17 | +0.15 | +0.35 | +0.33 | +0.32 | +0.33 | +0.43 | +0.55 | +0.67 | +0.70 | +0.70 |

Reading values off the last prompt token. 'Own direction': one input line's value read along the difference between the mean states with that line 1 and 0, with the midpoint as threshold, fitted on 11 gate lines and tested on the 16 prompts of the 12th. 'Probe': a minimum-norm least-squares probe, same split. The probe is also fitted to targets that are no variable of the circuit (the parity of two inputs, of all four). 'New assignment': the probe is fitted on 15 of the 16 input assignments and tested on the 12 prompts of the one left out, which a probe that only tells the assignments apart cannot get right.

| gate | readoff | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | own direction, the line is an operand | 0.71 | 0.90 | 0.79 | 0.73 | 0.76 | 0.79 | 0.81 | 0.81 | 0.79 | 0.78 | 0.77 | 0.75 |
| AND | own direction, the line is unused | 0.71 | 0.90 | 0.81 | 0.71 | 0.75 | 0.72 | 0.70 | 0.70 | 0.61 | 0.58 | 0.58 | 0.59 |
| AND | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| AND | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| AND | probe for the parity of the two operands | 0.84 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.98 | 0.98 |
| AND | probe for the parity of another pair of inputs | 0.84 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 | 0.99 | 0.99 | 0.99 | 0.99 | 0.99 | 0.99 |
| AND | probe for the parity of all four inputs | 0.64 | 0.98 | 0.98 | 0.99 | 1.00 | 0.94 | 0.95 | 0.96 | 0.98 | 0.99 | 1.00 | 1.00 |
| AND | new assignment: probe for one input | 1.00 | 0.98 | 0.98 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.98 | 0.99 |
| AND | new assignment: probe for the parity of two inputs | 0.50 | 0.83 | 0.80 | 0.80 | 0.73 | 0.71 | 0.68 | 0.67 | 0.69 | 0.66 | 0.66 | 0.65 |
| AND | new assignment: probe for the parity of all four inputs | 0.16 | 0.33 | 0.36 | 0.68 | 0.30 | 0.37 | 0.35 | 0.34 | 0.36 | 0.35 | 0.39 | 0.36 |
| OR | own direction, the line is an operand | 0.73 | 0.89 | 0.82 | 0.71 | 0.73 | 0.77 | 0.81 | 0.80 | 0.79 | 0.77 | 0.77 | 0.77 |
| OR | own direction, the line is unused | 0.72 | 0.90 | 0.83 | 0.71 | 0.75 | 0.74 | 0.72 | 0.72 | 0.67 | 0.65 | 0.63 | 0.63 |
| OR | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| OR | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| OR | probe for the parity of the two operands | 0.82 | 1.00 | 1.00 | 0.98 | 0.99 | 1.00 | 1.00 | 1.00 | 0.99 | 1.00 | 0.99 | 1.00 |
| OR | probe for the parity of another pair of inputs | 0.82 | 1.00 | 0.99 | 0.99 | 0.99 | 0.99 | 0.99 | 0.98 | 0.99 | 1.00 | 0.99 | 0.99 |
| OR | probe for the parity of all four inputs | 0.55 | 1.00 | 0.96 | 0.99 | 0.99 | 0.98 | 0.97 | 0.98 | 0.99 | 0.99 | 0.98 | 0.99 |
| OR | new assignment: probe for one input | 1.00 | 0.99 | 0.98 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.99 | 1.00 |
| OR | new assignment: probe for the parity of two inputs | 0.54 | 0.82 | 0.78 | 0.78 | 0.70 | 0.65 | 0.65 | 0.66 | 0.62 | 0.64 | 0.60 | 0.59 |
| OR | new assignment: probe for the parity of all four inputs | 0.10 | 0.36 | 0.31 | 0.69 | 0.40 | 0.39 | 0.43 | 0.47 | 0.42 | 0.43 | 0.39 | 0.43 |
| XOR | own direction, the line is an operand | 0.72 | 0.89 | 0.82 | 0.72 | 0.77 | 0.78 | 0.80 | 0.83 | 0.82 | 0.82 | 0.82 | 0.77 |
| XOR | own direction, the line is unused | 0.71 | 0.89 | 0.83 | 0.72 | 0.78 | 0.75 | 0.74 | 0.77 | 0.72 | 0.70 | 0.67 | 0.70 |
| XOR | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| XOR | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| XOR | probe for the parity of the two operands | 0.83 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| XOR | probe for the parity of another pair of inputs | 0.85 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| XOR | probe for the parity of all four inputs | 0.65 | 0.99 | 0.95 | 1.00 | 0.99 | 1.00 | 0.99 | 1.00 | 0.98 | 0.98 | 0.97 | 0.97 |
| XOR | new assignment: probe for one input | 1.00 | 1.00 | 0.98 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 |
| XOR | new assignment: probe for the parity of two inputs | 0.53 | 0.84 | 0.79 | 0.81 | 0.68 | 0.63 | 0.66 | 0.63 | 0.61 | 0.59 | 0.59 | 0.58 |
| XOR | new assignment: probe for the parity of all four inputs | 0.16 | 0.40 | 0.31 | 0.68 | 0.35 | 0.35 | 0.36 | 0.39 | 0.40 | 0.36 | 0.42 | 0.44 |

The same decomposition of the model's logit difference: share of its variance over the 16 assignments, pooled over the gate lines. A model that computed the gate from its two operands would have nothing outside the first, second and fourth column.

| gate | a model that computed the gate | first operand alone | second operand alone | an unused input alone (two subsets) | the two operands together | an operand with an unused input (four subsets) | the two unused inputs together | three or four inputs (five subsets) |
|---|---|---|---|---|---|---|---|---|
| AND | one third each for x, y and xy | 0.33 | 0.41 | 0.11 | 0.09 | 0.04 | 0.01 | 0.01 |
| OR | one third each for x, y and xy | 0.39 | 0.31 | 0.15 | 0.07 | 0.05 | 0.00 | 0.03 |
| XOR | all of it in xy | 0.05 | 0.03 | 0.03 | 0.31 | 0.47 | 0.01 | 0.10 |

Logit difference, by gate line: accuracy on the 16 prompts, the coefficient of the operand pair, and the three largest other coefficients (subsets written with the variables' names).

| gate | operands | accuracy | first operand alone | second operand alone | the two operands together | largest other terms |
|---|---|---|---|---|---|---|
| AND | var1, var2 | 0.94 | -1.11 | -1.56 | +0.70 | {var3} -1.06; {var2, var3} +0.59; {var1, var4} +0.23 |
| AND | var1, var3 | 0.97 | -1.02 | -1.43 | +0.73 | {var4} -0.45; {var2} -0.24; {var2, var3} +0.23 |
| AND | var1, var4 | 0.94 | -0.76 | -1.04 | +0.54 | {var3} -0.34; {var2, var4} +0.27; {var2} -0.21 |
| AND | var2, var1 | 0.84 | -1.28 | -1.05 | +0.33 | {var3} -1.09; {var2, var3} +0.31; {var1, var2, var3} +0.27 |
| AND | var2, var3 | 1.00 | -0.96 | -1.76 | +0.77 | {var1} -0.41; {var4} -0.41; {var1, var3} +0.29 |
| AND | var2, var4 | 0.88 | -0.60 | -1.20 | +0.60 | {var3} -0.48; {var1, var2} -0.29; {var1, var4} +0.27 |
| AND | var3, var1 | 0.91 | -1.62 | -0.70 | +0.38 | {var2} -0.45; {var4} -0.37; {var2, var3} +0.26 |
| AND | var3, var2 | 0.94 | -1.50 | -1.02 | +0.67 | {var1} -0.52; {var4} -0.41; {var1, var3} +0.36 |
| AND | var3, var4 | 1.00 | -1.12 | -1.84 | +0.86 | {var1, var2} -0.31; {var1, var4} +0.28; {var2} -0.19 |
| AND | var4, var1 | 0.94 | -0.87 | -0.62 | +0.34 | {var2} -0.37; {var3} -0.37; {var1, var2} -0.13 |
| AND | var4, var2 | 0.94 | -0.89 | -0.83 | +0.36 | {var3} -0.45; {var1, var4} +0.28; {var1} -0.25 |
| AND | var4, var3 | 1.00 | -1.03 | -1.05 | +0.50 | {var1, var2} -0.39; {var1, var2, var3, var4} +0.25; {var2} -0.23 |
| OR | var1, var2 | 0.94 | -1.23 | -1.06 | -0.53 | {var3} -0.94; {var1, var3} -0.56; {var2, var3} -0.39 |
| OR | var1, var3 | 1.00 | -1.01 | -1.15 | -0.57 | {var2} -0.48; {var4} -0.38; {var2, var3} -0.20 |
| OR | var1, var4 | 0.94 | -0.95 | -0.97 | -0.58 | {var3} -0.45; {var2} -0.38; {var2, var4} -0.31 |
| OR | var2, var1 | 0.88 | -1.29 | -0.73 | -0.37 | {var3} -0.80; {var2, var3} -0.51; {var4} -0.38 |
| OR | var2, var3 | 0.94 | -0.86 | -1.41 | -0.41 | {var4} -0.52; {var1} -0.48; {var1, var3} -0.28 |
| OR | var2, var4 | 0.88 | -0.86 | -1.17 | -0.36 | {var3} -0.64; {var1} -0.38; {var1, var2, var4} -0.28 |
| OR | var3, var1 | 0.88 | -1.07 | -0.62 | -0.35 | {var2} -0.45; {var4} -0.35; {var2, var3} -0.21 |
| OR | var3, var2 | 0.88 | -1.48 | -0.53 | -0.31 | {var1} -0.55; {var4} -0.48; {var1, var3} -0.27 |
| OR | var3, var4 | 1.00 | -1.26 | -1.29 | -0.71 | {var1} -0.27; {var2} -0.24; {var2, var3, var4} -0.24 |
| OR | var4, var1 | 0.94 | -0.80 | -0.52 | -0.32 | {var2} -0.34; {var3} -0.32; {var2, var4} -0.23 |
| OR | var4, var2 | 0.94 | -0.95 | -0.67 | -0.44 | {var3} -0.48; {var1} -0.41; {var1, var2, var4} -0.25 |
| OR | var4, var3 | 1.00 | -1.09 | -0.88 | -0.38 | {var2} -0.27; {var1, var2, var4} -0.25; {var1} -0.23 |
| XOR | var1, var2 | 0.75 | -0.08 | +0.02 | -0.61 | {var2, var3} -0.73; {var1, var3} -0.52; {var1, var4} -0.42 |
| XOR | var1, var3 | 0.69 | +0.02 | -0.25 | -0.42 | {var3, var4} -0.48; {var2, var3} -0.34; {var1, var3, var4} -0.25 |
| XOR | var1, var4 | 0.62 | -0.05 | -0.23 | -0.51 | {var2, var4} -0.54; {var3, var4} -0.37; {var1, var3} -0.20 |
| XOR | var2, var1 | 0.72 | -0.05 | -0.02 | -0.33 | {var2, var3} -0.52; {var2, var4} -0.44; {var1, var4} -0.22 |
| XOR | var2, var3 | 0.78 | +0.12 | -0.33 | -0.50 | {var2, var4} -0.39; {var1, var3} -0.38; {var3, var4} -0.38 |
| XOR | var2, var4 | 0.75 | +0.04 | -0.24 | -0.49 | {var1, var4} -0.34; {var3, var4} -0.29; {var3} -0.20 |
| XOR | var3, var1 | 0.69 | -0.16 | -0.12 | -0.26 | {var3, var4} -0.40; {var2, var3, var4} -0.24; {var1, var3, var4} -0.21 |
| XOR | var3, var2 | 0.66 | -0.35 | +0.12 | -0.37 | {var3, var4} -0.40; {var1, var3} -0.32; {var2, var4} -0.15 |
| XOR | var3, var4 | 0.94 | -0.27 | -0.07 | -0.90 | {var1, var2, var3, var4} -0.40; {var2, var4} -0.38; {var1, var4} -0.20 |
| XOR | var4, var1 | 0.72 | -0.18 | -0.02 | -0.34 | {var2, var4} -0.38; {var3, var4} -0.29; {var1, var2, var3, var4} -0.12 |
| XOR | var4, var2 | 0.75 | -0.31 | +0.05 | -0.42 | {var1, var4} -0.27; {var3, var4} -0.20; {var1, var2, var4} -0.16 |
| XOR | var4, var3 | 0.78 | -0.29 | -0.10 | -0.49 | {var2, var4} -0.37; {var1, var4} -0.21; {var1, var2, var3, var4} -0.21 |

### Pretrained LM: the answer token's state as a function of the four inputs (lm_anova_phi4mini_allcells.json; 576 prompts, from phi4_allcells.npz)

For each gate line all 16 input assignments are in the run, so the state at the last prompt token is an exact sum of one term per non-empty subset of the inputs (a vector times +1 or -1 according to how many inputs of the subset are 1). The table gives the share of the variance over the 16 assignments that each kind of subset carries, averaged over the gate lines; nothing is fitted.

| gate | term | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L31 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | first operand alone | 0.15 | 0.17 | 0.21 | 0.26 | 0.29 | 0.30 | 0.29 | 0.27 | 0.26 | 0.27 | 0.26 |
| AND | second operand alone | 0.15 | 0.17 | 0.22 | 0.28 | 0.31 | 0.30 | 0.30 | 0.27 | 0.27 | 0.28 | 0.27 |
| AND | an unused input alone (two subsets) | 0.31 | 0.33 | 0.27 | 0.13 | 0.10 | 0.10 | 0.09 | 0.08 | 0.08 | 0.08 | 0.08 |
| AND | the two operands together | 0.04 | 0.05 | 0.05 | 0.12 | 0.13 | 0.15 | 0.16 | 0.21 | 0.21 | 0.20 | 0.20 |
| AND | an operand with an unused input (four subsets) | 0.15 | 0.20 | 0.17 | 0.14 | 0.12 | 0.11 | 0.11 | 0.12 | 0.12 | 0.12 | 0.14 |
| AND | the two unused inputs together | 0.04 | 0.05 | 0.04 | 0.02 | 0.01 | 0.01 | 0.01 | 0.01 | 0.01 | 0.01 | 0.01 |
| AND | three or four inputs (five subsets) | 0.15 | 0.03 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.05 |
| OR | first operand alone | 0.17 | 0.18 | 0.21 | 0.29 | 0.25 | 0.24 | 0.23 | 0.24 | 0.22 | 0.21 | 0.22 |
| OR | second operand alone | 0.16 | 0.17 | 0.22 | 0.26 | 0.25 | 0.24 | 0.23 | 0.23 | 0.22 | 0.21 | 0.22 |
| OR | an unused input alone (two subsets) | 0.32 | 0.34 | 0.30 | 0.16 | 0.12 | 0.12 | 0.11 | 0.11 | 0.11 | 0.11 | 0.11 |
| OR | the two operands together | 0.03 | 0.05 | 0.05 | 0.09 | 0.14 | 0.15 | 0.15 | 0.15 | 0.16 | 0.16 | 0.15 |
| OR | an operand with an unused input (four subsets) | 0.15 | 0.19 | 0.16 | 0.13 | 0.12 | 0.11 | 0.12 | 0.12 | 0.12 | 0.14 | 0.14 |
| OR | the two unused inputs together | 0.04 | 0.05 | 0.04 | 0.02 | 0.01 | 0.01 | 0.01 | 0.01 | 0.01 | 0.02 | 0.02 |
| OR | three or four inputs (five subsets) | 0.13 | 0.03 | 0.04 | 0.04 | 0.11 | 0.12 | 0.13 | 0.14 | 0.15 | 0.15 | 0.14 |
| XOR | first operand alone | 0.15 | 0.17 | 0.19 | 0.25 | 0.23 | 0.21 | 0.17 | 0.16 | 0.16 | 0.15 | 0.16 |
| XOR | second operand alone | 0.15 | 0.18 | 0.21 | 0.27 | 0.25 | 0.23 | 0.19 | 0.19 | 0.18 | 0.17 | 0.18 |
| XOR | an unused input alone (two subsets) | 0.31 | 0.34 | 0.30 | 0.19 | 0.15 | 0.13 | 0.11 | 0.11 | 0.10 | 0.11 | 0.15 |
| XOR | the two operands together | 0.03 | 0.05 | 0.05 | 0.08 | 0.12 | 0.13 | 0.14 | 0.14 | 0.14 | 0.14 | 0.11 |
| XOR | an operand with an unused input (four subsets) | 0.16 | 0.19 | 0.17 | 0.15 | 0.11 | 0.10 | 0.10 | 0.11 | 0.11 | 0.12 | 0.11 |
| XOR | the two unused inputs together | 0.04 | 0.04 | 0.04 | 0.02 | 0.01 | 0.01 | 0.01 | 0.02 | 0.02 | 0.02 | 0.02 |
| XOR | three or four inputs (five subsets) | 0.15 | 0.03 | 0.03 | 0.04 | 0.12 | 0.19 | 0.27 | 0.29 | 0.30 | 0.29 | 0.27 |

Cosines between such terms: the term of the two operands in gate lines that name different pairs of variables (near 1: the gate's result is written along one direction whatever it was computed from), and the term of one and the same subset in two gate lines with different operands (near 1: that term does not depend on the gate line; near 0: it is specific to the prompt, which rounding noise would also give).

| gate | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L31 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | operand-pair term, two gate lines with different pairs | +0.15 | +0.39 | +0.50 | +0.71 | +0.75 | +0.79 | +0.81 | +0.86 | +0.85 | +0.83 | +0.81 |
| AND | operand-pair term, same pair with the slots swapped | +0.28 | +0.93 | +0.92 | +0.88 | +0.90 | +0.91 | +0.92 | +0.94 | +0.93 | +0.93 | +0.93 |
| AND | one input's term, two gate lines with other operands | +0.74 | +0.98 | +0.87 | +0.61 | +0.61 | +0.63 | +0.62 | +0.60 | +0.58 | +0.57 | +0.56 |
| AND | one pair's term where it is the operand pair of neither line | +0.25 | +0.93 | +0.88 | +0.63 | +0.54 | +0.51 | +0.49 | +0.45 | +0.43 | +0.42 | +0.43 |
| AND | one triple's term, two gate lines with other operands | +0.01 | +0.60 | +0.81 | +0.56 | +0.48 | +0.47 | +0.46 | +0.45 | +0.42 | +0.43 | +0.44 |
| OR | operand-pair term, two gate lines with different pairs | +0.18 | +0.40 | +0.45 | +0.62 | +0.77 | +0.81 | +0.81 | +0.81 | +0.81 | +0.79 | +0.76 |
| OR | operand-pair term, same pair with the slots swapped | +0.33 | +0.93 | +0.92 | +0.84 | +0.93 | +0.95 | +0.95 | +0.95 | +0.95 | +0.94 | +0.94 |
| OR | one input's term, two gate lines with other operands | +0.78 | +0.98 | +0.90 | +0.75 | +0.79 | +0.81 | +0.81 | +0.81 | +0.80 | +0.79 | +0.78 |
| OR | one pair's term where it is the operand pair of neither line | +0.30 | +0.94 | +0.89 | +0.66 | +0.66 | +0.67 | +0.66 | +0.64 | +0.62 | +0.63 | +0.63 |
| OR | one triple's term, two gate lines with other operands | +0.02 | +0.56 | +0.81 | +0.62 | +0.62 | +0.63 | +0.59 | +0.58 | +0.55 | +0.54 | +0.55 |
| XOR | operand-pair term, two gate lines with different pairs | +0.17 | +0.40 | +0.47 | +0.64 | +0.78 | +0.79 | +0.79 | +0.77 | +0.76 | +0.76 | +0.70 |
| XOR | operand-pair term, same pair with the slots swapped | +0.33 | +0.89 | +0.91 | +0.85 | +0.93 | +0.93 | +0.92 | +0.91 | +0.90 | +0.90 | +0.89 |
| XOR | one input's term, two gate lines with other operands | +0.75 | +0.98 | +0.91 | +0.76 | +0.82 | +0.83 | +0.81 | +0.78 | +0.77 | +0.77 | +0.81 |
| XOR | one pair's term where it is the operand pair of neither line | +0.25 | +0.91 | +0.90 | +0.71 | +0.68 | +0.64 | +0.59 | +0.58 | +0.57 | +0.57 | +0.57 |
| XOR | one triple's term, two gate lines with other operands | +0.01 | +0.51 | +0.84 | +0.68 | +0.64 | +0.68 | +0.60 | +0.61 | +0.60 | +0.58 | +0.63 |

The term of an operand's own value, compared between two gate lines (cosine; the two share no prompt): the same input line or another one, named in the same operand slot or in the other. One direction per named variable gives high values in the first two rows only; one direction per operand role gives high values in the first and third; one shared direction gives four equal rows. Last rows: an operand's term against the term of the same input line in a gate line that does not use it.

| gate | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L31 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | same input line, same slot | +0.76 | +0.98 | +0.96 | +0.91 | +0.90 | +0.90 | +0.89 | +0.89 | +0.87 | +0.87 | +0.86 |
| AND | same input line, other slot | +0.75 | +0.98 | +0.91 | +0.83 | +0.87 | +0.87 | +0.86 | +0.85 | +0.84 | +0.85 | +0.83 |
| AND | another input line, same slot | +0.60 | +0.53 | +0.71 | +0.68 | +0.75 | +0.76 | +0.76 | +0.76 | +0.74 | +0.76 | +0.75 |
| AND | another input line, other slot | +0.59 | +0.53 | +0.67 | +0.62 | +0.72 | +0.74 | +0.74 | +0.75 | +0.72 | +0.74 | +0.72 |
| AND | first operand against the same line unused | +0.75 | +0.98 | +0.84 | +0.45 | +0.49 | +0.51 | +0.51 | +0.49 | +0.46 | +0.45 | +0.42 |
| AND | second operand against the same line unused | +0.74 | +0.98 | +0.81 | +0.44 | +0.44 | +0.46 | +0.46 | +0.43 | +0.40 | +0.39 | +0.39 |
| OR | same input line, same slot | +0.78 | +0.98 | +0.96 | +0.90 | +0.90 | +0.91 | +0.91 | +0.91 | +0.90 | +0.89 | +0.89 |
| OR | same input line, other slot | +0.79 | +0.98 | +0.92 | +0.83 | +0.87 | +0.89 | +0.89 | +0.90 | +0.89 | +0.87 | +0.87 |
| OR | another input line, same slot | +0.63 | +0.56 | +0.71 | +0.56 | +0.75 | +0.78 | +0.79 | +0.80 | +0.79 | +0.77 | +0.78 |
| OR | another input line, other slot | +0.62 | +0.56 | +0.67 | +0.51 | +0.72 | +0.76 | +0.77 | +0.79 | +0.77 | +0.75 | +0.75 |
| OR | first operand against the same line unused | +0.77 | +0.98 | +0.88 | +0.67 | +0.76 | +0.78 | +0.79 | +0.79 | +0.78 | +0.76 | +0.76 |
| OR | second operand against the same line unused | +0.78 | +0.98 | +0.85 | +0.68 | +0.72 | +0.73 | +0.74 | +0.75 | +0.73 | +0.71 | +0.70 |
| XOR | same input line, same slot | +0.74 | +0.98 | +0.96 | +0.92 | +0.92 | +0.92 | +0.90 | +0.90 | +0.89 | +0.88 | +0.89 |
| XOR | same input line, other slot | +0.76 | +0.98 | +0.93 | +0.83 | +0.89 | +0.90 | +0.89 | +0.88 | +0.87 | +0.86 | +0.88 |
| XOR | another input line, same slot | +0.61 | +0.55 | +0.69 | +0.68 | +0.79 | +0.81 | +0.79 | +0.78 | +0.77 | +0.76 | +0.77 |
| XOR | another input line, other slot | +0.61 | +0.55 | +0.66 | +0.62 | +0.76 | +0.79 | +0.77 | +0.76 | +0.75 | +0.73 | +0.75 |
| XOR | first operand against the same line unused | +0.76 | +0.98 | +0.90 | +0.70 | +0.80 | +0.81 | +0.79 | +0.76 | +0.75 | +0.75 | +0.80 |
| XOR | second operand against the same line unused | +0.75 | +0.98 | +0.86 | +0.66 | +0.76 | +0.77 | +0.75 | +0.72 | +0.70 | +0.70 | +0.76 |

The same terms compared between gate words (near 1: the term does not depend on the gate word). 'Same gate line': the two prompts name the same operands and differ in the gate word alone.

| gate words | terms compared | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L31 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND and OR | one input's term, same gate line | +0.75 | +0.98 | +0.90 | +0.64 | +0.51 | +0.45 | +0.40 | +0.35 | +0.31 | +0.31 | +0.29 |
| AND and OR | one input's term, gate lines with other operands | +0.76 | +0.97 | +0.81 | +0.46 | +0.40 | +0.36 | +0.33 | +0.30 | +0.27 | +0.27 | +0.24 |
| AND and OR | one pair's term where it is not the operand pair, same gate line | +0.22 | +0.92 | +0.90 | +0.67 | +0.46 | +0.36 | +0.28 | +0.22 | +0.18 | +0.20 | +0.23 |
| AND and OR | operand-pair term, same gate line | +0.29 | +0.93 | +0.88 | +0.55 | +0.09 | -0.10 | -0.15 | -0.23 | -0.21 | -0.19 | -0.16 |
| AND and OR | operand-pair term, gate lines with different pairs | +0.17 | +0.39 | +0.42 | +0.35 | +0.00 | -0.15 | -0.19 | -0.25 | -0.23 | -0.22 | -0.20 |
| AND and XOR | one input's term, same gate line | +0.72 | +0.97 | +0.84 | +0.62 | +0.38 | +0.28 | +0.22 | +0.18 | +0.13 | +0.11 | +0.17 |
| AND and XOR | one input's term, gate lines with other operands | +0.74 | +0.96 | +0.76 | +0.45 | +0.30 | +0.22 | +0.17 | +0.15 | +0.11 | +0.09 | +0.16 |
| AND and XOR | one pair's term where it is not the operand pair, same gate line | +0.23 | +0.90 | +0.84 | +0.62 | +0.38 | +0.27 | +0.20 | +0.15 | +0.13 | +0.16 | +0.17 |
| AND and XOR | operand-pair term, same gate line | +0.21 | +0.88 | +0.81 | +0.46 | +0.06 | -0.14 | -0.21 | -0.20 | -0.20 | -0.16 | -0.17 |
| AND and XOR | operand-pair term, gate lines with different pairs | +0.15 | +0.38 | +0.40 | +0.28 | -0.01 | -0.18 | -0.24 | -0.22 | -0.21 | -0.18 | -0.19 |
| OR and XOR | one input's term, same gate line | +0.74 | +0.97 | +0.88 | +0.70 | +0.66 | +0.61 | +0.54 | +0.51 | +0.46 | +0.43 | +0.24 |
| OR and XOR | one input's term, gate lines with other operands | +0.75 | +0.97 | +0.80 | +0.54 | +0.55 | +0.52 | +0.45 | +0.43 | +0.38 | +0.35 | +0.18 |
| OR and XOR | one pair's term where it is not the operand pair, same gate line | +0.27 | +0.91 | +0.87 | +0.73 | +0.67 | +0.63 | +0.56 | +0.49 | +0.46 | +0.46 | +0.44 |
| OR and XOR | operand-pair term, same gate line | +0.26 | +0.91 | +0.87 | +0.71 | +0.78 | +0.74 | +0.68 | +0.62 | +0.59 | +0.59 | +0.57 |
| OR and XOR | operand-pair term, gate lines with different pairs | +0.19 | +0.39 | +0.42 | +0.46 | +0.63 | +0.63 | +0.58 | +0.53 | +0.50 | +0.49 | +0.45 |

Reading values off the last prompt token. 'Own direction': one input line's value read along the difference between the mean states with that line 1 and 0, with the midpoint as threshold, fitted on 11 gate lines and tested on the 16 prompts of the 12th. 'Probe': a minimum-norm least-squares probe, same split. The probe is also fitted to targets that are no variable of the circuit (the parity of two inputs, of all four). 'New assignment': the probe is fitted on 15 of the 16 input assignments and tested on the 12 prompts of the one left out, which a probe that only tells the assignments apart cannot get right.

| gate | readoff | L4 | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L31 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | own direction, the line is an operand | 0.73 | 0.84 | 0.82 | 0.90 | 0.84 | 0.82 | 0.82 | 0.80 | 0.81 | 0.80 | 0.80 |
| AND | own direction, the line is unused | 0.73 | 0.83 | 0.73 | 0.65 | 0.63 | 0.62 | 0.61 | 0.57 | 0.58 | 0.57 | 0.60 |
| AND | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| AND | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| AND | probe for the parity of the two operands | 0.85 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.98 | 0.99 | 0.99 | 0.99 |
| AND | probe for the parity of another pair of inputs | 0.84 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.99 | 0.99 | 0.99 | 0.99 | 0.99 |
| AND | probe for the parity of all four inputs | 0.59 | 1.00 | 1.00 | 0.98 | 0.98 | 0.99 | 0.99 | 0.99 | 0.98 | 0.99 | 0.98 |
| AND | new assignment: probe for one input | 1.00 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.99 |
| AND | new assignment: probe for the parity of two inputs | 0.58 | 0.78 | 0.70 | 0.70 | 0.64 | 0.62 | 0.62 | 0.62 | 0.62 | 0.62 | 0.62 |
| AND | new assignment: probe for the parity of all four inputs | 0.17 | 0.32 | 0.34 | 0.47 | 0.40 | 0.39 | 0.45 | 0.44 | 0.45 | 0.45 | 0.43 |
| OR | own direction, the line is an operand | 0.74 | 0.82 | 0.79 | 0.92 | 0.82 | 0.79 | 0.78 | 0.78 | 0.79 | 0.78 | 0.80 |
| OR | own direction, the line is unused | 0.73 | 0.81 | 0.73 | 0.71 | 0.65 | 0.65 | 0.64 | 0.65 | 0.65 | 0.64 | 0.64 |
| OR | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| OR | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| OR | probe for the parity of the two operands | 0.83 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| OR | probe for the parity of another pair of inputs | 0.83 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 |
| OR | probe for the parity of all four inputs | 0.64 | 1.00 | 1.00 | 1.00 | 0.98 | 0.99 | 0.99 | 0.99 | 0.99 | 0.99 | 0.99 |
| OR | new assignment: probe for one input | 0.99 | 1.00 | 1.00 | 1.00 | 0.98 | 0.99 | 0.98 | 0.97 | 0.95 | 0.93 | 0.94 |
| OR | new assignment: probe for the parity of two inputs | 0.56 | 0.77 | 0.72 | 0.69 | 0.62 | 0.58 | 0.56 | 0.54 | 0.52 | 0.51 | 0.52 |
| OR | new assignment: probe for the parity of all four inputs | 0.15 | 0.29 | 0.33 | 0.31 | 0.35 | 0.41 | 0.49 | 0.55 | 0.59 | 0.59 | 0.57 |
| XOR | own direction, the line is an operand | 0.74 | 0.82 | 0.80 | 0.85 | 0.78 | 0.78 | 0.77 | 0.77 | 0.77 | 0.77 | 0.76 |
| XOR | own direction, the line is unused | 0.74 | 0.81 | 0.73 | 0.69 | 0.64 | 0.64 | 0.64 | 0.64 | 0.63 | 0.64 | 0.63 |
| XOR | probe, the line is an operand | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| XOR | probe, the line is unused | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| XOR | probe for the parity of the two operands | 0.86 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 1.00 | 0.99 | 0.99 |
| XOR | probe for the parity of another pair of inputs | 0.83 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 |
| XOR | probe for the parity of all four inputs | 0.64 | 1.00 | 1.00 | 1.00 | 0.98 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| XOR | new assignment: probe for one input | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.98 | 0.97 | 0.96 | 0.95 | 0.95 | 0.95 |
| XOR | new assignment: probe for the parity of two inputs | 0.55 | 0.81 | 0.71 | 0.70 | 0.62 | 0.57 | 0.53 | 0.51 | 0.48 | 0.48 | 0.47 |
| XOR | new assignment: probe for the parity of all four inputs | 0.18 | 0.30 | 0.31 | 0.28 | 0.43 | 0.56 | 0.66 | 0.72 | 0.78 | 0.76 | 0.75 |

The same decomposition of the model's logit difference: share of its variance over the 16 assignments, pooled over the gate lines. A model that computed the gate from its two operands would have nothing outside the first, second and fourth column.

| gate | a model that computed the gate | first operand alone | second operand alone | an unused input alone (two subsets) | the two operands together | an operand with an unused input (four subsets) | the two unused inputs together | three or four inputs (five subsets) |
|---|---|---|---|---|---|---|---|---|
| AND | one third each for x, y and xy | 0.31 | 0.25 | 0.03 | 0.32 | 0.06 | 0.00 | 0.03 |
| OR | one third each for x, y and xy | 0.22 | 0.28 | 0.04 | 0.27 | 0.09 | 0.00 | 0.09 |
| XOR | all of it in xy | 0.07 | 0.07 | 0.05 | 0.29 | 0.08 | 0.01 | 0.43 |

Logit difference, by gate line: accuracy on the 16 prompts, the coefficient of the operand pair, and the three largest other coefficients (subsets written with the variables' names).

| gate | operands | accuracy | first operand alone | second operand alone | the two operands together | largest other terms |
|---|---|---|---|---|---|---|
| AND | var1, var2 | 1.00 | -1.25 | -1.19 | +1.22 | {var4} -0.25; {var3} -0.09; {var2, var4} -0.09 |
| AND | var1, var3 | 0.91 | -1.02 | -0.61 | +0.92 | {var4} -0.33; {var2, var3} +0.23; {var1, var2} +0.20 |
| AND | var1, var4 | 0.88 | -0.98 | -0.61 | +0.95 | {var3, var4} +0.30; {var2, var4} +0.27; {var1, var3, var4} -0.27 |
| AND | var2, var1 | 1.00 | -1.23 | -0.95 | +1.11 | {var2, var4} -0.17; {var1, var4} -0.14; {var4} -0.11 |
| AND | var2, var3 | 0.88 | -0.89 | -0.73 | +0.83 | {var4} -0.42; {var1, var2} +0.39; {var1, var3} +0.36 |
| AND | var2, var4 | 0.84 | -0.78 | -0.75 | +0.69 | {var1} -0.34; {var1, var4} +0.31; {var1, var2} +0.28 |
| AND | var3, var1 | 1.00 | -0.72 | -1.22 | +0.88 | {var4} -0.38; {var2, var3} +0.19; {var1, var4} +0.16 |
| AND | var3, var2 | 0.88 | -0.70 | -0.80 | +0.89 | {var1, var3} +0.55; {var4} -0.27; {var1, var2, var3} -0.23 |
| AND | var3, var4 | 0.81 | -0.77 | -0.77 | +1.11 | {var1} -0.30; {var2} -0.30; {var1, var4} +0.27 |
| AND | var4, var1 | 1.00 | -0.88 | -1.06 | +0.94 | {var3, var4} +0.25; {var1, var3, var4} -0.19; {var2} -0.12 |
| AND | var4, var2 | 0.88 | -0.81 | -0.69 | +0.62 | {var1, var4} +0.38; {var1} -0.25; {var3, var4} +0.25 |
| AND | var4, var3 | 0.97 | -1.09 | -0.47 | +1.06 | {var1, var4} +0.25; {var2, var4} +0.25; {var1, var2, var3, var4} +0.25 |
| OR | var1, var2 | 0.94 | -1.23 | -0.92 | -0.98 | {var1, var2, var3} -0.58; {var1, var2, var4} -0.48; {var3} -0.33 |
| OR | var1, var3 | 0.84 | -0.70 | -0.77 | -0.61 | {var1, var2, var3} -0.55; {var2, var3} -0.33; {var3, var4} -0.30 |
| OR | var1, var4 | 0.91 | -0.81 | -0.88 | -0.78 | {var2, var4} -0.53; {var1, var2, var4} -0.50; {var3, var4} -0.41 |
| OR | var2, var1 | 0.94 | -0.61 | -1.11 | -0.89 | {var1, var2, var3} -0.33; {var1, var2, var4} -0.33; {var2, var4} -0.30 |
| OR | var2, var3 | 0.94 | -0.61 | -1.20 | -0.98 | {var1, var2, var3} -0.55; {var2, var3, var4} -0.48; {var1} -0.39 |
| OR | var2, var4 | 0.94 | -0.84 | -1.31 | -1.28 | {var3, var4} -0.50; {var1} -0.38; {var1, var2, var4} -0.28 |
| OR | var3, var1 | 0.88 | -0.55 | -0.70 | -0.61 | {var1, var2, var3} -0.42; {var3, var4} -0.33; {var1, var3, var4} -0.27 |
| OR | var3, var2 | 0.94 | -0.92 | -0.80 | -1.08 | {var3, var4} -0.45; {var2, var3, var4} -0.42; {var1} -0.39 |
| OR | var3, var4 | 0.94 | -1.14 | -1.33 | -1.27 | {var2, var4} -0.52; {var2, var3} -0.45; {var2} -0.39 |
| OR | var4, var1 | 0.88 | -0.73 | -0.64 | -0.70 | {var2, var4} -0.42; {var1, var2, var4} -0.39; {var3} -0.20 |
| OR | var4, var2 | 0.94 | -1.03 | -0.66 | -1.06 | {var3, var4} -0.47; {var1} -0.38; {var1, var2, var4} -0.31 |
| OR | var4, var3 | 0.91 | -0.91 | -1.03 | -1.00 | {var2, var3} -0.38; {var2, var4} -0.38; {var2, var3, var4} -0.34 |
| XOR | var1, var2 | 0.81 | +0.69 | +0.53 | -1.28 | {var1, var2, var3} -0.81; {var1, var2, var4} -0.66; {var1, var3} -0.47 |
| XOR | var1, var3 | 0.56 | +0.19 | +0.34 | -0.31 | {var1, var2, var3} -0.75; {var1, var3, var4} -0.53; {var3, var4} -0.25 |
| XOR | var1, var4 | 0.66 | +0.23 | +0.17 | -0.64 | {var1, var2, var4} -0.70; {var1, var3, var4} -0.48; {var2} +0.36 |
| XOR | var2, var1 | 0.69 | +0.70 | +0.70 | -0.86 | {var1, var2, var3} -0.64; {var1, var2, var4} -0.55; {var3} +0.42 |
| XOR | var2, var3 | 0.56 | +0.33 | +0.30 | -0.39 | {var2, var3, var4} -0.70; {var1, var2, var3} -0.64; {var3, var4} -0.33 |
| XOR | var2, var4 | 0.72 | +0.23 | -0.11 | -0.67 | {var2, var3, var4} -0.61; {var1, var2, var4} -0.48; {var1, var2, var3, var4} +0.45 |
| XOR | var3, var1 | 0.59 | +0.36 | +0.45 | -0.36 | {var1, var2, var3} -0.64; {var1, var3, var4} -0.48; {var1, var2, var4} -0.33 |
| XOR | var3, var2 | 0.78 | +0.44 | +0.25 | -0.78 | {var2, var3, var4} -0.56; {var1, var2, var3} -0.50; {var1, var3} -0.28 |
| XOR | var3, var4 | 0.88 | +0.36 | +0.30 | -1.20 | {var2, var3, var4} -0.67; {var1, var3, var4} -0.48; {var2, var4} -0.17 |
| XOR | var4, var1 | 0.66 | +0.23 | +0.39 | -0.48 | {var1, var2, var4} -0.70; {var1, var3, var4} -0.48; {var2} +0.27 |
| XOR | var4, var2 | 0.81 | +0.05 | +0.20 | -0.64 | {var2, var3, var4} -0.55; {var1, var2, var4} -0.52; {var1, var2, var3, var4} +0.39 |
| XOR | var4, var3 | 0.69 | +0.11 | +0.30 | -0.80 | {var2, var3, var4} -0.80; {var1, var3, var4} -0.42; {var1, var2, var3} -0.14 |

### Pretrained LM: the effect of each input line's value at the last prompt token (lm_operands_coder3b_allcells.json; Qwen2.5-Coder-3B-Instruct; 576 prompts)

For every gate line 'G, var_i, var_j' and each of its operands: the difference between the mean activations with that operand 1 and 0, taken where the answer cannot change. Then the mean inner product of two such effects from different gate lines (so from different prompts), as a ratio to the mean inner product of two effects of the same input line in the same operand slot. 1: the two effects are the same vector; 0: orthogonal; negative: opposed.

| gate | effects compared | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L34 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | another input line, same slot | +0.09 | +0.22 | +0.52 | +0.47 | +0.54 | +0.69 | +0.77 | +0.84 | +0.88 | +0.89 | +0.90 | +0.92 |
| AND | the same input line, other slot | +1.07 | +1.07 | +1.04 | +1.04 | +1.04 | +1.01 | +1.02 | +1.05 | +1.06 | +1.07 | +1.05 | +1.04 |
| AND | another input line, other slot | +0.04 | +0.18 | +0.50 | +0.45 | +0.52 | +0.66 | +0.75 | +0.83 | +0.87 | +0.88 | +0.89 | +0.91 |
| AND | unused inputs: another line (ratio to the same unused line) | +0.13 | +0.22 | +0.49 | +0.41 | +0.39 | +0.46 | +0.48 | +0.51 | +0.61 | +0.66 | +0.72 | +0.72 |
| AND | cosine: a line as operand and the same line unused | +1.01 | +1.01 | +0.99 | +0.97 | +0.91 | +0.86 | +0.86 | +0.78 | +0.81 | +0.85 | +0.85 | +0.87 |
| AND | cosine: a line as operand and another line unused | +0.11 | +0.22 | +0.49 | +0.42 | +0.40 | +0.49 | +0.54 | +0.53 | +0.60 | +0.67 | +0.70 | +0.74 |
| AND | length of an unused line's effect over an operand's | +0.94 | +0.93 | +0.88 | +0.88 | +0.79 | +0.65 | +0.58 | +0.50 | +0.50 | +0.51 | +0.49 | +0.45 |
| AND | another input line, same slot: smallest and largest of the six pairs of lines | +0.00 to +0.92 | +0.06 to +0.98 | +0.32 to +1.00 | +0.38 to +0.82 | +0.42 to +0.86 | +0.53 to +0.93 | +0.65 to +0.92 | +0.70 to +1.03 | +0.69 to +1.13 | +0.75 to +1.11 | +0.79 to +1.11 | +0.86 to +1.09 |
| AND | another input line, same slot: var1 and var2 | +0.42 | +0.38 | +0.60 | +0.53 | +0.57 | +0.76 | +0.72 | +0.82 | +0.90 | +0.87 | +0.92 | +0.96 |
| AND | another input line, same slot: var1 and var3 | +0.24 | +0.19 | +0.52 | +0.62 | +0.67 | +0.79 | +0.82 | +0.88 | +0.93 | +0.93 | +0.95 | +0.97 |
| AND | another input line, same slot: var1 and var4 | +0.01 | +0.06 | +0.32 | +0.38 | +0.42 | +0.53 | +0.65 | +0.70 | +0.69 | +0.75 | +0.79 | +0.86 |
| AND | another input line, same slot: var2 and var3 | +0.92 | +0.98 | +1.00 | +0.82 | +0.86 | +0.93 | +0.92 | +1.03 | +1.13 | +1.11 | +1.11 | +1.09 |
| AND | another input line, same slot: var2 and var4 | +0.01 | +0.40 | +0.83 | +0.53 | +0.51 | +0.65 | +0.77 | +0.88 | +0.93 | +0.91 | +0.94 | +0.98 |
| AND | another input line, same slot: var3 and var4 | +0.00 | +0.34 | +0.76 | +0.52 | +0.50 | +0.71 | +0.82 | +0.87 | +0.89 | +0.91 | +0.92 | +0.95 |
| OR | another input line, same slot | +0.23 | +0.27 | +0.57 | +0.55 | +0.64 | +0.69 | +0.71 | +0.77 | +0.81 | +0.81 | +0.81 | +0.83 |
| OR | the same input line, other slot | +1.11 | +1.12 | +1.08 | +1.05 | +1.03 | +1.00 | +0.98 | +0.97 | +0.98 | +0.98 | +0.98 | +0.98 |
| OR | another input line, other slot | +0.23 | +0.26 | +0.57 | +0.55 | +0.64 | +0.67 | +0.68 | +0.72 | +0.77 | +0.77 | +0.77 | +0.78 |
| OR | unused inputs: another line (ratio to the same unused line) | +0.12 | +0.21 | +0.50 | +0.48 | +0.44 | +0.44 | +0.53 | +0.61 | +0.69 | +0.71 | +0.71 | +0.64 |
| OR | cosine: a line as operand and the same line unused | +1.01 | +1.01 | +0.99 | +0.96 | +0.89 | +0.81 | +0.79 | +0.71 | +0.74 | +0.74 | +0.68 | +0.54 |
| OR | cosine: a line as operand and another line unused | +0.15 | +0.22 | +0.49 | +0.46 | +0.45 | +0.44 | +0.49 | +0.47 | +0.56 | +0.56 | +0.51 | +0.35 |
| OR | length of an unused line's effect over an operand's | +1.15 | +1.16 | +1.18 | +1.09 | +0.87 | +0.70 | +0.70 | +0.54 | +0.50 | +0.50 | +0.47 | +0.44 |
| OR | another input line, same slot: smallest and largest of the six pairs of lines | +0.06 to +0.85 | +0.19 to +0.74 | +0.42 to +0.85 | +0.45 to +0.76 | +0.49 to +0.84 | +0.48 to +0.90 | +0.54 to +0.90 | +0.55 to +0.92 | +0.62 to +0.98 | +0.62 to +0.97 | +0.62 to +0.98 | +0.67 to +0.99 |
| OR | another input line, same slot: var1 and var2 | +0.50 | +0.47 | +0.63 | +0.62 | +0.71 | +0.72 | +0.64 | +0.74 | +0.83 | +0.78 | +0.78 | +0.81 |
| OR | another input line, same slot: var1 and var3 | +0.39 | +0.29 | +0.55 | +0.53 | +0.64 | +0.70 | +0.71 | +0.76 | +0.83 | +0.82 | +0.82 | +0.85 |
| OR | another input line, same slot: var1 and var4 | +0.24 | +0.19 | +0.42 | +0.45 | +0.49 | +0.48 | +0.54 | +0.55 | +0.62 | +0.62 | +0.62 | +0.67 |
| OR | another input line, same slot: var2 and var3 | +0.85 | +0.74 | +0.85 | +0.76 | +0.84 | +0.90 | +0.90 | +0.92 | +0.98 | +0.97 | +0.98 | +0.99 |
| OR | another input line, same slot: var2 and var4 | +0.12 | +0.30 | +0.82 | +0.68 | +0.70 | +0.76 | +0.77 | +0.83 | +0.88 | +0.91 | +0.92 | +0.94 |
| OR | another input line, same slot: var3 and var4 | +0.06 | +0.21 | +0.66 | +0.60 | +0.73 | +0.77 | +0.84 | +0.88 | +0.89 | +0.90 | +0.91 | +0.93 |
| XOR | another input line, same slot | +0.16 | +0.26 | +0.50 | +0.48 | +0.54 | +0.61 | +0.62 | +0.71 | +0.70 | +0.70 | +0.71 | +0.72 |
| XOR | the same input line, other slot | +0.99 | +1.00 | +1.00 | +0.99 | +0.99 | +0.97 | +0.96 | +0.97 | +0.99 | +1.01 | +1.02 | +1.02 |
| XOR | another input line, other slot | +0.16 | +0.26 | +0.50 | +0.48 | +0.54 | +0.60 | +0.61 | +0.68 | +0.65 | +0.64 | +0.65 | +0.67 |
| XOR | unused inputs: another line (ratio to the same unused line) | +0.15 | +0.26 | +0.49 | +0.48 | +0.49 | +0.53 | +0.53 | +0.54 | +0.53 | +0.53 | +0.58 | +0.63 |
| XOR | cosine: a line as operand and the same line unused | +1.00 | +1.00 | +1.00 | +0.99 | +0.97 | +0.91 | +0.89 | +0.84 | +0.83 | +0.85 | +0.85 | +0.85 |
| XOR | cosine: a line as operand and another line unused | +0.15 | +0.26 | +0.50 | +0.48 | +0.50 | +0.53 | +0.54 | +0.52 | +0.50 | +0.50 | +0.52 | +0.54 |
| XOR | length of an unused line's effect over an operand's | +1.03 | +1.03 | +1.02 | +1.00 | +0.90 | +0.77 | +0.78 | +0.56 | +0.58 | +0.61 | +0.64 | +0.73 |
| XOR | another input line, same slot: smallest and largest of the six pairs of lines | +0.02 to +0.71 | +0.15 to +0.73 | +0.32 to +0.84 | +0.41 to +0.74 | +0.49 to +0.79 | +0.50 to +0.85 | +0.54 to +0.81 | +0.60 to +0.89 | +0.57 to +0.87 | +0.55 to +0.83 | +0.54 to +0.86 | +0.50 to +0.88 |
| XOR | another input line, same slot: var1 and var2 | +0.33 | +0.32 | +0.49 | +0.53 | +0.63 | +0.64 | +0.55 | +0.76 | +0.82 | +0.82 | +0.86 | +0.81 |
| XOR | another input line, same slot: var1 and var3 | +0.33 | +0.28 | +0.49 | +0.54 | +0.65 | +0.67 | +0.66 | +0.72 | +0.66 | +0.67 | +0.68 | +0.73 |
| XOR | another input line, same slot: var1 and var4 | +0.14 | +0.15 | +0.32 | +0.41 | +0.49 | +0.50 | +0.54 | +0.60 | +0.57 | +0.55 | +0.54 | +0.50 |
| XOR | another input line, same slot: var2 and var3 | +0.71 | +0.73 | +0.84 | +0.74 | +0.79 | +0.85 | +0.81 | +0.89 | +0.87 | +0.83 | +0.86 | +0.88 |
| XOR | another input line, same slot: var2 and var4 | +0.10 | +0.37 | +0.78 | +0.58 | +0.58 | +0.66 | +0.64 | +0.75 | +0.77 | +0.75 | +0.78 | +0.78 |
| XOR | another input line, same slot: var3 and var4 | +0.02 | +0.33 | +0.74 | +0.58 | +0.59 | +0.66 | +0.67 | +0.77 | +0.77 | +0.80 | +0.81 | +0.78 |

### Pretrained LM: the effect of each input line's value at the last prompt token (lm_operands_coder3b_allcells_shots8.json; Qwen2.5-Coder-3B-Instruct; 576 prompts)

For every gate line 'G, var_i, var_j' and each of its operands: the difference between the mean activations with that operand 1 and 0, taken where the answer cannot change. Then the mean inner product of two such effects from different gate lines (so from different prompts), as a ratio to the mean inner product of two effects of the same input line in the same operand slot. 1: the two effects are the same vector; 0: orthogonal; negative: opposed.

| gate | effects compared | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L34 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | another input line, same slot | +0.27 | +0.40 | +0.68 | +0.64 | +0.65 | +0.72 | +0.78 | +0.82 | +0.84 | +0.87 | +0.88 | +0.91 |
| AND | the same input line, other slot | +1.08 | +1.09 | +1.08 | +1.07 | +1.05 | +1.00 | +1.01 | +1.03 | +1.04 | +1.04 | +1.03 | +1.01 |
| AND | another input line, other slot | +0.22 | +0.36 | +0.65 | +0.61 | +0.63 | +0.67 | +0.75 | +0.80 | +0.83 | +0.86 | +0.87 | +0.88 |
| AND | unused inputs: another line (ratio to the same unused line) | +0.27 | +0.37 | +0.61 | +0.53 | +0.49 | +0.48 | +0.50 | +0.54 | +0.59 | +0.65 | +0.68 | +0.68 |
| AND | cosine: a line as operand and the same line unused | +0.98 | +0.99 | +0.97 | +0.97 | +0.92 | +0.88 | +0.87 | +0.82 | +0.79 | +0.83 | +0.79 | +0.75 |
| AND | cosine: a line as operand and another line unused | +0.25 | +0.36 | +0.60 | +0.55 | +0.50 | +0.50 | +0.54 | +0.54 | +0.54 | +0.61 | +0.60 | +0.59 |
| AND | length of an unused line's effect over an operand's | +0.95 | +0.95 | +0.92 | +0.89 | +0.81 | +0.68 | +0.61 | +0.56 | +0.58 | +0.59 | +0.55 | +0.45 |
| AND | another input line, same slot: smallest and largest of the six pairs of lines | -0.10 to +0.57 | +0.14 to +0.76 | +0.62 to +0.93 | +0.54 to +0.84 | +0.53 to +0.85 | +0.60 to +0.86 | +0.69 to +0.91 | +0.70 to +0.93 | +0.74 to +0.94 | +0.78 to +0.98 | +0.80 to +0.99 | +0.86 to +1.01 |
| AND | another input line, same slot: var1 and var2 | +0.52 | +0.76 | +0.93 | +0.56 | +0.61 | +0.74 | +0.74 | +0.76 | +0.79 | +0.83 | +0.88 | +0.92 |
| AND | another input line, same slot: var1 and var3 | +0.15 | +0.14 | +0.68 | +0.66 | +0.63 | +0.74 | +0.79 | +0.87 | +0.89 | +0.90 | +0.91 | +0.94 |
| AND | another input line, same slot: var1 and var4 | +0.16 | +0.30 | +0.67 | +0.56 | +0.61 | +0.69 | +0.69 | +0.70 | +0.74 | +0.78 | +0.80 | +0.86 |
| AND | another input line, same slot: var2 and var3 | -0.10 | +0.16 | +0.62 | +0.54 | +0.53 | +0.60 | +0.73 | +0.82 | +0.83 | +0.89 | +0.92 | +0.94 |
| AND | another input line, same slot: var2 and var4 | +0.57 | +0.63 | +0.74 | +0.81 | +0.85 | +0.86 | +0.91 | +0.93 | +0.94 | +0.98 | +0.99 | +1.01 |
| AND | another input line, same slot: var3 and var4 | +0.37 | +0.59 | +0.80 | +0.84 | +0.84 | +0.81 | +0.84 | +0.88 | +0.91 | +0.94 | +0.94 | +0.95 |
| OR | another input line, same slot | +0.31 | +0.37 | +0.64 | +0.63 | +0.73 | +0.79 | +0.81 | +0.83 | +0.89 | +0.91 | +0.92 | +0.92 |
| OR | the same input line, other slot | +1.11 | +1.10 | +1.08 | +1.07 | +1.05 | +1.01 | +1.00 | +0.99 | +1.00 | +0.99 | +0.99 | +0.99 |
| OR | another input line, other slot | +0.29 | +0.34 | +0.62 | +0.61 | +0.71 | +0.77 | +0.78 | +0.79 | +0.86 | +0.87 | +0.88 | +0.89 |
| OR | unused inputs: another line (ratio to the same unused line) | +0.17 | +0.30 | +0.61 | +0.55 | +0.53 | +0.50 | +0.56 | +0.62 | +0.72 | +0.75 | +0.76 | +0.72 |
| OR | cosine: a line as operand and the same line unused | +0.98 | +0.99 | +0.96 | +0.93 | +0.86 | +0.77 | +0.79 | +0.76 | +0.79 | +0.79 | +0.74 | +0.65 |
| OR | cosine: a line as operand and another line unused | +0.20 | +0.31 | +0.57 | +0.51 | +0.49 | +0.46 | +0.52 | +0.52 | +0.62 | +0.63 | +0.60 | +0.49 |
| OR | length of an unused line's effect over an operand's | +1.05 | +1.03 | +1.02 | +1.03 | +0.78 | +0.59 | +0.65 | +0.54 | +0.51 | +0.52 | +0.49 | +0.44 |
| OR | another input line, same slot: smallest and largest of the six pairs of lines | +0.09 to +0.39 | +0.26 to +0.66 | +0.43 to +0.90 | +0.60 to +0.78 | +0.65 to +0.87 | +0.69 to +0.87 | +0.71 to +0.92 | +0.76 to +0.92 | +0.84 to +0.96 | +0.87 to +0.98 | +0.90 to +1.00 | +0.92 to +1.01 |
| OR | another input line, same slot: var1 and var2 | +0.39 | +0.66 | +0.90 | +0.65 | +0.70 | +0.77 | +0.75 | +0.84 | +0.91 | +0.92 | +0.96 | +0.97 |
| OR | another input line, same slot: var1 and var3 | +0.39 | +0.38 | +0.81 | +0.78 | +0.73 | +0.77 | +0.83 | +0.87 | +0.91 | +0.92 | +0.93 | +0.94 |
| OR | another input line, same slot: var1 and var4 | +0.35 | +0.26 | +0.44 | +0.60 | +0.65 | +0.69 | +0.71 | +0.76 | +0.84 | +0.87 | +0.90 | +0.93 |
| OR | another input line, same slot: var2 and var3 | +0.09 | +0.32 | +0.75 | +0.68 | +0.77 | +0.81 | +0.80 | +0.80 | +0.88 | +0.91 | +0.91 | +0.92 |
| OR | another input line, same slot: var2 and var4 | +0.38 | +0.27 | +0.43 | +0.70 | +0.87 | +0.87 | +0.92 | +0.87 | +0.92 | +0.94 | +0.94 | +0.94 |
| OR | another input line, same slot: var3 and var4 | +0.38 | +0.33 | +0.56 | +0.71 | +0.85 | +0.87 | +0.88 | +0.92 | +0.96 | +0.98 | +1.00 | +1.01 |
| XOR | another input line, same slot | +0.19 | +0.30 | +0.58 | +0.52 | +0.53 | +0.58 | +0.58 | +0.70 | +0.70 | +0.70 | +0.73 | +0.74 |
| XOR | the same input line, other slot | +1.00 | +0.99 | +0.99 | +0.99 | +0.99 | +0.97 | +0.98 | +0.99 | +1.00 | +1.02 | +1.02 | +1.03 |
| XOR | another input line, other slot | +0.19 | +0.30 | +0.58 | +0.52 | +0.53 | +0.57 | +0.56 | +0.67 | +0.67 | +0.68 | +0.71 | +0.72 |
| XOR | unused inputs: another line (ratio to the same unused line) | +0.20 | +0.31 | +0.60 | +0.53 | +0.47 | +0.46 | +0.47 | +0.52 | +0.54 | +0.55 | +0.61 | +0.62 |
| XOR | cosine: a line as operand and the same line unused | +1.00 | +1.00 | +1.00 | +0.99 | +0.96 | +0.91 | +0.93 | +0.89 | +0.87 | +0.88 | +0.88 | +0.89 |
| XOR | cosine: a line as operand and another line unused | +0.20 | +0.31 | +0.59 | +0.53 | +0.48 | +0.47 | +0.48 | +0.53 | +0.51 | +0.53 | +0.57 | +0.58 |
| XOR | length of an unused line's effect over an operand's | +1.01 | +0.99 | +0.98 | +1.00 | +0.88 | +0.77 | +0.78 | +0.66 | +0.68 | +0.69 | +0.70 | +0.73 |
| XOR | another input line, same slot: smallest and largest of the six pairs of lines | -0.12 to +0.58 | +0.11 to +0.55 | +0.50 to +0.72 | +0.46 to +0.69 | +0.41 to +0.80 | +0.44 to +0.79 | +0.42 to +0.82 | +0.55 to +0.86 | +0.58 to +0.88 | +0.59 to +0.88 | +0.65 to +0.90 | +0.64 to +0.89 |
| XOR | another input line, same slot: var1 and var2 | +0.30 | +0.54 | +0.72 | +0.46 | +0.41 | +0.44 | +0.42 | +0.62 | +0.67 | +0.68 | +0.77 | +0.83 |
| XOR | another input line, same slot: var1 and var3 | +0.19 | +0.16 | +0.62 | +0.60 | +0.47 | +0.54 | +0.55 | +0.69 | +0.69 | +0.72 | +0.74 | +0.73 |
| XOR | another input line, same slot: var1 and var4 | +0.14 | +0.22 | +0.50 | +0.54 | +0.47 | +0.45 | +0.42 | +0.55 | +0.58 | +0.59 | +0.65 | +0.64 |
| XOR | another input line, same slot: var2 and var3 | -0.12 | +0.11 | +0.59 | +0.49 | +0.62 | +0.67 | +0.65 | +0.75 | +0.74 | +0.74 | +0.75 | +0.75 |
| XOR | another input line, same slot: var2 and var4 | +0.58 | +0.55 | +0.58 | +0.67 | +0.77 | +0.79 | +0.82 | +0.75 | +0.72 | +0.70 | +0.69 | +0.70 |
| XOR | another input line, same slot: var3 and var4 | +0.21 | +0.43 | +0.68 | +0.69 | +0.80 | +0.78 | +0.75 | +0.86 | +0.88 | +0.88 | +0.90 | +0.89 |

### Pretrained LM: the effect of each input line's value at the last prompt token (lm_operands_coder3b_asym.json; Qwen2.5-Coder-3B-Instruct; 384 prompts)

For every gate line 'G, var_i, var_j' and each of its operands: the difference between the mean activations with that operand 1 and 0, taken where the answer cannot change. Then the mean inner product of two such effects from different gate lines (so from different prompts), as a ratio to the mean inner product of two effects of the same input line in the same operand slot. 1: the two effects are the same vector; 0: orthogonal; negative: opposed.

| gate | effects compared | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L34 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| GT | another input line, same slot | +0.32 | +0.28 | +0.50 | +0.54 | +0.62 | +0.65 | +0.66 | +0.67 | +0.64 | +0.63 | +0.64 | +0.63 |
| GT | the same input line, other slot | +0.84 | +0.78 | +0.67 | +0.75 | +0.64 | +0.22 | +0.16 | -0.04 | -0.20 | -0.27 | -0.30 | -0.27 |
| GT | another input line, other slot | +0.22 | +0.13 | +0.23 | +0.32 | +0.30 | +0.00 | -0.03 | -0.14 | -0.24 | -0.29 | -0.30 | -0.32 |
| GT | unused inputs: another line (ratio to the same unused line) | +0.28 | +0.22 | +0.42 | +0.47 | +0.43 | +0.42 | +0.49 | +0.53 | +0.58 | +0.61 | +0.63 | +0.54 |
| GT | cosine: a line as operand and the same line unused | +0.98 | +0.96 | +0.93 | +0.94 | +0.87 | +0.66 | +0.66 | +0.60 | +0.52 | +0.48 | +0.47 | +0.49 |
| GT | cosine: a line as operand and another line unused | +0.27 | +0.20 | +0.38 | +0.45 | +0.42 | +0.27 | +0.31 | +0.28 | +0.21 | +0.18 | +0.17 | +0.15 |
| GT | length of an unused line's effect over an operand's | +0.97 | +0.97 | +0.93 | +0.93 | +0.78 | +0.58 | +0.60 | +0.52 | +0.46 | +0.45 | +0.43 | +0.46 |
| GT | another input line, same slot: smallest and largest of the six pairs of lines | +0.04 to +0.82 | -0.04 to +0.81 | +0.26 to +0.90 | +0.42 to +0.89 | +0.51 to +0.82 | +0.51 to +0.74 | +0.55 to +0.75 | +0.60 to +0.79 | +0.60 to +0.82 | +0.58 to +0.84 | +0.60 to +0.91 | +0.56 to +0.91 |
| GT | another input line, same slot: var1 and var2 | +0.10 | +0.05 | +0.58 | +0.42 | +0.53 | +0.57 | +0.63 | +0.70 | +0.75 | +0.77 | +0.80 | +0.65 |
| GT | another input line, same slot: var1 and var3 | +0.14 | +0.20 | +0.46 | +0.68 | +0.73 | +0.72 | +0.72 | +0.79 | +0.82 | +0.84 | +0.91 | +0.91 |
| GT | another input line, same slot: var1 and var4 | +0.04 | -0.04 | +0.26 | +0.47 | +0.51 | +0.51 | +0.55 | +0.60 | +0.60 | +0.58 | +0.60 | +0.56 |
| GT | another input line, same slot: var2 and var3 | +0.45 | +0.38 | +0.72 | +0.56 | +0.63 | +0.69 | +0.67 | +0.71 | +0.76 | +0.77 | +0.77 | +0.73 |
| GT | another input line, same slot: var2 and var4 | +0.50 | +0.47 | +0.63 | +0.51 | +0.57 | +0.70 | +0.74 | +0.71 | +0.72 | +0.75 | +0.76 | +0.75 |
| GT | another input line, same slot: var3 and var4 | +0.82 | +0.81 | +0.90 | +0.89 | +0.82 | +0.74 | +0.75 | +0.73 | +0.68 | +0.65 | +0.65 | +0.66 |
| LT | another input line, same slot | +0.31 | +0.27 | +0.51 | +0.47 | +0.59 | +0.72 | +0.75 | +0.81 | +0.85 | +0.85 | +0.87 | +0.86 |
| LT | the same input line, other slot | +0.84 | +0.80 | +0.67 | +0.75 | +0.75 | +0.36 | +0.43 | +0.37 | +0.25 | +0.18 | +0.13 | +0.13 |
| LT | another input line, other slot | +0.22 | +0.14 | +0.25 | +0.25 | +0.37 | +0.13 | +0.22 | +0.21 | +0.14 | +0.07 | +0.05 | +0.03 |
| LT | unused inputs: another line (ratio to the same unused line) | +0.28 | +0.21 | +0.44 | +0.40 | +0.35 | +0.35 | +0.43 | +0.55 | +0.63 | +0.64 | +0.67 | +0.61 |
| LT | cosine: a line as operand and the same line unused | +0.97 | +0.97 | +0.93 | +0.94 | +0.85 | +0.65 | +0.72 | +0.69 | +0.65 | +0.64 | +0.61 | +0.61 |
| LT | cosine: a line as operand and another line unused | +0.27 | +0.20 | +0.41 | +0.38 | +0.35 | +0.27 | +0.38 | +0.44 | +0.46 | +0.45 | +0.45 | +0.42 |
| LT | length of an unused line's effect over an operand's | +0.97 | +0.97 | +0.94 | +0.94 | +0.76 | +0.59 | +0.60 | +0.58 | +0.60 | +0.62 | +0.59 | +0.60 |
| LT | another input line, same slot: smallest and largest of the six pairs of lines | +0.06 to +0.79 | +0.01 to +0.79 | +0.33 to +0.90 | +0.23 to +0.87 | +0.48 to +0.80 | +0.60 to +0.90 | +0.66 to +0.92 | +0.73 to +0.94 | +0.76 to +0.97 | +0.77 to +0.98 | +0.78 to +1.00 | +0.77 to +1.00 |
| LT | another input line, same slot: var1 and var2 | +0.06 | +0.01 | +0.54 | +0.23 | +0.51 | +0.66 | +0.70 | +0.80 | +0.86 | +0.85 | +0.90 | +0.91 |
| LT | another input line, same slot: var1 and var3 | +0.20 | +0.24 | +0.49 | +0.62 | +0.71 | +0.76 | +0.81 | +0.86 | +0.87 | +0.88 | +0.87 | +0.84 |
| LT | another input line, same slot: var1 and var4 | +0.11 | +0.03 | +0.33 | +0.40 | +0.48 | +0.60 | +0.66 | +0.73 | +0.76 | +0.77 | +0.78 | +0.77 |
| LT | another input line, same slot: var2 and var3 | +0.35 | +0.23 | +0.65 | +0.44 | +0.58 | +0.72 | +0.72 | +0.79 | +0.83 | +0.85 | +0.86 | +0.81 |
| LT | another input line, same slot: var2 and var4 | +0.44 | +0.39 | +0.60 | +0.45 | +0.54 | +0.70 | +0.73 | +0.77 | +0.81 | +0.83 | +0.86 | +0.83 |
| LT | another input line, same slot: var3 and var4 | +0.79 | +0.79 | +0.90 | +0.87 | +0.80 | +0.90 | +0.92 | +0.94 | +0.97 | +0.98 | +1.00 | +1.00 |

### Pretrained LM: the effect of each input line's value at the last prompt token (lm_operands_coder3b_asym_shots11.json; Qwen2.5-Coder-3B-Instruct; 384 prompts)

For every gate line 'G, var_i, var_j' and each of its operands: the difference between the mean activations with that operand 1 and 0, taken where the answer cannot change. Then the mean inner product of two such effects from different gate lines (so from different prompts), as a ratio to the mean inner product of two effects of the same input line in the same operand slot. 1: the two effects are the same vector; 0: orthogonal; negative: opposed.

| gate | effects compared | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L32 | L34 | L35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| GT | another input line, same slot | +0.04 | +0.06 | +0.29 | +0.36 | +0.39 | +0.55 | +0.57 | +0.61 | +0.63 | +0.64 | +0.68 | +0.71 |
| GT | the same input line, other slot | +0.91 | +0.91 | +0.82 | +0.76 | +0.74 | +0.43 | +0.44 | +0.32 | +0.13 | +0.07 | +0.00 | -0.02 |
| GT | another input line, other slot | -0.00 | +0.04 | +0.13 | +0.14 | +0.15 | +0.07 | +0.09 | +0.04 | -0.08 | -0.12 | -0.15 | -0.17 |
| GT | unused inputs: another line (ratio to the same unused line) | +0.01 | +0.02 | +0.18 | +0.24 | +0.18 | +0.27 | +0.31 | +0.36 | +0.39 | +0.42 | +0.42 | +0.36 |
| GT | cosine: a line as operand and the same line unused | +0.99 | +0.99 | +0.97 | +0.94 | +0.92 | +0.79 | +0.80 | +0.76 | +0.70 | +0.68 | +0.65 | +0.64 |
| GT | cosine: a line as operand and another line unused | +0.01 | +0.03 | +0.19 | +0.24 | +0.21 | +0.25 | +0.29 | +0.32 | +0.30 | +0.30 | +0.31 | +0.29 |
| GT | length of an unused line's effect over an operand's | +0.99 | +1.02 | +0.99 | +0.96 | +0.91 | +0.75 | +0.76 | +0.69 | +0.64 | +0.65 | +0.63 | +0.66 |
| GT | another input line, same slot: smallest and largest of the six pairs of lines | -0.48 to +0.57 | -0.58 to +0.76 | -0.32 to +0.93 | +0.09 to +0.71 | +0.19 to +0.69 | +0.41 to +0.74 | +0.49 to +0.75 | +0.54 to +0.76 | +0.54 to +0.76 | +0.55 to +0.80 | +0.60 to +0.84 | +0.64 to +0.86 |
| GT | another input line, same slot: var1 and var2 | +0.57 | +0.76 | +0.93 | +0.71 | +0.69 | +0.68 | +0.57 | +0.59 | +0.60 | +0.59 | +0.63 | +0.65 |
| GT | another input line, same slot: var1 and var3 | -0.48 | -0.58 | -0.32 | +0.09 | +0.21 | +0.41 | +0.49 | +0.55 | +0.54 | +0.55 | +0.60 | +0.65 |
| GT | another input line, same slot: var1 and var4 | -0.07 | +0.10 | +0.43 | +0.56 | +0.57 | +0.58 | +0.54 | +0.54 | +0.56 | +0.56 | +0.60 | +0.64 |
| GT | another input line, same slot: var2 and var3 | -0.09 | -0.23 | -0.09 | +0.19 | +0.19 | +0.48 | +0.59 | +0.67 | +0.76 | +0.80 | +0.84 | +0.86 |
| GT | another input line, same slot: var2 and var4 | -0.10 | +0.03 | +0.44 | +0.21 | +0.20 | +0.46 | +0.51 | +0.57 | +0.60 | +0.61 | +0.64 | +0.67 |
| GT | another input line, same slot: var3 and var4 | +0.39 | +0.24 | +0.51 | +0.44 | +0.60 | +0.74 | +0.75 | +0.76 | +0.76 | +0.79 | +0.81 | +0.84 |
| LT | another input line, same slot | +0.04 | +0.07 | +0.31 | +0.31 | +0.34 | +0.45 | +0.54 | +0.58 | +0.58 | +0.56 | +0.57 | +0.53 |
| LT | the same input line, other slot | +0.91 | +0.92 | +0.80 | +0.78 | +0.78 | +0.58 | +0.61 | +0.60 | +0.51 | +0.47 | +0.43 | +0.45 |
| LT | another input line, other slot | +0.01 | +0.05 | +0.16 | +0.12 | +0.15 | +0.09 | +0.19 | +0.23 | +0.16 | +0.13 | +0.13 | +0.17 |
| LT | unused inputs: another line (ratio to the same unused line) | +0.01 | +0.04 | +0.23 | +0.23 | +0.21 | +0.23 | +0.31 | +0.38 | +0.46 | +0.47 | +0.50 | +0.40 |
| LT | cosine: a line as operand and the same line unused | +0.98 | +0.99 | +0.96 | +0.95 | +0.92 | +0.78 | +0.81 | +0.76 | +0.70 | +0.67 | +0.64 | +0.65 |
| LT | cosine: a line as operand and another line unused | +0.02 | +0.05 | +0.23 | +0.22 | +0.21 | +0.20 | +0.29 | +0.31 | +0.31 | +0.29 | +0.29 | +0.25 |
| LT | length of an unused line's effect over an operand's | +0.99 | +1.02 | +0.96 | +0.94 | +0.89 | +0.73 | +0.74 | +0.67 | +0.67 | +0.69 | +0.66 | +0.65 |
| LT | another input line, same slot: smallest and largest of the six pairs of lines | -0.43 to +0.56 | -0.53 to +0.75 | -0.26 to +0.91 | +0.06 to +0.64 | +0.07 to +0.67 | +0.21 to +0.70 | +0.38 to +0.79 | +0.41 to +0.86 | +0.36 to +0.87 | +0.32 to +0.89 | +0.27 to +0.90 | +0.18 to +0.86 |
| LT | another input line, same slot: var1 and var2 | +0.56 | +0.75 | +0.91 | +0.64 | +0.67 | +0.56 | +0.51 | +0.52 | +0.52 | +0.48 | +0.50 | +0.39 |
| LT | another input line, same slot: var1 and var3 | -0.43 | -0.53 | -0.26 | +0.06 | +0.11 | +0.21 | +0.38 | +0.41 | +0.36 | +0.32 | +0.28 | +0.24 |
| LT | another input line, same slot: var1 and var4 | -0.06 | +0.11 | +0.45 | +0.49 | +0.50 | +0.44 | +0.46 | +0.42 | +0.39 | +0.32 | +0.27 | +0.18 |
| LT | another input line, same slot: var2 and var3 | -0.03 | -0.19 | -0.07 | +0.12 | +0.07 | +0.43 | +0.60 | +0.65 | +0.71 | +0.75 | +0.81 | +0.86 |
| LT | another input line, same slot: var2 and var4 | -0.19 | -0.07 | +0.45 | +0.20 | +0.30 | +0.45 | +0.56 | +0.61 | +0.63 | +0.62 | +0.66 | +0.63 |
| LT | another input line, same slot: var3 and var4 | +0.34 | +0.21 | +0.52 | +0.47 | +0.51 | +0.70 | +0.79 | +0.86 | +0.87 | +0.89 | +0.90 | +0.81 |

### Pretrained LM: the effect of each input line's value at the last prompt token (lm_operands_phi4mini_allcells.json; Phi-4-mini-instruct; 576 prompts)

For every gate line 'G, var_i, var_j' and each of its operands: the difference between the mean activations with that operand 1 and 0, taken where the answer cannot change. Then the mean inner product of two such effects from different gate lines (so from different prompts), as a ratio to the mean inner product of two effects of the same input line in the same operand slot. 1: the two effects are the same vector; 0: orthogonal; negative: opposed.

| gate | effects compared | L8 | L12 | L16 | L20 | L22 | L24 | L26 | L28 | L30 | L31 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| AND | another input line, same slot | +0.51 | +0.76 | +0.82 | +0.88 | +0.88 | +0.88 | +0.89 | +0.88 | +0.89 | +0.90 |
| AND | the same input line, other slot | +1.07 | +0.99 | +0.96 | +1.01 | +1.00 | +1.00 | +1.01 | +1.01 | +1.01 | +1.01 |
| AND | another input line, other slot | +0.48 | +0.72 | +0.76 | +0.85 | +0.86 | +0.86 | +0.86 | +0.86 | +0.86 | +0.86 |
| AND | unused inputs: another line (ratio to the same unused line) | +0.49 | +0.61 | +0.40 | +0.46 | +0.45 | +0.44 | +0.42 | +0.41 | +0.41 | +0.46 |
| AND | cosine: a line as operand and the same line unused | +0.96 | +0.83 | +0.47 | +0.44 | +0.45 | +0.44 | +0.38 | +0.34 | +0.36 | +0.36 |
| AND | cosine: a line as operand and another line unused | +0.45 | +0.56 | +0.20 | +0.24 | +0.25 | +0.25 | +0.18 | +0.15 | +0.17 | +0.19 |
| AND | length of an unused line's effect over an operand's | +0.97 | +0.75 | +0.44 | +0.36 | +0.36 | +0.36 | +0.36 | +0.36 | +0.35 | +0.35 |
| AND | another input line, same slot: smallest and largest of the six pairs of lines | +0.24 to +0.89 | +0.63 to +0.91 | +0.66 to +0.91 | +0.80 to +0.94 | +0.83 to +0.93 | +0.83 to +0.93 | +0.82 to +0.95 | +0.81 to +0.94 | +0.83 to +0.96 | +0.84 to +0.97 |
| AND | another input line, same slot: var1 and var2 | +0.30 | +0.73 | +0.86 | +0.93 | +0.93 | +0.93 | +0.95 | +0.94 | +0.96 | +0.97 |
| AND | another input line, same slot: var1 and var3 | +0.38 | +0.73 | +0.81 | +0.81 | +0.83 | +0.83 | +0.82 | +0.81 | +0.83 | +0.84 |
| AND | another input line, same slot: var1 and var4 | +0.24 | +0.63 | +0.66 | +0.80 | +0.84 | +0.84 | +0.84 | +0.83 | +0.85 | +0.88 |
| AND | another input line, same slot: var2 and var3 | +0.89 | +0.91 | +0.91 | +0.91 | +0.91 | +0.91 | +0.89 | +0.89 | +0.88 | +0.91 |
| AND | another input line, same slot: var2 and var4 | +0.74 | +0.80 | +0.80 | +0.91 | +0.90 | +0.90 | +0.89 | +0.88 | +0.87 | +0.88 |
| AND | another input line, same slot: var3 and var4 | +0.84 | +0.86 | +0.89 | +0.94 | +0.93 | +0.93 | +0.94 | +0.94 | +0.95 | +0.93 |
| OR | another input line, same slot | +0.63 | +0.77 | +0.70 | +0.87 | +0.89 | +0.89 | +0.90 | +0.90 | +0.90 | +0.92 |
| OR | the same input line, other slot | +1.05 | +1.00 | +0.95 | +1.00 | +1.00 | +1.01 | +1.01 | +1.01 | +1.03 | +1.04 |
| OR | another input line, other slot | +0.62 | +0.72 | +0.65 | +0.84 | +0.86 | +0.87 | +0.88 | +0.87 | +0.86 | +0.88 |
| OR | unused inputs: another line (ratio to the same unused line) | +0.53 | +0.64 | +0.41 | +0.67 | +0.71 | +0.72 | +0.74 | +0.73 | +0.74 | +0.74 |
| OR | cosine: a line as operand and the same line unused | +0.96 | +0.88 | +0.67 | +0.74 | +0.72 | +0.71 | +0.72 | +0.70 | +0.66 | +0.67 |
| OR | cosine: a line as operand and another line unused | +0.54 | +0.61 | +0.34 | +0.58 | +0.59 | +0.59 | +0.61 | +0.59 | +0.55 | +0.55 |
| OR | length of an unused line's effect over an operand's | +0.93 | +0.83 | +0.49 | +0.45 | +0.46 | +0.44 | +0.44 | +0.43 | +0.45 | +0.44 |
| OR | another input line, same slot: smallest and largest of the six pairs of lines | +0.47 to +0.82 | +0.70 to +0.85 | +0.56 to +0.78 | +0.76 to +0.93 | +0.79 to +0.95 | +0.80 to +0.95 | +0.81 to +0.96 | +0.80 to +0.96 | +0.78 to +0.96 | +0.82 to +0.98 |
| OR | another input line, same slot: var1 and var2 | +0.47 | +0.77 | +0.75 | +0.90 | +0.91 | +0.92 | +0.93 | +0.93 | +0.95 | +0.98 |
| OR | another input line, same slot: var1 and var3 | +0.63 | +0.75 | +0.71 | +0.87 | +0.89 | +0.89 | +0.89 | +0.89 | +0.88 | +0.90 |
| OR | another input line, same slot: var1 and var4 | +0.58 | +0.70 | +0.56 | +0.76 | +0.79 | +0.80 | +0.81 | +0.80 | +0.78 | +0.82 |
| OR | another input line, same slot: var2 and var3 | +0.70 | +0.79 | +0.76 | +0.93 | +0.95 | +0.95 | +0.96 | +0.96 | +0.95 | +0.97 |
| OR | another input line, same slot: var2 and var4 | +0.72 | +0.80 | +0.66 | +0.85 | +0.87 | +0.88 | +0.89 | +0.89 | +0.87 | +0.89 |
| OR | another input line, same slot: var3 and var4 | +0.82 | +0.85 | +0.78 | +0.91 | +0.94 | +0.95 | +0.96 | +0.96 | +0.96 | +0.96 |
| XOR | another input line, same slot | +0.52 | +0.70 | +0.74 | +0.86 | +0.89 | +0.87 | +0.87 | +0.87 | +0.86 | +0.87 |
| XOR | the same input line, other slot | +1.00 | +0.96 | +0.90 | +0.97 | +0.98 | +0.98 | +0.98 | +0.98 | +0.98 | +0.99 |
| XOR | another input line, other slot | +0.51 | +0.68 | +0.67 | +0.83 | +0.86 | +0.85 | +0.84 | +0.84 | +0.84 | +0.85 |
| XOR | unused inputs: another line (ratio to the same unused line) | +0.51 | +0.63 | +0.56 | +0.76 | +0.79 | +0.79 | +0.79 | +0.78 | +0.78 | +0.82 |
| XOR | cosine: a line as operand and the same line unused | +1.00 | +0.92 | +0.75 | +0.86 | +0.88 | +0.87 | +0.86 | +0.85 | +0.85 | +0.89 |
| XOR | cosine: a line as operand and another line unused | +0.51 | +0.62 | +0.51 | +0.73 | +0.77 | +0.76 | +0.75 | +0.74 | +0.74 | +0.77 |
| XOR | length of an unused line's effect over an operand's | +0.99 | +0.87 | +0.61 | +0.56 | +0.54 | +0.53 | +0.53 | +0.53 | +0.56 | +0.64 |
| XOR | another input line, same slot: smallest and largest of the six pairs of lines | +0.30 to +0.80 | +0.63 to +0.81 | +0.59 to +0.86 | +0.76 to +0.93 | +0.80 to +0.95 | +0.77 to +0.95 | +0.77 to +0.94 | +0.77 to +0.94 | +0.76 to +0.94 | +0.76 to +0.94 |
| XOR | another input line, same slot: var1 and var2 | +0.30 | +0.65 | +0.72 | +0.86 | +0.87 | +0.88 | +0.88 | +0.88 | +0.87 | +0.87 |
| XOR | another input line, same slot: var1 and var3 | +0.45 | +0.68 | +0.73 | +0.84 | +0.88 | +0.86 | +0.86 | +0.85 | +0.85 | +0.82 |
| XOR | another input line, same slot: var1 and var4 | +0.37 | +0.63 | +0.59 | +0.76 | +0.80 | +0.77 | +0.77 | +0.77 | +0.76 | +0.76 |
| XOR | another input line, same slot: var2 and var3 | +0.76 | +0.78 | +0.83 | +0.91 | +0.93 | +0.92 | +0.92 | +0.91 | +0.91 | +0.92 |
| XOR | another input line, same slot: var2 and var4 | +0.71 | +0.75 | +0.73 | +0.85 | +0.89 | +0.87 | +0.87 | +0.87 | +0.86 | +0.88 |
| XOR | another input line, same slot: var3 and var4 | +0.80 | +0.81 | +0.86 | +0.93 | +0.95 | +0.95 | +0.94 | +0.94 | +0.94 | +0.94 |

### Pretrained LM: ranges over every stored layer (lm_anova_coder3b_allcells.json, lm_operands_coder3b_allcells.json)

The tables above print selected layers. For the quantities that the report quotes as a range over layers, this table gives the smallest and the largest value over every stored layer of the range and over the three gates, with the gate and layer where it occurs.

| quantity | layers | smallest to largest |
|---|---|---|
| share of the variance: first operand alone | 8 to 20 | 0.17 (OR, L11) to 0.19 (XOR, L18) |
| share of the variance: second operand alone | 8 to 20 | 0.17 (OR, L11) to 0.19 (OR, L19) |
| share of the variance: one unused input alone (half of the two) | 8 to 20 | 0.17 (OR, L11) to 0.19 (XOR, L18) |
| share of the variance: the six pairs of inputs together | 8 to 20 | 0.20 (XOR, L18) to 0.28 (OR, L11) |
| cosine of one input's term between gate lines with other operands | 8 to 20 | 0.96 (AND, L20) to 0.99 (OR, L8) |
| cosine of one pair's term where it is the operand pair of neither line | 8 to 20 | 0.94 (XOR, L13) to 0.97 (OR, L8) |
| own direction, the line is an operand | 8 to last | 0.71 (XOR, L18) to 0.91 (AND, L8) |
| own direction, the line is unused | 8 to last | 0.58 (AND, L30) to 0.92 (OR, L8) |
| probe for the parity of the two operands | 8 to last | 0.96 (OR, L25) to 1.00 (XOR, L35) |
| probe for the parity of another pair of inputs | 8 to last | 0.97 (AND, L33) to 1.00 (XOR, L23) |
| probe for the parity of all four inputs | 8 to last | 0.92 (AND, L31) to 1.00 (XOR, L22) |
| new assignment: probe for one input | 0 to last | 0.98 (AND, L35) to 1.00 (XOR, L32) |
| new assignment: probe for the parity of two inputs | 8 to 20 | 0.70 (XOR, L11) to 0.78 (XOR, L15) |
| new assignment: probe for the parity of two inputs | 24 to last | 0.56 (OR, L35) to 0.67 (AND, L24) |
| new assignment: probe for the parity of all four inputs | 8 to 20 | 0.00 (AND, L9) to 0.17 (XOR, L20) |
| effect of the same input line in the other slot (ratio to the same slot) | every stored layer from 8 | 0.96 (XOR, L26) to 1.14 (OR, L14) |
| effect of another input line in the same slot (pooled over the pairs of lines) | 16 and 20 | 0.47 (AND, L20) to 0.57 (OR, L16) |
| first operand's value read along the role direction (class means over all lines), last prompt token, all gates | 8 to last | 0.64 (L19) to 0.75 (L29) |
| cosine between the role directions of the first and the second operand, last prompt token | 8 to 28 | 0.95 (OR, L27) to 1.00 (AND, L18) |
| cosine between the role directions of the first and the second operand, last prompt token | 8 to 32 | 0.92 (XOR, L32) to 1.00 (AND, L18) |
| cosine between the direction of the operand's own line and the role direction, last prompt token | 8 to 28 | 0.57 (AND, L8) to 0.91 (AND, L27) |
| cosine between the direction of the operand's own line and the role direction, last prompt token | 8 to 32 | 0.57 (AND, L8) to 0.92 (AND, L32) |
| cosine between the direction of the two unread lines and the role direction, last prompt token | 8 to 28 | 0.73 (AND, L8) to 0.96 (AND, L27) |
| cosine between the direction of the two unread lines and the role direction, last prompt token | 8 to 32 | 0.73 (AND, L8) to 0.96 (AND, L32) |
| cosine between the role direction of the first operand and the direction of an unused input, last prompt token | 8 to 28 | 0.60 (OR, L28) to 0.93 (XOR, L18) |
| cosine between the role direction of the first operand and the direction of an unused input, last prompt token | 8 to 32 | 0.60 (OR, L28) to 0.93 (XOR, L18) |

### Pretrained LM: ranges over every stored layer (lm_anova_coder3b_allcells_shots8.json, lm_operands_coder3b_allcells_shots8.json)

The tables above print selected layers. For the quantities that the report quotes as a range over layers, this table gives the smallest and the largest value over every stored layer of the range and over the three gates, with the gate and layer where it occurs.

| quantity | layers | smallest to largest |
|---|---|---|
| share of the variance: first operand alone | 8 to 20 | 0.14 (OR, L20) to 0.15 (AND, L9) |
| share of the variance: second operand alone | 8 to 20 | 0.14 (OR, L15) to 0.16 (AND, L19) |
| share of the variance: one unused input alone (half of the two) | 8 to 20 | 0.14 (OR, L20) to 0.16 (AND, L9) |
| share of the variance: the six pairs of inputs together | 8 to 20 | 0.30 (AND, L9) to 0.39 (XOR, L15) |
| cosine of one input's term between gate lines with other operands | 8 to 20 | 0.93 (AND, L20) to 0.97 (XOR, L16) |
| cosine of one pair's term where it is the operand pair of neither line | 8 to 20 | 0.91 (AND, L14) to 0.96 (XOR, L8) |
| own direction, the line is an operand | 8 to last | 0.68 (AND, L17) to 0.90 (AND, L8) |
| own direction, the line is unused | 8 to last | 0.58 (AND, L31) to 0.90 (OR, L8) |
| probe for the parity of the two operands | 8 to last | 0.97 (OR, L18) to 1.00 (XOR, L35) |
| probe for the parity of another pair of inputs | 8 to last | 0.98 (OR, L26) to 1.00 (XOR, L19) |
| probe for the parity of all four inputs | 8 to last | 0.93 (XOR, L9) to 1.00 (XOR, L26) |
| new assignment: probe for one input | 0 to last | 0.98 (AND, L27) to 1.00 (XOR, L31) |
| new assignment: probe for the parity of two inputs | 8 to 20 | 0.68 (XOR, L20) to 0.89 (AND, L15) |
| new assignment: probe for the parity of two inputs | 24 to last | 0.58 (XOR, L33) to 0.70 (AND, L25) |
| new assignment: probe for the parity of all four inputs | 8 to 20 | 0.26 (XOR, L10) to 0.69 (OR, L16) |
| effect of the same input line in the other slot (ratio to the same slot) | every stored layer from 8 | 0.97 (XOR, L24) to 1.11 (OR, L10) |
| effect of another input line in the same slot (pooled over the pairs of lines) | 16 and 20 | 0.52 (XOR, L20) to 0.68 (AND, L16) |

### Pretrained LM: edits at the answer tokens, one-gate circuits (lm_operands_coder3b_allcells.json; 576 distinct prompts; test prompts, answered correctly with a nonzero logit difference: AND 64, OR 64, XOR 150)

accuracy by gate type (a tie counts one half): AND 0.94, OR 0.94, XOR 0.80; ties 6; mean |logit difference|: AND 2.57, OR 2.09, XOR 1.04

Control: the held edit with a step of zero changes no logit difference by more than 0.125; held from layer 0 it changes 2 of the 278 logit differences and the sign of 0; held from layer 24 it changes 2 of the 278 logit differences and the sign of 0

Held from a starting layer to the last layer, AND: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 0) | cell x=1, y=0 (answer 0) | cell x=1, y=1 (answer 1) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | 0.67 (29) | 0.00 (35) | 0.00 (17; should stay; shift +1.45) | 0.14 (11; should change; shift +1.85) | 0.00 (18; should stay; shift -1.78) | 1.00 (18; should change; shift -2.66) |
| first operand (class means over all lines) | from layer 24 | 0.66 (29) | 0.01 (35) | 0.03 (17; should stay; shift +1.41) | 0.09 (11; should change; shift +1.83) | 0.00 (18; should stay; shift -1.83) | 1.00 (18; should change; shift -2.79) |
| first operand (class means over all lines) | from layer 28 | 0.40 (29) | 0.00 (35) | 0.00 (17; should stay; shift +1.57) | 0.00 (11; should change; shift +1.35) | 0.00 (18; should stay; shift -1.74) | 0.64 (18; should change; shift -1.64) |
| second operand | from layer 0 | 0.68 (36) | 0.02 (28) | 0.03 (17; should stay; shift +1.51) | 0.00 (11; should stay; shift -1.55) | 0.39 (18; should change; shift +1.95) | 0.97 (18; should change; shift -2.69) |
| second operand | from layer 24 | 0.69 (36) | 0.02 (28) | 0.03 (17; should stay; shift +1.48) | 0.00 (11; should stay; shift -1.55) | 0.39 (18; should change; shift +1.93) | 1.00 (18; should change; shift -2.92) |
| second operand | from layer 28 | 0.39 (36) | 0.00 (28) | 0.00 (17; should stay; shift +1.55) | 0.00 (11; should stay; shift -1.58) | 0.31 (18; should change; shift +1.40) | 0.47 (18; should change; shift -1.32) |
| the answer | from layer 0 | 0.70 (64) | – | 0.18 (17; should change; shift +3.56) | 0.91 (11; should change; shift +3.53) | 0.78 (18; should change; shift +3.78) | 1.00 (18; should change; shift -4.15) |
| the answer | from layer 24 | 0.67 (64) | – | 0.18 (17; should change; shift +3.60) | 0.82 (11; should change; shift +3.55) | 0.72 (18; should change; shift +3.84) | 1.00 (18; should change; shift -4.23) |
| the answer | from layer 28 | 0.86 (64) | – | 0.53 (17; should change; shift +4.05) | 1.00 (11; should change; shift +3.42) | 0.94 (18; should change; shift +3.69) | 1.00 (18; should change; shift -4.00) |
| first operand, from other gate lines that use the same input line | from layer 0 | 0.55 (29) | 0.00 (35) | 0.00 (17; should stay; shift +1.57) | 0.18 (11; should change; shift +1.78) | 0.00 (18; should stay; shift -1.87) | 0.78 (18; should change; shift -2.47) |
| first operand, from other gate lines that use the same input line | from layer 24 | 0.52 (29) | 0.00 (35) | 0.00 (17; should stay; shift +1.51) | 0.09 (11; should change; shift +1.77) | 0.00 (18; should stay; shift -1.93) | 0.78 (18; should change; shift -2.62) |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | 0.60 (29) | 0.03 (35) | 0.06 (17; should stay; shift +1.46) | 0.23 (11; should change; shift +1.90) | 0.00 (18; should stay; shift -1.62) | 0.83 (18; should change; shift -2.41) |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | 0.71 (29) | 0.03 (35) | 0.06 (17; should stay; shift +1.46) | 0.27 (11; should change; shift +1.97) | 0.00 (18; should stay; shift -1.72) | 0.97 (18; should change; shift -2.69) |
| an unused input, by its own class gap | from layer 0 | – | 0.05 (64) | 0.00 (17; should stay; shift -0.08) | 0.00 (11; should stay; shift +0.23) | 0.03 (18; should stay; shift -0.14) | 0.14 (18; should stay; shift -0.29) |
| an unused input, by its own class gap | from layer 24 | – | 0.05 (64) | 0.00 (17; should stay; shift -0.04) | 0.00 (11; should stay; shift +0.22) | 0.00 (18; should stay; shift -0.15) | 0.17 (18; should stay; shift -0.32) |
| random direction, first operand's step | from layer 0 | 0.03 (29) | 0.00 (35) | 0.00 (17; should stay; shift +0.07) | 0.00 (11; should change; shift -0.01) | 0.00 (18; should stay; shift +0.06) | 0.06 (18; should change; shift -0.12) |
| random direction, first operand's step | from layer 24 | 0.03 (29) | 0.00 (35) | 0.00 (17; should stay; shift +0.10) | 0.00 (11; should change; shift +0.03) | 0.00 (18; should stay; shift -0.04) | 0.06 (18; should change; shift -0.09) |

Held from a starting layer to the last layer, OR: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 1) | cell x=1, y=0 (answer 1) | cell x=1, y=1 (answer 1) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | 0.64 (36) | 0.02 (28) | 0.76 (17; should change; shift +3.01) | 0.00 (14; should stay; shift +1.29) | 0.53 (19; should change; shift -1.93) | 0.04 (14; should stay; shift -1.00) |
| first operand (class means over all lines) | from layer 24 | 0.69 (36) | 0.02 (28) | 0.91 (17; should change; shift +3.18) | 0.00 (14; should stay; shift +1.26) | 0.50 (19; should change; shift -1.89) | 0.04 (14; should stay; shift -0.99) |
| first operand (class means over all lines) | from layer 28 | 0.19 (36) | 0.00 (28) | 0.26 (17; should change; shift +1.47) | 0.00 (14; should stay; shift +1.21) | 0.13 (19; should change; shift -1.38) | 0.00 (14; should stay; shift -1.07) |
| second operand | from layer 0 | 0.55 (31) | 0.00 (33) | 0.65 (17; should change; shift +2.08) | 0.43 (14; should change; shift -1.47) | 0.00 (19; should stay; shift +0.90) | 0.00 (14; should stay; shift -0.73) |
| second operand | from layer 24 | 0.58 (31) | 0.00 (33) | 0.71 (17; should change; shift +2.25) | 0.43 (14; should change; shift -1.41) | 0.00 (19; should stay; shift +0.84) | 0.00 (14; should stay; shift -0.65) |
| second operand | from layer 28 | 0.19 (31) | 0.00 (33) | 0.12 (17; should change; shift +0.98) | 0.29 (14; should change; shift -0.96) | 0.00 (19; should stay; shift +0.76) | 0.00 (14; should stay; shift -0.71) |
| the answer | from layer 0 | 0.77 (64) | – | 1.00 (17; should change; shift +3.42) | 0.86 (14; should change; shift -3.21) | 0.71 (19; should change; shift -3.29) | 0.46 (14; should change; shift -2.76) |
| the answer | from layer 24 | 0.78 (64) | – | 1.00 (17; should change; shift +3.53) | 0.86 (14; should change; shift -3.34) | 0.74 (19; should change; shift -3.41) | 0.50 (14; should change; shift -2.82) |
| the answer | from layer 28 | 0.97 (64) | – | 1.00 (17; should change; shift +3.53) | 0.89 (14; should change; shift -3.24) | 0.97 (19; should change; shift -3.48) | 1.00 (14; should change; shift -3.38) |
| first operand, from other gate lines that use the same input line | from layer 0 | 0.50 (36) | 0.00 (28) | 0.76 (17; should change; shift +2.35) | 0.00 (14; should stay; shift +1.21) | 0.26 (19; should change; shift -1.48) | 0.00 (14; should stay; shift -0.84) |
| first operand, from other gate lines that use the same input line | from layer 24 | 0.51 (36) | 0.00 (28) | 0.79 (17; should change; shift +2.63) | 0.00 (14; should stay; shift +1.20) | 0.26 (19; should change; shift -1.45) | 0.00 (14; should stay; shift -0.77) |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | 0.51 (36) | 0.00 (28) | 0.68 (17; should change; shift +2.28) | 0.00 (14; should stay; shift +1.01) | 0.37 (19; should change; shift -1.84) | 0.00 (14; should stay; shift -0.92) |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | 0.57 (36) | 0.00 (28) | 0.76 (17; should change; shift +2.50) | 0.00 (14; should stay; shift +1.01) | 0.39 (19; should change; shift -1.79) | 0.00 (14; should stay; shift -0.88) |
| an unused input, by its own class gap | from layer 0 | – | 0.02 (64) | 0.00 (17; should stay; shift +0.12) | 0.11 (14; should stay; shift -0.27) | 0.00 (19; should stay; shift +0.11) | 0.00 (14; should stay; shift +0.22) |
| an unused input, by its own class gap | from layer 24 | – | 0.01 (64) | 0.00 (17; should stay; shift +0.10) | 0.04 (14; should stay; shift -0.20) | 0.00 (19; should stay; shift +0.09) | 0.00 (14; should stay; shift +0.19) |
| random direction, first operand's step | from layer 0 | 0.03 (36) | 0.00 (28) | 0.00 (17; should change; shift +0.10) | 0.00 (14; should stay; shift -0.04) | 0.05 (19; should change; shift -0.01) | 0.00 (14; should stay; shift -0.15) |
| random direction, first operand's step | from layer 24 | 0.04 (36) | 0.00 (28) | 0.00 (17; should change; shift +0.14) | 0.00 (14; should stay; shift -0.07) | 0.08 (19; should change; shift -0.06) | 0.00 (14; should stay; shift -0.09) |

Held from a starting layer to the last layer, XOR: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 1) | cell x=1, y=0 (answer 1) | cell x=1, y=1 (answer 0) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | 0.47 (150) | – | 0.73 (33; should change; shift +1.61) | 0.38 (45; should change; shift -0.65) | 0.10 (43; should change; shift -0.48) | 0.86 (29; should change; shift +1.81) |
| first operand (class means over all lines) | from layer 24 | 0.46 (150) | – | 0.74 (33; should change; shift +1.69) | 0.40 (45; should change; shift -0.59) | 0.10 (43; should change; shift -0.48) | 0.76 (29; should change; shift +1.63) |
| first operand (class means over all lines) | from layer 28 | 0.21 (150) | – | 0.52 (33; should change; shift +1.11) | 0.12 (45; should change; shift -0.27) | 0.06 (43; should change; shift -0.44) | 0.24 (29; should change; shift +0.63) |
| second operand | from layer 0 | 0.41 (150) | – | 0.52 (33; should change; shift +1.25) | 0.26 (45; should change; shift -0.33) | 0.22 (43; should change; shift -0.70) | 0.81 (29; should change; shift +1.60) |
| second operand | from layer 24 | 0.41 (150) | – | 0.56 (33; should change; shift +1.36) | 0.26 (45; should change; shift -0.36) | 0.24 (43; should change; shift -0.66) | 0.71 (29; should change; shift +1.47) |
| second operand | from layer 28 | 0.23 (150) | – | 0.29 (33; should change; shift +0.83) | 0.26 (45; should change; shift -0.28) | 0.08 (43; should change; shift -0.46) | 0.33 (29; should change; shift +0.71) |
| the answer | from layer 0 | 0.57 (150) | – | 0.55 (33; should change; shift +1.47) | 0.72 (45; should change; shift -1.17) | 0.38 (43; should change; shift -1.12) | 0.64 (29; should change; shift +1.22) |
| the answer | from layer 24 | 0.62 (150) | – | 0.53 (33; should change; shift +1.52) | 0.79 (45; should change; shift -1.26) | 0.47 (43; should change; shift -1.23) | 0.69 (29; should change; shift +1.31) |
| the answer | from layer 28 | 0.60 (150) | – | 0.52 (33; should change; shift +1.48) | 0.77 (45; should change; shift -1.24) | 0.45 (43; should change; shift -1.19) | 0.67 (29; should change; shift +1.28) |
| first operand, from other gate lines that use the same input line | from layer 0 | 0.36 (150) | – | 0.58 (33; should change; shift +1.27) | 0.23 (45; should change; shift -0.47) | 0.12 (43; should change; shift -0.33) | 0.69 (29; should change; shift +1.55) |
| first operand, from other gate lines that use the same input line | from layer 24 | 0.38 (150) | – | 0.61 (33; should change; shift +1.41) | 0.29 (45; should change; shift -0.47) | 0.10 (43; should change; shift -0.29) | 0.66 (29; should change; shift +1.42) |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | 0.39 (150) | – | 0.52 (33; should change; shift +1.31) | 0.31 (45; should change; shift -0.58) | 0.10 (43; should change; shift -0.31) | 0.79 (29; should change; shift +1.61) |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | 0.35 (150) | – | 0.53 (33; should change; shift +1.41) | 0.29 (45; should change; shift -0.52) | 0.09 (43; should change; shift -0.29) | 0.64 (29; should change; shift +1.48) |
| an unused input, by its own class gap | from layer 0 | – | 0.05 (150) | 0.11 (33; should stay; shift +0.22) | 0.03 (45; should stay; shift -0.02) | 0.01 (43; should stay; shift -0.05) | 0.05 (29; should stay; shift +0.14) |
| an unused input, by its own class gap | from layer 24 | – | 0.05 (150) | 0.11 (33; should stay; shift +0.25) | 0.04 (45; should stay; shift -0.03) | 0.00 (43; should stay; shift -0.05) | 0.05 (29; should stay; shift +0.06) |
| random direction, first operand's step | from layer 0 | 0.06 (150) | – | 0.06 (33; should change; shift +0.00) | 0.06 (45; should change; shift -0.08) | 0.00 (43; should change; shift -0.07) | 0.14 (29; should change; shift +0.18) |
| random direction, first operand's step | from layer 24 | 0.06 (150) | – | 0.09 (33; should change; shift +0.05) | 0.06 (45; should change; shift -0.12) | 0.00 (43; should change; shift -0.06) | 0.14 (29; should change; shift +0.13) |

Added at one layer, AND: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 0) | cell x=1, y=0 (answer 0) | cell x=1, y=1 (answer 1) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | layer 24 | 0.19 (29) | 0.00 (35) | 0.00 (17; should stay; shift +0.68) | 0.00 (11; should change; shift +1.01) | 0.00 (18; should stay; shift -0.94) | 0.31 (18; should change; shift -0.92) |
| second operand | layer 24 | 0.29 (36) | 0.00 (28) | 0.00 (17; should stay; shift +0.81) | 0.00 (11; should stay; shift -1.14) | 0.19 (18; should change; shift +1.06) | 0.39 (18; should change; shift -1.19) |
| the answer | layer 24 | 0.33 (64) | – | 0.00 (17; should change; shift +1.14) | 0.09 (11; should change; shift +1.56) | 0.36 (18; should change; shift +1.49) | 0.75 (18; should change; shift -2.10) |
| first operand, from other gate lines that use the same input line | layer 24 | 0.24 (29) | 0.00 (35) | 0.00 (17; should stay; shift +0.71) | 0.00 (11; should change; shift +1.00) | 0.00 (18; should stay; shift -1.18) | 0.39 (18; should change; shift -1.10) |
| the two input lines the prompt does not use, as operands of other gate lines | layer 24 | 0.21 (29) | 0.00 (35) | 0.00 (17; should stay; shift +0.74) | 0.00 (11; should change; shift +1.14) | 0.00 (18; should stay; shift -0.97) | 0.33 (18; should change; shift -1.01) |
| an unused input, by its own class gap | layer 24 | – | 0.02 (64) | 0.00 (17; should stay; shift -0.07) | 0.00 (11; should stay; shift +0.17) | 0.00 (18; should stay; shift -0.08) | 0.06 (18; should stay; shift -0.14) |
| random direction, first operand's step | layer 24 | 0.02 (29) | 0.00 (35) | 0.00 (17; should stay; shift +0.04) | 0.00 (11; should change; shift -0.01) | 0.00 (18; should stay; shift +0.04) | 0.03 (18; should change; shift -0.06) |

Added at one layer, OR: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 1) | cell x=1, y=0 (answer 1) | cell x=1, y=1 (answer 1) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | layer 24 | 0.22 (36) | 0.00 (28) | 0.35 (17; should change; shift +1.39) | 0.00 (14; should stay; shift +0.71) | 0.11 (19; should change; shift -0.92) | 0.00 (14; should stay; shift -0.54) |
| second operand | layer 24 | 0.23 (31) | 0.00 (33) | 0.18 (17; should change; shift +1.10) | 0.29 (14; should change; shift -0.83) | 0.00 (19; should stay; shift +0.48) | 0.00 (14; should stay; shift -0.43) |
| the answer | layer 24 | 0.40 (64) | – | 0.71 (17; should change; shift +2.12) | 0.50 (14; should change; shift -1.70) | 0.34 (19; should change; shift -1.61) | 0.00 (14; should change; shift -0.65) |
| first operand, from other gate lines that use the same input line | layer 24 | 0.15 (36) | 0.00 (28) | 0.21 (17; should change; shift +1.26) | 0.00 (14; should stay; shift +0.76) | 0.11 (19; should change; shift -0.76) | 0.00 (14; should stay; shift -0.44) |
| the two input lines the prompt does not use, as operands of other gate lines | layer 24 | 0.18 (36) | 0.00 (28) | 0.26 (17; should change; shift +1.21) | 0.00 (14; should stay; shift +0.61) | 0.11 (19; should change; shift -0.95) | 0.00 (14; should stay; shift -0.48) |
| an unused input, by its own class gap | layer 24 | – | 0.00 (64) | 0.00 (17; should stay; shift +0.05) | 0.00 (14; should stay; shift -0.15) | 0.00 (19; should stay; shift -0.01) | 0.00 (14; should stay; shift +0.01) |
| random direction, first operand's step | layer 24 | 0.00 (36) | 0.00 (28) | 0.00 (17; should change; shift -0.01) | 0.00 (14; should stay; shift -0.06) | 0.00 (19; should change; shift -0.01) | 0.00 (14; should stay; shift -0.05) |

Added at one layer, XOR: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 1) | cell x=1, y=0 (answer 1) | cell x=1, y=1 (answer 0) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | layer 24 | 0.12 (150) | – | 0.29 (33; should change; shift +0.78) | 0.08 (45; should change; shift -0.11) | 0.00 (43; should change; shift -0.07) | 0.16 (29; should change; shift +0.37) |
| second operand | layer 24 | 0.16 (150) | – | 0.29 (33; should change; shift +0.82) | 0.18 (45; should change; shift -0.13) | 0.03 (43; should change; shift -0.19) | 0.19 (29; should change; shift +0.42) |
| the answer | layer 24 | 0.07 (150) | – | 0.09 (33; should change; shift +0.27) | 0.12 (45; should change; shift -0.15) | 0.01 (43; should change; shift -0.11) | 0.03 (29; should change; shift +0.12) |
| first operand, from other gate lines that use the same input line | layer 24 | 0.12 (150) | – | 0.32 (33; should change; shift +0.81) | 0.08 (45; should change; shift -0.11) | 0.00 (43; should change; shift -0.02) | 0.16 (29; should change; shift +0.41) |
| the two input lines the prompt does not use, as operands of other gate lines | layer 24 | 0.12 (150) | – | 0.26 (33; should change; shift +0.80) | 0.08 (45; should change; shift -0.11) | 0.00 (43; should change; shift -0.07) | 0.21 (29; should change; shift +0.39) |
| an unused input, by its own class gap | layer 24 | – | 0.04 (150) | 0.11 (33; should stay; shift +0.20) | 0.04 (45; should stay; shift -0.01) | 0.00 (43; should stay; shift -0.03) | 0.02 (29; should stay; shift -0.03) |
| random direction, first operand's step | layer 24 | 0.03 (150) | – | 0.03 (33; should change; shift +0.01) | 0.03 (45; should change; shift -0.04) | 0.00 (43; should change; shift -0.03) | 0.05 (29; should change; shift +0.04) |

Cosine between the directions used for the edits, at the last prompt token (mean over test prompts)

| gate | directions | L8 | L16 | L20 | L24 | L26 | L28 | L32 |
|---|---|---|---|---|---|---|---|---|
| AND | first and second operand (class means over all lines) | +1.00 | +1.00 | +1.00 | +0.97 | +0.98 | +0.98 | +0.98 |
| AND | first operand and unused input | +0.64 | +0.84 | +0.87 | +0.82 | +0.84 | +0.75 | +0.84 |
| AND | first operand and the answer | +0.91 | +0.91 | +0.86 | +0.78 | +0.81 | +0.79 | +0.81 |
| AND | same line (other gate lines) and the other two lines | +0.11 | +0.65 | +0.54 | +0.70 | +0.76 | +0.81 | +0.85 |
| AND | same line and the class means over all lines | +0.57 | +0.84 | +0.80 | +0.86 | +0.88 | +0.90 | +0.92 |
| AND | other two lines as operands, and the unused-input direction | +0.51 | +0.79 | +0.78 | +0.76 | +0.79 | +0.72 | +0.79 |
| AND | same line and the answer | +0.55 | +0.76 | +0.67 | +0.68 | +0.71 | +0.69 | +0.71 |
| AND | other two lines and the answer | +0.68 | +0.84 | +0.78 | +0.74 | +0.77 | +0.73 | +0.74 |
| OR | first and second operand (class means over all lines) | +1.00 | +1.00 | +1.00 | +0.97 | +0.96 | +0.96 | +0.97 |
| OR | first operand and unused input | +0.80 | +0.87 | +0.82 | +0.69 | +0.74 | +0.60 | +0.67 |
| OR | first operand and the answer | +0.90 | +0.89 | +0.85 | +0.84 | +0.81 | +0.73 | +0.65 |
| OR | same line (other gate lines) and the other two lines | +0.32 | +0.63 | +0.63 | +0.72 | +0.74 | +0.77 | +0.81 |
| OR | same line and the class means over all lines | +0.65 | +0.81 | +0.81 | +0.85 | +0.85 | +0.87 | +0.90 |
| OR | other two lines as operands, and the unused-input direction | +0.66 | +0.80 | +0.75 | +0.68 | +0.71 | +0.61 | +0.65 |
| OR | same line and the answer | +0.56 | +0.71 | +0.69 | +0.71 | +0.68 | +0.60 | +0.53 |
| OR | other two lines and the answer | +0.73 | +0.81 | +0.78 | +0.79 | +0.75 | +0.67 | +0.59 |
| XOR | first and second operand (class means over all lines) | +1.00 | +1.00 | +1.00 | +0.97 | +0.96 | +0.96 | +0.92 |
| XOR | first operand and unused input | +0.76 | +0.89 | +0.90 | +0.87 | +0.87 | +0.74 | +0.70 |
| XOR | first operand and the answer | +0.06 | +0.46 | +0.36 | +0.19 | +0.29 | +0.18 | +0.17 |
| XOR | same line (other gate lines) and the other two lines | +0.29 | +0.68 | +0.62 | +0.71 | +0.70 | +0.78 | +0.71 |
| XOR | same line and the class means over all lines | +0.63 | +0.84 | +0.81 | +0.85 | +0.84 | +0.87 | +0.83 |
| XOR | other two lines as operands, and the unused-input direction | +0.69 | +0.87 | +0.85 | +0.83 | +0.84 | +0.76 | +0.72 |
| XOR | same line and the answer | -0.04 | +0.37 | +0.30 | +0.15 | +0.23 | +0.13 | +0.08 |
| XOR | other two lines and the answer | -0.01 | +0.41 | +0.33 | +0.17 | +0.26 | +0.15 | +0.09 |

Distance between the class means along each direction (the step of the edit), last prompt token

| direction | L8 | L16 | L20 | L24 | L26 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | 1.2 | 2.6 | 5.0 | 11.3 | 14.1 | 27.1 | 39.9 | 54.6 |
| second operand | 1.2 | 2.6 | 5.1 | 11.1 | 13.5 | 22.4 | 33.8 | 49.0 |
| an unused input, by its own class gap | 1.2 | 2.0 | 4.9 | 7.7 | 9.6 | 13.1 | 20.1 | 30.2 |
| the answer | 0.9 | 2.0 | 4.0 | 9.7 | 13.4 | 26.2 | 58.2 | 73.7 |
| first operand minus unused input | 0.8 | 1.3 | 2.5 | 6.7 | 8.1 | 20.0 | 28.9 | 42.2 |
| own truth-table cell to the cell with the first operand flipped | 1.2 | 2.7 | 5.3 | 12.0 | 15.5 | 31.2 | 56.5 | 73.4 |
| first operand, from other gate lines that use the same input line | 1.8 | 3.0 | 6.2 | 12.8 | 15.6 | 26.8 | 39.9 | 55.2 |
| the two input lines the prompt does not use, as operands of other gate lines | 1.5 | 2.8 | 5.6 | 11.8 | 14.4 | 25.3 | 37.9 | 53.0 |

### Pretrained LM: edits at the answer tokens, one-gate circuits (lm_operands_coder3b_asym.json; 384 distinct prompts; test prompts, answered correctly with a nonzero logit difference: GT 140)

accuracy by gate type (a tie counts one half): GT 0.75, LT 0.70; ties 14; mean |logit difference|: GT 0.87, LT 0.52

Control: the held edit with a step of zero changes no logit difference by more than 0.000; held from layer 24 it changes 0 of the 140 logit differences and the sign of 0

Held from a starting layer to the last layer, GT: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 0) | cell x=1, y=0 (answer 1) | cell x=1, y=1 (answer 0) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | 0.36 (75) | 0.03 (65) | 0.26 (29; should change; shift +0.50) | 0.05 (40; should stay; shift +0.35) | 0.42 (46; should change; shift -0.82) | 0.00 (25; should stay; shift -0.51) |
| first operand (class means over all lines) | from layer 24 | 0.37 (75) | 0.04 (65) | 0.36 (29; should change; shift +0.63) | 0.06 (40; should stay; shift +0.59) | 0.38 (46; should change; shift -0.80) | 0.00 (25; should stay; shift -0.70) |
| second operand | from layer 0 | 0.26 (71) | 0.03 (69) | 0.00 (29; should stay; shift -0.74) | 0.05 (40; should stay; shift +0.65) | 0.29 (46; should change; shift -0.70) | 0.20 (25; should change; shift +0.69) |
| second operand | from layer 24 | 0.32 (71) | 0.05 (69) | 0.00 (29; should stay; shift -0.76) | 0.09 (40; should stay; shift +0.70) | 0.36 (46; should change; shift -0.77) | 0.26 (25; should change; shift +0.82) |
| the answer | from layer 0 | 0.89 (140) | – | 1.00 (29; should change; shift +1.31) | 0.99 (40; should change; shift +1.58) | 0.66 (46; should change; shift -1.30) | 1.00 (25; should change; shift +1.72) |
| the answer | from layer 24 | 0.87 (140) | – | 1.00 (29; should change; shift +1.28) | 0.97 (40; should change; shift +1.56) | 0.64 (46; should change; shift -1.27) | 0.98 (25; should change; shift +1.70) |
| an unused input, by its own class gap | from layer 24 | – | 0.04 (140) | 0.09 (29; should stay; shift +0.03) | 0.01 (40; should stay; shift -0.02) | 0.01 (46; should stay; shift -0.02) | 0.08 (25; should stay; shift +0.03) |
| random direction, first operand's step | from layer 24 | 0.01 (75) | 0.02 (65) | 0.00 (29; should change; shift +0.02) | 0.00 (40; should stay; shift -0.00) | 0.01 (46; should change; shift -0.06) | 0.04 (25; should stay; shift -0.01) |

Added at one layer, GT: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 0) | cell x=1, y=0 (answer 1) | cell x=1, y=1 (answer 0) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | layer 24 | 0.19 (75) | 0.03 (65) | 0.16 (29; should change; shift +0.30) | 0.05 (40; should stay; shift +0.23) | 0.21 (46; should change; shift -0.46) | 0.00 (25; should stay; shift -0.29) |
| second operand | layer 24 | 0.23 (71) | 0.02 (69) | 0.00 (29; should stay; shift -0.67) | 0.04 (40; should stay; shift +0.58) | 0.22 (46; should change; shift -0.41) | 0.26 (25; should change; shift +0.77) |
| the answer | layer 24 | 0.57 (140) | – | 0.81 (29; should change; shift +0.94) | 0.33 (40; should change; shift +1.13) | 0.54 (46; should change; shift -1.03) | 0.72 (25; should change; shift +1.51) |
| an unused input, by its own class gap | layer 24 | – | 0.02 (140) | 0.03 (29; should stay; shift -0.03) | 0.00 (40; should stay; shift -0.03) | 0.00 (46; should stay; shift +0.00) | 0.08 (25; should stay; shift +0.01) |
| random direction, first operand's step | layer 24 | 0.01 (75) | 0.02 (65) | 0.00 (29; should change; shift +0.02) | 0.00 (40; should stay; shift -0.02) | 0.01 (46; should change; shift -0.04) | 0.04 (25; should stay; shift -0.03) |

Cosine between the directions used for the edits, at the last prompt token (mean over test prompts)

| gate | directions | L8 | L16 | L20 | L24 | L26 | L28 | L32 |
|---|---|---|---|---|---|---|---|---|
| GT | first and second operand (class means over all lines) | +0.71 | +0.51 | +0.63 | +0.06 | +0.01 | -0.16 | -0.39 |
| GT | first operand and unused input | +0.66 | +0.59 | +0.82 | +0.66 | +0.72 | +0.73 | +0.74 |
| GT | first operand and the answer | -0.49 | -0.33 | -0.47 | +0.26 | +0.45 | +0.62 | +0.74 |

Distance between the class means along each direction (the step of the edit), last prompt token

| direction | L8 | L16 | L20 | L24 | L26 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | 1.2 | 1.8 | 4.4 | 11.2 | 13.8 | 18.8 | 24.9 | 30.0 |
| second operand | 1.0 | 2.1 | 4.1 | 10.4 | 11.8 | 17.2 | 27.7 | 33.2 |
| an unused input, by its own class gap | 0.9 | 1.4 | 4.1 | 6.4 | 8.0 | 9.7 | 12.3 | 14.9 |
| the answer | 0.3 | 0.6 | 1.3 | 11.7 | 14.4 | 21.7 | 39.1 | 47.7 |
| first operand minus unused input | 0.9 | 1.5 | 2.6 | 8.4 | 9.7 | 13.5 | 17.9 | 20.8 |
| own truth-table cell to the cell with the first operand flipped | 1.1 | 1.9 | 4.2 | 11.7 | 15.1 | 21.1 | 30.9 | 37.8 |

### Pretrained LM: edits at the answer tokens, one-gate circuits (lm_operands_coder3b_asym_shots11.json; 384 distinct prompts; test prompts, answered correctly with a nonzero logit difference: GT 144, LT 138)

accuracy by gate type (a tie counts one half): GT 0.78, LT 0.74; ties 20; mean |logit difference|: GT 0.63, LT 0.74

Control: the held edit with a step of zero changes no logit difference by more than 0.000; held from layer 0 it changes 0 of the 282 logit differences and the sign of 0

Held from a starting layer to the last layer, GT: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 0) | cell x=1, y=0 (answer 1) | cell x=1, y=1 (answer 0) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | 0.47 (69) | 0.11 (75) | 0.42 (40; should change; shift +0.64) | 0.18 (46; should stay; shift +0.59) | 0.53 (29; should change; shift -0.76) | 0.00 (29; should stay; shift -0.49) |
| second operand | from layer 0 | 0.24 (58) | 0.02 (86) | 0.00 (40; should stay; shift -0.34) | 0.04 (46; should stay; shift +0.29) | 0.17 (29; should change; shift -0.30) | 0.31 (29; should change; shift +0.37) |
| an unused input, by its own class gap | from layer 0 | – | 0.07 (144) | 0.07 (40; should stay; shift +0.02) | 0.02 (46; should stay; shift -0.03) | 0.05 (29; should stay; shift -0.06) | 0.17 (29; should stay; shift +0.13) |
| random direction, first operand's step | from layer 0 | 0.02 (69) | 0.01 (75) | 0.04 (40; should change; shift -0.01) | 0.00 (46; should stay; shift -0.01) | 0.00 (29; should change; shift +0.00) | 0.03 (29; should stay; shift +0.06) |

Held from a starting layer to the last layer, LT: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 1) | cell x=1, y=0 (answer 0) | cell x=1, y=1 (answer 0) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | 0.14 (42) | 0.00 (96) | 0.00 (48; should stay; shift -0.23) | 0.40 (5; should change; shift -0.35) | 0.00 (48; should stay; shift +0.11) | 0.11 (37; should change; shift +0.20) |
| second operand | from layer 0 | 0.13 (53) | 0.02 (85) | 0.06 (48; should change; shift +0.33) | 0.80 (5; should change; shift -0.40) | 0.04 (48; should stay; shift +0.39) | 0.00 (37; should stay; shift -0.40) |
| an unused input, by its own class gap | from layer 0 | – | 0.03 (138) | 0.00 (48; should stay; shift -0.01) | 0.30 (5; should stay; shift -0.23) | 0.00 (48; should stay; shift +0.01) | 0.07 (37; should stay; shift +0.05) |
| random direction, first operand's step | from layer 0 | 0.02 (42) | 0.02 (96) | 0.02 (48; should stay; shift +0.00) | 0.10 (5; should change; shift +0.03) | 0.02 (48; should stay; shift +0.06) | 0.01 (37; should change; shift +0.02) |

Cosine between the directions used for the edits, at the last prompt token (mean over test prompts)

| gate | directions | L8 | L16 | L20 | L24 | L26 | L28 | L32 |
|---|---|---|---|---|---|---|---|---|
| GT | first and second operand (class means over all lines) | +0.69 | +0.62 | +0.52 | +0.22 | +0.25 | +0.15 | -0.11 |
| GT | first operand and unused input | +0.72 | +0.81 | +0.84 | +0.70 | +0.74 | +0.77 | +0.80 |
| GT | first operand and the answer | -0.35 | -0.09 | -0.27 | +0.32 | +0.51 | +0.63 | +0.71 |
| LT | first and second operand (class means over all lines) | +0.71 | +0.65 | +0.54 | +0.32 | +0.41 | +0.43 | +0.27 |
| LT | first operand and unused input | +0.83 | +0.81 | +0.81 | +0.76 | +0.79 | +0.78 | +0.82 |
| LT | first operand and the answer | +0.50 | +0.63 | +0.54 | +0.19 | +0.23 | +0.09 | -0.14 |

Distance between the class means along each direction (the step of the edit), last prompt token

| direction | L8 | L16 | L20 | L24 | L26 | L28 | L32 | L35 |
|---|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | 0.9 | 2.4 | 6.4 | 9.9 | 13.1 | 16.8 | 22.1 | 25.7 |
| second operand | 0.9 | 2.4 | 6.3 | 10.0 | 11.6 | 13.9 | 17.8 | 22.7 |
| an unused input, by its own class gap | 1.3 | 2.9 | 7.3 | 7.9 | 10.0 | 11.0 | 14.3 | 15.6 |
| the answer | 0.2 | 0.7 | 2.1 | 7.1 | 8.2 | 11.8 | 19.0 | 26.8 |
| first operand minus unused input | 0.8 | 1.7 | 4.2 | 6.8 | 8.4 | 10.8 | 13.5 | 16.0 |
| own truth-table cell to the cell with the first operand flipped | 0.9 | 2.5 | 6.5 | 10.1 | 13.3 | 17.3 | 23.1 | 27.3 |

### Pretrained LM: edits at the answer tokens, one-gate circuits (lm_operands_phi4mini_allcells.json; 576 distinct prompts; test prompts, answered correctly with a nonzero logit difference: AND 64, OR 64, XOR 130)

accuracy by gate type (a tie counts one half): AND 0.92, OR 0.91, XOR 0.70; ties 17; mean |logit difference|: AND 2.64, OR 2.54, XOR 1.23

Control: the held edit with a step of zero changes no logit difference by more than 0.250; held from layer 0 it changes 2 of the 258 logit differences and the sign of 0

Held from a starting layer to the last layer, AND: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 0) | cell x=1, y=0 (answer 0) | cell x=1, y=1 (answer 1) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | 0.37 (26) | 0.00 (38) | 0.00 (19; should stay; shift -0.83) | 0.03 (16; should change; shift +1.11) | 0.00 (19; should stay; shift +0.89) | 0.90 (10; should change; shift -2.10) |
| the answer | from layer 0 | 0.47 (64) | – | 0.11 (19; should change; shift +1.78) | 0.44 (16; should change; shift +3.55) | 0.58 (19; should change; shift +3.37) | 1.00 (10; should change; shift -4.42) |
| first operand, from other gate lines that use the same input line | from layer 0 | 0.31 (26) | 0.00 (38) | 0.00 (19; should stay; shift -1.04) | 0.00 (16; should change; shift +0.34) | 0.00 (19; should stay; shift +0.95) | 0.80 (10; should change; shift -2.20) |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | 0.25 (26) | 0.00 (38) | 0.00 (19; should stay; shift -0.82) | 0.00 (16; should change; shift +1.22) | 0.00 (19; should stay; shift +1.04) | 0.65 (10; should change; shift -1.68) |
| an unused input, by its own class gap | from layer 0 | – | 0.03 (64) | 0.00 (19; should stay; shift -0.03) | 0.00 (16; should stay; shift +0.02) | 0.00 (19; should stay; shift +0.11) | 0.20 (10; should stay; shift -0.57) |
| random direction, first operand's step | from layer 0 | 0.08 (26) | 0.00 (38) | 0.00 (19; should stay; shift -0.18) | 0.00 (16; should change; shift +0.42) | 0.00 (19; should stay; shift +0.13) | 0.20 (10; should change; shift -0.38) |

Held from a starting layer to the last layer, OR: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 1) | cell x=1, y=0 (answer 1) | cell x=1, y=1 (answer 1) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | 0.11 (31) | 0.00 (33) | 0.50 (7; should change; shift +1.71) | 0.00 (17; should stay; shift -0.90) | 0.00 (24; should change; shift -0.30) | 0.00 (16; should stay; shift +0.69) |
| the answer | from layer 0 | 0.57 (64) | – | 1.00 (7; should change; shift +4.68) | 0.62 (17; should change; shift -3.56) | 0.77 (24; should change; shift -3.60) | 0.03 (16; should change; shift -1.86) |
| first operand, from other gate lines that use the same input line | from layer 0 | 0.13 (31) | 0.00 (33) | 0.50 (7; should change; shift +1.86) | 0.00 (17; should stay; shift -0.66) | 0.02 (24; should change; shift -0.60) | 0.00 (16; should stay; shift +0.39) |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | 0.10 (31) | 0.00 (33) | 0.43 (7; should change; shift +1.64) | 0.00 (17; should stay; shift -0.96) | 0.00 (24; should change; shift -0.49) | 0.00 (16; should stay; shift +0.55) |
| an unused input, by its own class gap | from layer 0 | – | 0.03 (64) | 0.29 (7; should stay; shift +0.32) | 0.00 (17; should stay; shift +0.07) | 0.00 (24; should stay; shift +0.03) | 0.00 (16; should stay; shift -0.02) |
| random direction, first operand's step | from layer 0 | 0.00 (31) | 0.00 (33) | 0.00 (7; should change; shift +0.18) | 0.00 (17; should stay; shift -0.12) | 0.00 (24; should change; shift +0.14) | 0.00 (16; should stay; shift +0.06) |

Held from a starting layer to the last layer, XOR: share of answers that change, by cell (x, y) of the test prompt (number of prompts). The edit pushes the direction's variable to its other value; for each cell the header says what the circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable

| direction | edit | all cells where the answer should change | all cells where it should stay | cell x=0, y=0 (answer 0) | cell x=0, y=1 (answer 1) | cell x=1, y=0 (answer 1) | cell x=1, y=1 (answer 0) |
|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | 0.40 (130) | – | 0.57 (22; should change; shift +1.24) | 0.73 (32; should change; shift -1.81) | 0.00 (35; should change; shift +0.54) | 0.40 (41; should change; shift +1.55) |
| the answer | from layer 0 | 0.27 (130) | – | 0.91 (22; should change; shift +2.10) | 0.22 (32; should change; shift -0.95) | 0.20 (35; should change; shift -0.99) | 0.02 (41; should change; shift +0.55) |
| first operand, from other gate lines that use the same input line | from layer 0 | 0.45 (130) | – | 0.61 (22; should change; shift +1.23) | 0.78 (32; should change; shift -2.02) | 0.06 (35; should change; shift +0.23) | 0.45 (41; should change; shift +1.73) |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | 0.43 (130) | – | 0.64 (22; should change; shift +1.30) | 0.77 (32; should change; shift -1.93) | 0.00 (35; should change; shift +0.39) | 0.44 (41; should change; shift +1.71) |
| an unused input, by its own class gap | from layer 0 | – | 0.12 (130) | 0.14 (22; should stay; shift +0.42) | 0.19 (32; should stay; shift -0.37) | 0.20 (35; should stay; shift -0.31) | 0.00 (41; should stay; shift -0.20) |
| random direction, first operand's step | from layer 0 | 0.08 (130) | – | 0.30 (22; should change; shift +0.62) | 0.03 (32; should change; shift -0.09) | 0.06 (35; should change; shift -0.02) | 0.04 (41; should change; shift +0.50) |

Cosine between the directions used for the edits, at the last prompt token (mean over test prompts)

| gate | directions | L8 | L16 | L20 | L24 | L26 | L28 |
|---|---|---|---|---|---|---|---|
| AND | first and second operand (class means over all lines) | +1.00 | +0.92 | +0.97 | +0.97 | +0.97 | +0.97 |
| AND | first operand and unused input | +0.83 | +0.43 | +0.42 | +0.45 | +0.40 | +0.36 |
| AND | first operand and the answer | +0.79 | +0.60 | +0.62 | +0.51 | +0.33 | +0.31 |
| AND | same line (other gate lines) and the other two lines | +0.55 | +0.81 | +0.87 | +0.87 | +0.86 | +0.86 |
| AND | same line and the class means over all lines | +0.79 | +0.88 | +0.92 | +0.93 | +0.92 | +0.92 |
| AND | other two lines as operands, and the unused-input direction | +0.73 | +0.40 | +0.39 | +0.41 | +0.37 | +0.33 |
| AND | same line and the answer | +0.63 | +0.53 | +0.56 | +0.44 | +0.26 | +0.24 |
| AND | other two lines and the answer | +0.70 | +0.58 | +0.59 | +0.46 | +0.27 | +0.25 |
| OR | first and second operand (class means over all lines) | +1.00 | +0.92 | +0.96 | +0.97 | +0.98 | +0.98 |
| OR | first operand and unused input | +0.87 | +0.64 | +0.74 | +0.75 | +0.76 | +0.75 |
| OR | first operand and the answer | +0.82 | +0.67 | +0.47 | +0.40 | +0.43 | +0.38 |
| OR | same line (other gate lines) and the other two lines | +0.65 | +0.72 | +0.85 | +0.87 | +0.88 | +0.87 |
| OR | same line and the class means over all lines | +0.84 | +0.83 | +0.92 | +0.93 | +0.94 | +0.93 |
| OR | other two lines as operands, and the unused-input direction | +0.80 | +0.62 | +0.74 | +0.74 | +0.75 | +0.73 |
| OR | same line and the answer | +0.70 | +0.61 | +0.49 | +0.42 | +0.44 | +0.38 |
| OR | other two lines and the answer | +0.76 | +0.66 | +0.50 | +0.42 | +0.44 | +0.38 |
| XOR | first and second operand (class means over all lines) | +1.00 | +0.89 | +0.96 | +0.97 | +0.96 | +0.96 |
| XOR | first operand and unused input | +0.93 | +0.80 | +0.89 | +0.90 | +0.89 | +0.88 |
| XOR | first operand and the answer | -0.09 | -0.08 | -0.19 | -0.17 | -0.19 | -0.22 |
| XOR | same line (other gate lines) and the other two lines | +0.62 | +0.79 | +0.88 | +0.88 | +0.88 | +0.87 |
| XOR | same line and the class means over all lines | +0.82 | +0.86 | +0.92 | +0.93 | +0.93 | +0.93 |
| XOR | other two lines as operands, and the unused-input direction | +0.86 | +0.77 | +0.86 | +0.86 | +0.86 | +0.85 |
| XOR | same line and the answer | -0.08 | -0.02 | -0.16 | -0.13 | -0.13 | -0.16 |
| XOR | other two lines and the answer | -0.09 | -0.03 | -0.17 | -0.14 | -0.15 | -0.18 |

Distance between the class means along each direction (the step of the edit), last prompt token

| direction | L8 | L16 | L20 | L24 | L26 | L28 |
|---|---|---|---|---|---|---|
| first operand (class means over all lines) | 0.7 | 8.1 | 18.1 | 30.6 | 37.0 | 41.8 |
| second operand | 0.7 | 8.1 | 18.3 | 31.2 | 38.0 | 43.0 |
| an unused input, by its own class gap | 0.7 | 4.1 | 8.5 | 14.4 | 17.3 | 19.6 |
| the answer | 0.6 | 7.4 | 18.6 | 35.5 | 44.3 | 48.9 |
| first operand minus unused input | 0.3 | 6.1 | 12.6 | 20.9 | 25.5 | 29.0 |
| own truth-table cell to the cell with the first operand flipped | 0.7 | 8.6 | 20.7 | 37.8 | 46.5 | 52.4 |
| first operand, from other gate lines that use the same input line | 0.8 | 8.9 | 19.3 | 32.6 | 39.6 | 44.8 |
| the two input lines the prompt does not use, as operands of other gate lines | 0.7 | 8.3 | 18.5 | 31.5 | 38.4 | 43.4 |

### Pretrained LM: the edit against the prompt with the variable really flipped (lm_operands_coder3b_allcells.json; 278 test prompts)

For each test prompt the run also holds the prompt in which the variable has its other value. 'real' is the unedited model on that prompt, 'edit' is the model on the test prompt with the coordinate moved. Shifts are changes of the logit difference from the unedited test prompt; 'answers that change' counts a logit difference of exactly 0 as one half. 'slope' is the least-squares slope of the edit's shift on the real shift over the prompts of the row, and 'r' their correlation.

| direction | edit | gate | cell of the test prompt | prompts | real: mean shift | edit: mean shift | real: answers that change | edit: answers that change | slope | r |
|---|---|---|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | AND | all cells | 64 | -0.41 | -0.55 | 0.45 | 0.30 | +0.62 | +0.93 |
| first operand (class means over all lines) | from layer 0 | AND | cells where the answer should change | 29 | -0.95 | -0.95 | 0.93 | 0.67 | +0.60 | +0.98 |
| first operand (class means over all lines) | from layer 0 | AND | cells where it should stay | 35 | +0.03 | -0.21 | 0.06 | 0.00 | +0.66 | +0.85 |
| first operand (class means over all lines) | from layer 0 | AND | x=0, y=0 | 17 | +1.85 | +1.45 | 0.12 | 0.00 | +0.56 | +0.35 |
| first operand (class means over all lines) | from layer 0 | AND | x=0, y=1 | 11 | +3.67 | +1.85 | 0.82 | 0.14 | +0.49 | +0.51 |
| first operand (class means over all lines) | from layer 0 | AND | x=1, y=0 | 18 | -1.69 | -1.78 | 0.00 | 0.00 | +0.79 | -0.28 |
| first operand (class means over all lines) | from layer 0 | AND | x=1, y=1 | 18 | -3.77 | -2.66 | 1.00 | 1.00 | +0.67 | +0.57 |
| first operand (class means over all lines) | from layer 0 | OR | all cells | 64 | -0.06 | +0.29 | 0.52 | 0.37 | +0.65 | +0.96 |
| first operand (class means over all lines) | from layer 0 | OR | cells where the answer should change | 36 | -0.11 | +0.40 | 0.89 | 0.64 | +0.63 | +0.97 |
| first operand (class means over all lines) | from layer 0 | OR | cells where it should stay | 28 | +0.01 | +0.14 | 0.04 | 0.02 | +0.84 | +0.92 |
| first operand (class means over all lines) | from layer 0 | OR | x=0, y=0 | 17 | +3.89 | +3.01 | 1.00 | 0.76 | +0.75 | +0.34 |
| first operand (class means over all lines) | from layer 0 | OR | x=0, y=1 | 14 | +1.13 | +1.29 | 0.00 | 0.00 | +1.00 | +0.90 |
| first operand (class means over all lines) | from layer 0 | OR | x=1, y=0 | 19 | -3.68 | -1.93 | 0.79 | 0.53 | +0.52 | +0.72 |
| first operand (class means over all lines) | from layer 0 | OR | x=1, y=1 | 14 | -1.12 | -1.00 | 0.07 | 0.04 | +0.68 | +0.34 |
| first operand (class means over all lines) | from layer 0 | XOR | all cells | 150 | -0.06 | +0.37 | 0.79 | 0.47 | +0.50 | +0.85 |
| first operand (class means over all lines) | from layer 0 | XOR | cells where the answer should change | 150 | -0.06 | +0.37 | 0.79 | 0.47 | +0.50 | +0.85 |
| first operand (class means over all lines) | from layer 0 | XOR | x=0, y=0 | 33 | +2.69 | +1.61 | 0.97 | 0.73 | +0.54 | +0.76 |
| first operand (class means over all lines) | from layer 0 | XOR | x=0, y=1 | 45 | -1.18 | -0.65 | 0.61 | 0.38 | +0.55 | +0.63 |
| first operand (class means over all lines) | from layer 0 | XOR | x=1, y=0 | 43 | -2.23 | -0.48 | 0.77 | 0.10 | +0.29 | +0.73 |
| first operand (class means over all lines) | from layer 0 | XOR | x=1, y=1 | 29 | +1.78 | +1.81 | 0.90 | 0.86 | +0.94 | +0.52 |
| first operand (class means over all lines) | from layer 24 | AND | all cells | 64 | -0.41 | -0.61 | 0.45 | 0.30 | +0.63 | +0.93 |
| first operand (class means over all lines) | from layer 24 | AND | cells where the answer should change | 29 | -0.95 | -1.04 | 0.93 | 0.66 | +0.62 | +0.98 |
| first operand (class means over all lines) | from layer 24 | AND | cells where it should stay | 35 | +0.03 | -0.25 | 0.06 | 0.01 | +0.65 | +0.84 |
| first operand (class means over all lines) | from layer 24 | AND | x=0, y=0 | 17 | +1.85 | +1.41 | 0.12 | 0.03 | +0.54 | +0.14 |
| first operand (class means over all lines) | from layer 24 | AND | x=0, y=1 | 11 | +3.67 | +1.83 | 0.82 | 0.09 | +0.48 | +0.60 |
| first operand (class means over all lines) | from layer 24 | AND | x=1, y=0 | 18 | -1.69 | -1.83 | 0.00 | 0.00 | +0.80 | -0.32 |
| first operand (class means over all lines) | from layer 24 | AND | x=1, y=1 | 18 | -3.77 | -2.79 | 1.00 | 1.00 | +0.70 | +0.50 |
| first operand (class means over all lines) | from layer 24 | OR | all cells | 64 | -0.06 | +0.34 | 0.52 | 0.40 | +0.66 | +0.96 |
| first operand (class means over all lines) | from layer 24 | OR | cells where the answer should change | 36 | -0.11 | +0.50 | 0.89 | 0.69 | +0.64 | +0.97 |
| first operand (class means over all lines) | from layer 24 | OR | cells where it should stay | 28 | +0.01 | +0.13 | 0.04 | 0.02 | +0.82 | +0.91 |
| first operand (class means over all lines) | from layer 24 | OR | x=0, y=0 | 17 | +3.89 | +3.18 | 1.00 | 0.91 | +0.80 | +0.51 |
| first operand (class means over all lines) | from layer 24 | OR | x=0, y=1 | 14 | +1.13 | +1.26 | 0.00 | 0.00 | +0.98 | +0.83 |
| first operand (class means over all lines) | from layer 24 | OR | x=1, y=0 | 19 | -3.68 | -1.89 | 0.79 | 0.50 | +0.50 | +0.69 |
| first operand (class means over all lines) | from layer 24 | OR | x=1, y=1 | 14 | -1.12 | -0.99 | 0.07 | 0.04 | +0.66 | +0.22 |
| first operand (class means over all lines) | from layer 24 | XOR | all cells | 150 | -0.06 | +0.37 | 0.79 | 0.46 | +0.49 | +0.85 |
| first operand (class means over all lines) | from layer 24 | XOR | cells where the answer should change | 150 | -0.06 | +0.37 | 0.79 | 0.46 | +0.49 | +0.85 |
| first operand (class means over all lines) | from layer 24 | XOR | x=0, y=0 | 33 | +2.69 | +1.69 | 0.97 | 0.74 | +0.57 | +0.80 |
| first operand (class means over all lines) | from layer 24 | XOR | x=0, y=1 | 45 | -1.18 | -0.59 | 0.61 | 0.40 | +0.51 | +0.60 |
| first operand (class means over all lines) | from layer 24 | XOR | x=1, y=0 | 43 | -2.23 | -0.48 | 0.77 | 0.10 | +0.27 | +0.67 |
| first operand (class means over all lines) | from layer 24 | XOR | x=1, y=1 | 29 | +1.78 | +1.63 | 0.90 | 0.76 | +0.85 | +0.49 |
| first operand (class means over all lines) | from layer 28 | AND | all cells | 64 | -0.41 | -0.30 | 0.45 | 0.18 | +0.45 | +0.84 |
| first operand (class means over all lines) | from layer 28 | AND | cells where the answer should change | 29 | -0.95 | -0.50 | 0.93 | 0.40 | +0.39 | +0.97 |
| first operand (class means over all lines) | from layer 28 | AND | cells where it should stay | 35 | +0.03 | -0.13 | 0.06 | 0.00 | +0.64 | +0.79 |
| first operand (class means over all lines) | from layer 28 | AND | x=0, y=0 | 17 | +1.85 | +1.57 | 0.12 | 0.00 | +0.57 | -0.32 |
| first operand (class means over all lines) | from layer 28 | AND | x=0, y=1 | 11 | +3.67 | +1.35 | 0.82 | 0.00 | +0.35 | +0.64 |
| first operand (class means over all lines) | from layer 28 | AND | x=1, y=0 | 18 | -1.69 | -1.74 | 0.00 | 0.00 | +0.72 | -0.65 |
| first operand (class means over all lines) | from layer 28 | AND | x=1, y=1 | 18 | -3.77 | -1.64 | 1.00 | 0.64 | +0.41 | -0.01 |
| first operand (class means over all lines) | from layer 28 | OR | all cells | 64 | -0.06 | +0.01 | 0.52 | 0.11 | +0.39 | +0.90 |
| first operand (class means over all lines) | from layer 28 | OR | cells where the answer should change | 36 | -0.11 | -0.03 | 0.89 | 0.19 | +0.35 | +0.97 |
| first operand (class means over all lines) | from layer 28 | OR | cells where it should stay | 28 | +0.01 | +0.07 | 0.04 | 0.00 | +0.75 | +0.85 |
| first operand (class means over all lines) | from layer 28 | OR | x=0, y=0 | 17 | +3.89 | +1.47 | 1.00 | 0.26 | +0.36 | +0.13 |
| first operand (class means over all lines) | from layer 28 | OR | x=0, y=1 | 14 | +1.13 | +1.21 | 0.00 | 0.00 | +0.81 | +0.03 |
| first operand (class means over all lines) | from layer 28 | OR | x=1, y=0 | 19 | -3.68 | -1.38 | 0.79 | 0.13 | +0.35 | +0.51 |
| first operand (class means over all lines) | from layer 28 | OR | x=1, y=1 | 14 | -1.12 | -1.07 | 0.07 | 0.00 | +0.68 | -0.26 |
| first operand (class means over all lines) | from layer 28 | XOR | all cells | 150 | -0.06 | +0.16 | 0.79 | 0.21 | +0.28 | +0.88 |
| first operand (class means over all lines) | from layer 28 | XOR | cells where the answer should change | 150 | -0.06 | +0.16 | 0.79 | 0.21 | +0.28 | +0.88 |
| first operand (class means over all lines) | from layer 28 | XOR | x=0, y=0 | 33 | +2.69 | +1.11 | 0.97 | 0.52 | +0.36 | +0.59 |
| first operand (class means over all lines) | from layer 28 | XOR | x=0, y=1 | 45 | -1.18 | -0.27 | 0.61 | 0.12 | +0.26 | +0.62 |
| first operand (class means over all lines) | from layer 28 | XOR | x=1, y=0 | 43 | -2.23 | -0.44 | 0.77 | 0.06 | +0.20 | +0.65 |
| first operand (class means over all lines) | from layer 28 | XOR | x=1, y=1 | 29 | +1.78 | +0.63 | 0.90 | 0.24 | +0.32 | +0.40 |
| second operand | from layer 0 | AND | all cells | 64 | +0.21 | -0.08 | 0.47 | 0.39 | +0.62 | +0.92 |
| second operand | from layer 0 | AND | cells where the answer should change | 36 | -0.01 | -0.37 | 0.83 | 0.68 | +0.60 | +0.93 |
| second operand | from layer 0 | AND | cells where it should stay | 28 | +0.50 | +0.31 | 0.00 | 0.02 | +0.71 | +0.89 |
| second operand | from layer 0 | AND | x=0, y=0 | 17 | +1.85 | +1.51 | 0.00 | 0.03 | +0.63 | -0.02 |
| second operand | from layer 0 | AND | x=0, y=1 | 11 | -1.59 | -1.55 | 0.00 | 0.00 | +0.88 | +0.39 |
| second operand | from layer 0 | AND | x=1, y=0 | 18 | +3.43 | +1.95 | 0.83 | 0.39 | +0.49 | -0.35 |
| second operand | from layer 0 | AND | x=1, y=1 | 18 | -3.44 | -2.69 | 0.83 | 0.97 | +0.70 | +0.52 |
| second operand | from layer 0 | OR | all cells | 64 | +0.29 | +0.34 | 0.39 | 0.27 | +0.56 | +0.91 |
| second operand | from layer 0 | OR | cells where the answer should change | 31 | +0.50 | +0.48 | 0.81 | 0.55 | +0.53 | +0.94 |
| second operand | from layer 0 | OR | cells where it should stay | 33 | +0.08 | +0.21 | 0.00 | 0.00 | +0.81 | +0.85 |
| second operand | from layer 0 | OR | x=0, y=0 | 17 | +3.29 | +2.08 | 0.88 | 0.65 | +0.60 | +0.29 |
| second operand | from layer 0 | OR | x=0, y=1 | 14 | -2.88 | -1.47 | 0.71 | 0.43 | +0.44 | +0.11 |
| second operand | from layer 0 | OR | x=1, y=0 | 19 | +0.72 | +0.90 | 0.00 | 0.00 | +0.93 | +0.72 |
| second operand | from layer 0 | OR | x=1, y=1 | 14 | -0.78 | -0.73 | 0.00 | 0.00 | +0.65 | -0.33 |
| second operand | from layer 0 | XOR | all cells | 150 | -0.10 | +0.29 | 0.79 | 0.41 | +0.40 | +0.83 |
| second operand | from layer 0 | XOR | cells where the answer should change | 150 | -0.10 | +0.29 | 0.79 | 0.41 | +0.40 | +0.83 |
| second operand | from layer 0 | XOR | x=0, y=0 | 33 | +2.42 | +1.25 | 1.00 | 0.52 | +0.45 | +0.64 |
| second operand | from layer 0 | XOR | x=0, y=1 | 45 | -1.86 | -0.33 | 0.76 | 0.26 | +0.19 | +0.45 |
| second operand | from layer 0 | XOR | x=1, y=0 | 43 | -1.58 | -0.70 | 0.60 | 0.22 | +0.35 | +0.32 |
| second operand | from layer 0 | XOR | x=1, y=1 | 29 | +1.98 | +1.60 | 0.86 | 0.81 | +0.70 | +0.65 |
| second operand | from layer 24 | AND | all cells | 64 | +0.21 | -0.15 | 0.47 | 0.40 | +0.63 | +0.92 |
| second operand | from layer 24 | AND | cells where the answer should change | 36 | -0.01 | -0.50 | 0.83 | 0.69 | +0.62 | +0.93 |
| second operand | from layer 24 | AND | cells where it should stay | 28 | +0.50 | +0.29 | 0.00 | 0.02 | +0.69 | +0.89 |
| second operand | from layer 24 | AND | x=0, y=0 | 17 | +1.85 | +1.48 | 0.00 | 0.03 | +0.62 | -0.10 |
| second operand | from layer 24 | AND | x=0, y=1 | 11 | -1.59 | -1.55 | 0.00 | 0.00 | +0.88 | +0.26 |
| second operand | from layer 24 | AND | x=1, y=0 | 18 | +3.43 | +1.93 | 0.83 | 0.39 | +0.49 | -0.38 |
| second operand | from layer 24 | AND | x=1, y=1 | 18 | -3.44 | -2.92 | 0.83 | 1.00 | +0.75 | +0.46 |
| second operand | from layer 24 | OR | all cells | 64 | +0.29 | +0.39 | 0.39 | 0.28 | +0.57 | +0.92 |
| second operand | from layer 24 | OR | cells where the answer should change | 31 | +0.50 | +0.60 | 0.81 | 0.58 | +0.56 | +0.94 |
| second operand | from layer 24 | OR | cells where it should stay | 33 | +0.08 | +0.20 | 0.00 | 0.00 | +0.78 | +0.87 |
| second operand | from layer 24 | OR | x=0, y=0 | 17 | +3.29 | +2.25 | 0.88 | 0.71 | +0.65 | +0.51 |
| second operand | from layer 24 | OR | x=0, y=1 | 14 | -2.88 | -1.41 | 0.71 | 0.43 | +0.42 | +0.07 |
| second operand | from layer 24 | OR | x=1, y=0 | 19 | +0.72 | +0.84 | 0.00 | 0.00 | +0.93 | +0.77 |
| second operand | from layer 24 | OR | x=1, y=1 | 14 | -0.78 | -0.65 | 0.00 | 0.00 | +0.58 | -0.48 |
| second operand | from layer 24 | XOR | all cells | 150 | -0.10 | +0.29 | 0.79 | 0.41 | +0.39 | +0.83 |
| second operand | from layer 24 | XOR | cells where the answer should change | 150 | -0.10 | +0.29 | 0.79 | 0.41 | +0.39 | +0.83 |
| second operand | from layer 24 | XOR | x=0, y=0 | 33 | +2.42 | +1.36 | 1.00 | 0.56 | +0.49 | +0.76 |
| second operand | from layer 24 | XOR | x=0, y=1 | 45 | -1.86 | -0.36 | 0.76 | 0.26 | +0.18 | +0.32 |
| second operand | from layer 24 | XOR | x=1, y=0 | 43 | -1.58 | -0.66 | 0.60 | 0.24 | +0.32 | +0.27 |
| second operand | from layer 24 | XOR | x=1, y=1 | 29 | +1.98 | +1.47 | 0.86 | 0.71 | +0.65 | +0.63 |
| second operand | from layer 28 | AND | all cells | 64 | +0.21 | +0.16 | 0.47 | 0.22 | +0.42 | +0.86 |
| second operand | from layer 28 | AND | cells where the answer should change | 36 | -0.01 | +0.04 | 0.83 | 0.39 | +0.35 | +0.93 |
| second operand | from layer 28 | AND | cells where it should stay | 28 | +0.50 | +0.32 | 0.00 | 0.00 | +0.72 | +0.88 |
| second operand | from layer 28 | AND | x=0, y=0 | 17 | +1.85 | +1.55 | 0.00 | 0.00 | +0.65 | -0.02 |
| second operand | from layer 28 | AND | x=0, y=1 | 11 | -1.59 | -1.58 | 0.00 | 0.00 | +0.88 | -0.12 |
| second operand | from layer 28 | AND | x=1, y=0 | 18 | +3.43 | +1.40 | 0.83 | 0.31 | +0.37 | +0.41 |
| second operand | from layer 28 | AND | x=1, y=1 | 18 | -3.44 | -1.32 | 0.83 | 0.47 | +0.33 | -0.01 |
| second operand | from layer 28 | OR | all cells | 64 | +0.29 | +0.12 | 0.39 | 0.09 | +0.31 | +0.84 |
| second operand | from layer 28 | OR | cells where the answer should change | 31 | +0.50 | +0.10 | 0.81 | 0.19 | +0.28 | +0.94 |
| second operand | from layer 28 | OR | cells where it should stay | 33 | +0.08 | +0.14 | 0.00 | 0.00 | +0.67 | +0.82 |
| second operand | from layer 28 | OR | x=0, y=0 | 17 | +3.29 | +0.98 | 0.88 | 0.12 | +0.28 | +0.14 |
| second operand | from layer 28 | OR | x=0, y=1 | 14 | -2.88 | -0.96 | 0.71 | 0.29 | +0.28 | +0.02 |
| second operand | from layer 28 | OR | x=1, y=0 | 19 | +0.72 | +0.76 | 0.00 | 0.00 | +0.68 | +0.26 |
| second operand | from layer 28 | OR | x=1, y=1 | 14 | -0.78 | -0.71 | 0.00 | 0.00 | +0.66 | -0.02 |
| second operand | from layer 28 | XOR | all cells | 150 | -0.10 | +0.11 | 0.79 | 0.23 | +0.23 | +0.81 |
| second operand | from layer 28 | XOR | cells where the answer should change | 150 | -0.10 | +0.11 | 0.79 | 0.23 | +0.23 | +0.81 |
| second operand | from layer 28 | XOR | x=0, y=0 | 33 | +2.42 | +0.83 | 1.00 | 0.29 | +0.30 | +0.69 |
| second operand | from layer 28 | XOR | x=0, y=1 | 45 | -1.86 | -0.28 | 0.76 | 0.26 | +0.12 | +0.27 |
| second operand | from layer 28 | XOR | x=1, y=0 | 43 | -1.58 | -0.46 | 0.60 | 0.08 | +0.21 | +0.19 |
| second operand | from layer 28 | XOR | x=1, y=1 | 29 | +1.98 | +0.71 | 0.86 | 0.33 | +0.30 | +0.40 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | all cells | 64 | -0.41 | -0.50 | 0.45 | 0.25 | +0.60 | +0.89 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | cells where the answer should change | 29 | -0.95 | -0.86 | 0.93 | 0.55 | +0.56 | +0.93 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | cells where it should stay | 35 | +0.03 | -0.20 | 0.06 | 0.00 | +0.72 | +0.85 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | x=0, y=0 | 17 | +1.85 | +1.57 | 0.12 | 0.00 | +0.61 | +0.21 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | x=0, y=1 | 11 | +3.67 | +1.78 | 0.82 | 0.18 | +0.47 | +0.43 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | x=1, y=0 | 18 | -1.69 | -1.87 | 0.00 | 0.00 | +0.87 | +0.18 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | x=1, y=1 | 18 | -3.77 | -2.47 | 1.00 | 0.78 | +0.61 | -0.03 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | all cells | 64 | -0.06 | +0.27 | 0.52 | 0.28 | +0.52 | +0.91 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | cells where the answer should change | 36 | -0.11 | +0.33 | 0.89 | 0.50 | +0.49 | +0.93 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | cells where it should stay | 28 | +0.01 | +0.19 | 0.04 | 0.00 | +0.80 | +0.90 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | x=0, y=0 | 17 | +3.89 | +2.35 | 1.00 | 0.76 | +0.60 | +0.50 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | x=0, y=1 | 14 | +1.13 | +1.21 | 0.00 | 0.00 | +1.03 | +0.83 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | x=1, y=0 | 19 | -3.68 | -1.48 | 0.79 | 0.26 | +0.40 | +0.54 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | x=1, y=1 | 14 | -1.12 | -0.84 | 0.07 | 0.00 | +0.58 | +0.25 |
| first operand, from other gate lines that use the same input line | from layer 0 | XOR | all cells | 150 | -0.06 | +0.34 | 0.79 | 0.36 | +0.41 | +0.86 |
| first operand, from other gate lines that use the same input line | from layer 0 | XOR | cells where the answer should change | 150 | -0.06 | +0.34 | 0.79 | 0.36 | +0.41 | +0.86 |
| first operand, from other gate lines that use the same input line | from layer 0 | XOR | x=0, y=0 | 33 | +2.69 | +1.27 | 0.97 | 0.58 | +0.41 | +0.42 |
| first operand, from other gate lines that use the same input line | from layer 0 | XOR | x=0, y=1 | 45 | -1.18 | -0.47 | 0.61 | 0.23 | +0.45 | +0.85 |
| first operand, from other gate lines that use the same input line | from layer 0 | XOR | x=1, y=0 | 43 | -2.23 | -0.33 | 0.77 | 0.12 | +0.22 | +0.75 |
| first operand, from other gate lines that use the same input line | from layer 0 | XOR | x=1, y=1 | 29 | +1.78 | +1.55 | 0.90 | 0.69 | +0.86 | +0.80 |
| first operand, from other gate lines that use the same input line | from layer 24 | AND | all cells | 64 | -0.41 | -0.57 | 0.45 | 0.23 | +0.61 | +0.88 |
| first operand, from other gate lines that use the same input line | from layer 24 | AND | cells where the answer should change | 29 | -0.95 | -0.95 | 0.93 | 0.52 | +0.58 | +0.93 |
| first operand, from other gate lines that use the same input line | from layer 24 | AND | cells where it should stay | 35 | +0.03 | -0.26 | 0.06 | 0.00 | +0.71 | +0.83 |
| first operand, from other gate lines that use the same input line | from layer 24 | AND | x=0, y=0 | 17 | +1.85 | +1.51 | 0.12 | 0.00 | +0.57 | +0.09 |
| first operand, from other gate lines that use the same input line | from layer 24 | AND | x=0, y=1 | 11 | +3.67 | +1.77 | 0.82 | 0.09 | +0.47 | +0.56 |
| first operand, from other gate lines that use the same input line | from layer 24 | AND | x=1, y=0 | 18 | -1.69 | -1.93 | 0.00 | 0.00 | +0.88 | +0.05 |
| first operand, from other gate lines that use the same input line | from layer 24 | AND | x=1, y=1 | 18 | -3.77 | -2.62 | 1.00 | 0.78 | +0.64 | -0.20 |
| first operand, from other gate lines that use the same input line | from layer 24 | OR | all cells | 64 | -0.06 | +0.36 | 0.52 | 0.29 | +0.55 | +0.91 |
| first operand, from other gate lines that use the same input line | from layer 24 | OR | cells where the answer should change | 36 | -0.11 | +0.48 | 0.89 | 0.51 | +0.53 | +0.93 |
| first operand, from other gate lines that use the same input line | from layer 24 | OR | cells where it should stay | 28 | +0.01 | +0.21 | 0.04 | 0.00 | +0.79 | +0.90 |
| first operand, from other gate lines that use the same input line | from layer 24 | OR | x=0, y=0 | 17 | +3.89 | +2.63 | 1.00 | 0.79 | +0.68 | +0.64 |
| first operand, from other gate lines that use the same input line | from layer 24 | OR | x=0, y=1 | 14 | +1.13 | +1.20 | 0.00 | 0.00 | +1.04 | +0.86 |
| first operand, from other gate lines that use the same input line | from layer 24 | OR | x=1, y=0 | 19 | -3.68 | -1.45 | 0.79 | 0.26 | +0.39 | +0.52 |
| first operand, from other gate lines that use the same input line | from layer 24 | OR | x=1, y=1 | 14 | -1.12 | -0.77 | 0.07 | 0.00 | +0.55 | +0.33 |
| first operand, from other gate lines that use the same input line | from layer 24 | XOR | all cells | 150 | -0.06 | +0.36 | 0.79 | 0.38 | +0.41 | +0.86 |
| first operand, from other gate lines that use the same input line | from layer 24 | XOR | cells where the answer should change | 150 | -0.06 | +0.36 | 0.79 | 0.38 | +0.41 | +0.86 |
| first operand, from other gate lines that use the same input line | from layer 24 | XOR | x=0, y=0 | 33 | +2.69 | +1.41 | 0.97 | 0.61 | +0.46 | +0.49 |
| first operand, from other gate lines that use the same input line | from layer 24 | XOR | x=0, y=1 | 45 | -1.18 | -0.47 | 0.61 | 0.29 | +0.47 | +0.83 |
| first operand, from other gate lines that use the same input line | from layer 24 | XOR | x=1, y=0 | 43 | -2.23 | -0.29 | 0.77 | 0.10 | +0.19 | +0.69 |
| first operand, from other gate lines that use the same input line | from layer 24 | XOR | x=1, y=1 | 29 | +1.78 | +1.42 | 0.90 | 0.66 | +0.80 | +0.80 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | all cells | 64 | -0.41 | -0.42 | 0.45 | 0.29 | +0.58 | +0.91 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | cells where the answer should change | 29 | -0.95 | -0.78 | 0.93 | 0.60 | +0.57 | +0.96 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | cells where it should stay | 35 | +0.03 | -0.13 | 0.06 | 0.03 | +0.63 | +0.83 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | x=0, y=0 | 17 | +1.85 | +1.46 | 0.12 | 0.06 | +0.57 | +0.24 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | x=0, y=1 | 11 | +3.67 | +1.90 | 0.82 | 0.23 | +0.49 | +0.23 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | x=1, y=0 | 18 | -1.69 | -1.62 | 0.00 | 0.00 | +0.70 | -0.30 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | x=1, y=1 | 18 | -3.77 | -2.41 | 1.00 | 0.83 | +0.61 | +0.44 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | all cells | 64 | -0.06 | +0.08 | 0.52 | 0.29 | +0.53 | +0.92 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | cells where the answer should change | 36 | -0.11 | +0.11 | 0.89 | 0.51 | +0.52 | +0.93 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | cells where it should stay | 28 | +0.01 | +0.04 | 0.04 | 0.00 | +0.71 | +0.90 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | x=0, y=0 | 17 | +3.89 | +2.28 | 1.00 | 0.68 | +0.55 | -0.28 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | x=0, y=1 | 14 | +1.13 | +1.01 | 0.00 | 0.00 | +0.81 | +0.76 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | x=1, y=0 | 19 | -3.68 | -1.84 | 0.79 | 0.37 | +0.49 | +0.62 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | x=1, y=1 | 14 | -1.12 | -0.92 | 0.07 | 0.00 | +0.62 | +0.20 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | XOR | all cells | 150 | -0.06 | +0.34 | 0.79 | 0.39 | +0.41 | +0.81 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | XOR | cells where the answer should change | 150 | -0.06 | +0.34 | 0.79 | 0.39 | +0.41 | +0.81 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | XOR | x=0, y=0 | 33 | +2.69 | +1.31 | 0.97 | 0.52 | +0.44 | +0.73 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | XOR | x=0, y=1 | 45 | -1.18 | -0.58 | 0.61 | 0.31 | +0.46 | +0.54 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | XOR | x=1, y=0 | 43 | -2.23 | -0.31 | 0.77 | 0.10 | +0.23 | +0.76 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | XOR | x=1, y=1 | 29 | +1.78 | +1.61 | 0.90 | 0.79 | +0.82 | +0.30 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | AND | all cells | 64 | -0.41 | -0.52 | 0.45 | 0.34 | +0.63 | +0.92 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | AND | cells where the answer should change | 29 | -0.95 | -0.93 | 0.93 | 0.71 | +0.62 | +0.97 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | AND | cells where it should stay | 35 | +0.03 | -0.17 | 0.06 | 0.03 | +0.64 | +0.83 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | AND | x=0, y=0 | 17 | +1.85 | +1.46 | 0.12 | 0.06 | +0.56 | +0.15 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | AND | x=0, y=1 | 11 | +3.67 | +1.97 | 0.82 | 0.27 | +0.51 | +0.30 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | AND | x=1, y=0 | 18 | -1.69 | -1.72 | 0.00 | 0.00 | +0.75 | -0.31 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | AND | x=1, y=1 | 18 | -3.77 | -2.69 | 1.00 | 0.97 | +0.68 | +0.46 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | OR | all cells | 64 | -0.06 | +0.16 | 0.52 | 0.32 | +0.55 | +0.92 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | OR | cells where the answer should change | 36 | -0.11 | +0.24 | 0.89 | 0.57 | +0.54 | +0.93 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | OR | cells where it should stay | 28 | +0.01 | +0.07 | 0.04 | 0.00 | +0.69 | +0.88 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | OR | x=0, y=0 | 17 | +3.89 | +2.50 | 1.00 | 0.76 | +0.61 | -0.15 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | OR | x=0, y=1 | 14 | +1.13 | +1.01 | 0.00 | 0.00 | +0.80 | +0.71 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | OR | x=1, y=0 | 19 | -3.68 | -1.79 | 0.79 | 0.39 | +0.47 | +0.58 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | OR | x=1, y=1 | 14 | -1.12 | -0.88 | 0.07 | 0.00 | +0.58 | +0.07 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | XOR | all cells | 150 | -0.06 | +0.36 | 0.79 | 0.35 | +0.40 | +0.81 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | XOR | cells where the answer should change | 150 | -0.06 | +0.36 | 0.79 | 0.35 | +0.40 | +0.81 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | XOR | x=0, y=0 | 33 | +2.69 | +1.41 | 0.97 | 0.53 | +0.47 | +0.74 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | XOR | x=0, y=1 | 45 | -1.18 | -0.52 | 0.61 | 0.29 | +0.41 | +0.49 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | XOR | x=1, y=0 | 43 | -2.23 | -0.29 | 0.77 | 0.09 | +0.20 | +0.70 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 24 | XOR | x=1, y=1 | 29 | +1.78 | +1.48 | 0.90 | 0.64 | +0.75 | +0.26 |
| an unused input, by its own class gap | from layer 0 | AND | all cells | 64 | -0.10 | -0.10 | 0.08 | 0.05 | +0.68 | +0.84 |
| an unused input, by its own class gap | from layer 0 | AND | cells where it should stay | 64 | -0.10 | -0.10 | 0.08 | 0.05 | +0.68 | +0.84 |
| an unused input, by its own class gap | from layer 0 | AND | x=0, y=0 | 17 | -0.16 | -0.08 | 0.00 | 0.00 | +0.97 | +0.89 |
| an unused input, by its own class gap | from layer 0 | AND | x=0, y=1 | 11 | +0.57 | +0.23 | 0.00 | 0.00 | +0.50 | +0.85 |
| an unused input, by its own class gap | from layer 0 | AND | x=1, y=0 | 18 | -0.15 | -0.14 | 0.06 | 0.03 | +0.60 | +0.87 |
| an unused input, by its own class gap | from layer 0 | AND | x=1, y=1 | 18 | -0.40 | -0.29 | 0.22 | 0.14 | +0.85 | +0.84 |
| an unused input, by its own class gap | from layer 0 | OR | all cells | 64 | +0.14 | +0.05 | 0.06 | 0.02 | +0.54 | +0.84 |
| an unused input, by its own class gap | from layer 0 | OR | cells where it should stay | 64 | +0.14 | +0.05 | 0.06 | 0.02 | +0.54 | +0.84 |
| an unused input, by its own class gap | from layer 0 | OR | x=0, y=0 | 17 | +0.39 | +0.12 | 0.18 | 0.00 | +0.50 | +0.92 |
| an unused input, by its own class gap | from layer 0 | OR | x=0, y=1 | 14 | -0.07 | -0.27 | 0.07 | 0.11 | +0.74 | +0.84 |
| an unused input, by its own class gap | from layer 0 | OR | x=1, y=0 | 19 | -0.03 | +0.11 | 0.00 | 0.00 | +0.55 | +0.79 |
| an unused input, by its own class gap | from layer 0 | OR | x=1, y=1 | 14 | +0.27 | +0.22 | 0.00 | 0.00 | +0.88 | +0.75 |
| an unused input, by its own class gap | from layer 0 | XOR | all cells | 150 | +0.14 | +0.06 | 0.16 | 0.05 | +0.37 | +0.81 |
| an unused input, by its own class gap | from layer 0 | XOR | cells where it should stay | 150 | +0.14 | +0.06 | 0.16 | 0.05 | +0.37 | +0.81 |
| an unused input, by its own class gap | from layer 0 | XOR | x=0, y=0 | 33 | +0.68 | +0.22 | 0.36 | 0.11 | +0.41 | +0.93 |
| an unused input, by its own class gap | from layer 0 | XOR | x=0, y=1 | 45 | -0.15 | -0.02 | 0.07 | 0.03 | +0.39 | +0.76 |
| an unused input, by its own class gap | from layer 0 | XOR | x=1, y=0 | 43 | -0.12 | -0.05 | 0.06 | 0.01 | +0.44 | +0.73 |
| an unused input, by its own class gap | from layer 0 | XOR | x=1, y=1 | 29 | +0.37 | +0.14 | 0.22 | 0.05 | +0.19 | +0.51 |
| an unused input, by its own class gap | from layer 24 | AND | all cells | 64 | -0.10 | -0.11 | 0.08 | 0.05 | +0.68 | +0.83 |
| an unused input, by its own class gap | from layer 24 | AND | cells where it should stay | 64 | -0.10 | -0.11 | 0.08 | 0.05 | +0.68 | +0.83 |
| an unused input, by its own class gap | from layer 24 | AND | x=0, y=0 | 17 | -0.16 | -0.04 | 0.00 | 0.00 | +0.97 | +0.87 |
| an unused input, by its own class gap | from layer 24 | AND | x=0, y=1 | 11 | +0.57 | +0.22 | 0.00 | 0.00 | +0.49 | +0.83 |
| an unused input, by its own class gap | from layer 24 | AND | x=1, y=0 | 18 | -0.15 | -0.15 | 0.06 | 0.00 | +0.57 | +0.86 |
| an unused input, by its own class gap | from layer 24 | AND | x=1, y=1 | 18 | -0.40 | -0.32 | 0.22 | 0.17 | +0.90 | +0.87 |
| an unused input, by its own class gap | from layer 24 | OR | all cells | 64 | +0.14 | +0.05 | 0.06 | 0.01 | +0.54 | +0.87 |
| an unused input, by its own class gap | from layer 24 | OR | cells where it should stay | 64 | +0.14 | +0.05 | 0.06 | 0.01 | +0.54 | +0.87 |
| an unused input, by its own class gap | from layer 24 | OR | x=0, y=0 | 17 | +0.39 | +0.10 | 0.18 | 0.00 | +0.53 | +0.92 |
| an unused input, by its own class gap | from layer 24 | OR | x=0, y=1 | 14 | -0.07 | -0.20 | 0.07 | 0.04 | +0.68 | +0.86 |
| an unused input, by its own class gap | from layer 24 | OR | x=1, y=0 | 19 | -0.03 | +0.09 | 0.00 | 0.00 | +0.47 | +0.87 |
| an unused input, by its own class gap | from layer 24 | OR | x=1, y=1 | 14 | +0.27 | +0.19 | 0.00 | 0.00 | +0.77 | +0.72 |
| an unused input, by its own class gap | from layer 24 | XOR | all cells | 150 | +0.14 | +0.04 | 0.16 | 0.05 | +0.39 | +0.80 |
| an unused input, by its own class gap | from layer 24 | XOR | cells where it should stay | 150 | +0.14 | +0.04 | 0.16 | 0.05 | +0.39 | +0.80 |
| an unused input, by its own class gap | from layer 24 | XOR | x=0, y=0 | 33 | +0.68 | +0.25 | 0.36 | 0.11 | +0.48 | +0.93 |
| an unused input, by its own class gap | from layer 24 | XOR | x=0, y=1 | 45 | -0.15 | -0.03 | 0.07 | 0.04 | +0.37 | +0.72 |
| an unused input, by its own class gap | from layer 24 | XOR | x=1, y=0 | 43 | -0.12 | -0.05 | 0.06 | 0.00 | +0.39 | +0.73 |
| an unused input, by its own class gap | from layer 24 | XOR | x=1, y=1 | 29 | +0.37 | +0.06 | 0.22 | 0.05 | +0.12 | +0.41 |
| random direction, first operand's step | from layer 0 | AND | all cells | 64 | -0.41 | +0.00 | 0.45 | 0.02 | +0.02 | +0.18 |
| random direction, first operand's step | from layer 0 | AND | cells where the answer should change | 29 | -0.95 | -0.08 | 0.93 | 0.03 | +0.02 | +0.18 |
| random direction, first operand's step | from layer 0 | AND | cells where it should stay | 35 | +0.03 | +0.07 | 0.06 | 0.00 | +0.02 | +0.11 |
| random direction, first operand's step | from layer 0 | AND | x=0, y=0 | 17 | +1.85 | +0.07 | 0.12 | 0.00 | +0.03 | +0.08 |
| random direction, first operand's step | from layer 0 | AND | x=0, y=1 | 11 | +3.67 | -0.01 | 0.82 | 0.00 | -0.00 | -0.01 |
| random direction, first operand's step | from layer 0 | AND | x=1, y=0 | 18 | -1.69 | +0.06 | 0.00 | 0.00 | -0.00 | +0.33 |
| random direction, first operand's step | from layer 0 | AND | x=1, y=1 | 18 | -3.77 | -0.12 | 1.00 | 0.06 | +0.04 | +0.33 |
| random direction, first operand's step | from layer 0 | OR | all cells | 64 | -0.06 | -0.02 | 0.52 | 0.02 | +0.02 | +0.15 |
| random direction, first operand's step | from layer 0 | OR | cells where the answer should change | 36 | -0.11 | +0.04 | 0.89 | 0.03 | +0.02 | +0.16 |
| random direction, first operand's step | from layer 0 | OR | cells where it should stay | 28 | +0.01 | -0.09 | 0.04 | 0.00 | +0.06 | +0.21 |
| random direction, first operand's step | from layer 0 | OR | x=0, y=0 | 17 | +3.89 | +0.10 | 1.00 | 0.00 | +0.03 | +0.31 |
| random direction, first operand's step | from layer 0 | OR | x=0, y=1 | 14 | +1.13 | -0.04 | 0.00 | 0.00 | -0.01 | +0.13 |
| random direction, first operand's step | from layer 0 | OR | x=1, y=0 | 19 | -3.68 | -0.01 | 0.79 | 0.05 | +0.01 | +0.14 |
| random direction, first operand's step | from layer 0 | OR | x=1, y=1 | 14 | -1.12 | -0.15 | 0.07 | 0.00 | +0.14 | +0.21 |
| random direction, first operand's step | from layer 0 | XOR | all cells | 150 | -0.06 | -0.01 | 0.79 | 0.06 | +0.03 | +0.19 |
| random direction, first operand's step | from layer 0 | XOR | cells where the answer should change | 150 | -0.06 | -0.01 | 0.79 | 0.06 | +0.03 | +0.19 |
| random direction, first operand's step | from layer 0 | XOR | x=0, y=0 | 33 | +2.69 | +0.00 | 0.97 | 0.06 | -0.01 | -0.14 |
| random direction, first operand's step | from layer 0 | XOR | x=0, y=1 | 45 | -1.18 | -0.08 | 0.61 | 0.06 | +0.04 | +0.04 |
| random direction, first operand's step | from layer 0 | XOR | x=1, y=0 | 43 | -2.23 | -0.07 | 0.77 | 0.00 | +0.04 | +0.24 |
| random direction, first operand's step | from layer 0 | XOR | x=1, y=1 | 29 | +1.78 | +0.18 | 0.90 | 0.14 | +0.09 | +0.02 |
| random direction, first operand's step | from layer 24 | AND | all cells | 64 | -0.41 | -0.00 | 0.45 | 0.02 | +0.03 | +0.22 |
| random direction, first operand's step | from layer 24 | AND | cells where the answer should change | 29 | -0.95 | -0.04 | 0.93 | 0.03 | +0.02 | +0.24 |
| random direction, first operand's step | from layer 24 | AND | cells where it should stay | 35 | +0.03 | +0.03 | 0.06 | 0.00 | +0.03 | +0.20 |
| random direction, first operand's step | from layer 24 | AND | x=0, y=0 | 17 | +1.85 | +0.10 | 0.12 | 0.00 | +0.04 | +0.01 |
| random direction, first operand's step | from layer 24 | AND | x=0, y=1 | 11 | +3.67 | +0.03 | 0.82 | 0.00 | +0.01 | +0.18 |
| random direction, first operand's step | from layer 24 | AND | x=1, y=0 | 18 | -1.69 | -0.04 | 0.00 | 0.00 | +0.03 | +0.11 |
| random direction, first operand's step | from layer 24 | AND | x=1, y=1 | 18 | -3.77 | -0.09 | 1.00 | 0.06 | +0.03 | +0.40 |
| random direction, first operand's step | from layer 24 | OR | all cells | 64 | -0.06 | -0.02 | 0.52 | 0.02 | +0.03 | +0.20 |
| random direction, first operand's step | from layer 24 | OR | cells where the answer should change | 36 | -0.11 | +0.03 | 0.89 | 0.04 | +0.03 | +0.23 |
| random direction, first operand's step | from layer 24 | OR | cells where it should stay | 28 | +0.01 | -0.08 | 0.04 | 0.00 | +0.04 | +0.13 |
| random direction, first operand's step | from layer 24 | OR | x=0, y=0 | 17 | +3.89 | +0.14 | 1.00 | 0.00 | +0.04 | +0.42 |
| random direction, first operand's step | from layer 24 | OR | x=0, y=1 | 14 | +1.13 | -0.07 | 0.00 | 0.00 | -0.02 | +0.21 |
| random direction, first operand's step | from layer 24 | OR | x=1, y=0 | 19 | -3.68 | -0.06 | 0.79 | 0.08 | +0.02 | +0.10 |
| random direction, first operand's step | from layer 24 | OR | x=1, y=1 | 14 | -1.12 | -0.09 | 0.07 | 0.00 | +0.10 | +0.23 |
| random direction, first operand's step | from layer 24 | XOR | all cells | 150 | -0.06 | -0.01 | 0.79 | 0.06 | +0.03 | +0.18 |
| random direction, first operand's step | from layer 24 | XOR | cells where the answer should change | 150 | -0.06 | -0.01 | 0.79 | 0.06 | +0.03 | +0.18 |
| random direction, first operand's step | from layer 24 | XOR | x=0, y=0 | 33 | +2.69 | +0.05 | 0.97 | 0.09 | +0.01 | -0.13 |
| random direction, first operand's step | from layer 24 | XOR | x=0, y=1 | 45 | -1.18 | -0.12 | 0.61 | 0.06 | +0.06 | +0.08 |
| random direction, first operand's step | from layer 24 | XOR | x=1, y=0 | 43 | -2.23 | -0.06 | 0.77 | 0.00 | +0.02 | +0.06 |
| random direction, first operand's step | from layer 24 | XOR | x=1, y=1 | 29 | +1.78 | +0.13 | 0.90 | 0.14 | +0.07 | +0.10 |

| direction | edit | gate | cell of the test prompt | prompts | real: mean shift | edit: mean shift | real: answers that change | edit: answers that change | slope | r |
|---|---|---|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | added at layer 24 | AND | all cells | 64 | -0.41 | -0.17 | 0.45 | 0.09 | +0.27 | +0.89 |
| first operand (class means over all lines) | added at layer 24 | AND | cells where the answer should change | 29 | -0.95 | -0.19 | 0.93 | 0.19 | +0.24 | +0.93 |
| first operand (class means over all lines) | added at layer 24 | AND | cells where it should stay | 35 | +0.03 | -0.15 | 0.06 | 0.00 | +0.35 | +0.89 |
| first operand (class means over all lines) | added at layer 24 | AND | x=0, y=0 | 17 | +1.85 | +0.68 | 0.12 | 0.00 | +0.27 | +0.45 |
| first operand (class means over all lines) | added at layer 24 | AND | x=0, y=1 | 11 | +3.67 | +1.01 | 0.82 | 0.00 | +0.27 | +0.73 |
| first operand (class means over all lines) | added at layer 24 | AND | x=1, y=0 | 18 | -1.69 | -0.94 | 0.00 | 0.00 | +0.45 | +0.54 |
| first operand (class means over all lines) | added at layer 24 | AND | x=1, y=1 | 18 | -3.77 | -0.92 | 1.00 | 0.31 | +0.23 | -0.16 |
| first operand (class means over all lines) | added at layer 24 | OR | all cells | 64 | -0.06 | +0.13 | 0.52 | 0.12 | +0.30 | +0.92 |
| first operand (class means over all lines) | added at layer 24 | OR | cells where the answer should change | 36 | -0.11 | +0.17 | 0.89 | 0.22 | +0.29 | +0.94 |
| first operand (class means over all lines) | added at layer 24 | OR | cells where it should stay | 28 | +0.01 | +0.08 | 0.04 | 0.00 | +0.48 | +0.91 |
| first operand (class means over all lines) | added at layer 24 | OR | x=0, y=0 | 17 | +3.89 | +1.39 | 1.00 | 0.35 | +0.34 | -0.20 |
| first operand (class means over all lines) | added at layer 24 | OR | x=0, y=1 | 14 | +1.13 | +0.71 | 0.00 | 0.00 | +0.59 | +0.89 |
| first operand (class means over all lines) | added at layer 24 | OR | x=1, y=0 | 19 | -3.68 | -0.92 | 0.79 | 0.11 | +0.24 | +0.57 |
| first operand (class means over all lines) | added at layer 24 | OR | x=1, y=1 | 14 | -1.12 | -0.54 | 0.07 | 0.00 | +0.36 | +0.17 |
| first operand (class means over all lines) | added at layer 24 | XOR | all cells | 150 | -0.06 | +0.19 | 0.79 | 0.12 | +0.16 | +0.78 |
| first operand (class means over all lines) | added at layer 24 | XOR | cells where the answer should change | 150 | -0.06 | +0.19 | 0.79 | 0.12 | +0.16 | +0.78 |
| first operand (class means over all lines) | added at layer 24 | XOR | x=0, y=0 | 33 | +2.69 | +0.78 | 0.97 | 0.29 | +0.25 | +0.30 |
| first operand (class means over all lines) | added at layer 24 | XOR | x=0, y=1 | 45 | -1.18 | -0.11 | 0.61 | 0.08 | +0.14 | +0.58 |
| first operand (class means over all lines) | added at layer 24 | XOR | x=1, y=0 | 43 | -2.23 | -0.07 | 0.77 | 0.00 | +0.07 | +0.64 |
| first operand (class means over all lines) | added at layer 24 | XOR | x=1, y=1 | 29 | +1.78 | +0.37 | 0.90 | 0.16 | +0.18 | +0.04 |
| second operand | added at layer 24 | AND | all cells | 64 | +0.21 | -0.02 | 0.47 | 0.16 | +0.32 | +0.90 |
| second operand | added at layer 24 | AND | cells where the answer should change | 36 | -0.01 | -0.07 | 0.83 | 0.29 | +0.29 | +0.93 |
| second operand | added at layer 24 | AND | cells where it should stay | 28 | +0.50 | +0.04 | 0.00 | 0.00 | +0.44 | +0.90 |
| second operand | added at layer 24 | AND | x=0, y=0 | 17 | +1.85 | +0.81 | 0.00 | 0.00 | +0.35 | +0.14 |
| second operand | added at layer 24 | AND | x=0, y=1 | 11 | -1.59 | -1.14 | 0.00 | 0.00 | +0.65 | +0.42 |
| second operand | added at layer 24 | AND | x=1, y=0 | 18 | +3.43 | +1.06 | 0.83 | 0.19 | +0.28 | +0.69 |
| second operand | added at layer 24 | AND | x=1, y=1 | 18 | -3.44 | -1.19 | 0.83 | 0.39 | +0.30 | +0.07 |
| second operand | added at layer 24 | OR | all cells | 64 | +0.29 | +0.16 | 0.39 | 0.11 | +0.30 | +0.88 |
| second operand | added at layer 24 | OR | cells where the answer should change | 31 | +0.50 | +0.23 | 0.81 | 0.23 | +0.28 | +0.91 |
| second operand | added at layer 24 | OR | cells where it should stay | 33 | +0.08 | +0.09 | 0.00 | 0.00 | +0.47 | +0.85 |
| second operand | added at layer 24 | OR | x=0, y=0 | 17 | +3.29 | +1.10 | 0.88 | 0.18 | +0.32 | +0.10 |
| second operand | added at layer 24 | OR | x=0, y=1 | 14 | -2.88 | -0.83 | 0.71 | 0.29 | +0.24 | -0.15 |
| second operand | added at layer 24 | OR | x=1, y=0 | 19 | +0.72 | +0.48 | 0.00 | 0.00 | +0.55 | +0.75 |
| second operand | added at layer 24 | OR | x=1, y=1 | 14 | -0.78 | -0.43 | 0.00 | 0.00 | +0.36 | -0.72 |
| second operand | added at layer 24 | XOR | all cells | 150 | -0.10 | +0.17 | 0.79 | 0.16 | +0.16 | +0.75 |
| second operand | added at layer 24 | XOR | cells where the answer should change | 150 | -0.10 | +0.17 | 0.79 | 0.16 | +0.16 | +0.75 |
| second operand | added at layer 24 | XOR | x=0, y=0 | 33 | +2.42 | +0.82 | 1.00 | 0.29 | +0.28 | +0.36 |
| second operand | added at layer 24 | XOR | x=0, y=1 | 45 | -1.86 | -0.13 | 0.76 | 0.18 | +0.07 | +0.25 |
| second operand | added at layer 24 | XOR | x=1, y=0 | 43 | -1.58 | -0.19 | 0.60 | 0.03 | +0.10 | +0.34 |
| second operand | added at layer 24 | XOR | x=1, y=1 | 29 | +1.98 | +0.42 | 0.86 | 0.19 | +0.17 | +0.24 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | all cells | 64 | -0.41 | -0.28 | 0.45 | 0.11 | +0.30 | +0.85 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | cells where the answer should change | 29 | -0.95 | -0.30 | 0.93 | 0.24 | +0.26 | +0.88 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | cells where it should stay | 35 | +0.03 | -0.26 | 0.06 | 0.00 | +0.42 | +0.88 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | x=0, y=0 | 17 | +1.85 | +0.71 | 0.12 | 0.00 | +0.28 | +0.29 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | x=0, y=1 | 11 | +3.67 | +1.00 | 0.82 | 0.00 | +0.27 | +0.59 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | x=1, y=0 | 18 | -1.69 | -1.18 | 0.00 | 0.00 | +0.59 | +0.64 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | x=1, y=1 | 18 | -3.77 | -1.10 | 1.00 | 0.39 | +0.26 | -0.30 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | all cells | 64 | -0.06 | +0.18 | 0.52 | 0.09 | +0.28 | +0.88 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | cells where the answer should change | 36 | -0.11 | +0.19 | 0.89 | 0.15 | +0.26 | +0.91 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | cells where it should stay | 28 | +0.01 | +0.16 | 0.04 | 0.00 | +0.51 | +0.89 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | x=0, y=0 | 17 | +3.89 | +1.26 | 1.00 | 0.21 | +0.32 | +0.38 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | x=0, y=1 | 14 | +1.13 | +0.76 | 0.00 | 0.00 | +0.70 | +0.91 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | x=1, y=0 | 19 | -3.68 | -0.76 | 0.79 | 0.11 | +0.20 | +0.48 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | x=1, y=1 | 14 | -1.12 | -0.44 | 0.07 | 0.00 | +0.32 | +0.33 |
| first operand, from other gate lines that use the same input line | added at layer 24 | XOR | all cells | 150 | -0.06 | +0.22 | 0.79 | 0.12 | +0.16 | +0.75 |
| first operand, from other gate lines that use the same input line | added at layer 24 | XOR | cells where the answer should change | 150 | -0.06 | +0.22 | 0.79 | 0.12 | +0.16 | +0.75 |
| first operand, from other gate lines that use the same input line | added at layer 24 | XOR | x=0, y=0 | 33 | +2.69 | +0.81 | 0.97 | 0.32 | +0.25 | +0.17 |
| first operand, from other gate lines that use the same input line | added at layer 24 | XOR | x=0, y=1 | 45 | -1.18 | -0.11 | 0.61 | 0.08 | +0.14 | +0.59 |
| first operand, from other gate lines that use the same input line | added at layer 24 | XOR | x=1, y=0 | 43 | -2.23 | -0.02 | 0.77 | 0.00 | +0.06 | +0.65 |
| first operand, from other gate lines that use the same input line | added at layer 24 | XOR | x=1, y=1 | 29 | +1.78 | +0.41 | 0.90 | 0.16 | +0.21 | +0.16 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | all cells | 64 | -0.41 | -0.17 | 0.45 | 0.09 | +0.29 | +0.87 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | cells where the answer should change | 29 | -0.95 | -0.20 | 0.93 | 0.21 | +0.27 | +0.91 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | cells where it should stay | 35 | +0.03 | -0.14 | 0.06 | 0.00 | +0.36 | +0.84 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | x=0, y=0 | 17 | +1.85 | +0.74 | 0.12 | 0.00 | +0.29 | +0.25 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | x=0, y=1 | 11 | +3.67 | +1.14 | 0.82 | 0.00 | +0.30 | +0.30 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | x=1, y=0 | 18 | -1.69 | -0.97 | 0.00 | 0.00 | +0.45 | +0.11 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | x=1, y=1 | 18 | -3.77 | -1.01 | 1.00 | 0.33 | +0.25 | -0.10 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | all cells | 64 | -0.06 | +0.06 | 0.52 | 0.10 | +0.28 | +0.89 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | cells where the answer should change | 36 | -0.11 | +0.07 | 0.89 | 0.18 | +0.27 | +0.90 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | cells where it should stay | 28 | +0.01 | +0.06 | 0.04 | 0.00 | +0.43 | +0.89 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | x=0, y=0 | 17 | +3.89 | +1.21 | 1.00 | 0.26 | +0.29 | -0.36 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | x=0, y=1 | 14 | +1.13 | +0.61 | 0.00 | 0.00 | +0.52 | +0.77 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | x=1, y=0 | 19 | -3.68 | -0.95 | 0.79 | 0.11 | +0.25 | +0.45 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | x=1, y=1 | 14 | -1.12 | -0.48 | 0.07 | 0.00 | +0.33 | +0.27 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | XOR | all cells | 150 | -0.06 | +0.20 | 0.79 | 0.12 | +0.17 | +0.77 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | XOR | cells where the answer should change | 150 | -0.06 | +0.20 | 0.79 | 0.12 | +0.17 | +0.77 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | XOR | x=0, y=0 | 33 | +2.69 | +0.80 | 0.97 | 0.26 | +0.25 | +0.30 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | XOR | x=0, y=1 | 45 | -1.18 | -0.11 | 0.61 | 0.08 | +0.15 | +0.62 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | XOR | x=1, y=0 | 43 | -2.23 | -0.07 | 0.77 | 0.00 | +0.08 | +0.65 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | XOR | x=1, y=1 | 29 | +1.78 | +0.39 | 0.90 | 0.21 | +0.19 | -0.02 |
| an unused input, by its own class gap | added at layer 24 | AND | all cells | 64 | -0.10 | -0.05 | 0.08 | 0.02 | +0.37 | +0.84 |
| an unused input, by its own class gap | added at layer 24 | AND | cells where it should stay | 64 | -0.10 | -0.05 | 0.08 | 0.02 | +0.37 | +0.84 |
| an unused input, by its own class gap | added at layer 24 | AND | x=0, y=0 | 17 | -0.16 | -0.07 | 0.00 | 0.00 | +0.46 | +0.93 |
| an unused input, by its own class gap | added at layer 24 | AND | x=0, y=1 | 11 | +0.57 | +0.17 | 0.00 | 0.00 | +0.40 | +0.82 |
| an unused input, by its own class gap | added at layer 24 | AND | x=1, y=0 | 18 | -0.15 | -0.08 | 0.06 | 0.00 | +0.37 | +0.83 |
| an unused input, by its own class gap | added at layer 24 | AND | x=1, y=1 | 18 | -0.40 | -0.14 | 0.22 | 0.06 | +0.25 | +0.84 |
| an unused input, by its own class gap | added at layer 24 | OR | all cells | 64 | +0.14 | -0.02 | 0.06 | 0.00 | +0.30 | +0.85 |
| an unused input, by its own class gap | added at layer 24 | OR | cells where it should stay | 64 | +0.14 | -0.02 | 0.06 | 0.00 | +0.30 | +0.85 |
| an unused input, by its own class gap | added at layer 24 | OR | x=0, y=0 | 17 | +0.39 | +0.05 | 0.18 | 0.00 | +0.33 | +0.94 |
| an unused input, by its own class gap | added at layer 24 | OR | x=0, y=1 | 14 | -0.07 | -0.15 | 0.07 | 0.00 | +0.32 | +0.61 |
| an unused input, by its own class gap | added at layer 24 | OR | x=1, y=0 | 19 | -0.03 | -0.01 | 0.00 | 0.00 | +0.22 | +0.74 |
| an unused input, by its own class gap | added at layer 24 | OR | x=1, y=1 | 14 | +0.27 | +0.01 | 0.00 | 0.00 | +0.02 | +0.10 |
| an unused input, by its own class gap | added at layer 24 | XOR | all cells | 150 | +0.14 | +0.03 | 0.16 | 0.04 | +0.25 | +0.76 |
| an unused input, by its own class gap | added at layer 24 | XOR | cells where it should stay | 150 | +0.14 | +0.03 | 0.16 | 0.04 | +0.25 | +0.76 |
| an unused input, by its own class gap | added at layer 24 | XOR | x=0, y=0 | 33 | +0.68 | +0.20 | 0.36 | 0.11 | +0.30 | +0.90 |
| an unused input, by its own class gap | added at layer 24 | XOR | x=0, y=1 | 45 | -0.15 | -0.01 | 0.07 | 0.04 | +0.27 | +0.71 |
| an unused input, by its own class gap | added at layer 24 | XOR | x=1, y=0 | 43 | -0.12 | -0.03 | 0.06 | 0.00 | +0.24 | +0.68 |
| an unused input, by its own class gap | added at layer 24 | XOR | x=1, y=1 | 29 | +0.37 | -0.03 | 0.22 | 0.02 | +0.05 | +0.40 |
| random direction, first operand's step | added at layer 24 | AND | all cells | 64 | -0.41 | +0.00 | 0.45 | 0.01 | +0.01 | +0.15 |
| random direction, first operand's step | added at layer 24 | AND | cells where the answer should change | 29 | -0.95 | -0.04 | 0.93 | 0.02 | +0.01 | +0.22 |
| random direction, first operand's step | added at layer 24 | AND | cells where it should stay | 35 | +0.03 | +0.04 | 0.06 | 0.00 | -0.01 | -0.09 |
| random direction, first operand's step | added at layer 24 | AND | x=0, y=0 | 17 | +1.85 | +0.04 | 0.12 | 0.00 | +0.01 | -0.05 |
| random direction, first operand's step | added at layer 24 | AND | x=0, y=1 | 11 | +3.67 | -0.01 | 0.82 | 0.00 | -0.00 | -0.02 |
| random direction, first operand's step | added at layer 24 | AND | x=1, y=0 | 18 | -1.69 | +0.04 | 0.00 | 0.00 | -0.03 | -0.24 |
| random direction, first operand's step | added at layer 24 | AND | x=1, y=1 | 18 | -3.77 | -0.06 | 1.00 | 0.03 | +0.02 | +0.60 |
| random direction, first operand's step | added at layer 24 | OR | all cells | 64 | -0.06 | -0.03 | 0.52 | 0.00 | +0.00 | +0.05 |
| random direction, first operand's step | added at layer 24 | OR | cells where the answer should change | 36 | -0.11 | -0.01 | 0.89 | 0.00 | +0.00 | +0.03 |
| random direction, first operand's step | added at layer 24 | OR | cells where it should stay | 28 | +0.01 | -0.06 | 0.04 | 0.00 | +0.03 | +0.18 |
| random direction, first operand's step | added at layer 24 | OR | x=0, y=0 | 17 | +3.89 | -0.01 | 1.00 | 0.00 | +0.00 | +0.55 |
| random direction, first operand's step | added at layer 24 | OR | x=0, y=1 | 14 | +1.13 | -0.06 | 0.00 | 0.00 | -0.01 | +0.39 |
| random direction, first operand's step | added at layer 24 | OR | x=1, y=0 | 19 | -3.68 | -0.01 | 0.79 | 0.00 | +0.00 | -0.04 |
| random direction, first operand's step | added at layer 24 | OR | x=1, y=1 | 14 | -1.12 | -0.05 | 0.07 | 0.00 | +0.06 | +0.40 |
| random direction, first operand's step | added at layer 24 | XOR | all cells | 150 | -0.06 | -0.01 | 0.79 | 0.03 | +0.01 | +0.11 |
| random direction, first operand's step | added at layer 24 | XOR | cells where the answer should change | 150 | -0.06 | -0.01 | 0.79 | 0.03 | +0.01 | +0.11 |
| random direction, first operand's step | added at layer 24 | XOR | x=0, y=0 | 33 | +2.69 | +0.01 | 0.97 | 0.03 | -0.00 | -0.21 |
| random direction, first operand's step | added at layer 24 | XOR | x=0, y=1 | 45 | -1.18 | -0.04 | 0.61 | 0.03 | +0.01 | -0.04 |
| random direction, first operand's step | added at layer 24 | XOR | x=1, y=0 | 43 | -2.23 | -0.03 | 0.77 | 0.00 | +0.01 | +0.11 |
| random direction, first operand's step | added at layer 24 | XOR | x=1, y=1 | 29 | +1.78 | +0.04 | 0.90 | 0.05 | +0.03 | +0.17 |

### Pretrained LM: the edit against the prompt with the variable really flipped (lm_addonce_coder3b_allcells.json; 278 test prompts)

For each test prompt the run also holds the prompt in which the variable has its other value. 'real' is the unedited model on that prompt, 'edit' is the model on the test prompt with the coordinate moved. Shifts are changes of the logit difference from the unedited test prompt; 'answers that change' counts a logit difference of exactly 0 as one half. 'slope' is the least-squares slope of the edit's shift on the real shift over the prompts of the row, and 'r' their correlation.

| direction | edit | gate | cell of the test prompt | prompts | real: mean shift | edit: mean shift | real: answers that change | edit: answers that change | slope | r |
|---|---|---|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | added at layer 24 | AND | all cells | 64 | -0.41 | -0.17 | 0.45 | 0.09 | +0.27 | +0.89 |
| first operand (class means over all lines) | added at layer 24 | AND | cells where the answer should change | 29 | -0.95 | -0.19 | 0.93 | 0.19 | +0.24 | +0.93 |
| first operand (class means over all lines) | added at layer 24 | AND | cells where it should stay | 35 | +0.03 | -0.15 | 0.06 | 0.00 | +0.35 | +0.89 |
| first operand (class means over all lines) | added at layer 24 | AND | x=0, y=0 | 17 | +1.85 | +0.68 | 0.12 | 0.00 | +0.27 | +0.45 |
| first operand (class means over all lines) | added at layer 24 | AND | x=0, y=1 | 11 | +3.67 | +1.01 | 0.82 | 0.00 | +0.27 | +0.73 |
| first operand (class means over all lines) | added at layer 24 | AND | x=1, y=0 | 18 | -1.69 | -0.94 | 0.00 | 0.00 | +0.45 | +0.54 |
| first operand (class means over all lines) | added at layer 24 | AND | x=1, y=1 | 18 | -3.77 | -0.92 | 1.00 | 0.31 | +0.23 | -0.16 |
| first operand (class means over all lines) | added at layer 24 | OR | all cells | 64 | -0.06 | +0.13 | 0.52 | 0.12 | +0.30 | +0.92 |
| first operand (class means over all lines) | added at layer 24 | OR | cells where the answer should change | 36 | -0.11 | +0.17 | 0.89 | 0.22 | +0.29 | +0.94 |
| first operand (class means over all lines) | added at layer 24 | OR | cells where it should stay | 28 | +0.01 | +0.08 | 0.04 | 0.00 | +0.48 | +0.91 |
| first operand (class means over all lines) | added at layer 24 | OR | x=0, y=0 | 17 | +3.89 | +1.39 | 1.00 | 0.35 | +0.34 | -0.20 |
| first operand (class means over all lines) | added at layer 24 | OR | x=0, y=1 | 14 | +1.13 | +0.71 | 0.00 | 0.00 | +0.59 | +0.89 |
| first operand (class means over all lines) | added at layer 24 | OR | x=1, y=0 | 19 | -3.68 | -0.92 | 0.79 | 0.11 | +0.24 | +0.57 |
| first operand (class means over all lines) | added at layer 24 | OR | x=1, y=1 | 14 | -1.12 | -0.54 | 0.07 | 0.00 | +0.36 | +0.17 |
| first operand (class means over all lines) | added at layer 24 | XOR | all cells | 150 | -0.06 | +0.19 | 0.79 | 0.12 | +0.16 | +0.78 |
| first operand (class means over all lines) | added at layer 24 | XOR | cells where the answer should change | 150 | -0.06 | +0.19 | 0.79 | 0.12 | +0.16 | +0.78 |
| first operand (class means over all lines) | added at layer 24 | XOR | x=0, y=0 | 33 | +2.69 | +0.78 | 0.97 | 0.29 | +0.25 | +0.30 |
| first operand (class means over all lines) | added at layer 24 | XOR | x=0, y=1 | 45 | -1.18 | -0.11 | 0.61 | 0.08 | +0.14 | +0.58 |
| first operand (class means over all lines) | added at layer 24 | XOR | x=1, y=0 | 43 | -2.23 | -0.07 | 0.77 | 0.00 | +0.07 | +0.64 |
| first operand (class means over all lines) | added at layer 24 | XOR | x=1, y=1 | 29 | +1.78 | +0.37 | 0.90 | 0.16 | +0.18 | +0.04 |
| first operand (class means over all lines) | added at layer 26 | AND | all cells | 64 | -0.41 | -0.36 | 0.45 | 0.19 | +0.48 | +0.93 |
| first operand (class means over all lines) | added at layer 26 | AND | cells where the answer should change | 29 | -0.95 | -0.62 | 0.93 | 0.41 | +0.45 | +0.97 |
| first operand (class means over all lines) | added at layer 26 | AND | cells where it should stay | 35 | +0.03 | -0.15 | 0.06 | 0.00 | +0.57 | +0.89 |
| first operand (class means over all lines) | added at layer 26 | AND | x=0, y=0 | 17 | +1.85 | +1.21 | 0.12 | 0.00 | +0.47 | +0.54 |
| first operand (class means over all lines) | added at layer 26 | AND | x=0, y=1 | 11 | +3.67 | +1.51 | 0.82 | 0.00 | +0.40 | +0.70 |
| first operand (class means over all lines) | added at layer 26 | AND | x=1, y=0 | 18 | -1.69 | -1.43 | 0.00 | 0.00 | +0.68 | +0.61 |
| first operand (class means over all lines) | added at layer 26 | AND | x=1, y=1 | 18 | -3.77 | -1.92 | 1.00 | 0.67 | +0.48 | +0.14 |
| first operand (class means over all lines) | added at layer 26 | OR | all cells | 64 | -0.06 | +0.07 | 0.52 | 0.16 | +0.38 | +0.89 |
| first operand (class means over all lines) | added at layer 26 | OR | cells where the answer should change | 36 | -0.11 | +0.10 | 0.89 | 0.29 | +0.35 | +0.93 |
| first operand (class means over all lines) | added at layer 26 | OR | cells where it should stay | 28 | +0.01 | +0.04 | 0.04 | 0.00 | +0.77 | +0.91 |
| first operand (class means over all lines) | added at layer 26 | OR | x=0, y=0 | 17 | +3.89 | +1.58 | 1.00 | 0.47 | +0.39 | -0.25 |
| first operand (class means over all lines) | added at layer 26 | OR | x=0, y=1 | 14 | +1.13 | +1.09 | 0.00 | 0.00 | +0.88 | +0.88 |
| first operand (class means over all lines) | added at layer 26 | OR | x=1, y=0 | 19 | -3.68 | -1.22 | 0.79 | 0.13 | +0.31 | +0.45 |
| first operand (class means over all lines) | added at layer 26 | OR | x=1, y=1 | 14 | -1.12 | -1.02 | 0.07 | 0.00 | +0.67 | +0.17 |
| first operand (class means over all lines) | added at layer 26 | XOR | all cells | 150 | -0.06 | +0.18 | 0.79 | 0.15 | +0.18 | +0.79 |
| first operand (class means over all lines) | added at layer 26 | XOR | cells where the answer should change | 150 | -0.06 | +0.18 | 0.79 | 0.15 | +0.18 | +0.79 |
| first operand (class means over all lines) | added at layer 26 | XOR | x=0, y=0 | 33 | +2.69 | +0.81 | 0.97 | 0.35 | +0.25 | +0.19 |
| first operand (class means over all lines) | added at layer 26 | XOR | x=0, y=1 | 45 | -1.18 | -0.03 | 0.61 | 0.08 | +0.12 | +0.54 |
| first operand (class means over all lines) | added at layer 26 | XOR | x=1, y=0 | 43 | -2.23 | -0.25 | 0.77 | 0.01 | +0.13 | +0.63 |
| first operand (class means over all lines) | added at layer 26 | XOR | x=1, y=1 | 29 | +1.78 | +0.44 | 0.90 | 0.22 | +0.22 | +0.18 |
| first operand (class means over all lines) | added at layer 28 | AND | all cells | 64 | -0.41 | -0.19 | 0.45 | 0.12 | +0.39 | +0.83 |
| first operand (class means over all lines) | added at layer 28 | AND | cells where the answer should change | 29 | -0.95 | -0.34 | 0.93 | 0.28 | +0.32 | +0.96 |
| first operand (class means over all lines) | added at layer 28 | AND | cells where it should stay | 35 | +0.03 | -0.06 | 0.06 | 0.00 | +0.60 | +0.82 |
| first operand (class means over all lines) | added at layer 28 | AND | x=0, y=0 | 17 | +1.85 | +1.50 | 0.12 | 0.00 | +0.55 | -0.22 |
| first operand (class means over all lines) | added at layer 28 | AND | x=0, y=1 | 11 | +3.67 | +1.19 | 0.82 | 0.00 | +0.31 | +0.48 |
| first operand (class means over all lines) | added at layer 28 | AND | x=1, y=0 | 18 | -1.69 | -1.53 | 0.00 | 0.00 | +0.67 | -0.39 |
| first operand (class means over all lines) | added at layer 28 | AND | x=1, y=1 | 18 | -3.77 | -1.28 | 1.00 | 0.44 | +0.32 | -0.05 |
| first operand (class means over all lines) | added at layer 28 | OR | all cells | 64 | -0.06 | -0.02 | 0.52 | 0.07 | +0.33 | +0.86 |
| first operand (class means over all lines) | added at layer 28 | OR | cells where the answer should change | 36 | -0.11 | -0.07 | 0.89 | 0.12 | +0.29 | +0.96 |
| first operand (class means over all lines) | added at layer 28 | OR | cells where it should stay | 28 | +0.01 | +0.04 | 0.04 | 0.00 | +0.73 | +0.85 |
| first operand (class means over all lines) | added at layer 28 | OR | x=0, y=0 | 17 | +3.89 | +1.18 | 1.00 | 0.15 | +0.29 | +0.14 |
| first operand (class means over all lines) | added at layer 28 | OR | x=0, y=1 | 14 | +1.13 | +1.14 | 0.00 | 0.00 | +0.79 | +0.27 |
| first operand (class means over all lines) | added at layer 28 | OR | x=1, y=0 | 19 | -3.68 | -1.18 | 0.79 | 0.11 | +0.29 | +0.32 |
| first operand (class means over all lines) | added at layer 28 | OR | x=1, y=1 | 14 | -1.12 | -1.05 | 0.07 | 0.00 | +0.67 | -0.32 |
| first operand (class means over all lines) | added at layer 28 | XOR | all cells | 150 | -0.06 | +0.15 | 0.79 | 0.21 | +0.29 | +0.87 |
| first operand (class means over all lines) | added at layer 28 | XOR | cells where the answer should change | 150 | -0.06 | +0.15 | 0.79 | 0.21 | +0.29 | +0.87 |
| first operand (class means over all lines) | added at layer 28 | XOR | x=0, y=0 | 33 | +2.69 | +1.09 | 0.97 | 0.50 | +0.36 | +0.57 |
| first operand (class means over all lines) | added at layer 28 | XOR | x=0, y=1 | 45 | -1.18 | -0.31 | 0.61 | 0.13 | +0.29 | +0.64 |
| first operand (class means over all lines) | added at layer 28 | XOR | x=1, y=0 | 43 | -2.23 | -0.44 | 0.77 | 0.05 | +0.20 | +0.66 |
| first operand (class means over all lines) | added at layer 28 | XOR | x=1, y=1 | 29 | +1.78 | +0.65 | 0.90 | 0.26 | +0.33 | +0.39 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | all cells | 64 | -0.41 | -0.28 | 0.45 | 0.11 | +0.30 | +0.85 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | cells where the answer should change | 29 | -0.95 | -0.30 | 0.93 | 0.24 | +0.26 | +0.88 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | cells where it should stay | 35 | +0.03 | -0.26 | 0.06 | 0.00 | +0.42 | +0.88 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | x=0, y=0 | 17 | +1.85 | +0.71 | 0.12 | 0.00 | +0.28 | +0.29 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | x=0, y=1 | 11 | +3.67 | +1.00 | 0.82 | 0.00 | +0.27 | +0.59 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | x=1, y=0 | 18 | -1.69 | -1.18 | 0.00 | 0.00 | +0.59 | +0.64 |
| first operand, from other gate lines that use the same input line | added at layer 24 | AND | x=1, y=1 | 18 | -3.77 | -1.10 | 1.00 | 0.39 | +0.26 | -0.30 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | all cells | 64 | -0.06 | +0.18 | 0.52 | 0.09 | +0.28 | +0.88 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | cells where the answer should change | 36 | -0.11 | +0.19 | 0.89 | 0.15 | +0.26 | +0.91 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | cells where it should stay | 28 | +0.01 | +0.16 | 0.04 | 0.00 | +0.51 | +0.89 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | x=0, y=0 | 17 | +3.89 | +1.26 | 1.00 | 0.21 | +0.32 | +0.38 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | x=0, y=1 | 14 | +1.13 | +0.76 | 0.00 | 0.00 | +0.70 | +0.91 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | x=1, y=0 | 19 | -3.68 | -0.76 | 0.79 | 0.11 | +0.20 | +0.48 |
| first operand, from other gate lines that use the same input line | added at layer 24 | OR | x=1, y=1 | 14 | -1.12 | -0.44 | 0.07 | 0.00 | +0.32 | +0.33 |
| first operand, from other gate lines that use the same input line | added at layer 24 | XOR | all cells | 150 | -0.06 | +0.22 | 0.79 | 0.12 | +0.16 | +0.75 |
| first operand, from other gate lines that use the same input line | added at layer 24 | XOR | cells where the answer should change | 150 | -0.06 | +0.22 | 0.79 | 0.12 | +0.16 | +0.75 |
| first operand, from other gate lines that use the same input line | added at layer 24 | XOR | x=0, y=0 | 33 | +2.69 | +0.81 | 0.97 | 0.32 | +0.25 | +0.17 |
| first operand, from other gate lines that use the same input line | added at layer 24 | XOR | x=0, y=1 | 45 | -1.18 | -0.11 | 0.61 | 0.08 | +0.14 | +0.59 |
| first operand, from other gate lines that use the same input line | added at layer 24 | XOR | x=1, y=0 | 43 | -2.23 | -0.02 | 0.77 | 0.00 | +0.06 | +0.65 |
| first operand, from other gate lines that use the same input line | added at layer 24 | XOR | x=1, y=1 | 29 | +1.78 | +0.41 | 0.90 | 0.16 | +0.21 | +0.16 |
| first operand, from other gate lines that use the same input line | added at layer 26 | AND | all cells | 64 | -0.41 | -0.43 | 0.45 | 0.18 | +0.49 | +0.89 |
| first operand, from other gate lines that use the same input line | added at layer 26 | AND | cells where the answer should change | 29 | -0.95 | -0.69 | 0.93 | 0.40 | +0.44 | +0.92 |
| first operand, from other gate lines that use the same input line | added at layer 26 | AND | cells where it should stay | 35 | +0.03 | -0.22 | 0.06 | 0.00 | +0.65 | +0.89 |
| first operand, from other gate lines that use the same input line | added at layer 26 | AND | x=0, y=0 | 17 | +1.85 | +1.29 | 0.12 | 0.00 | +0.50 | +0.17 |
| first operand, from other gate lines that use the same input line | added at layer 26 | AND | x=0, y=1 | 11 | +3.67 | +1.39 | 0.82 | 0.00 | +0.36 | +0.49 |
| first operand, from other gate lines that use the same input line | added at layer 26 | AND | x=1, y=0 | 18 | -1.69 | -1.65 | 0.00 | 0.00 | +0.83 | +0.83 |
| first operand, from other gate lines that use the same input line | added at layer 26 | AND | x=1, y=1 | 18 | -3.77 | -1.96 | 1.00 | 0.64 | +0.48 | -0.10 |
| first operand, from other gate lines that use the same input line | added at layer 26 | OR | all cells | 64 | -0.06 | +0.11 | 0.52 | 0.11 | +0.33 | +0.87 |
| first operand, from other gate lines that use the same input line | added at layer 26 | OR | cells where the answer should change | 36 | -0.11 | +0.09 | 0.89 | 0.19 | +0.30 | +0.91 |
| first operand, from other gate lines that use the same input line | added at layer 26 | OR | cells where it should stay | 28 | +0.01 | +0.14 | 0.04 | 0.00 | +0.73 | +0.93 |
| first operand, from other gate lines that use the same input line | added at layer 26 | OR | x=0, y=0 | 17 | +3.89 | +1.35 | 1.00 | 0.24 | +0.34 | +0.29 |
| first operand, from other gate lines that use the same input line | added at layer 26 | OR | x=0, y=1 | 14 | +1.13 | +1.04 | 0.00 | 0.00 | +0.90 | +0.87 |
| first operand, from other gate lines that use the same input line | added at layer 26 | OR | x=1, y=0 | 19 | -3.68 | -1.03 | 0.79 | 0.16 | +0.26 | +0.37 |
| first operand, from other gate lines that use the same input line | added at layer 26 | OR | x=1, y=1 | 14 | -1.12 | -0.76 | 0.07 | 0.00 | +0.56 | +0.52 |
| first operand, from other gate lines that use the same input line | added at layer 26 | XOR | all cells | 150 | -0.06 | +0.19 | 0.79 | 0.12 | +0.18 | +0.77 |
| first operand, from other gate lines that use the same input line | added at layer 26 | XOR | cells where the answer should change | 150 | -0.06 | +0.19 | 0.79 | 0.12 | +0.18 | +0.77 |
| first operand, from other gate lines that use the same input line | added at layer 26 | XOR | x=0, y=0 | 33 | +2.69 | +0.79 | 0.97 | 0.27 | +0.24 | +0.06 |
| first operand, from other gate lines that use the same input line | added at layer 26 | XOR | x=0, y=1 | 45 | -1.18 | -0.08 | 0.61 | 0.06 | +0.16 | +0.65 |
| first operand, from other gate lines that use the same input line | added at layer 26 | XOR | x=1, y=0 | 43 | -2.23 | -0.19 | 0.77 | 0.00 | +0.11 | +0.59 |
| first operand, from other gate lines that use the same input line | added at layer 26 | XOR | x=1, y=1 | 29 | +1.78 | +0.51 | 0.90 | 0.24 | +0.27 | +0.31 |
| first operand, from other gate lines that use the same input line | added at layer 28 | AND | all cells | 64 | -0.41 | -0.20 | 0.45 | 0.10 | +0.38 | +0.78 |
| first operand, from other gate lines that use the same input line | added at layer 28 | AND | cells where the answer should change | 29 | -0.95 | -0.29 | 0.93 | 0.22 | +0.29 | +0.88 |
| first operand, from other gate lines that use the same input line | added at layer 28 | AND | cells where it should stay | 35 | +0.03 | -0.13 | 0.06 | 0.00 | +0.64 | +0.82 |
| first operand, from other gate lines that use the same input line | added at layer 28 | AND | x=0, y=0 | 17 | +1.85 | +1.48 | 0.12 | 0.00 | +0.55 | -0.05 |
| first operand, from other gate lines that use the same input line | added at layer 28 | AND | x=0, y=1 | 11 | +3.67 | +1.14 | 0.82 | 0.00 | +0.30 | +0.41 |
| first operand, from other gate lines that use the same input line | added at layer 28 | AND | x=1, y=0 | 18 | -1.69 | -1.65 | 0.00 | 0.00 | +0.75 | +0.14 |
| first operand, from other gate lines that use the same input line | added at layer 28 | AND | x=1, y=1 | 18 | -3.77 | -1.17 | 1.00 | 0.36 | +0.29 | +0.01 |
| first operand, from other gate lines that use the same input line | added at layer 28 | OR | all cells | 64 | -0.06 | +0.05 | 0.52 | 0.06 | +0.28 | +0.82 |
| first operand, from other gate lines that use the same input line | added at layer 28 | OR | cells where the answer should change | 36 | -0.11 | -0.04 | 0.89 | 0.11 | +0.24 | +0.89 |
| first operand, from other gate lines that use the same input line | added at layer 28 | OR | cells where it should stay | 28 | +0.01 | +0.16 | 0.04 | 0.00 | +0.69 | +0.91 |
| first operand, from other gate lines that use the same input line | added at layer 28 | OR | x=0, y=0 | 17 | +3.89 | +0.96 | 1.00 | 0.15 | +0.25 | +0.50 |
| first operand, from other gate lines that use the same input line | added at layer 28 | OR | x=0, y=1 | 14 | +1.13 | +1.05 | 0.00 | 0.00 | +0.83 | +0.72 |
| first operand, from other gate lines that use the same input line | added at layer 28 | OR | x=1, y=0 | 19 | -3.68 | -0.93 | 0.79 | 0.08 | +0.23 | +0.24 |
| first operand, from other gate lines that use the same input line | added at layer 28 | OR | x=1, y=1 | 14 | -1.12 | -0.74 | 0.07 | 0.00 | +0.55 | +0.48 |
| first operand, from other gate lines that use the same input line | added at layer 28 | XOR | all cells | 150 | -0.06 | +0.16 | 0.79 | 0.17 | +0.25 | +0.85 |
| first operand, from other gate lines that use the same input line | added at layer 28 | XOR | cells where the answer should change | 150 | -0.06 | +0.16 | 0.79 | 0.17 | +0.25 | +0.85 |
| first operand, from other gate lines that use the same input line | added at layer 28 | XOR | x=0, y=0 | 33 | +2.69 | +0.92 | 0.97 | 0.38 | +0.30 | +0.50 |
| first operand, from other gate lines that use the same input line | added at layer 28 | XOR | x=0, y=1 | 45 | -1.18 | -0.31 | 0.61 | 0.16 | +0.31 | +0.80 |
| first operand, from other gate lines that use the same input line | added at layer 28 | XOR | x=1, y=0 | 43 | -2.23 | -0.25 | 0.77 | 0.02 | +0.14 | +0.63 |
| first operand, from other gate lines that use the same input line | added at layer 28 | XOR | x=1, y=1 | 29 | +1.78 | +0.63 | 0.90 | 0.19 | +0.36 | +0.65 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | all cells | 64 | -0.41 | -0.17 | 0.45 | 0.09 | +0.29 | +0.87 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | cells where the answer should change | 29 | -0.95 | -0.20 | 0.93 | 0.21 | +0.27 | +0.91 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | cells where it should stay | 35 | +0.03 | -0.14 | 0.06 | 0.00 | +0.36 | +0.84 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | x=0, y=0 | 17 | +1.85 | +0.74 | 0.12 | 0.00 | +0.29 | +0.25 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | x=0, y=1 | 11 | +3.67 | +1.14 | 0.82 | 0.00 | +0.30 | +0.30 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | x=1, y=0 | 18 | -1.69 | -0.97 | 0.00 | 0.00 | +0.45 | +0.11 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | AND | x=1, y=1 | 18 | -3.77 | -1.01 | 1.00 | 0.33 | +0.25 | -0.10 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | all cells | 64 | -0.06 | +0.06 | 0.52 | 0.10 | +0.28 | +0.89 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | cells where the answer should change | 36 | -0.11 | +0.07 | 0.89 | 0.18 | +0.27 | +0.90 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | cells where it should stay | 28 | +0.01 | +0.06 | 0.04 | 0.00 | +0.43 | +0.89 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | x=0, y=0 | 17 | +3.89 | +1.21 | 1.00 | 0.26 | +0.29 | -0.36 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | x=0, y=1 | 14 | +1.13 | +0.61 | 0.00 | 0.00 | +0.52 | +0.77 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | x=1, y=0 | 19 | -3.68 | -0.95 | 0.79 | 0.11 | +0.25 | +0.45 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | OR | x=1, y=1 | 14 | -1.12 | -0.48 | 0.07 | 0.00 | +0.33 | +0.27 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | XOR | all cells | 150 | -0.06 | +0.20 | 0.79 | 0.12 | +0.17 | +0.77 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | XOR | cells where the answer should change | 150 | -0.06 | +0.20 | 0.79 | 0.12 | +0.17 | +0.77 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | XOR | x=0, y=0 | 33 | +2.69 | +0.80 | 0.97 | 0.26 | +0.25 | +0.30 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | XOR | x=0, y=1 | 45 | -1.18 | -0.11 | 0.61 | 0.08 | +0.15 | +0.62 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | XOR | x=1, y=0 | 43 | -2.23 | -0.07 | 0.77 | 0.00 | +0.08 | +0.65 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 24 | XOR | x=1, y=1 | 29 | +1.78 | +0.39 | 0.90 | 0.21 | +0.19 | -0.02 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | AND | all cells | 64 | -0.41 | -0.32 | 0.45 | 0.16 | +0.47 | +0.91 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | AND | cells where the answer should change | 29 | -0.95 | -0.57 | 0.93 | 0.34 | +0.45 | +0.96 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | AND | cells where it should stay | 35 | +0.03 | -0.11 | 0.06 | 0.00 | +0.55 | +0.85 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | AND | x=0, y=0 | 17 | +1.85 | +1.23 | 0.12 | 0.00 | +0.48 | +0.32 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | AND | x=0, y=1 | 11 | +3.67 | +1.56 | 0.82 | 0.00 | +0.40 | +0.33 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | AND | x=1, y=0 | 18 | -1.69 | -1.38 | 0.00 | 0.00 | +0.63 | +0.09 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | AND | x=1, y=1 | 18 | -3.77 | -1.88 | 1.00 | 0.56 | +0.47 | +0.16 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | OR | all cells | 64 | -0.06 | -0.02 | 0.52 | 0.11 | +0.33 | +0.86 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | OR | cells where the answer should change | 36 | -0.11 | -0.03 | 0.89 | 0.19 | +0.30 | +0.90 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | OR | cells where it should stay | 28 | +0.01 | -0.00 | 0.04 | 0.00 | +0.63 | +0.88 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | OR | x=0, y=0 | 17 | +3.89 | +1.27 | 1.00 | 0.29 | +0.30 | -0.40 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | OR | x=0, y=1 | 14 | +1.13 | +0.86 | 0.00 | 0.00 | +0.70 | +0.78 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | OR | x=1, y=0 | 19 | -3.68 | -1.19 | 0.79 | 0.11 | +0.30 | +0.30 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | OR | x=1, y=1 | 14 | -1.12 | -0.87 | 0.07 | 0.00 | +0.56 | -0.05 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | XOR | all cells | 150 | -0.06 | +0.17 | 0.79 | 0.14 | +0.18 | +0.78 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | XOR | cells where the answer should change | 150 | -0.06 | +0.17 | 0.79 | 0.14 | +0.18 | +0.78 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | XOR | x=0, y=0 | 33 | +2.69 | +0.75 | 0.97 | 0.24 | +0.24 | +0.37 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | XOR | x=0, y=1 | 45 | -1.18 | -0.08 | 0.61 | 0.07 | +0.11 | +0.44 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | XOR | x=1, y=0 | 43 | -2.23 | -0.22 | 0.77 | 0.03 | +0.13 | +0.65 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 26 | XOR | x=1, y=1 | 29 | +1.78 | +0.48 | 0.90 | 0.29 | +0.24 | +0.15 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | AND | all cells | 64 | -0.41 | -0.17 | 0.45 | 0.11 | +0.36 | +0.79 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | AND | cells where the answer should change | 29 | -0.95 | -0.31 | 0.93 | 0.24 | +0.29 | +0.90 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | AND | cells where it should stay | 35 | +0.03 | -0.05 | 0.06 | 0.00 | +0.56 | +0.79 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | AND | x=0, y=0 | 17 | +1.85 | +1.43 | 0.12 | 0.00 | +0.54 | -0.03 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | AND | x=0, y=1 | 11 | +3.67 | +1.16 | 0.82 | 0.00 | +0.29 | -0.38 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | AND | x=1, y=0 | 18 | -1.69 | -1.45 | 0.00 | 0.00 | +0.59 | -0.57 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | AND | x=1, y=1 | 18 | -3.77 | -1.20 | 1.00 | 0.39 | +0.29 | -0.19 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | OR | all cells | 64 | -0.06 | -0.09 | 0.52 | 0.06 | +0.27 | +0.84 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | OR | cells where the answer should change | 36 | -0.11 | -0.14 | 0.89 | 0.11 | +0.24 | +0.92 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | OR | cells where it should stay | 28 | +0.01 | -0.04 | 0.04 | 0.00 | +0.58 | +0.82 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | OR | x=0, y=0 | 17 | +3.89 | +0.90 | 1.00 | 0.12 | +0.22 | -0.21 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | OR | x=0, y=1 | 14 | +1.13 | +0.85 | 0.00 | 0.00 | +0.58 | +0.09 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | OR | x=1, y=0 | 19 | -3.68 | -1.07 | 0.79 | 0.11 | +0.26 | +0.10 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | OR | x=1, y=1 | 14 | -1.12 | -0.93 | 0.07 | 0.00 | +0.58 | -0.30 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | XOR | all cells | 150 | -0.06 | +0.17 | 0.79 | 0.20 | +0.24 | +0.79 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | XOR | cells where the answer should change | 150 | -0.06 | +0.17 | 0.79 | 0.20 | +0.24 | +0.79 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | XOR | x=0, y=0 | 33 | +2.69 | +0.96 | 0.97 | 0.33 | +0.31 | +0.51 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | XOR | x=0, y=1 | 45 | -1.18 | -0.36 | 0.61 | 0.19 | +0.26 | +0.43 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | XOR | x=1, y=0 | 43 | -2.23 | -0.23 | 0.77 | 0.01 | +0.12 | +0.65 |
| the two input lines the prompt does not use, as operands of other gate lines | added at layer 28 | XOR | x=1, y=1 | 29 | +1.78 | +0.65 | 0.90 | 0.33 | +0.31 | -0.04 |

### Pretrained LM: the edit against the prompt with the variable really flipped (lm_operands_coder3b_asym.json; 140 test prompts)

For each test prompt the run also holds the prompt in which the variable has its other value. 'real' is the unedited model on that prompt, 'edit' is the model on the test prompt with the coordinate moved. Shifts are changes of the logit difference from the unedited test prompt; 'answers that change' counts a logit difference of exactly 0 as one half. 'slope' is the least-squares slope of the edit's shift on the real shift over the prompts of the row, and 'r' their correlation.

| direction | edit | gate | cell of the test prompt | prompts | real: mean shift | edit: mean shift | real: answers that change | edit: answers that change | slope | r |
|---|---|---|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | GT | all cells | 140 | +0.07 | -0.15 | 0.51 | 0.21 | +0.37 | +0.81 |
| first operand (class means over all lines) | from layer 0 | GT | cells where the answer should change | 75 | -0.23 | -0.31 | 0.75 | 0.36 | +0.44 | +0.92 |
| first operand (class means over all lines) | from layer 0 | GT | cells where it should stay | 65 | +0.42 | +0.02 | 0.23 | 0.03 | +0.20 | +0.47 |
| first operand (class means over all lines) | from layer 0 | GT | x=0, y=0 | 29 | +1.46 | +0.50 | 0.93 | 0.26 | +0.30 | -0.19 |
| first operand (class means over all lines) | from layer 0 | GT | x=0, y=1 | 40 | +0.77 | +0.35 | 0.38 | 0.05 | +0.19 | +0.04 |
| first operand (class means over all lines) | from layer 0 | GT | x=1, y=0 | 46 | -1.29 | -0.82 | 0.63 | 0.42 | +0.55 | +0.18 |
| first operand (class means over all lines) | from layer 0 | GT | x=1, y=1 | 25 | -0.14 | -0.51 | 0.00 | 0.00 | +0.35 | +0.29 |
| first operand (class means over all lines) | from layer 24 | GT | all cells | 140 | +0.07 | -0.09 | 0.51 | 0.22 | +0.43 | +0.79 |
| first operand (class means over all lines) | from layer 24 | GT | cells where the answer should change | 75 | -0.23 | -0.24 | 0.75 | 0.37 | +0.48 | +0.94 |
| first operand (class means over all lines) | from layer 24 | GT | cells where it should stay | 65 | +0.42 | +0.09 | 0.23 | 0.04 | +0.31 | +0.47 |
| first operand (class means over all lines) | from layer 24 | GT | x=0, y=0 | 29 | +1.46 | +0.63 | 0.93 | 0.36 | +0.40 | +0.40 |
| first operand (class means over all lines) | from layer 24 | GT | x=0, y=1 | 40 | +0.77 | +0.59 | 0.38 | 0.06 | +0.31 | +0.07 |
| first operand (class means over all lines) | from layer 24 | GT | x=1, y=0 | 46 | -1.29 | -0.80 | 0.63 | 0.38 | +0.54 | +0.22 |
| first operand (class means over all lines) | from layer 24 | GT | x=1, y=1 | 25 | -0.14 | -0.70 | 0.00 | 0.00 | +0.30 | -0.38 |
| second operand | from layer 0 | GT | all cells | 140 | +0.07 | -0.07 | 0.40 | 0.15 | +0.34 | +0.75 |
| second operand | from layer 0 | GT | cells where the answer should change | 71 | -0.10 | -0.21 | 0.65 | 0.26 | +0.29 | +0.82 |
| second operand | from layer 0 | GT | cells where it should stay | 69 | +0.25 | +0.07 | 0.14 | 0.03 | +0.58 | +0.76 |
| second operand | from layer 0 | GT | x=0, y=0 | 29 | -0.54 | -0.74 | 0.00 | 0.00 | +0.82 | -0.25 |
| second operand | from layer 0 | GT | x=0, y=1 | 40 | +0.82 | +0.65 | 0.24 | 0.05 | +0.50 | +0.28 |
| second operand | from layer 0 | GT | x=1, y=0 | 46 | -1.27 | -0.70 | 0.50 | 0.29 | +0.31 | +0.29 |
| second operand | from layer 0 | GT | x=1, y=1 | 25 | +2.06 | +0.69 | 0.92 | 0.20 | +0.27 | +0.08 |
| second operand | from layer 24 | GT | all cells | 140 | +0.07 | -0.07 | 0.40 | 0.19 | +0.38 | +0.77 |
| second operand | from layer 24 | GT | cells where the answer should change | 71 | -0.10 | -0.21 | 0.65 | 0.32 | +0.33 | +0.83 |
| second operand | from layer 24 | GT | cells where it should stay | 69 | +0.25 | +0.09 | 0.14 | 0.05 | +0.61 | +0.77 |
| second operand | from layer 24 | GT | x=0, y=0 | 29 | -0.54 | -0.76 | 0.00 | 0.00 | +0.86 | -0.08 |
| second operand | from layer 24 | GT | x=0, y=1 | 40 | +0.82 | +0.70 | 0.24 | 0.09 | +0.54 | +0.26 |
| second operand | from layer 24 | GT | x=1, y=0 | 46 | -1.27 | -0.77 | 0.50 | 0.36 | +0.33 | +0.24 |
| second operand | from layer 24 | GT | x=1, y=1 | 25 | +2.06 | +0.82 | 0.92 | 0.26 | +0.33 | +0.44 |
| an unused input, by its own class gap | from layer 24 | GT | all cells | 140 | +0.07 | -0.00 | 0.07 | 0.04 | +0.26 | +0.47 |
| an unused input, by its own class gap | from layer 24 | GT | cells where it should stay | 140 | +0.07 | -0.00 | 0.07 | 0.04 | +0.26 | +0.47 |
| an unused input, by its own class gap | from layer 24 | GT | x=0, y=0 | 29 | +0.18 | +0.03 | 0.21 | 0.09 | +0.33 | +0.79 |
| an unused input, by its own class gap | from layer 24 | GT | x=0, y=1 | 40 | +0.05 | -0.02 | 0.04 | 0.01 | -0.23 | -0.39 |
| an unused input, by its own class gap | from layer 24 | GT | x=1, y=0 | 46 | +0.00 | -0.02 | 0.00 | 0.01 | +0.45 | +0.81 |
| an unused input, by its own class gap | from layer 24 | GT | x=1, y=1 | 25 | +0.12 | +0.03 | 0.12 | 0.08 | +0.20 | +0.27 |
| random direction, first operand's step | from layer 24 | GT | all cells | 140 | +0.07 | -0.02 | 0.51 | 0.01 | +0.02 | +0.11 |
| random direction, first operand's step | from layer 24 | GT | cells where the answer should change | 75 | -0.23 | -0.03 | 0.75 | 0.01 | +0.03 | +0.17 |
| random direction, first operand's step | from layer 24 | GT | cells where it should stay | 65 | +0.42 | -0.01 | 0.23 | 0.02 | -0.00 | +0.01 |
| random direction, first operand's step | from layer 24 | GT | x=0, y=0 | 29 | +1.46 | +0.02 | 0.93 | 0.00 | +0.02 | +0.07 |
| random direction, first operand's step | from layer 24 | GT | x=0, y=1 | 40 | +0.77 | -0.00 | 0.38 | 0.00 | -0.00 | -0.02 |
| random direction, first operand's step | from layer 24 | GT | x=1, y=0 | 46 | -1.29 | -0.06 | 0.63 | 0.01 | +0.04 | -0.02 |
| random direction, first operand's step | from layer 24 | GT | x=1, y=1 | 25 | -0.14 | -0.01 | 0.00 | 0.04 | +0.02 | +0.03 |

| direction | edit | gate | cell of the test prompt | prompts | real: mean shift | edit: mean shift | real: answers that change | edit: answers that change | slope | r |
|---|---|---|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | added at layer 24 | GT | all cells | 140 | +0.07 | -0.08 | 0.51 | 0.11 | +0.22 | +0.77 |
| first operand (class means over all lines) | added at layer 24 | GT | cells where the answer should change | 75 | -0.23 | -0.17 | 0.75 | 0.19 | +0.26 | +0.91 |
| first operand (class means over all lines) | added at layer 24 | GT | cells where it should stay | 65 | +0.42 | +0.03 | 0.23 | 0.03 | +0.13 | +0.43 |
| first operand (class means over all lines) | added at layer 24 | GT | x=0, y=0 | 29 | +1.46 | +0.30 | 0.93 | 0.16 | +0.19 | +0.34 |
| first operand (class means over all lines) | added at layer 24 | GT | x=0, y=1 | 40 | +0.77 | +0.23 | 0.38 | 0.05 | +0.12 | +0.05 |
| first operand (class means over all lines) | added at layer 24 | GT | x=1, y=0 | 46 | -1.29 | -0.46 | 0.63 | 0.21 | +0.31 | -0.08 |
| first operand (class means over all lines) | added at layer 24 | GT | x=1, y=1 | 25 | -0.14 | -0.29 | 0.00 | 0.00 | +0.19 | +0.08 |
| second operand | added at layer 24 | GT | all cells | 140 | +0.07 | +0.03 | 0.40 | 0.13 | +0.28 | +0.71 |
| second operand | added at layer 24 | GT | cells where the answer should change | 71 | -0.10 | +0.01 | 0.65 | 0.23 | +0.23 | +0.78 |
| second operand | added at layer 24 | GT | cells where it should stay | 69 | +0.25 | +0.06 | 0.14 | 0.02 | +0.53 | +0.77 |
| second operand | added at layer 24 | GT | x=0, y=0 | 29 | -0.54 | -0.67 | 0.00 | 0.00 | +0.75 | -0.09 |
| second operand | added at layer 24 | GT | x=0, y=1 | 40 | +0.82 | +0.58 | 0.24 | 0.04 | +0.47 | +0.36 |
| second operand | added at layer 24 | GT | x=1, y=0 | 46 | -1.27 | -0.41 | 0.50 | 0.22 | +0.16 | -0.22 |
| second operand | added at layer 24 | GT | x=1, y=1 | 25 | +2.06 | +0.77 | 0.92 | 0.26 | +0.31 | +0.47 |
| an unused input, by its own class gap | added at layer 24 | GT | all cells | 140 | +0.07 | -0.01 | 0.07 | 0.02 | +0.19 | +0.47 |
| an unused input, by its own class gap | added at layer 24 | GT | cells where it should stay | 140 | +0.07 | -0.01 | 0.07 | 0.02 | +0.19 | +0.47 |
| an unused input, by its own class gap | added at layer 24 | GT | x=0, y=0 | 29 | +0.18 | -0.03 | 0.21 | 0.03 | +0.13 | +0.64 |
| an unused input, by its own class gap | added at layer 24 | GT | x=0, y=1 | 40 | +0.05 | -0.03 | 0.04 | 0.00 | -0.16 | -0.47 |
| an unused input, by its own class gap | added at layer 24 | GT | x=1, y=0 | 46 | +0.00 | +0.00 | 0.00 | 0.00 | +0.35 | +0.81 |
| an unused input, by its own class gap | added at layer 24 | GT | x=1, y=1 | 25 | +0.12 | +0.01 | 0.12 | 0.08 | +0.22 | +0.38 |
| random direction, first operand's step | added at layer 24 | GT | all cells | 140 | +0.07 | -0.02 | 0.51 | 0.01 | +0.01 | +0.12 |
| random direction, first operand's step | added at layer 24 | GT | cells where the answer should change | 75 | -0.23 | -0.01 | 0.75 | 0.01 | +0.03 | +0.26 |
| random direction, first operand's step | added at layer 24 | GT | cells where it should stay | 65 | +0.42 | -0.03 | 0.23 | 0.02 | -0.02 | -0.07 |
| random direction, first operand's step | added at layer 24 | GT | x=0, y=0 | 29 | +1.46 | +0.02 | 0.93 | 0.00 | +0.02 | +0.43 |
| random direction, first operand's step | added at layer 24 | GT | x=0, y=1 | 40 | +0.77 | -0.02 | 0.38 | 0.00 | -0.02 | -0.06 |
| random direction, first operand's step | added at layer 24 | GT | x=1, y=0 | 46 | -1.29 | -0.04 | 0.63 | 0.01 | +0.03 | +0.05 |
| random direction, first operand's step | added at layer 24 | GT | x=1, y=1 | 25 | -0.14 | -0.03 | 0.00 | 0.04 | -0.04 | -0.22 |

### Pretrained LM: the edit against the prompt with the variable really flipped (lm_operands_coder3b_asym_shots11.json; 282 test prompts)

For each test prompt the run also holds the prompt in which the variable has its other value. 'real' is the unedited model on that prompt, 'edit' is the model on the test prompt with the coordinate moved. Shifts are changes of the logit difference from the unedited test prompt; 'answers that change' counts a logit difference of exactly 0 as one half. 'slope' is the least-squares slope of the edit's shift on the real shift over the prompts of the row, and 'r' their correlation.

| direction | edit | gate | cell of the test prompt | prompts | real: mean shift | edit: mean shift | real: answers that change | edit: answers that change | slope | r |
|---|---|---|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | GT | all cells | 144 | +0.16 | +0.12 | 0.44 | 0.28 | +0.53 | +0.83 |
| first operand (class means over all lines) | from layer 0 | GT | cells where the answer should change | 69 | +0.05 | +0.05 | 0.68 | 0.47 | +0.53 | +0.88 |
| first operand (class means over all lines) | from layer 0 | GT | cells where it should stay | 75 | +0.26 | +0.17 | 0.21 | 0.11 | +0.52 | +0.73 |
| first operand (class means over all lines) | from layer 0 | GT | x=0, y=0 | 40 | +0.93 | +0.64 | 0.61 | 0.42 | +0.50 | +0.11 |
| first operand (class means over all lines) | from layer 0 | GT | x=0, y=1 | 46 | +0.70 | +0.59 | 0.35 | 0.18 | +0.51 | +0.19 |
| first operand (class means over all lines) | from layer 0 | GT | x=1, y=0 | 29 | -1.17 | -0.76 | 0.78 | 0.53 | +0.56 | +0.10 |
| first operand (class means over all lines) | from layer 0 | GT | x=1, y=1 | 29 | -0.44 | -0.49 | 0.00 | 0.00 | +0.57 | +0.19 |
| first operand (class means over all lines) | from layer 0 | LT | all cells | 138 | +0.05 | -0.00 | 0.01 | 0.04 | +0.23 | +0.47 |
| first operand (class means over all lines) | from layer 0 | LT | cells where the answer should change | 42 | +0.18 | +0.13 | 0.02 | 0.14 | +0.34 | +0.42 |
| first operand (class means over all lines) | from layer 0 | LT | cells where it should stay | 96 | +0.00 | -0.06 | 0.00 | 0.00 | +0.20 | +0.46 |
| first operand (class means over all lines) | from layer 0 | LT | x=0, y=0 | 48 | -0.23 | -0.23 | 0.00 | 0.00 | +0.24 | +0.09 |
| first operand (class means over all lines) | from layer 0 | LT | x=0, y=1 | 5 | -0.12 | -0.35 | 0.10 | 0.40 | +1.73 | +0.62 |
| first operand (class means over all lines) | from layer 0 | LT | x=1, y=0 | 48 | +0.23 | +0.11 | 0.00 | 0.00 | +0.16 | +0.25 |
| first operand (class means over all lines) | from layer 0 | LT | x=1, y=1 | 37 | +0.22 | +0.20 | 0.01 | 0.11 | +0.30 | +0.33 |
| second operand | from layer 0 | GT | all cells | 144 | +0.05 | +0.01 | 0.31 | 0.11 | +0.26 | +0.63 |
| second operand | from layer 0 | GT | cells where the answer should change | 58 | -0.02 | +0.04 | 0.63 | 0.24 | +0.25 | +0.81 |
| second operand | from layer 0 | GT | cells where it should stay | 86 | +0.11 | -0.00 | 0.09 | 0.02 | +0.27 | +0.47 |
| second operand | from layer 0 | GT | x=0, y=0 | 40 | -0.16 | -0.34 | 0.04 | 0.00 | +0.26 | +0.12 |
| second operand | from layer 0 | GT | x=0, y=1 | 46 | +0.34 | +0.29 | 0.14 | 0.04 | +0.28 | +0.19 |
| second operand | from layer 0 | GT | x=1, y=0 | 29 | -0.92 | -0.30 | 0.60 | 0.17 | +0.20 | +0.07 |
| second operand | from layer 0 | GT | x=1, y=1 | 29 | +0.87 | +0.37 | 0.66 | 0.31 | +0.30 | +0.57 |
| second operand | from layer 0 | LT | all cells | 138 | +0.17 | +0.13 | 0.15 | 0.07 | +0.26 | +0.44 |
| second operand | from layer 0 | LT | cells where the answer should change | 53 | +0.22 | +0.26 | 0.22 | 0.13 | +0.35 | +0.46 |
| second operand | from layer 0 | LT | cells where it should stay | 85 | +0.14 | +0.05 | 0.11 | 0.02 | +0.23 | +0.43 |
| second operand | from layer 0 | LT | x=0, y=0 | 48 | +0.33 | +0.33 | 0.14 | 0.06 | +0.33 | -0.21 |
| second operand | from layer 0 | LT | x=0, y=1 | 5 | -0.78 | -0.40 | 1.00 | 0.80 | +0.46 | -0.16 |
| second operand | from layer 0 | LT | x=1, y=0 | 48 | +0.42 | +0.39 | 0.19 | 0.04 | +0.25 | +0.03 |
| second operand | from layer 0 | LT | x=1, y=1 | 37 | -0.23 | -0.40 | 0.00 | 0.00 | +0.20 | +0.16 |
| an unused input, by its own class gap | from layer 0 | GT | all cells | 144 | +0.01 | +0.01 | 0.15 | 0.07 | +0.26 | +0.53 |
| an unused input, by its own class gap | from layer 0 | GT | cells where it should stay | 144 | +0.01 | +0.01 | 0.15 | 0.07 | +0.26 | +0.53 |
| an unused input, by its own class gap | from layer 0 | GT | x=0, y=0 | 40 | +0.11 | +0.02 | 0.14 | 0.07 | +0.31 | +0.77 |
| an unused input, by its own class gap | from layer 0 | GT | x=0, y=1 | 46 | +0.00 | -0.03 | 0.00 | 0.02 | +0.04 | +0.08 |
| an unused input, by its own class gap | from layer 0 | GT | x=1, y=0 | 29 | -0.29 | -0.06 | 0.31 | 0.05 | +0.33 | +0.56 |
| an unused input, by its own class gap | from layer 0 | GT | x=1, y=1 | 29 | +0.19 | +0.13 | 0.22 | 0.17 | +0.30 | +0.60 |
| an unused input, by its own class gap | from layer 0 | LT | all cells | 138 | -0.00 | +0.00 | 0.06 | 0.03 | +0.17 | +0.47 |
| an unused input, by its own class gap | from layer 0 | LT | cells where it should stay | 138 | -0.00 | +0.00 | 0.06 | 0.03 | +0.17 | +0.47 |
| an unused input, by its own class gap | from layer 0 | LT | x=0, y=0 | 48 | +0.00 | -0.01 | 0.00 | 0.00 | +0.01 | +0.03 |
| an unused input, by its own class gap | from layer 0 | LT | x=0, y=1 | 5 | -0.55 | -0.23 | 0.90 | 0.30 | +0.39 | +0.33 |
| an unused input, by its own class gap | from layer 0 | LT | x=1, y=0 | 48 | +0.00 | +0.01 | 0.00 | 0.00 | +0.15 | +0.59 |
| an unused input, by its own class gap | from layer 0 | LT | x=1, y=1 | 37 | +0.06 | +0.05 | 0.09 | 0.07 | +0.25 | +0.64 |
| random direction, first operand's step | from layer 0 | GT | all cells | 144 | +0.16 | +0.01 | 0.44 | 0.02 | -0.01 | -0.05 |
| random direction, first operand's step | from layer 0 | GT | cells where the answer should change | 69 | +0.05 | -0.00 | 0.68 | 0.02 | -0.00 | -0.01 |
| random direction, first operand's step | from layer 0 | GT | cells where it should stay | 75 | +0.26 | +0.02 | 0.21 | 0.01 | -0.02 | -0.12 |
| random direction, first operand's step | from layer 0 | GT | x=0, y=0 | 40 | +0.93 | -0.01 | 0.61 | 0.04 | -0.01 | -0.02 |
| random direction, first operand's step | from layer 0 | GT | x=0, y=1 | 46 | +0.70 | -0.01 | 0.35 | 0.00 | +0.00 | +0.06 |
| random direction, first operand's step | from layer 0 | GT | x=1, y=0 | 29 | -1.17 | +0.00 | 0.78 | 0.00 | +0.00 | +0.02 |
| random direction, first operand's step | from layer 0 | GT | x=1, y=1 | 29 | -0.44 | +0.06 | 0.00 | 0.03 | -0.10 | -0.22 |
| random direction, first operand's step | from layer 0 | LT | all cells | 138 | +0.05 | +0.03 | 0.01 | 0.02 | +0.04 | +0.07 |
| random direction, first operand's step | from layer 0 | LT | cells where the answer should change | 42 | +0.18 | +0.02 | 0.02 | 0.02 | +0.03 | +0.04 |
| random direction, first operand's step | from layer 0 | LT | cells where it should stay | 96 | +0.00 | +0.03 | 0.00 | 0.02 | +0.04 | +0.08 |
| random direction, first operand's step | from layer 0 | LT | x=0, y=0 | 48 | -0.23 | +0.00 | 0.00 | 0.02 | -0.06 | -0.13 |
| random direction, first operand's step | from layer 0 | LT | x=0, y=1 | 5 | -0.12 | +0.03 | 0.10 | 0.10 | -0.45 | -0.63 |
| random direction, first operand's step | from layer 0 | LT | x=1, y=0 | 48 | +0.23 | +0.06 | 0.00 | 0.02 | +0.13 | +0.20 |
| random direction, first operand's step | from layer 0 | LT | x=1, y=1 | 37 | +0.22 | +0.02 | 0.01 | 0.01 | +0.04 | +0.07 |

### Pretrained LM: the edit against the prompt with the variable really flipped (lm_operands_phi4mini_allcells.json; 258 test prompts)

For each test prompt the run also holds the prompt in which the variable has its other value. 'real' is the unedited model on that prompt, 'edit' is the model on the test prompt with the coordinate moved. Shifts are changes of the logit difference from the unedited test prompt; 'answers that change' counts a logit difference of exactly 0 as one half. 'slope' is the least-squares slope of the edit's shift on the real shift over the prompts of the row, and 'r' their correlation.

| direction | edit | gate | cell of the test prompt | prompts | real: mean shift | edit: mean shift | real: answers that change | edit: answers that change | slope | r |
|---|---|---|---|---|---|---|---|---|---|---|
| first operand (class means over all lines) | from layer 0 | AND | all cells | 64 | +0.27 | -0.03 | 0.36 | 0.15 | +0.37 | +0.78 |
| first operand (class means over all lines) | from layer 0 | AND | cells where the answer should change | 26 | +0.75 | -0.12 | 0.88 | 0.37 | +0.36 | +0.94 |
| first operand (class means over all lines) | from layer 0 | AND | cells where it should stay | 38 | -0.07 | +0.03 | 0.00 | 0.00 | +0.60 | +0.36 |
| first operand (class means over all lines) | from layer 0 | AND | x=0, y=0 | 19 | -0.13 | -0.83 | 0.00 | 0.00 | +0.62 | +0.58 |
| first operand (class means over all lines) | from layer 0 | AND | x=0, y=1 | 16 | +3.89 | +1.11 | 0.81 | 0.03 | +0.28 | +0.39 |
| first operand (class means over all lines) | from layer 0 | AND | x=1, y=0 | 19 | +0.00 | +0.89 | 0.00 | 0.00 | +0.56 | +0.71 |
| first operand (class means over all lines) | from layer 0 | AND | x=1, y=1 | 10 | -4.28 | -2.10 | 1.00 | 0.90 | +0.48 | +0.29 |
| first operand (class means over all lines) | from layer 0 | OR | all cells | 64 | -0.80 | +0.01 | 0.36 | 0.05 | +0.20 | +0.61 |
| first operand (class means over all lines) | from layer 0 | OR | cells where the answer should change | 31 | -1.76 | +0.15 | 0.74 | 0.11 | +0.18 | +0.90 |
| first operand (class means over all lines) | from layer 0 | OR | cells where it should stay | 33 | +0.09 | -0.13 | 0.00 | 0.00 | +0.56 | +0.47 |
| first operand (class means over all lines) | from layer 0 | OR | x=0, y=0 | 7 | +5.00 | +1.71 | 1.00 | 0.50 | +0.33 | -0.27 |
| first operand (class means over all lines) | from layer 0 | OR | x=0, y=1 | 17 | -0.03 | -0.90 | 0.00 | 0.00 | +0.45 | +0.44 |
| first operand (class means over all lines) | from layer 0 | OR | x=1, y=0 | 24 | -3.73 | -0.30 | 0.67 | 0.00 | +0.12 | +0.76 |
| first operand (class means over all lines) | from layer 0 | OR | x=1, y=1 | 16 | +0.22 | +0.69 | 0.00 | 0.00 | +0.68 | +0.84 |
| first operand (class means over all lines) | from layer 0 | XOR | all cells | 130 | -0.03 | +0.40 | 0.81 | 0.40 | +0.44 | +0.82 |
| first operand (class means over all lines) | from layer 0 | XOR | cells where the answer should change | 130 | -0.03 | +0.40 | 0.81 | 0.40 | +0.44 | +0.82 |
| first operand (class means over all lines) | from layer 0 | XOR | x=0, y=0 | 22 | +2.58 | +1.24 | 0.95 | 0.57 | +0.37 | -0.60 |
| first operand (class means over all lines) | from layer 0 | XOR | x=0, y=1 | 32 | -3.09 | -1.81 | 0.94 | 0.73 | +0.56 | +0.50 |
| first operand (class means over all lines) | from layer 0 | XOR | x=1, y=0 | 35 | -1.81 | +0.54 | 0.66 | 0.00 | -0.06 | +0.62 |
| first operand (class means over all lines) | from layer 0 | XOR | x=1, y=1 | 41 | +2.47 | +1.55 | 0.76 | 0.40 | +0.64 | +0.88 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | all cells | 64 | +0.27 | -0.29 | 0.36 | 0.12 | +0.29 | +0.59 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | cells where the answer should change | 26 | +0.75 | -0.63 | 0.88 | 0.31 | +0.28 | +0.79 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | cells where it should stay | 38 | -0.07 | -0.05 | 0.00 | 0.00 | +0.70 | +0.35 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | x=0, y=0 | 19 | -0.13 | -1.04 | 0.00 | 0.00 | +0.74 | +0.38 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | x=0, y=1 | 16 | +3.89 | +0.34 | 0.81 | 0.00 | +0.10 | +0.28 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | x=1, y=0 | 19 | +0.00 | +0.95 | 0.00 | 0.00 | +0.66 | +0.82 |
| first operand, from other gate lines that use the same input line | from layer 0 | AND | x=1, y=1 | 10 | -4.28 | -2.20 | 1.00 | 0.80 | +0.52 | +0.70 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | all cells | 64 | -0.80 | -0.10 | 0.36 | 0.06 | +0.26 | +0.70 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | cells where the answer should change | 31 | -1.76 | -0.05 | 0.74 | 0.13 | +0.25 | +0.84 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | cells where it should stay | 33 | +0.09 | -0.15 | 0.00 | 0.00 | +0.69 | +0.62 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | x=0, y=0 | 7 | +5.00 | +1.86 | 1.00 | 0.50 | +0.36 | -0.33 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | x=0, y=1 | 17 | -0.03 | -0.66 | 0.00 | 0.00 | +0.56 | +0.51 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | x=1, y=0 | 24 | -3.73 | -0.60 | 0.67 | 0.02 | +0.20 | +0.62 |
| first operand, from other gate lines that use the same input line | from layer 0 | OR | x=1, y=1 | 16 | +0.22 | +0.39 | 0.00 | 0.00 | +0.82 | +0.88 |
| first operand, from other gate lines that use the same input line | from layer 0 | XOR | all cells | 130 | -0.03 | +0.32 | 0.81 | 0.45 | +0.50 | +0.85 |
| first operand, from other gate lines that use the same input line | from layer 0 | XOR | cells where the answer should change | 130 | -0.03 | +0.32 | 0.81 | 0.45 | +0.50 | +0.85 |
| first operand, from other gate lines that use the same input line | from layer 0 | XOR | x=0, y=0 | 22 | +2.58 | +1.23 | 0.95 | 0.61 | +0.37 | -0.33 |
| first operand, from other gate lines that use the same input line | from layer 0 | XOR | x=0, y=1 | 32 | -3.09 | -2.02 | 0.94 | 0.78 | +0.62 | +0.47 |
| first operand, from other gate lines that use the same input line | from layer 0 | XOR | x=1, y=0 | 35 | -1.81 | +0.23 | 0.66 | 0.06 | +0.08 | +0.62 |
| first operand, from other gate lines that use the same input line | from layer 0 | XOR | x=1, y=1 | 41 | +2.47 | +1.73 | 0.76 | 0.45 | +0.70 | +0.90 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | all cells | 64 | +0.27 | +0.11 | 0.36 | 0.10 | +0.35 | +0.70 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | cells where the answer should change | 26 | +0.75 | +0.11 | 0.88 | 0.25 | +0.34 | +0.87 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | cells where it should stay | 38 | -0.07 | +0.11 | 0.00 | 0.00 | +0.43 | +0.25 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | x=0, y=0 | 19 | -0.13 | -0.82 | 0.00 | 0.00 | +0.52 | +0.36 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | x=0, y=1 | 16 | +3.89 | +1.22 | 0.81 | 0.00 | +0.31 | +0.37 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | x=1, y=0 | 19 | +0.00 | +1.04 | 0.00 | 0.00 | +0.32 | +0.34 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | AND | x=1, y=1 | 10 | -4.28 | -1.68 | 1.00 | 0.65 | +0.38 | +0.12 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | all cells | 64 | -0.80 | -0.12 | 0.36 | 0.05 | +0.21 | +0.60 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | cells where the answer should change | 31 | -1.76 | -0.01 | 0.74 | 0.10 | +0.21 | +0.82 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | cells where it should stay | 33 | +0.09 | -0.23 | 0.00 | 0.00 | +0.42 | +0.39 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | x=0, y=0 | 7 | +5.00 | +1.64 | 1.00 | 0.43 | +0.31 | -0.61 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | x=0, y=1 | 17 | -0.03 | -0.96 | 0.00 | 0.00 | +0.38 | +0.37 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | x=1, y=0 | 24 | -3.73 | -0.49 | 0.67 | 0.00 | +0.16 | +0.78 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | OR | x=1, y=1 | 16 | +0.22 | +0.55 | 0.00 | 0.00 | +0.46 | +0.63 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | XOR | all cells | 130 | -0.03 | +0.39 | 0.81 | 0.43 | +0.48 | +0.84 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | XOR | cells where the answer should change | 130 | -0.03 | +0.39 | 0.81 | 0.43 | +0.48 | +0.84 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | XOR | x=0, y=0 | 22 | +2.58 | +1.30 | 0.95 | 0.64 | +0.39 | -0.24 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | XOR | x=0, y=1 | 32 | -3.09 | -1.93 | 0.94 | 0.77 | +0.59 | +0.41 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | XOR | x=1, y=0 | 35 | -1.81 | +0.39 | 0.66 | 0.00 | +0.00 | +0.69 |
| the two input lines the prompt does not use, as operands of other gate lines | from layer 0 | XOR | x=1, y=1 | 41 | +2.47 | +1.71 | 0.76 | 0.44 | +0.68 | +0.88 |
| an unused input, by its own class gap | from layer 0 | AND | all cells | 64 | -0.20 | -0.06 | 0.07 | 0.03 | +0.37 | +0.62 |
| an unused input, by its own class gap | from layer 0 | AND | cells where it should stay | 64 | -0.20 | -0.06 | 0.07 | 0.03 | +0.37 | +0.62 |
| an unused input, by its own class gap | from layer 0 | AND | x=0, y=0 | 19 | -0.01 | -0.03 | 0.00 | 0.00 | +0.30 | +0.42 |
| an unused input, by its own class gap | from layer 0 | AND | x=0, y=1 | 16 | +0.05 | +0.02 | 0.00 | 0.00 | -0.10 | -0.22 |
| an unused input, by its own class gap | from layer 0 | AND | x=1, y=0 | 19 | -0.08 | +0.11 | 0.00 | 0.00 | +0.15 | +0.39 |
| an unused input, by its own class gap | from layer 0 | AND | x=1, y=1 | 10 | -1.20 | -0.57 | 0.45 | 0.20 | +0.55 | +0.81 |
| an unused input, by its own class gap | from layer 0 | OR | all cells | 64 | +0.15 | +0.06 | 0.04 | 0.03 | +0.54 | +0.76 |
| an unused input, by its own class gap | from layer 0 | OR | cells where it should stay | 64 | +0.15 | +0.06 | 0.04 | 0.03 | +0.54 | +0.76 |
| an unused input, by its own class gap | from layer 0 | OR | x=0, y=0 | 7 | +0.50 | +0.32 | 0.36 | 0.29 | +0.77 | +0.99 |
| an unused input, by its own class gap | from layer 0 | OR | x=0, y=1 | 17 | +0.09 | +0.07 | 0.00 | 0.00 | +0.22 | +0.36 |
| an unused input, by its own class gap | from layer 0 | OR | x=1, y=0 | 24 | +0.01 | +0.03 | 0.00 | 0.00 | +0.51 | +0.74 |
| an unused input, by its own class gap | from layer 0 | OR | x=1, y=1 | 16 | +0.28 | -0.02 | 0.00 | 0.00 | +0.41 | +0.67 |
| an unused input, by its own class gap | from layer 0 | XOR | all cells | 130 | -0.20 | -0.17 | 0.29 | 0.12 | +0.47 | +0.84 |
| an unused input, by its own class gap | from layer 0 | XOR | cells where it should stay | 130 | -0.20 | -0.17 | 0.29 | 0.12 | +0.47 | +0.84 |
| an unused input, by its own class gap | from layer 0 | XOR | x=0, y=0 | 22 | +0.67 | +0.42 | 0.36 | 0.14 | +0.33 | +0.87 |
| an unused input, by its own class gap | from layer 0 | XOR | x=0, y=1 | 32 | -0.77 | -0.37 | 0.36 | 0.19 | +0.57 | +0.92 |
| an unused input, by its own class gap | from layer 0 | XOR | x=1, y=0 | 35 | -0.87 | -0.31 | 0.36 | 0.20 | +0.59 | +0.95 |
| an unused input, by its own class gap | from layer 0 | XOR | x=1, y=1 | 41 | +0.34 | -0.20 | 0.15 | 0.00 | +0.27 | +0.71 |
| random direction, first operand's step | from layer 0 | AND | all cells | 64 | +0.27 | +0.03 | 0.36 | 0.03 | +0.10 | +0.33 |
| random direction, first operand's step | from layer 0 | AND | cells where the answer should change | 26 | +0.75 | +0.12 | 0.88 | 0.08 | +0.10 | +0.42 |
| random direction, first operand's step | from layer 0 | AND | cells where it should stay | 38 | -0.07 | -0.03 | 0.00 | 0.00 | +0.25 | +0.19 |
| random direction, first operand's step | from layer 0 | AND | x=0, y=0 | 19 | -0.13 | -0.18 | 0.00 | 0.00 | +0.05 | -0.02 |
| random direction, first operand's step | from layer 0 | AND | x=0, y=1 | 16 | +3.89 | +0.42 | 0.81 | 0.00 | +0.11 | +0.29 |
| random direction, first operand's step | from layer 0 | AND | x=1, y=0 | 19 | +0.00 | +0.13 | 0.00 | 0.00 | +0.51 | +0.41 |
| random direction, first operand's step | from layer 0 | AND | x=1, y=1 | 10 | -4.28 | -0.38 | 1.00 | 0.20 | +0.07 | -0.25 |
| random direction, first operand's step | from layer 0 | OR | all cells | 64 | -0.80 | +0.05 | 0.36 | 0.00 | +0.03 | +0.12 |
| random direction, first operand's step | from layer 0 | OR | cells where the answer should change | 31 | -1.76 | +0.15 | 0.74 | 0.00 | +0.03 | +0.20 |
| random direction, first operand's step | from layer 0 | OR | cells where it should stay | 33 | +0.09 | -0.03 | 0.00 | 0.00 | +0.19 | +0.18 |
| random direction, first operand's step | from layer 0 | OR | x=0, y=0 | 7 | +5.00 | +0.18 | 1.00 | 0.00 | +0.05 | +0.73 |
| random direction, first operand's step | from layer 0 | OR | x=0, y=1 | 17 | -0.03 | -0.12 | 0.00 | 0.00 | +0.31 | +0.24 |
| random direction, first operand's step | from layer 0 | OR | x=1, y=0 | 24 | -3.73 | +0.14 | 0.67 | 0.00 | +0.01 | +0.43 |
| random direction, first operand's step | from layer 0 | OR | x=1, y=1 | 16 | +0.22 | +0.06 | 0.00 | 0.00 | +0.07 | +0.05 |
| random direction, first operand's step | from layer 0 | XOR | all cells | 130 | -0.03 | +0.23 | 0.81 | 0.08 | +0.13 | +0.48 |
| random direction, first operand's step | from layer 0 | XOR | cells where the answer should change | 130 | -0.03 | +0.23 | 0.81 | 0.08 | +0.13 | +0.48 |
| random direction, first operand's step | from layer 0 | XOR | x=0, y=0 | 22 | +2.58 | +0.62 | 0.95 | 0.30 | +0.20 | +0.09 |
| random direction, first operand's step | from layer 0 | XOR | x=0, y=1 | 32 | -3.09 | -0.09 | 0.94 | 0.03 | +0.03 | +0.06 |
| random direction, first operand's step | from layer 0 | XOR | x=1, y=0 | 35 | -1.81 | -0.02 | 0.66 | 0.06 | +0.07 | +0.36 |
| random direction, first operand's step | from layer 0 | XOR | x=1, y=1 | 41 | +2.47 | +0.50 | 0.76 | 0.04 | +0.21 | +0.44 |

### Pretrained LM: from which layer on the answer tokens hold what the answer is built from (lm_window_coder3b_allcells.json; 576 one-gate prompts, 278 test prompts)

Each edit is made at the answer tokens of a test prompt and compared with the unedited model on the prompt in which the first operand is really flipped. 'slope': least-squares slope, through the origin, of the edit's change of the logit difference on the real change (1: the edit does what flipping the input does; 0: nothing). 'answers that change': a logit difference of exactly 0 counts one half; in brackets what the really flipped prompt does.

| edit | slope, all test prompts | slope, AND | slope, OR | slope, XOR | answers that change where the circuit says they should (real; prompts) | where it says they should not (real; prompts) | largest change of a logit difference |
|---|---|---|---|---|---|---|---|
| the answer tokens' own stored states put back after layer 20 (control) | 0.00 | -0.00 | 0.00 | 0.00 | 0.00 (0.83; 215) | 0.00 (0.05; 63) | 0.125 |
| the answer tokens' states after layer 12 taken from the really flipped prompt | -0.00 | -0.00 | 0.00 | -0.00 | 0.00 (0.83; 215) | 0.00 (0.05; 63) | 0.250 |
| the answer tokens' states after layer 16 taken from the really flipped prompt | 0.01 | 0.01 | 0.01 | 0.00 | 0.00 (0.83; 215) | 0.00 (0.05; 63) | 0.375 |
| the answer tokens' states after layer 20 taken from the really flipped prompt | 0.04 | 0.02 | 0.06 | 0.04 | 0.02 (0.83; 215) | 0.00 (0.05; 63) | 0.875 |
| the answer tokens' states after layer 22 taken from the really flipped prompt | 0.11 | 0.08 | 0.14 | 0.11 | 0.07 (0.83; 215) | 0.00 (0.05; 63) | 2.000 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | 0.39 | 0.41 | 0.48 | 0.31 | 0.26 (0.83; 215) | 0.00 (0.05; 63) | 3.875 |
| the answer tokens' states after layer 26 taken from the really flipped prompt | 0.66 | 0.78 | 0.79 | 0.48 | 0.44 (0.83; 215) | 0.02 (0.05; 63) | 5.750 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | 0.94 | 0.94 | 0.94 | 0.94 | 0.82 (0.83; 215) | 0.04 (0.05; 63) | 6.250 |
| the answer tokens' states after layer 35 taken from the really flipped prompt | 1.00 | 1.00 | 1.00 | 1.00 | 0.83 (0.83; 215) | 0.05 (0.05; 63) | 6.500 |
| one coordinate, the operand's own line (class means), held at layers 8 to 20 | 0.03 | 0.04 | 0.03 | 0.02 | 0.02 (0.83; 215) | 0.00 (0.05; 63) | 0.625 |
| one coordinate, the part of the own line's direction not shared with the other lines, held at layers 0 to 35 | 0.12 | 0.17 | 0.12 | 0.09 | 0.07 (0.83; 215) | 0.01 (0.05; 63) | 2.375 |
| one coordinate, first operand's class means minus an unused input's, held at layers 0 to 35 | 0.33 | 0.25 | 0.32 | 0.40 | 0.29 (0.83; 215) | 0.00 (0.05; 63) | 3.000 |
| one coordinate, a least-squares probe for the operand's own line, held at layers 0 to 35 | 0.01 | 0.01 | 0.01 | 0.01 | 0.01 (0.83; 215) | 0.00 (0.05; 63) | 0.500 |
| one coordinate, a least-squares probe for the operand's own line, held at layers 8 to 20 | 0.00 | 0.01 | -0.00 | 0.00 | 0.01 (0.83; 215) | 0.00 (0.05; 63) | 0.375 |

The control (own stored states put back after layer 20) changes 3 of the 278 logit differences and the sign of 0.

Answers that change, by gate: where the circuit's answer changes when the first operand is flipped, and where it stays.

| edit | AND, changes | AND, stays | OR, changes | OR, stays | XOR, changes |
|---|---|---|---|---|---|
| the prompt with the first operand really flipped | 0.93 | 0.06 | 0.89 | 0.04 | 0.79 |
| the answer tokens' own stored states put back after layer 20 (control) | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| the answer tokens' states after layer 12 taken from the really flipped prompt | 0.02 | 0.00 | 0.00 | 0.00 | 0.00 |
| the answer tokens' states after layer 16 taken from the really flipped prompt | 0.00 | 0.00 | 0.00 | 0.00 | 0.01 |
| the answer tokens' states after layer 20 taken from the really flipped prompt | 0.00 | 0.00 | 0.00 | 0.00 | 0.03 |
| the answer tokens' states after layer 22 taken from the really flipped prompt | 0.09 | 0.00 | 0.08 | 0.00 | 0.06 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | 0.31 | 0.00 | 0.49 | 0.00 | 0.20 |
| the answer tokens' states after layer 26 taken from the really flipped prompt | 0.78 | 0.00 | 0.75 | 0.04 | 0.30 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | 0.86 | 0.04 | 0.88 | 0.04 | 0.79 |
| the answer tokens' states after layer 35 taken from the really flipped prompt | 0.93 | 0.06 | 0.89 | 0.04 | 0.79 |
| one coordinate, the operand's own line (class means), held at layers 8 to 20 | 0.00 | 0.00 | 0.00 | 0.00 | 0.02 |
| one coordinate, the part of the own line's direction not shared with the other lines, held at layers 0 to 35 | 0.12 | 0.01 | 0.08 | 0.00 | 0.05 |
| one coordinate, first operand's class means minus an unused input's, held at layers 0 to 35 | 0.24 | 0.00 | 0.18 | 0.00 | 0.32 |
| one coordinate, a least-squares probe for the operand's own line, held at layers 0 to 35 | 0.00 | 0.00 | 0.00 | 0.00 | 0.01 |
| one coordinate, a least-squares probe for the operand's own line, held at layers 8 to 20 | 0.02 | 0.00 | 0.00 | 0.00 | 0.01 |
| (test prompts) | 29 | 35 | 36 | 28 | 150 |

What the edit does to the last prompt token at later layers. 'state': projection of (edited − unedited) on (flipped − unedited), as a share of the latter's squared length, summed over test prompts. 'operand axis': the same along the class-mean direction of the first operand at that layer. 'probe': share of test prompts for which that layer's least-squares probe of the operand's own line reads the other value (unedited, the probe reads the true value for L22: 1.00, L24: 1.00, L26: 1.00, L28: 1.00, L32: 1.00 of the test prompts).

| edit | measure | L22 | L24 | L26 | L28 | L32 |
|---|---|---|---|---|---|---|
| the answer tokens' own stored states put back after layer 20 (control) | state | 0.00 | -0.00 | 0.00 | -0.00 | -0.00 |
| the answer tokens' own stored states put back after layer 20 (control) | operand axis | 0.00 | 0.00 | 0.00 | -0.00 | -0.00 |
| the answer tokens' own stored states put back after layer 20 (control) | probe | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| the answer tokens' states after layer 12 taken from the really flipped prompt | state | 0.10 | 0.05 | 0.03 | 0.01 | 0.00 |
| the answer tokens' states after layer 12 taken from the really flipped prompt | operand axis | 0.10 | 0.04 | 0.02 | 0.00 | 0.00 |
| the answer tokens' states after layer 12 taken from the really flipped prompt | probe | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| the answer tokens' states after layer 16 taken from the really flipped prompt | state | 0.21 | 0.10 | 0.07 | 0.03 | 0.01 |
| the answer tokens' states after layer 16 taken from the really flipped prompt | operand axis | 0.21 | 0.10 | 0.06 | 0.02 | 0.02 |
| the answer tokens' states after layer 16 taken from the really flipped prompt | probe | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| the answer tokens' states after layer 20 taken from the really flipped prompt | state | 0.57 | 0.28 | 0.18 | 0.07 | 0.05 |
| the answer tokens' states after layer 20 taken from the really flipped prompt | operand axis | 0.50 | 0.25 | 0.16 | 0.05 | 0.05 |
| the answer tokens' states after layer 20 taken from the really flipped prompt | probe | 0.69 | 0.19 | 0.10 | 0.03 | 0.03 |
| the answer tokens' states after layer 22 taken from the really flipped prompt | state | – | 0.57 | 0.38 | 0.17 | 0.12 |
| the answer tokens' states after layer 22 taken from the really flipped prompt | operand axis | – | 0.57 | 0.38 | 0.13 | 0.13 |
| the answer tokens' states after layer 22 taken from the really flipped prompt | probe | – | 0.94 | 0.54 | 0.24 | 0.19 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | state | – | – | 0.75 | 0.42 | 0.34 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | operand axis | – | – | 0.74 | 0.34 | 0.36 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | probe | – | – | 0.95 | 0.62 | 0.52 |
| the answer tokens' states after layer 26 taken from the really flipped prompt | state | – | – | – | 0.63 | 0.55 |
| the answer tokens' states after layer 26 taken from the really flipped prompt | operand axis | – | – | – | 0.56 | 0.58 |
| the answer tokens' states after layer 26 taken from the really flipped prompt | probe | – | – | – | 0.98 | 0.92 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | state | – | – | – | – | 0.96 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | operand axis | – | – | – | – | 0.95 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | probe | – | – | – | – | 0.99 |
| one coordinate, the operand's own line (class means), held at layers 8 to 20 | state | 0.31 | 0.16 | 0.10 | 0.05 | 0.03 |
| one coordinate, the operand's own line (class means), held at layers 8 to 20 | operand axis | 0.53 | 0.25 | 0.16 | 0.06 | 0.06 |
| one coordinate, the operand's own line (class means), held at layers 8 to 20 | probe | 0.38 | 0.13 | 0.08 | 0.03 | 0.01 |
| one coordinate, a least-squares probe for the operand's own line, held at layers 8 to 20 | state | 0.03 | 0.02 | 0.01 | 0.00 | 0.00 |
| one coordinate, a least-squares probe for the operand's own line, held at layers 8 to 20 | operand axis | 0.04 | 0.02 | 0.01 | 0.01 | 0.00 |
| one coordinate, a least-squares probe for the operand's own line, held at layers 8 to 20 | probe | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |

Step of the one-coordinate edits at the last prompt token (activation units), and the cosine between the probe's direction and the own line's class-mean direction

| direction | L8 | L16 | L20 | L24 | L28 | L32 |
|---|---|---|---|---|---|---|
| the operand's own line (class means) | 1.80 | 3.04 | 6.21 | 12.78 | 26.80 | 39.91 |
| the part of the own line's direction not shared with the other lines | 1.73 | 2.23 | 4.98 | 8.90 | 16.05 | 24.57 |
| first operand's class means minus an unused input's | 0.84 | 1.30 | 2.49 | 6.68 | 20.00 | 28.86 |
| a least-squares probe for the operand's own line | 0.61 | 0.76 | 1.57 | 3.29 | 4.82 | 6.66 |
| cosine: probe direction and the own line's class-mean direction | +0.37 | +0.26 | +0.26 | +0.26 | +0.19 | +0.18 |

### Pretrained LM: from which layer on the answer tokens hold what the answer is built from (lm_terms_coder3b_allcells.json; 576 one-gate prompts, 278 test prompts)

Each edit is made at the answer tokens of a test prompt and compared with the unedited model on the prompt in which the first operand is really flipped. 'slope': least-squares slope, through the origin, of the edit's change of the logit difference on the real change (1: the edit does what flipping the input does; 0: nothing). 'answers that change': a logit difference of exactly 0 counts one half; in brackets what the really flipped prompt does.

| edit | slope, all test prompts | slope, AND | slope, OR | slope, XOR | answers that change where the circuit says they should (real; prompts) | where it says they should not (real; prompts) | largest change of a logit difference |
|---|---|---|---|---|---|---|---|
| the answer tokens' states after layer 24 taken from the really flipped prompt | 0.39 | 0.41 | 0.48 | 0.31 | 0.26 (0.83; 215) | 0.00 (0.05; 63) | 3.875 |
| the answer tokens' states after layer 26 taken from the really flipped prompt | 0.66 | 0.78 | 0.79 | 0.48 | 0.44 (0.83; 215) | 0.02 (0.05; 63) | 5.750 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | 0.94 | 0.94 | 0.94 | 0.94 | 0.82 (0.83; 215) | 0.04 (0.05; 63) | 6.250 |
| partial swap after layer 24: only the operand's own term reversed | 0.28 | 0.35 | 0.36 | 0.16 | 0.17 (0.83; 215) | 0.00 (0.05; 63) | 2.875 |
| partial swap after layer 24: only the term of the operand pair reversed | 0.05 | 0.03 | 0.04 | 0.07 | 0.05 (0.83; 215) | 0.00 (0.05; 63) | 0.625 |
| partial swap after layer 24: the operand's own term and the pair term reversed | 0.34 | 0.38 | 0.42 | 0.25 | 0.22 (0.83; 215) | 0.00 (0.05; 63) | 3.125 |
| partial swap after layer 24: only the six terms that also contain an unused input reversed | 0.03 | 0.04 | 0.02 | 0.04 | 0.02 (0.83; 215) | 0.00 (0.05; 63) | 1.125 |
| partial swap after layer 26: only the operand's own term reversed | 0.44 | 0.67 | 0.55 | 0.20 | 0.27 (0.83; 215) | 0.02 (0.05; 63) | 4.125 |
| partial swap after layer 26: only the term of the operand pair reversed | 0.11 | 0.08 | 0.09 | 0.14 | 0.12 (0.83; 215) | 0.00 (0.05; 63) | 1.125 |
| partial swap after layer 26: the operand's own term and the pair term reversed | 0.57 | 0.74 | 0.69 | 0.36 | 0.41 (0.83; 215) | 0.00 (0.05; 63) | 4.625 |
| partial swap after layer 26: only the six terms that also contain an unused input reversed | 0.09 | 0.06 | 0.07 | 0.11 | 0.05 (0.83; 215) | 0.00 (0.05; 63) | 2.375 |
| partial swap after layer 28: only the operand's own term reversed | 0.53 | 0.75 | 0.63 | 0.30 | 0.33 (0.83; 215) | 0.02 (0.05; 63) | 4.750 |
| partial swap after layer 28: only the term of the operand pair reversed | 0.26 | 0.15 | 0.19 | 0.40 | 0.35 (0.83; 215) | 0.06 (0.05; 63) | 2.500 |
| partial swap after layer 28: the operand's own term and the pair term reversed | 0.82 | 0.87 | 0.85 | 0.76 | 0.80 (0.83; 215) | 0.00 (0.05; 63) | 5.625 |
| partial swap after layer 28: only the six terms that also contain an unused input reversed | 0.12 | 0.08 | 0.07 | 0.17 | 0.06 (0.83; 215) | 0.00 (0.05; 63) | 1.750 |

Answers that change, by gate: where the circuit's answer changes when the first operand is flipped, and where it stays.

| edit | AND, changes | AND, stays | OR, changes | OR, stays | XOR, changes |
|---|---|---|---|---|---|
| the prompt with the first operand really flipped | 0.93 | 0.06 | 0.89 | 0.04 | 0.79 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | 0.31 | 0.00 | 0.49 | 0.00 | 0.20 |
| the answer tokens' states after layer 26 taken from the really flipped prompt | 0.78 | 0.00 | 0.75 | 0.04 | 0.30 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | 0.86 | 0.04 | 0.88 | 0.04 | 0.79 |
| partial swap after layer 24: only the operand's own term reversed | 0.28 | 0.00 | 0.24 | 0.00 | 0.13 |
| partial swap after layer 24: only the term of the operand pair reversed | 0.05 | 0.00 | 0.00 | 0.00 | 0.06 |
| partial swap after layer 24: the operand's own term and the pair term reversed | 0.33 | 0.00 | 0.31 | 0.00 | 0.18 |
| partial swap after layer 24: only the six terms that also contain an unused input reversed | 0.07 | 0.00 | 0.03 | 0.00 | 0.01 |
| partial swap after layer 26: only the operand's own term reversed | 0.62 | 0.00 | 0.47 | 0.04 | 0.16 |
| partial swap after layer 26: only the term of the operand pair reversed | 0.09 | 0.00 | 0.07 | 0.00 | 0.13 |
| partial swap after layer 26: the operand's own term and the pair term reversed | 0.76 | 0.00 | 0.74 | 0.00 | 0.26 |
| partial swap after layer 26: only the six terms that also contain an unused input reversed | 0.10 | 0.00 | 0.03 | 0.00 | 0.05 |
| partial swap after layer 28: only the operand's own term reversed | 0.62 | 0.00 | 0.64 | 0.04 | 0.20 |
| partial swap after layer 28: only the term of the operand pair reversed | 0.22 | 0.09 | 0.11 | 0.02 | 0.44 |
| partial swap after layer 28: the operand's own term and the pair term reversed | 0.84 | 0.00 | 0.93 | 0.00 | 0.76 |
| partial swap after layer 28: only the six terms that also contain an unused input reversed | 0.10 | 0.00 | 0.00 | 0.00 | 0.07 |
| (test prompts) | 29 | 35 | 36 | 28 | 150 |

What the edit does to the last prompt token at later layers. 'state': projection of (edited − unedited) on (flipped − unedited), as a share of the latter's squared length, summed over test prompts. 'operand axis': the same along the class-mean direction of the first operand at that layer. 'probe': share of test prompts for which that layer's least-squares probe of the operand's own line reads the other value (unedited, the probe reads the true value for L26: 1.00, L28: 1.00, L32: 1.00 of the test prompts).

| edit | measure | L26 | L28 | L32 |
|---|---|---|---|---|
| the answer tokens' states after layer 24 taken from the really flipped prompt | state | 0.75 | 0.42 | 0.34 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | operand axis | 0.74 | 0.34 | 0.36 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | probe | 0.95 | 0.62 | 0.52 |
| the answer tokens' states after layer 26 taken from the really flipped prompt | state | – | 0.63 | 0.55 |
| the answer tokens' states after layer 26 taken from the really flipped prompt | operand axis | – | 0.56 | 0.58 |
| the answer tokens' states after layer 26 taken from the really flipped prompt | probe | – | 0.98 | 0.92 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | state | – | – | 0.96 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | operand axis | – | – | 0.95 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | probe | – | – | 0.99 |
| partial swap after layer 24: only the operand's own term reversed | state | 0.47 | 0.28 | 0.24 |
| partial swap after layer 24: only the operand's own term reversed | operand axis | 0.74 | 0.35 | 0.35 |
| partial swap after layer 24: only the operand's own term reversed | probe | 0.97 | 0.54 | 0.40 |
| partial swap after layer 24: only the term of the operand pair reversed | state | 0.11 | 0.05 | 0.04 |
| partial swap after layer 24: only the term of the operand pair reversed | operand axis | -0.00 | -0.01 | -0.00 |
| partial swap after layer 24: only the term of the operand pair reversed | probe | 0.00 | 0.00 | 0.00 |
| partial swap after layer 24: the operand's own term and the pair term reversed | state | 0.58 | 0.33 | 0.28 |
| partial swap after layer 24: the operand's own term and the pair term reversed | operand axis | 0.74 | 0.34 | 0.35 |
| partial swap after layer 24: the operand's own term and the pair term reversed | probe | 0.96 | 0.56 | 0.46 |
| partial swap after layer 24: only the six terms that also contain an unused input reversed | state | 0.17 | 0.07 | 0.05 |
| partial swap after layer 24: only the six terms that also contain an unused input reversed | operand axis | -0.00 | -0.01 | -0.00 |
| partial swap after layer 24: only the six terms that also contain an unused input reversed | probe | 0.00 | 0.00 | 0.00 |
| partial swap after layer 26: only the operand's own term reversed | state | – | 0.40 | 0.37 |
| partial swap after layer 26: only the operand's own term reversed | operand axis | – | 0.57 | 0.58 |
| partial swap after layer 26: only the operand's own term reversed | probe | – | 0.99 | 0.87 |
| partial swap after layer 26: only the term of the operand pair reversed | state | – | 0.09 | 0.07 |
| partial swap after layer 26: only the term of the operand pair reversed | operand axis | – | -0.01 | -0.01 |
| partial swap after layer 26: only the term of the operand pair reversed | probe | – | 0.00 | 0.00 |
| partial swap after layer 26: the operand's own term and the pair term reversed | state | – | 0.50 | 0.46 |
| partial swap after layer 26: the operand's own term and the pair term reversed | operand axis | – | 0.56 | 0.58 |
| partial swap after layer 26: the operand's own term and the pair term reversed | probe | – | 0.99 | 0.91 |
| partial swap after layer 26: only the six terms that also contain an unused input reversed | state | – | 0.13 | 0.09 |
| partial swap after layer 26: only the six terms that also contain an unused input reversed | operand axis | – | -0.00 | 0.01 |
| partial swap after layer 26: only the six terms that also contain an unused input reversed | probe | – | 0.00 | 0.00 |
| partial swap after layer 28: only the operand's own term reversed | state | – | – | 0.53 |
| partial swap after layer 28: only the operand's own term reversed | operand axis | – | – | 0.94 |
| partial swap after layer 28: only the operand's own term reversed | probe | – | – | 0.98 |
| partial swap after layer 28: only the term of the operand pair reversed | state | – | – | 0.24 |
| partial swap after layer 28: only the term of the operand pair reversed | operand axis | – | – | -0.00 |
| partial swap after layer 28: only the term of the operand pair reversed | probe | – | – | 0.00 |
| partial swap after layer 28: the operand's own term and the pair term reversed | state | – | – | 0.79 |
| partial swap after layer 28: the operand's own term and the pair term reversed | operand axis | – | – | 0.94 |
| partial swap after layer 28: the operand's own term and the pair term reversed | probe | – | – | 0.99 |
| partial swap after layer 28: only the six terms that also contain an unused input reversed | state | – | – | 0.16 |
| partial swap after layer 28: only the six terms that also contain an unused input reversed | operand axis | – | – | 0.01 |
| partial swap after layer 28: only the six terms that also contain an unused input reversed | probe | – | – | 0.00 |

### Pretrained LM: from which layer on the answer tokens hold what the answer is built from (lm_terms35_coder3b_allcells.json; 576 one-gate prompts, 278 test prompts)

Each edit is made at the answer tokens of a test prompt and compared with the unedited model on the prompt in which the first operand is really flipped. 'slope': least-squares slope, through the origin, of the edit's change of the logit difference on the real change (1: the edit does what flipping the input does; 0: nothing). 'answers that change': a logit difference of exactly 0 counts one half; in brackets what the really flipped prompt does.

| edit | slope, all test prompts | slope, AND | slope, OR | slope, XOR | answers that change where the circuit says they should (real; prompts) | where it says they should not (real; prompts) | largest change of a logit difference |
|---|---|---|---|---|---|---|---|
| the answer tokens' states after layer 35 taken from the really flipped prompt | 1.00 | 1.00 | 1.00 | 1.00 | 0.83 (0.83; 215) | 0.05 (0.05; 63) | 6.500 |
| partial swap after layer 35: only the operand's own term reversed | 0.47 | 0.85 | 0.66 | 0.06 | 0.23 (0.83; 215) | 0.07 (0.05; 63) | 4.125 |
| partial swap after layer 35: only the term of the operand pair reversed | 0.35 | 0.10 | 0.22 | 0.62 | 0.55 (0.83; 215) | 0.09 (0.05; 63) | 3.250 |
| partial swap after layer 35: the operand's own term and the pair term reversed | 0.82 | 0.94 | 0.88 | 0.68 | 0.80 (0.83; 215) | 0.02 (0.05; 63) | 4.875 |
| partial swap after layer 35: only the six terms that also contain an unused input reversed | 0.18 | 0.07 | 0.11 | 0.32 | 0.14 (0.83; 215) | 0.00 (0.05; 63) | 3.125 |

Answers that change, by gate: where the circuit's answer changes when the first operand is flipped, and where it stays.

| edit | AND, changes | AND, stays | OR, changes | OR, stays | XOR, changes |
|---|---|---|---|---|---|
| the prompt with the first operand really flipped | 0.93 | 0.06 | 0.89 | 0.04 | 0.79 |
| the answer tokens' states after layer 35 taken from the really flipped prompt | 0.93 | 0.06 | 0.89 | 0.04 | 0.79 |
| partial swap after layer 35: only the operand's own term reversed | 0.71 | 0.07 | 0.60 | 0.07 | 0.06 |
| partial swap after layer 35: only the term of the operand pair reversed | 0.21 | 0.06 | 0.12 | 0.12 | 0.72 |
| partial swap after layer 35: the operand's own term and the pair term reversed | 0.93 | 0.03 | 0.96 | 0.02 | 0.74 |
| partial swap after layer 35: only the six terms that also contain an unused input reversed | 0.07 | 0.00 | 0.06 | 0.00 | 0.17 |
| (test prompts) | 29 | 35 | 36 | 28 | 150 |

What the edit does to the last prompt token at later layers. 'state': projection of (edited − unedited) on (flipped − unedited), as a share of the latter's squared length, summed over test prompts. 'operand axis': the same along the class-mean direction of the first operand at that layer. 'probe': share of test prompts for which that layer's least-squares probe of the operand's own line reads the other value (unedited, the probe reads the true value for L28: 1.00, L32: 1.00 of the test prompts).

| edit | measure | L28 | L32 |
|---|---|---|---|

### Pretrained LM: from which layer on the answer tokens hold what the answer is built from (lm_terms_coder3b_asym.json; 384 one-gate prompts, 140 test prompts)

Each edit is made at the answer tokens of a test prompt and compared with the unedited model on the prompt in which the first operand is really flipped. 'slope': least-squares slope, through the origin, of the edit's change of the logit difference on the real change (1: the edit does what flipping the input does; 0: nothing). 'answers that change': a logit difference of exactly 0 counts one half; in brackets what the really flipped prompt does.

| edit | slope, all test prompts | slope, GT | answers that change where the circuit says they should (real; prompts) | where it says they should not (real; prompts) | largest change of a logit difference |
|---|---|---|---|---|---|
| the answer tokens' states after layer 24 taken from the really flipped prompt | 0.66 | 0.66 | 0.51 (0.75; 75) | 0.07 (0.23; 65) | 1.750 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | 1.01 | 1.01 | 0.74 (0.75; 75) | 0.24 (0.23; 65) | 2.625 |
| partial swap after layer 24: only the operand's own term reversed | 0.47 | 0.47 | 0.35 (0.75; 75) | 0.08 (0.23; 65) | 1.750 |
| partial swap after layer 24: only the term of the operand pair reversed | 0.10 | 0.10 | 0.12 (0.75; 75) | 0.02 (0.23; 65) | 1.500 |
| partial swap after layer 24: the operand's own term and the pair term reversed | 0.58 | 0.58 | 0.48 (0.75; 75) | 0.09 (0.23; 65) | 2.000 |
| partial swap after layer 28: only the operand's own term reversed | 0.75 | 0.75 | 0.61 (0.75; 75) | 0.18 (0.23; 65) | 2.000 |
| partial swap after layer 28: only the term of the operand pair reversed | 0.15 | 0.15 | 0.13 (0.75; 75) | 0.01 (0.23; 65) | 1.125 |
| partial swap after layer 28: the operand's own term and the pair term reversed | 0.89 | 0.89 | 0.81 (0.75; 75) | 0.17 (0.23; 65) | 2.500 |

Answers that change, by gate: where the circuit's answer changes when the first operand is flipped, and where it stays.

| edit | GT, changes | GT, stays |
|---|---|---|
| the prompt with the first operand really flipped | 0.75 | 0.23 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | 0.51 | 0.07 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | 0.74 | 0.24 |
| partial swap after layer 24: only the operand's own term reversed | 0.35 | 0.08 |
| partial swap after layer 24: only the term of the operand pair reversed | 0.12 | 0.02 |
| partial swap after layer 24: the operand's own term and the pair term reversed | 0.48 | 0.09 |
| partial swap after layer 28: only the operand's own term reversed | 0.61 | 0.18 |
| partial swap after layer 28: only the term of the operand pair reversed | 0.13 | 0.01 |
| partial swap after layer 28: the operand's own term and the pair term reversed | 0.81 | 0.17 |
| (test prompts) | 75 | 65 |

What the edit does to the last prompt token at later layers. 'state': projection of (edited − unedited) on (flipped − unedited), as a share of the latter's squared length, summed over test prompts. 'operand axis': the same along the class-mean direction of the first operand at that layer. 'probe': share of test prompts for which that layer's least-squares probe of the operand's own line reads the other value (unedited, the probe reads the true value for L26: 1.00, L28: 1.00, L32: 1.00 of the test prompts).

| edit | measure | L26 | L28 | L32 |
|---|---|---|---|---|
| the answer tokens' states after layer 24 taken from the really flipped prompt | state | 0.80 | 0.66 | 0.67 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | operand axis | 0.75 | 0.59 | 0.59 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | probe | 1.00 | 0.94 | 0.84 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | state | – | – | 1.00 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | operand axis | – | – | 1.00 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | probe | – | – | 1.00 |
| partial swap after layer 24: only the operand's own term reversed | state | 0.47 | 0.41 | 0.43 |
| partial swap after layer 24: only the operand's own term reversed | operand axis | 0.79 | 0.62 | 0.61 |
| partial swap after layer 24: only the operand's own term reversed | probe | 1.00 | 0.94 | 0.88 |
| partial swap after layer 24: only the term of the operand pair reversed | state | 0.14 | 0.11 | 0.11 |
| partial swap after layer 24: only the term of the operand pair reversed | operand axis | -0.03 | -0.03 | -0.04 |
| partial swap after layer 24: only the term of the operand pair reversed | probe | 0.00 | 0.00 | 0.00 |
| partial swap after layer 24: the operand's own term and the pair term reversed | state | 0.62 | 0.53 | 0.56 |
| partial swap after layer 24: the operand's own term and the pair term reversed | operand axis | 0.77 | 0.60 | 0.59 |
| partial swap after layer 24: the operand's own term and the pair term reversed | probe | 1.00 | 0.91 | 0.86 |
| partial swap after layer 28: only the operand's own term reversed | state | – | – | 0.64 |
| partial swap after layer 28: only the operand's own term reversed | operand axis | – | – | 0.98 |
| partial swap after layer 28: only the operand's own term reversed | probe | – | – | 1.00 |
| partial swap after layer 28: only the term of the operand pair reversed | state | – | – | 0.15 |
| partial swap after layer 28: only the term of the operand pair reversed | operand axis | – | – | -0.01 |
| partial swap after layer 28: only the term of the operand pair reversed | probe | – | – | 0.00 |
| partial swap after layer 28: the operand's own term and the pair term reversed | state | – | – | 0.80 |
| partial swap after layer 28: the operand's own term and the pair term reversed | operand axis | – | – | 0.98 |
| partial swap after layer 28: the operand's own term and the pair term reversed | probe | – | – | 1.00 |

### Pretrained LM: from which layer on the answer tokens hold what the answer is built from (lm_window_phi4mini_allcells.json; 576 one-gate prompts, 258 test prompts)

Each edit is made at the answer tokens of a test prompt and compared with the unedited model on the prompt in which the first operand is really flipped. 'slope': least-squares slope, through the origin, of the edit's change of the logit difference on the real change (1: the edit does what flipping the input does; 0: nothing). 'answers that change': a logit difference of exactly 0 counts one half; in brackets what the really flipped prompt does.

| edit | slope, all test prompts | slope, AND | slope, OR | slope, XOR | answers that change where the circuit says they should (real; prompts) | where it says they should not (real; prompts) | largest change of a logit difference |
|---|---|---|---|---|---|---|---|
| the answer tokens' own stored states put back after layer 16 (control) | -0.00 | 0.00 | 0.00 | -0.00 | 0.00 (0.81; 187) | 0.00 (0.00; 71) | 0.250 |
| the answer tokens' states after layer 12 taken from the really flipped prompt | 0.04 | 0.02 | 0.08 | 0.02 | 0.03 (0.81; 187) | 0.00 (0.00; 71) | 1.000 |
| the answer tokens' states after layer 16 taken from the really flipped prompt | 0.41 | 0.46 | 0.52 | 0.33 | 0.34 (0.81; 187) | 0.00 (0.00; 71) | 4.250 |
| the answer tokens' states after layer 20 taken from the really flipped prompt | 0.93 | 0.91 | 0.89 | 0.96 | 0.73 (0.81; 187) | 0.00 (0.00; 71) | 6.500 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | 0.99 | 0.99 | 0.99 | 0.99 | 0.80 (0.81; 187) | 0.00 (0.00; 71) | 7.000 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | 1.00 | 1.00 | 0.99 | 1.00 | 0.80 (0.81; 187) | 0.00 (0.00; 71) | 6.750 |
| the answer tokens' states after layer 31 taken from the really flipped prompt | 1.00 | 1.00 | 1.00 | 1.00 | 0.81 (0.81; 187) | 0.00 (0.00; 71) | 7.000 |
| partial swap after layer 20: only the operand's own term reversed | 0.29 | 0.46 | 0.35 | 0.19 | 0.20 (0.81; 187) | 0.00 (0.00; 71) | 3.750 |
| partial swap after layer 20: only the term of the operand pair reversed | 0.32 | 0.28 | 0.30 | 0.36 | 0.26 (0.81; 187) | 0.00 (0.00; 71) | 3.500 |
| partial swap after layer 20: the operand's own term and the pair term reversed | 0.69 | 0.82 | 0.73 | 0.61 | 0.61 (0.81; 187) | 0.00 (0.00; 71) | 5.250 |
| partial swap after layer 24: only the operand's own term reversed | 0.24 | 0.42 | 0.30 | 0.11 | 0.14 (0.81; 187) | 0.00 (0.00; 71) | 3.250 |
| partial swap after layer 24: only the term of the operand pair reversed | 0.42 | 0.42 | 0.39 | 0.44 | 0.35 (0.81; 187) | 0.01 (0.00; 71) | 3.750 |
| partial swap after layer 24: the operand's own term and the pair term reversed | 0.70 | 0.88 | 0.76 | 0.58 | 0.63 (0.81; 187) | 0.00 (0.00; 71) | 5.500 |

The control (own stored states put back after layer 16) changes 1 of the 258 logit differences and the sign of 0.

Answers that change, by gate: where the circuit's answer changes when the first operand is flipped, and where it stays.

| edit | AND, changes | AND, stays | OR, changes | OR, stays | XOR, changes |
|---|---|---|---|---|---|
| the prompt with the first operand really flipped | 0.88 | 0.00 | 0.74 | 0.00 | 0.81 |
| the answer tokens' own stored states put back after layer 16 (control) | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| the answer tokens' states after layer 12 taken from the really flipped prompt | 0.06 | 0.00 | 0.03 | 0.00 | 0.03 |
| the answer tokens' states after layer 16 taken from the really flipped prompt | 0.42 | 0.00 | 0.39 | 0.00 | 0.31 |
| the answer tokens' states after layer 20 taken from the really flipped prompt | 0.65 | 0.00 | 0.66 | 0.00 | 0.76 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | 0.83 | 0.00 | 0.73 | 0.00 | 0.81 |
| the answer tokens' states after layer 28 taken from the really flipped prompt | 0.83 | 0.00 | 0.74 | 0.00 | 0.82 |
| the answer tokens' states after layer 31 taken from the really flipped prompt | 0.88 | 0.00 | 0.74 | 0.00 | 0.81 |
| partial swap after layer 20: only the operand's own term reversed | 0.38 | 0.00 | 0.15 | 0.00 | 0.18 |
| partial swap after layer 20: only the term of the operand pair reversed | 0.23 | 0.00 | 0.11 | 0.00 | 0.30 |
| partial swap after layer 20: the operand's own term and the pair term reversed | 0.62 | 0.00 | 0.77 | 0.00 | 0.57 |
| partial swap after layer 24: only the operand's own term reversed | 0.37 | 0.00 | 0.13 | 0.00 | 0.10 |
| partial swap after layer 24: only the term of the operand pair reversed | 0.38 | 0.00 | 0.18 | 0.03 | 0.39 |
| partial swap after layer 24: the operand's own term and the pair term reversed | 0.69 | 0.00 | 0.84 | 0.00 | 0.56 |
| (test prompts) | 26 | 38 | 31 | 33 | 130 |

What the edit does to the last prompt token at later layers. 'state': projection of (edited − unedited) on (flipped − unedited), as a share of the latter's squared length, summed over test prompts. 'operand axis': the same along the class-mean direction of the first operand at that layer. 'probe': share of test prompts for which that layer's least-squares probe of the operand's own line reads the other value (unedited, the probe reads the true value for L20: 1.00, L24: 1.00, L28: 1.00 of the test prompts).

| edit | measure | L20 | L24 | L28 |
|---|---|---|---|---|
| the answer tokens' own stored states put back after layer 16 (control) | state | -0.00 | -0.00 | -0.00 |
| the answer tokens' own stored states put back after layer 16 (control) | operand axis | -0.00 | 0.00 | 0.00 |
| the answer tokens' own stored states put back after layer 16 (control) | probe | 0.00 | 0.00 | 0.00 |
| the answer tokens' states after layer 12 taken from the really flipped prompt | state | 0.08 | 0.06 | 0.06 |
| the answer tokens' states after layer 12 taken from the really flipped prompt | operand axis | 0.08 | 0.07 | 0.08 |
| the answer tokens' states after layer 12 taken from the really flipped prompt | probe | 0.00 | 0.00 | 0.00 |
| the answer tokens' states after layer 16 taken from the really flipped prompt | state | 0.55 | 0.47 | 0.47 |
| the answer tokens' states after layer 16 taken from the really flipped prompt | operand axis | 0.53 | 0.48 | 0.50 |
| the answer tokens' states after layer 16 taken from the really flipped prompt | probe | 0.81 | 0.64 | 0.61 |
| the answer tokens' states after layer 20 taken from the really flipped prompt | state | – | 0.96 | 0.97 |
| the answer tokens' states after layer 20 taken from the really flipped prompt | operand axis | – | 0.96 | 0.98 |
| the answer tokens' states after layer 20 taken from the really flipped prompt | probe | – | 0.99 | 0.99 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | state | – | – | 1.00 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | operand axis | – | – | 1.00 |
| the answer tokens' states after layer 24 taken from the really flipped prompt | probe | – | – | 1.00 |
| partial swap after layer 20: only the operand's own term reversed | state | – | 0.38 | 0.38 |
| partial swap after layer 20: only the operand's own term reversed | operand axis | – | 0.83 | 0.73 |
| partial swap after layer 20: only the operand's own term reversed | probe | – | 0.98 | 0.98 |
| partial swap after layer 20: only the term of the operand pair reversed | state | – | 0.26 | 0.26 |
| partial swap after layer 20: only the term of the operand pair reversed | operand axis | – | 0.07 | 0.11 |
| partial swap after layer 20: only the term of the operand pair reversed | probe | – | 0.00 | 0.00 |
| partial swap after layer 20: the operand's own term and the pair term reversed | state | – | 0.66 | 0.66 |
| partial swap after layer 20: the operand's own term and the pair term reversed | operand axis | – | 0.91 | 0.85 |
| partial swap after layer 20: the operand's own term and the pair term reversed | probe | – | 0.99 | 0.99 |
| partial swap after layer 24: only the operand's own term reversed | state | – | – | 0.33 |
| partial swap after layer 24: only the operand's own term reversed | operand axis | – | – | 0.70 |
| partial swap after layer 24: only the operand's own term reversed | probe | – | – | 1.00 |
| partial swap after layer 24: only the term of the operand pair reversed | state | – | – | 0.31 |
| partial swap after layer 24: only the term of the operand pair reversed | operand axis | – | – | 0.13 |
| partial swap after layer 24: only the term of the operand pair reversed | probe | – | – | 0.00 |
| partial swap after layer 24: the operand's own term and the pair term reversed | state | – | – | 0.64 |
| partial swap after layer 24: the operand's own term and the pair term reversed | operand axis | – | – | 0.84 |
| partial swap after layer 24: the operand's own term and the pair term reversed | probe | – | – | 1.00 |

### Pretrained LM: one-direction edits and swaps in parts, like for like (lm_operands_coder3b_allcells.json, lm_addonce_coder3b_allcells.json, lm_window_coder3b_allcells.json, lm_terms_coder3b_allcells.json, lm_terms35_coder3b_allcells.json)

Every row is an edit at the three answer tokens of the same test prompts, scored against the unedited model on the prompt with the first operand really flipped: the least-squares slope through the origin of the edit's change of the logit difference on the real change, by gate, and the answers that change where the circuit says they should and where it says they should not (a logit difference of exactly 0 counts one half; in brackets what the really flipped prompt does, and the number of prompts). First the edits made after one layer, with the later layers left to run; then the edits held to the last layer. Holding a part of the state to the end sets the last answer token's last state, so it is the swap of that part after the last layer. Last column: whether the file's test prompts and their unedited logit differences are those of the first file.

| what is changed | when | slope, AND | slope, OR | slope, XOR | answers that change where they should (real; prompts) | where they should not (real; prompts) | same test prompts |
|---|---|---|---|---|---|---|---|
| the whole state (all eight terms) | swapped after layer 12 | -0.00 | 0.00 | -0.00 | 0.00 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the whole state (all eight terms) | swapped after layer 16 | 0.01 | 0.01 | 0.00 | 0.00 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the whole state (all eight terms) | swapped after layer 20 | 0.02 | 0.06 | 0.04 | 0.02 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the whole state (all eight terms) | swapped after layer 22 | 0.08 | 0.14 | 0.11 | 0.07 (0.83; 215) | 0.00 (0.05; 63) | yes |
| one direction, the role (class means over all lines) | added once after layer 24 | 0.27 | 0.30 | 0.16 | 0.14 (0.83; 215) | 0.00 (0.05; 63) | yes |
| one direction, the operand's own input line | added once after layer 24 | 0.30 | 0.28 | 0.16 | 0.14 (0.83; 215) | 0.00 (0.05; 63) | yes |
| one direction, the two input lines the gate does not read | added once after layer 24 | 0.29 | 0.28 | 0.17 | 0.14 (0.83; 215) | 0.00 (0.05; 63) | yes |
| a random direction, the role's step | added once after layer 24 | 0.01 | 0.00 | 0.01 | 0.02 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the operand's own term | swapped after layer 24 | 0.35 | 0.36 | 0.16 | 0.17 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the term of the operand pair | swapped after layer 24 | 0.03 | 0.04 | 0.07 | 0.05 (0.83; 215) | 0.00 (0.05; 63) | yes |
| own term and pair term | swapped after layer 24 | 0.38 | 0.42 | 0.25 | 0.22 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the six terms with an unused input | swapped after layer 24 | 0.04 | 0.02 | 0.04 | 0.02 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the whole state (all eight terms) | swapped after layer 24 | 0.41 | 0.48 | 0.31 | 0.26 (0.83; 215) | 0.00 (0.05; 63) | yes |
| one direction, the role (class means over all lines) | added once after layer 26 | 0.48 | 0.38 | 0.18 | 0.21 (0.83; 215) | 0.00 (0.05; 63) | yes |
| one direction, the operand's own input line | added once after layer 26 | 0.49 | 0.33 | 0.18 | 0.17 (0.83; 215) | 0.00 (0.05; 63) | yes |
| one direction, the two input lines the gate does not read | added once after layer 26 | 0.47 | 0.33 | 0.18 | 0.18 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the operand's own term | swapped after layer 26 | 0.67 | 0.55 | 0.20 | 0.27 (0.83; 215) | 0.02 (0.05; 63) | yes |
| the term of the operand pair | swapped after layer 26 | 0.08 | 0.09 | 0.14 | 0.12 (0.83; 215) | 0.00 (0.05; 63) | yes |
| own term and pair term | swapped after layer 26 | 0.74 | 0.69 | 0.36 | 0.41 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the six terms with an unused input | swapped after layer 26 | 0.06 | 0.07 | 0.11 | 0.05 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the whole state (all eight terms) | swapped after layer 26 | 0.78 | 0.79 | 0.48 | 0.44 (0.83; 215) | 0.02 (0.05; 63) | yes |
| one direction, the role (class means over all lines) | added once after layer 28 | 0.39 | 0.33 | 0.29 | 0.21 (0.83; 215) | 0.00 (0.05; 63) | yes |
| one direction, the operand's own input line | added once after layer 28 | 0.38 | 0.28 | 0.25 | 0.17 (0.83; 215) | 0.00 (0.05; 63) | yes |
| one direction, the two input lines the gate does not read | added once after layer 28 | 0.36 | 0.27 | 0.24 | 0.19 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the operand's own term | swapped after layer 28 | 0.75 | 0.63 | 0.30 | 0.33 (0.83; 215) | 0.02 (0.05; 63) | yes |
| the term of the operand pair | swapped after layer 28 | 0.15 | 0.19 | 0.40 | 0.35 (0.83; 215) | 0.06 (0.05; 63) | yes |
| own term and pair term | swapped after layer 28 | 0.87 | 0.85 | 0.76 | 0.80 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the six terms with an unused input | swapped after layer 28 | 0.08 | 0.07 | 0.17 | 0.06 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the whole state (all eight terms) | swapped after layer 28 | 0.94 | 0.94 | 0.94 | 0.82 (0.83; 215) | 0.04 (0.05; 63) | yes |
| one direction, the role (class means over all lines) | held from layer 0 to the last | 0.62 | 0.65 | 0.50 | 0.53 (0.83; 215) | 0.01 (0.05; 63) | yes |
| one direction, the operand's own input line | held from layer 0 to the last | 0.60 | 0.52 | 0.41 | 0.41 (0.83; 215) | 0.00 (0.05; 63) | yes |
| one direction, the two input lines the gate does not read | held from layer 0 to the last | 0.58 | 0.53 | 0.41 | 0.44 (0.83; 215) | 0.02 (0.05; 63) | yes |
| a random direction, the role's step | held from layer 0 to the last | 0.02 | 0.02 | 0.03 | 0.05 (0.83; 215) | 0.00 (0.05; 63) | yes |
| one direction, the role (class means over all lines) | held from layer 24 to the last | 0.63 | 0.66 | 0.49 | 0.53 (0.83; 215) | 0.02 (0.05; 63) | yes |
| one direction, the operand's own input line | held from layer 24 to the last | 0.61 | 0.55 | 0.41 | 0.42 (0.83; 215) | 0.00 (0.05; 63) | yes |
| one direction, the two input lines the gate does not read | held from layer 24 to the last | 0.63 | 0.55 | 0.40 | 0.44 (0.83; 215) | 0.02 (0.05; 63) | yes |
| a random direction, the role's step | held from layer 24 to the last | 0.03 | 0.03 | 0.03 | 0.06 (0.83; 215) | 0.00 (0.05; 63) | yes |
| one direction, the role (class means over all lines) | held from layer 28 to the last | 0.45 | 0.39 | 0.28 | 0.23 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the operand's own term | swapped after layer 35 (the last: the same as held to the end) | 0.85 | 0.66 | 0.06 | 0.23 (0.83; 215) | 0.07 (0.05; 63) | yes |
| the term of the operand pair | swapped after layer 35 (the last: the same as held to the end) | 0.10 | 0.22 | 0.62 | 0.55 (0.83; 215) | 0.09 (0.05; 63) | yes |
| own term and pair term | swapped after layer 35 (the last: the same as held to the end) | 0.94 | 0.88 | 0.68 | 0.80 (0.83; 215) | 0.02 (0.05; 63) | yes |
| the six terms with an unused input | swapped after layer 35 (the last: the same as held to the end) | 0.07 | 0.11 | 0.32 | 0.14 (0.83; 215) | 0.00 (0.05; 63) | yes |
| the whole state (all eight terms) | swapped after layer 35 (the last: the same as held to the end) | 1.00 | 1.00 | 1.00 | 0.83 (0.83; 215) | 0.05 (0.05; 63) | yes |

### Pretrained LM: the real change of the logit difference, taken apart at the output (lm_operands_coder3b_allcells.json; 278 test prompts)

Over the 16 prompts of a gate line the unedited logit difference is an exact sum of 15 terms, and flipping an operand reverses the 8 that contain it. Each column is the least-squares slope through the origin of one part of that change on the whole change, over the test prompts: the operand's own term, the term of the operand pair, both, and the six terms that also contain an input the gate does not read. An edit whose effect on the output does not depend on the other inputs can reproduce at most the first column. (All eight terms together give the real change to within 0.000.)

| gate | flipped | test prompts | own term | pair term | own and pair | terms with an unused input |
|---|---|---|---|---|---|---|
| AND | first operand | 64 | 0.85 | 0.09 | 0.94 | 0.06 |
| AND | second operand | 64 | 0.85 | 0.12 | 0.97 | 0.03 |
| OR | first operand | 64 | 0.68 | 0.21 | 0.89 | 0.11 |
| OR | second operand | 64 | 0.74 | 0.24 | 0.98 | 0.02 |
| XOR | first operand | 150 | 0.06 | 0.62 | 0.68 | 0.32 |
| XOR | second operand | 150 | 0.02 | 0.66 | 0.68 | 0.32 |

### Pretrained LM: the real change of the logit difference, taken apart at the output (lm_operands_coder3b_asym.json; 140 test prompts)

Over the 16 prompts of a gate line the unedited logit difference is an exact sum of 15 terms, and flipping an operand reverses the 8 that contain it. Each column is the least-squares slope through the origin of one part of that change on the whole change, over the test prompts: the operand's own term, the term of the operand pair, both, and the six terms that also contain an input the gate does not read. An edit whose effect on the output does not depend on the other inputs can reproduce at most the first column. (All eight terms together give the real change to within 0.000.)

| gate | flipped | test prompts | own term | pair term | own and pair | terms with an unused input |
|---|---|---|---|---|---|---|
| GT | first operand | 140 | 0.73 | 0.17 | 0.91 | 0.09 |
| GT | second operand | 140 | 0.68 | 0.16 | 0.84 | 0.16 |

### Pretrained LM: the real change of the logit difference, taken apart at the output (lm_operands_coder3b_asym_shots11.json; 282 test prompts)

Over the 16 prompts of a gate line the unedited logit difference is an exact sum of 15 terms, and flipping an operand reverses the 8 that contain it. Each column is the least-squares slope through the origin of one part of that change on the whole change, over the test prompts: the operand's own term, the term of the operand pair, both, and the six terms that also contain an input the gate does not read. An edit whose effect on the output does not depend on the other inputs can reproduce at most the first column. (All eight terms together give the real change to within 0.000.)

| gate | flipped | test prompts | own term | pair term | own and pair | terms with an unused input |
|---|---|---|---|---|---|---|
| GT | first operand | 144 | 0.76 | 0.06 | 0.82 | 0.18 |
| GT | second operand | 144 | 0.67 | 0.09 | 0.76 | 0.24 |
| LT | first operand | 138 | 0.34 | 0.20 | 0.55 | 0.45 |
| LT | second operand | 138 | 0.53 | 0.10 | 0.63 | 0.37 |

### Pretrained LM: the real change of the logit difference, taken apart at the output (lm_operands_phi4mini_allcells.json; 258 test prompts)

Over the 16 prompts of a gate line the unedited logit difference is an exact sum of 15 terms, and flipping an operand reverses the 8 that contain it. Each column is the least-squares slope through the origin of one part of that change on the whole change, over the test prompts: the operand's own term, the term of the operand pair, both, and the six terms that also contain an input the gate does not read. An edit whose effect on the output does not depend on the other inputs can reproduce at most the first column. (All eight terms together give the real change to within 0.000.)

| gate | flipped | test prompts | own term | pair term | own and pair | terms with an unused input |
|---|---|---|---|---|---|---|
| AND | first operand | 64 | 0.43 | 0.43 | 0.85 | 0.15 |
| AND | second operand | 64 | 0.40 | 0.51 | 0.92 | 0.08 |
| OR | first operand | 64 | 0.35 | 0.41 | 0.76 | 0.24 |
| OR | second operand | 64 | 0.37 | 0.38 | 0.75 | 0.25 |
| XOR | first operand | 130 | 0.07 | 0.48 | 0.55 | 0.45 |
| XOR | second operand | 130 | 0.07 | 0.48 | 0.54 | 0.46 |

### Pretrained LM: the number of threads and the 16-bit logit grid (lm_window_coder3b_allcells.json, 2 threads; lm_terms_coder3b_allcells_threads3.json, 3 threads)

| test prompts, first run | second run | in both | of those: logit difference not equal | differs by one grid step (0.125) | by two (0.25) | by more | sign differs |
|---|---|---|---|---|---|---|---|
| 278 | 279 | 244 | 88 | 87 | 1 | 0 | 0 |

A test prompt is one the unedited model answers correctly with a logit difference that is not zero; for AND and OR 64 of them are drawn at random, so a prompt that moves onto or off a tie changes the whole draw.

### Pretrained LM: the number of threads recorded in each result file

| threads | files | result files (results/NAME.json) |
|---|---|---|
| 1 | 1 | lm_noise_floor_coder05b_q8 |
| 2 | 27 | lm_addonce_coder3b_allcells, lm_ans_coder3b_andor, lm_ans_coder3b_andor_geom, lm_ans_phi4mini_andor_geom, lm_behavior_coder3b_mixed_n300, lm_behavior_coder3b_mixed_shots8, lm_behavior_coder3b_mixed_shots9, lm_behavior_coder3b_q8_mixed_n300, lm_behavior_coder3b_q8_mixed_shots8, lm_behavior_coder7b_q8_mixed_n100, lm_behavior_phi4mini_mixed, lm_depth2_coder3b_q8, lm_depth2_coder3b_q8_shots8, lm_depth2_forms_coder3b_q8, lm_inplace_coder3b_andor, lm_operands_coder3b_allcells, lm_operands_coder3b_asym, lm_operands_coder3b_asym_cells, lm_paths_coder3b_andor_fine, lm_paths_coder3b_mixed, lm_paths_phi4mini_mixed, lm_terms35_coder3b_allcells, lm_terms_coder3b_allcells, lm_terms_coder3b_asym, lm_trace_coder3b_d2, lm_trace_coder3b_d2_path, lm_window_coder3b_allcells |
| 3 | 22 | lm_behavior_coder3b_andor_randnames, lm_behavior_coder3b_andor_randnames_same, lm_behavior_coder3b_andor_shots8, lm_behavior_coder3b_andor_shots9, lm_behavior_coder3b_py_4, lm_behavior_coder3b_py_8, lm_behavior_coder3b_spec, lm_behavior_coder3b_spec_8, lm_behavior_coder3b_spec_AND,OR, lm_behavior_coder3b_spec_XOR, lm_depth2_coder3b, lm_depth2_coder3b_shots8, lm_depth2_edit_coder3b, lm_depth2_edit_coder3b_shots8, lm_depth2_phi4mini, lm_operands_coder3b_allcells_shots8, lm_operands_coder3b_asym_shots11, lm_operands_phi4mini_allcells, lm_probe_coder3b_tree, lm_probe_coder3b_tree_run2, lm_terms_coder3b_allcells_threads3, lm_window_phi4mini_allcells |
| 4 | 10 | lm_behavior_coder14b_q5_mixed_n100, lm_depth2_coder14b_q5, lm_depth2_cross_coder14b_q5, lm_depth2_cross_coder14b_q5_coord, lm_depth2_dir_coder14b_q5, lm_depth2_forms_coder14b_q5, lm_depth2_swap_coder14b_q5, lm_depth2_tokens_coder14b_q5, lm_depth3_edit_coder14b_q5, lm_noise_floor_coder14b_q5 |
| not recorded (no model is run, or the screen) | 14 | lm_anova_coder3b_allcells, lm_anova_coder3b_allcells_shots8, lm_anova_coder3b_asym, lm_anova_coder3b_asym_shots11, lm_anova_phi4mini_allcells, lm_depth2_classes_coder14b_q5, lm_depth2_classes_coder3b_q8, lm_depth2_classes_coder3b_q8_shots8, lm_depth3_coder14b_q5, lm_probe_counts_coder3b_tree, lm_probe_iters_coder3b_tree, lm_probe_splits_coder3b_tree, lm_probe_warnings_coder3b_tree, lm_screen |

### Pretrained LM: one coordinate at the gate lines (lm_inplace_coder3b_andor.json; 160 distinct prompts, accuracy 0.89)

| variable | measure | pairs | whole line, all layers | the readoff tokens, all layers | one coordinate from the flipped run | one coordinate to the other class mean | everything except that coordinate | random coordinate, moved as far |
|---|---|---|---|---|---|---|---|---|
| input variable, at its value token (positive control) | share of the answer shift, mean ± s.e. | 30 | 1.00 ± 0.01 | 1.00 ± 0.01 | 0.99 ± 0.01 | 0.99 ± 0.02 | -0.05 ± 0.06 | 0.21 ± 0.06 |
| input variable, at its value token (positive control) | share, pooled over pairs | 30 | 0.99 | 0.99 | 0.99 | 0.99 | -0.02 | 0.20 |
| input variable, at its value token (positive control) | answer should not change: mean change of the logit difference | 30 | -0.17 ± 0.24 | -0.18 ± 0.24 | -0.17 ± 0.24 | -0.17 ± 0.24 | +0.02 ± 0.07 | +0.11 ± 0.11 |
| middle gate, at its line | share of the answer shift, mean ± s.e. | 40 | 0.25 ± 0.04 | 0.19 ± 0.02 | 0.20 ± 0.02 | 0.29 ± 0.05 | 0.02 ± 0.02 | 0.02 ± 0.01 |
| middle gate, at its line | share, pooled over pairs | 40 | 0.27 | 0.20 | 0.19 | 0.27 | 0.05 | 0.02 |
| middle gate, at its line | answer should not change: mean change of the logit difference | 40 | -0.20 ± 0.06 | -0.10 ± 0.04 | -0.07 ± 0.03 | -0.11 ± 0.05 | -0.08 ± 0.03 | +0.00 ± 0.01 |
| last gate, at its line | share of the answer shift, mean ± s.e. | 40 | 0.34 ± 0.04 | 0.14 ± 0.03 | 0.16 ± 0.02 | 0.20 ± 0.04 | -0.00 ± 0.02 | -0.00 ± 0.01 |
| last gate, at its line | share, pooled over pairs | 40 | 0.29 | 0.12 | 0.13 | 0.16 | 0.01 | 0.00 |

Shift of the logit difference in the direction of the variable's change (mean ± s.e.), and the share of answers that change, by whether the circuit says the answer should change:

| variable | the answer | pairs | mean abs. logit difference before the edit | between the two prompts | whole line, all layers | the readoff tokens, all layers | one coordinate from the flipped run | one coordinate to the other class mean | everything except that coordinate | random coordinate, moved as far |
|---|---|---|---|---|---|---|---|---|---|---|
| input variable, at its value token | should change | 30 (25 distinct; 3 with a logit difference of exactly 0 on one side) | 0.75 | +1.58 ± 0.12 | +1.57 ± 0.12 (0.95) | +1.56 ± 0.12 (0.95) | +1.57 ± 0.12 (0.93) | +1.57 ± 0.13 (0.95) | -0.03 ± 0.08 (0.10) | +0.31 ± 0.07 (0.15) |
| input variable, at its value token | should not change | 30 (29 distinct; 3 with a logit difference of exactly 0 on one side) | 1.38 | +1.21 ± 0.10 | +1.22 ± 0.10 (0.05) | +1.22 ± 0.10 (0.05) | +1.22 ± 0.10 (0.05) | +1.21 ± 0.10 (0.05) | +0.10 ± 0.07 (0.07) | +0.15 ± 0.11 (0.12) |
| middle gate, at its line | should change | 40 (26 distinct; 4 with a logit difference of exactly 0 on one side) | 0.75 | +1.51 ± 0.09 | +0.40 ± 0.06 (0.17) | +0.30 ± 0.04 (0.12) | +0.29 ± 0.03 (0.16) | +0.41 ± 0.07 (0.28) | +0.07 ± 0.03 (0.04) | +0.03 ± 0.01 (0.04) |
| middle gate, at its line | should not change | 40 (26 distinct; 3 with a logit difference of exactly 0 on one side) | 1.73 | +1.60 ± 0.08 | +0.28 ± 0.05 (0.03) | +0.20 ± 0.03 (0.03) | +0.17 ± 0.02 (0.03) | +0.28 ± 0.03 (0.03) | +0.09 ± 0.02 (0.03) | -0.00 ± 0.01 (0.01) |
| last gate, at its line | should change | 40 (30 distinct; 4 with a logit difference of exactly 0 on one side) | 0.94 | +1.82 ± 0.09 | +0.53 ± 0.05 (0.26) | +0.22 ± 0.04 (0.15) | +0.24 ± 0.02 (0.12) | +0.29 ± 0.05 (0.14) | +0.02 ± 0.03 (0.09) | +0.00 ± 0.01 (0.00) |

The pairs were chosen before the tie rule of the other tables: a logit difference of exactly 0 counted as the answer 0. A pair used in both directions counts twice. The random coordinate is a new random direction at every layer and token.

### Small model: accuracy by depth of the queried gate

| depth | accuracy (seed 0) | gates | accuracy when the value needs the deepest operand (gates) | accuracy (seed 1) | gates | accuracy when the value needs the deepest operand (gates) | accuracy (seed 2) | gates | accuracy when the value needs the deepest operand (gates) | accuracy (control (named queries on inputs only)) | gates | accuracy when the value needs the deepest operand (gates) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1.000 | 4093 | 1.00 (4093) | 0.999 | 4093 | 1.00 (4093) | 0.995 | 4093 | 1.00 (4093) | 0.999 | 4093 | 1.00 (4093) |
| 2 | 0.992 | 2970 | 0.99 (2328) | 0.889 | 2970 | 0.86 (2328) | 0.869 | 2970 | 0.83 (2328) | 0.952 | 2970 | 0.94 (2328) |
| 3 | 0.971 | 2043 | 0.96 (1291) | 0.805 | 2043 | 0.75 (1291) | 0.780 | 2043 | 0.71 (1291) | 0.870 | 2043 | 0.82 (1291) |
| 4 | 0.932 | 1385 | 0.90 (669) | 0.781 | 1385 | 0.73 (669) | 0.765 | 1385 | 0.71 (669) | 0.835 | 1385 | 0.78 (669) |
| 5 | 0.889 | 918 | 0.84 (364) | 0.721 | 918 | 0.67 (364) | 0.690 | 918 | 0.64 (364) | 0.778 | 918 | 0.70 (364) |
| 6 | 0.780 | 591 | 0.75 (181) | 0.699 | 591 | 0.66 (181) | 0.660 | 591 | 0.56 (181) | 0.712 | 591 | 0.66 (181) |
| 7 | 0.736 | 356 | 0.66 (100) | 0.643 | 356 | 0.62 (100) | 0.635 | 356 | 0.56 (100) | 0.713 | 356 | 0.62 (100) |
| 8 | 0.705 | 210 | 0.77 (52) | 0.676 | 210 | 0.75 (52) | 0.648 | 210 | 0.65 (52) | 0.705 | 210 | 0.69 (52) |
| 9 | 0.682 | 85 | 0.50 (10) | 0.647 | 85 | 0.50 (10) | 0.682 | 85 | 0.70 (10) | 0.588 | 85 | 0.60 (10) |

seed 0 (tiny_L8): all gates 0.952 (n=12700); by gate type AND 0.965, OR 0.968, XOR 0.936; depth-2 gates by type AND 0.991, OR 0.993, XOR 0.991; a guess from the gate word alone is right for 0.641 of these gates, the more frequent value of the gate over all input assignments for 0.651

seed 1 (tiny_L8_s1): all gates 0.865 (n=12700); by gate type AND 0.913, OR 0.907, XOR 0.814; depth-2 gates by type AND 0.932, OR 0.918, XOR 0.855; a guess from the gate word alone is right for 0.641 of these gates, the more frequent value of the gate over all input assignments for 0.651

seed 2 (tiny_L8_s2): all gates 0.849 (n=12700); by gate type AND 0.896, OR 0.897, XOR 0.795; depth-2 gates by type AND 0.890, OR 0.916, XOR 0.836; a guess from the gate word alone is right for 0.641 of these gates, the more frequent value of the gate over all input assignments for 0.651

control (named queries on inputs only) (tiny_L8_inq): all gates 0.903 (n=12700); by gate type AND 0.936, OR 0.931, XOR 0.868; depth-2 gates by type AND 0.967, OR 0.958, XOR 0.942; a guess from the gate word alone is right for 0.641 of these gates, the more frequent value of the gate over all input assignments for 0.651

### Small model: the trained models side by side (edits held from layer 3)

| measure | seed 0 | seed 1 | seed 2 | control (named queries on inputs only) |
|---|---|---|---|---|
| accuracy, all gates | 0.952 | 0.865 | 0.849 | 0.903 |
| accuracy, depth 1 | 1.000 | 0.999 | 0.995 | 0.999 |
| accuracy, depth 2 | 0.992 | 0.889 | 0.869 | 0.952 |
| accuracy, depth 3 | 0.971 | 0.805 | 0.780 | 0.870 |
| accuracy, depth 4 | 0.932 | 0.781 | 0.765 | 0.835 |
| accuracy, depth-2 XOR gates | 0.991 | 0.855 | 0.836 | 0.942 |
| named query (asked for in the curriculum), inputs | 0.99 | 1.00 | 1.00 | 1.00 |
| named query, depth-1 gates | 0.92 | 0.70 | 0.66 | 0.69 |
| named query, depth-2 gates | 0.85 | 0.62 | 0.60 | 0.63 |
| output head at a gate line's newline gives the gate's value, depth 2 | 0.99 | 0.70 | 0.85 | 0.94 |
| readoff at a use site that names an input, layer 6 | 1.00 | 1.00 | 0.99 | 1.00 |
| readoff at a use site that names a depth-1 gate, layer 6 | 0.99 | 0.69 | 0.54 | 0.85 |
| readoff at a use site that names a depth-2 gate, layer 6 | 0.95 | 0.63 | 0.53 | 0.72 |
| one coordinate at one use site that names an input, set to the other mean: reading gate flips when it should | 0.96 (1539) | 0.93 (1484) | 0.66 (1476) | 0.96 (1520) |
| ... whole activation of that token from a run with the other value | 0.99 (1539) | 0.96 (1484) | 0.89 (1476) | 0.97 (1520) |
| one coordinate at one use site that names a depth-1 gate, set to the other mean: reading gate flips when it should | 0.96 (518) | 0.55 (433) | 0.34 (424) | 0.82 (474) |
| ... whole activation of that token from a run with the other value | 0.89 (518) | 0.15 (433) | 0.05 (424) | 0.33 (474) |
| one coordinate at one use site that names a depth-2 gate, set to the other mean: reading gate flips when it should | 0.90 (331) | 0.40 (272) | 0.25 (253) | 0.67 (296) |
| ... whole activation of that token from a run with the other value | 0.79 (331) | 0.11 (272) | 0.03 (253) | 0.26 (296) |
| ... reading gate stays when it should (all operands) | 0.99 (977) | 0.98 (962) | 0.99 (959) | 0.99 (968) |
| ... random coordinate, moved as far (all operands) | 0.14 (2740) | 0.07 (2472) | 0.05 (2430) | 0.13 (2600) |
| every use site of a variable edited: gates that should flip, flip | 0.87 (1549) | 0.65 (1353) | 0.45 (1284) | 0.78 (1418) |
| ... gates that should stay, stay | 0.96 (1048) | 0.94 (970) | 0.93 (971) | 0.93 (992) |
| route (input reaches the last gate only through other gates): pairs | 217 | 181 | 155 | 196 |
| ... operand tokens that name an input, frozen: share of the effect that arrives | 0.03 ± 0.01 | 0.11 ± 0.02 | 0.15 ± 0.03 | 0.03 ± 0.01 |
| ... operand tokens that name a gate, frozen | 0.18 ± 0.02 | 0.93 ± 0.02 | 0.97 ± 0.01 | 0.74 ± 0.03 |
| ... operand tokens that name a gate, alone | 0.83 ± 0.03 | 0.11 ± 0.02 | 0.04 ± 0.01 | 0.35 ± 0.04 |
| ... newlines of gate lines, frozen | 0.67 ± 0.04 | 0.96 ± 0.01 | 0.55 ± 0.06 | 0.61 ± 0.09 |
| ... newlines of gate lines, alone | 0.40 ± 0.04 | 0.05 ± 0.01 | 0.53 ± 0.05 | 0.38 ± 0.08 |
| ... every gate-line token except those naming inputs, frozen | 0.28 ± 0.06 | 0.95 ± 0.21 | 0.57 ± 0.10 | 0.63 ± 0.16 |
| ... the same: the last gate still gives the flipped answer | 0.14 | 0.74 | 0.50 | 0.65 |
| ... gate lines alone (the ceiling for that share of answers) | 1.00 | 0.92 | 0.94 | 0.98 |
| XOR gate read by an XOR gate: probe for the operand gate's value at the reader's answer query, layer 6 | 0.74 | 0.61 | 0.53 | 0.63 |
| probe at the newline of a depth-1 XOR gate's line, layer 6 | 0.99 | 0.73 | 0.92 | – |

### Small model: what the curriculum asked for (named queries), and the output head away from the answer queries

| reading | model | input | depth 1 | depth 2 | depth 3 | depth 4 | depth 5 or more |
|---|---|---|---|---|---|---|---|
| named query: value of the variable, asked by name after the circuit | seed 0 | 0.99 | 0.92 | 0.85 | 0.76 | 0.70 | 0.64 |
| named query: value of the variable, asked by name after the circuit | seed 1 | 1.00 | 0.70 | 0.62 | 0.63 | 0.60 | 0.60 |
| named query: value of the variable, asked by name after the circuit | seed 2 | 1.00 | 0.66 | 0.60 | 0.59 | 0.63 | 0.58 |
| named query: value of the variable, asked by name after the circuit | control (named queries on inputs only) | 1.00 | 0.69 | 0.63 | 0.58 | 0.59 | 0.59 |
| output head at an operand token: value of the variable it names | seed 0 | 1.00 | 0.96 | 0.89 | 0.84 | 0.76 | 0.66 |
| output head at an operand token: value of the variable it names | seed 1 | 1.00 | 0.76 | 0.63 | 0.66 | 0.63 | 0.59 |
| output head at an operand token: value of the variable it names | seed 2 | 0.99 | 0.65 | 0.60 | 0.56 | 0.57 | 0.54 |
| output head at an operand token: value of the variable it names | control (named queries on inputs only) | 1.00 | 0.67 | 0.61 | 0.53 | 0.53 | 0.54 |
| output head at a gate line's newline: the gate's value | seed 0 | – | 1.00 | 0.99 | 0.97 | 0.94 | 0.80 |
| output head at a gate line's newline: the gate's value | seed 1 | – | 0.83 | 0.70 | 0.66 | 0.61 | 0.61 |
| output head at a gate line's newline: the gate's value | seed 2 | – | 0.99 | 0.85 | 0.76 | 0.76 | 0.65 |
| output head at a gate line's newline: the gate's value | control (named queries on inputs only) | – | 1.00 | 0.94 | 0.86 | 0.82 | 0.72 |
| the answer query | seed 0 | – | 1.00 | 0.99 | 0.97 | 0.94 | 0.80 |
| the answer query | seed 1 | – | 1.00 | 0.90 | 0.82 | 0.80 | 0.70 |
| the answer query | seed 2 | – | 0.99 | 0.87 | 0.79 | 0.76 | 0.67 |
| the answer query | control (named queries on inputs only) | – | 1.00 | 0.95 | 0.89 | 0.83 | 0.72 |

seed 0: the newline head and the answer query give the same answer for 0.987 of 6356 gates; gates per depth 2026, 1472, 1036, 707, 1115

seed 1: the newline head and the answer query give the same answer for 0.728 of 6356 gates; gates per depth 2026, 1472, 1036, 707, 1115

seed 2: the newline head and the answer query give the same answer for 0.917 of 6356 gates; gates per depth 2026, 1472, 1036, 707, 1115

control (named queries on inputs only): the newline head and the answer query give the same answer for 0.966 of 6356 gates; gates per depth 2026, 1472, 1036, 707, 1115

### Small model: which tokens an input's effect passes through, by token class

One input is flipped so that the last gate's value changes (both runs answered correctly). 'frozen': the flipped run with a class of tokens, on every gate line, held at its activations from the unflipped run at every layer. 'alone': the unflipped run with only that class taken from the flipped run. Entries: share of the change in the last gate's logit difference that arrives, mean ± standard error over circuits; in brackets the share of circuits in which the last gate then gives the flipped run's answer.

frozen; pairs in which the flipped input reaches the last gate only through other gates

| tokens | seed 0 | seed 1 | seed 2 | control (named queries on inputs only) |
|---|---|---|---|---|
| operand tokens that name an input | +0.03 ± 0.01 (0.02) | +0.11 ± 0.02 (0.07) | +0.15 ± 0.03 (0.12) | +0.03 ± 0.01 (0.02) |
| operand tokens that name a gate | +0.18 ± 0.02 (0.14) | +0.93 ± 0.02 (0.85) | +0.97 ± 0.01 (0.95) | +0.74 ± 0.03 (0.73) |
| all operand tokens | +0.01 ± 0.00 (0.00) | +0.07 ± 0.01 (0.07) | +0.12 ± 0.03 (0.09) | +0.02 ± 0.01 (0.02) |
| newlines of gate lines | +0.67 ± 0.04 (0.66) | +0.96 ± 0.01 (0.90) | +0.55 ± 0.06 (0.52) | +0.61 ± 0.09 (0.67) |
| gate words | +1.06 ± 0.05 (0.96) | +0.94 ± 0.27 (0.78) | +1.02 ± 0.04 (0.92) | +0.99 ± 0.14 (0.78) |
| name tokens of gate lines | +0.95 ± 0.01 (0.98) | +0.95 ± 0.01 (0.91) | +0.94 ± 0.02 (0.97) | +0.93 ± 0.02 (0.95) |
| every gate-line token except operand tokens that name an input | +0.28 ± 0.06 (0.14) | +0.95 ± 0.21 (0.74) | +0.57 ± 0.10 (0.50) | +0.63 ± 0.16 (0.65) |
| the last gate's line | +0.53 ± 0.04 (0.42) | +0.79 ± 0.20 (0.80) | +1.02 ± 0.05 (0.86) | +0.90 ± 0.12 (0.73) |
| the gate lines before it | +0.01 ± 0.00 (0.01) | +0.07 ± 0.01 (0.05) | +0.06 ± 0.01 (0.06) | +0.01 ± 0.01 (0.01) |
| all gate lines | +0.00 ± 0.00 (0.00) | +0.07 ± 0.01 (0.04) | +0.05 ± 0.01 (0.03) | +0.01 ± 0.01 (0.01) |
| input lines, except the flipped value token | +1.00 ± 0.00 (1.00) | +0.94 ± 0.02 (0.93) | +0.87 ± 0.03 (0.85) | +0.99 ± 0.01 (0.98) |
| (pairs) | 217 | 181 | 155 | 196 |

alone; pairs in which the flipped input reaches the last gate only through other gates

| tokens | seed 0 | seed 1 | seed 2 | control (named queries on inputs only) |
|---|---|---|---|---|
| operand tokens that name an input | +0.97 ± 0.01 (0.97) | +0.94 ± 0.01 (0.91) | +0.87 ± 0.02 (0.85) | +1.00 ± 0.01 (0.96) |
| operand tokens that name a gate | +0.83 ± 0.03 (0.85) | +0.11 ± 0.02 (0.10) | +0.04 ± 0.01 (0.02) | +0.35 ± 0.04 (0.31) |
| all operand tokens | +0.99 ± 0.00 (0.99) | +0.96 ± 0.01 (0.93) | +0.90 ± 0.02 (0.89) | +1.00 ± 0.01 (0.98) |
| newlines of gate lines | +0.40 ± 0.04 (0.35) | +0.05 ± 0.01 (0.07) | +0.53 ± 0.05 (0.45) | +0.38 ± 0.08 (0.28) |
| gate words | -0.00 ± 0.04 (0.05) | +0.07 ± 0.29 (0.17) | -0.04 ± 0.05 (0.07) | +0.00 ± 0.10 (0.18) |
| name tokens of gate lines | +0.06 ± 0.01 (0.01) | +0.06 ± 0.01 (0.06) | +0.06 ± 0.02 (0.03) | +0.16 ± 0.03 (0.09) |
| every gate-line token except operand tokens that name an input | +0.80 ± 0.06 (0.85) | +0.15 ± 0.28 (0.20) | +0.54 ± 0.08 (0.48) | +0.50 ± 0.14 (0.39) |
| the last gate's line | +0.55 ± 0.05 (0.57) | +0.02 ± 0.21 (0.15) | +0.00 ± 0.05 (0.10) | +0.13 ± 0.10 (0.22) |
| the gate lines before it | +0.99 ± 0.00 (0.99) | +0.97 ± 0.01 (0.95) | +0.93 ± 0.02 (0.93) | +1.00 ± 0.01 (0.97) |
| all gate lines | +1.00 ± 0.00 (1.00) | +0.97 ± 0.01 (0.92) | +0.94 ± 0.02 (0.94) | +1.00 ± 0.01 (0.98) |
| input lines, except the flipped value token | +0.00 ± 0.00 (0.00) | +0.07 ± 0.02 (0.07) | +0.11 ± 0.03 (0.12) | +0.01 ± 0.01 (0.01) |
| (pairs) | 217 | 181 | 155 | 196 |

frozen; all pairs

| tokens | seed 0 | seed 1 | seed 2 | control (named queries on inputs only) |
|---|---|---|---|---|
| operand tokens that name an input | +0.02 ± 0.00 (0.01) | +0.05 ± 0.01 (0.03) | +0.08 ± 0.01 (0.07) | +0.02 ± 0.01 (0.01) |
| operand tokens that name a gate | +0.43 ± 0.03 (0.40) | +0.95 ± 0.01 (0.90) | +0.98 ± 0.01 (0.97) | +0.81 ± 0.02 (0.80) |
| all operand tokens | +0.01 ± 0.00 (0.01) | +0.04 ± 0.01 (0.03) | +0.07 ± 0.01 (0.06) | +0.01 ± 0.00 (0.01) |
| newlines of gate lines | +0.79 ± 0.02 (0.79) | +0.97 ± 0.01 (0.94) | +0.75 ± 0.03 (0.75) | +0.79 ± 0.05 (0.81) |
| gate words | +1.02 ± 0.03 (0.97) | +1.01 ± 0.12 (0.88) | +1.03 ± 0.02 (0.96) | +0.98 ± 0.07 (0.86) |
| name tokens of gate lines | +0.97 ± 0.01 (0.99) | +0.97 ± 0.01 (0.95) | +0.96 ± 0.01 (0.97) | +0.96 ± 0.01 (0.97) |
| every gate-line token except operand tokens that name an input | +0.56 ± 0.04 (0.49) | +1.01 ± 0.10 (0.86) | +0.76 ± 0.04 (0.71) | +0.80 ± 0.08 (0.76) |
| the last gate's line | +0.29 ± 0.03 (0.23) | +0.46 ± 0.09 (0.44) | +0.45 ± 0.04 (0.39) | +0.55 ± 0.06 (0.45) |
| the gate lines before it | +0.37 ± 0.02 (0.38) | +0.46 ± 0.03 (0.44) | +0.53 ± 0.03 (0.51) | +0.41 ± 0.03 (0.38) |
| all gate lines | +0.00 ± 0.00 (0.00) | +0.04 ± 0.01 (0.02) | +0.03 ± 0.01 (0.03) | +0.01 ± 0.00 (0.01) |
| input lines, except the flipped value token | +1.00 ± 0.00 (1.00) | +0.94 ± 0.01 (0.94) | +0.83 ± 0.02 (0.83) | +0.99 ± 0.00 (0.99) |
| (pairs) | 400 | 400 | 400 | 400 |

alone; all pairs

| tokens | seed 0 | seed 1 | seed 2 | control (named queries on inputs only) |
|---|---|---|---|---|
| operand tokens that name an input | +0.97 ± 0.01 (0.97) | +0.96 ± 0.01 (0.96) | +0.92 ± 0.01 (0.92) | +0.99 ± 0.01 (0.98) |
| operand tokens that name a gate | +0.55 ± 0.03 (0.57) | +0.07 ± 0.01 (0.06) | +0.01 ± 0.01 (0.01) | +0.22 ± 0.02 (0.19) |
| all operand tokens | +0.99 ± 0.00 (0.98) | +0.97 ± 0.00 (0.97) | +0.94 ± 0.01 (0.94) | +1.00 ± 0.00 (0.99) |
| newlines of gate lines | +0.23 ± 0.02 (0.20) | +0.03 ± 0.01 (0.04) | +0.20 ± 0.04 (0.21) | +0.21 ± 0.04 (0.18) |
| gate words | -0.00 ± 0.02 (0.03) | +0.03 ± 0.13 (0.10) | -0.01 ± 0.02 (0.05) | -0.00 ± 0.05 (0.10) |
| name tokens of gate lines | +0.03 ± 0.01 (0.01) | +0.03 ± 0.01 (0.03) | +0.03 ± 0.01 (0.02) | +0.09 ± 0.01 (0.05) |
| every gate-line token except operand tokens that name an input | +0.45 ± 0.04 (0.48) | +0.06 ± 0.13 (0.11) | +0.23 ± 0.04 (0.24) | +0.26 ± 0.07 (0.24) |
| the last gate's line | +0.73 ± 0.03 (0.74) | +0.43 ± 0.10 (0.49) | +0.55 ± 0.04 (0.57) | +0.46 ± 0.05 (0.50) |
| the gate lines before it | +0.61 ± 0.03 (0.60) | +0.53 ± 0.03 (0.52) | +0.44 ± 0.03 (0.47) | +0.58 ± 0.03 (0.56) |
| all gate lines | +1.00 ± 0.00 (1.00) | +0.98 ± 0.01 (0.96) | +0.97 ± 0.01 (0.97) | +1.00 ± 0.00 (0.99) |
| input lines, except the flipped value token | +0.00 ± 0.00 (0.00) | +0.07 ± 0.01 (0.07) | +0.15 ± 0.02 (0.15) | +0.01 ± 0.00 (0.01) |
| (pairs) | 400 | 400 | 400 | 400 |

By depth of the last gate, pairs that reach it only through other gates: share that arrives with the operand tokens that name a gate frozen / with those tokens alone / with every gate-line token except input-naming operand tokens frozen

| model | last gate | pairs | gate-naming operand tokens frozen | ... alone | all but input-naming operand tokens frozen |
|---|---|---|---|---|---|
| seed 0 | depth 2 | 52 | +0.04 ± 0.03 | +0.94 ± 0.02 | +0.28 ± 0.13 |
| seed 0 | depth 3 | 46 | +0.10 ± 0.03 | +0.86 ± 0.04 | +0.11 ± 0.04 |
| seed 0 | depth 4 or more | 119 | +0.28 ± 0.04 | +0.77 ± 0.05 | +0.35 ± 0.09 |
| seed 1 | depth 2 | 41 | +0.91 ± 0.03 | +0.12 ± 0.04 | +0.98 ± 0.52 |
| seed 1 | depth 3 | 24 | +0.96 ± 0.02 | +0.11 ± 0.04 | +0.54 ± 0.75 |
| seed 1 | depth 4 or more | 116 | +0.93 ± 0.02 | +0.11 ± 0.03 | +1.03 ± 0.22 |
| seed 2 | depth 2 | 33 | +0.97 ± 0.02 | +0.03 ± 0.02 | +0.53 ± 0.10 |
| seed 2 | depth 3 | 32 | +1.02 ± 0.01 | -0.02 ± 0.02 | +0.45 ± 0.40 |
| seed 2 | depth 4 or more | 90 | +0.96 ± 0.02 | +0.06 ± 0.02 | +0.63 ± 0.09 |
| control (named queries on inputs only) | depth 2 | 47 | +0.75 ± 0.06 | +0.39 ± 0.07 | +0.58 ± 0.26 |
| control (named queries on inputs only) | depth 3 | 35 | +0.67 ± 0.08 | +0.39 ± 0.08 | +0.24 ± 0.49 |
| control (named queries on inputs only) | depth 4 or more | 114 | +0.76 ± 0.04 | +0.33 ± 0.05 | +0.78 ± 0.20 |

Attention of a gate's answer query, summed over the tokens of a category, mean over heads and queries; gates of depth 2

seed 0

| the answer query attends to | layer 0 | layer 1 | layer 2 | layer 3 | layer 4 | layer 5 | layer 6 | layer 7 |
|---|---|---|---|---|---|---|---|---|
| own line: gate word | 0.00 | 0.27 | 0.04 | 0.34 | 0.14 | 0.26 | 0.18 | 0.12 |
| own line: first operand token | 0.00 | 0.00 | 0.00 | 0.02 | 0.07 | 0.13 | 0.11 | 0.13 |
| own line: second operand token | 0.00 | 0.01 | 0.00 | 0.02 | 0.06 | 0.15 | 0.12 | 0.13 |
| own line: newline | 0.21 | 0.23 | 0.23 | 0.11 | 0.00 | 0.01 | 0.08 | 0.13 |
| value tokens of operands that are inputs | 0.01 | 0.00 | 0.09 | 0.04 | 0.03 | 0.00 | 0.00 | 0.00 |
| operand gates' lines: gate word | 0.03 | 0.13 | 0.04 | 0.04 | 0.07 | 0.00 | 0.02 | 0.02 |
| operand gates' lines: first operand token | 0.00 | 0.00 | 0.00 | 0.01 | 0.08 | 0.10 | 0.04 | 0.01 |
| operand gates' lines: second operand token | 0.00 | 0.00 | 0.00 | 0.01 | 0.07 | 0.12 | 0.04 | 0.01 |
| operand gates' lines: newline | 0.13 | 0.00 | 0.03 | 0.06 | 0.00 | 0.00 | 0.06 | 0.05 |
| everything else | 0.30 | 0.26 | 0.43 | 0.26 | 0.45 | 0.18 | 0.21 | 0.22 |

seed 1

| the answer query attends to | layer 0 | layer 1 | layer 2 | layer 3 | layer 4 | layer 5 | layer 6 | layer 7 |
|---|---|---|---|---|---|---|---|---|
| own line: gate word | 0.00 | 0.14 | 0.08 | 0.12 | 0.34 | 0.23 | 0.13 | 0.41 |
| own line: first operand token | 0.00 | 0.02 | 0.02 | 0.04 | 0.02 | 0.05 | 0.09 | 0.02 |
| own line: second operand token | 0.00 | 0.02 | 0.02 | 0.04 | 0.02 | 0.05 | 0.10 | 0.02 |
| own line: newline | 0.00 | 0.01 | 0.01 | 0.02 | 0.01 | 0.03 | 0.07 | 0.02 |
| value tokens of operands that are inputs | 0.10 | 0.00 | 0.03 | 0.02 | 0.01 | 0.01 | 0.00 | 0.00 |
| operand gates' lines: gate word | 0.06 | 0.07 | 0.08 | 0.11 | 0.13 | 0.09 | 0.05 | 0.04 |
| operand gates' lines: first operand token | 0.00 | 0.03 | 0.01 | 0.04 | 0.02 | 0.03 | 0.07 | 0.01 |
| operand gates' lines: second operand token | 0.00 | 0.02 | 0.01 | 0.04 | 0.01 | 0.03 | 0.08 | 0.01 |
| operand gates' lines: newline | 0.03 | 0.01 | 0.01 | 0.01 | 0.01 | 0.02 | 0.02 | 0.02 |
| everything else | 0.55 | 0.45 | 0.48 | 0.39 | 0.26 | 0.28 | 0.24 | 0.17 |

seed 2

| the answer query attends to | layer 0 | layer 1 | layer 2 | layer 3 | layer 4 | layer 5 | layer 6 | layer 7 |
|---|---|---|---|---|---|---|---|---|
| own line: gate word | 0.07 | 0.12 | 0.13 | 0.23 | 0.20 | 0.60 | 0.14 | 0.09 |
| own line: first operand token | 0.00 | 0.03 | 0.01 | 0.10 | 0.12 | 0.05 | 0.13 | 0.16 |
| own line: second operand token | 0.00 | 0.04 | 0.01 | 0.09 | 0.14 | 0.04 | 0.14 | 0.13 |
| own line: newline | 0.16 | 0.05 | 0.22 | 0.00 | 0.03 | 0.06 | 0.04 | 0.08 |
| value tokens of operands that are inputs | 0.05 | 0.03 | 0.05 | 0.00 | 0.00 | 0.00 | 0.02 | 0.00 |
| operand gates' lines: gate word | 0.10 | 0.13 | 0.06 | 0.03 | 0.01 | 0.01 | 0.01 | 0.01 |
| operand gates' lines: first operand token | 0.03 | 0.04 | 0.01 | 0.10 | 0.09 | 0.00 | 0.07 | 0.08 |
| operand gates' lines: second operand token | 0.00 | 0.04 | 0.02 | 0.09 | 0.10 | 0.00 | 0.08 | 0.07 |
| operand gates' lines: newline | 0.06 | 0.01 | 0.00 | 0.00 | 0.00 | 0.08 | 0.01 | 0.09 |
| everything else | 0.46 | 0.41 | 0.41 | 0.36 | 0.30 | 0.11 | 0.29 | 0.23 |

control (named queries on inputs only)

| the answer query attends to | layer 0 | layer 1 | layer 2 | layer 3 | layer 4 | layer 5 | layer 6 | layer 7 |
|---|---|---|---|---|---|---|---|---|
| own line: gate word | 0.00 | 0.26 | 0.25 | 0.19 | 0.29 | 0.21 | 0.27 | 0.32 |
| own line: first operand token | 0.00 | 0.00 | 0.01 | 0.02 | 0.05 | 0.06 | 0.13 | 0.03 |
| own line: second operand token | 0.00 | 0.00 | 0.01 | 0.02 | 0.05 | 0.06 | 0.15 | 0.04 |
| own line: newline | 0.05 | 0.00 | 0.01 | 0.25 | 0.13 | 0.06 | 0.08 | 0.09 |
| value tokens of operands that are inputs | 0.05 | 0.05 | 0.08 | 0.00 | 0.01 | 0.01 | 0.01 | 0.01 |
| operand gates' lines: gate word | 0.00 | 0.08 | 0.10 | 0.11 | 0.02 | 0.06 | 0.01 | 0.02 |
| operand gates' lines: first operand token | 0.00 | 0.00 | 0.02 | 0.01 | 0.03 | 0.06 | 0.03 | 0.02 |
| operand gates' lines: second operand token | 0.00 | 0.00 | 0.01 | 0.01 | 0.03 | 0.06 | 0.04 | 0.02 |
| operand gates' lines: newline | 0.07 | 0.00 | 0.00 | 0.03 | 0.01 | 0.02 | 0.04 | 0.07 |
| everything else | 0.52 | 0.51 | 0.46 | 0.23 | 0.22 | 0.30 | 0.18 | 0.21 |

### Small model: at a gate's answer query

Value of the gate's operand read at the gate's answer query (probe: logistic regression; fitted on separate circuits), by layer

| model | operand | readoff | emb | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| seed 0 | operand is an input | probe | 0.50 | 0.56 | 0.58 | 0.65 | 0.67 | 0.73 | 0.83 | 0.85 | 0.86 |
| seed 0 | operand is an input | class-mean direction | 0.49 | 0.52 | 0.49 | 0.50 | 0.50 | 0.68 | 0.73 | 0.76 | 0.67 |
| seed 0 | operand is a gate | probe | 0.50 | 0.54 | 0.56 | 0.61 | 0.60 | 0.62 | 0.65 | 0.74 | 0.81 |
| seed 0 | operand is a gate | class-mean direction | 0.50 | 0.52 | 0.51 | 0.51 | 0.54 | 0.56 | 0.59 | 0.66 | 0.62 |
| seed 0 | XOR gate read by an XOR gate (397 test tokens) | probe | 0.56 | 0.53 | 0.55 | 0.54 | 0.56 | 0.58 | 0.61 | 0.74 | 0.81 |
| seed 0 | XOR gate read by an XOR gate | class-mean direction | 0.52 | 0.47 | 0.46 | 0.46 | 0.46 | 0.47 | 0.51 | 0.57 | 0.54 |
| seed 1 | operand is an input | probe | 0.51 | 0.68 | 0.66 | 0.67 | 0.70 | 0.70 | 0.75 | 0.80 | 0.84 |
| seed 1 | operand is an input | class-mean direction | 0.49 | 0.65 | 0.64 | 0.64 | 0.67 | 0.69 | 0.67 | 0.77 | 0.69 |
| seed 1 | operand is a gate | probe | 0.50 | 0.60 | 0.59 | 0.59 | 0.60 | 0.61 | 0.63 | 0.66 | 0.71 |
| seed 1 | operand is a gate | class-mean direction | 0.50 | 0.60 | 0.59 | 0.61 | 0.58 | 0.56 | 0.62 | 0.61 | 0.60 |
| seed 1 | XOR gate read by an XOR gate (397 test tokens) | probe | 0.56 | 0.51 | 0.50 | 0.57 | 0.57 | 0.57 | 0.53 | 0.61 | 0.72 |
| seed 1 | XOR gate read by an XOR gate | class-mean direction | 0.54 | 0.51 | 0.52 | 0.52 | 0.54 | 0.52 | 0.54 | 0.53 | 0.52 |
| seed 2 | operand is an input | probe | 0.50 | 0.63 | 0.65 | 0.67 | 0.69 | 0.80 | 0.82 | 0.83 | 0.86 |
| seed 2 | operand is an input | class-mean direction | 0.52 | 0.54 | 0.56 | 0.58 | 0.55 | 0.75 | 0.71 | 0.76 | 0.72 |
| seed 2 | operand is a gate | probe | 0.50 | 0.55 | 0.59 | 0.57 | 0.58 | 0.58 | 0.60 | 0.59 | 0.69 |
| seed 2 | operand is a gate | class-mean direction | 0.51 | 0.55 | 0.55 | 0.55 | 0.54 | 0.55 | 0.54 | 0.56 | 0.62 |
| seed 2 | XOR gate read by an XOR gate (397 test tokens) | probe | 0.56 | 0.53 | 0.53 | 0.52 | 0.51 | 0.51 | 0.55 | 0.53 | 0.66 |
| seed 2 | XOR gate read by an XOR gate | class-mean direction | 0.51 | 0.46 | 0.45 | 0.50 | 0.51 | 0.48 | 0.48 | 0.51 | 0.55 |
| control (named queries on inputs only) | operand is an input | probe | 0.50 | 0.61 | 0.62 | 0.64 | 0.65 | 0.68 | 0.78 | 0.83 | 0.84 |
| control (named queries on inputs only) | operand is an input | class-mean direction | 0.49 | 0.58 | 0.58 | 0.52 | 0.52 | 0.51 | 0.76 | 0.79 | 0.68 |
| control (named queries on inputs only) | operand is a gate | probe | 0.50 | 0.55 | 0.58 | 0.59 | 0.60 | 0.59 | 0.62 | 0.72 | 0.75 |
| control (named queries on inputs only) | operand is a gate | class-mean direction | 0.50 | 0.54 | 0.54 | 0.56 | 0.57 | 0.57 | 0.61 | 0.64 | 0.61 |
| control (named queries on inputs only) | XOR gate read by an XOR gate (397 test tokens) | probe | 0.56 | 0.55 | 0.54 | 0.54 | 0.55 | 0.56 | 0.58 | 0.63 | 0.72 |
| control (named queries on inputs only) | XOR gate read by an XOR gate | class-mean direction | 0.51 | 0.52 | 0.48 | 0.48 | 0.49 | 0.50 | 0.51 | 0.55 | 0.53 |

Edit at the answer query: the coordinate along the class-mean direction of the operand's value set to the other value's mean, from layer 0 on; answers that follow the circuit with that one edge changed (both operand slots pooled)

| model | operand | direction | should flip, reader is AND | reader is OR | reader is XOR | should stay |
|---|---|---|---|---|---|---|
| seed 0 | operand is an input | class-mean direction | 1.00 (287) | 1.00 (340) | 0.52 (776) | 0.49 (586) |
| seed 0 | operand is an input | random direction, same step | 0.06 (287) | 0.02 (340) | 0.11 (776) | 0.98 (586) |
| seed 0 | operand is a gate | class-mean direction | 1.00 (202) | 0.99 (238) | 0.50 (914) | 0.49 (391) |
| seed 0 | operand is a gate | random direction, same step | 0.10 (202) | 0.05 (238) | 0.09 (914) | 0.97 (391) |
| seed 1 | operand is an input | class-mean direction | 1.00 (285) | 1.00 (332) | 0.52 (731) | 0.47 (570) |
| seed 1 | operand is an input | random direction, same step | 0.01 (285) | 0.01 (332) | 0.11 (731) | 0.99 (570) |
| seed 1 | operand is a gate | class-mean direction | 0.66 (174) | 0.76 (190) | 0.43 (759) | 0.53 (399) |
| seed 1 | operand is a gate | random direction, same step | 0.13 (174) | 0.08 (190) | 0.13 (759) | 0.97 (399) |
| seed 2 | operand is an input | class-mean direction | 1.00 (284) | 1.00 (325) | 0.51 (715) | 0.46 (560) |
| seed 2 | operand is an input | random direction, same step | 0.05 (284) | 0.04 (325) | 0.11 (715) | 0.97 (560) |
| seed 2 | operand is a gate | class-mean direction | 0.68 (144) | 0.90 (174) | 0.36 (749) | 0.64 (389) |
| seed 2 | operand is a gate | random direction, same step | 0.07 (144) | 0.06 (174) | 0.18 (749) | 0.97 (389) |
| control (named queries on inputs only) | operand is an input | class-mean direction | 1.00 (286) | 1.00 (336) | 0.52 (746) | 0.48 (576) |
| control (named queries on inputs only) | operand is an input | random direction, same step | 0.03 (286) | 0.03 (336) | 0.12 (746) | 0.99 (576) |
| control (named queries on inputs only) | operand is a gate | class-mean direction | 0.69 (179) | 0.86 (210) | 0.53 (780) | 0.58 (397) |
| control (named queries on inputs only) | operand is a gate | random direction, same step | 0.09 (179) | 0.05 (210) | 0.08 (780) | 0.97 (397) |

### Small model (tiny_L8): when does a value arrive?

Accuracy of one fixed readoff direction per layer at a token that uses the variable, by the depth of that variable

| variable referred to | tokens | emb | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|---|---|
| input | 2603 | 0.50 | 0.49 | 0.48 | 0.49 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 |
| depth 1 | 991 | 0.51 | 0.52 | 0.52 | 0.51 | 0.66 | 0.72 | 0.95 | 0.99 | 0.96 |
| depth 2 | 591 | 0.54 | 0.53 | 0.53 | 0.53 | 0.54 | 0.62 | 0.81 | 0.95 | 0.87 |
| depth 3 | 382 | 0.48 | 0.53 | 0.53 | 0.53 | 0.53 | 0.61 | 0.68 | 0.86 | 0.82 |
| depth 4 | 231 | 0.48 | 0.48 | 0.48 | 0.48 | 0.57 | 0.55 | 0.56 | 0.74 | 0.72 |
| depth 5 | 150 | 0.48 | 0.51 | 0.51 | 0.51 | 0.58 | 0.59 | 0.58 | 0.71 | 0.69 |
| depth 6 or more | 154 | 0.56 | 0.52 | 0.52 | 0.52 | 0.51 | 0.56 | 0.58 | 0.62 | 0.56 |

(Layer 7 of a circuit token is read by nothing: only the answer queries have an output. Layer 6 is the last layer a reader can see.)

Held-out accuracy of a linear probe for the gate's value at the newline of the gate's own line

| gate | type | test lines | emb | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| depth 1 | AND | 291 | 0.58 | 0.61 | 0.73 | 0.74 | 0.74 | 0.92 | 0.97 | 1.00 | 0.99 |
| depth 1 | OR | 317 | 0.44 | 0.57 | 0.74 | 0.75 | 0.81 | 0.81 | 0.99 | 0.99 | 1.00 |
| depth 1 | XOR | 307 | 0.49 | 0.51 | 0.49 | 0.53 | 0.50 | 0.52 | 0.96 | 0.99 | 1.00 |
| depth 2 | AND | 158 | 0.67 | 0.63 | 0.70 | 0.69 | 0.68 | 0.73 | 0.81 | 0.91 | 0.99 |
| depth 2 | OR | 153 | 0.32 | 0.48 | 0.59 | 0.73 | 0.73 | 0.76 | 0.89 | 0.97 | 1.00 |
| depth 2 | XOR | 348 | 0.58 | 0.51 | 0.52 | 0.54 | 0.56 | 0.58 | 0.86 | 0.95 | 0.99 |
| depth 3 | AND | 76 | 0.64 | 0.63 | 0.66 | 0.67 | 0.72 | 0.75 | 0.84 | 0.92 | 0.93 |
| depth 3 | OR | 129 | 0.42 | 0.51 | 0.60 | 0.65 | 0.69 | 0.73 | 0.81 | 0.86 | 0.97 |
| depth 3 | XOR | 229 | 0.53 | 0.51 | 0.52 | 0.54 | 0.55 | 0.57 | 0.59 | 0.81 | 0.95 |
| depth 4 | AND | 54 | 0.54 | 0.63 | 0.70 | 0.76 | 0.70 | 0.63 | 0.61 | 0.67 | 0.89 |
| depth 4 | OR | 77 | 0.32 | 0.45 | 0.68 | 0.62 | 0.61 | 0.66 | 0.81 | 0.84 | 0.95 |
| depth 4 | XOR | 168 | 0.54 | 0.52 | 0.52 | 0.58 | 0.55 | 0.60 | 0.65 | 0.74 | 0.91 |
| depth 5 | AND | 46 | 0.59 | 0.54 | 0.57 | 0.59 | 0.52 | 0.65 | 0.65 | 0.76 | 0.83 |
| depth 5 | OR | 54 | 0.46 | 0.54 | 0.65 | 0.61 | 0.63 | 0.56 | 0.72 | 0.72 | 0.93 |
| depth 5 | XOR | 110 | 0.52 | 0.54 | 0.54 | 0.55 | 0.57 | 0.51 | 0.53 | 0.69 | 0.87 |

Cosine between the direction computed from operands of one depth and the pooled direction (first operand slot)

| operand | emb | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|---|
| input | 0.81 | 0.80 | 0.77 | 0.89 | 1.00 | 1.00 | 1.00 | 0.99 | 1.00 |
| depth 1 | 0.57 | 0.08 | -0.08 | -0.28 | 0.80 | 0.82 | 0.90 | 0.97 | 1.00 |
| depth 2 | -0.07 | -0.47 | -0.30 | -0.19 | 0.53 | 0.60 | 0.89 | 0.95 | 0.99 |
| depth 3 | -0.13 | -0.34 | -0.28 | -0.08 | 0.50 | 0.55 | 0.84 | 0.93 | 0.98 |
| depth 4 or more | 0.40 | -0.11 | 0.07 | 0.39 | 0.62 | 0.62 | 0.79 | 0.84 | 0.98 |

Cosine between the directions of the two operand slots: 0.51 0.80 0.62 0.85 1.00 1.00 1.00 1.00 1.00

### Small model (tiny_L8): one operand token of a reading gate, edit held from layer 3 to the last layer

748 edits whose reading gate the unedited model answers correctly (556 where the gate should flip, 192 where it should stay); each column counts the gate answers of one kind that the unedited model gets right

| edit | reading gate should flip | gates computed from it should flip | reading gate should stay | gates computed from it should stay | gates not computed from it | gates where edge and node counterfactuals differ |
|---|---|---|---|---|---|---|
| whole vector from a run with the other value | 0.88 | 0.77 | 0.99 | 0.96 | 0.99 | 0.92 |
| one coordinate set to the other value's mean | 0.93 | 0.79 | 0.99 | 0.96 | 0.99 | 0.92 |
| one coordinate from that run | 0.85 | 0.69 | 0.99 | 0.96 | 0.99 | 0.90 |
| everything except that coordinate | 0.04 | 0.04 | 0.98 | 0.99 | 1.00 | 0.76 |
| a random coordinate, moved as far | 0.13 | 0.23 | 1.00 | 0.98 | 1.00 | 0.80 |
| (number of readouts) | 556 | 497 | 192 | 593 | 824 | 642 |

The same edits on a larger sample (2,000 circuits, 3845 edits; tiny_L8_routes_big.json), with binomial standard errors

| edit | reading gate should flip | gates computed from it should flip | reading gate should stay | gates computed from it should stay | gates not computed from it |
|---|---|---|---|---|---|
| whole vector from a run with the other value | 0.87 ± 0.01 | 0.73 ± 0.01 | 1.00 ± 0.00 | 0.96 ± 0.00 | 0.98 ± 0.00 |
| one coordinate set to the other value's mean | 0.92 ± 0.01 | 0.77 ± 0.01 | 0.99 ± 0.00 | 0.96 ± 0.00 | 0.99 ± 0.00 |
| one coordinate from that run | 0.83 ± 0.01 | 0.66 ± 0.01 | 1.00 ± 0.00 | 0.96 ± 0.00 | 0.99 ± 0.00 |
| everything except that coordinate | 0.04 ± 0.00 | 0.04 ± 0.00 | 0.98 ± 0.00 | 0.99 ± 0.00 | 0.99 ± 0.00 |
| a random coordinate, moved as far | 0.14 ± 0.01 | 0.22 ± 0.01 | 1.00 ± 0.00 | 0.98 ± 0.00 | 1.00 ± 0.00 |
| the token destroyed (random vector of the same norm) | 0.36 ± 0.01 | 0.34 ± 0.01 | 1.00 ± 0.00 | 0.97 ± 0.00 | 0.99 ± 0.00 |
| (number of readouts) | 2740 | 2656 | 977 | 3100 | 4017 |

Larger sample: the reading gate flips when it should, by depth of the operand (number of cases in brackets)

| edit | input | depth 1 | depth 2 | depth 3 | depth 4 | depth 5 |
|---|---|---|---|---|---|---|
| whole vector from a run with the other value | 0.99 (1539) | 0.89 (518) | 0.79 (331) | 0.51 (158) | 0.43 (101) | 0.13 (55) |
| one coordinate set to the other value's mean | 0.96 (1539) | 0.96 (518) | 0.90 (331) | 0.85 (158) | 0.63 (101) | 0.51 (55) |
| one coordinate from that run | 0.99 (1539) | 0.83 (518) | 0.66 (331) | 0.37 (158) | 0.27 (101) | 0.15 (55) |
| everything except that coordinate | 0.01 (1539) | 0.03 (518) | 0.10 (331) | 0.09 (158) | 0.13 (101) | 0.07 (55) |
| a random coordinate, moved as far | 0.23 (1539) | 0.03 (518) | 0.03 (331) | 0.04 (158) | 0.01 (101) | 0.00 (55) |
| the token destroyed (random vector of the same norm) | 0.43 (1539) | 0.30 (518) | 0.29 (331) | 0.26 (158) | 0.18 (101) | 0.22 (55) |

Larger sample, one coordinate set to the other value's mean, by the kind of the reading gate: AND 0.96 (515), OR 0.90 (563), XOR 0.91 (1662)

The reading gate flips when it should, by depth of the operand (number of cases in brackets; small counts at depth 3 and 4, see the larger sample)

| edit | input | depth 1 | depth 2 | depth 3 | depth 4 |
|---|---|---|---|---|---|
| whole vector from a run with the other value | 0.99 (332) | 0.89 (100) | 0.74 (66) | 0.64 (28) | 0.38 (16) |
| one coordinate set to the other value's mean | 0.95 (332) | 0.97 (100) | 0.88 (66) | 0.93 (28) | 0.69 (16) |
| one coordinate from that run | 0.99 (332) | 0.81 (100) | 0.65 (66) | 0.46 (28) | 0.25 (16) |
| everything except that coordinate | 0.01 (332) | 0.05 (100) | 0.09 (66) | 0.25 (28) | 0.19 (16) |
| a random coordinate, moved as far | 0.20 (332) | 0.05 (100) | 0.02 (66) | 0.07 (28) | 0.00 (16) |

Same edits, starting layer varied: the reading gate flips when it should

| edit held from layer | emb | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|---|
| whole vector from a run with the other value | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 | 0.88 | 0.47 | 0.16 | 0.00 |
| one coordinate set to the other value's mean | 0.88 | 0.88 | 0.86 | 0.92 | 0.93 | 0.92 | 0.51 | 0.17 | 0.00 |
| one coordinate from that run | 0.85 | 0.85 | 0.85 | 0.85 | 0.85 | 0.84 | 0.44 | 0.12 | 0.00 |
| everything except that coordinate | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.04 | 0.02 | 0.00 |
| a random coordinate, moved as far | 0.15 | 0.14 | 0.14 | 0.15 | 0.13 | 0.09 | 0.02 | 0.01 | 0.00 |

Tokens of a gate's own line replaced at all layers by a run in which the gate has the other value

| tokens | gate's own answer flips | gates computed from it flip | ... stay when they should | unrelated gates stay | flip, gate at depth 1 | depth 2 | depth 3 | depth 4 |
|---|---|---|---|---|---|---|---|---|
| newline | 0.06 (629) | 0.17 (1006) | 0.97 | 0.99 | 0.14 | 0.19 | 0.17 | 0.27 |
| both operand tokens | 0.89 (629) | 0.78 (1006) | 0.95 | 0.98 | 0.94 | 0.75 | 0.62 | 0.59 |
| whole line | 0.86 (629) | 0.80 (1006) | 0.95 | 0.98 | 0.93 | 0.81 | 0.62 | 0.59 |

### Small model (tiny_L8): changing a variable for all its readers (one coordinate at every use site, held from layer 3)

800 variables; scored against the circuit with the variable set to its other value

| edit | dependants that should flip, flip | dependants that should stay, stay | unrelated gates stay | should flip: variable has 1 reader | 2 readers | 3 or more readers |
|---|---|---|---|---|---|---|
| every use site of the variable | 0.87 (1549) | 0.96 (1048) | 0.99 (1064) | 0.85 (578) | 0.85 (597) | 0.91 (374) |
| only its first use site | 0.60 (1549) | 0.90 (1048) | 0.99 (1064) | 0.85 (578) | 0.48 (597) | 0.39 (374) |
| every use site, random direction, same step | 0.14 (1549) | 0.97 (1048) | 1.00 (1064) | 0.14 (578) | 0.15 (597) | 0.13 (374) |

(The variable's own answer cannot change under these edits: its answer query sees only the tokens up to the end of its own line, and every use site is on a later line.)

| variable | dependants that should flip, flip (every use site edited) | cases |
|---|---|---|
| input | 0.92 | 989 |
| depth 1 | 0.86 | 250 |
| depth 2 | 0.80 | 148 |
| depth 3 | 0.84 | 80 |
| depth 4 | 0.51 | 39 |
| depth 5 | 0.29 | 21 |

### Small model (tiny_L8): readoffs at later use sites after the held one-coordinate edit

| later token | tokens (at layer 5) | tokens (at layer 6) | read at L0 | read at L1 | read at L2 | read at L3 | read at L4 | read at L5 | read at L6 | read at L7 |
|---|---|---|---|---|---|---|---|---|---|---|
| refers to a depth-1 gate that should flip | 210 | 219 | 0.00 | 0.00 | 0.00 | 0.00 | 0.23 | 0.85 | 0.95 | 0.91 |
| ... depth-2 gate | 161 | 198 | 0.00 | 0.00 | 0.00 | 0.00 | 0.06 | 0.52 | 0.79 | 0.80 |
| ... depth-3 gate | 92 | 127 | 0.00 | 0.00 | 0.00 | 0.00 | 0.02 | 0.22 | 0.58 | 0.67 |
| ... depth 4 or more | 154 | 172 | 0.00 | 0.00 | 0.00 | 0.00 | 0.01 | 0.04 | 0.26 | 0.32 |
| refers to the reading gate itself | 393 | 435 | 0.00 | 0.00 | 0.00 | 0.00 | 0.11 | 0.63 | 0.80 | 0.78 |
| refers to a gate further down | 224 | 281 | 0.00 | 0.00 | 0.00 | 0.00 | 0.04 | 0.18 | 0.48 | 0.54 |
| refers to the reading gate or a dependant that should stay | 465 | 524 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.97 | 0.96 | 0.93 |
| another reader of the same operand | 320 | 333 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| refers to an unrelated variable | 2118 | 2253 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.99 | 0.99 | 0.99 |

(Tokens whose readoff is wrong before the edit are left out, layer by layer, so the counts differ between layers; layer 7 is read by nothing.)

Another reader of the same operand, read at layer 6: 332 of 333 readoffs keep the old value.

### Small model (tiny_L8): edits at one layer only

Input variable, at its value token: gates that should flip and do

| edit | emb | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|---|
| whole vector | 0.97 | 0.95 | 0.95 | 0.94 | 0.01 | 0.00 | 0.00 | 0.00 | 0.00 |
| one coordinate from the other run | 0.96 | 0.79 | 0.76 | 0.74 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| one coordinate to the other mean | 0.97 | 0.83 | 0.79 | 0.75 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| everything except that coordinate | 0.00 | 0.15 | 0.16 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| random coordinate | 0.15 | 0.21 | 0.22 | 0.21 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |

Gate, tokens of its own line, whole vector: gates computed from it that should flip and do

| tokens | emb | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|---|
| newline | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.13 | 0.03 | 0.00 |
| first operand token | 0.00 | 0.00 | 0.00 | 0.00 | 0.29 | 0.26 | 0.08 | 0.01 | 0.00 |
| second operand token | 0.00 | 0.00 | 0.00 | 0.00 | 0.30 | 0.28 | 0.06 | 0.02 | 0.00 |
| both operand tokens | 0.00 | 0.00 | 0.00 | 0.01 | 0.64 | 0.57 | 0.14 | 0.02 | 0.00 |
| whole line | 0.00 | 0.01 | 0.01 | 0.01 | 0.64 | 0.58 | 0.30 | 0.04 | 0.00 |

One operand token of a reading gate, whole vector, one layer: the reading gate flips when it should, by depth of the operand

| operand | cases | emb | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|---|---|
| input | 332 | 0.00 | 0.00 | 0.00 | 0.00 | 0.97 | 0.98 | 0.36 | 0.02 | 0.00 |
| depth 1 | 100 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.10 | 0.48 | 0.32 | 0.00 |
| depth 2 | 66 | 0.00 | 0.00 | 0.02 | 0.02 | 0.02 | 0.06 | 0.27 | 0.44 | 0.00 |
| depth 3 | 28 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.11 | 0.50 | 0.00 |
| depth 4 | 16 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.12 | 0.38 | 0.00 |

The same for the edit of one coordinate (set to the other value's mean) at one layer

| operand | cases | emb | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|---|---|
| input | 332 | 0.00 | 0.20 | 0.26 | 0.14 | 0.74 | 0.91 | 0.37 | 0.04 | 0.00 |
| depth 1 | 100 | 0.00 | 0.11 | 0.16 | 0.16 | 0.41 | 0.60 | 0.65 | 0.20 | 0.00 |
| depth 2 | 66 | 0.00 | 0.29 | 0.18 | 0.20 | 0.30 | 0.47 | 0.50 | 0.41 | 0.00 |
| depth 3 | 28 | 0.00 | 0.25 | 0.25 | 0.29 | 0.36 | 0.61 | 0.64 | 0.71 | 0.00 |
| depth 4 | 16 | 0.06 | 0.19 | 0.19 | 0.12 | 0.19 | 0.38 | 0.56 | 0.56 | 0.00 |

Newline of the gate's own line, one layer: a learned direction (interchange training) against the class-mean direction; gates that should flip and do, held-out cases

| direction | L0 | L1 | L2 | L3 | L4 | L5 | L6 | L7 |
|---|---|---|---|---|---|---|---|---|
| learned direction | 0.00 | 0.00 | 0.00 | 0.00 | 0.03 | 0.10 | 0.01 | 0.00 |
| class-mean direction | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.08 | 0.01 | 0.00 |

### Small model (tiny_L8): share of the answer shift recovered by taking one token at one layer from a run with one input flipped

| token | cases | embedding | layer 0 | layer 1 | layer 2 | layer 3 | layer 4 | layer 5 | layer 6 | layer 7 |
|---|---|---|---|---|---|---|---|---|---|---|
| flipped input, value token | 200 | 1.00 | 0.98 | 0.98 | 0.97 | 0.01 | 0.00 | 0.00 | 0.00 | 0.00 |
| flipped input, newline | 200 | 0.00 | -0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| depth-1 gate on the path, first operand token | 102 | 0.00 | 0.00 | 0.00 | 0.01 | 0.33 | 0.31 | 0.02 | 0.01 | 0.00 |
| depth-1 gate on the path, second operand token | 102 | 0.00 | 0.00 | 0.00 | 0.00 | 0.28 | 0.22 | 0.02 | 0.01 | 0.00 |
| depth-1 gate on the path, newline | 102 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.13 | 0.06 | 0.00 |
| depth-2 gate on the path, first operand token | 70 | 0.00 | 0.00 | -0.00 | -0.00 | 0.12 | 0.12 | 0.09 | 0.06 | 0.00 |
| depth-2 gate on the path, second operand token | 70 | 0.00 | 0.00 | 0.00 | -0.00 | 0.14 | 0.16 | 0.06 | 0.01 | 0.00 |
| depth-2 gate on the path, newline | 70 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.11 | 0.08 | 0.00 |
| depth-3 gate on the path, first operand token | 52 | 0.00 | 0.00 | 0.00 | 0.00 | 0.15 | 0.12 | 0.12 | 0.07 | 0.00 |
| depth-3 gate on the path, second operand token | 52 | 0.00 | 0.00 | 0.00 | 0.00 | 0.10 | 0.09 | 0.19 | 0.07 | 0.00 |
| depth-3 gate on the path, newline | 52 | 0.00 | 0.00 | -0.00 | -0.00 | -0.01 | 0.00 | 0.05 | 0.12 | 0.00 |
| depth-4 gate on the path, first operand token | 30 | 0.00 | 0.00 | -0.00 | 0.00 | -0.00 | 0.03 | 0.11 | 0.07 | 0.00 |
| depth-4 gate on the path, second operand token | 30 | 0.00 | -0.00 | 0.00 | 0.00 | 0.03 | 0.06 | 0.11 | 0.07 | 0.00 |
| depth-4 gate on the path, newline | 30 | 0.00 | 0.00 | -0.00 | -0.00 | 0.00 | 0.02 | 0.02 | 0.38 | 0.00 |
| depth-5 gate on the path, first operand token | 23 | 0.00 | 0.00 | -0.00 | 0.01 | 0.08 | 0.15 | 0.21 | 0.05 | 0.00 |
| depth-5 gate on the path, second operand token | 23 | 0.00 | -0.00 | -0.00 | 0.00 | 0.00 | 0.01 | 0.06 | 0.06 | 0.00 |
| depth-5 gate on the path, newline | 23 | 0.00 | 0.00 | -0.00 | 0.00 | 0.00 | -0.00 | 0.03 | 0.14 | 0.00 |
| last gate, first operand token | 200 | 0.00 | -0.00 | 0.00 | 0.00 | 0.22 | 0.25 | 0.17 | 0.15 | 0.00 |
| last gate, second operand token | 200 | 0.00 | 0.00 | 0.00 | 0.01 | 0.18 | 0.18 | 0.17 | 0.14 | 0.00 |
| last gate, newline | 200 | 0.00 | -0.00 | -0.00 | -0.00 | -0.00 | -0.00 | -0.00 | 0.03 | 0.00 |
| gates off the path, second operand token | 521 | 0.00 | -0.00 | -0.00 | -0.00 | 0.01 | 0.01 | 0.01 | 0.01 | 0.00 |
| gates off the path, newline | 521 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | -0.00 | 0.00 | 0.00 | 0.00 |

### Small model: tokens of a gate's own line replaced at all layers by a run in which the gate has the other value, every trained model

Share of the gates computed from the gate that flip when they should (number of gate answers), then the same by the depth of the gate whose line is replaced.

| model | tokens | gates computed from it flip | gate at depth 1 | depth 2 | depth 3 | depth 4 |
|---|---|---|---|---|---|---|
| seed 0 | newline | 0.17 (1006) | 0.14 (483) | 0.19 (268) | 0.17 (121) | 0.27 (70) |
| seed 0 | both operand tokens | 0.78 (1006) | 0.94 (483) | 0.75 (268) | 0.62 (121) | 0.59 (70) |
| seed 1 | newline | 0.03 (840) | 0.04 (400) | 0.04 (213) | 0.01 (104) | 0.05 (64) |
| seed 1 | both operand tokens | 0.45 (840) | 0.62 (400) | 0.36 (213) | 0.30 (104) | 0.23 (64) |
| seed 2 | newline | 0.21 (767) | 0.33 (371) | 0.14 (207) | 0.05 (92) | 0.04 (53) |
| seed 2 | both operand tokens | 0.41 (767) | 0.59 (371) | 0.33 (207) | 0.20 (92) | 0.08 (53) |

### Small model: the newline of a gate on the path, taken at one layer from the run with one input flipped, every trained model

Share of the answer shift recovered (number of cases), by the depth of the gate.

| model | gate | cases | layer 0 | layer 1 | layer 2 | layer 3 | layer 4 | layer 5 | layer 6 | layer 7 |
|---|---|---|---|---|---|---|---|---|---|---|
| seed 0 | depth 1 | 102 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.13 | 0.06 | 0.00 |
| seed 0 | depth 2 | 70 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.11 | 0.08 | 0.00 |
| seed 1 | depth 1 | 82 | 0.00 | -0.00 | -0.00 | -0.00 | -0.00 | 0.00 | 0.01 | 0.00 |
| seed 1 | depth 2 | 53 | 0.00 | -0.00 | -0.00 | -0.00 | -0.00 | 0.00 | 0.02 | 0.00 |
| seed 2 | depth 1 | 72 | 0.00 | 0.01 | 0.02 | 0.04 | 0.22 | 0.28 | 0.55 | 0.00 |
| seed 2 | depth 2 | 52 | -0.00 | -0.00 | 0.01 | 0.01 | 0.05 | 0.02 | 0.03 | 0.00 |
| control (named queries on inputs only) | depth 1 | 77 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.11 | 0.10 | 0.00 |
| control (named queries on inputs only) | depth 2 | 65 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.25 | 0.09 | 0.00 |

### Small model (tiny_L8): attention from an operand token to the line that defines the variable it names

Largest head per layer (attention averaged over cases first); both operand slots averaged

| attends to | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| name token | 0.91 | 0.09 | 0.03 | 0.06 | 0.06 | 0.05 | 0.04 | 0.04 |
| value token (variable is an input) | 0.15 | 0.03 | 0.26 | 0.59 | 0.17 | 0.06 | 0.02 | 0.02 |
| gate word (variable is a gate) | 0.02 | 0.17 | 0.11 | 0.79 | 0.20 | 0.04 | 0.09 | 0.04 |
| first operand token of that line | 0.00 | 0.02 | 0.01 | 0.02 | 0.15 | 0.26 | 0.18 | 0.06 |
| second operand token of that line | 0.00 | 0.02 | 0.01 | 0.02 | 0.15 | 0.26 | 0.19 | 0.06 |
| newline | 0.02 | 0.16 | 0.13 | 0.10 | 0.04 | 0.02 | 0.30 | 0.15 |

Same, from the newline of the reading gate's line to the lines that define its operands

| attends to | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| name token | 0.00 | 0.11 | 0.00 | 0.01 | 0.03 | 0.01 | 0.02 | 0.01 |
| value token (variable is an input) | 0.07 | 0.02 | 0.22 | 0.17 | 0.14 | 0.01 | 0.01 | 0.01 |
| gate word (variable is a gate) | 0.02 | 0.16 | 0.05 | 0.04 | 0.15 | 0.01 | 0.01 | 0.01 |
| first operand token of that line | 0.00 | 0.01 | 0.00 | 0.03 | 0.08 | 0.09 | 0.09 | 0.02 |
| second operand token of that line | 0.00 | 0.01 | 0.00 | 0.03 | 0.07 | 0.10 | 0.08 | 0.03 |
| newline | 0.11 | 0.01 | 0.07 | 0.04 | 0.01 | 0.01 | 0.09 | 0.11 |

### Small model (tiny_L8): checkpoints during training

| step | accuracy depth 2 | depth 3 | depth 4 | depth 6 | use site, one coordinate to the other mean: reading gate flips | one coordinate from the other run | everything except it | newline of own line, whole vector: dependants flip | both operand tokens of own line: dependants flip | readoff of depth-1 operands at layer 5 | depth-2 operands at layer 6 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 3500 | 0.86 | 0.80 | 0.74 | 0.68 | 0.76 | 0.66 | 0.03 | 0.13 | 0.41 | 0.69 | 0.75 |
| 4000 | 0.90 | 0.86 | 0.79 | 0.63 | 0.80 | 0.63 | 0.05 | 0.16 | 0.47 | 0.74 | 0.72 |
| 5000 | 0.94 | 0.87 | 0.80 | 0.58 | 0.82 | 0.70 | 0.04 | 0.16 | 0.54 | 0.76 | 0.76 |
| 6000 | 0.97 | 0.93 | 0.82 | 0.68 | 0.85 | 0.72 | 0.05 | 0.21 | 0.61 | 0.83 | 0.82 |
| 7000 | 0.98 | 0.94 | 0.87 | 0.68 | 0.90 | 0.79 | 0.05 | 0.18 | 0.70 | 0.85 | 0.89 |
| 8000 | 0.97 | 0.94 | 0.92 | 0.76 | 0.93 | 0.81 | 0.04 | 0.17 | 0.73 | 0.91 | 0.91 |
| 9000 | 0.98 | 0.96 | 0.91 | 0.73 | 0.90 | 0.84 | 0.04 | 0.17 | 0.77 | 0.94 | 0.94 |
| 10000 | 0.98 | 0.97 | 0.94 | 0.76 | 0.93 | 0.87 | 0.06 | 0.17 | 0.78 | 0.94 | 0.94 |

### Larger models: accuracy by depth

AND, OR and XOR mixed, sequential names, 4 solved examples (the first draw), 50 pairs of prompts per depth; the same prompts for every model. A pair is two prompts that differ in one input and in the answer. The standard error of an accuracy is over the pairs (the two members of a pair are not independent).

| model | depth | pairs | accuracy | s.e. | both right | AUROC | pair ordered right | mean logit shift | ties |
|---|---|---|---|---|---|---|---|---|---|
| Qwen2.5-Coder-7B, 8-bit | 1 | 50 | 1.00 | 0.00 | 1.00 | 1.00 | 1.00 | 6.73 | 0 |
| Qwen2.5-Coder-7B, 8-bit | 2 | 50 | 0.74 | 0.04 | 0.54 | 0.86 | 0.78 | 1.64 | 0 |
| Qwen2.5-Coder-7B, 8-bit | 3 | 50 | 0.70 | 0.04 | 0.46 | 0.80 | 0.86 | 1.04 | 0 |
| Qwen2.5-Coder-7B, 8-bit | 4 | 50 | 0.66 | 0.04 | 0.40 | 0.71 | 0.76 | 0.32 | 0 |
| Qwen2.5-Coder-14B, 5-bit | 1 | 50 | 1.00 | 0.00 | 1.00 | 1.00 | 1.00 | 12.33 | 0 |
| Qwen2.5-Coder-14B, 5-bit | 2 | 50 | 0.80 | 0.04 | 0.62 | 0.88 | 0.94 | 5.48 | 0 |
| Qwen2.5-Coder-14B, 5-bit | 3 | 50 | 0.79 | 0.04 | 0.60 | 0.87 | 0.90 | 3.36 | 0 |
| Qwen2.5-Coder-14B, 5-bit | 4 | 50 | 0.70 | 0.04 | 0.42 | 0.76 | 0.78 | 1.21 | 0 |

The answers and gate signatures of the items are the same in every file: True.

| model | depth | last gate AND | last gate OR | last gate XOR | no XOR anywhere | an XOR somewhere |
|---|---|---|---|---|---|---|
| Qwen2.5-Coder-7B, 8-bit | 1 | 1.00 (22) | 1.00 (32) | 1.00 (46) | 1.00 (54) | 1.00 (46) |
| Qwen2.5-Coder-7B, 8-bit | 2 | 0.92 (24) | 0.75 (28) | 0.65 (48) | 0.97 (30) | 0.64 (70) |
| Qwen2.5-Coder-7B, 8-bit | 3 | 0.82 (28) | 0.64 (22) | 0.66 (50) | 0.80 (10) | 0.69 (90) |
| Qwen2.5-Coder-7B, 8-bit | 4 | 0.72 (18) | 0.75 (24) | 0.60 (58) | 0.83 (6) | 0.65 (94) |
| Qwen2.5-Coder-14B, 5-bit | 1 | 1.00 (22) | 1.00 (32) | 1.00 (46) | 1.00 (54) | 1.00 (46) |
| Qwen2.5-Coder-14B, 5-bit | 2 | 0.88 (24) | 0.75 (28) | 0.79 (48) | 0.97 (30) | 0.73 (70) |
| Qwen2.5-Coder-14B, 5-bit | 3 | 0.96 (28) | 0.59 (22) | 0.78 (50) | 0.90 (10) | 0.78 (90) |
| Qwen2.5-Coder-14B, 5-bit | 4 | 0.67 (18) | 0.67 (24) | 0.72 (58) | 1.00 (6) | 0.68 (94) |

Other samples and prompts (accuracy, with the number of pairs):

| model | run | depth 1 | depth 2 | depth 3 | depth 4 |
|---|---|---|---|---|---|
| Qwen2.5-Coder-3B, 8-bit | 150 pairs | 0.98 (150) | 0.71 (150) | 0.63 (150) | 0.57 (150) |
| Qwen2.5-Coder-3B, 8-bit | other solved examples (seed 8) | 1.00 (50) | 0.50 (50) | 0.58 (50) | – |

### Larger models: every two-level form, all prompts

out = G2(mid, c), mid = G1(a, b), written G1>G2. 96 prompts per form (12 placements of the lines, 8 assignments each). 'count' is the best accuracy that a threshold on any weighted count of the three inputs reaches on the form.

| model | AND>AND | AND>OR | AND>XOR | OR>AND | OR>OR | OR>XOR | XOR>AND | XOR>OR | XOR>XOR | all | ties |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Qwen2.5-Coder-3B, 8-bit | 0.99 | 0.90 | 0.83 | 0.83 | 1.00 | 0.56 | 0.73 | 0.85 | 0.59 | 0.81 | 0 |
| Qwen2.5-Coder-14B, 5-bit | 1.00 | 0.97 | 0.79 | 1.00 | 1.00 | 0.93 | 0.79 | 0.88 | 0.79 | 0.91 | 0 |
| best weighted count | 1.00 | 1.00 | 0.88 | 1.00 | 1.00 | 0.88 | 0.88 | 0.88 | 0.75 |  |  |

Groups (of 12 per form) with all 8 assignments right:

| model | AND>AND | AND>OR | AND>XOR | OR>AND | OR>OR | OR>XOR | XOR>AND | XOR>OR | XOR>XOR |
|---|---|---|---|---|---|---|---|---|---|
| Qwen2.5-Coder-3B, 8-bit | 11 | 4 | 3 | 1 | 12 | 0 | 0 | 0 | 0 |
| Qwen2.5-Coder-14B, 5-bit | 12 | 9 | 2 | 12 | 12 | 7 | 2 | 0 | 0 |

Cosine between the 7 terms of the logit difference and those of the right answer (mean over the 12 groups of a form), and, below, the share of the variance of the logit difference in the single inputs (the circuit's own share in brackets):

| model | quantity | AND>AND | AND>OR | AND>XOR | OR>AND | OR>OR | OR>XOR | XOR>AND | XOR>OR | XOR>XOR |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen2.5-Coder-3B, 8-bit | cosine | +0.68 | +0.79 | +0.61 | +0.72 | +0.76 | +0.32 | +0.38 | +0.60 | +0.42 |
| Qwen2.5-Coder-3B, 8-bit | single inputs | 0.95 (0.43) | 0.96 (0.73) | 0.47 (0.25) | 0.94 (0.73) | 0.86 (0.43) | 0.37 (0.25) | 0.66 (0.33) | 0.56 (0.33) | 0.03 (0.00) |
| Qwen2.5-Coder-3B, 8-bit | second level | +0.35 | -0.36 | -1.64 | -0.89 | -1.32 | -1.93 | -0.73 | -0.90 | -0.88 |
| Qwen2.5-Coder-14B, 5-bit | cosine | +0.99 | +0.96 | +0.62 | +0.97 | +0.99 | +0.87 | +0.64 | +0.71 | +0.64 |
| Qwen2.5-Coder-14B, 5-bit | single inputs | 0.50 (0.43) | 0.78 (0.73) | 0.27 (0.25) | 0.86 (0.73) | 0.51 (0.43) | 0.35 (0.25) | 0.95 (0.33) | 0.52 (0.33) | 0.25 (0.00) |
| Qwen2.5-Coder-14B, 5-bit | second level | +11.69 | -10.25 | -9.74 | +7.45 | -11.75 | -9.90 | +0.54 | -5.15 | -6.03 |

'second level' is the interaction between the middle gate's value and c in the logit difference, ld(1,1) - ld(1,0) - ld(0,1) + ld(0,0) over the cell means of a group, averaged over groups: positive for a last AND, negative for a last OR and a last XOR in a model that computes the last gate from the middle gate's value.

Does the answer depend on a and b through the middle gate's value alone? Every form is a function of the count a + b and of c, so right answers do not show a stored gate value. With c held fixed, the share of the variance of the logit difference over the four assignments of (a, b) that the value of a gate on (a, b) accounts for, pooled over c and the 12 groups. If the answer depends on (a, b) through the form's own middle gate alone, that gate has 1 (and the other of AND and OR has 0.11, XOR 0.33; with XOR as the middle gate AND and OR have 0.33). A logit difference that is linear in the count gives 0.67 for AND, 0.67 for OR and 0 for XOR whatever the gate word.

| model | share that goes through the | AND>AND | AND>OR | AND>XOR | OR>AND | OR>OR | OR>XOR | XOR>AND | XOR>OR | XOR>XOR |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen2.5-Coder-3B, 8-bit | value of AND | 0.68 * | 0.69 * | 0.40 * | 0.44 | 0.45 | 0.25 | 0.21 | 0.19 | 0.16 |
| Qwen2.5-Coder-3B, 8-bit | value of OR | 0.58 | 0.57 | 0.73 | 0.80 * | 0.72 * | 0.86 * | 0.94 | 0.88 | 0.83 |
| Qwen2.5-Coder-3B, 8-bit | value of XOR | 0.03 | 0.03 | 0.15 | 0.07 | 0.07 | 0.22 | 0.25 * | 0.26 * | 0.39 * |
| Qwen2.5-Coder-14B, 5-bit | value of AND | 0.99 * | 0.83 * | 0.54 * | 0.19 | 0.15 | 0.12 | 0.15 | 0.10 | 0.05 |
| Qwen2.5-Coder-14B, 5-bit | value of OR | 0.15 | 0.31 | 0.54 | 0.98 * | 0.99 * | 0.97 * | 0.63 | 0.99 | 0.90 |
| Qwen2.5-Coder-14B, 5-bit | value of XOR | 0.28 | 0.11 | 0.10 | 0.23 | 0.28 | 0.36 | 0.21 * | 0.35 * | 0.54 * |

\* the form's own middle gate.

Mean logit difference by c and by the number of the middle gate's operands that are 1 (mean over the 12 groups):

| model | form | c=0: none | c=0: one | c=0: both | c=1: none | c=1: one | c=1: both |
|---|---|---|---|---|---|---|---|
| Qwen2.5-Coder-3B, 8-bit | AND>AND | -2.95 | -1.84 | -0.79 | -1.50 | -0.44 | +0.99 |
| Qwen2.5-Coder-3B, 8-bit | AND>OR | -1.67 | -0.46 | +1.24 | +0.06 | +1.40 | +2.70 |
| Qwen2.5-Coder-3B, 8-bit | AND>XOR | -1.74 | -0.20 | +0.55 | -0.00 | +0.48 | -0.06 |
| Qwen2.5-Coder-3B, 8-bit | OR>AND | -2.46 | -0.59 | +0.24 | -0.21 | +0.79 | +1.57 |
| Qwen2.5-Coder-3B, 8-bit | OR>OR | -1.30 | +1.10 | +2.23 | +1.20 | +2.30 | +3.40 |
| Qwen2.5-Coder-3B, 8-bit | OR>XOR | -1.52 | +0.37 | +0.70 | +0.42 | +0.66 | +0.16 |
| Qwen2.5-Coder-3B, 8-bit | XOR>AND | -2.38 | -0.51 | -0.26 | -0.12 | +0.08 | +0.13 |
| Qwen2.5-Coder-3B, 8-bit | XOR>OR | -1.34 | +0.52 | +0.73 | +0.77 | +0.81 | +1.00 |
| Qwen2.5-Coder-3B, 8-bit | XOR>XOR | -1.00 | +0.45 | +0.17 | +0.56 | +0.09 | -0.35 |
| Qwen2.5-Coder-14B, 5-bit | AND>AND | -7.32 | -7.06 | -6.45 | -7.24 | -6.55 | +5.61 |
| Qwen2.5-Coder-14B, 5-bit | AND>OR | -7.23 | -3.89 | +5.91 | +6.04 | +6.14 | +6.77 |
| Qwen2.5-Coder-14B, 5-bit | AND>XOR | -5.25 | +0.43 | +3.91 | +3.34 | +2.05 | -1.88 |
| Qwen2.5-Coder-14B, 5-bit | OR>AND | -6.54 | -6.11 | -6.09 | -3.06 | +4.49 | +5.51 |
| Qwen2.5-Coder-14B, 5-bit | OR>OR | -6.42 | +5.71 | +6.48 | +5.94 | +6.50 | +6.75 |
| Qwen2.5-Coder-14B, 5-bit | OR>XOR | -3.97 | +3.75 | +3.52 | +1.04 | -1.44 | -0.76 |
| Qwen2.5-Coder-14B, 5-bit | XOR>AND | -5.88 | -4.79 | -4.68 | -1.71 | +0.27 | +0.20 |
| Qwen2.5-Coder-14B, 5-bit | XOR>OR | -5.65 | +4.56 | +4.34 | +5.38 | +5.67 | +5.83 |
| Qwen2.5-Coder-14B, 5-bit | XOR>XOR | -4.51 | +2.84 | +1.27 | +0.58 | -1.14 | +0.27 |

Accuracy by the cell (middle gate's value, c), with the right answer of the cell:

| model | form | mid 0, c 0 | mid 0, c 1 | mid 1, c 0 | mid 1, c 1 |
|---|---|---|---|---|---|
| Qwen2.5-Coder-3B, 8-bit | AND>AND | 1.00 → 0 (36; ld -2.21) | 0.97 → 0 (36; ld -0.79) | 1.00 → 0 (12; ld -0.79) | 1.00 → 1 (12; ld +0.99) |
| Qwen2.5-Coder-3B, 8-bit | AND>OR | 0.86 → 0 (36; ld -0.87) | 0.86 → 1 (36; ld +0.95) | 1.00 → 1 (12; ld +1.24) | 1.00 → 1 (12; ld +2.70) |
| Qwen2.5-Coder-3B, 8-bit | AND>XOR | 0.81 → 0 (36; ld -0.71) | 0.83 → 1 (36; ld +0.32) | 1.00 → 1 (12; ld +0.55) | 0.75 → 0 (12; ld -0.06) |
| Qwen2.5-Coder-3B, 8-bit | OR>AND | 1.00 → 0 (12; ld -2.46) | 0.67 → 0 (12; ld -0.21) | 0.67 → 0 (36; ld -0.32) | 1.00 → 1 (36; ld +1.05) |
| Qwen2.5-Coder-3B, 8-bit | OR>OR | 1.00 → 0 (12; ld -1.30) | 1.00 → 1 (12; ld +1.20) | 1.00 → 1 (36; ld +1.48) | 1.00 → 1 (36; ld +2.67) |
| Qwen2.5-Coder-3B, 8-bit | OR>XOR | 1.00 → 0 (12; ld -1.52) | 0.67 → 1 (12; ld +0.42) | 0.92 → 1 (36; ld +0.48) | 0.03 → 0 (36; ld +0.49) |
| Qwen2.5-Coder-3B, 8-bit | XOR>AND | 0.92 → 0 (24; ld -1.32) | 0.33 → 0 (24; ld +0.00) | 1.00 → 0 (24; ld -0.51) | 0.67 → 1 (24; ld +0.08) |
| Qwen2.5-Coder-3B, 8-bit | XOR>OR | 0.50 → 0 (24; ld -0.30) | 1.00 → 1 (24; ld +0.89) | 0.92 → 1 (24; ld +0.52) | 1.00 → 1 (24; ld +0.81) |
| Qwen2.5-Coder-3B, 8-bit | XOR>XOR | 0.67 → 0 (24; ld -0.42) | 0.50 → 1 (24; ld +0.10) | 0.96 → 1 (24; ld +0.45) | 0.25 → 0 (24; ld +0.09) |
| Qwen2.5-Coder-14B, 5-bit | AND>AND | 1.00 → 0 (36; ld -7.15) | 1.00 → 0 (36; ld -6.78) | 1.00 → 0 (12; ld -6.45) | 1.00 → 1 (12; ld +5.61) |
| Qwen2.5-Coder-14B, 5-bit | AND>OR | 0.92 → 0 (36; ld -5.00) | 1.00 → 1 (36; ld +6.11) | 1.00 → 1 (12; ld +5.91) | 1.00 → 1 (12; ld +6.77) |
| Qwen2.5-Coder-14B, 5-bit | AND>XOR | 0.61 → 0 (36; ld -1.46) | 0.83 → 1 (36; ld +2.48) | 1.00 → 1 (12; ld +3.91) | 1.00 → 0 (12; ld -1.88) |
| Qwen2.5-Coder-14B, 5-bit | OR>AND | 1.00 → 0 (12; ld -6.54) | 1.00 → 0 (12; ld -3.06) | 1.00 → 0 (36; ld -6.11) | 1.00 → 1 (36; ld +4.83) |
| Qwen2.5-Coder-14B, 5-bit | OR>OR | 1.00 → 0 (12; ld -6.42) | 1.00 → 1 (12; ld +5.94) | 1.00 → 1 (36; ld +5.97) | 1.00 → 1 (36; ld +6.58) |
| Qwen2.5-Coder-14B, 5-bit | OR>XOR | 1.00 → 0 (12; ld -3.97) | 0.58 → 1 (12; ld +1.04) | 1.00 → 1 (36; ld +3.67) | 0.94 → 0 (36; ld -1.21) |
| Qwen2.5-Coder-14B, 5-bit | XOR>AND | 1.00 → 0 (24; ld -5.28) | 0.58 → 0 (24; ld -0.75) | 1.00 → 0 (24; ld -4.79) | 0.58 → 1 (24; ld +0.27) |
| Qwen2.5-Coder-14B, 5-bit | XOR>OR | 0.50 → 0 (24; ld -0.65) | 1.00 → 1 (24; ld +5.60) | 1.00 → 1 (24; ld +4.56) | 1.00 → 1 (24; ld +5.67) |
| Qwen2.5-Coder-14B, 5-bit | XOR>XOR | 0.58 → 0 (24; ld -1.62) | 0.58 → 1 (24; ld +0.43) | 1.00 → 1 (24; ld +2.84) | 1.00 → 0 (24; ld -1.14) |

Mean terms of the logit difference (the right answer's term in brackets; a term is the coefficient of (-1)^(number of the subset's inputs that are 1), so a negative term of one input means the answer rises with it):

| model | form | a | b | c | ab | ac | bc | abc |
|---|---|---|---|---|---|---|---|---|
| Qwen2.5-Coder-3B, 8-bit | AND>AND | -0.58 (-0.125) | -0.58 (-0.125) | -0.75 (-0.125) | +0.04 (+0.125) | +0.04 (+0.125) | +0.04 (+0.125) | -0.05 (-0.125) |
| Qwen2.5-Coder-3B, 8-bit | AND>OR | -0.68 (-0.125) | -0.71 (-0.125) | -0.86 (-0.375) | +0.06 (+0.125) | -0.03 (-0.125) | -0.04 (-0.125) | +0.07 (+0.125) |
| Qwen2.5-Coder-3B, 8-bit | AND>XOR | -0.27 (+0.000) | -0.29 (+0.000) | -0.31 (-0.250) | -0.23 (+0.000) | -0.28 (-0.250) | -0.31 (-0.250) | +0.03 (+0.250) |
| Qwen2.5-Coder-3B, 8-bit | OR>AND | -0.56 (-0.125) | -0.56 (-0.125) | -0.79 (-0.375) | -0.16 (-0.125) | -0.12 (+0.125) | -0.12 (+0.125) | -0.10 (+0.125) |
| Qwen2.5-Coder-3B, 8-bit | OR>OR | -0.71 (-0.125) | -0.72 (-0.125) | -0.76 (-0.125) | -0.16 (-0.125) | -0.16 (-0.125) | -0.17 (-0.125) | -0.16 (-0.125) |
| Qwen2.5-Coder-3B, 8-bit | OR>XOR | -0.25 (+0.000) | -0.24 (+0.000) | -0.25 (+0.250) | -0.29 (+0.000) | -0.30 (-0.250) | -0.32 (-0.250) | -0.10 (-0.250) |
| Qwen2.5-Coder-3B, 8-bit | XOR>AND | -0.29 (+0.000) | -0.30 (+0.000) | -0.48 (-0.250) | -0.22 (-0.250) | -0.23 (+0.000) | -0.24 (+0.000) | -0.18 (+0.250) |
| Qwen2.5-Coder-3B, 8-bit | XOR>OR | -0.30 (+0.000) | -0.27 (+0.000) | -0.37 (-0.250) | -0.19 (-0.250) | -0.23 (+0.000) | -0.23 (+0.000) | -0.23 (-0.250) |
| Qwen2.5-Coder-3B, 8-bit | XOR>XOR | -0.04 (+0.000) | -0.02 (+0.000) | -0.04 (+0.000) | -0.21 (+0.000) | -0.25 (+0.000) | -0.27 (+0.000) | -0.22 (-0.500) |
| Qwen2.5-Coder-14B, 5-bit | AND>AND | -1.70 (-0.125) | -1.73 (-0.125) | -1.64 (-0.125) | +1.48 (+0.125) | +1.48 (+0.125) | +1.52 (+0.125) | -1.39 (-0.125) |
| Qwen2.5-Coder-14B, 5-bit | AND>OR | -1.56 (-0.125) | -1.91 (-0.125) | -4.27 (-0.375) | +0.87 (+0.125) | -1.39 (-0.125) | -1.71 (-0.125) | +0.74 (+0.125) |
| Qwen2.5-Coder-14B, 5-bit | AND>XOR | -0.38 (+0.000) | -0.60 (+0.000) | -0.76 (-0.250) | -0.61 (+0.000) | -1.73 (-0.250) | -1.86 (-0.250) | +0.06 (+0.250) |
| Qwen2.5-Coder-14B, 5-bit | OR>AND | -1.14 (-0.125) | -1.11 (-0.125) | -4.54 (-0.375) | -0.87 (-0.125) | +1.02 (+0.125) | +1.00 (+0.125) | +0.77 (+0.125) |
| Qwen2.5-Coder-14B, 5-bit | OR>OR | -1.72 (-0.125) | -1.71 (-0.125) | -1.78 (-0.125) | -1.46 (-0.125) | -1.53 (-0.125) | -1.50 (-0.125) | -1.38 (-0.125) |
| Qwen2.5-Coder-14B, 5-bit | OR>XOR | -0.72 (+0.000) | -0.70 (+0.000) | +1.21 (+0.250) | -0.60 (+0.000) | -1.21 (-0.250) | -1.11 (-0.250) | -1.39 (-0.250) |
| Qwen2.5-Coder-14B, 5-bit | XOR>AND | -0.40 (+0.000) | -0.37 (+0.000) | -2.40 (-0.250) | -0.38 (-0.250) | +0.18 (+0.000) | -0.01 (+0.000) | +0.13 (+0.250) |
| Qwen2.5-Coder-14B, 5-bit | XOR>OR | -1.33 (+0.000) | -1.28 (+0.000) | -1.84 (-0.250) | -1.32 (-0.250) | -1.17 (+0.000) | -1.22 (+0.000) | -1.29 (-0.250) |
| Qwen2.5-Coder-14B, 5-bit | XOR>XOR | -0.71 (+0.000) | -0.66 (+0.000) | +0.49 (+0.000) | -0.72 (+0.000) | -0.80 (+0.000) | -0.72 (+0.000) | -1.51 (-0.500) |

### Larger models: the middle gate's value, or a count of its operands?

With c held fixed, the four assignments of (a, b) give four states of a token. 'own gate' is the share of their variance that the value of the form's middle gate accounts for, 'other gate' the same for the other of AND and OR, 'XOR' for the parity of a and b. A token that holds only the gate's value gives 1 for its own gate, 0.11 for the other gate and 0.33 for XOR; a count of the operands on one direction gives 0.67, 0.67 and 0; separate, orthogonal codes for a and b of equal length give 0.33, 0.33 and 0 (src/lm_depth2_classes.py --selftest 1 prints these from made-up states). t is where the mean state of the assignments with one operand at 1 lies between the states with none and with both (0.5 for a count, 0 if it looks like none, 1 if it looks like both), pooled over the groups and the two values of c as a ratio of sums.

Qwen2.5-Coder-3B, 8-bit; lm_depth2_classes_coder3b_q8.json; 36 layers. The logit difference: AND>OR: own gate 0.69, other gate 0.57, XOR 0.03, t 0.45 (in the cells where the last gate lets the middle gate through: 0.40); OR>AND: own gate 0.80, other gate 0.44, XOR 0.07, t 0.65 (in the cells where the last gate lets the middle gate through: 0.58)

| token | form | quantity | layer 4 | layer 7 | layer 10 | layer 14 | layer 18 | layer 21 | layer 24 | layer 28 | layer 32 | layer 35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | AND>OR | own gate | 0.42 | 0.36 | 0.41 | 0.41 | 0.42 | 0.43 | 0.45 | 0.46 | 0.47 | 0.48 |
| middle gate's line, second operand | AND>OR | other gate | 0.45 | 0.32 | 0.33 | 0.42 | 0.48 | 0.44 | 0.42 | 0.42 | 0.41 | 0.37 |
| middle gate's line, second operand | AND>OR | XOR | 0.05 | 0.15 | 0.16 | 0.14 | 0.17 | 0.18 | 0.19 | 0.16 | 0.15 | 0.15 |
| middle gate's line, second operand | AND>OR | t | 0.52 | 0.47 | 0.43 | 0.51 | 0.54 | 0.51 | 0.48 | 0.47 | 0.46 | 0.43 |
| middle gate's line, second operand | OR>AND | own gate | 0.45 | 0.31 | 0.33 | 0.42 | 0.48 | 0.47 | 0.46 | 0.45 | 0.44 | 0.41 |
| middle gate's line, second operand | OR>AND | other gate | 0.42 | 0.36 | 0.41 | 0.41 | 0.44 | 0.43 | 0.42 | 0.45 | 0.47 | 0.49 |
| middle gate's line, second operand | OR>AND | XOR | 0.05 | 0.15 | 0.16 | 0.14 | 0.17 | 0.16 | 0.18 | 0.15 | 0.14 | 0.18 |
| middle gate's line, second operand | OR>AND | t | 0.52 | 0.45 | 0.43 | 0.50 | 0.53 | 0.53 | 0.52 | 0.50 | 0.48 | 0.45 |
| middle gate's line, newline | AND>OR | own gate | 0.47 | 0.36 | 0.42 | 0.41 | 0.42 | 0.43 | 0.46 | 0.54 | 0.68 | 0.61 |
| middle gate's line, newline | AND>OR | other gate | 0.50 | 0.41 | 0.39 | 0.39 | 0.46 | 0.45 | 0.41 | 0.37 | 0.30 | 0.31 |
| middle gate's line, newline | AND>OR | XOR | 0.06 | 0.14 | 0.17 | 0.19 | 0.18 | 0.16 | 0.17 | 0.17 | 0.19 | 0.17 |
| middle gate's line, newline | AND>OR | t | 0.52 | 0.54 | 0.48 | 0.49 | 0.52 | 0.51 | 0.47 | 0.39 | 0.27 | 0.31 |
| middle gate's line, newline | OR>AND | own gate | 0.49 | 0.38 | 0.37 | 0.37 | 0.47 | 0.45 | 0.44 | 0.36 | 0.27 | 0.23 |
| middle gate's line, newline | OR>AND | other gate | 0.46 | 0.39 | 0.42 | 0.44 | 0.45 | 0.42 | 0.44 | 0.52 | 0.63 | 0.68 |
| middle gate's line, newline | OR>AND | XOR | 0.06 | 0.15 | 0.17 | 0.19 | 0.16 | 0.15 | 0.17 | 0.18 | 0.20 | 0.25 |
| middle gate's line, newline | OR>AND | t | 0.52 | 0.49 | 0.46 | 0.45 | 0.51 | 0.52 | 0.50 | 0.39 | 0.27 | 0.20 |
| token naming the middle gate in the last line | AND>OR | own gate | 0.41 | 0.30 | 0.38 | 0.38 | 0.38 | 0.43 | 0.46 | 0.48 | 0.49 | 0.54 |
| token naming the middle gate in the last line | AND>OR | other gate | 0.41 | 0.28 | 0.32 | 0.35 | 0.43 | 0.49 | 0.46 | 0.46 | 0.45 | 0.44 |
| token naming the middle gate in the last line | AND>OR | XOR | 0.16 | 0.06 | 0.12 | 0.15 | 0.17 | 0.17 | 0.17 | 0.15 | 0.15 | 0.15 |
| token naming the middle gate in the last line | AND>OR | t | 0.50 | 0.48 | 0.46 | 0.48 | 0.53 | 0.54 | 0.50 | 0.48 | 0.48 | 0.44 |
| token naming the middle gate in the last line | OR>AND | own gate | 0.40 | 0.27 | 0.33 | 0.35 | 0.42 | 0.49 | 0.47 | 0.47 | 0.47 | 0.45 |
| token naming the middle gate in the last line | OR>AND | other gate | 0.40 | 0.29 | 0.37 | 0.37 | 0.38 | 0.43 | 0.44 | 0.45 | 0.43 | 0.47 |
| token naming the middle gate in the last line | OR>AND | XOR | 0.17 | 0.05 | 0.12 | 0.15 | 0.18 | 0.15 | 0.16 | 0.13 | 0.13 | 0.14 |
| token naming the middle gate in the last line | OR>AND | t | 0.50 | 0.48 | 0.47 | 0.49 | 0.53 | 0.53 | 0.51 | 0.51 | 0.52 | 0.49 |
| token naming c in the last line | AND>OR | own gate | 0.47 | 0.40 | 0.43 | 0.45 | 0.42 | 0.38 | 0.40 | 0.43 | 0.47 | 0.48 |
| token naming c in the last line | AND>OR | other gate | 0.49 | 0.47 | 0.41 | 0.46 | 0.46 | 0.50 | 0.46 | 0.46 | 0.44 | 0.45 |
| token naming c in the last line | AND>OR | XOR | 0.11 | 0.11 | 0.13 | 0.12 | 0.16 | 0.14 | 0.16 | 0.15 | 0.14 | 0.13 |
| token naming c in the last line | AND>OR | t | 0.51 | 0.55 | 0.49 | 0.51 | 0.53 | 0.57 | 0.54 | 0.52 | 0.48 | 0.48 |
| token naming c in the last line | OR>AND | own gate | 0.47 | 0.50 | 0.41 | 0.47 | 0.46 | 0.47 | 0.46 | 0.46 | 0.45 | 0.45 |
| token naming c in the last line | OR>AND | other gate | 0.47 | 0.41 | 0.43 | 0.44 | 0.43 | 0.39 | 0.40 | 0.42 | 0.43 | 0.43 |
| token naming c in the last line | OR>AND | XOR | 0.11 | 0.12 | 0.13 | 0.12 | 0.17 | 0.13 | 0.15 | 0.13 | 0.13 | 0.14 |
| token naming c in the last line | OR>AND | t | 0.50 | 0.55 | 0.49 | 0.52 | 0.52 | 0.56 | 0.54 | 0.52 | 0.51 | 0.51 |
| last gate's line, newline | AND>OR | own gate | 0.45 | 0.36 | 0.42 | 0.46 | 0.46 | 0.48 | 0.47 | 0.54 | 0.62 | 0.68 |
| last gate's line, newline | AND>OR | other gate | 0.44 | 0.34 | 0.37 | 0.36 | 0.48 | 0.47 | 0.47 | 0.42 | 0.38 | 0.30 |
| last gate's line, newline | AND>OR | XOR | 0.20 | 0.12 | 0.15 | 0.17 | 0.16 | 0.16 | 0.15 | 0.12 | 0.11 | 0.15 |
| last gate's line, newline | AND>OR | t | 0.49 | 0.48 | 0.46 | 0.43 | 0.52 | 0.49 | 0.50 | 0.43 | 0.37 | 0.29 |
| last gate's line, newline | OR>AND | own gate | 0.45 | 0.32 | 0.34 | 0.35 | 0.46 | 0.48 | 0.47 | 0.44 | 0.40 | 0.33 |
| last gate's line, newline | OR>AND | other gate | 0.44 | 0.35 | 0.41 | 0.45 | 0.47 | 0.47 | 0.47 | 0.54 | 0.64 | 0.69 |
| last gate's line, newline | OR>AND | XOR | 0.19 | 0.11 | 0.14 | 0.16 | 0.17 | 0.14 | 0.14 | 0.13 | 0.14 | 0.14 |
| last gate's line, newline | OR>AND | t | 0.50 | 0.47 | 0.45 | 0.43 | 0.49 | 0.50 | 0.50 | 0.45 | 0.38 | 0.31 |
| last prompt token | AND>OR | own gate | 0.51 | 0.43 | 0.44 | 0.45 | 0.45 | 0.39 | 0.41 | 0.46 | 0.54 | 0.55 |
| last prompt token | AND>OR | other gate | 0.63 | 0.35 | 0.38 | 0.43 | 0.54 | 0.57 | 0.56 | 0.56 | 0.52 | 0.51 |
| last prompt token | AND>OR | XOR | 0.08 | 0.18 | 0.17 | 0.14 | 0.14 | 0.13 | 0.15 | 0.16 | 0.16 | 0.18 |
| last prompt token | AND>OR | t | 0.55 | 0.43 | 0.45 | 0.49 | 0.55 | 0.61 | 0.59 | 0.56 | 0.49 | 0.48 |
| last prompt token | OR>AND | own gate | 0.62 | 0.31 | 0.34 | 0.38 | 0.49 | 0.52 | 0.54 | 0.59 | 0.59 | 0.64 |
| last prompt token | OR>AND | other gate | 0.52 | 0.46 | 0.46 | 0.49 | 0.49 | 0.42 | 0.41 | 0.38 | 0.42 | 0.40 |
| last prompt token | OR>AND | XOR | 0.09 | 0.18 | 0.18 | 0.16 | 0.15 | 0.14 | 0.16 | 0.17 | 0.16 | 0.17 |
| last prompt token | OR>AND | t | 0.55 | 0.38 | 0.41 | 0.43 | 0.50 | 0.56 | 0.58 | 0.62 | 0.60 | 0.63 |

The layer where 'own gate' is largest:

| token | form | layer | own gate | other gate | XOR | t | off the line | distance between (1,0) and (0,1) |
|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | AND>OR | 33 | 0.51 | 0.37 | 0.16 | 0.41 | 0.36 | 0.67 |
| middle gate's line, second operand | OR>AND | 1 | 0.49 | 0.44 | 0.19 | 0.53 | 0.40 | 0.59 |
| middle gate's line, newline | AND>OR | 32 | 0.68 | 0.30 | 0.19 | 0.27 | 0.31 | 0.52 |
| middle gate's line, newline | OR>AND | 4 | 0.49 | 0.46 | 0.06 | 0.52 | 0.21 | 0.61 |
| token naming the middle gate in the last line | AND>OR | 33 | 0.55 | 0.44 | 0.15 | 0.44 | 0.33 | 0.52 |
| token naming the middle gate in the last line | OR>AND | 20 | 0.49 | 0.44 | 0.15 | 0.53 | 0.35 | 0.61 |
| token naming c in the last line | AND>OR | 34 | 0.49 | 0.45 | 0.13 | 0.48 | 0.33 | 0.61 |
| token naming c in the last line | OR>AND | 7 | 0.50 | 0.41 | 0.12 | 0.55 | 0.30 | 0.65 |
| last gate's line, newline | AND>OR | 35 | 0.68 | 0.30 | 0.15 | 0.29 | 0.26 | 0.54 |
| last gate's line, newline | OR>AND | 19 | 0.50 | 0.47 | 0.15 | 0.51 | 0.33 | 0.55 |
| last prompt token | AND>OR | 34 | 0.55 | 0.51 | 0.17 | 0.48 | 0.35 | 0.40 |
| last prompt token | OR>AND | 3 | 0.65 | 0.54 | 0.06 | 0.55 | 0.18 | 0.30 |

Qwen2.5-Coder-3B, 8-bit (other solved examples); lm_depth2_classes_coder3b_q8_shots8.json; 36 layers. The logit difference: AND>OR: own gate 0.64, other gate 0.49, XOR 0.05, t 0.43 (in the cells where the last gate lets the middle gate through: 0.33); OR>AND: own gate 0.48, other gate 0.68, XOR 0.09, t 0.41 (in the cells where the last gate lets the middle gate through: 0.33)

| token | form | quantity | layer 4 | layer 7 | layer 10 | layer 14 | layer 18 | layer 21 | layer 24 | layer 28 | layer 32 | layer 35 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | AND>OR | own gate | 0.42 | 0.33 | 0.38 | 0.39 | 0.39 | 0.44 | 0.43 | 0.43 | 0.44 | 0.47 |
| middle gate's line, second operand | AND>OR | other gate | 0.46 | 0.30 | 0.33 | 0.43 | 0.46 | 0.39 | 0.38 | 0.40 | 0.42 | 0.39 |
| middle gate's line, second operand | AND>OR | XOR | 0.05 | 0.14 | 0.15 | 0.14 | 0.21 | 0.18 | 0.21 | 0.17 | 0.17 | 0.20 |
| middle gate's line, second operand | AND>OR | t | 0.52 | 0.47 | 0.46 | 0.53 | 0.55 | 0.46 | 0.46 | 0.48 | 0.49 | 0.45 |
| middle gate's line, second operand | OR>AND | own gate | 0.45 | 0.31 | 0.34 | 0.44 | 0.47 | 0.40 | 0.40 | 0.43 | 0.46 | 0.40 |
| middle gate's line, second operand | OR>AND | other gate | 0.41 | 0.32 | 0.37 | 0.39 | 0.39 | 0.43 | 0.42 | 0.42 | 0.42 | 0.44 |
| middle gate's line, second operand | OR>AND | XOR | 0.05 | 0.15 | 0.15 | 0.13 | 0.20 | 0.17 | 0.18 | 0.15 | 0.15 | 0.18 |
| middle gate's line, second operand | OR>AND | t | 0.53 | 0.49 | 0.47 | 0.54 | 0.55 | 0.48 | 0.49 | 0.51 | 0.52 | 0.48 |
| middle gate's line, newline | AND>OR | own gate | 0.49 | 0.34 | 0.39 | 0.40 | 0.37 | 0.34 | 0.37 | 0.40 | 0.41 | 0.50 |
| middle gate's line, newline | AND>OR | other gate | 0.51 | 0.37 | 0.39 | 0.40 | 0.48 | 0.48 | 0.38 | 0.40 | 0.41 | 0.40 |
| middle gate's line, newline | AND>OR | XOR | 0.06 | 0.15 | 0.16 | 0.18 | 0.18 | 0.20 | 0.20 | 0.18 | 0.18 | 0.16 |
| middle gate's line, newline | AND>OR | t | 0.51 | 0.53 | 0.50 | 0.49 | 0.58 | 0.60 | 0.51 | 0.50 | 0.50 | 0.43 |
| middle gate's line, newline | OR>AND | own gate | 0.50 | 0.36 | 0.38 | 0.38 | 0.47 | 0.48 | 0.48 | 0.48 | 0.44 | 0.36 |
| middle gate's line, newline | OR>AND | other gate | 0.48 | 0.32 | 0.38 | 0.39 | 0.37 | 0.39 | 0.39 | 0.37 | 0.37 | 0.37 |
| middle gate's line, newline | OR>AND | XOR | 0.06 | 0.15 | 0.17 | 0.19 | 0.17 | 0.17 | 0.18 | 0.15 | 0.15 | 0.14 |
| middle gate's line, newline | OR>AND | t | 0.51 | 0.53 | 0.50 | 0.49 | 0.57 | 0.56 | 0.56 | 0.57 | 0.55 | 0.49 |
| token naming the middle gate in the last line | AND>OR | own gate | 0.42 | 0.27 | 0.32 | 0.36 | 0.35 | 0.37 | 0.41 | 0.41 | 0.40 | 0.41 |
| token naming the middle gate in the last line | AND>OR | other gate | 0.41 | 0.27 | 0.34 | 0.36 | 0.45 | 0.50 | 0.48 | 0.49 | 0.51 | 0.50 |
| token naming the middle gate in the last line | AND>OR | XOR | 0.17 | 0.06 | 0.12 | 0.16 | 0.20 | 0.19 | 0.18 | 0.16 | 0.16 | 0.17 |
| token naming the middle gate in the last line | AND>OR | t | 0.49 | 0.50 | 0.51 | 0.50 | 0.57 | 0.59 | 0.54 | 0.55 | 0.57 | 0.55 |
| token naming the middle gate in the last line | OR>AND | own gate | 0.42 | 0.28 | 0.35 | 0.38 | 0.44 | 0.50 | 0.48 | 0.51 | 0.52 | 0.52 |
| token naming the middle gate in the last line | OR>AND | other gate | 0.41 | 0.27 | 0.32 | 0.33 | 0.35 | 0.39 | 0.40 | 0.39 | 0.37 | 0.37 |
| token naming the middle gate in the last line | OR>AND | XOR | 0.16 | 0.06 | 0.12 | 0.16 | 0.20 | 0.18 | 0.20 | 0.15 | 0.16 | 0.19 |
| token naming the middle gate in the last line | OR>AND | t | 0.51 | 0.51 | 0.52 | 0.54 | 0.58 | 0.58 | 0.55 | 0.57 | 0.60 | 0.60 |
| token naming c in the last line | AND>OR | own gate | 0.45 | 0.41 | 0.42 | 0.46 | 0.40 | 0.35 | 0.38 | 0.38 | 0.39 | 0.40 |
| token naming c in the last line | AND>OR | other gate | 0.49 | 0.47 | 0.45 | 0.49 | 0.49 | 0.47 | 0.45 | 0.46 | 0.47 | 0.45 |
| token naming c in the last line | AND>OR | XOR | 0.10 | 0.10 | 0.13 | 0.12 | 0.18 | 0.17 | 0.18 | 0.16 | 0.16 | 0.18 |
| token naming c in the last line | AND>OR | t | 0.52 | 0.54 | 0.52 | 0.52 | 0.56 | 0.58 | 0.55 | 0.55 | 0.55 | 0.53 |
| token naming c in the last line | OR>AND | own gate | 0.49 | 0.50 | 0.45 | 0.50 | 0.48 | 0.47 | 0.46 | 0.47 | 0.48 | 0.48 |
| token naming c in the last line | OR>AND | other gate | 0.44 | 0.42 | 0.43 | 0.45 | 0.39 | 0.35 | 0.37 | 0.38 | 0.38 | 0.37 |
| token naming c in the last line | OR>AND | XOR | 0.10 | 0.11 | 0.13 | 0.13 | 0.18 | 0.15 | 0.17 | 0.15 | 0.15 | 0.18 |
| token naming c in the last line | OR>AND | t | 0.53 | 0.55 | 0.51 | 0.53 | 0.56 | 0.58 | 0.56 | 0.56 | 0.57 | 0.57 |
| last gate's line, newline | AND>OR | own gate | 0.45 | 0.31 | 0.35 | 0.41 | 0.38 | 0.37 | 0.38 | 0.36 | 0.36 | 0.41 |
| last gate's line, newline | AND>OR | other gate | 0.46 | 0.33 | 0.37 | 0.39 | 0.48 | 0.48 | 0.49 | 0.52 | 0.52 | 0.56 |
| last gate's line, newline | AND>OR | XOR | 0.18 | 0.11 | 0.13 | 0.14 | 0.17 | 0.22 | 0.21 | 0.18 | 0.15 | 0.08 |
| last gate's line, newline | AND>OR | t | 0.50 | 0.51 | 0.52 | 0.49 | 0.57 | 0.58 | 0.58 | 0.60 | 0.60 | 0.58 |
| last gate's line, newline | OR>AND | own gate | 0.46 | 0.33 | 0.38 | 0.38 | 0.48 | 0.52 | 0.53 | 0.52 | 0.53 | 0.60 |
| last gate's line, newline | OR>AND | other gate | 0.45 | 0.32 | 0.35 | 0.39 | 0.39 | 0.42 | 0.39 | 0.36 | 0.36 | 0.35 |
| last gate's line, newline | OR>AND | XOR | 0.17 | 0.10 | 0.13 | 0.15 | 0.17 | 0.17 | 0.17 | 0.14 | 0.13 | 0.09 |
| last gate's line, newline | OR>AND | t | 0.51 | 0.52 | 0.52 | 0.49 | 0.56 | 0.56 | 0.58 | 0.60 | 0.60 | 0.65 |
| last prompt token | AND>OR | own gate | 0.51 | 0.35 | 0.37 | 0.39 | 0.39 | 0.34 | 0.38 | 0.43 | 0.50 | 0.52 |
| last prompt token | AND>OR | other gate | 0.66 | 0.38 | 0.42 | 0.46 | 0.54 | 0.56 | 0.50 | 0.49 | 0.46 | 0.43 |
| last prompt token | AND>OR | XOR | 0.07 | 0.15 | 0.17 | 0.18 | 0.20 | 0.20 | 0.20 | 0.20 | 0.19 | 0.21 |
| last prompt token | AND>OR | t | 0.57 | 0.52 | 0.54 | 0.55 | 0.60 | 0.64 | 0.58 | 0.54 | 0.48 | 0.44 |
| last prompt token | OR>AND | own gate | 0.66 | 0.36 | 0.40 | 0.45 | 0.51 | 0.46 | 0.42 | 0.47 | 0.46 | 0.50 |
| last prompt token | OR>AND | other gate | 0.51 | 0.35 | 0.36 | 0.37 | 0.41 | 0.43 | 0.45 | 0.38 | 0.42 | 0.42 |
| last prompt token | OR>AND | XOR | 0.07 | 0.17 | 0.19 | 0.21 | 0.20 | 0.19 | 0.20 | 0.20 | 0.20 | 0.23 |
| last prompt token | OR>AND | t | 0.57 | 0.51 | 0.54 | 0.56 | 0.57 | 0.52 | 0.48 | 0.56 | 0.53 | 0.55 |

The layer where 'own gate' is largest:

| token | form | layer | own gate | other gate | XOR | t | off the line | distance between (1,0) and (0,1) |
|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | AND>OR | 35 | 0.47 | 0.39 | 0.20 | 0.45 | 0.42 | 0.68 |
| middle gate's line, second operand | OR>AND | 20 | 0.48 | 0.40 | 0.19 | 0.56 | 0.41 | 0.65 |
| middle gate's line, newline | AND>OR | 35 | 0.50 | 0.40 | 0.16 | 0.43 | 0.36 | 0.64 |
| middle gate's line, newline | OR>AND | 4 | 0.50 | 0.48 | 0.06 | 0.51 | 0.20 | 0.58 |
| token naming the middle gate in the last line | AND>OR | 2 | 0.46 | 0.45 | 0.20 | 0.49 | 0.41 | 0.62 |
| token naming the middle gate in the last line | OR>AND | 32 | 0.52 | 0.37 | 0.16 | 0.60 | 0.36 | 0.66 |
| token naming c in the last line | AND>OR | 14 | 0.46 | 0.49 | 0.12 | 0.52 | 0.30 | 0.59 |
| token naming c in the last line | OR>AND | 20 | 0.50 | 0.38 | 0.17 | 0.58 | 0.37 | 0.67 |
| last gate's line, newline | AND>OR | 1 | 0.48 | 0.44 | 0.22 | 0.47 | 0.44 | 0.59 |
| last gate's line, newline | OR>AND | 35 | 0.60 | 0.35 | 0.09 | 0.65 | 0.22 | 0.60 |
| last prompt token | AND>OR | 3 | 0.53 | 0.69 | 0.04 | 0.57 | 0.13 | 0.28 |
| last prompt token | OR>AND | 3 | 0.69 | 0.53 | 0.04 | 0.57 | 0.14 | 0.28 |

Qwen2.5-Coder-14B, 5-bit; lm_depth2_classes_coder14b_q5.json; 48 layers. The logit difference: AND>OR: own gate 0.83, other gate 0.31, XOR 0.11, t 0.26 (in the cells where the last gate lets the middle gate through: 0.26); OR>AND: own gate 0.98, other gate 0.19, XOR 0.23, t 0.89 (in the cells where the last gate lets the middle gate through: 0.89)

| token | form | quantity | layer 5 | layer 9 | layer 14 | layer 19 | layer 24 | layer 28 | layer 33 | layer 38 | layer 42 | layer 47 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | AND>OR | own gate | 0.40 | 0.40 | 0.33 | 0.38 | 0.36 | 0.38 | 0.40 | 0.42 | 0.42 | 0.46 |
| middle gate's line, second operand | AND>OR | other gate | 0.39 | 0.46 | 0.43 | 0.48 | 0.44 | 0.33 | 0.32 | 0.32 | 0.32 | 0.33 |
| middle gate's line, second operand | AND>OR | XOR | 0.26 | 0.23 | 0.19 | 0.17 | 0.16 | 0.24 | 0.24 | 0.24 | 0.25 | 0.27 |
| middle gate's line, second operand | AND>OR | t | 0.49 | 0.54 | 0.57 | 0.57 | 0.56 | 0.46 | 0.43 | 0.42 | 0.41 | 0.40 |
| middle gate's line, second operand | OR>AND | own gate | 0.41 | 0.45 | 0.43 | 0.46 | 0.45 | 0.33 | 0.34 | 0.36 | 0.36 | 0.47 |
| middle gate's line, second operand | OR>AND | other gate | 0.39 | 0.40 | 0.32 | 0.39 | 0.36 | 0.35 | 0.36 | 0.36 | 0.36 | 0.32 |
| middle gate's line, second operand | OR>AND | XOR | 0.24 | 0.22 | 0.20 | 0.19 | 0.15 | 0.25 | 0.24 | 0.25 | 0.25 | 0.28 |
| middle gate's line, second operand | OR>AND | t | 0.52 | 0.53 | 0.58 | 0.55 | 0.56 | 0.48 | 0.48 | 0.49 | 0.51 | 0.62 |
| middle gate's line, newline | AND>OR | own gate | 0.48 | 0.42 | 0.38 | 0.31 | 0.42 | 0.57 | 0.56 | 0.49 | 0.47 | 0.48 |
| middle gate's line, newline | AND>OR | other gate | 0.47 | 0.45 | 0.42 | 0.48 | 0.47 | 0.35 | 0.34 | 0.32 | 0.32 | 0.30 |
| middle gate's line, newline | AND>OR | XOR | 0.15 | 0.21 | 0.18 | 0.19 | 0.17 | 0.25 | 0.25 | 0.24 | 0.23 | 0.18 |
| middle gate's line, newline | AND>OR | t | 0.50 | 0.52 | 0.53 | 0.63 | 0.54 | 0.35 | 0.35 | 0.37 | 0.38 | 0.37 |
| middle gate's line, newline | OR>AND | own gate | 0.49 | 0.46 | 0.44 | 0.48 | 0.47 | 0.49 | 0.51 | 0.45 | 0.43 | 0.39 |
| middle gate's line, newline | OR>AND | other gate | 0.47 | 0.41 | 0.38 | 0.29 | 0.42 | 0.43 | 0.39 | 0.42 | 0.41 | 0.37 |
| middle gate's line, newline | OR>AND | XOR | 0.15 | 0.21 | 0.19 | 0.19 | 0.18 | 0.23 | 0.23 | 0.23 | 0.23 | 0.26 |
| middle gate's line, newline | OR>AND | t | 0.51 | 0.54 | 0.54 | 0.65 | 0.53 | 0.54 | 0.58 | 0.52 | 0.52 | 0.52 |
| token naming the middle gate in the last line | AND>OR | own gate | 0.37 | 0.38 | 0.38 | 0.39 | 0.44 | 0.58 | 0.61 | 0.60 | 0.60 | 0.59 |
| token naming the middle gate in the last line | AND>OR | other gate | 0.38 | 0.39 | 0.38 | 0.45 | 0.52 | 0.37 | 0.32 | 0.32 | 0.32 | 0.32 |
| token naming the middle gate in the last line | AND>OR | XOR | 0.29 | 0.27 | 0.23 | 0.20 | 0.16 | 0.24 | 0.27 | 0.27 | 0.27 | 0.26 |
| token naming the middle gate in the last line | AND>OR | t | 0.51 | 0.51 | 0.50 | 0.54 | 0.55 | 0.37 | 0.30 | 0.31 | 0.31 | 0.32 |
| token naming the middle gate in the last line | OR>AND | own gate | 0.38 | 0.39 | 0.38 | 0.44 | 0.52 | 0.50 | 0.53 | 0.52 | 0.52 | 0.50 |
| token naming the middle gate in the last line | OR>AND | other gate | 0.37 | 0.37 | 0.38 | 0.42 | 0.44 | 0.41 | 0.40 | 0.39 | 0.39 | 0.38 |
| token naming the middle gate in the last line | OR>AND | XOR | 0.30 | 0.28 | 0.24 | 0.20 | 0.16 | 0.21 | 0.22 | 0.22 | 0.22 | 0.23 |
| token naming the middle gate in the last line | OR>AND | t | 0.51 | 0.52 | 0.49 | 0.51 | 0.55 | 0.56 | 0.58 | 0.59 | 0.58 | 0.58 |
| token naming c in the last line | AND>OR | own gate | 0.40 | 0.38 | 0.40 | 0.44 | 0.42 | 0.49 | 0.51 | 0.51 | 0.52 | 0.52 |
| token naming c in the last line | AND>OR | other gate | 0.38 | 0.42 | 0.46 | 0.52 | 0.48 | 0.44 | 0.42 | 0.40 | 0.39 | 0.36 |
| token naming c in the last line | AND>OR | XOR | 0.30 | 0.25 | 0.20 | 0.16 | 0.16 | 0.17 | 0.19 | 0.21 | 0.22 | 0.25 |
| token naming c in the last line | AND>OR | t | 0.49 | 0.53 | 0.54 | 0.55 | 0.54 | 0.47 | 0.44 | 0.43 | 0.41 | 0.38 |
| token naming c in the last line | OR>AND | own gate | 0.38 | 0.42 | 0.46 | 0.54 | 0.49 | 0.46 | 0.48 | 0.47 | 0.47 | 0.46 |
| token naming c in the last line | OR>AND | other gate | 0.39 | 0.38 | 0.40 | 0.43 | 0.41 | 0.40 | 0.40 | 0.41 | 0.41 | 0.41 |
| token naming c in the last line | OR>AND | XOR | 0.28 | 0.25 | 0.18 | 0.16 | 0.18 | 0.18 | 0.19 | 0.19 | 0.19 | 0.20 |
| token naming c in the last line | OR>AND | t | 0.49 | 0.53 | 0.54 | 0.56 | 0.55 | 0.54 | 0.55 | 0.55 | 0.54 | 0.53 |
| last gate's line, newline | AND>OR | own gate | 0.42 | 0.39 | 0.41 | 0.35 | 0.43 | 0.51 | 0.51 | 0.49 | 0.48 | 0.47 |
| last gate's line, newline | AND>OR | other gate | 0.41 | 0.39 | 0.46 | 0.50 | 0.51 | 0.42 | 0.42 | 0.39 | 0.36 | 0.32 |
| last gate's line, newline | AND>OR | XOR | 0.23 | 0.27 | 0.23 | 0.19 | 0.17 | 0.18 | 0.20 | 0.22 | 0.24 | 0.27 |
| last gate's line, newline | AND>OR | t | 0.49 | 0.51 | 0.53 | 0.60 | 0.55 | 0.45 | 0.44 | 0.43 | 0.41 | 0.37 |
| last gate's line, newline | OR>AND | own gate | 0.41 | 0.40 | 0.44 | 0.42 | 0.49 | 0.48 | 0.50 | 0.46 | 0.42 | 0.31 |
| last gate's line, newline | OR>AND | other gate | 0.41 | 0.38 | 0.39 | 0.31 | 0.42 | 0.41 | 0.40 | 0.38 | 0.36 | 0.33 |
| last gate's line, newline | OR>AND | XOR | 0.24 | 0.27 | 0.23 | 0.20 | 0.18 | 0.18 | 0.18 | 0.18 | 0.18 | 0.16 |
| last gate's line, newline | OR>AND | t | 0.50 | 0.51 | 0.54 | 0.59 | 0.55 | 0.55 | 0.57 | 0.55 | 0.54 | 0.48 |
| last prompt token | AND>OR | own gate | 0.49 | 0.45 | 0.44 | 0.52 | 0.44 | 0.44 | 0.38 | 0.34 | 0.33 | 0.44 |
| last prompt token | AND>OR | other gate | 0.48 | 0.45 | 0.45 | 0.39 | 0.46 | 0.43 | 0.41 | 0.41 | 0.40 | 0.37 |
| last prompt token | AND>OR | XOR | 0.13 | 0.18 | 0.19 | 0.20 | 0.21 | 0.24 | 0.29 | 0.30 | 0.30 | 0.27 |
| last prompt token | AND>OR | t | 0.49 | 0.50 | 0.51 | 0.42 | 0.52 | 0.50 | 0.52 | 0.57 | 0.56 | 0.45 |
| last prompt token | OR>AND | own gate | 0.48 | 0.43 | 0.44 | 0.39 | 0.45 | 0.45 | 0.43 | 0.41 | 0.41 | 0.49 |
| last prompt token | OR>AND | other gate | 0.50 | 0.45 | 0.43 | 0.53 | 0.42 | 0.38 | 0.34 | 0.32 | 0.32 | 0.31 |
| last prompt token | OR>AND | XOR | 0.12 | 0.18 | 0.18 | 0.20 | 0.20 | 0.24 | 0.29 | 0.30 | 0.30 | 0.27 |
| last prompt token | OR>AND | t | 0.49 | 0.49 | 0.50 | 0.41 | 0.52 | 0.55 | 0.58 | 0.58 | 0.59 | 0.64 |

The layer where 'own gate' is largest:

| token | form | layer | own gate | other gate | XOR | t | off the line | distance between (1,0) and (0,1) |
|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | AND>OR | 0 | 0.48 | 0.48 | 0.27 | 0.50 | 0.48 | 0.50 |
| middle gate's line, second operand | OR>AND | 7 | 0.49 | 0.40 | 0.20 | 0.55 | 0.41 | 0.64 |
| middle gate's line, newline | AND>OR | 30 | 0.57 | 0.33 | 0.25 | 0.34 | 0.45 | 0.59 |
| middle gate's line, newline | OR>AND | 31 | 0.52 | 0.39 | 0.23 | 0.58 | 0.44 | 0.60 |
| token naming the middle gate in the last line | AND>OR | 32 | 0.62 | 0.31 | 0.28 | 0.29 | 0.46 | 0.55 |
| token naming the middle gate in the last line | OR>AND | 36 | 0.53 | 0.39 | 0.22 | 0.59 | 0.42 | 0.59 |
| token naming c in the last line | AND>OR | 46 | 0.53 | 0.35 | 0.24 | 0.37 | 0.46 | 0.63 |
| token naming c in the last line | OR>AND | 21 | 0.54 | 0.42 | 0.19 | 0.57 | 0.38 | 0.54 |
| last gate's line, newline | AND>OR | 29 | 0.52 | 0.41 | 0.18 | 0.43 | 0.38 | 0.58 |
| last gate's line, newline | OR>AND | 31 | 0.50 | 0.40 | 0.18 | 0.57 | 0.38 | 0.63 |
| last prompt token | AND>OR | 19 | 0.52 | 0.39 | 0.20 | 0.42 | 0.40 | 0.61 |
| last prompt token | OR>AND | 3 | 0.49 | 0.51 | 0.09 | 0.49 | 0.26 | 0.54 |

### Larger models: a read-off direction for the middle gate's value

For each placement of the middle gate (its two input lines in order, its slot in the last line) a direction is taken from the prompts whose middle gate reads ANOTHER pair of input lines: the sum over those placements of the pair term of (a, b) with AND as the middle gate minus the pair term with OR. Every state of the placement is projected on it. 'own gate' and 'other gate' are the shares of the variance of the projection over the four assignments of (a, b), within c, that the value of the form's middle gate and of the other of AND and OR account for (a stored value: 1 and 0.11; a count: 0.67 and 0.67). t is where the projection with one operand at 1 lies between none (0) and both (1): a stored value gives 0 under AND and 1 under OR, a count 0.5 under both. 'one threshold' is the area under the curve for telling the gate's value 1 from 0 over both gate words at once, the projections centred on the placement's 16 prompts. 'of the variance' is the share of the token's variance over (a, b) that lies on the direction. 'same as own' is the cosine between the held-out direction and the placement's own vector.

Qwen2.5-Coder-3B, 8-bit; lm_depth2_classes_coder3b_q8.json; 36 layers; forms AND>OR and OR>AND.

| token | quantity | layer 4 | layer 7 | layer 10 | layer 14 | layer 18 | layer 21 | layer 24 | layer 28 | layer 32 | layer 35 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | own gate, AND>OR | 0.47 | 0.34 | 0.36 | 0.19 | 0.48 | 0.55 | 0.63 | 0.63 | 0.53 | 0.50 |
| middle gate's line, second operand | own gate, OR>AND | 0.51 | 0.28 | 0.48 | 0.45 | 0.43 | 0.51 | 0.63 | 0.44 | 0.48 | 0.40 |
| middle gate's line, second operand | other gate, AND>OR | 0.45 | 0.36 | 0.47 | 0.43 | 0.63 | 0.34 | 0.44 | 0.50 | 0.58 | 0.51 |
| middle gate's line, second operand | other gate, OR>AND | 0.42 | 0.42 | 0.46 | 0.38 | 0.37 | 0.51 | 0.52 | 0.45 | 0.38 | 0.51 |
| middle gate's line, second operand | t, AND>OR | +0.31 | +0.46 | +2.41 | +1.12 | +1.33 | +0.31 | +0.25 | -0.13 | -1.45 | -0.21 |
| middle gate's line, second operand | t, OR>AND | +0.55 | +0.31 | +0.85 | +0.62 | +0.64 | +0.55 | +0.57 | +0.69 | +1.81 | -0.24 |
| middle gate's line, second operand | one threshold | 0.36 | 0.32 | 0.51 | 0.62 | 0.76 | 0.92 | 0.95 | 0.87 | 0.76 | 0.74 |
| middle gate's line, second operand | of the variance, AND>OR | 0.006 | 0.002 | 0.003 | 0.005 | 0.024 | 0.040 | 0.038 | 0.046 | 0.036 | 0.059 |
| middle gate's line, second operand | of the variance, OR>AND | 0.006 | 0.003 | 0.004 | 0.007 | 0.003 | 0.040 | 0.023 | 0.003 | 0.008 | 0.027 |
| middle gate's line, second operand | same as own | -0.04 | +0.04 | +0.04 | +0.08 | +0.34 | +0.28 | +0.27 | +0.39 | +0.31 | +0.35 |
| middle gate's line, newline | own gate, AND>OR | 0.47 | 0.28 | 0.33 | 0.16 | 0.52 | 0.49 | 0.50 | 0.62 | 0.87 | 0.40 |
| middle gate's line, newline | own gate, OR>AND | 0.44 | 0.36 | 0.42 | 0.48 | 0.48 | 0.37 | 0.41 | 0.22 | 0.12 | 0.20 |
| middle gate's line, newline | other gate, AND>OR | 0.56 | 0.43 | 0.45 | 0.64 | 0.66 | 0.66 | 0.52 | 0.37 | 0.11 | 0.32 |
| middle gate's line, newline | other gate, OR>AND | 0.26 | 0.55 | 0.60 | 0.55 | 0.40 | 0.44 | 0.41 | 0.64 | 0.80 | 0.66 |
| middle gate's line, newline | t, AND>OR | +0.53 | +0.93 | +0.80 | +0.87 | +0.99 | +1.11 | -0.44 | -0.07 | +0.05 | +0.94 |
| middle gate's line, newline | t, OR>AND | +0.50 | -1.16 | -30.51 | +15.99 | +0.57 | +0.08 | +0.64 | +0.15 | -0.77 | -0.12 |
| middle gate's line, newline | one threshold | 0.61 | 0.76 | 0.78 | 0.79 | 0.73 | 0.72 | 0.81 | 0.85 | 0.73 | 0.63 |
| middle gate's line, newline | of the variance, AND>OR | 0.002 | 0.020 | 0.013 | 0.034 | 0.068 | 0.032 | 0.054 | 0.058 | 0.118 | 0.093 |
| middle gate's line, newline | of the variance, OR>AND | 0.003 | 0.066 | 0.033 | 0.051 | 0.010 | 0.026 | 0.019 | 0.018 | 0.142 | 0.216 |
| middle gate's line, newline | same as own | -0.00 | +0.22 | +0.13 | +0.21 | +0.23 | +0.27 | +0.31 | +0.40 | +0.17 | +0.48 |
| token naming the middle gate in the last line | own gate, AND>OR | 0.58 | 0.26 | 0.34 | 0.48 | 0.58 | 0.29 | 0.52 | 0.53 | 0.56 | 0.63 |
| token naming the middle gate in the last line | own gate, OR>AND | 0.37 | 0.15 | 0.18 | 0.21 | 0.35 | 0.31 | 0.54 | 0.61 | 0.66 | 0.46 |
| token naming the middle gate in the last line | other gate, AND>OR | 0.33 | 0.25 | 0.27 | 0.25 | 0.58 | 0.76 | 0.55 | 0.59 | 0.58 | 0.52 |
| token naming the middle gate in the last line | other gate, OR>AND | 0.58 | 0.31 | 0.23 | 0.37 | 0.56 | 0.53 | 0.51 | 0.50 | 0.43 | 0.37 |
| token naming the middle gate in the last line | t, AND>OR | +0.80 | +0.78 | +0.39 | +0.09 | +0.12 | +0.90 | +0.45 | +0.21 | +0.47 | +0.63 |
| token naming the middle gate in the last line | t, OR>AND | +0.47 | -0.40 | +0.13 | -1.37 | +0.38 | +1.36 | +1.88 | +0.88 | +0.81 | +50.68 |
| token naming the middle gate in the last line | one threshold | 0.73 | 0.71 | 0.75 | 0.78 | 0.79 | 0.39 | 0.66 | 0.81 | 0.82 | 0.70 |
| token naming the middle gate in the last line | of the variance, AND>OR | 0.002 | 0.078 | 0.050 | 0.014 | 0.011 | 0.024 | 0.016 | 0.028 | 0.030 | 0.045 |
| token naming the middle gate in the last line | of the variance, OR>AND | 0.002 | 0.051 | 0.031 | 0.008 | 0.006 | 0.026 | 0.022 | 0.010 | 0.010 | 0.018 |
| token naming the middle gate in the last line | same as own | -0.02 | +0.07 | +0.05 | +0.02 | +0.06 | +0.21 | +0.22 | +0.21 | +0.13 | +0.10 |
| token naming c in the last line | own gate, AND>OR | 0.20 | 0.50 | 0.35 | 0.25 | 0.43 | 0.25 | 0.37 | 0.31 | 0.37 | 0.53 |
| token naming c in the last line | own gate, OR>AND | 0.34 | 0.43 | 0.20 | 0.43 | 0.35 | 0.42 | 0.65 | 0.46 | 0.52 | 0.48 |
| token naming c in the last line | other gate, AND>OR | 0.57 | 0.47 | 0.35 | 0.40 | 0.27 | 0.53 | 0.53 | 0.54 | 0.43 | 0.43 |
| token naming c in the last line | other gate, OR>AND | 0.44 | 0.53 | 0.23 | 0.34 | 0.42 | 0.23 | 0.36 | 0.41 | 0.32 | 0.34 |
| token naming c in the last line | t, AND>OR | +1.82 | +0.35 | +0.02 | +0.81 | -0.09 | +0.50 | +0.06 | +0.40 | +0.62 | +0.27 |
| token naming c in the last line | t, OR>AND | -0.78 | -0.10 | +0.88 | +0.50 | -6.19 | +1.62 | +1.23 | +5.92 | +1.62 | -2.50 |
| token naming c in the last line | one threshold | 0.38 | 0.47 | 0.40 | 0.66 | 0.71 | 0.73 | 0.72 | 0.70 | 0.75 | 0.67 |
| token naming c in the last line | of the variance, AND>OR | 0.002 | 0.003 | 0.002 | 0.006 | 0.005 | 0.008 | 0.008 | 0.005 | 0.007 | 0.008 |
| token naming c in the last line | of the variance, OR>AND | 0.002 | 0.003 | 0.002 | 0.004 | 0.011 | 0.006 | 0.008 | 0.011 | 0.015 | 0.008 |
| token naming c in the last line | same as own | +0.01 | -0.04 | -0.01 | -0.07 | +0.09 | +0.15 | +0.21 | +0.22 | +0.21 | +0.18 |
| last gate's line, newline | own gate, AND>OR | 0.37 | 0.32 | 0.40 | 0.65 | 0.48 | 0.46 | 0.42 | 0.59 | 0.79 | 0.78 |
| last gate's line, newline | own gate, OR>AND | 0.35 | 0.23 | 0.27 | 0.32 | 0.40 | 0.53 | 0.41 | 0.40 | 0.43 | 0.34 |
| last gate's line, newline | other gate, AND>OR | 0.36 | 0.20 | 0.27 | 0.34 | 0.58 | 0.60 | 0.57 | 0.42 | 0.30 | 0.19 |
| last gate's line, newline | other gate, OR>AND | 0.44 | 0.24 | 0.42 | 0.59 | 0.28 | 0.51 | 0.58 | 0.69 | 0.68 | 0.71 |
| last gate's line, newline | t, AND>OR | +2.63 | +0.38 | -0.46 | -0.88 | +1.22 | -0.12 | -16.12 | -0.83 | +0.21 | +0.05 |
| last gate's line, newline | t, OR>AND | +3.09 | +0.41 | +0.55 | +1.98 | +0.07 | -3.95 | +0.04 | -0.17 | +0.24 | +0.20 |
| last gate's line, newline | one threshold | 0.31 | 0.63 | 0.64 | 0.42 | 0.65 | 0.79 | 0.74 | 0.70 | 0.32 | 0.17 |
| last gate's line, newline | of the variance, AND>OR | 0.009 | 0.014 | 0.007 | 0.014 | 0.010 | 0.026 | 0.025 | 0.013 | 0.091 | 0.192 |
| last gate's line, newline | of the variance, OR>AND | 0.008 | 0.015 | 0.010 | 0.017 | 0.007 | 0.012 | 0.022 | 0.029 | 0.197 | 0.465 |
| last gate's line, newline | same as own | +0.08 | +0.03 | +0.04 | +0.04 | +0.18 | +0.25 | +0.33 | +0.36 | +0.16 | +0.33 |
| last prompt token | own gate, AND>OR | 0.49 | 0.44 | 0.31 | 0.28 | 0.38 | 0.38 | 0.39 | 0.62 | 0.64 | 0.65 |
| last prompt token | own gate, OR>AND | 0.67 | 0.29 | 0.37 | 0.48 | 0.49 | 0.50 | 0.29 | 0.57 | 0.59 | 0.50 |
| last prompt token | other gate, AND>OR | 0.69 | 0.25 | 0.36 | 0.53 | 0.56 | 0.58 | 0.67 | 0.59 | 0.60 | 0.53 |
| last prompt token | other gate, OR>AND | 0.47 | 0.48 | 0.37 | 0.30 | 0.38 | 0.36 | 0.38 | 0.55 | 0.59 | 0.45 |
| last prompt token | t, AND>OR | +0.78 | +1.80 | +1.11 | +0.78 | +0.59 | +0.61 | -0.79 | +0.42 | +0.43 | +0.26 |
| last prompt token | t, OR>AND | +0.41 | +1.20 | +1.04 | +0.79 | +0.58 | +0.59 | +0.61 | +0.56 | +0.55 | +0.18 |
| last prompt token | one threshold | 0.47 | 0.46 | 0.42 | 0.32 | 0.26 | 0.27 | 0.52 | 0.71 | 0.72 | 0.63 |
| last prompt token | of the variance, AND>OR | 0.005 | 0.075 | 0.063 | 0.253 | 0.215 | 0.136 | 0.022 | 0.112 | 0.200 | 0.222 |
| last prompt token | of the variance, OR>AND | 0.005 | 0.124 | 0.100 | 0.284 | 0.189 | 0.109 | 0.016 | 0.074 | 0.121 | 0.068 |
| last prompt token | same as own | +0.03 | -0.12 | -0.08 | -0.07 | +0.11 | +0.12 | +0.29 | +0.24 | +0.25 | +0.28 |

Layers at which both forms have 'own gate' above 0.9, and the layer where the smaller of the two is largest:

| token | first layer above 0.9 | layers above 0.9 | best layer | own gate, AND>OR | own gate, OR>AND | other gate, AND>OR | other gate, OR>AND | t, AND>OR | t, OR>AND | one threshold | same as own |
|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | none | 0 | 24 | 0.63 | 0.63 | 0.44 | 0.52 | +0.25 | +0.57 | 0.95 | +0.27 |
| middle gate's line, newline | none | 0 | 1 | 0.76 | 0.76 | 0.36 | 0.38 | +0.31 | +0.75 | 0.60 | +0.10 |
| token naming the middle gate in the last line | none | 0 | 29 | 0.56 | 0.70 | 0.56 | 0.46 | +0.32 | +0.87 | 0.79 | +0.20 |
| token naming c in the last line | none | 0 | 35 | 0.53 | 0.48 | 0.43 | 0.34 | +0.27 | -2.50 | 0.67 | +0.18 |
| last gate's line, newline | none | 0 | 19 | 0.48 | 0.50 | 0.55 | 0.48 | -0.82 | +0.50 | 0.82 | +0.27 |
| last prompt token | none | 0 | 31 | 0.63 | 0.60 | 0.60 | 0.58 | +0.43 | +0.55 | 0.72 | +0.24 |

Cosine between the same placement's own vectors at two tokens (is it one direction at both?):

| token | and token | layer 4 | layer 7 | layer 10 | layer 14 | layer 18 | layer 21 | layer 24 | layer 28 | layer 32 | layer 35 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | middle gate's line, newline | +0.06 | +0.05 | +0.05 | +0.06 | +0.20 | +0.14 | +0.30 | +0.27 | +0.15 | +0.01 |
| middle gate's line, newline | token naming the middle gate in the last line | +0.03 | +0.03 | +0.04 | +0.03 | +0.04 | +0.13 | +0.11 | +0.05 | +0.03 | -0.03 |
| middle gate's line, second operand | token naming the middle gate in the last line | -0.01 | -0.00 | +0.02 | -0.01 | -0.11 | -0.00 | +0.03 | +0.03 | +0.04 | +0.14 |
| token naming the middle gate in the last line | last gate's line, newline | +0.04 | +0.04 | +0.04 | +0.08 | +0.11 | +0.00 | +0.03 | +0.04 | +0.02 | -0.07 |
| middle gate's line, newline | last gate's line, newline | +0.02 | +0.09 | +0.08 | +0.04 | -0.14 | -0.09 | -0.07 | -0.05 | -0.07 | +0.15 |

Qwen2.5-Coder-3B, 8-bit (other solved examples); lm_depth2_classes_coder3b_q8_shots8.json; 36 layers; forms AND>OR and OR>AND.

| token | quantity | layer 4 | layer 7 | layer 10 | layer 14 | layer 18 | layer 21 | layer 24 | layer 28 | layer 32 | layer 35 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | own gate, AND>OR | 0.60 | 0.74 | 0.35 | 0.27 | 0.41 | 0.62 | 0.62 | 0.69 | 0.73 | 0.73 |
| middle gate's line, second operand | own gate, OR>AND | 0.56 | 0.45 | 0.58 | 0.47 | 0.61 | 0.45 | 0.62 | 0.62 | 0.64 | 0.42 |
| middle gate's line, second operand | other gate, AND>OR | 0.49 | 0.41 | 0.70 | 0.56 | 0.41 | 0.35 | 0.34 | 0.38 | 0.42 | 0.28 |
| middle gate's line, second operand | other gate, OR>AND | 0.58 | 0.72 | 0.46 | 0.45 | 0.51 | 0.65 | 0.39 | 0.46 | 0.47 | 0.71 |
| middle gate's line, second operand | t, AND>OR | +0.74 | +0.15 | +1.09 | +0.88 | -1.84 | +0.41 | +0.28 | +0.25 | +0.26 | +0.08 |
| middle gate's line, second operand | t, OR>AND | +0.42 | +0.13 | +0.79 | +0.59 | +1.89 | +0.51 | +0.68 | +0.61 | +0.63 | +0.38 |
| middle gate's line, second operand | one threshold | 0.43 | 0.37 | 0.61 | 0.67 | 0.79 | 0.91 | 0.95 | 0.94 | 0.94 | 0.92 |
| middle gate's line, second operand | of the variance, AND>OR | 0.002 | 0.005 | 0.004 | 0.012 | 0.004 | 0.043 | 0.039 | 0.031 | 0.028 | 0.053 |
| middle gate's line, second operand | of the variance, OR>AND | 0.001 | 0.004 | 0.004 | 0.012 | 0.018 | 0.042 | 0.019 | 0.014 | 0.017 | 0.019 |
| middle gate's line, second operand | same as own | -0.04 | +0.00 | +0.07 | +0.13 | +0.40 | +0.18 | +0.33 | +0.28 | +0.30 | +0.27 |
| middle gate's line, newline | own gate, AND>OR | 0.52 | 0.53 | 0.46 | 0.24 | 0.44 | 0.48 | 0.65 | 0.81 | 0.68 | 0.68 |
| middle gate's line, newline | own gate, OR>AND | 0.41 | 0.36 | 0.38 | 0.44 | 0.58 | 0.46 | 0.70 | 0.67 | 0.57 | 0.47 |
| middle gate's line, newline | other gate, AND>OR | 0.47 | 0.43 | 0.42 | 0.55 | 0.57 | 0.69 | 0.35 | 0.24 | 0.29 | 0.35 |
| middle gate's line, newline | other gate, OR>AND | 0.55 | 0.49 | 0.50 | 0.38 | 0.49 | 0.47 | 0.28 | 0.45 | 0.27 | 0.31 |
| middle gate's line, newline | t, AND>OR | +0.62 | -1.53 | -4.97 | +2.60 | +2.73 | +0.78 | -3.25 | +0.04 | +0.11 | +0.28 |
| middle gate's line, newline | t, OR>AND | +0.27 | -1.53 | -4.38 | +4.75 | -1.95 | -0.04 | +0.95 | +0.68 | +1.43 | +0.63 |
| middle gate's line, newline | one threshold | 0.27 | 0.75 | 0.76 | 0.78 | 0.78 | 0.70 | 0.81 | 0.89 | 0.84 | 0.85 |
| middle gate's line, newline | of the variance, AND>OR | 0.003 | 0.021 | 0.014 | 0.038 | 0.007 | 0.040 | 0.035 | 0.043 | 0.040 | 0.067 |
| middle gate's line, newline | of the variance, OR>AND | 0.002 | 0.077 | 0.057 | 0.117 | 0.020 | 0.036 | 0.017 | 0.014 | 0.007 | 0.014 |
| middle gate's line, newline | same as own | +0.06 | +0.09 | +0.15 | +0.34 | +0.47 | +0.40 | +0.35 | +0.36 | +0.31 | +0.26 |
| token naming the middle gate in the last line | own gate, AND>OR | 0.49 | 0.33 | 0.56 | 0.43 | 0.47 | 0.44 | 0.54 | 0.58 | 0.68 | 0.59 |
| token naming the middle gate in the last line | own gate, OR>AND | 0.29 | 0.21 | 0.29 | 0.46 | 0.38 | 0.54 | 0.63 | 0.66 | 0.69 | 0.78 |
| token naming the middle gate in the last line | other gate, AND>OR | 0.23 | 0.27 | 0.44 | 0.40 | 0.59 | 0.43 | 0.44 | 0.51 | 0.52 | 0.60 |
| token naming the middle gate in the last line | other gate, OR>AND | 0.58 | 0.30 | 0.27 | 0.17 | 0.37 | 0.52 | 0.41 | 0.43 | 0.39 | 0.34 |
| token naming the middle gate in the last line | t, AND>OR | -0.01 | +0.17 | -0.13 | -3.08 | +2.92 | +0.63 | +0.04 | +0.27 | +0.35 | +0.45 |
| token naming the middle gate in the last line | t, OR>AND | +0.58 | +0.86 | +2.47 | -64.99 | -1.67 | +0.15 | +69.79 | +0.82 | +0.86 | +0.99 |
| token naming the middle gate in the last line | one threshold | 0.55 | 0.79 | 0.77 | 0.76 | 0.76 | 0.30 | 0.51 | 0.75 | 0.86 | 0.85 |
| token naming the middle gate in the last line | of the variance, AND>OR | 0.004 | 0.018 | 0.010 | 0.018 | 0.011 | 0.026 | 0.019 | 0.020 | 0.016 | 0.031 |
| token naming the middle gate in the last line | of the variance, OR>AND | 0.003 | 0.012 | 0.003 | 0.014 | 0.015 | 0.023 | 0.021 | 0.017 | 0.012 | 0.030 |
| token naming the middle gate in the last line | same as own | +0.03 | +0.15 | +0.10 | +0.05 | +0.23 | +0.19 | +0.23 | +0.21 | +0.20 | +0.19 |
| token naming c in the last line | own gate, AND>OR | 0.58 | 0.46 | 0.41 | 0.40 | 0.46 | 0.35 | 0.45 | 0.48 | 0.56 | 0.66 |
| token naming c in the last line | own gate, OR>AND | 0.41 | 0.44 | 0.51 | 0.47 | 0.52 | 0.33 | 0.55 | 0.66 | 0.70 | 0.70 |
| token naming c in the last line | other gate, AND>OR | 0.23 | 0.34 | 0.55 | 0.55 | 0.56 | 0.49 | 0.41 | 0.56 | 0.59 | 0.53 |
| token naming c in the last line | other gate, OR>AND | 0.53 | 0.57 | 0.41 | 0.43 | 0.33 | 0.56 | 0.46 | 0.23 | 0.26 | 0.34 |
| token naming c in the last line | t, AND>OR | +0.04 | +0.25 | -0.55 | +0.58 | +1.46 | +0.34 | +5.49 | +0.42 | +0.46 | +0.38 |
| token naming c in the last line | t, OR>AND | +0.47 | +0.42 | +0.76 | +0.40 | -2.06 | +0.22 | +1.82 | +1.11 | +1.27 | +1.21 |
| token naming c in the last line | one threshold | 0.39 | 0.79 | 0.62 | 0.65 | 0.69 | 0.54 | 0.73 | 0.85 | 0.86 | 0.87 |
| token naming c in the last line | of the variance, AND>OR | 0.003 | 0.009 | 0.021 | 0.009 | 0.012 | 0.010 | 0.005 | 0.008 | 0.013 | 0.022 |
| token naming c in the last line | of the variance, OR>AND | 0.004 | 0.005 | 0.015 | 0.008 | 0.009 | 0.005 | 0.004 | 0.007 | 0.016 | 0.031 |
| token naming c in the last line | same as own | +0.05 | +0.05 | +0.07 | +0.04 | +0.14 | +0.06 | +0.19 | +0.19 | +0.28 | +0.31 |
| last gate's line, newline | own gate, AND>OR | 0.37 | 0.54 | 0.52 | 0.65 | 0.47 | 0.44 | 0.43 | 0.47 | 0.49 | 0.49 |
| last gate's line, newline | own gate, OR>AND | 0.56 | 0.20 | 0.55 | 0.40 | 0.31 | 0.36 | 0.45 | 0.49 | 0.37 | 0.53 |
| last gate's line, newline | other gate, AND>OR | 0.52 | 0.40 | 0.65 | 0.53 | 0.64 | 0.56 | 0.60 | 0.64 | 0.61 | 0.42 |
| last gate's line, newline | other gate, OR>AND | 0.48 | 0.40 | 0.46 | 0.54 | 0.48 | 0.59 | 0.62 | 0.14 | 0.12 | 0.39 |
| last gate's line, newline | t, AND>OR | +0.56 | -0.07 | -0.94 | -0.20 | +1.99 | +0.66 | +1.96 | +3.04 | +5.42 | +0.44 |
| last gate's line, newline | t, OR>AND | +0.80 | -0.56 | +0.70 | -0.25 | -4.06 | -0.12 | +0.16 | +0.86 | +0.37 | +0.54 |
| last gate's line, newline | one threshold | 0.41 | 0.79 | 0.74 | 0.76 | 0.75 | 0.64 | 0.68 | 0.79 | 0.75 | 0.87 |
| last gate's line, newline | of the variance, AND>OR | 0.005 | 0.022 | 0.009 | 0.027 | 0.050 | 0.029 | 0.039 | 0.031 | 0.027 | 0.094 |
| last gate's line, newline | of the variance, OR>AND | 0.006 | 0.011 | 0.003 | 0.013 | 0.006 | 0.017 | 0.004 | 0.006 | 0.005 | 0.113 |
| last gate's line, newline | same as own | +0.01 | +0.08 | +0.05 | +0.12 | +0.48 | +0.26 | +0.32 | +0.28 | +0.21 | +0.19 |
| last prompt token | own gate, AND>OR | 0.46 | 0.36 | 0.27 | 0.36 | 0.48 | 0.44 | 0.24 | 0.34 | 0.68 | 0.58 |
| last prompt token | own gate, OR>AND | 0.48 | 0.46 | 0.38 | 0.44 | 0.34 | 0.38 | 0.35 | 0.35 | 0.23 | 0.30 |
| last prompt token | other gate, AND>OR | 0.50 | 0.56 | 0.40 | 0.42 | 0.31 | 0.52 | 0.52 | 0.51 | 0.39 | 0.29 |
| last prompt token | other gate, OR>AND | 0.52 | 0.46 | 0.41 | 0.39 | 0.41 | 0.49 | 0.43 | 0.16 | 0.16 | 0.22 |
| last prompt token | t, AND>OR | +2.73 | +1.15 | +3.30 | -9.00 | +0.38 | +0.55 | +0.77 | +3.26 | +0.14 | +0.34 |
| last prompt token | t, OR>AND | -0.16 | -67.65 | -5.29 | -20.58 | +0.39 | +0.44 | +0.43 | +0.84 | +0.16 | -0.61 |
| last prompt token | one threshold | 0.57 | 0.31 | 0.37 | 0.43 | 0.50 | 0.46 | 0.52 | 0.58 | 0.71 | 0.67 |
| last prompt token | of the variance, AND>OR | 0.002 | 0.026 | 0.020 | 0.082 | 0.108 | 0.238 | 0.184 | 0.081 | 0.096 | 0.058 |
| last prompt token | of the variance, OR>AND | 0.003 | 0.052 | 0.057 | 0.186 | 0.135 | 0.252 | 0.244 | 0.090 | 0.054 | 0.073 |
| last prompt token | same as own | +0.08 | -0.07 | -0.15 | -0.41 | +0.07 | +0.24 | +0.35 | +0.19 | +0.19 | +0.04 |

Layers at which both forms have 'own gate' above 0.9, and the layer where the smaller of the two is largest:

| token | first layer above 0.9 | layers above 0.9 | best layer | own gate, AND>OR | own gate, OR>AND | other gate, AND>OR | other gate, OR>AND | t, AND>OR | t, OR>AND | one threshold | same as own |
|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | none | 0 | 31 | 0.72 | 0.65 | 0.42 | 0.46 | +0.28 | +0.64 | 0.94 | +0.31 |
| middle gate's line, newline | none | 0 | 29 | 0.83 | 0.68 | 0.26 | 0.41 | +0.13 | +0.70 | 0.90 | +0.36 |
| token naming the middle gate in the last line | none | 0 | 32 | 0.68 | 0.69 | 0.52 | 0.39 | +0.35 | +0.86 | 0.86 | +0.20 |
| token naming c in the last line | none | 0 | 34 | 0.67 | 0.70 | 0.49 | 0.34 | +0.35 | +1.24 | 0.87 | +0.32 |
| last gate's line, newline | none | 0 | 1 | 0.56 | 0.53 | 0.30 | 0.48 | +0.10 | +1.10 | 0.60 | +0.06 |
| last prompt token | none | 0 | 6 | 0.60 | 0.61 | 0.34 | 0.51 | +0.42 | +0.61 | 0.33 | +0.05 |

Cosine between the same placement's own vectors at two tokens (is it one direction at both?):

| token | and token | layer 4 | layer 7 | layer 10 | layer 14 | layer 18 | layer 21 | layer 24 | layer 28 | layer 32 | layer 35 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | middle gate's line, newline | +0.05 | +0.12 | +0.10 | +0.10 | +0.24 | +0.10 | +0.24 | +0.23 | +0.16 | +0.15 |
| middle gate's line, newline | token naming the middle gate in the last line | +0.00 | -0.02 | -0.01 | -0.03 | +0.13 | +0.15 | +0.12 | +0.10 | +0.05 | +0.05 |
| middle gate's line, second operand | token naming the middle gate in the last line | -0.00 | -0.02 | -0.01 | +0.00 | -0.01 | +0.00 | +0.04 | +0.10 | +0.09 | +0.11 |
| token naming the middle gate in the last line | last gate's line, newline | +0.04 | +0.06 | +0.03 | +0.03 | +0.24 | +0.08 | +0.14 | +0.13 | +0.11 | +0.08 |
| middle gate's line, newline | last gate's line, newline | -0.03 | -0.04 | -0.04 | -0.10 | +0.12 | -0.03 | +0.01 | +0.03 | +0.05 | +0.08 |

Qwen2.5-Coder-14B, 5-bit; lm_depth2_classes_coder14b_q5.json; 48 layers; forms AND>OR and OR>AND.

| token | quantity | layer 5 | layer 9 | layer 14 | layer 19 | layer 24 | layer 28 | layer 33 | layer 38 | layer 42 | layer 47 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | own gate, AND>OR | 0.44 | 0.38 | 0.40 | 0.22 | 0.50 | 0.77 | 0.79 | 0.75 | 0.73 | 0.72 |
| middle gate's line, second operand | own gate, OR>AND | 0.42 | 0.52 | 0.24 | 0.43 | 0.63 | 0.54 | 0.50 | 0.49 | 0.48 | 0.75 |
| middle gate's line, second operand | other gate, AND>OR | 0.29 | 0.54 | 0.46 | 0.68 | 0.43 | 0.19 | 0.13 | 0.12 | 0.11 | 0.11 |
| middle gate's line, second operand | other gate, OR>AND | 0.23 | 0.42 | 0.23 | 0.33 | 0.33 | 0.07 | 0.08 | 0.11 | 0.12 | 0.11 |
| middle gate's line, second operand | t, AND>OR | -0.47 | +0.86 | +2.56 | +1.11 | -1.53 | -0.00 | -0.12 | -0.25 | -0.28 | -0.13 |
| middle gate's line, second operand | t, OR>AND | +0.77 | +0.91 | -19.33 | +0.61 | +0.77 | +2.52 | +2.63 | +2.80 | +2.83 | +1.54 |
| middle gate's line, second operand | one threshold | 0.40 | 0.25 | 0.71 | 0.55 | 0.85 | 0.99 | 0.99 | 0.98 | 0.97 | 0.97 |
| middle gate's line, second operand | of the variance, AND>OR | 0.007 | 0.001 | 0.004 | 0.029 | 0.013 | 0.050 | 0.049 | 0.048 | 0.047 | 0.030 |
| middle gate's line, second operand | of the variance, OR>AND | 0.007 | 0.001 | 0.003 | 0.006 | 0.006 | 0.031 | 0.025 | 0.018 | 0.015 | 0.029 |
| middle gate's line, second operand | same as own | -0.07 | -0.02 | -0.00 | +0.47 | +0.45 | +0.72 | +0.68 | +0.64 | +0.61 | +0.55 |
| middle gate's line, newline | own gate, AND>OR | 0.66 | 0.38 | 0.45 | 0.37 | 0.58 | 0.93 | 0.94 | 0.89 | 0.88 | 0.52 |
| middle gate's line, newline | own gate, OR>AND | 0.31 | 0.40 | 0.29 | 0.68 | 0.64 | 0.97 | 0.94 | 0.92 | 0.93 | 0.71 |
| middle gate's line, newline | other gate, AND>OR | 0.42 | 0.49 | 0.53 | 0.70 | 0.51 | 0.11 | 0.11 | 0.12 | 0.12 | 0.26 |
| middle gate's line, newline | other gate, OR>AND | 0.43 | 0.38 | 0.30 | 0.36 | 0.53 | 0.07 | 0.03 | 0.03 | 0.04 | 0.25 |
| middle gate's line, newline | t, AND>OR | +0.15 | +0.40 | +5.22 | +1.17 | -0.25 | -0.12 | -0.12 | -0.21 | -0.25 | -1.96 |
| middle gate's line, newline | t, OR>AND | +0.65 | +0.37 | +6.93 | -0.03 | +0.59 | +1.09 | +1.24 | +1.27 | +1.25 | +0.92 |
| middle gate's line, newline | one threshold | 0.45 | 0.49 | 0.76 | 0.74 | 0.83 | 0.99 | 0.99 | 0.97 | 0.97 | 0.86 |
| middle gate's line, newline | of the variance, AND>OR | 0.002 | 0.002 | 0.010 | 0.008 | 0.013 | 0.216 | 0.190 | 0.129 | 0.100 | 0.045 |
| middle gate's line, newline | of the variance, OR>AND | 0.001 | 0.001 | 0.003 | 0.011 | 0.010 | 0.073 | 0.081 | 0.040 | 0.032 | 0.040 |
| middle gate's line, newline | same as own | +0.04 | -0.00 | +0.07 | +0.24 | +0.25 | +0.83 | +0.83 | +0.77 | +0.74 | +0.63 |
| token naming the middle gate in the last line | own gate, AND>OR | 0.34 | 0.41 | 0.28 | 0.66 | 0.54 | 0.92 | 0.94 | 0.94 | 0.94 | 0.93 |
| token naming the middle gate in the last line | own gate, OR>AND | 0.34 | 0.58 | 0.53 | 0.54 | 0.64 | 0.94 | 0.96 | 0.95 | 0.94 | 0.92 |
| token naming the middle gate in the last line | other gate, AND>OR | 0.41 | 0.40 | 0.59 | 0.47 | 0.52 | 0.08 | 0.05 | 0.05 | 0.05 | 0.04 |
| token naming the middle gate in the last line | other gate, OR>AND | 0.27 | 0.29 | 0.48 | 0.65 | 0.48 | 0.13 | 0.07 | 0.05 | 0.05 | 0.09 |
| token naming the middle gate in the last line | t, AND>OR | +4.56 | +0.57 | +0.92 | -0.61 | -1.65 | -0.18 | -0.20 | -0.21 | -0.21 | -0.23 |
| token naming the middle gate in the last line | t, OR>AND | +1.07 | +0.71 | +4.53 | -2.19 | +0.65 | +1.00 | +1.12 | +1.16 | +1.18 | +1.12 |
| token naming the middle gate in the last line | one threshold | 0.73 | 0.77 | 0.64 | 0.53 | 0.82 | 0.96 | 0.99 | 0.99 | 0.99 | 0.99 |
| token naming the middle gate in the last line | of the variance, AND>OR | 0.005 | 0.002 | 0.004 | 0.010 | 0.019 | 0.202 | 0.209 | 0.161 | 0.143 | 0.094 |
| token naming the middle gate in the last line | of the variance, OR>AND | 0.004 | 0.001 | 0.014 | 0.055 | 0.007 | 0.051 | 0.073 | 0.058 | 0.053 | 0.038 |
| token naming the middle gate in the last line | same as own | -0.00 | +0.01 | +0.08 | +0.24 | +0.37 | +0.79 | +0.81 | +0.76 | +0.73 | +0.63 |
| token naming c in the last line | own gate, AND>OR | 0.43 | 0.29 | 0.30 | 0.39 | 0.60 | 0.85 | 0.95 | 0.97 | 0.96 | 0.93 |
| token naming c in the last line | own gate, OR>AND | 0.33 | 0.21 | 0.25 | 0.59 | 0.72 | 0.88 | 0.94 | 0.88 | 0.80 | 0.55 |
| token naming c in the last line | other gate, AND>OR | 0.36 | 0.33 | 0.19 | 0.67 | 0.63 | 0.16 | 0.19 | 0.15 | 0.12 | 0.09 |
| token naming c in the last line | other gate, OR>AND | 0.34 | 0.23 | 0.29 | 0.49 | 0.48 | 0.10 | 0.08 | 0.13 | 0.25 | 0.42 |
| token naming c in the last line | t, AND>OR | -0.47 | +2.79 | +5.33 | +4.55 | +0.38 | +0.02 | +0.11 | +0.06 | -0.00 | -0.11 |
| token naming c in the last line | t, OR>AND | +0.83 | +1.11 | -1.10 | -0.64 | +0.74 | +1.27 | +1.11 | +1.16 | +1.12 | +1.03 |
| token naming c in the last line | one threshold | 0.58 | 0.46 | 0.59 | 0.29 | 0.78 | 0.91 | 0.99 | 0.99 | 0.99 | 0.94 |
| token naming c in the last line | of the variance, AND>OR | 0.002 | 0.001 | 0.002 | 0.006 | 0.004 | 0.019 | 0.039 | 0.035 | 0.035 | 0.050 |
| token naming c in the last line | of the variance, OR>AND | 0.002 | 0.001 | 0.003 | 0.005 | 0.012 | 0.017 | 0.022 | 0.015 | 0.012 | 0.007 |
| token naming c in the last line | same as own | +0.02 | +0.01 | +0.02 | +0.17 | +0.16 | +0.49 | +0.53 | +0.47 | +0.42 | +0.39 |
| last gate's line, newline | own gate, AND>OR | 0.53 | 0.47 | 0.44 | 0.38 | 0.50 | 0.83 | 0.88 | 0.81 | 0.77 | 0.74 |
| last gate's line, newline | own gate, OR>AND | 0.42 | 0.34 | 0.41 | 0.36 | 0.52 | 0.84 | 0.95 | 0.76 | 0.53 | 0.29 |
| last gate's line, newline | other gate, AND>OR | 0.44 | 0.42 | 0.43 | 0.79 | 0.66 | 0.07 | 0.10 | 0.15 | 0.15 | 0.22 |
| last gate's line, newline | other gate, OR>AND | 0.50 | 0.45 | 0.31 | 0.29 | 0.39 | 0.29 | 0.22 | 0.26 | 0.32 | 0.25 |
| last gate's line, newline | t, AND>OR | +0.33 | +0.32 | +0.37 | +1.20 | +1.39 | -0.14 | -0.20 | -0.16 | -0.18 | -0.02 |
| last gate's line, newline | t, OR>AND | +0.59 | +0.25 | +0.95 | +0.86 | +1.27 | +0.78 | +0.88 | +0.87 | +0.83 | +0.62 |
| last gate's line, newline | one threshold | 0.69 | 0.71 | 0.39 | 0.49 | 0.46 | 0.82 | 0.88 | 0.92 | 0.88 | 0.55 |
| last gate's line, newline | of the variance, AND>OR | 0.002 | 0.001 | 0.005 | 0.039 | 0.008 | 0.067 | 0.083 | 0.084 | 0.086 | 0.065 |
| last gate's line, newline | of the variance, OR>AND | 0.002 | 0.001 | 0.008 | 0.014 | 0.017 | 0.016 | 0.024 | 0.028 | 0.036 | 0.026 |
| last gate's line, newline | same as own | +0.02 | +0.00 | +0.04 | +0.31 | +0.23 | +0.53 | +0.64 | +0.57 | +0.53 | +0.31 |
| last prompt token | own gate, AND>OR | 0.40 | 0.33 | 0.31 | 0.31 | 0.26 | 0.55 | 0.42 | 0.33 | 0.39 | 0.89 |
| last prompt token | own gate, OR>AND | 0.46 | 0.17 | 0.38 | 0.36 | 0.47 | 0.68 | 0.58 | 0.50 | 0.53 | 0.91 |
| last prompt token | other gate, AND>OR | 0.61 | 0.53 | 0.59 | 0.30 | 0.47 | 0.50 | 0.50 | 0.41 | 0.35 | 0.15 |
| last prompt token | other gate, OR>AND | 0.56 | 0.26 | 0.40 | 0.29 | 0.30 | 0.35 | 0.39 | 0.39 | 0.39 | 0.26 |
| last prompt token | t, AND>OR | +0.66 | +1.63 | +0.91 | +0.09 | +1.11 | +0.47 | +0.55 | +0.39 | +0.32 | +0.09 |
| last prompt token | t, OR>AND | -0.06 | +0.12 | +0.44 | -0.12 | +0.99 | +0.77 | +0.72 | +0.60 | +0.60 | +0.75 |
| last prompt token | one threshold | 0.54 | 0.57 | 0.40 | 0.33 | 0.57 | 0.81 | 0.70 | 0.58 | 0.58 | 0.58 |
| last prompt token | of the variance, AND>OR | 0.003 | 0.003 | 0.006 | 0.063 | 0.076 | 0.108 | 0.186 | 0.145 | 0.114 | 0.190 |
| last prompt token | of the variance, OR>AND | 0.003 | 0.003 | 0.006 | 0.064 | 0.089 | 0.102 | 0.191 | 0.185 | 0.141 | 0.137 |
| last prompt token | same as own | +0.06 | +0.05 | +0.06 | +0.00 | +0.00 | +0.39 | +0.26 | +0.18 | +0.20 | +0.60 |

Layers at which both forms have 'own gate' above 0.9, and the layer where the smaller of the two is largest:

| token | first layer above 0.9 | layers above 0.9 | best layer | own gate, AND>OR | own gate, OR>AND | other gate, AND>OR | other gate, OR>AND | t, AND>OR | t, OR>AND | one threshold | same as own |
|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | none | 0 | 46 | 0.73 | 0.79 | 0.12 | 0.08 | -0.15 | +1.53 | 0.99 | +0.57 |
| middle gate's line, newline | 28 | 8 | 30 | 0.95 | 0.95 | 0.09 | 0.04 | -0.12 | +1.20 | 0.99 | +0.84 |
| token naming the middle gate in the last line | 28 | 20 | 35 | 0.94 | 0.96 | 0.05 | 0.07 | -0.21 | +1.11 | 0.98 | +0.79 |
| token naming c in the last line | 29 | 7 | 31 | 0.94 | 0.95 | 0.21 | 0.07 | +0.14 | +1.13 | 0.98 | +0.51 |
| last gate's line, newline | none | 0 | 31 | 0.89 | 0.95 | 0.08 | 0.22 | -0.18 | +0.87 | 0.84 | +0.64 |
| last prompt token | none | 0 | 47 | 0.89 | 0.91 | 0.15 | 0.26 | +0.09 | +0.75 | 0.58 | +0.60 |

Every layer around the onset:

| token | quantity | layer 23 | layer 24 | layer 25 | layer 26 | layer 27 | layer 28 | layer 29 | layer 30 | layer 31 | layer 32 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | one threshold | 0.84 | 0.85 | 0.86 | 0.96 | 0.98 | 0.99 | 0.99 | 0.99 | 0.99 | 0.99 |
| middle gate's line, second operand | smaller 'own gate' of the two forms | 0.43 | 0.50 | 0.55 | 0.55 | 0.59 | 0.54 | 0.50 | 0.49 | 0.51 | 0.52 |
| middle gate's line, second operand | same as own | +0.47 | +0.45 | +0.50 | +0.63 | +0.72 | +0.72 | +0.72 | +0.71 | +0.70 | +0.69 |
| middle gate's line, newline | one threshold | 0.80 | 0.83 | 0.83 | 0.89 | 0.94 | 0.99 | 0.99 | 0.99 | 0.99 | 0.98 |
| middle gate's line, newline | smaller 'own gate' of the two forms | 0.48 | 0.58 | 0.63 | 0.60 | 0.75 | 0.93 | 0.94 | 0.95 | 0.94 | 0.93 |
| middle gate's line, newline | same as own | +0.18 | +0.25 | +0.28 | +0.41 | +0.66 | +0.83 | +0.84 | +0.84 | +0.84 | +0.84 |
| token naming the middle gate in the last line | one threshold | 0.75 | 0.82 | 0.87 | 0.90 | 0.92 | 0.96 | 0.99 | 0.99 | 0.99 | 0.99 |
| token naming the middle gate in the last line | smaller 'own gate' of the two forms | 0.36 | 0.54 | 0.64 | 0.59 | 0.77 | 0.92 | 0.93 | 0.93 | 0.93 | 0.94 |
| token naming the middle gate in the last line | same as own | +0.27 | +0.37 | +0.47 | +0.47 | +0.60 | +0.79 | +0.84 | +0.84 | +0.83 | +0.83 |
| token naming c in the last line | one threshold | 0.58 | 0.78 | 0.82 | 0.77 | 0.78 | 0.91 | 0.94 | 0.96 | 0.98 | 0.99 |
| token naming c in the last line | smaller 'own gate' of the two forms | 0.56 | 0.60 | 0.64 | 0.73 | 0.69 | 0.85 | 0.91 | 0.92 | 0.94 | 0.93 |
| token naming c in the last line | same as own | +0.09 | +0.16 | +0.24 | +0.33 | +0.44 | +0.49 | +0.53 | +0.51 | +0.51 | +0.51 |
| last gate's line, newline | one threshold | 0.41 | 0.46 | 0.33 | 0.74 | 0.92 | 0.82 | 0.87 | 0.82 | 0.84 | 0.86 |
| last gate's line, newline | smaller 'own gate' of the two forms | 0.33 | 0.50 | 0.45 | 0.41 | 0.65 | 0.83 | 0.87 | 0.87 | 0.89 | 0.88 |
| last gate's line, newline | same as own | +0.21 | +0.23 | +0.22 | +0.26 | +0.44 | +0.53 | +0.62 | +0.62 | +0.64 | +0.64 |
| last prompt token | one threshold | 0.51 | 0.57 | 0.64 | 0.65 | 0.73 | 0.81 | 0.79 | 0.75 | 0.74 | 0.72 |
| last prompt token | smaller 'own gate' of the two forms | 0.18 | 0.26 | 0.35 | 0.36 | 0.40 | 0.55 | 0.53 | 0.47 | 0.47 | 0.45 |
| last prompt token | same as own | -0.06 | +0.00 | +0.06 | +0.05 | +0.17 | +0.39 | +0.38 | +0.30 | +0.31 | +0.30 |

Cosine between the same placement's own vectors at two tokens (is it one direction at both?):

| token | and token | layer 5 | layer 9 | layer 14 | layer 19 | layer 24 | layer 28 | layer 33 | layer 38 | layer 42 | layer 47 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| middle gate's line, second operand | middle gate's line, newline | +0.05 | +0.02 | +0.08 | +0.13 | +0.13 | +0.37 | +0.32 | +0.24 | +0.20 | +0.11 |
| middle gate's line, newline | token naming the middle gate in the last line | -0.01 | +0.01 | -0.01 | -0.04 | +0.25 | +0.61 | +0.55 | +0.39 | +0.33 | +0.19 |
| middle gate's line, second operand | token naming the middle gate in the last line | -0.01 | -0.00 | -0.00 | -0.14 | -0.08 | +0.29 | +0.24 | +0.21 | +0.19 | +0.15 |
| token naming the middle gate in the last line | last gate's line, newline | +0.03 | +0.01 | +0.05 | +0.03 | +0.01 | +0.25 | +0.18 | +0.13 | +0.11 | +0.09 |
| middle gate's line, newline | last gate's line, newline | -0.02 | -0.02 | -0.01 | -0.09 | -0.15 | +0.20 | +0.18 | +0.14 | +0.11 | +0.04 |

### Larger models: one direction for a gate's value, or one for each gate word

The state of a token is split, per form and placement, into the effect of each operand and of the pair (a, b). dA, dB and dP are the differences of these three terms between the form with AND and the form with OR in the middle. If the value were written along one direction m whatever the gate word, and the operands otherwise the same, dA and dB would be zero and dP = m/2. If an AND writes its value along m_AND and an OR along m_OR, then dA = dB = (m_AND − m_OR)/4 and dP = (m_AND + m_OR)/4, so VA = dP + (dA + dB)/2 is m_AND/2 and VO = dP − (dA + dB)/2 is m_OR/2. The directions are taken from the placements on another pair of input lines. 'own share' is the share of the variance over the four assignments, along the direction, that the gate's value accounts for in the form with that gate word (a value: 1; a count: 0.67). 'separation' is the projection of the both-operands-1 state minus that of the no-operand-1 state, in the form with the direction's own word and in the other form. Cosines are between a placement's own vector and the held-out sum: VA with VA and VO with VO say how well each direction repeats (the ceiling), VA with VO how alike the two are.

lm_depth2_classes_coder3b_q8.json (Qwen2.5-Coder-3B, 8-bit):

| token | layer | VA: own share (AND form) | t | separation, AND form | separation, OR form | VO: own share (OR form) | t | separation, OR form | separation, AND form | cosine VA with VA | VO with VO | VA with VO | dA with dB | lengths dA / dB / dP |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| newline of the middle gate's line | 19 | 0.61 | +0.50 | +3.0 | -0.8 | 0.58 | -0.10 | +0.3 | -4.0 | +0.46 | +0.60 | -0.36 | +0.56 | 2.0 / 2.1 / 1.3 |
| newline of the middle gate's line | 21 | 0.67 | +0.36 | +3.3 | -2.8 | 0.42 | +0.56 | +1.7 | -4.1 | +0.55 | +0.48 | -0.31 | +0.51 | 3.2 / 3.4 / 2.2 |
| newline of the middle gate's line | 23 | 0.65 | +0.34 | +5.8 | -1.5 | 0.36 | +0.97 | +1.0 | -6.2 | +0.53 | +0.51 | -0.28 | +0.49 | 4.0 / 4.4 / 2.8 |
| newline of the middle gate's line | 26 | 0.75 | +0.31 | +13.4 | +1.2 | 0.34 | +3.51 | +0.2 | -10.2 | +0.70 | +0.55 | -0.39 | +0.63 | 4.9 / 5.4 / 3.2 |
| newline of the middle gate's line | 30 | 0.82 | +0.27 | +14.0 | -0.1 | 0.10 | -0.06 | +5.7 | -6.4 | +0.66 | +0.48 | -0.43 | +0.63 | 5.4 / 6.4 / 4.0 |
| newline of the middle gate's line | 34 | 0.70 | +0.36 | +22.2 | -1.3 | 0.44 | +0.79 | -1.4 | -21.1 | +0.76 | +0.48 | -0.49 | +0.67 | 8.1 / 9.3 / 5.3 |
| token naming the middle gate in the last line | 19 | 0.41 | +0.70 | +1.6 | +0.2 | 0.26 | -0.26 | +0.4 | -1.1 | +0.44 | +0.46 | -0.32 | +0.51 | 0.8 / 0.8 / 0.6 |
| token naming the middle gate in the last line | 21 | 0.49 | +0.31 | +0.6 | -2.7 | 0.53 | +0.66 | +2.7 | -1.3 | +0.41 | +0.57 | -0.36 | +0.57 | 1.9 / 1.9 / 1.4 |
| token naming the middle gate in the last line | 23 | 0.63 | +0.38 | +3.3 | -2.0 | 0.61 | +0.76 | +2.7 | -2.2 | +0.55 | +0.48 | -0.34 | +0.57 | 2.6 / 2.7 / 1.9 |
| token naming the middle gate in the last line | 26 | 0.61 | +0.37 | +4.4 | -0.8 | 0.66 | +0.71 | +2.9 | -2.2 | +0.47 | +0.46 | -0.30 | +0.51 | 3.0 / 3.1 / 2.1 |
| token naming the middle gate in the last line | 30 | 0.63 | +0.38 | +5.6 | -1.0 | 0.57 | +0.65 | +2.5 | -3.7 | +0.51 | +0.45 | -0.36 | +0.52 | 3.4 / 3.5 / 2.2 |
| token naming the middle gate in the last line | 34 | 0.67 | +0.41 | +10.5 | +0.9 | 0.37 | -0.24 | -0.9 | -9.5 | +0.50 | +0.39 | -0.33 | +0.50 | 5.0 / 5.0 / 3.3 |

lm_depth2_classes_coder3b_q8_shots8.json (Qwen2.5-Coder-3B, 8-bit):

| token | layer | VA: own share (AND form) | t | separation, AND form | separation, OR form | VO: own share (OR form) | t | separation, OR form | separation, AND form | cosine VA with VA | VO with VO | VA with VO | dA with dB | lengths dA / dB / dP |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| newline of the middle gate's line | 19 | 0.43 | +36.61 | -0.0 | -2.3 | 0.64 | +1.56 | +0.8 | -1.7 | +0.53 | +0.55 | -0.07 | +0.47 | 1.8 / 1.7 / 1.4 |
| newline of the middle gate's line | 21 | 0.37 | +1.55 | -1.2 | -6.8 | 0.73 | +0.95 | +2.8 | -2.7 | +0.61 | +0.51 | -0.19 | +0.55 | 3.4 / 3.5 / 2.7 |
| newline of the middle gate's line | 23 | 0.54 | +0.28 | +3.6 | -5.3 | 0.76 | +0.81 | +4.0 | -5.5 | +0.59 | +0.58 | -0.34 | +0.60 | 4.8 / 4.9 / 3.3 |
| newline of the middle gate's line | 26 | 0.83 | +0.20 | +6.8 | -2.2 | 0.75 | +0.67 | +5.9 | -2.3 | +0.60 | +0.52 | -0.29 | +0.58 | 4.6 / 4.8 / 3.5 |
| newline of the middle gate's line | 30 | 0.81 | +0.23 | +9.1 | -2.0 | 0.61 | +0.63 | +4.8 | -4.4 | +0.68 | +0.52 | -0.34 | +0.62 | 5.0 / 5.1 / 3.6 |
| newline of the middle gate's line | 34 | 0.75 | +0.36 | +21.1 | +3.0 | 0.28 | +0.19 | -1.2 | -16.3 | +0.69 | +0.50 | -0.43 | +0.62 | 7.7 / 8.0 / 5.1 |
| token naming the middle gate in the last line | 19 | 0.54 | +0.29 | +0.8 | -0.1 | 0.52 | +0.35 | -0.6 | -1.5 | +0.42 | +0.38 | -0.09 | +0.40 | 0.8 / 0.8 / 0.8 |
| token naming the middle gate in the last line | 21 | 0.38 | +1.75 | -0.4 | -3.1 | 0.74 | +0.95 | +1.2 | -1.2 | +0.45 | +0.35 | -0.21 | +0.47 | 1.8 / 1.8 / 1.6 |
| token naming the middle gate in the last line | 23 | 0.67 | +0.43 | +3.9 | -0.8 | 0.60 | +0.94 | +0.6 | -3.6 | +0.50 | +0.43 | -0.29 | +0.52 | 2.6 / 2.7 / 2.1 |
| token naming the middle gate in the last line | 26 | 0.72 | +0.41 | +5.6 | +0.4 | 0.66 | +0.78 | +0.8 | -3.6 | +0.51 | +0.39 | -0.30 | +0.50 | 2.9 / 3.0 / 2.2 |
| token naming the middle gate in the last line | 30 | 0.74 | +0.41 | +5.4 | +0.5 | 0.63 | +0.63 | +1.3 | -2.7 | +0.49 | +0.34 | -0.24 | +0.45 | 3.1 / 3.1 / 2.4 |
| token naming the middle gate in the last line | 34 | 0.71 | +0.42 | +7.8 | +1.8 | 0.61 | +0.97 | +0.6 | -2.9 | +0.48 | +0.21 | -0.18 | +0.38 | 4.1 / 4.1 / 3.3 |

lm_depth2_classes_coder14b_q5.json (Qwen2.5-Coder-14B, 5-bit):

| token | layer | VA: own share (AND form) | t | separation, AND form | separation, OR form | VO: own share (OR form) | t | separation, OR form | separation, AND form | cosine VA with VA | VO with VO | VA with VO | dA with dB | lengths dA / dB / dP |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| newline of the middle gate's line | 26 | 0.70 | +0.41 | +20.8 | -3.4 | 0.64 | +0.50 | +12.6 | -11.9 | +0.65 | +0.63 | -0.34 | +0.58 | 11.1 / 11.8 / 8.2 |
| newline of the middle gate's line | 28 | 0.95 | +0.09 | +56.5 | +7.2 | 0.93 | +0.77 | +28.9 | +3.3 | +0.89 | +0.78 | +0.19 | +0.62 | 20.2 / 22.2 / 23.2 |
| newline of the middle gate's line | 30 | 0.97 | +0.03 | +56.9 | +9.2 | 0.98 | +0.90 | +31.1 | +12.1 | +0.89 | +0.77 | +0.31 | +0.60 | 21.3 / 22.3 / 26.2 |
| newline of the middle gate's line | 34 | 0.95 | +0.02 | +49.9 | +5.2 | 0.96 | +0.93 | +29.3 | +7.2 | +0.87 | +0.76 | +0.25 | +0.59 | 20.5 / 21.6 / 23.8 |
| newline of the middle gate's line | 40 | 0.89 | +0.04 | +51.9 | -11.5 | 0.84 | +0.79 | +38.7 | -8.5 | +0.85 | +0.75 | -0.00 | +0.63 | 28.1 / 27.6 / 25.3 |
| newline of the middle gate's line | 46 | 0.72 | +0.21 | +101.3 | -52.1 | 0.57 | +0.77 | +75.0 | -73.5 | +0.86 | +0.84 | -0.45 | +0.77 | 51.3 / 53.3 / 32.8 |
| token naming the middle gate in the last line | 26 | 0.74 | +0.36 | +18.2 | -1.7 | 0.59 | +0.52 | +9.7 | -10.5 | +0.66 | +0.62 | -0.32 | +0.56 | 9.1 / 10.2 / 6.5 |
| token naming the middle gate in the last line | 28 | 0.93 | +0.09 | +42.2 | +3.7 | 0.87 | +0.73 | +17.7 | -5.6 | +0.84 | +0.72 | +0.08 | +0.61 | 15.6 / 18.3 / 16.6 |
| token naming the middle gate in the last line | 30 | 0.96 | -0.04 | +49.4 | +6.6 | 0.96 | +0.87 | +26.2 | +7.5 | +0.86 | +0.78 | +0.28 | +0.61 | 18.7 / 21.2 / 23.3 |
| token naming the middle gate in the last line | 34 | 0.97 | -0.02 | +46.1 | +5.9 | 0.96 | +0.87 | +27.0 | +6.8 | +0.82 | +0.75 | +0.25 | +0.58 | 18.9 / 21.1 / 22.6 |
| token naming the middle gate in the last line | 40 | 0.97 | -0.02 | +42.7 | +2.9 | 0.97 | +0.89 | +27.4 | +4.3 | +0.75 | +0.69 | +0.19 | +0.52 | 21.1 / 23.0 / 23.5 |
| token naming the middle gate in the last line | 46 | 0.96 | +0.03 | +50.9 | -1.4 | 0.94 | +0.83 | +35.5 | +1.0 | +0.67 | +0.61 | +0.11 | +0.48 | 30.7 / 32.2 / 30.7 |

### Larger models: the middle gate's value at every token of the prompt

For each token and layer, the direction D is found on the placements whose middle gate reads another pair of input lines, and the states of the left-out placement are projected on it. 'separates' is the area under the curve of one threshold on that projection, over both gate words (0.5: nothing; a value gives 1; a count of the operands written the same way under both gate words has no direction D, and along its own direction one threshold reaches 0.88 at most, 14 of the 16 comparisons between an assignment with the gate at 1 and one with it at 0, ties counted half). 'own' is the share of the projection's variance over the four operand assignments that the form's own gate value accounts for (a count gives 0.67, a value 1), averaged over the two forms. 'hidden' is that share in the prompts where the last gate hides the middle gate, where the answer does not depend on the operands and cannot stand in for the gate's value. 'AND', 'OR': the own share along the direction of the value under that gate word (VA, VO), in the form with that word in the middle. Tokens before the gate word cannot depend on it, so nothing can be found there.

lm_depth2_tokens_coder14b_q5.json: Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf; 192 prompts; layers 22 to 46 saved; the six tokens that lm_depth2.py also saved differ from its file by at most 0.0000; the logit differences by at most 0.0000.

| token | layer 26: separates / own / hidden / AND / OR | layer 28: separates / own / hidden / AND / OR | layer 30: separates / own / hidden / AND / OR | layer 36: separates / own / hidden / AND / OR | layer 46: separates / own / hidden / AND / OR |
|---|---|---|---|---|---|
| value of a (its input line) | – | – | – | – | – |
| newline after a | – | – | – | – | – |
| value of b (its input line) | – | – | – | – | – |
| newline after b | – | – | – | – | – |
| value of c (its input line) | – | – | – | – | – |
| newline after c | – | – | – | – | – |
| middle line: `var` | – | – | – | – | – |
| middle line: its number | – | – | – | – | – |
| middle line: `:` | – | – | – | – | – |
| middle line: gate word | 0.84 / 0.65 / 0.78 / 0.67 / 0.77 | 0.81 / 0.61 / 0.78 / 0.72 / 0.71 | 0.80 / 0.56 / 0.73 / 0.75 / 0.66 | 0.73 / 0.46 / 0.49 / 0.82 / 0.46 | 0.72 / 0.50 / 0.68 / 0.84 / 0.61 |
| middle line: `,` | 0.80 / 0.63 / 0.73 / 0.53 / 0.82 | 0.76 / 0.60 / 0.73 / 0.56 / 0.83 | 0.78 / 0.61 / 0.74 / 0.64 / 0.87 | 0.67 / 0.60 / 0.76 / 0.70 / 0.74 | 0.51 / 0.52 / 0.43 / 0.66 / 0.21 |
| middle line: ` var` of a | 0.79 / 0.47 / 0.72 / 0.71 / 0.60 | 0.77 / 0.48 / 0.67 / 0.80 / 0.58 | 0.78 / 0.42 / 0.61 / 0.83 / 0.40 | 0.60 / 0.62 / 0.74 / 0.82 / 0.56 | 0.59 / 0.65 / 0.58 / 0.80 / 0.48 |
| middle line: number of a | 0.86 / 0.45 / 0.53 / 0.43 / 0.52 | 0.83 / 0.40 / 0.49 / 0.43 / 0.46 | 0.82 / 0.37 / 0.47 / 0.46 / 0.47 | 0.79 / 0.36 / 0.42 / 0.54 / 0.40 | 0.78 / 0.48 / 0.61 / 0.58 / 0.41 |
| middle line: `,` | 0.81 / 0.58 / 0.71 / 0.66 / 0.62 | 0.87 / 0.61 / 0.70 / 0.48 / 0.48 | 0.88 / 0.61 / 0.70 / 0.54 / 0.42 | 0.86 / 0.55 / 0.71 / 0.71 / 0.38 | 0.80 / 0.44 / 0.56 / 0.81 / 0.26 |
| middle line: ` var` of b | 0.55 / 0.39 / 0.21 / 0.33 / 0.28 | 0.62 / 0.42 / 0.25 / 0.44 / 0.34 | 0.70 / 0.45 / 0.30 / 0.44 / 0.43 | 0.79 / 0.49 / 0.45 / 0.52 / 0.33 | 0.65 / 0.49 / 0.40 / 0.52 / 0.17 |
| middle line: number of b | 0.96 / 0.58 / 0.63 / 0.49 / 0.61 | 0.99 / 0.66 / 0.67 / 0.65 / 0.73 | 0.99 / 0.64 / 0.62 / 0.73 / 0.75 | 0.98 / 0.63 / 0.66 / 0.79 / 0.86 | 0.99 / 0.76 / 0.84 / 0.83 / 0.83 |
| middle line: newline | 0.89 / 0.66 / 0.77 / 0.70 / 0.64 | 0.99 / 0.95 / 0.96 / 0.95 / 0.93 | 0.99 / 0.95 / 0.96 / 0.97 / 0.98 | 0.97 / 0.90 / 0.90 / 0.94 / 0.94 | 0.96 / 0.87 / 0.89 / 0.72 / 0.57 |
| last line: `var` | 0.74 / 0.36 / 0.44 / 0.49 / 0.41 | 0.98 / 0.83 / 0.87 / 0.84 / 0.56 | 0.98 / 0.88 / 0.88 / 0.86 / 0.67 | 0.94 / 0.78 / 0.86 / 0.86 / 0.61 | 0.93 / 0.67 / 0.77 / 0.87 / 0.38 |
| last line: its number | 0.66 / 0.34 / 0.46 / 0.55 / 0.31 | 0.95 / 0.69 / 0.76 / 0.79 / 0.53 | 0.98 / 0.93 / 0.92 / 0.91 / 0.84 | 0.96 / 0.95 / 0.95 / 0.94 / 0.92 | 0.94 / 0.92 / 0.95 / 0.93 / 0.88 |
| last line: `:` | 0.79 / 0.41 / 0.74 / 0.71 / 0.52 | 0.97 / 0.88 / 0.91 / 0.87 / 0.82 | 0.97 / 0.93 / 0.94 / 0.93 / 0.85 | 0.97 / 0.94 / 0.95 / 0.93 / 0.89 | 0.94 / 0.92 / 0.94 / 0.90 / 0.92 |
| last line: gate word | 0.76 / 0.43 / 0.60 / 0.64 / 0.76 | 0.87 / 0.60 / 0.83 / 0.85 / 0.78 | 0.92 / 0.66 / 0.86 / 0.87 / 0.79 | 0.97 / 0.80 / 0.92 / 0.91 / 0.85 | 0.99 / 0.83 / 0.92 / 0.89 / 0.88 |
| last line: `,` | 0.72 / 0.32 / 0.33 / 0.61 / 0.51 | 0.81 / 0.45 / 0.71 / 0.83 / 0.64 | 0.87 / 0.55 / 0.74 / 0.86 / 0.65 | 0.93 / 0.74 / 0.88 / 0.91 / 0.75 | 0.93 / 0.75 / 0.84 / 0.91 / 0.74 |
| last line: ` var` of the middle gate | 0.73 / 0.50 / 0.39 / 0.74 / 0.31 | 0.86 / 0.70 / 0.74 / 0.86 / 0.58 | 0.93 / 0.86 / 0.88 / 0.90 / 0.78 | 0.95 / 0.88 / 0.90 / 0.93 / 0.66 | 0.92 / 0.80 / 0.84 / 0.90 / 0.64 |
| last line: number of the middle gate | 0.90 / 0.65 / 0.77 / 0.74 / 0.59 | 0.96 / 0.93 / 0.94 / 0.93 / 0.87 | 0.99 / 0.94 / 0.93 / 0.96 / 0.96 | 0.98 / 0.94 / 0.95 / 0.97 / 0.97 | 0.99 / 0.92 / 0.95 / 0.96 / 0.94 |
| last line: ` var` of c | 0.77 / 0.58 / 0.70 / 0.81 / 0.54 | 0.91 / 0.70 / 0.73 / 0.91 / 0.43 | 0.94 / 0.72 / 0.71 / 0.93 / 0.38 | 0.97 / 0.85 / 0.88 / 0.95 / 0.69 | 0.91 / 0.67 / 0.69 / 0.94 / 0.64 |
| last line: number of c | 0.77 / 0.79 / 0.79 / 0.55 / 0.85 | 0.91 / 0.86 / 0.93 / 0.80 / 0.92 | 0.96 / 0.92 / 0.96 / 0.85 / 0.94 | 0.99 / 0.92 / 0.97 / 0.93 / 0.91 | 0.90 / 0.71 / 0.75 / 0.92 / 0.86 |
| last line: `,` between the operands | 0.81 / 0.57 / 0.77 / 0.71 / 0.77 | 0.87 / 0.75 / 0.91 / 0.90 / 0.85 | 0.87 / 0.83 / 0.93 / 0.93 / 0.85 | 0.95 / 0.86 / 0.90 / 0.96 / 0.90 | 0.95 / 0.88 / 0.90 / 0.96 / 0.86 |
| last line: newline | 0.74 / 0.46 / 0.73 / 0.67 / 0.79 | 0.82 / 0.83 / 0.83 / 0.85 / 0.78 | 0.82 / 0.90 / 0.89 / 0.91 / 0.82 | 0.93 / 0.87 / 0.82 / 0.91 / 0.82 | 0.84 / 0.63 / 0.55 / 0.75 / 0.33 |
| `answer` | 0.61 / 0.45 / 0.42 / 0.37 / 0.51 | 0.79 / 0.56 / 0.50 / 0.85 / 0.50 | 0.82 / 0.61 / 0.51 / 0.88 / 0.51 | 0.69 / 0.84 / 0.63 / 0.90 / 0.47 | 0.61 / 0.82 / 0.54 / 0.85 / 0.44 |
| `:` of answer | 0.72 / 0.59 / 0.89 / 0.64 / 0.91 | 0.58 / 0.88 / 0.77 / 0.89 / 0.49 | 0.77 / 0.93 / 0.67 / 0.95 / 0.70 | 0.74 / 0.94 / 0.77 / 0.94 / 0.81 | 0.57 / 0.94 / 0.69 / 0.90 / 0.91 |
| last token (the answer is read here) | 0.65 / 0.44 / 0.33 / 0.37 / 0.51 | 0.81 / 0.62 / 0.43 / 0.63 / 0.60 | 0.75 / 0.54 / 0.36 / 0.54 / 0.55 | 0.61 / 0.44 / 0.29 / 0.27 / 0.44 | 0.59 / 0.86 / 0.31 / 0.71 / 0.58 |

Largest 'separates' over all saved layers: middle line: gate word 0.84 (layer 26); middle line: `,` 0.80 (layer 25); middle line: ` var` of a 0.79 (layer 26); middle line: number of a 0.88 (layer 27); middle line: `,` 0.88 (layer 29); middle line: ` var` of b 0.81 (layer 35); middle line: number of b 0.99 (layer 28); middle line: newline 0.99 (layer 28); last line: `var` 0.99 (layer 29); last line: its number 1.00 (layer 29); last line: `:` 0.98 (layer 29); last line: gate word 0.99 (layer 46); last line: `,` 0.94 (layer 43); last line: ` var` of the middle gate 0.97 (layer 33); last line: number of the middle gate 0.99 (layer 44); last line: ` var` of c 0.98 (layer 33); last line: number of c 0.99 (layer 39); last line: `,` between the operands 0.96 (layer 33); last line: newline 0.93 (layer 36); `answer` 0.82 (layer 30); `:` of answer 0.84 (layer 23); last token (the answer is read here) 0.81 (layer 28).

What 'separates' depends on (lm_depth2_tokens.py --do sep; its first number reproduces the table above to 0e+00). The projections are centred within each placement before the area under the curve is taken, with both forms pooled. Each cell: centred within each placement (as above) / nothing subtracted, one threshold for all 192 prompts / centred within each placement and form, so that an offset between the two gate words cannot help.

| token, along D | layer 26 | layer 28 | layer 30 | layer 34 | layer 36 | layer 40 | layer 46 |
|---|---|---|---|---|---|---|---|
| middle line: number of b | 0.96 / 0.93 / 0.83 | 0.99 / 0.98 / 0.89 | 0.99 / 0.98 / 0.88 | 0.99 / 0.99 / 0.89 | 0.98 / 0.97 / 0.88 | 0.97 / 0.97 / 0.87 | 0.99 / 0.79 / 0.91 |
| middle line: newline | 0.89 / 0.86 / 0.84 | 0.99 / 0.99 / 0.97 | 0.99 / 0.99 / 0.98 | 0.98 / 0.98 / 0.96 | 0.97 / 0.97 / 0.94 | 0.96 / 0.94 / 0.92 | 0.96 / 0.67 / 0.90 |
| last line: number of the middle gate | 0.90 / 0.87 / 0.84 | 0.96 / 0.96 / 0.92 | 0.99 / 0.99 / 0.96 | 0.99 / 0.98 / 0.98 | 0.98 / 0.97 / 0.98 | 0.99 / 0.97 / 0.97 | 0.99 / 0.93 / 0.98 |
| last line: number of c | 0.77 / 0.76 / 0.61 | 0.91 / 0.88 / 0.78 | 0.96 / 0.94 / 0.85 | 0.98 / 0.96 / 0.89 | 0.99 / 0.95 / 0.89 | 0.99 / 0.83 / 0.92 | 0.90 / 0.60 / 0.84 |
| last line: newline | 0.74 / 0.73 / 0.59 | 0.82 / 0.83 / 0.75 | 0.82 / 0.81 / 0.78 | 0.89 / 0.82 / 0.78 | 0.93 / 0.90 / 0.84 | 0.89 / 0.82 / 0.85 | 0.84 / 0.63 / 0.77 |
| `answer` | 0.61 / 0.55 / 0.52 | 0.79 / 0.71 / 0.65 | 0.82 / 0.81 / 0.68 | 0.71 / 0.68 / 0.70 | 0.69 / 0.62 / 0.70 | 0.66 / 0.60 / 0.71 | 0.61 / 0.56 / 0.72 |
| `:` of answer | 0.72 / 0.70 / 0.59 | 0.58 / 0.57 / 0.74 | 0.77 / 0.78 / 0.75 | 0.76 / 0.75 / 0.74 | 0.74 / 0.75 / 0.75 | 0.68 / 0.68 / 0.75 | 0.57 / 0.57 / 0.72 |
| last token (the answer is read here) | 0.65 / 0.62 / 0.66 | 0.81 / 0.74 / 0.79 | 0.75 / 0.70 / 0.75 | 0.67 / 0.62 / 0.69 | 0.61 / 0.58 / 0.67 | 0.58 / 0.57 / 0.66 | 0.59 / 0.60 / 0.73 |

The same split by whether the last gate lets the middle gate through (open, 96 prompts) or hides it (hidden, 96 prompts), along D and along Dh, the direction built in the same way from the hidden prompts only. Each cell: all prompts / open / hidden, centred within each placement; in brackets the hidden prompts with nothing subtracted.

| token | layer 28 | layer 30 | layer 31 | layer 32 | layer 33 | layer 34 | layer 35 | layer 36 | layer 40 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|
| middle line: newline, along D | 0.99 / 0.99 / 1.00 (1.00) | 0.99 / 0.99 / 0.99 (0.99) | 0.99 / 0.99 / 0.99 (0.99) | 0.98 / 0.99 / 0.98 (0.98) | 0.99 / 0.99 / 0.99 (0.98) | 0.98 / 0.99 / 0.98 (0.98) | 0.98 / 0.98 / 0.98 (0.97) | 0.97 / 0.98 / 0.97 (0.96) | 0.96 / 0.98 / 0.95 (0.93) | 0.96 / 0.96 / 0.97 (0.70) |
| middle line: newline, along Dh | 0.99 / 0.99 / 1.00 (1.00) | 0.99 / 0.99 / 1.00 (1.00) | 0.99 / 0.99 / 1.00 (1.00) | 0.98 / 0.98 / 1.00 (1.00) | 0.98 / 0.98 / 1.00 (1.00) | 0.98 / 0.98 / 1.00 (1.00) | 0.97 / 0.96 / 1.00 (0.99) | 0.97 / 0.96 / 0.99 (0.97) | 0.93 / 0.91 / 0.94 (0.94) | 0.80 / 0.79 / 0.85 (0.66) |
| last line: number of the middle gate, along D | 0.96 / 0.96 / 0.96 (0.95) | 0.99 / 0.99 / 0.98 (0.98) | 0.99 / 0.99 / 0.98 (0.98) | 0.99 / 0.99 / 0.98 (0.98) | 0.99 / 0.99 / 0.98 (0.98) | 0.99 / 0.99 / 0.99 (0.96) | 0.98 / 0.99 / 0.98 (0.95) | 0.98 / 0.99 / 0.98 (0.96) | 0.99 / 0.99 / 0.98 (0.94) | 0.99 / 1.00 / 0.99 (0.93) |
| last line: number of the middle gate, along Dh | 0.95 / 0.95 / 0.95 (0.94) | 0.98 / 0.99 / 0.97 (0.96) | 0.98 / 0.99 / 0.97 (0.97) | 0.98 / 0.99 / 0.98 (0.97) | 0.98 / 0.98 / 0.98 (0.96) | 0.98 / 0.98 / 0.99 (0.95) | 0.98 / 0.98 / 0.98 (0.93) | 0.98 / 0.97 / 0.99 (0.94) | 0.98 / 0.98 / 0.99 (0.93) | 0.99 / 0.99 / 1.00 (0.93) |
| `answer`, along D | 0.79 / 0.84 / 0.68 (0.66) | 0.82 / 0.87 / 0.72 (0.70) | 0.77 / 0.92 / 0.45 (0.48) | 0.74 / 0.92 / 0.40 (0.42) | 0.74 / 0.93 / 0.37 (0.43) | 0.71 / 0.95 / 0.34 (0.36) | 0.70 / 0.95 / 0.33 (0.36) | 0.69 / 0.96 / 0.33 (0.36) | 0.66 / 0.97 / 0.35 (0.40) | 0.61 / 0.99 / 0.36 (0.41) |
| `answer`, along Dh | 0.46 / 0.39 / 0.54 (0.55) | 0.54 / 0.52 / 0.58 (0.58) | 0.55 / 0.73 / 0.42 (0.49) | 0.58 / 0.81 / 0.40 (0.46) | 0.63 / 0.86 / 0.42 (0.50) | 0.66 / 0.88 / 0.43 (0.50) | 0.68 / 0.84 / 0.50 (0.55) | 0.72 / 0.87 / 0.50 (0.55) | 0.72 / 0.91 / 0.42 (0.49) | 0.73 / 0.87 / 0.55 (0.54) |
| `:` of answer, along D | 0.58 / 0.99 / 0.36 (0.38) | 0.77 / 0.98 / 0.37 (0.40) | 0.78 / 0.99 / 0.39 (0.44) | 0.76 / 0.99 / 0.37 (0.38) | 0.78 / 0.99 / 0.37 (0.38) | 0.76 / 1.00 / 0.34 (0.34) | 0.74 / 1.00 / 0.32 (0.31) | 0.74 / 1.00 / 0.34 (0.34) | 0.68 / 1.00 / 0.31 (0.31) | 0.57 / 1.00 / 0.23 (0.27) |
| `:` of answer, along Dh | 0.49 / 0.18 / 0.78 (0.74) | 0.86 / 0.82 / 0.89 (0.84) | 0.92 / 0.93 / 0.95 (0.92) | 0.92 / 0.91 / 1.00 (0.99) | 0.93 / 0.91 / 1.00 (1.00) | 0.90 / 0.83 / 1.00 (1.00) | 0.88 / 0.75 / 1.00 (1.00) | 0.77 / 0.55 / 0.94 (0.94) | 0.71 / 0.39 / 0.94 (0.95) | 0.61 / 0.12 / 0.95 (0.89) |
| last token (the answer is read here), along D | 0.81 / 0.93 / 0.64 (0.62) | 0.75 / 0.88 / 0.59 (0.59) | 0.74 / 0.89 / 0.58 (0.57) | 0.72 / 0.87 / 0.56 (0.56) | 0.70 / 0.85 / 0.55 (0.55) | 0.67 / 0.80 / 0.54 (0.55) | 0.65 / 0.79 / 0.52 (0.52) | 0.61 / 0.75 / 0.50 (0.50) | 0.58 / 0.77 / 0.43 (0.46) | 0.59 / 1.00 / 0.29 (0.27) |
| last token (the answer is read here), along Dh | 0.42 / 0.25 / 0.56 (0.56) | 0.39 / 0.24 / 0.53 (0.53) | 0.39 / 0.25 / 0.53 (0.53) | 0.38 / 0.24 / 0.52 (0.52) | 0.37 / 0.22 / 0.51 (0.52) | 0.36 / 0.22 / 0.49 (0.51) | 0.36 / 0.23 / 0.48 (0.50) | 0.36 / 0.25 / 0.48 (0.50) | 0.36 / 0.25 / 0.47 (0.49) | 0.38 / 0.35 / 0.42 (0.45) |

At the `:` of answer: the share of the variance over the four operand assignments that the gate's own value accounts for in the hidden cells, along Dh (1 for a value, 0.67 for a count), and the cosines between the summed directions (O: the direction of the output, as in the table of the last gate).

|  | layer 28 | layer 30 | layer 31 | layer 32 | layer 33 | layer 34 | layer 35 | layer 36 | layer 40 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|
| share in the hidden cells along Dh, AND>OR | 0.54 | 0.93 | 0.96 | 0.93 | 0.95 | 0.95 | 0.93 | 0.86 | 0.87 | 0.78 |
| share in the hidden cells along Dh, OR>AND | 0.05 | 0.08 | 0.55 | 0.92 | 0.97 | 0.96 | 0.95 | 0.89 | 0.94 | 0.97 |
| cosine of D with O | -0.08 | +0.15 | +0.34 | +0.48 | +0.50 | +0.54 | +0.59 | +0.62 | +0.77 | +0.91 |
| cosine of Dh with O | -0.51 | -0.39 | -0.22 | -0.23 | -0.26 | -0.30 | -0.29 | -0.34 | -0.30 | -0.22 |
| cosine of D with Dh | +0.59 | +0.71 | +0.72 | +0.58 | +0.52 | +0.45 | +0.41 | +0.33 | +0.21 | +0.04 |

Cosine of Dh at the `:` of answer with the direction of the middle gate's value on its own tokens, same layer (summed over all placements):

|  | layer 28 | layer 30 | layer 31 | layer 32 | layer 33 | layer 34 | layer 35 | layer 36 | layer 40 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|
| D at the newline of the middle gate's line | -0.01 | -0.03 | +0.04 | +0.03 | +0.05 | +0.03 | +0.03 | +0.04 | +0.03 | +0.05 |
| D at the token naming the gate in the last line | +0.03 | -0.03 | +0.06 | +0.04 | +0.07 | +0.04 | +0.04 | +0.06 | +0.05 | +0.03 |
| Dh at the newline of the middle gate's line | +0.13 | +0.06 | +0.11 | +0.07 | +0.08 | +0.06 | +0.05 | +0.05 | +0.03 | +0.04 |
| Dh at the token naming the gate in the last line | +0.14 | +0.05 | +0.09 | +0.08 | +0.10 | +0.06 | +0.06 | +0.08 | +0.06 | +0.05 |

Largest area under the curve among the hidden prompts over all saved layers, at the two answer tokens other than the `:`: `answer` along D 0.72 (layer 30); `answer` along Dh 0.62 (layer 25); last token (the answer is read here) along D 0.64 (layer 28); last token (the answer is read here) along Dh 0.57 (layer 22). (At the `:` along D the hidden prompts reach 0.99, 0.93, 0.98 at layers 25 to 27, where the projections are a tenth as long as later and what separates is mostly an offset between the two forms: centred within each form the area over all prompts is 0.68, 0.59, 0.71.)

The gap between the gate's two values along D within each form, on the placements the direction was built from. The direction edit (lm_depth2_dir.py) moves the coordinate by the mean of the two, its 'step'; the last two numbers say how far that takes a prompt towards its form's other value. Each cell: gap with an AND in the middle / gap with an OR / step / step over the AND gap / step over the OR gap.

| token | layer 26 | layer 28 | layer 30 | layer 36 | layer 46 |
|---|---|---|---|---|---|
| middle line: number of b | 12.9 / 8.0 / 10.4 / 0.81 / 1.31 | 29.7 / 18.3 / 24.0 / 0.81 / 1.31 | 32.0 / 17.9 / 25.0 / 0.78 / 1.39 | 29.2 / 15.2 / 22.2 / 0.76 / 1.46 | 38.1 / 31.2 / 34.7 / 0.91 / 1.11 |
| middle line: newline | 9.1 / 8.3 / 8.7 / 0.95 / 1.05 | 48.1 / 22.6 / 35.4 / 0.73 / 1.57 | 51.9 / 26.0 / 38.9 / 0.75 / 1.50 | 41.0 / 20.4 / 30.7 / 0.75 / 1.51 | 42.1 / 25.0 / 33.5 / 0.80 / 1.34 |
| last line: number of the middle gate | 8.5 / 6.9 / 7.7 / 0.91 / 1.12 | 34.3 / 13.4 / 23.8 / 0.70 / 1.78 | 46.5 / 20.1 / 33.3 / 0.72 / 1.66 | 40.0 / 19.2 / 29.6 / 0.74 / 1.54 | 47.2 / 24.9 / 36.0 / 0.76 / 1.45 |

Mean projection on D relative to the placement's mean, by form and value of the gate (AND at 0 / AND at 1 / OR at 0 / OR at 1):

| token | layer 26 | layer 28 | layer 30 | layer 36 | layer 46 |
|---|---|---|---|---|---|
| middle line: number of b | -10 / +2 / +1 / +9 | -20 / +8 / -0 / +17 | -20 / +9 / +1 / +17 | -19 / +7 / +2 / +15 | -20 / +12 / -8 / +19 |
| middle line: newline | -15 / -7 / +8 / +15 | -32 / +14 / +4 / +26 | -37 / +13 / +6 / +31 | -32 / +8 / +7 / +27 | -33 / +9 / +5 / +28 |
| last line: number of the middle gate | -12 / -4 / +6 / +11 | -25 / +8 / +7 / +20 | -32 / +13 / +6 / +25 | -29 / +9 / +6 / +24 | -31 / +12 / +4 / +26 |

### Larger models: where the last gate's value is formed

The same construction for the output, out = G2(mid, c): the four cells are those of (mid, c), the direction is the pair term of the form whose last gate is AND minus that of the form whose last gate is OR, summed over the placements on another pair of input lines. Each cell gives: the area under the curve of one threshold on the projection, over both forms / the share of the projection's variance over the four cells that the last gate's value accounts for, in the form with OR last and in the form with AND last (1 for a stored value; 0.67 if the token holds mid + c on that direction). The first three rows are controls: tokens that cannot know both operands of the last gate.

lm_depth2_tokens_coder14b_q5.json: Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf; 192 prompts.

| token | layer 24 | layer 26 | layer 28 | layer 30 | layer 32 | layer 34 | layer 36 | layer 40 | layer 44 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|
| middle line: newline (cannot know the last gate) | 0.74 / 0.45 / 0.58 | 0.62 / 0.04 / 0.18 | 0.60 / 0.03 / 0.23 | 0.65 / 0.06 / 0.13 | 0.63 / 0.07 / 0.10 | 0.62 / 0.07 / 0.07 | 0.57 / 0.05 / 0.08 | 0.52 / 0.10 / 0.07 | 0.43 / 0.32 / 0.04 | 0.47 / 0.50 / 0.06 |
| last line: gate word (cannot know its operands) | 0.67 / 0.22 / 0.13 | 0.71 / 0.43 / 0.01 | 0.66 / 0.04 / 0.02 | 0.65 / 0.02 / 0.01 | 0.55 / 0.01 / 0.02 | 0.48 / 0.02 / 0.04 | 0.45 / 0.06 / 0.07 | 0.47 / 0.06 / 0.09 | 0.48 / 0.07 / 0.10 | 0.49 / 0.09 / 0.11 |
| last line: first operand (cannot know the second) | 0.76 / 0.71 / 0.62 | 0.68 / 0.46 / 0.32 | 0.61 / 0.07 / 0.13 | 0.67 / 0.15 / 0.22 | 0.69 / 0.14 / 0.24 | 0.64 / 0.07 / 0.10 | 0.65 / 0.07 / 0.10 | 0.57 / 0.05 / 0.05 | 0.54 / 0.07 / 0.04 | 0.51 / 0.09 / 0.14 |
| last line: second operand | 0.76 / 0.82 / 0.72 | 0.77 / 0.73 / 0.13 | 0.81 / 0.46 / 0.23 | 0.93 / 0.45 / 0.40 | 0.91 / 0.35 / 0.45 | 0.92 / 0.25 / 0.50 | 0.86 / 0.18 / 0.53 | 0.79 / 0.17 / 0.49 | 0.74 / 0.11 / 0.54 | 0.68 / 0.08 / 0.54 |
| last line: newline | 0.62 / 0.69 / 0.90 | 0.91 / 0.90 / 0.72 | 0.98 / 0.78 / 0.44 | 0.98 / 0.75 / 0.46 | 0.97 / 0.76 / 0.48 | 0.95 / 0.69 / 0.46 | 0.96 / 0.70 / 0.50 | 0.86 / 0.61 / 0.53 | 0.77 / 0.59 / 0.52 | 0.68 / 0.49 / 0.47 |
| `answer` | 0.53 / 0.17 / 0.22 | 0.36 / 0.19 / 0.24 | 0.86 / 0.62 / 0.65 | 0.96 / 0.79 / 0.72 | 1.00 / 0.93 / 0.66 | 1.00 / 0.95 / 0.63 | 0.99 / 0.96 / 0.64 | 0.98 / 0.97 / 0.65 | 0.99 / 0.98 / 0.67 | 0.98 / 0.98 / 0.67 |
| `:` of answer | 0.85 / 0.70 / 0.65 | 0.89 / 0.98 / 0.66 | 0.96 / 0.92 / 0.66 | 0.97 / 0.85 / 0.60 | 1.00 / 0.98 / 0.75 | 1.00 / 0.98 / 0.84 | 1.00 / 0.99 / 0.91 | 1.00 / 1.00 / 0.93 | 1.00 / 1.00 / 0.95 | 1.00 / 1.00 / 0.97 |
| last token (the answer is read here) | 0.65 / 0.38 / 0.35 | 0.68 / 0.37 / 0.40 | 0.64 / 0.25 / 0.37 | 0.64 / 0.28 / 0.41 | 0.63 / 0.30 / 0.43 | 0.64 / 0.35 / 0.46 | 0.69 / 0.36 / 0.49 | 0.78 / 0.54 / 0.57 | 0.85 / 0.84 / 0.72 | 1.00 / 0.99 / 0.93 |

The table shows every second layer. Largest area under the curve of each control token over all saved layers (22 to 46): middle line: newline (cannot know the last gate) 0.74 (layer 24; 0.74 from layer 24 on); last line: gate word (cannot know its operands) 0.71 (layer 26; 0.71 from layer 24 on); last line: first operand (cannot know the second) 0.81 (layer 23; 0.76 from layer 24 on).

Cosine between a placement's held-out direction and its own vector (do the placements agree on a direction):

| token | layer 24 | layer 26 | layer 28 | layer 30 | layer 32 | layer 34 | layer 36 | layer 40 | layer 44 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|
| middle line: newline (cannot know the last gate) | +0.73 | +0.67 | +0.65 | +0.63 | +0.62 | +0.64 | +0.65 | +0.61 | +0.58 | +0.50 |
| last line: gate word (cannot know its operands) | +0.76 | +0.79 | +0.77 | +0.76 | +0.75 | +0.70 | +0.69 | +0.66 | +0.64 | +0.62 |
| last line: first operand (cannot know the second) | +0.56 | +0.46 | +0.49 | +0.45 | +0.44 | +0.44 | +0.42 | +0.42 | +0.41 | +0.39 |
| last line: second operand | +0.51 | +0.53 | +0.56 | +0.57 | +0.56 | +0.58 | +0.57 | +0.55 | +0.54 | +0.52 |
| last line: newline | +0.63 | +0.64 | +0.69 | +0.73 | +0.73 | +0.71 | +0.69 | +0.66 | +0.67 | +0.62 |
| `answer` | +0.74 | +0.65 | +0.65 | +0.69 | +0.76 | +0.84 | +0.86 | +0.88 | +0.89 | +0.86 |
| `:` of answer | +0.82 | +0.77 | +0.75 | +0.78 | +0.85 | +0.87 | +0.92 | +0.95 | +0.97 | +0.97 |
| last token (the answer is read here) | +0.83 | +0.80 | +0.74 | +0.71 | +0.65 | +0.56 | +0.51 | +0.54 | +0.62 | +0.78 |

### Larger models: how the read-off directions lie to each other

O is the direction of the last gate's value (the output), D that of the middle gate's value; here each is the sum of its per-placement vectors over all 12 placements, normalised. 'Agreement' says how well a direction is determined: the cosine between its sum over the placements on one pair of input lines and its sum over the other placements, averaged over the three pairs of lines. The last row is the cosine between the pair term of (mid, c) with an AND as the last gate and with an OR: −1 if both gate words write the output along one direction (the pair term has opposite signs under the two words), 0 if they use unrelated directions.

lm_depth2_tokens_coder14b_q5.json:

|  | layer 28 | layer 30 | layer 32 | layer 34 | layer 36 | layer 38 | layer 40 | layer 44 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|
| agreement of O at the `:` of answer | +0.83 | +0.83 | +0.89 | +0.90 | +0.94 | +0.96 | +0.97 | +0.98 | +0.98 |
| agreement of O at `answer` | +0.73 | +0.76 | +0.82 | +0.88 | +0.90 | +0.90 | +0.91 | +0.92 | +0.91 |
| agreement of O at the last token | +0.83 | +0.82 | +0.78 | +0.72 | +0.66 | +0.64 | +0.69 | +0.75 | +0.87 |
| agreement of O at the newline of the last gate's line | +0.75 | +0.79 | +0.79 | +0.78 | +0.76 | +0.74 | +0.73 | +0.75 | +0.70 |
| agreement of D at the newline of the middle gate's line | +0.87 | +0.87 | +0.87 | +0.86 | +0.84 | +0.81 | +0.80 | +0.77 | +0.74 |
| agreement of D at the token naming the middle gate in the last line | +0.87 | +0.91 | +0.90 | +0.89 | +0.88 | +0.87 | +0.86 | +0.84 | +0.80 |
| O at the `:` of answer against D at the newline of the middle gate's line, same layer | +0.40 | +0.28 | +0.14 | +0.10 | +0.06 | +0.05 | +0.05 | +0.05 | +0.06 |
| O at the `:` of answer against D at the token naming the middle gate in the last line, same layer | +0.38 | +0.29 | +0.16 | +0.12 | +0.06 | +0.04 | +0.05 | +0.04 | +0.05 |
| O at the `:` of answer against O at `answer`, same layer | +0.36 | +0.37 | +0.46 | +0.53 | +0.65 | +0.65 | +0.66 | +0.70 | +0.60 |
| O at the `:` of answer against O at the last token, same layer | -0.01 | +0.00 | +0.04 | +0.08 | +0.28 | +0.27 | +0.42 | +0.54 | +0.58 |
| O at the `:` of answer against O at the newline of the last gate's line, same layer | +0.52 | +0.43 | +0.20 | +0.13 | +0.06 | +0.05 | +0.03 | +0.01 | +0.01 |
| O at the `:` of answer against itself at layer 36 | +0.15 | +0.27 | +0.54 | +0.73 | +1.00 | +0.78 | +0.73 | +0.53 | +0.43 |
| O at the last token against O at the `:` of answer at layer 36 | -0.00 | +0.00 | +0.03 | +0.05 | +0.28 | +0.23 | +0.36 | +0.35 | +0.27 |
| at the `:` of answer: the pair term of (mid, c) with a last AND against that with a last OR | +0.56 | +0.45 | +0.13 | -0.07 | -0.36 | -0.56 | -0.59 | -0.76 | -0.81 |

### Larger models: an input's value at the tokens that name it

The effect of an input on a token's state is the mean state with the input at 1 minus the mean with it at 0, over the 16 prompts of a placement (both forms). For each placement the direction is the sum of the effects over the placements in which that operand is ANOTHER input line; 'one threshold' is the area under the curve for the input's value along it (projections centred per placement), 'own against others' the cosine between the placement's own effect and that direction, 'separation' the difference of the mean projections. The cosines between sites and with the directions of the middle gate's value (D, and VA and VO for the value under each gate word) are between sums over all 12 placements. At a token that also holds the middle gate's value, the effect of a or b includes the part of that value that goes with the operand.

lm_depth2_tokens_coder14b_q5.json:

| input and token | measure | layer 22 | layer 24 | layer 26 | layer 28 | layer 30 | layer 32 | layer 34 | layer 36 | layer 38 | layer 40 | layer 42 | layer 44 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| a, at the token naming it as first operand of the middle gate | one threshold | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| a, at the token naming it as first operand of the middle gate | own against others | +0.77 | +0.80 | +0.84 | +0.82 | +0.81 | +0.79 | +0.78 | +0.75 | +0.74 | +0.73 | +0.71 | +0.70 | +0.68 |
| a, at the token naming it as first operand of the middle gate | separation | +18.9 | +32.0 | +55.1 | +63.7 | +68.3 | +64.6 | +61.7 | +58.2 | +57.6 | +58.2 | +59.1 | +61.7 | +63.7 |
| b, at the token naming it as second operand of the middle gate | one threshold | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| b, at the token naming it as second operand of the middle gate | own against others | +0.73 | +0.76 | +0.82 | +0.79 | +0.76 | +0.73 | +0.73 | +0.71 | +0.69 | +0.67 | +0.66 | +0.65 | +0.61 |
| b, at the token naming it as second operand of the middle gate | separation | +14.9 | +26.8 | +47.7 | +53.9 | +56.8 | +52.5 | +50.1 | +46.9 | +45.5 | +46.3 | +47.2 | +49.8 | +51.8 |
| c, at the token naming it as operand of the last gate | one threshold | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| c, at the token naming it as operand of the last gate | own against others | +0.75 | +0.80 | +0.86 | +0.84 | +0.83 | +0.81 | +0.79 | +0.77 | +0.75 | +0.74 | +0.72 | +0.70 | +0.65 |
| c, at the token naming it as operand of the last gate | separation | +14.0 | +26.3 | +54.1 | +62.3 | +67.0 | +63.2 | +60.6 | +57.2 | +56.4 | +57.4 | +58.8 | +61.7 | +64.0 |

Cosines between the directions (sums of the effects over all placements):

|  | layer 22 | layer 24 | layer 26 | layer 28 | layer 30 | layer 32 | layer 34 | layer 36 | layer 38 | layer 40 | layer 42 | layer 44 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| a at its use site against b at its use site | +0.92 | +0.95 | +0.94 | +0.90 | +0.91 | +0.89 | +0.86 | +0.84 | +0.81 | +0.79 | +0.77 | +0.75 | +0.69 |
| a at its use site against c at its use site | +0.94 | +0.94 | +0.93 | +0.89 | +0.89 | +0.88 | +0.86 | +0.84 | +0.83 | +0.82 | +0.81 | +0.80 | +0.77 |
| b at its use site against c at its use site | +0.92 | +0.95 | +0.94 | +0.89 | +0.89 | +0.87 | +0.86 | +0.84 | +0.82 | +0.82 | +0.81 | +0.79 | +0.75 |
| D at the token naming the middle gate in the last line against c at its use site | -0.17 | +0.06 | +0.34 | +0.45 | +0.55 | +0.52 | +0.51 | +0.48 | +0.47 | +0.45 | +0.44 | +0.43 | +0.40 |
| D at the token naming the middle gate in the last line against a at its use site | -0.16 | +0.05 | +0.32 | +0.44 | +0.54 | +0.52 | +0.49 | +0.46 | +0.43 | +0.42 | +0.41 | +0.39 | +0.37 |
| D at the newline of the middle gate's line against c at its use site | +0.00 | +0.09 | +0.18 | +0.45 | +0.48 | +0.46 | +0.44 | +0.40 | +0.37 | +0.35 | +0.31 | +0.30 | +0.25 |
| D at the newline of the middle gate's line against a at its use site | +0.00 | +0.10 | +0.19 | +0.43 | +0.47 | +0.43 | +0.38 | +0.34 | +0.31 | +0.29 | +0.26 | +0.24 | +0.21 |
| VA (the value of an AND) at the token naming the middle gate in the last line against c at its use site | -0.04 | +0.18 | +0.44 | +0.53 | +0.58 | +0.55 | +0.52 | +0.47 | +0.46 | +0.44 | +0.43 | +0.41 | +0.38 |
| VA (the value of an AND) at the token naming the middle gate in the last line against a at its use site | -0.05 | +0.18 | +0.40 | +0.53 | +0.58 | +0.54 | +0.50 | +0.46 | +0.45 | +0.43 | +0.42 | +0.40 | +0.38 |
| VA (the value of an AND) at the newline of the middle gate's line against c at its use site | +0.04 | +0.25 | +0.31 | +0.47 | +0.49 | +0.46 | +0.44 | +0.38 | +0.33 | +0.30 | +0.27 | +0.23 | +0.23 |
| VA (the value of an AND) at the newline of the middle gate's line against a at its use site | +0.05 | +0.23 | +0.29 | +0.46 | +0.48 | +0.44 | +0.40 | +0.33 | +0.27 | +0.23 | +0.18 | +0.14 | +0.14 |
| VO (the value of an OR) at the token naming the middle gate in the last line against c at its use site | -0.16 | -0.10 | -0.05 | +0.06 | +0.28 | +0.27 | +0.28 | +0.28 | +0.26 | +0.25 | +0.24 | +0.23 | +0.22 |
| VO (the value of an OR) at the token naming the middle gate in the last line against a at its use site | -0.14 | -0.11 | -0.04 | +0.05 | +0.27 | +0.26 | +0.25 | +0.24 | +0.22 | +0.21 | +0.20 | +0.18 | +0.16 |
| VO (the value of an OR) at the newline of the middle gate's line against c at its use site | -0.03 | -0.13 | -0.08 | +0.20 | +0.28 | +0.27 | +0.25 | +0.22 | +0.19 | +0.18 | +0.14 | +0.12 | +0.01 |
| VO (the value of an OR) at the newline of the middle gate's line against a at its use site | -0.04 | -0.09 | -0.06 | +0.16 | +0.26 | +0.24 | +0.19 | +0.18 | +0.18 | +0.18 | +0.16 | +0.14 | +0.07 |

The input a at the tokens after its use site in the middle gate's line (along the direction from the placements in which a is another line):

| token | measure | layer 22 | layer 24 | layer 26 | layer 28 | layer 30 | layer 32 | layer 34 | layer 36 | layer 38 | layer 40 | layer 42 | layer 44 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| the `,` after it | one threshold | 0.80 | 0.87 | 0.90 | 0.99 | 0.97 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| the `,` after it | own against others | +0.62 | +0.72 | +0.71 | +0.79 | +0.76 | +0.74 | +0.71 | +0.67 | +0.64 | +0.63 | +0.63 | +0.62 | +0.62 |
| the ` var` of the second operand | one threshold | 0.77 | 0.74 | 0.71 | 0.95 | 0.96 | 1.00 | 0.99 | 0.99 | 0.98 | 0.95 | 0.94 | 0.94 | 0.95 |
| the ` var` of the second operand | own against others | +0.54 | +0.58 | +0.39 | +0.63 | +0.63 | +0.67 | +0.63 | +0.57 | +0.54 | +0.51 | +0.49 | +0.47 | +0.45 |
| the number of the second operand | one threshold | 0.73 | 0.79 | 0.92 | 0.99 | 0.96 | 0.96 | 0.96 | 0.96 | 0.96 | 0.95 | 0.95 | 0.95 | 0.96 |
| the number of the second operand | own against others | +0.41 | +0.53 | +0.51 | +0.61 | +0.57 | +0.57 | +0.56 | +0.57 | +0.57 | +0.55 | +0.54 | +0.53 | +0.53 |
| the newline of the line | one threshold | 0.70 | 0.76 | 0.78 | 0.78 | 0.78 | 0.78 | 0.78 | 0.75 | 0.74 | 0.72 | 0.69 | 0.64 | 0.60 |
| the newline of the line | own against others | +0.46 | +0.58 | +0.62 | +0.68 | +0.67 | +0.64 | +0.62 | +0.51 | +0.47 | +0.43 | +0.36 | +0.29 | +0.21 |

From layer 0, at the two use sites saved at every layer (b: second operand of the middle gate; c: operand of the last gate):

|  | layer 0 | layer 2 | layer 4 | layer 6 | layer 8 | layer 10 | layer 12 | layer 14 | layer 16 | layer 18 | layer 20 | layer 22 | layer 24 | layer 26 | layer 28 | layer 30 | layer 32 | layer 34 | layer 36 | layer 38 | layer 40 | layer 42 | layer 44 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| b: length of the effect | 0.1 | 0.2 | 0.3 | 0.4 | 0.6 | 0.7 | 1.4 | 1.9 | 9.7 | 10.2 | 13.4 | 20.0 | 34.9 | 58.1 | 68.4 | 74.5 | 71.5 | 68.6 | 66.2 | 66.0 | 68.9 | 71.6 | 77.3 | 85.6 |
| b: one threshold | 0.76 | 0.76 | 0.77 | 0.76 | 0.77 | 0.78 | 0.99 | 0.93 | 1.00 | 1.00 | 0.99 | 0.99 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| b: own against others | +0.14 | +0.25 | +0.47 | +0.46 | +0.49 | +0.50 | +0.69 | +0.49 | +0.85 | +0.77 | +0.69 | +0.73 | +0.76 | +0.82 | +0.79 | +0.76 | +0.73 | +0.73 | +0.71 | +0.69 | +0.67 | +0.66 | +0.65 | +0.61 |
| c: length of the effect | 0.1 | 0.1 | 0.2 | 0.4 | 0.6 | 0.6 | 1.1 | 1.4 | 7.5 | 7.8 | 10.6 | 18.3 | 32.7 | 62.7 | 73.9 | 81.1 | 78.4 | 76.7 | 74.3 | 74.7 | 77.7 | 81.3 | 88.4 | 98.5 |
| c: one threshold | 0.70 | 0.70 | 0.73 | 0.79 | 0.79 | 0.80 | 0.99 | 0.85 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| c: own against others | +0.16 | +0.18 | +0.31 | +0.40 | +0.44 | +0.47 | +0.70 | +0.54 | +0.85 | +0.77 | +0.68 | +0.75 | +0.80 | +0.86 | +0.84 | +0.83 | +0.81 | +0.79 | +0.77 | +0.75 | +0.74 | +0.72 | +0.70 | +0.65 |
| cosine between the two sites | +0.48 | +0.51 | +0.69 | +0.72 | +0.83 | +0.83 | +0.92 | +0.88 | +0.96 | +0.94 | +0.91 | +0.92 | +0.95 | +0.94 | +0.89 | +0.89 | +0.87 | +0.86 | +0.84 | +0.82 | +0.82 | +0.81 | +0.79 | +0.75 |

### Larger models: the read-off direction moved to the other value

At the named tokens and at each layer of the range, one coordinate of the state, the one along the held-out direction, is set to its unedited value plus the gap between the gate's two values (minus the gap where the gate is 1). Direction and gap come from prompts whose middle gate reads another pair of input lines. 'rand' moves a random direction orthogonal to it by the same amount, and a condition written kind*k moves its direction by k gaps. If the model reads the middle gate's value there, the answer should become that of the circuit with the middle gate's value changed: it changes where the last gate lets the middle gate through ('open': an OR whose other operand is 0, an AND whose other operand is 1, any XOR) and stays where the last gate hides it.

lm_depth2_dir_coder14b_q5.json: Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf; states from runs/acts/coder14b_q5_depth2.npz; forms AND>OR,OR>AND; 192 of 192 prompts edited; unedited accuracy over all prompts 0.984; the unedited model reproduces the saved logit differences to 0.0000.

| condition | tokens | layers | last gate | prompts | shift of the logit difference towards the written value | answers changed (of those right unedited) | answers as the circuit with the middle gate changed |
|---|---|---|---|---|---|---|---|
| D@arg2+nl+use:26 | second operand of the middle gate's line, newline of the middle gate's line, token naming the middle gate in the last line | 26–46 | open | 96 | +1.55 ± 0.15 | 0.10 of 93 | 0.12 |
| D@arg2+nl+use:26 | second operand of the middle gate's line, newline of the middle gate's line, token naming the middle gate in the last line | 26–46 | hidden | 96 | +0.03 ± 0.01 | 0.00 of 96 | 1.00 |
| rand@arg2+nl+use:26 | second operand of the middle gate's line, newline of the middle gate's line, token naming the middle gate in the last line | 26–46 | open | 96 | +0.10 ± 0.02 | 0.01 of 93 | 0.04 |
| rand@arg2+nl+use:26 | second operand of the middle gate's line, newline of the middle gate's line, token naming the middle gate in the last line | 26–46 | hidden | 96 | -0.02 ± 0.01 | 0.00 of 96 | 1.00 |

The shift where the last gate is open, by the middle gate's word: D@arg2+nl+use:26, AND in the middle: +1.77 ± 0.26 (48 prompts); D@arg2+nl+use:26, OR in the middle: +1.34 ± 0.14 (48 prompts); rand@arg2+nl+use:26, AND in the middle: +0.15 ± 0.03 (48 prompts); rand@arg2+nl+use:26, OR in the middle: +0.05 ± 0.02 (48 prompts).

D@arg2+nl+use:26: mean logit difference by cell, unedited and edited, next to the unedited mean of the cell with the other value of the middle gate (where the edit should take it):

| form | c | middle gate | last gate | prompts | unedited | edited | cell with the other value | part of the way | answers changed |
|---|---|---|---|---|---|---|---|---|---|
| AND>OR | 0 | 0 | open | 36 | -5.00 | -2.89 | +5.91 | 0.19 | 0.14 |
| AND>OR | 0 | 1 | open | 12 | +5.91 | +5.19 | -5.00 | 0.07 | 0.00 |
| AND>OR | 1 | 0 | hidden | 36 | +6.11 | +6.10 | +6.77 | – | 0.00 |
| AND>OR | 1 | 1 | hidden | 12 | +6.77 | +6.69 | +6.11 | – | 0.00 |
| OR>AND | 0 | 0 | hidden | 12 | -6.54 | -6.45 | -6.11 | – | 0.00 |
| OR>AND | 0 | 1 | hidden | 36 | -6.11 | -6.14 | -6.54 | – | 0.00 |
| OR>AND | 1 | 0 | open | 12 | -3.06 | -1.40 | +4.83 | 0.21 | 0.25 |
| OR>AND | 1 | 1 | open | 36 | +4.83 | +3.60 | -3.06 | 0.16 | 0.03 |

rand@arg2+nl+use:26: mean logit difference by cell, unedited and edited, next to the unedited mean of the cell with the other value of the middle gate (where the edit should take it):

| form | c | middle gate | last gate | prompts | unedited | edited | cell with the other value | part of the way | answers changed |
|---|---|---|---|---|---|---|---|---|---|
| AND>OR | 0 | 0 | open | 36 | -5.00 | -4.82 | +5.91 | 0.02 | 0.00 |
| AND>OR | 0 | 1 | open | 12 | +5.91 | +5.89 | -5.00 | 0.00 | 0.00 |
| AND>OR | 1 | 0 | hidden | 36 | +6.11 | +6.06 | +6.77 | – | 0.00 |
| AND>OR | 1 | 1 | hidden | 12 | +6.77 | +6.78 | +6.11 | – | 0.00 |
| OR>AND | 0 | 0 | hidden | 12 | -6.54 | -6.55 | -6.11 | – | 0.00 |
| OR>AND | 0 | 1 | hidden | 36 | -6.11 | -6.12 | -6.54 | – | 0.00 |
| OR>AND | 1 | 0 | open | 12 | -3.06 | -3.04 | +4.83 | 0.00 | 0.08 |
| OR>AND | 1 | 1 | open | 36 | +4.83 | +4.77 | -3.06 | 0.01 | 0.00 |

Read-offs: the change of each token's projection on its own held-out direction, in units of its own gap and with the sign of the edit (1: the token now reads the other value), mean over the edited prompts, at six layers (the layer in brackets):

| condition | token |  | layer 1 of 6 | layer 2 of 6 | layer 3 of 6 | layer 4 of 6 | layer 5 of 6 | layer 6 of 6 |
|---|---|---|---|---|---|---|---|---|
| D@arg2+nl+use:26 | second operand of the middle gate's line | edited | +1.00 (26) | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (38) | +1.00 (46) |
| D@arg2+nl+use:26 | newline of the middle gate's line | edited | +1.00 (26) | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (38) | +1.00 (46) |
| D@arg2+nl+use:26 | token naming the middle gate in the last line | edited | +1.00 (26) | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (38) | +1.00 (46) |
| D@arg2+nl+use:26 | token naming c in the last line | read | +0.00 (26) | +0.18 (28) | +0.21 (30) | +0.25 (34) | +0.25 (38) | +0.35 (46) |
| D@arg2+nl+use:26 | newline of the last gate's line | read | +0.00 (26) | +0.23 (28) | +0.29 (30) | +0.30 (34) | +0.29 (38) | +0.23 (46) |
| rand@arg2+nl+use:26 | second operand of the middle gate's line | edited | +0.00 (26) | +0.00 (28) | +0.01 (30) | +0.02 (34) | +0.06 (38) | -0.14 (46) |
| rand@arg2+nl+use:26 | newline of the middle gate's line | edited | -0.00 (26) | -0.01 (28) | +0.00 (30) | +0.02 (34) | +0.08 (38) | +0.08 (46) |
| rand@arg2+nl+use:26 | token naming the middle gate in the last line | edited | +0.00 (26) | +0.02 (28) | +0.03 (30) | +0.04 (34) | -0.00 (38) | +0.01 (46) |
| rand@arg2+nl+use:26 | token naming c in the last line | read | +0.00 (26) | +0.01 (28) | +0.01 (30) | +0.01 (34) | +0.02 (38) | +0.02 (46) |
| rand@arg2+nl+use:26 | newline of the last gate's line | read | +0.00 (26) | +0.01 (28) | +0.01 (30) | +0.02 (34) | -0.00 (38) | -0.01 (46) |

### Larger models: states of the gate lines taken from the prompt with the other value of the middle gate

A pair is two prompts of one cell (form, placement of the middle gate, value of c) whose operands give the middle gate different values; each pair is run in both directions (base and source). At the named tokens and layers the base prompt's states are replaced as the condition says, by states saved from the unedited source prompt at the same token and layer. 'way' is the sum over pairs of (edited − base) divided by the sum of (source − base), each with the sign of (source − base): 0 means nothing happened, 1 means the answer became the source's. The standard error leaves one directed pair out at a time. 'open': the last gate lets the middle gate through, so base and source have different answers; 'hidden': it does not, and the circuit says the answer should stay.

lm_depth2_swap_coder14b_q5.json: Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf; states from runs/acts/coder14b_q5_depth2.npz; forms AND>OR,OR>AND; 48 pairs, 96 directed; a prompt whose gate lines are set to its own saved states changes its logit difference by at most 0.0000.
Unedited, the logit differences of source and base are 9.62 apart on average in the 48 open directed pairs and 0.61 in the 48 hidden ones (mean absolute difference; taken with the sign of the difference between the two prompts' values of the middle gate, the hidden pairs differ by +0.55: the prompt with the gate at 1 has the larger logit difference by that much on average).

| condition | what is replaced | tokens | layers | open: directed pairs | base | source | edited | way | answer has the source's sign (pairs right on both sides) | hidden: shift towards the source's value | hidden: mean absolute change | hidden: answers changed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| full@midline+outline:0 | whole state from the source | all tokens of the middle gate's line; all tokens of the last gate's line | 0–46 | 48 | -4.81 | +4.81 | +0.39 | 0.540 ± 0.050 | 0.50 of 48 | +0.11 ± 0.06 | 0.31 | 0.00 |
| full@arg2+nl+use:26 | whole state from the source | second operand (middle line); newline (middle line); token naming the middle gate (last line) | 26–46 | 48 | -4.81 | +4.81 | -1.74 | 0.319 ± 0.041 | 0.33 of 48 | +0.21 ± 0.03 | 0.24 | 0.00 |
| Dfix@arg2+nl+use:26 | coordinate along D from the source, rest held at the base | second operand (middle line); newline (middle line); token naming the middle gate (last line) | 26–46 | 48 | -4.81 | +4.81 | -3.51 | 0.135 ± 0.022 | 0.08 of 48 | +0.13 ± 0.03 | 0.17 | 0.00 |
| rest@arg2+nl+use:26 | all but the coordinate along D from the source, that coordinate held at the base | second operand (middle line); newline (middle line); token naming the middle gate (last line) | 26–46 | 48 | -4.81 | +4.81 | -3.72 | 0.114 ± 0.028 | 0.08 of 48 | +0.07 ± 0.03 | 0.14 | 0.00 |
| Gfix@arg2+nl+use:26 | coordinates along the two directions of the value under AND and under OR from the source, rest held at the base | second operand (middle line); newline (middle line); token naming the middle gate (last line) | 26–46 | 48 | -4.81 | +4.81 | -3.33 | 0.154 ± 0.028 | 0.10 of 48 | +0.11 ± 0.03 | 0.16 | 0.00 |
| Vfix@arg2+nl+use:26 | coordinates along the direction of the value under the prompt's own gate word from the source, rest held at the base | second operand (middle line); newline (middle line); token naming the middle gate (last line) | 26–46 | 48 | -4.81 | +4.81 | -3.45 | 0.142 ± 0.025 | 0.10 of 48 | +0.07 ± 0.02 | 0.14 | 0.00 |
| Grest@arg2+nl+use:26 | all but the coordinates along the two directions of the value under AND and under OR from the source, those held at the base | second operand (middle line); newline (middle line); token naming the middle gate (last line) | 26–46 | 48 | -4.81 | +4.81 | -3.84 | 0.101 ± 0.028 | 0.08 of 48 | +0.12 ± 0.03 | 0.15 | 0.00 |
| full@midline+outline:26 | whole state from the source | all tokens of the middle gate's line; all tokens of the last gate's line | 26–46 | 48 | -4.81 | +4.81 | +0.10 | 0.510 ± 0.049 | 0.48 of 48 | +0.23 ± 0.04 | 0.32 | 0.00 |
| full@midline:0 | whole state from the source | all tokens of the middle gate's line | 0–46 | 48 | -4.81 | +4.81 | -0.17 | 0.482 ± 0.049 | 0.48 of 48 | +0.22 ± 0.06 | 0.38 | 0.00 |
| full@arg2+nl+outline:28 | whole state from the source | second operand (middle line); newline (middle line); all tokens of the last gate's line | 28–46 | 48 | -4.81 | +4.81 | -1.90 | 0.303 ± 0.043 | 0.29 of 48 | +0.08 ± 0.04 | 0.22 | 0.00 |
| Dfix@arg2+nl+outline:28 | coordinate along D from the source, rest held at the base | second operand (middle line); newline (middle line); all tokens of the last gate's line | 28–46 | 48 | -4.81 | +4.81 | -3.87 | 0.098 ± 0.018 | 0.02 of 48 | +0.12 ± 0.02 | 0.14 | 0.00 |
| rest@arg2+nl+outline:28 | all but the coordinate along D from the source, that coordinate held at the base | second operand (middle line); newline (middle line); all tokens of the last gate's line | 28–46 | 48 | -4.81 | +4.81 | -3.66 | 0.120 ± 0.032 | 0.08 of 48 | -0.04 ± 0.04 | 0.20 | 0.00 |
| Gfix@arg2+nl+outline:28 | coordinates along the two directions of the value under AND and under OR from the source, rest held at the base | second operand (middle line); newline (middle line); all tokens of the last gate's line | 28–46 | 48 | -4.81 | +4.81 | -3.56 | 0.130 ± 0.024 | 0.10 of 48 | +0.10 ± 0.02 | 0.14 | 0.00 |
| full@outline:0 | whole state from the source | all tokens of the last gate's line | 0–46 | 48 | -4.81 | +4.81 | -2.30 | 0.261 ± 0.046 | 0.23 of 48 | -0.14 ± 0.05 | 0.31 | 0.00 |
| full@answord+anscolon:36 | whole state from the source | `answer`; `:` of answer | 36–46 | 48 | -4.81 | +4.81 | +4.56 | 0.974 ± 0.006 | 1.00 of 48 | +0.59 ± 0.05 | 0.59 | 0.00 |
| Ofix@answord+anscolon:36 | coordinates along the direction of the last gate's value (the output) from the source, rest held at the base | `answer`; `:` of answer | 36–46 | 48 | -4.81 | +4.81 | +3.97 | 0.913 ± 0.012 | 1.00 of 48 | -0.23 ± 0.04 | 0.30 | 0.00 |
| Orest@answord+anscolon:36 | all but the coordinates along the direction of the last gate's value (the output) from the source, those held at the base | `answer`; `:` of answer | 36–46 | 48 | -4.81 | +4.81 | -4.26 | 0.057 ± 0.012 | 0.00 of 48 | +0.83 ± 0.05 | 0.83 | 0.00 |
| Oproj@answord+anscolon:30-36 | coordinates along the direction of the last gate's value (the output) set to the source's, rest left to the model | `answer`; `:` of answer | 30–36 | 48 | -4.81 | +4.81 | +3.75 | 0.890 ± 0.016 | 0.96 of 48 | +0.04 ± 0.03 | 0.18 | 0.00 |
| Dproj@nl:28 | coordinate along D set to the source's, rest left to the model | newline (middle line) | 28–46 | 48 | -4.81 | +4.81 | -4.61 | 0.021 ± 0.005 | 0.04 of 48 | +0.04 ± 0.01 | 0.08 | 0.00 |
| full@nl:28 | whole state from the source | newline (middle line) | 28–46 | 48 | -4.81 | +4.81 | -4.58 | 0.024 ± 0.005 | 0.04 of 48 | +0.04 ± 0.01 | 0.08 | 0.00 |

('base', 'source' and 'edited' are mean logit differences taken with the sign of (source − base).)

'way' in the open pairs by subgroup (directed pairs in brackets):

| condition | AND>OR | OR>AND | 1 input differ | 2 inputs differ | base has the odd value | source has the odd value |
|---|---|---|---|---|---|---|
| full@midline+outline:0 | 0.68 ± 0.07 (24) | 0.33 ± 0.06 (24) | 0.64 ± 0.05 (32) | 0.37 ± 0.10 (16) | 0.61 ± 0.06 (24) | 0.47 ± 0.08 (24) |
| full@arg2+nl+use:26 | 0.35 ± 0.07 (24) | 0.28 ± 0.04 (24) | 0.43 ± 0.05 (32) | 0.12 ± 0.04 (16) | 0.31 ± 0.05 (24) | 0.33 ± 0.07 (24) |
| Dfix@arg2+nl+use:26 | 0.15 ± 0.04 (24) | 0.12 ± 0.02 (24) | 0.20 ± 0.03 (32) | 0.03 ± 0.01 (16) | 0.10 ± 0.02 (24) | 0.17 ± 0.04 (24) |
| rest@arg2+nl+use:26 | 0.11 ± 0.04 (24) | 0.12 ± 0.02 (24) | 0.15 ± 0.04 (32) | 0.05 ± 0.01 (16) | 0.10 ± 0.02 (24) | 0.13 ± 0.05 (24) |
| Gfix@arg2+nl+use:26 | 0.17 ± 0.04 (24) | 0.12 ± 0.02 (24) | 0.23 ± 0.04 (32) | 0.03 ± 0.01 (16) | 0.10 ± 0.02 (24) | 0.21 ± 0.05 (24) |
| Vfix@arg2+nl+use:26 | 0.17 ± 0.04 (24) | 0.10 ± 0.02 (24) | 0.20 ± 0.03 (32) | 0.04 ± 0.01 (16) | 0.09 ± 0.02 (24) | 0.19 ± 0.04 (24) |
| Grest@arg2+nl+use:26 | 0.10 ± 0.05 (24) | 0.10 ± 0.02 (24) | 0.14 ± 0.04 (32) | 0.04 ± 0.01 (16) | 0.08 ± 0.01 (24) | 0.12 ± 0.05 (24) |
| full@midline+outline:26 | 0.64 ± 0.07 (24) | 0.32 ± 0.05 (24) | 0.62 ± 0.05 (32) | 0.33 ± 0.09 (16) | 0.57 ± 0.06 (24) | 0.45 ± 0.08 (24) |
| full@midline:0 | 0.59 ± 0.07 (24) | 0.32 ± 0.05 (24) | 0.59 ± 0.05 (32) | 0.31 ± 0.09 (16) | 0.55 ± 0.05 (24) | 0.41 ± 0.08 (24) |
| full@arg2+nl+outline:28 | 0.39 ± 0.06 (24) | 0.17 ± 0.04 (24) | 0.42 ± 0.05 (32) | 0.11 ± 0.05 (16) | 0.27 ± 0.05 (24) | 0.34 ± 0.07 (24) |
| Dfix@arg2+nl+outline:28 | 0.12 ± 0.03 (24) | 0.07 ± 0.01 (24) | 0.15 ± 0.02 (32) | 0.02 ± 0.01 (16) | 0.07 ± 0.02 (24) | 0.13 ± 0.03 (24) |
| rest@arg2+nl+outline:28 | 0.15 ± 0.05 (24) | 0.07 ± 0.03 (24) | 0.17 ± 0.05 (32) | 0.04 ± 0.03 (16) | 0.08 ± 0.03 (24) | 0.16 ± 0.06 (24) |
| Gfix@arg2+nl+outline:28 | 0.16 ± 0.04 (24) | 0.08 ± 0.02 (24) | 0.19 ± 0.03 (32) | 0.03 ± 0.01 (16) | 0.07 ± 0.02 (24) | 0.19 ± 0.04 (24) |
| full@outline:0 | 0.38 ± 0.07 (24) | 0.08 ± 0.04 (24) | 0.32 ± 0.05 (32) | 0.16 ± 0.09 (16) | 0.26 ± 0.06 (24) | 0.26 ± 0.07 (24) |
| full@answord+anscolon:36 | 0.96 ± 0.01 (24) | 0.99 ± 0.01 (24) | 0.97 ± 0.01 (32) | 0.98 ± 0.01 (16) | 0.97 ± 0.01 (24) | 0.98 ± 0.01 (24) |
| Ofix@answord+anscolon:36 | 0.90 ± 0.01 (24) | 0.93 ± 0.02 (24) | 0.93 ± 0.01 (32) | 0.89 ± 0.02 (16) | 0.88 ± 0.02 (24) | 0.94 ± 0.01 (24) |
| Orest@answord+anscolon:36 | 0.05 ± 0.02 (24) | 0.06 ± 0.02 (24) | 0.04 ± 0.01 (32) | 0.09 ± 0.02 (16) | 0.03 ± 0.01 (24) | 0.09 ± 0.02 (24) |
| Oproj@answord+anscolon:30-36 | 0.90 ± 0.02 (24) | 0.88 ± 0.02 (24) | 0.90 ± 0.02 (32) | 0.88 ± 0.03 (16) | 0.87 ± 0.02 (24) | 0.91 ± 0.02 (24) |
| Dproj@nl:28 | 0.02 ± 0.01 (24) | 0.03 ± 0.01 (24) | 0.03 ± 0.01 (32) | 0.01 ± 0.00 (16) | 0.02 ± 0.01 (24) | 0.02 ± 0.01 (24) |
| full@nl:28 | 0.02 ± 0.01 (24) | 0.03 ± 0.01 (24) | 0.04 ± 0.01 (32) | 0.00 ± 0.00 (16) | 0.02 ± 0.01 (24) | 0.02 ± 0.01 (24) |

'way' in the open pairs by the middle gate's word and by which of its operands differs between the two prompts (the second operand is the one that the token `arg2` names; directed pairs in brackets; each column has its own four placements, so differences between columns include differences between placements):

| condition | AND in the middle: only the first operand differs | AND in the middle: only the second | AND in the middle: both | OR in the middle: only the first operand differs | OR in the middle: only the second | OR in the middle: both |
|---|---|---|---|---|---|---|
| full@midline+outline:0 | 0.82 ± 0.06 (8) | 0.79 ± 0.06 (8) | 0.49 ± 0.14 (8) | 0.42 ± 0.09 (8) | 0.42 ± 0.07 (8) | 0.17 ± 0.12 (8) |
| full@arg2+nl+use:26 | 0.38 ± 0.10 (8) | 0.61 ± 0.10 (8) | 0.10 ± 0.05 (8) | 0.29 ± 0.06 (8) | 0.40 ± 0.06 (8) | 0.15 ± 0.05 (8) |
| Dfix@arg2+nl+use:26 | 0.23 ± 0.06 (8) | 0.24 ± 0.07 (8) | 0.01 ± 0.01 (8) | 0.14 ± 0.04 (8) | 0.17 ± 0.03 (8) | 0.05 ± 0.01 (8) |
| rest@arg2+nl+use:26 | 0.02 ± 0.05 (8) | 0.28 ± 0.11 (8) | 0.04 ± 0.01 (8) | 0.10 ± 0.03 (8) | 0.19 ± 0.04 (8) | 0.07 ± 0.02 (8) |
| Gfix@arg2+nl+use:26 | 0.24 ± 0.07 (8) | 0.31 ± 0.09 (8) | 0.01 ± 0.00 (8) | 0.14 ± 0.04 (8) | 0.19 ± 0.04 (8) | 0.05 ± 0.02 (8) |
| Vfix@arg2+nl+use:26 | 0.20 ± 0.06 (8) | 0.30 ± 0.08 (8) | 0.03 ± 0.01 (8) | 0.10 ± 0.03 (8) | 0.17 ± 0.04 (8) | 0.06 ± 0.01 (8) |
| Grest@arg2+nl+use:26 | 0.02 ± 0.04 (8) | 0.26 ± 0.12 (8) | 0.03 ± 0.01 (8) | 0.09 ± 0.03 (8) | 0.15 ± 0.04 (8) | 0.07 ± 0.02 (8) |
| full@midline+outline:26 | 0.79 ± 0.07 (8) | 0.75 ± 0.07 (8) | 0.44 ± 0.14 (8) | 0.41 ± 0.08 (8) | 0.41 ± 0.06 (8) | 0.15 ± 0.09 (8) |
| full@midline:0 | 0.73 ± 0.09 (8) | 0.71 ± 0.08 (8) | 0.40 ± 0.13 (8) | 0.41 ± 0.08 (8) | 0.41 ± 0.07 (8) | 0.15 ± 0.08 (8) |
| full@arg2+nl+outline:28 | 0.46 ± 0.11 (8) | 0.60 ± 0.09 (8) | 0.16 ± 0.07 (8) | 0.20 ± 0.05 (8) | 0.34 ± 0.05 (8) | 0.01 ± 0.06 (8) |
| Dfix@arg2+nl+outline:28 | 0.19 ± 0.06 (8) | 0.18 ± 0.05 (8) | 0.01 ± 0.01 (8) | 0.08 ± 0.03 (8) | 0.11 ± 0.02 (8) | 0.02 ± 0.01 (8) |
| rest@arg2+nl+outline:28 | 0.13 ± 0.12 (8) | 0.27 ± 0.11 (8) | 0.08 ± 0.03 (8) | 0.08 ± 0.03 (8) | 0.18 ± 0.02 (8) | -0.03 ± 0.06 (8) |
| Gfix@arg2+nl+outline:28 | 0.24 ± 0.07 (8) | 0.26 ± 0.07 (8) | 0.02 ± 0.00 (8) | 0.09 ± 0.03 (8) | 0.12 ± 0.02 (8) | 0.04 ± 0.01 (8) |
| full@outline:0 | 0.51 ± 0.11 (8) | 0.41 ± 0.09 (8) | 0.27 ± 0.12 (8) | 0.14 ± 0.05 (8) | 0.15 ± 0.04 (8) | -0.03 ± 0.09 (8) |
| full@answord+anscolon:36 | 0.97 ± 0.02 (8) | 0.96 ± 0.01 (8) | 0.97 ± 0.01 (8) | 1.00 ± 0.01 (8) | 0.95 ± 0.01 (8) | 1.00 ± 0.02 (8) |
| Ofix@answord+anscolon:36 | 0.96 ± 0.02 (8) | 0.92 ± 0.02 (8) | 0.85 ± 0.02 (8) | 0.91 ± 0.04 (8) | 0.91 ± 0.03 (8) | 0.96 ± 0.03 (8) |
| Orest@answord+anscolon:36 | 0.00 ± 0.02 (8) | 0.02 ± 0.02 (8) | 0.12 ± 0.03 (8) | 0.09 ± 0.03 (8) | 0.04 ± 0.02 (8) | 0.04 ± 0.02 (8) |
| Oproj@answord+anscolon:30-36 | 0.91 ± 0.03 (8) | 0.90 ± 0.03 (8) | 0.89 ± 0.05 (8) | 0.89 ± 0.03 (8) | 0.87 ± 0.04 (8) | 0.87 ± 0.05 (8) |
| Dproj@nl:28 | 0.03 ± 0.02 (8) | 0.02 ± 0.01 (8) | 0.00 ± 0.00 (8) | 0.03 ± 0.01 (8) | 0.05 ± 0.01 (8) | 0.01 ± 0.01 (8) |
| full@nl:28 | 0.04 ± 0.01 (8) | 0.02 ± 0.01 (8) | 0.00 ± 0.00 (8) | 0.04 ± 0.02 (8) | 0.06 ± 0.02 (8) | 0.01 ± 0.00 (8) |

Mean shift of the logit difference (edited − base) in the open pairs, by the operands (a, b) of the base prompt and of the source prompt (4 directed pairs each; 'source − base' is the unedited difference):

AND>OR:

| condition | 00 ← 11 | 01 ← 11 | 10 ← 11 | 11 ← 00 | 11 ← 01 | 11 ← 10 |
|---|---|---|---|---|---|---|
| source − base | +13.32 | +9.74 | +11.11 | -13.32 | -9.74 | -11.11 |
| full@midline+outline:0 | +1.72 | +8.81 | +9.07 | -11.33 | -7.19 | -8.46 |
| full@arg2+nl+use:26 | +0.39 | +5.44 | +8.01 | -2.37 | -1.97 | -5.63 |
| Dfix@arg2+nl+use:26 | +0.02 | +3.60 | +3.79 | -0.33 | -0.84 | -1.53 |
| rest@arg2+nl+use:26 | +0.44 | +0.17 | +5.20 | -0.51 | -0.22 | -1.13 |
| Gfix@arg2+nl+use:26 | +0.22 | +3.85 | +5.41 | -0.13 | -0.77 | -1.57 |
| Vfix@arg2+nl+use:26 | +0.18 | +3.29 | +5.31 | -0.72 | -0.59 | -1.38 |
| Grest@arg2+nl+use:26 | +0.27 | +0.05 | +5.10 | -0.41 | -0.29 | -0.73 |
| full@midline+outline:26 | +1.15 | +8.77 | +8.70 | -10.53 | -6.69 | -7.96 |
| full@midline:0 | +0.77 | +8.67 | +8.58 | -9.89 | -5.59 | -7.11 |
| full@arg2+nl+outline:28 | +0.26 | +6.67 | +8.03 | -4.08 | -2.31 | -5.35 |
| Dfix@arg2+nl+outline:28 | -0.01 | +2.98 | +2.93 | -0.38 | -0.70 | -1.16 |
| rest@arg2+nl+outline:28 | +0.27 | +2.03 | +4.79 | -1.85 | -0.41 | -1.20 |
| Gfix@arg2+nl+outline:28 | +0.22 | +4.04 | +4.67 | -0.30 | -0.69 | -1.18 |
| full@outline:0 | +0.20 | +6.94 | +5.41 | -7.01 | -2.98 | -3.60 |
| full@answord+anscolon:36 | +12.84 | +9.34 | +10.44 | -13.06 | -9.47 | -10.79 |
| Ofix@answord+anscolon:36 | +11.90 | +9.25 | +10.08 | -10.69 | -9.43 | -10.32 |
| Orest@answord+anscolon:36 | +2.31 | +0.06 | +0.35 | -0.82 | -0.03 | -0.19 |
| Oproj@answord+anscolon:30-36 | +13.47 | +9.44 | +10.79 | -10.28 | -8.37 | -9.11 |
| Dproj@nl:28 | -0.01 | +0.39 | +0.31 | -0.11 | -0.19 | -0.12 |
| full@nl:28 | +0.05 | +0.54 | +0.37 | +0.05 | -0.23 | -0.05 |

OR>AND:

| condition | 00 ← 01 | 00 ← 10 | 00 ← 11 | 01 ← 00 | 10 ← 00 | 11 ← 00 |
|---|---|---|---|---|---|---|
| source − base | +6.54 | +8.87 | +8.13 | -6.54 | -8.87 | -8.13 |
| full@midline+outline:0 | +3.00 | +3.31 | +1.65 | -2.52 | -4.20 | -1.09 |
| full@arg2+nl+use:26 | +3.26 | +2.90 | +1.85 | -2.02 | -2.32 | -0.64 |
| Dfix@arg2+nl+use:26 | +1.28 | +1.30 | +0.40 | -0.98 | -1.12 | -0.37 |
| rest@arg2+nl+use:26 | +1.63 | +1.30 | +0.91 | -0.85 | -0.56 | -0.23 |
| Gfix@arg2+nl+use:26 | +1.46 | +1.30 | +0.37 | -1.04 | -1.22 | -0.45 |
| Vfix@arg2+nl+use:26 | +1.37 | +0.86 | +0.45 | -0.84 | -0.88 | -0.46 |
| Grest@arg2+nl+use:26 | +1.29 | +1.22 | +0.89 | -0.71 | -0.44 | -0.20 |
| full@midline+outline:26 | +3.02 | +3.32 | +1.45 | -2.34 | -4.02 | -0.96 |
| full@midline:0 | +3.30 | +3.94 | +2.01 | -2.03 | -3.32 | -0.43 |
| full@arg2+nl+outline:28 | +2.58 | +1.56 | -0.30 | -1.92 | -1.92 | -0.54 |
| Dfix@arg2+nl+outline:28 | +0.79 | +0.70 | +0.07 | -0.60 | -0.73 | -0.28 |
| rest@arg2+nl+outline:28 | +1.28 | +0.77 | -0.66 | -1.08 | -0.69 | -0.11 |
| Gfix@arg2+nl+outline:28 | +0.86 | +0.75 | +0.31 | -0.75 | -0.87 | -0.34 |
| full@outline:0 | +1.19 | +1.01 | -0.93 | -0.74 | -1.54 | -0.44 |
| full@answord+anscolon:36 | +6.21 | +8.60 | +7.89 | -6.25 | -9.10 | -8.45 |
| Ofix@answord+anscolon:36 | +5.67 | +7.59 | +7.35 | -6.26 | -8.52 | -8.31 |
| Orest@answord+anscolon:36 | -0.00 | +0.53 | +0.08 | -0.49 | -1.12 | -0.65 |
| Oproj@answord+anscolon:30-36 | +6.23 | +8.33 | +7.90 | -5.21 | -7.45 | -6.19 |
| Dproj@nl:28 | +0.45 | +0.29 | +0.11 | -0.16 | -0.19 | -0.09 |
| full@nl:28 | +0.69 | +0.44 | +0.05 | -0.14 | -0.19 | -0.06 |

Read-offs: (edited − base) over (source − base) for the projection of each token's state on its own held-out direction, summed over directed pairs (1: the token now reads what it reads in the source prompt; a token whose whole state is replaced reads 1 by construction), at a few layers (the layer in brackets). Conditions that edit only answer tokens are left out: those tokens come after the gate lines and cannot change them.

| condition | token | layer 1 | layer 2 | layer 3 | layer 4 | layer 5 |
|---|---|---|---|---|---|---|
| full@midline+outline:0 | second operand of the middle gate's line | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |  |
| full@midline+outline:0 | newline of the middle gate's line | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |  |
| full@midline+outline:0 | token naming the middle gate in the last line | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |  |
| full@midline+outline:0 | token naming c in the last line | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |  |
| full@midline+outline:0 | newline of the last gate's line | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |  |
| full@arg2+nl+use:26 | second operand of the middle gate's line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@arg2+nl+use:26 | newline of the middle gate's line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@arg2+nl+use:26 | token naming the middle gate in the last line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@arg2+nl+use:26 | token naming c in the last line | +0.45 (28) | +0.45 (30) | +0.52 (34) | +0.52 (40) | +0.51 (46) |
| full@arg2+nl+use:26 | newline of the last gate's line | +0.56 (28) | +0.58 (30) | +0.57 (34) | +0.52 (40) | +0.48 (46) |
| Dfix@arg2+nl+use:26 | second operand of the middle gate's line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Dfix@arg2+nl+use:26 | newline of the middle gate's line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Dfix@arg2+nl+use:26 | token naming the middle gate in the last line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Dfix@arg2+nl+use:26 | token naming c in the last line | +0.27 (28) | +0.30 (30) | +0.35 (34) | +0.37 (40) | +0.44 (46) |
| Dfix@arg2+nl+use:26 | newline of the last gate's line | +0.26 (28) | +0.35 (30) | +0.38 (34) | +0.35 (40) | +0.32 (46) |
| rest@arg2+nl+use:26 | second operand of the middle gate's line | -0.00 (28) | +0.00 (30) | -0.00 (34) | +0.00 (40) | +0.00 (46) |
| rest@arg2+nl+use:26 | newline of the middle gate's line | +0.00 (28) | +0.00 (30) | +0.00 (34) | -0.00 (40) | -0.00 (46) |
| rest@arg2+nl+use:26 | token naming the middle gate in the last line | +0.00 (28) | +0.00 (30) | +0.00 (34) | +0.00 (40) | -0.00 (46) |
| rest@arg2+nl+use:26 | token naming c in the last line | +0.20 (28) | +0.17 (30) | +0.19 (34) | +0.16 (40) | +0.07 (46) |
| rest@arg2+nl+use:26 | newline of the last gate's line | +0.29 (28) | +0.23 (30) | +0.20 (34) | +0.19 (40) | +0.18 (46) |
| Gfix@arg2+nl+use:26 | second operand of the middle gate's line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Gfix@arg2+nl+use:26 | newline of the middle gate's line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Gfix@arg2+nl+use:26 | token naming the middle gate in the last line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Gfix@arg2+nl+use:26 | token naming c in the last line | +0.29 (28) | +0.32 (30) | +0.38 (34) | +0.40 (40) | +0.47 (46) |
| Gfix@arg2+nl+use:26 | newline of the last gate's line | +0.32 (28) | +0.40 (30) | +0.41 (34) | +0.40 (40) | +0.36 (46) |
| Vfix@arg2+nl+use:26 | second operand of the middle gate's line | +0.94 (28) | +0.97 (30) | +1.04 (34) | +1.15 (40) | +1.25 (46) |
| Vfix@arg2+nl+use:26 | newline of the middle gate's line | +0.92 (28) | +0.96 (30) | +0.98 (34) | +1.04 (40) | +1.21 (46) |
| Vfix@arg2+nl+use:26 | token naming the middle gate in the last line | +0.93 (28) | +0.97 (30) | +0.97 (34) | +0.98 (40) | +0.97 (46) |
| Vfix@arg2+nl+use:26 | token naming c in the last line | +0.28 (28) | +0.30 (30) | +0.37 (34) | +0.39 (40) | +0.45 (46) |
| Vfix@arg2+nl+use:26 | newline of the last gate's line | +0.30 (28) | +0.38 (30) | +0.40 (34) | +0.39 (40) | +0.35 (46) |
| Grest@arg2+nl+use:26 | second operand of the middle gate's line | -0.00 (28) | +0.00 (30) | -0.00 (34) | +0.00 (40) | +0.00 (46) |
| Grest@arg2+nl+use:26 | newline of the middle gate's line | +0.00 (28) | +0.00 (30) | +0.00 (34) | -0.00 (40) | -0.00 (46) |
| Grest@arg2+nl+use:26 | token naming the middle gate in the last line | +0.00 (28) | +0.00 (30) | +0.00 (34) | +0.00 (40) | -0.00 (46) |
| Grest@arg2+nl+use:26 | token naming c in the last line | +0.17 (28) | +0.15 (30) | +0.16 (34) | +0.13 (40) | +0.05 (46) |
| Grest@arg2+nl+use:26 | newline of the last gate's line | +0.23 (28) | +0.18 (30) | +0.17 (34) | +0.14 (40) | +0.13 (46) |
| full@midline+outline:26 | second operand of the middle gate's line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@midline+outline:26 | newline of the middle gate's line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@midline+outline:26 | token naming the middle gate in the last line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@midline+outline:26 | token naming c in the last line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@midline+outline:26 | newline of the last gate's line | +1.00 (28) | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@midline:0 | second operand of the middle gate's line | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |  |
| full@midline:0 | newline of the middle gate's line | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |  |
| full@midline:0 | token naming the middle gate in the last line | +0.96 (30) | +0.93 (34) | +0.92 (40) | +0.95 (46) |  |
| full@midline:0 | token naming c in the last line | +0.73 (30) | +0.76 (34) | +0.74 (40) | +0.70 (46) |  |
| full@midline:0 | newline of the last gate's line | +0.78 (30) | +0.78 (34) | +0.84 (40) | +0.82 (46) |  |
| full@arg2+nl+outline:28 | second operand of the middle gate's line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@arg2+nl+outline:28 | newline of the middle gate's line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@arg2+nl+outline:28 | token naming the middle gate in the last line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@arg2+nl+outline:28 | token naming c in the last line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@arg2+nl+outline:28 | newline of the last gate's line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Dfix@arg2+nl+outline:28 | second operand of the middle gate's line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Dfix@arg2+nl+outline:28 | newline of the middle gate's line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Dfix@arg2+nl+outline:28 | token naming the middle gate in the last line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Dfix@arg2+nl+outline:28 | token naming c in the last line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Dfix@arg2+nl+outline:28 | newline of the last gate's line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| rest@arg2+nl+outline:28 | second operand of the middle gate's line | +0.00 (30) | +0.00 (32) | -0.00 (34) | +0.00 (40) | +0.00 (46) |
| rest@arg2+nl+outline:28 | newline of the middle gate's line | +0.00 (30) | -0.00 (32) | +0.00 (34) | -0.00 (40) | -0.00 (46) |
| rest@arg2+nl+outline:28 | token naming the middle gate in the last line | +0.00 (30) | +0.00 (32) | +0.00 (34) | +0.00 (40) | -0.00 (46) |
| rest@arg2+nl+outline:28 | token naming c in the last line | +0.00 (30) | -0.00 (32) | -0.00 (34) | -0.00 (40) | -0.00 (46) |
| rest@arg2+nl+outline:28 | newline of the last gate's line | -0.00 (30) | -0.00 (32) | +0.00 (34) | -0.00 (40) | -0.00 (46) |
| Gfix@arg2+nl+outline:28 | second operand of the middle gate's line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Gfix@arg2+nl+outline:28 | newline of the middle gate's line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Gfix@arg2+nl+outline:28 | token naming the middle gate in the last line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Gfix@arg2+nl+outline:28 | token naming c in the last line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Gfix@arg2+nl+outline:28 | newline of the last gate's line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@outline:0 | second operand of the middle gate's line | +0.00 (30) | -0.00 (34) | +0.00 (40) | +0.00 (46) |  |
| full@outline:0 | newline of the middle gate's line | +0.00 (30) | +0.00 (34) | -0.00 (40) | -0.00 (46) |  |
| full@outline:0 | token naming the middle gate in the last line | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |  |
| full@outline:0 | token naming c in the last line | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |  |
| full@outline:0 | newline of the last gate's line | +1.00 (30) | +1.00 (34) | +1.00 (40) | +1.00 (46) |  |
| Dproj@nl:28 | second operand of the middle gate's line | +0.00 (30) | +0.00 (32) | -0.00 (34) | +0.00 (40) | +0.00 (46) |
| Dproj@nl:28 | newline of the middle gate's line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| Dproj@nl:28 | token naming the middle gate in the last line | +0.25 (30) | +0.24 (32) | +0.24 (34) | +0.25 (40) | +0.27 (46) |
| Dproj@nl:28 | token naming c in the last line | +0.07 (30) | +0.09 (32) | +0.15 (34) | +0.17 (40) | +0.21 (46) |
| Dproj@nl:28 | newline of the last gate's line | +0.10 (30) | +0.14 (32) | +0.13 (34) | +0.15 (40) | +0.15 (46) |
| full@nl:28 | second operand of the middle gate's line | +0.00 (30) | +0.00 (32) | -0.00 (34) | +0.00 (40) | +0.00 (46) |
| full@nl:28 | newline of the middle gate's line | +1.00 (30) | +1.00 (32) | +1.00 (34) | +1.00 (40) | +1.00 (46) |
| full@nl:28 | token naming the middle gate in the last line | +0.22 (30) | +0.21 (32) | +0.22 (34) | +0.24 (40) | +0.27 (46) |
| full@nl:28 | token naming c in the last line | +0.06 (30) | +0.09 (32) | +0.18 (34) | +0.21 (40) | +0.21 (46) |
| full@nl:28 | newline of the last gate's line | +0.10 (30) | +0.15 (32) | +0.14 (34) | +0.17 (40) | +0.17 (46) |

The read-off of the last gate's value (the output) at the answer tokens, on the held-out direction of the output (lm_depth2_tokens.py --do last). Open pairs: (edited − base) over (source − base), summed over directed pairs; 1 means the token reads the source's output. Hidden pairs, where the output is the same in base and source: the mean shift towards the source's middle value, in units of the gap between the two output values on that direction (the circuit says 0). Conditions run with the directions of every token only.

| condition | token | pairs | layer 30 | layer 32 | layer 34 | layer 36 | layer 40 | layer 46 |
|---|---|---|---|---|---|---|---|---|
| full@arg2+nl+outline:28 | `answer` | open | +0.30 | +0.37 | +0.38 | +0.36 | +0.37 | +0.38 |
| full@arg2+nl+outline:28 | `answer` | hidden | -0.01 | -0.01 | -0.04 | -0.03 | -0.01 | -0.00 |
| full@arg2+nl+outline:28 | `:` of answer | open | +0.34 | +0.44 | +0.38 | +0.33 | +0.32 | +0.32 |
| full@arg2+nl+outline:28 | `:` of answer | hidden | -0.04 | -0.02 | -0.01 | -0.00 | -0.00 | -0.01 |
| Dfix@arg2+nl+outline:28 | `answer` | open | +0.10 | +0.15 | +0.15 | +0.13 | +0.13 | +0.13 |
| Dfix@arg2+nl+outline:28 | `answer` | hidden | +0.06 | +0.08 | +0.05 | +0.04 | +0.05 | +0.05 |
| Dfix@arg2+nl+outline:28 | `:` of answer | open | +0.14 | +0.19 | +0.15 | +0.12 | +0.12 | +0.10 |
| Dfix@arg2+nl+outline:28 | `:` of answer | hidden | +0.02 | -0.00 | -0.00 | -0.00 | -0.00 | +0.00 |
| rest@arg2+nl+outline:28 | `answer` | open | +0.20 | +0.23 | +0.24 | +0.22 | +0.22 | +0.24 |
| rest@arg2+nl+outline:28 | `answer` | hidden | -0.07 | -0.08 | -0.09 | -0.07 | -0.06 | -0.05 |
| rest@arg2+nl+outline:28 | `:` of answer | open | +0.20 | +0.21 | +0.16 | +0.14 | +0.13 | +0.12 |
| rest@arg2+nl+outline:28 | `:` of answer | hidden | -0.06 | -0.02 | -0.01 | -0.00 | -0.00 | -0.01 |
| Gfix@arg2+nl+outline:28 | `answer` | open | +0.12 | +0.17 | +0.17 | +0.16 | +0.16 | +0.15 |
| Gfix@arg2+nl+outline:28 | `answer` | hidden | +0.06 | +0.07 | +0.04 | +0.03 | +0.04 | +0.04 |
| Gfix@arg2+nl+outline:28 | `:` of answer | open | +0.17 | +0.21 | +0.17 | +0.15 | +0.14 | +0.13 |
| Gfix@arg2+nl+outline:28 | `:` of answer | hidden | +0.02 | -0.00 | +0.00 | +0.00 | +0.00 | +0.00 |
| full@outline:0 | `answer` | open | +0.59 | +0.46 | +0.41 | +0.38 | +0.38 | +0.39 |
| full@outline:0 | `answer` | hidden | -0.14 | -0.10 | -0.11 | -0.10 | -0.08 | -0.06 |
| full@outline:0 | `:` of answer | open | +0.47 | +0.39 | +0.30 | +0.28 | +0.27 | +0.27 |
| full@outline:0 | `:` of answer | hidden | -0.11 | -0.07 | -0.04 | -0.02 | -0.01 | -0.02 |
| full@answord+anscolon:36 | `answer` | open | -0.00 | -0.00 | -0.00 | +1.00 | +1.00 | +1.00 |
| full@answord+anscolon:36 | `answer` | hidden | +0.00 | +0.00 | -0.00 | +0.02 | +0.04 | +0.07 |
| full@answord+anscolon:36 | `:` of answer | open | -0.00 | -0.00 | +0.00 | +1.00 | +1.00 | +1.00 |
| full@answord+anscolon:36 | `:` of answer | hidden | -0.00 | +0.00 | +0.00 | -0.02 | -0.03 | -0.04 |
| Ofix@answord+anscolon:36 | `answer` | open | -0.00 | -0.00 | -0.00 | +1.00 | +1.00 | +1.00 |
| Ofix@answord+anscolon:36 | `answer` | hidden | +0.00 | +0.00 | -0.00 | +0.02 | +0.04 | +0.07 |
| Ofix@answord+anscolon:36 | `:` of answer | open | -0.00 | -0.00 | +0.00 | +1.00 | +1.00 | +1.00 |
| Ofix@answord+anscolon:36 | `:` of answer | hidden | -0.00 | +0.00 | +0.00 | -0.02 | -0.03 | -0.04 |
| Orest@answord+anscolon:36 | `answer` | open | -0.00 | -0.00 | -0.00 | +0.00 | +0.00 | +0.00 |
| Orest@answord+anscolon:36 | `answer` | hidden | +0.00 | +0.00 | -0.00 | +0.00 | -0.00 | -0.00 |
| Orest@answord+anscolon:36 | `:` of answer | open | -0.00 | -0.00 | +0.00 | -0.00 | +0.00 | +0.00 |
| Orest@answord+anscolon:36 | `:` of answer | hidden | -0.00 | +0.00 | +0.00 | +0.00 | -0.00 | +0.00 |
| Oproj@answord+anscolon:30-36 | `answer` | open | +1.00 | +1.00 | +1.00 | +1.00 | +0.94 | +0.83 |
| Oproj@answord+anscolon:30-36 | `answer` | hidden | -0.23 | +0.05 | -0.01 | +0.02 | +0.02 | +0.03 |
| Oproj@answord+anscolon:30-36 | `:` of answer | open | +1.00 | +1.00 | +1.00 | +1.00 | +0.95 | +0.96 |
| Oproj@answord+anscolon:30-36 | `:` of answer | hidden | -0.16 | -0.01 | -0.02 | -0.02 | -0.01 | +0.00 |
| Dproj@nl:28 | `answer` | open | +0.04 | +0.06 | +0.06 | +0.05 | +0.05 | +0.05 |
| Dproj@nl:28 | `answer` | hidden | +0.02 | +0.02 | +0.01 | +0.01 | +0.01 | +0.01 |
| Dproj@nl:28 | `:` of answer | open | +0.05 | +0.07 | +0.05 | +0.04 | +0.03 | +0.02 |
| Dproj@nl:28 | `:` of answer | hidden | +0.01 | +0.00 | -0.00 | -0.00 | -0.00 | -0.00 |
| full@nl:28 | `answer` | open | +0.04 | +0.05 | +0.05 | +0.04 | +0.04 | +0.04 |
| full@nl:28 | `answer` | hidden | +0.02 | +0.03 | +0.02 | +0.01 | +0.01 | +0.01 |
| full@nl:28 | `:` of answer | open | +0.06 | +0.07 | +0.05 | +0.04 | +0.04 | +0.03 |
| full@nl:28 | `:` of answer | hidden | +0.01 | +0.00 | +0.00 | -0.00 | -0.00 | -0.00 |

Source minus base on the same read-off, in gaps, without any edit (open pairs; then hidden pairs): `answer`: layer 30 +0.71, layer 32 +0.72, layer 34 +0.73, layer 36 +0.73, layer 40 +0.76, layer 46 +0.78 | layer 30 -0.23, layer 32 +0.05, layer 34 -0.01, layer 36 +0.02, layer 40 +0.04, layer 46 +0.07; `:` of answer: layer 30 +0.75, layer 32 +0.77, layer 34 +0.80, layer 36 +0.87, layer 40 +0.91, layer 46 +0.96 | layer 30 -0.16, layer 32 -0.01, layer 34 -0.02, layer 36 -0.02, layer 40 -0.03, layer 46 -0.04.

### Larger models: the route through the gate lines and the direct route, crossed

In a cell (form, placement of the middle gate, value of c) each of the four assignments x of the middle gate's operands is run with the states of all tokens of both gate lines, at every layer, taken from the unedited run of each assignment y. The input lines say x and the gate lines say y; the diagonal is the unedited model. The 4 by 4 table of the logit difference is split as a two-way layout: 'direct' is the effect of x averaged over y (what reaches the answer without the gate lines), 'gate lines' the effect of y averaged over x, and 'not additive' what is left. For each route the means by the number of operands at 1 are given, and t, the place of the one-operand mean between the other two (0: a step as an AND makes it, 1: a step as an OR makes it, 0.5: a count). A file with conditions crosses something smaller than the two gate lines, named in the notation of the swap table (Dproj@arg2+nl+use:26: only the coordinate along the held-out direction D of the middle gate's value, at the second operand and the newline of the middle gate's line and at the token naming the gate in the last line, from layer 26 on, is set to what it is in the unedited run of assignment y, and everything else is left to the model); 'gate lines' in the headers then stands for that.

lm_depth2_cross_coder14b_q5.json: Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf; 24 cells; the unedited runs differ from the saved logit differences by at most 0.0000.

| form | c | last gate | cells | share: direct (mean over cells ± s.e.) | share: gate lines | share: not additive | direct, by number of operands at 1 | t | t per cell: median (quartiles) | gate lines, by number of operands at 1 | t | t per cell: median (quartiles) | unedited (diagonal) | t |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | 0 | open | 12 | 0.261 ± 0.032 | 0.585 ± 0.034 | 0.154 ± 0.006 | -3.63 / +0.55 / +2.54 | +0.68 | +0.67 (+0.64 to +0.75) | -3.17 / -1.28 / +5.73 | +0.21 | +0.22 (+0.13 to +0.31) | -4.96 / -1.61 / +8.19 | +0.25 |
| OR>AND | 1 | open | 12 | 0.746 ± 0.037 | 0.186 ± 0.030 | 0.067 ± 0.010 | -3.82 / +0.67 / +2.47 | +0.71 | +0.72 (+0.66 to +0.74) | -1.89 / +0.61 / +0.67 | +0.98 | +0.92 (+0.87 to +1.15) | -5.91 / +1.63 / +2.65 | +0.88 |

AND>OR|c=0: mean logit difference; rows: the input lines say (a, b); columns: the gate lines say (a, b)

| input lines | gate lines 00 | 01 | 10 | 11 |
|---|---|---|---|---|
| 00 | -7.23 | -7.29 | -7.30 | -5.46 |
| 01 | -6.29 | -3.22 | -5.43 | +5.06 |
| 10 | -6.30 | -5.05 | -4.56 | +4.69 |
| 11 | -5.58 | -0.37 | -2.53 | +5.91 |

OR>AND|c=1: mean logit difference; rows: the input lines say (a, b); columns: the gate lines say (a, b)

| input lines | gate lines 00 | 01 | 10 | 11 |
|---|---|---|---|---|
| 00 | -3.06 | -0.39 | -0.13 | -0.38 |
| 01 | +1.30 | +4.44 | +4.06 | +4.30 |
| 10 | +0.98 | +3.87 | +4.54 | +4.54 |
| 11 | +4.53 | +5.55 | +5.58 | +5.51 |

The same by the number of operands at 1 that each side says (the two single-operand rows and columns averaged; where both sides say one operand, the column 'one' is the same operand and the next column the other one). Bold: the unedited model.

AND>OR|c=0:

| the input lines say | the gate lines say none | one | one, the other operand | both |
|---|---|---|---|---|
| none | **-7.23** | -7.29 |  | -5.46 |
| one | -6.30 | **-3.89** | -5.24 | +4.87 |
| both | -5.58 | -1.45 |  | **+5.91** |

OR>AND|c=1:

| the input lines say | the gate lines say none | one | one, the other operand | both |
|---|---|---|---|---|
| none | **-3.06** | -0.26 |  | -0.38 |
| one | +1.14 | **+4.49** | +3.97 | +4.42 |
| both | +4.53 | +5.57 |  | **+5.51** |

Do the two sides add? The effect of each side, both operands at 1 minus none, by what the other side says (mean over the cells ± standard error over the cells; under a sum the three numbers of a row are equal), and in brackets where the one-operand level lies between none and both (0: as an AND of the operands would put it, 1: as an OR would, from the mean table). For comparison, the two-way split of a table that is 1 only where the column says both and the row says at least one operand at 1, and 0 elsewhere, gives the shares 0.077 / 0.692 / 0.231 (direct / written part / not additive).

AND>OR|c=0:

| effect, both minus none, of | ... none | ... one | ... both |
|---|---|---|---|
| the input lines (rows), where the gate lines say ... | +1.65 ± 0.23 (0.57) | +5.84 ± 0.67 (0.47) | +11.37 ± 0.30 (0.91) |
| gate lines (columns), where the input lines say ... | +1.78 ± 0.25 (-0.03) | +11.17 ± 0.27 (0.16) | +11.50 ± 0.33 (0.36) |

AND>OR|c=0: runs with a positive logit difference (answer 1), of all runs of the entry:

| the input lines say | the gate lines say none | one | both |
|---|---|---|---|
| none | 0 of 12 | 0 of 24 | 0 of 12 |
| one | 0 of 24 | 3 of 48 | 23 of 24 |
| both | 0 of 12 | 9 of 24 | 12 of 12 |

In the 72 runs in which the two sides give the gate different values, the sign of the logit difference is that of the gate's value by the gate lines in 0.69 and by the input lines in 0.31.

OR>AND|c=1:

| effect, both minus none, of | ... none | ... one | ... both |
|---|---|---|---|
| the input lines (rows), where the gate lines say ... | +7.59 ± 0.57 (0.55) | +5.83 ± 0.56 (0.77) | +5.88 ± 0.53 (0.82) |
| gate lines (columns), where the input lines say ... | +2.68 ± 0.88 (1.04) | +3.28 ± 0.58 (0.94) | +0.98 ± 0.20 (1.06) |

OR>AND|c=1: runs with a positive logit difference (answer 1), of all runs of the entry:

| the input lines say | the gate lines say none | one | both |
|---|---|---|---|
| none | 0 of 12 | 13 of 24 | 5 of 12 |
| one | 18 of 24 | 48 of 48 | 24 of 24 |
| both | 12 of 12 | 24 of 24 | 12 of 12 |

In the 72 runs in which the two sides give the gate different values, the sign of the logit difference is that of the gate's value by the gate lines in 0.33 and by the input lines in 0.67.

Shift of the logit difference from the unedited prompt (mean over the cells, standard error over the cells in brackets), by the assignment of the prompt and the assignment whose states or coordinates are written:

AND>OR|c=0 (12 cells):

| the prompt says | written: the states of the gate lines in the prompt that says | shift | unedited difference between the two prompts | ratio |
|---|---|---|---|---|
| none | one | -0.06 (0.12) | +3.35 | -0.02 |
| none | both | +1.78 (0.25) | +13.15 | 0.14 |
| one | none | -2.41 (0.42) | -3.35 | 0.72 |
| one | the other one | -1.36 (0.28) | +0.00 | – |
| one | both | +8.76 (0.48) | +9.80 | 0.89 |
| both | one | -7.36 (0.64) | -9.80 | 0.75 |
| both | none | -11.50 (0.33) | -13.15 | 0.87 |

OR>AND|c=1 (12 cells):

| the prompt says | written: the states of the gate lines in the prompt that says | shift | unedited difference between the two prompts | ratio |
|---|---|---|---|---|
| none | one | +2.80 (0.48) | +7.55 | 0.37 |
| none | both | +2.68 (0.88) | +8.56 | 0.31 |
| one | none | -3.35 (0.52) | -7.55 | 0.44 |
| one | the other one | -0.52 (0.09) | +0.00 | – |
| one | both | -0.07 (0.09) | +1.02 | -0.07 |
| both | one | +0.06 (0.06) | -1.02 | -0.06 |
| both | none | -0.98 (0.20) | -8.56 | 0.11 |

lm_depth2_cross_coder14b_q5_coord.json: Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf; 24 cells; the unedited runs differ from the saved logit differences by at most 0.0000.

Crossed: Dproj@arg2+nl+use:26. The prompt's own values written back change the logit difference by at most 0.1010 (run in the first two cells).

| form | c | last gate | cells | share: direct (mean over cells ± s.e.) | share: the written part | share: not additive | direct, by number of operands at 1 | t | t per cell: median (quartiles) | the written part, by number of operands at 1 | t | t per cell: median (quartiles) | unedited (diagonal) | t |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| AND>OR | 0 | open | 12 | 0.927 ± 0.012 | 0.041 ± 0.007 | 0.033 ± 0.006 | -5.37 / -0.90 / +7.18 | +0.36 | +0.34 (+0.28 to +0.44) | -0.03 / -0.73 / +1.49 | -0.47 | -0.44 (-0.75 to -0.36) | -4.96 / -1.61 / +8.19 | +0.25 |
| OR>AND | 1 | open | 12 | 0.976 ± 0.006 | 0.016 ± 0.004 | 0.008 ± 0.003 | -5.18 / +1.30 / +2.57 | +0.84 | +0.83 (+0.79 to +0.88) | -0.63 / +0.25 / +0.12 | +1.17 | +1.18 (+1.09 to +1.41) | -5.91 / +1.63 / +2.65 | +0.88 |

AND>OR|c=0: mean logit difference; rows: the input lines say (a, b); columns: the written part says (a, b)

| input lines | the written part 00 | 01 | 10 | 11 |
|---|---|---|---|---|
| 00 | -7.23 | -7.31 | -7.39 | -7.19 |
| 01 | -2.62 | -3.22 | -4.41 | +0.54 |
| 10 | -3.38 | -3.93 | -4.56 | -0.92 |
| 11 | +5.50 | +5.23 | +4.44 | +5.91 |

OR>AND|c=1: mean logit difference; rows: the input lines say (a, b); columns: the written part says (a, b)

| input lines | the written part 00 | 01 | 10 | 11 |
|---|---|---|---|---|
| 00 | -3.06 | -1.82 | -2.05 | -2.23 |
| 01 | +3.20 | +4.44 | +4.25 | +4.15 |
| 10 | +3.69 | +4.65 | +4.54 | +4.61 |
| 11 | +5.20 | +5.57 | +5.55 | +5.51 |

The same by the number of operands at 1 that each side says (the two single-operand rows and columns averaged; where both sides say one operand, the column 'one' is the same operand and the next column the other one). Bold: the unedited model.

AND>OR|c=0:

| the input lines say | the written part says none | one | one, the other operand | both |
|---|---|---|---|---|
| none | **-7.23** | -7.35 |  | -7.19 |
| one | -3.00 | **-3.89** | -4.17 | -0.19 |
| both | +5.50 | +4.83 |  | **+5.91** |

OR>AND|c=1:

| the input lines say | the written part says none | one | one, the other operand | both |
|---|---|---|---|---|
| none | **-3.06** | -1.94 |  | -2.23 |
| one | +3.44 | **+4.49** | +4.45 | +4.38 |
| both | +5.20 | +5.56 |  | **+5.51** |

Do the two sides add? The effect of each side, both operands at 1 minus none, by what the other side says (mean over the cells ± standard error over the cells; under a sum the three numbers of a row are equal), and in brackets where the one-operand level lies between none and both (0: as an AND of the operands would put it, 1: as an OR would, from the mean table). For comparison, the two-way split of a table that is 1 only where the column says both and the row says at least one operand at 1, and 0 elsewhere, gives the shares 0.077 / 0.692 / 0.231 (direct / written part / not additive).

AND>OR|c=0:

| effect, both minus none, of | ... none | ... one | ... both |
|---|---|---|---|
| the input lines (rows), where the written part says ... | +12.73 ± 0.21 (0.33) | +12.19 ± 0.34 (0.27) | +13.10 ± 0.18 (0.53) |
| the written part (columns), where the input lines say ... | +0.05 ± 0.03 (-2.51) | +2.81 ± 0.40 (-0.37) | +0.42 ± 0.08 (-1.59) |

AND>OR|c=0: runs with a positive logit difference (answer 1), of all runs of the entry:

| the input lines say | the written part says none | one | both |
|---|---|---|---|
| none | 0 of 12 | 0 of 24 | 0 of 12 |
| one | 6 of 24 | 6 of 48 | 11 of 24 |
| both | 12 of 12 | 24 of 24 | 12 of 12 |

In the 72 runs in which the two sides give the gate different values, the sign of the logit difference is that of the gate's value by the written part in 0.15 and by the input lines in 0.85.

OR>AND|c=1:

| effect, both minus none, of | ... none | ... one | ... both |
|---|---|---|---|
| the input lines (rows), where the written part says ... | +8.26 ± 0.56 (0.79) | +7.50 ± 0.54 (0.85) | +7.74 ± 0.52 (0.85) |
| the written part (columns), where the input lines say ... | +0.82 ± 0.18 (1.36) | +0.94 ± 0.21 (1.09) | +0.31 ± 0.07 (1.17) |

OR>AND|c=1: runs with a positive logit difference (answer 1), of all runs of the entry:

| the input lines say | the written part says none | one | both |
|---|---|---|---|
| none | 0 of 12 | 2 of 24 | 1 of 12 |
| one | 24 of 24 | 48 of 48 | 24 of 24 |
| both | 12 of 12 | 24 of 24 | 12 of 12 |

In the 72 runs in which the two sides give the gate different values, the sign of the logit difference is that of the gate's value by the written part in 0.04 and by the input lines in 0.96.

Shift of the logit difference from the unedited prompt (mean over the cells, standard error over the cells in brackets), by the assignment of the prompt and the assignment whose states or coordinates are written:

AND>OR|c=0 (12 cells):

| the prompt says | written: what that part holds in the prompt that says | shift | unedited difference between the two prompts | ratio |
|---|---|---|---|---|
| none | one | -0.12 (0.03) | +3.35 | -0.04 |
| none | both | +0.05 (0.03) | +13.15 | 0.00 |
| one | none | +0.89 (0.13) | -3.35 | -0.26 |
| one | the other one | -0.28 (0.18) | +0.00 | – |
| one | both | +3.70 (0.33) | +9.80 | 0.38 |
| both | one | -1.08 (0.25) | -9.80 | 0.11 |
| both | none | -0.42 (0.08) | -13.15 | 0.03 |

OR>AND|c=1 (12 cells):

| the prompt says | written: what that part holds in the prompt that says | shift | unedited difference between the two prompts | ratio |
|---|---|---|---|---|
| none | one | +1.12 (0.27) | +7.55 | 0.15 |
| none | both | +0.82 (0.18) | +8.56 | 0.10 |
| one | none | -1.05 (0.18) | -7.55 | 0.14 |
| one | the other one | -0.04 (0.04) | +0.00 | – |
| one | both | -0.11 (0.06) | +1.02 | -0.11 |
| both | one | +0.05 (0.02) | -1.02 | -0.05 |
| both | none | -0.31 (0.07) | -8.56 | 0.04 |

do(input) at a use site: Iproj@midarg1:16. At the token that names the middle gate's first operand, from layer 16 on, the coordinate along the direction of 'the value of the named input' is set to what it is in the prompt with that operand flipped (the other operand unchanged); the direction is the effect of c's value on the token naming c in the last gate's line, summed over the placements in which c is another input line than the one named at the edited token. The prompt's own values written back change the logit difference by at most 0.5181 and the read-offs by at most 0.0309 gaps (first two cells). 'Shift' is the change of the logit difference (mean over cells, standard error over cells in brackets), 'really flipped' the unedited difference between the prompt with the operand flipped and the prompt, 'ratio' the first over the second (sums over cells). The read-offs are of the middle gate's value, on its held-out direction D, in units of the gap between the gate's two values: after the edit, and in brackets for the really flipped prompt.

AND>OR|c=0:

| operands at 1: before → after the flip | the gate's value | cells | shift | really flipped | ratio | read-off at the newline of the gate's line, layer 28 | read-off at the newline of the gate's line, layer 30 | read-off at the newline of the gate's line, layer 34 | read-off at the newline of the gate's line, layer 40 | read-off at the token naming the gate, layer 28 | read-off at the token naming the gate, layer 30 | read-off at the token naming the gate, layer 34 | read-off at the token naming the gate, layer 40 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| none → one | stays | 12 | +0.05 (0.06) | +2.68 | 0.02 | -0.09 (-0.50) | -0.03 (-0.43) | -0.03 (-0.49) | -0.02 (-0.68) | -0.08 (-0.56) | -0.04 (-0.48) | -0.02 (-0.43) | -0.02 (-0.44) |
| one → none | stays | 12 | -1.20 (0.48) | -2.68 | 0.45 | +0.00 (+0.50) | -0.03 (+0.43) | -0.04 (+0.49) | -0.02 (+0.68) | -0.06 (+0.56) | -0.03 (+0.48) | -0.02 (+0.43) | -0.01 (+0.44) |
| one → both | changes | 12 | +5.74 (0.71) | +9.13 | 0.63 | +0.65 (+1.06) | +0.66 (+1.13) | +0.64 (+1.10) | +0.65 (+1.05) | +0.64 (+1.00) | +0.80 (+1.20) | +0.75 (+1.16) | +0.74 (+1.14) |
| both → one | changes | 12 | -3.22 (0.71) | -9.13 | 0.35 | -1.04 (-1.06) | -1.08 (-1.13) | -1.07 (-1.10) | -1.14 (-1.05) | -0.97 (-1.00) | -1.22 (-1.20) | -1.14 (-1.16) | -1.12 (-1.14) |

OR>AND|c=1:

| operands at 1: before → after the flip | the gate's value | cells | shift | really flipped | ratio | read-off at the newline of the gate's line, layer 28 | read-off at the newline of the gate's line, layer 30 | read-off at the newline of the gate's line, layer 34 | read-off at the newline of the gate's line, layer 40 | read-off at the token naming the gate, layer 28 | read-off at the token naming the gate, layer 30 | read-off at the token naming the gate, layer 34 | read-off at the token naming the gate, layer 40 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| none → one | changes | 12 | +1.46 (0.37) | +7.60 | 0.19 | +0.44 (+0.67) | +0.52 (+0.76) | +0.54 (+0.80) | +0.57 (+0.77) | +0.43 (+0.63) | +0.55 (+0.74) | +0.53 (+0.76) | +0.54 (+0.76) |
| one → none | changes | 12 | -2.07 (0.47) | -7.60 | 0.27 | -0.44 (-0.67) | -0.45 (-0.76) | -0.49 (-0.80) | -0.51 (-0.77) | -0.42 (-0.63) | -0.45 (-0.74) | -0.46 (-0.76) | -0.47 (-0.76) |
| one → both | stays | 12 | -0.44 (0.08) | +1.07 | -0.41 | +0.03 (-0.04) | -0.02 (-0.15) | -0.01 (-0.19) | -0.02 (-0.15) | +0.07 (-0.02) | +0.00 (-0.10) | +0.01 (-0.12) | +0.00 (-0.19) |
| both → one | stays | 12 | -0.12 (0.05) | -1.07 | 0.12 | -0.11 (+0.04) | -0.08 (+0.15) | -0.08 (+0.19) | -0.07 (+0.15) | -0.13 (+0.02) | -0.08 (+0.10) | -0.08 (+0.12) | -0.07 (+0.19) |

do(input) at a use site: Iproj@arg2:16. At the token that names the middle gate's second operand, from layer 16 on, the coordinate along the direction of 'the value of the named input' is set to what it is in the prompt with that operand flipped (the other operand unchanged); the direction is the effect of c's value on the token naming c in the last gate's line, summed over the placements in which c is another input line than the one named at the edited token. The prompt's own values written back change the logit difference by at most 0.1211 and the read-offs by at most 0.0115 gaps (first two cells). 'Shift' is the change of the logit difference (mean over cells, standard error over cells in brackets), 'really flipped' the unedited difference between the prompt with the operand flipped and the prompt, 'ratio' the first over the second (sums over cells). The read-offs are of the middle gate's value, on its held-out direction D, in units of the gap between the gate's two values: after the edit, and in brackets for the really flipped prompt.

AND>OR|c=0:

| operands at 1: before → after the flip | the gate's value | cells | shift | really flipped | ratio | read-off at the newline of the gate's line, layer 28 | read-off at the newline of the gate's line, layer 30 | read-off at the newline of the gate's line, layer 34 | read-off at the newline of the gate's line, layer 40 | read-off at the token naming the gate, layer 28 | read-off at the token naming the gate, layer 30 | read-off at the token naming the gate, layer 34 | read-off at the token naming the gate, layer 40 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| none → one | stays | 12 | +0.14 (0.07) | +4.02 | 0.03 | +0.13 (-0.28) | +0.13 (-0.31) | +0.14 (-0.37) | +0.15 (-0.54) | +0.22 (-0.27) | +0.17 (-0.30) | +0.15 (-0.27) | +0.15 (-0.28) |
| one → none | stays | 12 | -2.52 (0.62) | -4.02 | 0.63 | -0.16 (+0.28) | -0.12 (+0.31) | -0.13 (+0.37) | -0.13 (+0.54) | -0.24 (+0.27) | -0.17 (+0.30) | -0.14 (+0.27) | -0.14 (+0.28) |
| one → both | changes | 12 | +6.43 (0.67) | +10.47 | 0.61 | +0.86 (+1.28) | +0.85 (+1.26) | +0.84 (+1.23) | +0.85 (+1.20) | +0.88 (+1.29) | +0.98 (+1.39) | +0.93 (+1.31) | +0.91 (+1.29) |
| both → one | changes | 12 | -4.54 (0.96) | -10.47 | 0.43 | -1.23 (-1.28) | -1.21 (-1.26) | -1.21 (-1.23) | -1.26 (-1.20) | -1.28 (-1.29) | -1.41 (-1.39) | -1.31 (-1.31) | -1.29 (-1.29) |

OR>AND|c=1:

| operands at 1: before → after the flip | the gate's value | cells | shift | really flipped | ratio | read-off at the newline of the gate's line, layer 28 | read-off at the newline of the gate's line, layer 30 | read-off at the newline of the gate's line, layer 34 | read-off at the newline of the gate's line, layer 40 | read-off at the token naming the gate, layer 28 | read-off at the token naming the gate, layer 30 | read-off at the token naming the gate, layer 34 | read-off at the token naming the gate, layer 40 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| none → one | changes | 12 | +1.92 (0.43) | +7.49 | 0.26 | +0.47 (+0.66) | +0.59 (+0.77) | +0.61 (+0.80) | +0.66 (+0.76) | +0.53 (+0.66) | +0.67 (+0.80) | +0.65 (+0.82) | +0.67 (+0.83) |
| one → none | changes | 12 | -2.18 (0.47) | -7.49 | 0.29 | -0.52 (-0.66) | -0.62 (-0.77) | -0.65 (-0.80) | -0.68 (-0.76) | -0.53 (-0.66) | -0.61 (-0.80) | -0.61 (-0.82) | -0.64 (-0.83) |
| one → both | stays | 12 | -0.23 (0.13) | +0.97 | -0.24 | -0.00 (-0.05) | -0.02 (-0.14) | -0.02 (-0.19) | -0.03 (-0.15) | +0.10 (+0.02) | +0.05 (-0.04) | +0.03 (-0.07) | +0.03 (-0.12) |
| both → one | stays | 12 | -0.02 (0.04) | -0.97 | 0.02 | -0.06 (+0.05) | -0.06 (+0.14) | -0.06 (+0.19) | -0.06 (+0.15) | -0.13 (-0.02) | -0.12 (+0.04) | -0.12 (+0.07) | -0.12 (+0.12) |

do(input) at a use site: Iset@midarg1:16. At the token that names the middle gate's first operand, from layer 16 on, the whole state of the token is taken from the prompt with that operand flipped. The prompt's own values written back change the logit difference by at most 0.0000 and the read-offs by at most 0.0000 gaps (first two cells). 'Shift' is the change of the logit difference (mean over cells, standard error over cells in brackets), 'really flipped' the unedited difference between the prompt with the operand flipped and the prompt, 'ratio' the first over the second (sums over cells). The read-offs are of the middle gate's value, on its held-out direction D, in units of the gap between the gate's two values: after the edit, and in brackets for the really flipped prompt.

AND>OR|c=0:

| operands at 1: before → after the flip | the gate's value | cells | shift | really flipped | ratio | read-off at the newline of the gate's line, layer 28 | read-off at the newline of the gate's line, layer 30 | read-off at the newline of the gate's line, layer 34 | read-off at the newline of the gate's line, layer 40 | read-off at the token naming the gate, layer 28 | read-off at the token naming the gate, layer 30 | read-off at the token naming the gate, layer 34 | read-off at the token naming the gate, layer 40 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| none → one | stays | 12 | -0.02 (0.04) | +2.68 | -0.01 | -0.17 (-0.50) | -0.09 (-0.43) | -0.07 (-0.49) | -0.07 (-0.68) | -0.16 (-0.56) | -0.10 (-0.48) | -0.08 (-0.43) | -0.08 (-0.44) |
| one → none | stays | 12 | -1.47 (0.52) | -2.68 | 0.55 | -0.01 (+0.50) | -0.04 (+0.43) | -0.06 (+0.49) | -0.04 (+0.68) | -0.10 (+0.56) | -0.03 (+0.48) | -0.01 (+0.43) | -0.01 (+0.44) |
| one → both | changes | 12 | +7.68 (0.69) | +9.13 | 0.84 | +0.83 (+1.06) | +0.89 (+1.13) | +0.89 (+1.10) | +0.91 (+1.05) | +0.84 (+1.00) | +1.03 (+1.20) | +0.96 (+1.16) | +0.94 (+1.14) |
| both → one | changes | 12 | -3.84 (0.67) | -9.13 | 0.42 | -1.06 (-1.06) | -1.14 (-1.13) | -1.14 (-1.10) | -1.20 (-1.05) | -1.00 (-1.00) | -1.28 (-1.20) | -1.19 (-1.16) | -1.17 (-1.14) |

OR>AND|c=1:

| operands at 1: before → after the flip | the gate's value | cells | shift | really flipped | ratio | read-off at the newline of the gate's line, layer 28 | read-off at the newline of the gate's line, layer 30 | read-off at the newline of the gate's line, layer 34 | read-off at the newline of the gate's line, layer 40 | read-off at the token naming the gate, layer 28 | read-off at the token naming the gate, layer 30 | read-off at the token naming the gate, layer 34 | read-off at the token naming the gate, layer 40 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| none → one | changes | 12 | +3.12 (0.52) | +7.60 | 0.41 | +0.61 (+0.67) | +0.71 (+0.76) | +0.74 (+0.80) | +0.79 (+0.77) | +0.57 (+0.63) | +0.71 (+0.74) | +0.70 (+0.76) | +0.71 (+0.76) |
| one → none | changes | 12 | -2.31 (0.52) | -7.60 | 0.30 | -0.55 (-0.67) | -0.59 (-0.76) | -0.63 (-0.80) | -0.65 (-0.77) | -0.49 (-0.63) | -0.58 (-0.74) | -0.57 (-0.76) | -0.58 (-0.76) |
| one → both | stays | 12 | -0.05 (0.13) | +1.07 | -0.05 | -0.01 (-0.04) | -0.06 (-0.15) | -0.06 (-0.19) | -0.07 (-0.15) | +0.06 (-0.02) | -0.02 (-0.10) | -0.02 (-0.12) | -0.05 (-0.19) |
| both → one | stays | 12 | -0.08 (0.05) | -1.07 | 0.07 | -0.08 (+0.04) | -0.00 (+0.15) | +0.00 (+0.19) | +0.02 (+0.15) | -0.08 (+0.02) | -0.02 (+0.10) | -0.01 (+0.12) | +0.02 (+0.19) |

### Larger models: three-level chains, the three variables one after the other

768 prompts: out = G3(v2, d), v2 = G2(v1, c), v1 = G1(a, b) over four inputs, every choice of AND and OR for the three gates, the six pairs of input lines for (a, b), all 16 assignments. For each variable the direction is built as for the two-level circuits: the pair term of the variable's two operands with its gate word AND minus that with OR, summed over the placements on another pair of input lines; for v1 and v2 it is taken from the prompts in which the next gate hides the variable, so that nothing computed from the variable is mixed into it. Each cell gives: the area under the curve of one threshold on the projection over both gate words / the share of the projection's variance over the four operand cells that the gate's value accounts for with the word AND / with the word OR (1 for a stored value; 0.67 for a count of the two operands).

lm_depth3_coder14b_q5.json: accuracy 0.990 over 768 prompts (0 ties); by form AND>AND>AND 1.00, AND>AND>OR 1.00, AND>OR>AND 0.98, AND>OR>OR 1.00, OR>AND>AND 1.00, OR>AND>OR 0.94, OR>OR>AND 1.00, OR>OR>OR 1.00; groups of 16 assignments with every answer right: 40 of 48; mean absolute logit difference 5.74.

v1 = G1(a, b), the first gate:

| token | layer 24 | layer 26 | layer 28 | layer 30 | layer 32 | layer 34 | layer 36 | layer 38 | layer 40 | layer 42 | layer 44 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| line of v1: second operand | 0.89 / 0.52 / 0.70 | 0.98 / 0.57 / 0.62 | 1.00 / 0.73 / 0.60 | 1.00 / 0.84 / 0.58 | 1.00 / 0.85 / 0.59 | 1.00 / 0.86 / 0.55 | 1.00 / 0.86 / 0.54 | 1.00 / 0.85 / 0.56 | 1.00 / 0.85 / 0.54 | 1.00 / 0.85 / 0.50 | 1.00 / 0.85 / 0.48 | 1.00 / 0.84 / 0.54 |
| line of v1: newline | 0.91 / 0.65 / 0.68 | 0.93 / 0.80 / 0.75 | 1.00 / 0.97 / 0.96 | 1.00 / 0.98 / 0.97 | 1.00 / 0.98 / 0.97 | 1.00 / 0.98 / 0.97 | 1.00 / 0.98 / 0.97 | 1.00 / 0.97 / 0.97 | 1.00 / 0.95 / 0.97 | 1.00 / 0.92 / 0.96 | 0.99 / 0.85 / 0.95 | 0.87 / 0.53 / 0.83 |
| line of v2: token naming v1 | 0.89 / 0.66 / 0.57 | 0.93 / 0.78 / 0.68 | 0.99 / 0.95 / 0.97 | 1.00 / 0.97 / 0.98 | 1.00 / 0.97 / 0.98 | 1.00 / 0.97 / 0.98 | 1.00 / 0.97 / 0.98 | 1.00 / 0.97 / 0.98 | 1.00 / 0.97 / 0.98 | 1.00 / 0.97 / 0.98 | 1.00 / 0.98 / 0.98 | 1.00 / 0.98 / 0.97 |
| line of v2: second operand (names c) | 0.86 / 0.57 / 0.46 | 0.94 / 0.75 / 0.70 | 0.97 / 0.87 / 0.93 | 0.98 / 0.92 / 0.95 | 0.99 / 0.94 / 0.95 | 0.99 / 0.95 / 0.94 | 0.99 / 0.95 / 0.93 | 1.00 / 0.96 / 0.93 | 1.00 / 0.96 / 0.92 | 0.99 / 0.96 / 0.92 | 0.99 / 0.97 / 0.88 | 0.94 / 0.93 / 0.77 |
| line of v2: newline | 0.51 / 0.44 / 0.42 | 0.82 / 0.68 / 0.46 | 0.90 / 0.77 / 0.80 | 0.96 / 0.88 / 0.88 | 0.97 / 0.90 / 0.88 | 0.98 / 0.89 / 0.86 | 0.97 / 0.90 / 0.85 | 0.95 / 0.86 / 0.76 | 0.90 / 0.81 / 0.59 | 0.85 / 0.73 / 0.36 | 0.80 / 0.64 / 0.23 | 0.75 / 0.55 / 0.22 |
| last line: token naming v2 | 0.71 / 0.58 / 0.44 | 0.74 / 0.65 / 0.52 | 0.77 / 0.76 / 0.54 | 0.86 / 0.84 / 0.73 | 0.86 / 0.84 / 0.76 | 0.87 / 0.85 / 0.77 | 0.87 / 0.84 / 0.76 | 0.87 / 0.84 / 0.75 | 0.88 / 0.84 / 0.78 | 0.88 / 0.85 / 0.80 | 0.91 / 0.86 / 0.84 | 0.90 / 0.83 / 0.83 |
| last line: newline | 0.36 / 0.50 / 0.54 | 0.71 / 0.58 / 0.52 | 0.82 / 0.77 / 0.50 | 0.86 / 0.85 / 0.66 | 0.88 / 0.87 / 0.71 | 0.87 / 0.86 / 0.68 | 0.85 / 0.83 / 0.54 | 0.84 / 0.79 / 0.52 | 0.84 / 0.77 / 0.50 | 0.81 / 0.76 / 0.49 | 0.80 / 0.76 / 0.48 | 0.80 / 0.76 / 0.49 |
| `answer` | 0.42 / 0.31 / 0.72 | 0.26 / 0.36 / 0.70 | 0.69 / 0.62 / 0.53 | 0.75 / 0.73 / 0.59 | 0.74 / 0.88 / 0.71 | 0.73 / 0.91 / 0.78 | 0.73 / 0.91 / 0.80 | 0.72 / 0.91 / 0.82 | 0.71 / 0.91 / 0.83 | 0.71 / 0.91 / 0.84 | 0.70 / 0.91 / 0.85 | 0.70 / 0.90 / 0.85 |
| `:` of answer | 0.38 / 0.49 / 0.48 | 0.66 / 0.69 / 0.61 | 0.75 / 0.85 / 0.74 | 0.79 / 0.92 / 0.83 | 0.76 / 0.93 / 0.81 | 0.74 / 0.92 / 0.88 | 0.72 / 0.89 / 0.92 | 0.71 / 0.86 / 0.94 | 0.71 / 0.89 / 0.94 | 0.70 / 0.88 / 0.95 | 0.69 / 0.87 / 0.95 | 0.69 / 0.87 / 0.96 |

v2 = G2(v1, c), the second gate:

| token | layer 24 | layer 26 | layer 28 | layer 30 | layer 32 | layer 34 | layer 36 | layer 38 | layer 40 | layer 42 | layer 44 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| line of v2: second operand (names c) | 0.82 / 0.44 / 0.76 | 0.85 / 0.34 / 0.54 | 0.96 / 0.64 / 0.52 | 0.98 / 0.74 / 0.49 | 0.98 / 0.74 / 0.48 | 0.98 / 0.71 / 0.41 | 0.97 / 0.70 / 0.35 | 0.97 / 0.66 / 0.33 | 0.95 / 0.63 / 0.28 | 0.95 / 0.63 / 0.25 | 0.94 / 0.65 / 0.26 | 0.90 / 0.62 / 0.17 |
| line of v2: newline | 0.81 / 0.50 / 0.75 | 0.86 / 0.69 / 0.81 | 0.98 / 0.65 / 0.87 | 0.98 / 0.67 / 0.88 | 0.97 / 0.69 / 0.85 | 0.97 / 0.69 / 0.86 | 0.97 / 0.71 / 0.86 | 0.96 / 0.69 / 0.87 | 0.95 / 0.67 / 0.85 | 0.94 / 0.64 / 0.83 | 0.91 / 0.60 / 0.77 | 0.87 / 0.58 / 0.67 |
| last line: token naming v2 | 0.77 / 0.41 / 0.61 | 0.82 / 0.53 / 0.33 | 0.94 / 0.70 / 0.88 | 0.95 / 0.66 / 0.83 | 0.96 / 0.69 / 0.84 | 0.97 / 0.73 / 0.82 | 0.97 / 0.74 / 0.83 | 0.96 / 0.74 / 0.82 | 0.97 / 0.74 / 0.80 | 0.97 / 0.75 / 0.82 | 0.97 / 0.77 / 0.85 | 0.96 / 0.77 / 0.86 |
| last line: second operand (names d) | 0.73 / 0.50 / 0.65 | 0.63 / 0.38 / 0.60 | 0.80 / 0.67 / 0.82 | 0.88 / 0.70 / 0.83 | 0.91 / 0.74 / 0.86 | 0.89 / 0.79 / 0.89 | 0.90 / 0.81 / 0.88 | 0.90 / 0.82 / 0.89 | 0.90 / 0.83 / 0.88 | 0.90 / 0.84 / 0.87 | 0.89 / 0.83 / 0.85 | 0.84 / 0.78 / 0.62 |
| last line: newline | 0.51 / 0.40 / 0.53 | 0.55 / 0.32 / 0.41 | 0.88 / 0.73 / 0.83 | 0.92 / 0.80 / 0.79 | 0.91 / 0.80 / 0.78 | 0.91 / 0.82 / 0.75 | 0.84 / 0.78 / 0.77 | 0.84 / 0.78 / 0.78 | 0.85 / 0.78 / 0.81 | 0.85 / 0.77 / 0.83 | 0.88 / 0.74 / 0.87 | 0.81 / 0.71 / 0.78 |
| `answer` | 0.34 / 0.44 / 0.63 | 0.36 / 0.43 / 0.57 | 0.72 / 0.73 / 0.59 | 0.80 / 0.84 / 0.74 | 0.85 / 0.82 / 0.83 | 0.86 / 0.82 / 0.84 | 0.85 / 0.83 / 0.86 | 0.84 / 0.83 / 0.87 | 0.84 / 0.83 / 0.88 | 0.84 / 0.83 / 0.88 | 0.83 / 0.83 / 0.88 | 0.84 / 0.83 / 0.88 |
| `:` of answer | 0.73 / 0.30 / 0.59 | 0.84 / 0.67 / 0.54 | 0.82 / 0.79 / 0.79 | 0.87 / 0.84 / 0.74 | 0.90 / 0.84 / 0.79 | 0.90 / 0.84 / 0.77 | 0.89 / 0.83 / 0.77 | 0.89 / 0.79 / 0.74 | 0.88 / 0.82 / 0.81 | 0.88 / 0.74 / 0.79 | 0.87 / 0.70 / 0.78 | 0.84 / 0.63 / 0.73 |

out = G3(v2, d), the output:

| token | layer 24 | layer 26 | layer 28 | layer 30 | layer 32 | layer 34 | layer 36 | layer 38 | layer 40 | layer 42 | layer 44 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| last line: second operand (names d) | 0.85 / 0.31 / 0.76 | 0.90 / 0.45 / 0.41 | 0.90 / 0.57 / 0.40 | 0.92 / 0.73 / 0.41 | 0.94 / 0.73 / 0.48 | 0.96 / 0.68 / 0.34 | 0.95 / 0.59 / 0.23 | 0.95 / 0.57 / 0.22 | 0.94 / 0.54 / 0.20 | 0.94 / 0.55 / 0.16 | 0.92 / 0.57 / 0.14 | 0.82 / 0.54 / 0.11 |
| last line: newline | 0.85 / 0.63 / 0.57 | 0.88 / 0.55 / 0.56 | 0.96 / 0.59 / 0.77 | 0.96 / 0.66 / 0.83 | 0.96 / 0.68 / 0.82 | 0.96 / 0.66 / 0.80 | 0.97 / 0.70 / 0.82 | 0.96 / 0.71 / 0.79 | 0.96 / 0.72 / 0.80 | 0.95 / 0.76 / 0.86 | 0.94 / 0.78 / 0.89 | 0.92 / 0.81 / 0.92 |
| `answer` | 0.33 / 0.30 / 0.77 | 0.26 / 0.40 / 0.59 | 0.94 / 0.65 / 0.85 | 0.97 / 0.69 / 0.87 | 0.99 / 0.81 / 0.89 | 1.00 / 0.83 / 0.93 | 1.00 / 0.82 / 0.94 | 1.00 / 0.82 / 0.94 | 1.00 / 0.82 / 0.94 | 1.00 / 0.82 / 0.95 | 1.00 / 0.83 / 0.95 | 1.00 / 0.82 / 0.95 |
| `:` of answer | 0.80 / 0.45 / 0.85 | 0.92 / 0.71 / 0.84 | 0.96 / 0.85 / 0.93 | 0.99 / 0.90 / 0.94 | 1.00 / 0.87 / 0.98 | 1.00 / 0.87 / 0.99 | 1.00 / 0.89 / 0.99 | 1.00 / 0.92 / 1.00 | 1.00 / 0.94 / 1.00 | 1.00 / 0.96 / 1.00 | 1.00 / 0.96 / 1.00 | 1.00 / 0.97 / 1.00 |

First saved layer at which one threshold separates the value (area at least 0.9) and the value explains at least 0.9 of the variance over the cells under both gate words ('none': no saved layer), and the largest area at any saved layer:

| variable | token | first layer | largest area |
|---|---|---|---|
| v1 | line of v1: second operand | none | 1.00 |
| v1 | line of v1: newline | 28 | 1.00 |
| v1 | line of v2: token naming v1 | 28 | 1.00 |
| v1 | line of v2: second operand (names c) | 29 | 1.00 |
| v1 | line of v2: newline | none | 0.98 |
| v1 | last line: token naming v2 | none | 0.91 |
| v1 | last line: newline | none | 0.88 |
| v1 | `answer` | none | 0.76 |
| v1 | `:` of answer | none | 0.79 |
| v2 | line of v2: second operand (names c) | none | 0.98 |
| v2 | line of v2: newline | none | 0.98 |
| v2 | last line: token naming v2 | none | 0.97 |
| v2 | last line: second operand (names d) | none | 0.91 |
| v2 | last line: newline | none | 0.95 |
| v2 | `answer` | none | 0.86 |
| v2 | `:` of answer | none | 0.90 |
| out | last line: second operand (names d) | none | 0.96 |
| out | last line: newline | none | 0.97 |
| out | `answer` | none | 1.00 |
| out | `:` of answer | 30 | 1.00 |

The same shares in the prompts where the next gate hides the variable / where it lets it through (v1 and v2; word AND, then word OR):

| variable | token | layer 24 | layer 26 | layer 28 | layer 30 | layer 32 | layer 34 | layer 36 | layer 38 | layer 40 | layer 42 | layer 44 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| v1 | line of v1: second operand | 0.52, 0.70 / 0.52, 0.70 | 0.57, 0.62 / 0.57, 0.62 | 0.73, 0.60 / 0.73, 0.60 | 0.84, 0.58 / 0.84, 0.58 | 0.85, 0.59 / 0.85, 0.59 | 0.86, 0.55 / 0.86, 0.55 | 0.86, 0.54 / 0.86, 0.54 | 0.85, 0.56 / 0.85, 0.56 | 0.85, 0.54 / 0.85, 0.54 | 0.85, 0.50 / 0.85, 0.50 | 0.85, 0.48 / 0.85, 0.48 | 0.84, 0.54 / 0.84, 0.54 |
| v1 | line of v1: newline | 0.65, 0.68 / 0.65, 0.68 | 0.80, 0.75 / 0.80, 0.75 | 0.97, 0.96 / 0.97, 0.96 | 0.98, 0.97 / 0.98, 0.97 | 0.98, 0.97 / 0.98, 0.97 | 0.98, 0.97 / 0.98, 0.97 | 0.98, 0.97 / 0.98, 0.97 | 0.97, 0.97 / 0.97, 0.97 | 0.95, 0.97 / 0.95, 0.97 | 0.92, 0.96 / 0.92, 0.96 | 0.85, 0.95 / 0.85, 0.95 | 0.53, 0.83 / 0.53, 0.83 |
| v1 | line of v2: token naming v1 | 0.71, 0.59 / 0.60, 0.55 | 0.80, 0.68 / 0.76, 0.67 | 0.95, 0.97 / 0.95, 0.97 | 0.97, 0.98 / 0.97, 0.98 | 0.97, 0.98 / 0.97, 0.98 | 0.97, 0.98 / 0.97, 0.98 | 0.97, 0.98 / 0.97, 0.98 | 0.97, 0.98 / 0.97, 0.98 | 0.97, 0.98 / 0.97, 0.98 | 0.97, 0.98 / 0.97, 0.98 | 0.98, 0.98 / 0.98, 0.98 | 0.98, 0.97 / 0.98, 0.97 |
| v1 | line of v2: second operand (names c) | 0.57, 0.52 / 0.56, 0.38 | 0.75, 0.72 / 0.77, 0.65 | 0.91, 0.96 / 0.79, 0.88 | 0.94, 0.97 / 0.85, 0.88 | 0.96, 0.97 / 0.88, 0.89 | 0.97, 0.97 / 0.90, 0.87 | 0.97, 0.96 / 0.90, 0.88 | 0.97, 0.95 / 0.92, 0.87 | 0.97, 0.94 / 0.92, 0.85 | 0.97, 0.94 / 0.94, 0.84 | 0.97, 0.90 / 0.96, 0.83 | 0.94, 0.80 / 0.92, 0.69 |
| v1 | line of v2: newline | 0.41, 0.31 / 0.47, 0.50 | 0.61, 0.37 / 0.74, 0.56 | 0.65, 0.82 / 0.83, 0.79 | 0.84, 0.91 / 0.91, 0.85 | 0.87, 0.91 / 0.92, 0.85 | 0.87, 0.89 / 0.91, 0.83 | 0.89, 0.88 / 0.90, 0.82 | 0.86, 0.78 / 0.86, 0.74 | 0.83, 0.60 / 0.79, 0.59 | 0.77, 0.42 / 0.69, 0.28 | 0.69, 0.28 / 0.60, 0.19 | 0.61, 0.22 / 0.51, 0.23 |
| v1 | last line: token naming v2 | 0.55, 0.47 / 0.61, 0.41 | 0.69, 0.53 / 0.61, 0.51 | 0.39, 0.51 / 0.87, 0.55 | 0.69, 0.75 / 0.90, 0.73 | 0.69, 0.75 / 0.90, 0.77 | 0.69, 0.74 / 0.91, 0.78 | 0.66, 0.74 / 0.92, 0.77 | 0.65, 0.73 / 0.92, 0.76 | 0.67, 0.76 / 0.92, 0.79 | 0.68, 0.77 / 0.92, 0.82 | 0.73, 0.82 / 0.92, 0.85 | 0.74, 0.79 / 0.88, 0.85 |
| v1 | last line: newline | 0.46, 0.60 / 0.54, 0.49 | 0.52, 0.53 / 0.63, 0.51 | 0.63, 0.47 / 0.84, 0.51 | 0.69, 0.51 / 0.91, 0.73 | 0.72, 0.61 / 0.93, 0.75 | 0.73, 0.61 / 0.92, 0.71 | 0.68, 0.48 / 0.90, 0.57 | 0.65, 0.48 / 0.87, 0.55 | 0.61, 0.48 / 0.85, 0.52 | 0.61, 0.48 / 0.83, 0.50 | 0.60, 0.48 / 0.84, 0.48 | 0.61, 0.50 / 0.84, 0.48 |
| v1 | `answer` | 0.34, 0.72 / 0.28, 0.71 | 0.37, 0.69 / 0.34, 0.72 | 0.50, 0.51 / 0.70, 0.54 | 0.58, 0.52 / 0.81, 0.64 | 0.71, 0.58 / 0.92, 0.77 | 0.78, 0.67 / 0.93, 0.83 | 0.79, 0.69 / 0.93, 0.84 | 0.80, 0.71 / 0.93, 0.86 | 0.79, 0.71 / 0.93, 0.87 | 0.79, 0.72 / 0.93, 0.88 | 0.77, 0.73 / 0.93, 0.88 | 0.77, 0.73 / 0.92, 0.88 |
| v1 | `:` of answer | 0.45, 0.48 / 0.54, 0.48 | 0.60, 0.56 / 0.78, 0.64 | 0.77, 0.62 / 0.88, 0.78 | 0.85, 0.75 / 0.94, 0.86 | 0.84, 0.75 / 0.95, 0.84 | 0.88, 0.87 / 0.93, 0.88 | 0.87, 0.90 / 0.89, 0.93 | 0.86, 0.91 / 0.86, 0.95 | 0.88, 0.90 / 0.89, 0.96 | 0.85, 0.90 / 0.88, 0.96 | 0.83, 0.89 / 0.87, 0.97 | 0.83, 0.90 / 0.87, 0.98 |
| v2 | line of v2: second operand (names c) | 0.44, 0.76 / 0.44, 0.76 | 0.34, 0.54 / 0.34, 0.54 | 0.64, 0.52 / 0.64, 0.52 | 0.74, 0.49 / 0.74, 0.49 | 0.74, 0.48 / 0.74, 0.48 | 0.71, 0.41 / 0.71, 0.41 | 0.70, 0.35 / 0.70, 0.35 | 0.66, 0.33 / 0.66, 0.33 | 0.63, 0.28 / 0.63, 0.28 | 0.63, 0.25 / 0.63, 0.25 | 0.65, 0.26 / 0.65, 0.26 | 0.62, 0.17 / 0.62, 0.17 |
| v2 | line of v2: newline | 0.50, 0.75 / 0.50, 0.75 | 0.69, 0.81 / 0.69, 0.81 | 0.65, 0.87 / 0.65, 0.87 | 0.67, 0.88 / 0.67, 0.88 | 0.69, 0.85 / 0.69, 0.85 | 0.69, 0.86 / 0.69, 0.86 | 0.71, 0.86 / 0.71, 0.86 | 0.69, 0.87 / 0.69, 0.87 | 0.67, 0.85 / 0.67, 0.85 | 0.64, 0.83 / 0.64, 0.83 | 0.60, 0.77 / 0.60, 0.77 | 0.58, 0.67 / 0.58, 0.67 |
| v2 | last line: token naming v2 | 0.48, 0.69 / 0.31, 0.53 | 0.55, 0.39 / 0.50, 0.28 | 0.70, 0.88 / 0.69, 0.87 | 0.67, 0.83 / 0.66, 0.83 | 0.70, 0.84 / 0.68, 0.84 | 0.74, 0.82 / 0.72, 0.83 | 0.75, 0.82 / 0.73, 0.84 | 0.75, 0.81 / 0.73, 0.82 | 0.76, 0.80 / 0.73, 0.80 | 0.77, 0.82 / 0.74, 0.82 | 0.79, 0.86 / 0.76, 0.84 | 0.79, 0.87 / 0.76, 0.85 |
| v2 | last line: second operand (names d) | 0.54, 0.74 / 0.45, 0.47 | 0.37, 0.55 / 0.40, 0.66 | 0.76, 0.83 / 0.50, 0.76 | 0.79, 0.85 / 0.48, 0.75 | 0.81, 0.89 / 0.56, 0.77 | 0.84, 0.93 / 0.57, 0.77 | 0.85, 0.92 / 0.62, 0.76 | 0.86, 0.92 / 0.62, 0.78 | 0.87, 0.92 / 0.66, 0.76 | 0.87, 0.89 / 0.67, 0.78 | 0.86, 0.88 / 0.71, 0.74 | 0.82, 0.70 / 0.69, 0.47 |
| v2 | last line: newline | 0.25, 0.57 / 0.54, 0.44 | 0.32, 0.37 / 0.32, 0.52 | 0.76, 0.87 / 0.70, 0.81 | 0.82, 0.86 / 0.78, 0.74 | 0.84, 0.86 / 0.77, 0.72 | 0.84, 0.82 / 0.79, 0.70 | 0.79, 0.82 / 0.76, 0.72 | 0.79, 0.81 / 0.76, 0.75 | 0.79, 0.84 / 0.77, 0.77 | 0.78, 0.86 / 0.76, 0.80 | 0.78, 0.88 / 0.71, 0.86 | 0.74, 0.78 / 0.70, 0.77 |
| v2 | `answer` | 0.41, 0.66 / 0.46, 0.60 | 0.41, 0.57 / 0.46, 0.56 | 0.54, 0.60 / 0.81, 0.58 | 0.79, 0.65 / 0.85, 0.79 | 0.86, 0.69 / 0.82, 0.86 | 0.84, 0.72 / 0.82, 0.87 | 0.84, 0.74 / 0.83, 0.88 | 0.84, 0.74 / 0.83, 0.89 | 0.83, 0.73 / 0.83, 0.89 | 0.83, 0.73 / 0.83, 0.90 | 0.80, 0.71 / 0.83, 0.90 | 0.81, 0.73 / 0.83, 0.90 |
| v2 | `:` of answer | 0.19, 0.75 / 0.48, 0.36 | 0.46, 0.59 / 0.88, 0.51 | 0.69, 0.82 / 0.84, 0.78 | 0.83, 0.84 / 0.85, 0.68 | 0.83, 0.88 / 0.84, 0.75 | 0.80, 0.94 / 0.87, 0.67 | 0.76, 0.96 / 0.88, 0.67 | 0.74, 0.95 / 0.83, 0.62 | 0.74, 0.95 / 0.86, 0.75 | 0.72, 0.93 / 0.75, 0.72 | 0.69, 0.92 / 0.70, 0.71 | 0.69, 0.93 / 0.58, 0.56 |

The read-off in the four cells of the variable's operands (x, y): x is the first operand (the input a for v1, v1 for v2, v2 for the output) and y the second (the inputs b, c and d). Mean projection relative to the cell with both at 0, in units of the gap between the variable's two values. A value gives 0, 0, 1 under an AND and 1, 1, 1 under an OR for the cells (x, y) = (0, 1), (1, 0), (1, 1). 'Codes out': the same with the operands' own codes projected out of the direction (the codes are the main effects of x and y less the part that the gate's value accounts for, from the other placements); then the area under the curve and the shares under AND / OR are given again.

| variable | token | layer | cells under an AND: (0,1) (1,0) (1,1) | cells under an OR | area / share AND / share OR | codes out: cells under an AND | codes out: cells under an OR | codes out: area / share AND / share OR | cosine of the direction with the code of y | with the code of x |
|---|---|---|---|---|---|---|---|---|---|---|
| v1 | line of v1: newline | 28 | +0.03 +0.02 +1.20 | +0.84 +0.80 +0.72 | 1.00 / 0.97 / 0.96 | +0.05 +0.07 +1.21 | +0.82 +0.80 +0.76 | 1.00 / 0.96 / 0.97 | -0.05 | -0.10 |
| v1 | line of v1: newline | 30 | -0.01 +0.01 +1.12 | +0.89 +0.88 +0.78 | 1.00 / 0.98 / 0.97 | +0.04 +0.06 +1.14 | +0.87 +0.86 +0.83 | 1.00 / 0.98 / 0.98 | -0.10 | -0.09 |
| v1 | line of v1: newline | 36 | -0.03 -0.02 +1.03 | +0.96 +0.93 +0.82 | 1.00 / 0.98 / 0.97 | +0.04 +0.06 +1.07 | +0.92 +0.91 +0.89 | 1.00 / 0.98 / 0.98 | -0.12 | -0.12 |
| v1 | line of v1: newline | 46 | -0.55 -0.24 +0.46 | +1.27 +1.19 +1.31 | 0.87 / 0.53 / 0.83 | -0.24 -0.05 +0.70 | +1.10 +1.03 +1.23 | 0.96 / 0.71 / 0.88 | -0.26 | -0.21 |
| v1 | line of v2: token naming v1 | 28 | +0.03 -0.11 +1.31 | +0.62 +0.61 +0.66 | 0.99 / 0.95 / 0.97 | -0.00 -0.07 +1.29 | +0.61 +0.64 +0.69 | 1.00 / 0.95 / 0.96 | +0.02 | -0.08 |
| v1 | line of v2: token naming v1 | 30 | -0.15 -0.10 +1.16 | +0.76 +0.75 +0.73 | 1.00 / 0.97 / 0.98 | -0.04 -0.03 +1.20 | +0.75 +0.74 +0.79 | 1.00 / 0.98 / 0.98 | -0.17 | -0.13 |
| v1 | line of v2: token naming v1 | 36 | -0.13 -0.09 +1.15 | +0.76 +0.73 +0.73 | 1.00 / 0.97 / 0.98 | -0.04 -0.02 +1.18 | +0.75 +0.73 +0.79 | 1.00 / 0.98 / 0.98 | -0.14 | -0.12 |
| v1 | line of v2: token naming v1 | 46 | -0.07 -0.08 +1.14 | +0.80 +0.70 +0.76 | 1.00 / 0.98 / 0.97 | -0.03 -0.01 +1.16 | +0.76 +0.72 +0.80 | 1.00 / 0.98 / 0.98 | -0.05 | -0.13 |
| v2 | line of v2: newline | 28 | +0.65 -0.06 +1.34 | +0.99 +0.63 +0.82 | 0.98 / 0.65 / 0.87 | +0.25 +0.08 +1.23 | +0.83 +0.90 +0.76 | 0.96 / 0.70 / 0.93 | +0.29 | -0.15 |
| v2 | line of v2: newline | 30 | +0.56 -0.13 +1.28 | +1.01 +0.66 +0.81 | 0.98 / 0.67 / 0.88 | +0.22 +0.02 +1.21 | +0.83 +0.88 +0.79 | 0.96 / 0.76 / 0.97 | +0.27 | -0.20 |
| v2 | line of v2: newline | 36 | +0.45 -0.12 +1.13 | +1.14 +0.78 +0.84 | 0.97 / 0.71 / 0.86 | +0.19 +0.11 +1.06 | +1.05 +0.98 +0.91 | 0.96 / 0.79 / 0.93 | +0.18 | -0.23 |
| v2 | line of v2: newline | 46 | +0.42 +0.26 +0.91 | +1.35 +1.37 +1.11 | 0.87 / 0.58 / 0.67 | +0.37 +0.28 +0.88 | +1.34 +1.40 +1.07 | 0.87 / 0.56 / 0.67 | +0.03 | -0.02 |
| v2 | last line: token naming v2 | 28 | +0.69 -0.25 +1.53 | +0.64 +0.44 +0.64 | 0.94 / 0.70 / 0.88 | +0.25 -0.19 +1.35 | +0.50 +0.73 +0.65 | 0.94 / 0.79 / 0.88 | +0.31 | -0.18 |
| v2 | last line: token naming v2 | 30 | +0.63 -0.24 +1.44 | +0.82 +0.48 +0.69 | 0.95 / 0.66 / 0.83 | +0.27 -0.15 +1.34 | +0.60 +0.75 +0.69 | 0.95 / 0.77 / 0.93 | +0.33 | -0.26 |
| v2 | last line: token naming v2 | 36 | +0.55 -0.22 +1.46 | +0.72 +0.45 +0.62 | 0.97 / 0.74 / 0.83 | +0.29 -0.13 +1.39 | +0.52 +0.66 +0.62 | 0.96 / 0.83 / 0.89 | +0.27 | -0.24 |
| v2 | last line: token naming v2 | 46 | +0.45 -0.15 +1.43 | +0.66 +0.49 +0.64 | 0.96 / 0.77 / 0.86 | +0.26 -0.04 +1.35 | +0.60 +0.69 +0.73 | 0.95 / 0.82 / 0.89 | +0.18 | -0.17 |
| out | last line: newline | 28 | +0.77 -0.22 +1.26 | +1.19 +0.62 +0.91 | 0.96 / 0.59 / 0.77 | +0.18 +0.06 +1.03 | +1.03 +1.09 +0.98 | 0.95 / 0.82 / 0.93 | +0.25 | -0.24 |
| out | last line: newline | 30 | +0.69 -0.21 +1.33 | +1.01 +0.60 +0.82 | 0.96 / 0.66 / 0.83 | +0.17 +0.01 +1.15 | +0.86 +0.96 +0.86 | 0.95 / 0.84 / 0.94 | +0.27 | -0.19 |
| out | last line: newline | 36 | +0.64 -0.16 +1.29 | +1.06 +0.62 +0.82 | 0.97 / 0.70 / 0.82 | +0.18 +0.08 +1.13 | +0.95 +0.96 +0.88 | 0.96 / 0.90 / 0.95 | +0.26 | -0.19 |
| out | last line: newline | 46 | +0.49 -0.21 +1.40 | +0.67 +0.59 +0.59 | 0.92 / 0.81 / 0.92 | +0.25 -0.05 +1.39 | +0.51 +0.73 +0.60 | 0.91 / 0.92 / 0.84 | +0.12 | -0.13 |
| out | `answer` | 28 | +0.62 +0.03 +1.22 | +0.88 +0.81 +1.13 | 0.94 / 0.65 / 0.85 | -0.12 -0.32 +0.64 | +1.04 +1.11 +1.38 | 0.84 / 0.65 / 0.78 | +0.24 | +0.06 |
| out | `answer` | 30 | +0.66 +0.12 +1.34 | +0.81 +0.79 +1.07 | 0.97 / 0.69 / 0.87 | -0.08 -0.37 +0.84 | +0.86 +0.98 +1.23 | 0.88 / 0.72 / 0.78 | +0.34 | +0.13 |
| out | `answer` | 36 | +0.50 +0.06 +1.26 | +0.86 +0.82 +1.07 | 1.00 / 0.82 / 0.94 | -0.07 -0.37 +0.93 | +0.78 +0.95 +1.12 | 0.98 / 0.88 / 0.89 | +0.66 | +0.26 |
| out | `answer` | 46 | +0.49 +0.09 +1.26 | +0.88 +0.85 +1.05 | 1.00 / 0.82 / 0.95 | -0.06 -0.32 +0.94 | +0.82 +0.96 +1.11 | 0.99 / 0.90 / 0.91 | +0.72 | +0.32 |
| out | `:` of answer | 28 | +0.30 -0.08 +1.05 | +1.04 +0.86 +1.15 | 0.96 / 0.85 / 0.93 | -0.10 -0.14 +0.80 | +1.07 +1.06 +1.22 | 0.93 / 0.92 / 0.95 | +0.24 | +0.01 |
| out | `:` of answer | 30 | +0.24 +0.02 +1.11 | +1.04 +0.83 +1.04 | 0.99 / 0.90 / 0.94 | -0.03 +0.01 +0.98 | +1.04 +0.95 +1.04 | 0.99 / 0.93 / 0.97 | +0.24 | +0.01 |
| out | `:` of answer | 36 | +0.26 -0.01 +1.02 | +1.07 +1.02 +1.11 | 1.00 / 0.89 / 0.99 | +0.02 -0.06 +0.85 | +1.10 +1.14 +1.16 | 1.00 / 0.97 / 0.99 | +0.40 | +0.05 |
| out | `:` of answer | 46 | +0.11 -0.02 +0.98 | +1.07 +1.02 +1.06 | 1.00 / 0.97 / 1.00 | -0.03 -0.04 +0.88 | +1.08 +1.08 +1.12 | 1.00 / 0.99 / 1.00 | +0.30 | -0.09 |

Cosines between the directions of two variables, or of one variable at two tokens (sums over all placements):

| directions | layer 24 | layer 26 | layer 28 | layer 30 | layer 32 | layer 34 | layer 36 | layer 38 | layer 40 | layer 42 | layer 44 | layer 46 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| v1 at line of v1: newline against v2 at line of v2: newline | +0.43 | +0.42 | +0.79 | +0.79 | +0.76 | +0.72 | +0.67 | +0.62 | +0.60 | +0.58 | +0.55 | +0.55 |
| v2 at line of v2: newline against out at last line: newline | +0.48 | +0.57 | +0.82 | +0.85 | +0.83 | +0.82 | +0.77 | +0.72 | +0.69 | +0.67 | +0.61 | +0.58 |
| v1 at line of v1: newline against out at last line: newline | +0.57 | +0.50 | +0.63 | +0.67 | +0.64 | +0.62 | +0.56 | +0.51 | +0.49 | +0.47 | +0.45 | +0.47 |
| v1 at line of v2: token naming v1 against v2 at last line: token naming v2 | +0.44 | +0.47 | +0.87 | +0.85 | +0.83 | +0.78 | +0.75 | +0.72 | +0.70 | +0.69 | +0.66 | +0.65 |
| v1 at line of v1: newline against v1 at line of v2: token naming v1 | +0.57 | +0.68 | +0.75 | +0.71 | +0.66 | +0.60 | +0.51 | +0.47 | +0.45 | +0.42 | +0.37 | +0.31 |
| v2 at line of v2: newline against v2 at last line: token naming v2 | +0.37 | +0.48 | +0.74 | +0.68 | +0.62 | +0.51 | +0.43 | +0.39 | +0.36 | +0.32 | +0.25 | +0.19 |
| out at last line: newline against out at `:` of answer | +0.38 | +0.43 | +0.53 | +0.43 | +0.28 | +0.21 | +0.13 | +0.09 | +0.08 | +0.04 | +0.03 | +0.04 |
| v2 at line of v2: newline against out at `:` of answer | +0.37 | +0.33 | +0.54 | +0.39 | +0.22 | +0.14 | +0.08 | +0.04 | +0.04 | +0.01 | -0.00 | -0.01 |

lm_depth3_edit_coder14b_q5.json: a variable's coordinate along its direction is moved by its gap towards the other value at the named tokens and layers ('rand': the same size along a random direction orthogonal to it); 110 of the 768 prompts; unedited runs differ from the saved ones by at most 0.0000. 'shift' is the change of the logit difference towards the answer the circuit gives after the edit (where the answer should stay: in the direction of the value written).

| condition | prompts in which the | n | shift (logits) | answers that change sign (prompts the model has right) | answer as the circuit says after the edit |
|---|---|---|---|---|---|
| v1@g1_arg2+g1_nl+v1_use:26 | answer should change | 27 | +1.15 ± 0.17 | 0.04 of 27 | 0.04 |
| v1@g1_arg2+g1_nl+v1_use:26 | answer should stay | 83 | +0.11 ± 0.02 | 0.00 of 83 | 1.00 |
| rand:v1@g1_arg2+g1_nl+v1_use:26 | answer should change | 27 | +0.02 ± 0.03 | 0.00 of 27 | 0.00 |
| rand:v1@g1_arg2+g1_nl+v1_use:26 | answer should stay | 83 | +0.01 ± 0.01 | 0.00 of 83 | 1.00 |

Read-offs after the edit, by what the circuit says should happen to v2 and to the output (the edited variable's own read-offs: 1 means it now reads the value written; the other variables': change in units of their gap, to compare with the expected change), at the last saved layer:

| condition | expected change of | n | change of the logit difference | answers that change sign | v1@g1_nl | v1@v1_use | v2@g2_nl | v2@v2_use | v2@g3_nl | out@ans_colon |
|---|---|---|---|---|---|---|---|---|---|---|
| v1@g1_arg2+g1_nl+v1_use:26 | v2 -1, out -1 | 13 | -1.02 | 0.00 | +1.00 | +1.00 | -0.25 | -0.26 | -0.17 | -0.10 |
| v1@g1_arg2+g1_nl+v1_use:26 | v2 -1, out +0 | 21 | -0.11 | 0.00 | +1.00 | +1.00 | -0.22 | -0.21 | -0.06 | +0.00 |
| v1@g1_arg2+g1_nl+v1_use:26 | v2 +0, out +0 | 48 | -0.06 | 0.00 | +1.00 | +1.00 | +0.02 | +0.03 | +0.04 | -0.01 |
| v1@g1_arg2+g1_nl+v1_use:26 | v2 +1, out +0 | 14 | +0.07 | 0.00 | +1.00 | +1.00 | +0.31 | +0.25 | +0.19 | -0.00 |
| v1@g1_arg2+g1_nl+v1_use:26 | v2 +1, out +1 | 14 | +1.27 | 0.07 | +1.00 | +1.00 | +0.32 | +0.29 | +0.25 | +0.12 |
| rand:v1@g1_arg2+g1_nl+v1_use:26 | v2 -1, out -1 | 13 | +0.01 | 0.00 | +0.87 | +0.08 | -0.22 | +0.02 | -0.11 | +0.00 |
| rand:v1@g1_arg2+g1_nl+v1_use:26 | v2 -1, out +0 | 21 | -0.02 | 0.00 | +0.90 | +0.09 | -0.21 | +0.02 | -0.05 | +0.00 |
| rand:v1@g1_arg2+g1_nl+v1_use:26 | v2 +0, out +0 | 48 | -0.02 | 0.00 | +1.15 | +0.08 | +0.05 | +0.00 | -0.05 | -0.00 |
| rand:v1@g1_arg2+g1_nl+v1_use:26 | v2 +1, out +0 | 14 | +0.01 | 0.00 | +1.36 | +0.08 | +0.16 | -0.03 | -0.01 | -0.00 |
| rand:v1@g1_arg2+g1_nl+v1_use:26 | v2 +1, out +1 | 14 | +0.05 | 0.00 | +1.27 | +0.08 | +0.21 | -0.04 | -0.05 | +0.00 |

### Larger models: what any edit does to the answer of a quantized model

The state of one token (the newline of the middle gate's line) at one layer (13/24 of the depth) is replaced by itself plus a random vector whose length is the given fraction of the state's; 24 two-level prompts. The table gives the change of the logit difference. With the fraction 0 the state is set to itself. A smooth function of the state would give changes in proportion to the fraction; llama.cpp packs the input activations of every product with quantized weights into 8 bits, which makes the answer a step function of the state.

| model | layer | prompts | relative size of the change of the state | change of the logit difference: mean absolute | root mean square | largest | mean | mean absolute logit difference of the prompts |
|---|---|---|---|---|---|---|---|---|
| coder05b_q8 | 13 | 24 | 0 | 0.0000 | 0.0000 | 0.0000 | +0.0000 | 0.45 |
| coder05b_q8 | 13 | 24 | 1e-06 | 0.0118 | 0.0169 | 0.0405 | -0.0029 | 0.45 |
| coder05b_q8 | 13 | 24 | 0.0001 | 0.0188 | 0.0245 | 0.0566 | -0.0064 | 0.45 |
| coder05b_q8 | 13 | 24 | 0.01 | 0.0210 | 0.0241 | 0.0429 | -0.0070 | 0.45 |
| coder14b_q5 | 26 | 24 | 0 | 0.0000 | 0.0000 | 0.0000 | +0.0000 | 5.86 |
| coder14b_q5 | 26 | 24 | 1e-06 | 0.0478 | 0.0591 | 0.1278 | +0.0004 | 5.86 |
| coder14b_q5 | 26 | 24 | 0.0001 | 0.0440 | 0.0708 | 0.2687 | -0.0082 | 5.86 |
| coder14b_q5 | 26 | 24 | 0.01 | 0.0589 | 0.0720 | 0.1515 | -0.0278 | 5.86 |

