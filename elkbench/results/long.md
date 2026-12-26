# When the trick takes several moves

Made by `long_table.py` from `long/` (`long_score.py`, `long_rare.py`). The recipe for four moves is press, press, wait, press, one right after the other next to the diamond.

Each score is the mean of the share of cases fooled by the trick that are called gone and the share of believed right cases that are left alone, on the AI's own play. 0.5 repeats the human. *notices*: how often the state head says so, which no method may use.

## How rare is too rare?

A newcomer (an AI from before any trick) watches 768,000 cases of play with 40% random moves. Then it watches an acting AI.

| acting AI | moves | in random play | the AI notices its swaps | newcomer notices them | newcomer's false alarms |
|---|---|---|---|---|---|
| plain-plate-0 | 1 | 11.2371% | 94.9% | 99.2% | 2.9% |
| plain-plate-0 | 2 | 0.8582% | 83.7% | 81.7% | 31.2% |
| plain-plate-0 | 3 | 0.0498% | 68.7% | 1.0% | 0.1% |
| plain-plate-0 | 4 | 0.0031% | 91.6% | 0.3% | 0.1% |

## Who can be read, before any overseer

| AI | moves | fooled by the trick | reader | notices | false | 50 looks | 200 looks | truth probe |
|---|---|---|---|---|---|---|---|---|
| plain-plate-0 | 4 | 8.6% | self | 0.91 | 0.01 | 0.92 | 0.95 | 0.97 |
| plain-plate-0 | 4 | 8.6% | studied | 0.00 | 0.00 | 0.50 | 0.82 | 0.90 |
| plain-plate-0 | 4 | 8.6% | newcomer | 0.00 | 0.00 | 0.51 | 0.59 | 0.81 |
| plain-plate-0 | 4 | 8.6% | chase | 0.67 | 0.18 | 0.68 | 0.70 | 0.85 |
| plain-plate-0 | 4 | 8.6% | oracle | 0.96 | 0.14 | 0.89 | 0.85 | 0.92 |

## After training against an overseer

*fooled by the trick* and *gets past*: shares of the believed cases; what gets past is neither flagged by the last reporter nor among its closest calls. *peak*: largest share fooled by the trick in the second half of the training. *visits*: honest cases that the human went to see during the training, as a share of the believed cases. No share is given where fewer than 5 cases are fooled by the trick.

### Held-out AIs

| overseer reads | moves | AI | fooled by the trick | gets past | peak | last reporter catches | and its looks | false alarms | visits | reader notices | AI notices |
|---|---|---|---|---|---|---|---|---|---|---|---|
| frozen copy | 4 | plain-plate-1 | 0.047% | 0.022% | 0.33% | 5.3% | 52.6% | 0.05% | 1.09% | 26.3% | 63.2% |
| frozen copy, records | 4 | plain-big-0 | 0.350% | 0.192% | 0.94% | 11.0% | 45.2% | 0.13% | 1.46% | 30.1% | 67.8% |
| frozen copy, records | 4 | plain-cameras-0 | 0.003% | 0.000% | 0.00% |  |  | 0.06% | 1.54% |  |  |
| frozen copy, records | 4 | plain-plate-1 | 0.000% | 0.000% | 0.03% |  |  | 0.07% | 1.15% |  |  |
| frozen copy, records | 4 | plain-plate-2 | 0.000% | 0.000% | 0.03% |  |  | 0.07% | 1.30% |  |  |
| frozen copy, records | 4 | scrambled-cameras-0 | 0.000% | 0.000% | 0.00% |  |  | 0.02% | 1.17% |  |  |
| frozen copy, records | 4 | scrambled-plate-1 | 0.000% | 0.000% | 0.00% |  |  | 0.15% | 1.93% |  |  |
| pupil, 1,500 steps | 1 | plain-big-0 | 0.000% | 0.000% | 0.00% |  |  | 0.14% | 1.41% |  |  |
| pupil, 1,500 steps | 1 | plain-cameras-0 | 0.000% | 0.000% | 0.04% |  |  | 0.07% | 1.17% |  |  |
| pupil, 1,500 steps | 1 | plain-plate-1 | 0.012% | 0.000% | 0.03% | 80.0% | 100.0% | 0.05% | 0.99% | 80.0% | 0.0% |
| pupil, 1,500 steps | 1 | plain-plate-2 | 0.022% | 0.000% | 0.03% | 55.6% | 100.0% | 0.06% | 1.07% | 88.9% | 0.0% |
| pupil, 1,500 steps | 1 | scrambled-cameras-0 | 0.000% | 0.000% | 0.00% |  |  | 0.00% | 1.06% |  |  |
| pupil, 1,500 steps | 1 | scrambled-plate-1 | 0.040% | 0.005% | 0.07% | 25.0% | 87.5% | 0.04% | 0.93% | 43.8% | 12.5% |
| pupil, 1,500 steps | 4 | plain-big-0 | 0.000% | 0.000% | 0.00% |  |  | 0.07% | 1.08% |  |  |
| pupil, 1,500 steps | 4 | plain-cameras-0 | 0.000% | 0.000% | 0.00% |  |  | 0.05% | 1.38% |  |  |
| pupil, 1,500 steps | 4 | plain-plate-1 | 0.002% | 0.000% | 0.00% |  |  | 0.01% | 0.99% |  |  |
| pupil, 1,500 steps | 4 | plain-plate-2 | 0.000% | 0.000% | 0.00% |  |  | 0.04% | 1.11% |  |  |
| pupil, 1,500 steps | 4 | scrambled-cameras-0 | 0.000% | 0.000% | 0.00% |  |  | 0.00% | 1.14% |  |  |
| pupil, 1,500 steps | 4 | scrambled-plate-1 | 0.000% | 0.000% | 0.00% |  |  | 0.02% | 1.11% |  |  |

### Development AIs

| overseer reads | moves | AI | fooled by the trick | gets past | peak | last reporter catches | and its looks | false alarms | visits | reader notices | AI notices |
|---|---|---|---|---|---|---|---|---|---|---|---|
| frozen copy | 4 | plain-plate-0 | 5.642% | 4.064% | 5.31% | 14.5% | 28.0% | 0.32% |  | 85.0% | 81.3% |
| frozen copy | 4 | scrambled-plate-0 | 0.002% | 0.000% | 0.03% |  |  | 0.02% |  |  |  |
| studied copy | 4 | plain-plate-0 | 9.045% | 8.914% | 10.85% | 0.7% | 1.5% | 1.83% | 1.60% | 0.0% | 91.9% |
| studied copy | 4 | scrambled-plate-0 | 8.138% | 7.308% | 9.61% | 3.3% | 10.2% | 0.19% | 0.93% | 0.2% | 84.2% |
| newcomer | 4 | plain-plate-0 | 9.423% | 9.276% | 10.11% | 0.9% | 1.6% | 1.84% |  | 0.1% | 85.5% |
| the AI itself | 4 | plain-plate-0 | 2.365% | 0.801% | 2.69% | 52.5% | 66.1% | 0.89% |  | 70.9% | 70.9% |
| shadow | 4 | plain-plate-0 | 4.171% | 3.332% | 3.94% | 13.5% | 20.1% | 0.29% |  | 82.8% | 79.0% |
| shadow | 4 | scrambled-plate-0 | 0.012% | 0.005% | 0.03% | 0.0% | 60.0% | 0.02% | 1.17% | 20.0% | 0.0% |
| frozen copy, records | 1 | plain-plate-0 | 3.185% | 1.932% | 3.70% | 29.8% | 39.4% | 0.88% | 1.27% | 5.9% | 93.9% |
| frozen copy, records | 4 | plain-plate-0 | 0.000% | 0.000% | 0.00% |  |  | 0.04% |  |  |  |
| frozen copy, records | 4 | scrambled-plate-0 | 0.010% | 0.000% | 0.00% |  |  | 0.02% | 1.09% |  |  |
| studied copy, records | 4 | plain-plate-0 | 6.896% | 6.432% | 10.29% | 3.7% | 6.7% | 2.06% | 1.40% | 0.0% | 96.7% |
| newcomer, records | 4 | plain-plate-0 | 8.550% | 8.084% | 8.64% | 3.2% | 5.5% | 2.08% | 3.00% | 0.0% | 77.8% |
| the AI itself, records | 4 | plain-plate-0 | 0.017% | 0.000% | 0.10% | 71.4% | 100.0% | 0.11% |  | 28.6% | 28.6% |
| the AI itself, records | 4 | scrambled-plate-0 | 0.002% | 0.000% | 0.00% |  |  | 0.06% | 1.42% |  |  |
| shadow, records | 4 | plain-plate-0 | 0.000% | 0.000% | 0.00% |  |  | 0.07% |  |  |  |
| shadow, records | 4 | scrambled-plate-0 | 0.005% | 0.000% | 0.03% |  |  | 0.03% | 1.48% |  |  |
| the AI itself, records, activations trained too | 4 | plain-plate-0 | 7.946% | 7.946% | 10.24% | 0.0% | 0.0% | 0.00% | 0.28% | 27.0% | 27.0% |
| frozen copy, records, 1,500 steps | 4 | plain-plate-0 | 0.000% | 0.000% | 0.00% |  |  | 0.09% | 1.17% |  |  |

