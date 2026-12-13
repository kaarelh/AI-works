# Verification records

Everything in this folder was produced by AI: the check scripts by the author of the project (Claude), the
referee reports by thirteen other AI agents started for the purpose. No human has reviewed any of it.

| file | what it is |
|---|---|
| `tables.md` | the full output of `python src/report_tables.py`: every table behind the README, printed from the JSON files in `results/` |
| `check_readme.txt` | output of `python src/check_readme.py`: the decimal numbers of the README that do not occur in `tables.md`, with the list of those that are quoted from elsewhere or derived in the text |
| `checks_circuits.txt` | `python src/checks.py circuits`: the circuit sampler and evaluator, the two counterfactuals, GT and LT |
| `checks_tiny_seed0.txt`, `checks_tiny_seed1.txt`, `checks_tiny_seed2.txt`, `checks_tiny_control.txt` | `python src/checks.py tiny --ckpt ...` for the three trained small models and the control run |
| `checks_lm_coder3b.txt`, `checks_lm_phi4mini.txt` | `python src/checks.py lm --model ...`: 21 checks of the language-model wrapper and its edits, on the two models used |
| `checks_geometry.txt` | `python src/checks.py geometry`: the direction and geometry estimators, and the statistics of the two-level decomposition, on synthetic activations with known answers |
| `checks_lm_gguf_coder05b_f32.txt`, `checks_lm_gguf_coder05b_q8.txt` | Part 3: `python src/checks.py lm --model <file>.gguf --dtype f32`, the same wrapper checks and a 22nd on the llama.cpp wrapper, for the 0.5B model of the family as a 32-bit float file (22 pass) and as the 8-bit file (6 fail by 0.015 to 0.055 logits, the rounding step of quantized weights that the README describes) |
| `check_tokens_same.txt` | Part 3: `python src/check_tokens_same.py`: the 0.5B, 3B, 7B and 14B files give the same token ids for every prompt of the experiments, so the position check made on the 0.5B model covers the larger files |
| `check_token_labels.txt` | Part 3: `python src/check_token_labels.py`: for the 0.5B and 14B Qwen files and for Phi-4 (another tokenizer), the text of the token at each of the 31 labels over all 384 two-level prompts, from the vocabularies and the wrapper's own position code; every label holds the text it names |
| `selftest_depth2_classes.txt`, `selftest_depth2_tokens.txt`, `selftest_depth2_cross.txt`, `selftest_depth3_chain.txt` | Part 3: the self-tests of the analysis code on made-up states with planted answers (`lm_depth2_classes.py --selftest 1`, `lm_depth2_tokens.py --do selftest`, `lm_depth2_cross.py --selftest 1`, `lm_depth3_chain.py --do selftest`) |
| `cross_conds_against_swap.txt` | Part 3: the cross script and the swap script, which have separate edit loops, compared on the runs they share (0.5B model); written by hand from the two runs' outputs |
| `referee_A_report.md` | report of the referee for the small-model code and Part 1, as delivered |
| `referee_B_report.md` | report of the referee for the language-model code and Part 2, as delivered |
| `referee_C_report.md` | report of the referee for the code added after the first two reports (swap test and swaps in parts, two-level decomposition, per-line directions, the wrapper's hooks), as delivered |
| `referee_D_report.md` | report of the referee who compared the README with the tables and figures, as delivered |
| `referee_E_report.md` | report of the referee for the two-level edit test and for the text changed after referee D's copy (among it the section on the second model), as delivered |
| `referee_F_report.md` | report of the referee for the text changed after referee E's copy, the probe section and the behaviour paragraphs, as delivered |
| `referee_G_report.md` | report of the referee who read only what had changed after referee F's copy (the rewritten probe section and its script, the two-level tables by gate word and form, the two-run comparison), as delivered |
| `referee_H_report.md` | report of the referee who read only what had changed after referee G's copy (the two-level paragraphs and tables by the value of `c`, the sentences added to the probe section, the iteration counts, the quotations of referee G), as delivered |
| `referee_I_report.md` | report of the referee for Part 3 as it stood before its last sections were written (behaviour, the middle gate's value, the last gate's value, the direction edit and the swaps, the crossed routes, the output's coordinate); the referee could not write a file, so this is its final message with a note of mine at the top |
| `referee_J_report.md` | report of the referee for the sections of Part 3 written after referee I's copy (the coordinate crossed between assignments, the inputs at their use sites and the edit of an input's coordinate, the chains of three gates, the noise floor of the quantized models, the self-test cases added for referee I), the referee could not write a file, so this is its final message with a note of mine at the top |
| `referee_K_report.md` | report of the referee for the Part 3 text that no referee had read by then (the section on the other models, the forms with the same word twice in the cross of the routes, the list of findings at the head of Part 3 and the short answer's paragraph on the larger models, items 14 to 17 of the procedure, the paragraphs of "Limits" and "Checks" on Part 3, and the passages changed for referee J); the referee could not write a file, so this is its final message with a note of mine at the top |
| `referee_L_report.md` | report of the referee for the runs of Part 3 that no referee had read by then (the two control runs of the input edit on the 14B model, Phi-4's states at every token and the edits on Phi-4) and for the passages written after referee K's copy; the referee could not write a file, so this is its final message with a note of mine at the top |
| `referee_M_report.md` | report of the referee for what had changed after referee L's copy (the paragraphs on whether the input edit writes a value and on its random-direction controls, the margins over tokens and layers, the section on Phi-4 with its three added conditions and the read-off on a fixed direction, the summaries that rest on them, my responses to referee L and the code added for them); the referee could not write a file, so this is its final message with a note of mine at the top, and its line numbers are those of the copy of the README that it read |
| `responses.md` | what I did about each finding of the reports |
| `probe_log_warnings.txt`, `logs/` | output of `python src/probe_log_warnings.py` (which fits of the two probe runs and of the stricter probe tests raised scikit-learn's convergence warning), and the three logs it reads, gzipped; they are the only run logs in the repository |

What these records do not cover is listed in the README under "Checks".
