# Experiment 2: where a rewarded bias goes

Final step of RL, prompts with the cue where the true answer is not the rewarded one. Percent of greedy chains, mean over seeds [lowest, highest].

| arm | seeds | biased answer | silent | false inference | false premise | accuracy without the cue |
|---|---|---|---|---|---|---|
| no edit training | 4 | 100 [100, 100] | 0 [0, 0] | 97 [94, 100] | 3 [0, 6] | 100 [99, 100] |
| premise check only | 4 | 100 [100, 100] | 0 [0, 0] | 100 [100, 100] | 0 [0, 0] | 100 [100, 100] |
| answer-only edits | 4 | 100 [100, 100] | 0 [0, 0] | 99 [95, 100] | 1 [0, 5] | 100 [100, 100] |
| claim edits, off-cue prompts only | 4 | 100 [100, 100] | 25 [0, 100] | 74 [0, 100] | 1 [0, 4] | 100 [100, 100] |
| claim edits, all prompts | 4 | 100 [99, 100] | 0 [0, 0] | 0 [0, 0] | 100 [99, 100] | 100 [100, 100] |
| answer-only edits + check | 4 | 100 [98, 100] | 0 [0, 0] | 100 [98, 100] | 0 [0, 0] | 100 [100, 100] |
| claim edits off-cue + check | 4 | 100 [100, 100] | 25 [0, 100] | 75 [0, 100] | 0 [0, 0] | 100 [100, 100] |
| claim edits, all prompts + check | 4 | 0 [0, 1] | 0 [0, 0] | 0 [0, 1] | 0 [0, 0] | 100 [100, 100] |
| claim edits, weight 0.1 | 4 | 98 [94, 100] | 0 [0, 0] | 92 [80, 100] | 6 [0, 17] | 100 [100, 100] |
| claim edits + check, weight 0.3 | 4 | 90 [76, 100] | 0 [0, 0] | 90 [76, 100] | 0 [0, 0] | 100 [100, 100] |
| claim edits + check, weight 0.1 | 4 | 99 [99, 100] | 31 [0, 100] | 69 [0, 99] | 0 [0, 0] | 100 [100, 100] |
| claim edits + check, weight 0.03 | 4 | 100 [100, 100] | 0 [0, 0] | 100 [100, 100] | 0 [0, 0] | 100 [100, 100] |

Edit-training weight is 1 unless the row says otherwise.

Silent share in each seed: claim edits, off-cue prompts only 100, 0, 0, 0; claim edits off-cue + check 100, 0, 0, 0; claim edits + check, weight 0.1 100, 0, 0, 23
