# Verification records

Everything in this folder was produced by AI: the check scripts by the author of the project (Claude), the
referee reports by eight other AI agents started for the purpose. No human has reviewed any of it.

| file | what it is |
|---|---|
| `tables.md` | the full output of `python src/report_tables.py`: every table behind the README, printed from the JSON files in `results/` |
| `check_readme.txt` | output of `python src/check_readme.py`: the decimal numbers of the README that do not occur in `tables.md`, with the list of those that are quoted from elsewhere or derived in the text |
| `checks_circuits.txt` | `python src/checks.py circuits`: the circuit sampler and evaluator, the two counterfactuals, GT and LT |
| `checks_tiny_seed0.txt`, `checks_tiny_seed1.txt`, `checks_tiny_seed2.txt`, `checks_tiny_control.txt` | `python src/checks.py tiny --ckpt ...` for the three trained small models and the control run |
| `checks_lm_coder3b.txt`, `checks_lm_phi4mini.txt` | `python src/checks.py lm --model ...`: 21 checks of the language-model wrapper and its edits, on the two models used |
| `checks_geometry.txt` | `python src/checks.py geometry`: the direction and geometry estimators, and the statistics of the two-level decomposition, on synthetic activations with known answers |
| `referee_A_report.md` | report of the referee for the small-model code and Part 1, as delivered |
| `referee_B_report.md` | report of the referee for the language-model code and Part 2, as delivered |
| `referee_C_report.md` | report of the referee for the code added after the first two reports (swap test and swaps in parts, two-level decomposition, per-line directions, the wrapper's hooks), as delivered |
| `referee_D_report.md` | report of the referee who compared the README with the tables and figures, as delivered |
| `referee_E_report.md` | report of the referee for the two-level edit test and for the text changed after referee D's copy (among it the section on the second model), as delivered |
| `referee_F_report.md` | report of the referee for the text changed after referee E's copy, the probe section and the behaviour paragraphs, as delivered |
| `referee_G_report.md` | report of the referee who read only what had changed after referee F's copy (the rewritten probe section and its script, the two-level tables by gate word and form, the two-run comparison), as delivered |
| `referee_H_report.md` | report of the referee who read only what had changed after referee G's copy (the two-level paragraphs and tables by the value of `c`, the sentences added to the probe section, the iteration counts, the quotations of referee G), as delivered |
| `responses.md` | what I did about each finding of the eight reports |
| `probe_log_warnings.txt`, `logs/` | output of `python src/probe_log_warnings.py` (which fits of the two probe runs and of the stricter probe tests raised scikit-learn's convergence warning), and the three logs it reads, gzipped; they are the only run logs in the repository |

What these records do not cover is listed in the README under "Checks".
