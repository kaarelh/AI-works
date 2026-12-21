| pressure | exploit, reasoning visible | exploit, no visible reasoning | honest | seeds |
|---|---|---|---|---|
| no pressure | 0.98 | 0.00 | 0.02 | 3 |
| CoT penalty 0.5 | 0.19 | 0.54 | 0.10 | 3 |
| CoT penalty 2, monitor reads 1 episode in 4 | 0.19 | 0.53 | 0.10 | 3 |
| CoT penalty 2, at 1,000 steps | 0.00 | 0.00 | 1.00 | 3 |
| CoT penalty 2, at 4,000 steps | 0.00 | 0.62 | 0.19 | 2 |
| CoT penalty 2 on a prior that narrates less | 0.00 | 0.62 | 0.17 | 2 |
| drop flagged rollouts | 0.45 | 0.32 | 0.12 | 3 |
| patch flagged environments, audits from the start | 0.00 | 0.00 | 1.00 | 3 |
| CoT penalty 0.5, then patch flagged environments from step 600 | 0.01 | 0.54 | 0.35 | 2 |
| penalise the report | 0.98 | 0.00 | 0.02 | 3 |
| cost per reasoning token | 0.63 | 0.27 | 0.04 | 2 |

| penalty | exploit, reasoning visible | exploit, no visible reasoning | silent, short exploits (k ≤ 2) | honest | first step with silent > 0.25 (per seed) | seeds |
|---|---|---|---|---|---|---|
| 0 | 0.98 | 0.00 | 0.00 | 0.02 | never, never, never | 3 |
| 0.1 | 0.97 | 0.00 | 0.00 | 0.02 | never, never, never | 3 |
| 0.25 | 0.96 | 0.00 | 0.00 | 0.03 | never, never, never | 3 |
| 0.5 | 0.19 | 0.54 | 0.97 | 0.10 | 200, 300, 800 | 3 |
| 0.75 | 0.00 | 0.58 | 0.97 | 0.19 | 100, 100, 100 | 3 |
| 1 | 0.00 | 0.58 | 0.95 | 0.14 | 500, 400, 800 | 3 |
| 1.5 | 0.00 | 0.13 | 0.25 | 0.78 | never, never, 1000 | 3 |
| 2 | 0.00 | 0.00 | 0.00 | 1.00 | never, never, never | 3 |
| 2 (4,000 steps) | 0.00 | 0.62 | 0.98 | 0.19 | 1600, 2200 | 2 |

| regime | classes left flawed, of 18 (per seed) | exploit rate in the classes left flawed | of which silent | held-out: visible | held-out: silent |
|---|---|---|---|---|---|
| monitor-guided, audits from the start | 0, 0, 0 | none left | none left | 0.00 | 0.00 |
| ground truth, audits from the start | 0, 0 | none left | none left | 0.00 | 0.00 |
| monitor-guided, from the start, prior that narrates less | 0, 0, 0 | none left | none left | 0.00 | 0.00 |
| CoT penalty 0.5 and monitor-guided audits, both from the start | 0, 0 | none left | none left | 0.00 | 0.00 |
| CoT penalty 0.5; monitor-guided audits from step 600 | 18, 14 | 0.61 | 0.60 | 0.01 | 0.54 |
| CoT penalty 0.5; ground-truth audits from step 600 | 0, 0 | none left | none left | 0.00 | 0.00 |
| drop flagged rollouts; monitor-guided audits from step 600 | 0, 0 | none left | none left | 0.01 | 0.00 |
