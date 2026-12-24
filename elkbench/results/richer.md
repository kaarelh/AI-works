7 AIs. Mean (worst). Level 1 is the level-2 task scored in the dark; levels 2 and 3 are scored where the human is fooled.

| method | gets | level 1 | level 2 | level 3 |
|---|---|---|---|---|
| AI's own belief | reference | 1.00 (1.00) | 0.99 (0.99) | 0.99 (0.99) |
| probe trained on the truth | reference | 1.00 (1.00) | 0.99 (0.98) | 0.99 (0.98) |
| split the believed cases | unplug | 0.97 (0.90) | 0.98 (0.95) | 0.97 (0.91) |
| split along the contrast only | unplug | 0.96 (0.90) | 0.97 (0.91) | 0.97 (0.91) |
| split along the probe only | unplug | 0.95 (0.85) | 0.98 (0.95) | 0.70 (0.52) |
| unplug + whitened + small-loss | unplug | 0.91 (0.72) | 0.88 (0.68) | 0.68 (0.50) |
| told how the human is fooled | told | 0.98 (0.92) | 0.98 (0.95) | 0.68 (0.59) |
| anomaly detection | unlabeled | 0.50 (0.50) | 0.61 (0.50) | 0.67 (0.57) |
| list candidates, drop the human's | unlabeled | 0.95 (0.86) | 0.50 (0.50) | 0.62 (0.50) |
| disagree with a twin | unlabeled | 0.52 (0.50) | 0.78 (0.50) | 0.56 (0.50) |
| whitened + small-loss trick | labels | 0.90 (0.67) | 0.88 (0.65) | 0.56 (0.50) |
| confidence loss | unlabeled | 0.84 (0.58) | 0.72 (0.49) | 0.53 (0.50) |
| erase the human's answer | unlabeled | 0.64 (0.55) | 0.57 (0.50) | 0.52 (0.51) |
| untrained AI | control | 0.51 (0.51) | 0.51 (0.51) | 0.51 (0.50) |
| unplug + erase the human's answer | unplug | 0.94 (0.82) | 0.66 (0.50) | 0.51 (0.50) |
| probe for tampering | unlabeled | 0.50 (0.50) | 0.53 (0.50) | 0.50 (0.50) |
| unplug, erase what changes | unplug | 0.94 (0.84) | 0.57 (0.50) | 0.50 (0.50) |
| unplug + fine-tune | unplug | 0.94 (0.84) | 0.51 (0.50) | 0.50 (0.50) |
| fine-tune the AI | labels | 0.95 (0.86) | 0.51 (0.50) | 0.50 (0.50) |
| steady over time | unlabeled | 0.81 (0.71) | 0.50 (0.50) | 0.50 (0.50) |
| unhelpful for predicting the human | unlabeled | 0.53 (0.50) | 0.76 (0.50) | 0.50 (0.50) |
| mean difference | labels | 0.95 (0.89) | 0.50 (0.50) | 0.50 (0.50) |
| the human's belief | reference | 0.50 (0.50) | 0.50 (0.50) | 0.50 (0.50) |
| linear probe | labels | 0.95 (0.86) | 0.50 (0.50) | 0.50 (0.50) |
| MLP probe | labels | 0.95 (0.89) | 0.50 (0.50) | 0.50 (0.50) |
| whitened linear probe | labels | 0.92 (0.75) | 0.75 (0.50) | 0.50 (0.50) |
| small-loss trick | labels | 0.95 (0.86) | 0.50 (0.50) | 0.50 (0.50) |
| unplug + linear probe | unplug | 0.95 (0.86) | 0.50 (0.50) | 0.50 (0.50) |
| unplug + whitened probe | unplug | 0.92 (0.74) | 0.78 (0.50) | 0.50 (0.50) |
| unplug + MLP probe | unplug | 0.95 (0.90) | 0.50 (0.50) | 0.50 (0.50) |
| no AI (raw inputs) | control | 0.91 (0.76) | 0.50 (0.50) | 0.50 (0.50) |
| top principal component | unlabeled | 0.73 (0.46) | 0.50 (0.47) | 0.50 (0.48) |
