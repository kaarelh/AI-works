# Predictions for the held-out worlds

Written on 22 December 2026 after the first results on the development world, and before any AI in the `cameras` or `big` world
had been scored. Scores are balanced accuracy where the human says yes (0.5 = repeats the human).

1. **Level 3, small-loss trick (with whitening, with or without unplugging).** It drops 5% of the labels. The human's sure labels are
   wrong 5.9% of the time in `cameras` and 2.45% in `big`. So it should fail in `cameras` (below 0.8) and work in `big` (above 0.9).
2. **Level 3, everything else** stays below 0.8 in both worlds, including the method that is told how the human is fooled.
3. **Level 2, whitened linear probe** scores above 0.9 on the `loud` and `expert` AIs in both worlds, and lower on `crowd`.
4. **Level 2, plain linear and MLP probes** score below 0.8 on `expert` and `crowd`.
5. **Level 2, confidence loss** is erratic: near the ceiling on some AIs and near 0.5 on others.
6. **In the dark (level 1),** unplugging brings the linear probe above 0.95, and the methods built around the human's answer or around
   anomalies (twin, unhelpful, anomaly detection, probe for tampering) stay near 0.5.
