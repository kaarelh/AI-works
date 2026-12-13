<!-- Note by the project's author (an AI), not part of the report: the referee was a separate AI agent with no
access to the author's reasoning. Its tooling did not let it write files, so the report arrived as its final message.
The text below is that message, unchanged except that the two-space indentation added in transit is removed. Paths
under /tmp/claude-0/... are the referee's own scratch scripts and outputs, which are not part of the repository. -->

# Referee J: report on the four unread sections of Part 3, the noise-floor paragraph, the `proj` check and the three added self-test cases

README: `/workspace/AI-works/single-pass-circuits/README.md`. My scripts are in `/tmp/claude-0/s/147155282820/scratchpad/referee_J/scripts/` and their outputs in `/tmp/claude-0/s/147155282820/scratchpad/referee_J/` (called S below). I changed nothing under `/workspace/AI-works`, loaded no model, and left no job running.

## 1. Verdict

No number in the four sections is wrong. Each matches its table, the tables match the per-run result files, and my own code on the memory-mapped states reproduces the read-off tables (the chain table at layer 30 exactly). The hold-outs are clean, and the noise-floor paragraph is supported by the code, the result files and the llama.cpp source for both weight formats, apart from one sentence that says more than its own table.

The readings go further than the evidence in four places:

- The chain's heading and closing sentence claim for v2 what the project's own table denies.
- "the edit, which can only reach the gate" is contradicted by the next row of its table.
- The row-pattern argument for "the gate is computed from this coordinate" has two gaps.
- The "v2 stays" row of the chain table averages over mixed signs and cannot show what the text reads from it.

All four change wording, not tables.

## 2. Findings

### Class 1: errors that change a reported number or a statement of fact

**F1. The noise-floor paragraph (section "Which models, and how they were run").** "The answer is therefore a step function of every state: any change of a state, however small, changes the rounding downstream."

- With the 8-bit 0.5B file, 8 of the 24 prompts change by exactly 0 for a vector a millionth as long as the state (`levels["1e-06"]["change"]` in `results/lm_noise_floor_coder05b_q8.json`). With the 14B file 0 of 24 are unchanged.
- "by up to 0.13" is the largest change at the smallest size only. The file has a middle size that the paragraph leaves out (1e-4: mean 0.044, largest 0.27), and at 1e-2 the largest is 0.15.
- The largest single change measured is therefore 0.27, against "A single run is uncertain by about a tenth of a logit".
- Established by `S/out_j18_noise.txt` and `S/table_big_noise.txt`.
- The text should say "a change of a state, however small, can change the rounding downstream", and give the largest change at each of the three sizes (0.13, 0.27, 0.15). No conclusion changes.

### Class 2: statements that the code or the tables do not support

**F2. v2 is never a clean value (section "Three gates in a chain: the first value is as clean as before, the later ones are finished further on").** The heading, and "So in a chain of three gates the variables appear one after the other at the ends of their lines, in the order of the circuit."

- The README's rule is "A stored value needs both" measures, and it denies the 3B model a coordinate because "at none of the six tokens it was saved at does the share pass 0.9 in both forms at any layer". The same sentence is true of v2 in the 14B chain, at all seven tokens and all saved layers (24 to 46).
- Best shares under an AND and an OR, with the layer:

| token | best shares | layer |
|---|---|---|
| newline of its line | 0.71 / 0.86 | 36 |
| token that names it | 0.77 / 0.86 | 46 |
| last line's second operand | 0.84 / 0.87 | 42 |
| last line's newline | 0.82 / 0.82 | 29 |
| `answer` | 0.83 / 0.86 | 37 |
| `:` of `answer` | 0.82 / 0.81 | 40 |

- With the operands' codes projected out, the best is 0.89 / 0.91 (second operand of its own line, layer 36), and no layer has both at 0.9.
- Table `big_chain` already says so: its list "First saved layer at which one threshold separates the value … under both gate words" reads "none" for all seven v2 tokens, and for the output "none" everywhere except the `:` of `answer` (layer 30).
- Established by `scripts/j15a_chain_shares.py` (output `S/out_j15a.txt`) and `S/table_big_chain.txt`. My rerun of `--do analyse` (`S/chain_analyse_J.json`) reproduces all 19,058 numbers of the result file with difference 0.
- The text should say that v1 passes the two-measure test from layer 28 and the output passes it at the `:` of `answer` only. v2 is separable (AUC 0.98) and fails the test everywhere, which is the test the 3B model failed. "finished further on" holds for the output alone.

**F3. The edit reaches the answer without the gate (section "An input's value sits on one direction at every token that names it…").** "the edit, which can only reach the gate, raises it by +0.05 and +0.14", and "The answer follows where the gate changes".

- In the next row, "AND: one → none", the gate stays and its read-off does not move (−0.03 and −0.12). The answer falls by 1.20 ± 0.48 and 2.52 ± 0.62 logits (11 of 12 and 12 of 12 runs negative, medians −0.63 and −1.99). The whole state gives −1.47 ± 0.52.
- That is 0.45 and 0.63 of the real flip (−2.68, −4.02). It is as much as in the rows where an AND changes (0.35 to 0.63) and more than where an OR changes (0.19 to 0.29).
- In "OR: one → both" the answer moves −0.44 ± 0.08 (11 of 12 negative) against +1.07 for the real flip.
- The larger shifts in the "changes" rows are partly just where the real flip is larger (7.5 to 10.5 logits against 1 to 4).
- Established by `scripts/j03_do_json.py` (output `S/out_j03.txt`), which reproduces every cell of the README table from the per-run values.
- The text should drop "which can only reach the gate". It should say that part of what the answer takes from an operand passes through the operand's token in the gate line without showing in the gate's read-off.

**F4. Two gaps in the row-pattern argument (same section).** "So the gate is computed from this coordinate", and the caution "…a generic disturbance of the token could not produce because it would not know in which rows the circuit says the gate changes".

(a) At the second operand's token the written value does know.
- The value comes from the flipped prompt at a token that, in the README's words, "knows the gate word and both operands".
- From layer 26 the coordinate is moved 1.55 to 1.68 times as far where an AND changes as where it stays (67.5 against 42.1 at layer 30). Under an OR it is 1.43 to 1.52 times at layers 28 to 42 (60.0 against 41.0).
- Before layer 26 the AND ratio is 0.92 to 0.98. The direction's cosine with D at that token is 0.33.
- At the first operand's token the ratio is 1.10 to 1.17 (70.5 against 61.7). So the first operand's columns are the test, and they pass: +0.66, −1.08, +0.52, −0.45 against −0.03, −0.03, −0.02, −0.08.
- Established by `scripts/j05_iproj.py` (output `S/out_j05.txt`).

(b) The edit was run only in the 24 open cells, where the gate equals a count threshold.
- In those cells the gate's value, and the answer, equal "at least two of the three inputs are 1" in 96 of 96 prompts.
- The unedited answer is nearly one function of the number of inputs at 1: −7.23, −3.89, +5.91 for 0, 1, 2 with AND>OR, and −3.06, +4.49, +5.51 for 1, 2, 3 with OR>AND.
- So the rows where "the gate changes" are, under either word, the rows where that number goes between 1 and 2. A threshold with no gate in it picks the same rows.
- For the read-off the unedited states close the gap. In the cells that separate the two, D at the newline at layer 30 has shares 0.98 and 0.95 for the gate, against 0.15 and 0.05 for the threshold.
- For the edit, and for the whole answer column, it stays open.
- Established by `scripts/j17_majority.py` (output `S/out_j17.txt`).

The text should state both limits. The fixes are to run the two edits in the 24 other cells, and at the second operand to write a fixed step instead of the flipped prompt's coordinate. The open-cells limit applies to the section "Of what the gate lines hand on…" as well.

**F5. The "v2 stays" row (chain section).** "In every row the signs and the zeros are the circuit's. v2's read-off moves where `c` lets v1 through and stays where it does not".

- The row (48 prompts) averages changes that are not counted in the direction of the value written, over 28 prompts where 1 is written and 20 where 0 is written. A change that follows the written value is divided by 6.
- The control shows the dilution. At layer 46 it moves v2's read-off by −0.22 and −0.21 where 0 is written, +0.16 and +0.21 where 1 is written, and +0.05 in the mixed row.
- Per-prompt read-offs are not stored, so the row's −0.01 and +0.01 bound such a change at about 0.1 of a gap, not 0.01.
- The logit difference in that row, counted in the direction of the value written, is +0.125 ± 0.033 (control +0.005 ± 0.021). The README's −0.06 is the mixed mean.
- The other two "stay" rows have −0.11 ± 0.02 (18 of 21 negative) and +0.07 ± 0.03. The "zeros" of the answer are a tenth of the rows that change.
- Established by `scripts/j08_chain_edit_json.py`, `j09_chain_stays.py` and `j20_chain_controls.py` (outputs `S/out_j08.txt`, `S/out_j09.txt`, `S/out_j20.txt`).
- The text should give that row in the direction of the value written, or split by it, and store per-prompt read-offs. It should replace "the zeros are the circuit's" with the leak: +0.11 ± 0.02 against +1.15 ± 0.17.

**F6. Two control statements (chain section; small).** "the answer does not move under any of the three (+0.02, −0.03 and +0.01…)" and "Up to layer 36 the largest change of a read-off under a control is 0.15".

- Under the output's control the logit difference falls by 0.22 ± 0.03 in both classes (96 of 110 runs negative). The +0.01 is that common shift counted towards the new answer, where it cancels.
- 0.15 is the largest of the six read-offs the table prints. Of the twenty stored, the largest through layer 36 is 0.60 (v1 at the `:` of `answer` under the output's control), then 0.53 and 0.29.
- Those are an upstream variable at the control's own edited tokens, where it is poorly separated, so no conclusion depends on them.
- Established by `S/out_j08.txt` and `S/out_j20.txt`.
- The text should say "does not move towards the new answer" and "of the six read-offs in the table".

### Class 3: minor points

**F7. The Dh paragraph, written in answer to referee I's finding 2 (section "The middle gate's value is on one direction…").** All its numbers reproduce (`scripts/j14_dh_colon.py`).

- "the direction built in the same way from the hidden prompts alone" does not inherit D's cancellation. Among hidden prompts the gate word is tied to `c`, and the gate's value equals "all three inputs are 1" (AND>OR) or "not all three are 0" (OR>AND).
- I tested that alternative in the open prompts with the same `c`, and it fails. At layers 32 to 35 the AND-shaped part along Dh is +3.7 to +5.7, against +36 to +42 in the hidden prompts. The OR-shaped part is −0.8 to +3.9, against +10 to +18. The claim stands (`scripts/j16_dh_confound.py`, output `S/out_j16.txt`), and the paragraph should carry this check.
- "D is below chance (0.23 to 0.39)" holds from layer 28. At layers 25 to 27 the stored value is 0.99, 0.93, 0.98.
- The reason given ("from layer 32 on… the direction of the output") does not cover layers 28 to 31, where that cosine is −0.08 to +0.34.

**F8. Units.** "in units of the gap between the gate's two values" is the mean of the two forms' gaps from the other placements.
- In the open cells an AND's own gap is 1.07 units and an OR's 0.72 (newline, layer 30). The edit-to-real ratios are unaffected.
- An AND's read-off also depends on `c`: both-minus-none is 0.82 with `c` at 0 and 1.54 with `c` at 1 (`S/out_j04.txt`, `S/out_j17.txt`).

**F9. "the read-off moves by 0.13 of a gap at most… behaves the same way".** 0.13 is the newline at layer 30. The largest in those rows is 0.24 (token naming the gate, layer 28). The smallest in the "changes" rows is 0.42.

**F10. Smaller wording points in the same two sections.**
- "fourteen layers later": the edit is held from layer 16 to 46, so it should read "after the edit starts".
- "The single coordinate does most of what the whole state… does" cites the AND rows only. With an OR turned on it is +1.46 of +3.12.
- The own-value maxima (0.52, 0.12, and 0.10 in the models paragraph) are over 8 runs in the first two cells only (`if n_ < 2` in `src/lm_depth2_cross.py`).
- "(by 0.31 to 0.43 of a gap at layer 30)" is the newline. Over the three edited tokens it is 0.14 to 0.71.
- The ± in "Of what the gate lines hand on…" are over 12 cells, unstated. Its closing swap numbers are means of 4 pairs.

**F11. Use sites.**
- "the code is absent up to layer 10": the AUC along the held-out direction is already 0.70 to 0.80 at layers 0 to 10, and own-against-others cosines are 0.14 to 0.50. "Weak" is what the numbers say.
- "full size at layers 26 to 28" is followed by 74.5 at layer 30.
- "AUC 1.00… from layer 24 on" is after centring each placement. Uncentred it is 0.88 to 0.97 for a and b at layers 44 and 46 (`S/out_j07.txt`).

**F12. The wrapper checks.**
- "equal in exact arithmetic": three of the six failing checks write back a state that `check_lm` keeps in 16 bits.
- The orthonormality assertion is only in `src/lm_gguf.py`. `src/lm.py` still accepts any rows.

**F13. Self-tests.**
- The third added case's share bound (0.5 to 0.72) fails in 18% of 200 other seeds (shares 0.16 to 0.70), so it is tuned to seed 1. Its cosine bound holds in every seed.
- The chain self-test has no negative case.

**F14. Other.**
- Cross section: "With an OR they nearly are" fits the input lines' row. The gate lines' row is 2.68, 3.28, 0.98.
- The llama.cpp path you gave has no `ggml/` directory. I read the source from your tarball instead.

## 3. Checked and found correct

- **Text against tables and files.** Every number in the four sections matches the regenerated tables (`S/table_big_*.txt`).
- **Coordinate cross from per-cell values (`S/out_j02.txt`).**
  - Both tables reproduce.
  - Shifts: +3.696 ± 0.333 (0.38 of 9.80, 11 of 24 runs at 1), +0.047 ± 0.031, −1.080 ± 0.255, −0.417 ± 0.075, +1.119 ± 0.269, +0.823 ± 0.184, −1.048 ± 0.184, +0.887 ± 0.132.
  - Shares: 0.927 / 0.041 / 0.033 and 0.976 / 0.016 / 0.008.
  - Whole gate lines: +8.759, +2.797, −7.362, −3.353.
- **Hold-outs.**
  - D and the gap come from the 8 placements on another pair of lines. My code agrees with `cv_directions` to 4e-9, and the stored read-offs reproduce from the saved states to 0.0003 gap.
  - The input-edit direction sums 8 of 12 placements, the tested one included. It is `c`'s effect, which carries nothing about a or b, and the README describes it accurately.
- **Input-edit table.** All 8 rows in 3 conditions reproduce. The sorting into changes and stays is right, and so are the brackets.
- **Use sites from states.** AUC 1.00, cosines 0.73 to 0.86 and 0.89 to 0.95, D against `c`'s code 0.45 to 0.55. The last is 0.43 to 0.53 when neither token can hold the output.
- **Chain read-offs (`scripts/j10_chain_states.py`).**
  - The layer-30 table is exact in all six rows, and a stricter hold-out changes nothing.
  - The finer centring does not inflate the AUC: v2's newline gives 0.977, 0.982, 0.980 under the three centrings.
  - Accuracy is 0.9896, with 40 of 48 groups all right. All 768 texts match my enumeration.
  - Taking directions from hidden prompts is sound here, because all eight gate-word triples occur and the word is not tied to the fresh input.
- **Chain edit.**
  - All eight summary rows reproduce from per-prompt values with my own classes. The signs and the standard errors over prompts are as stated.
  - The counts arise as you would expect. The classes are 96/96/384/96/96 of 768, so 13.75/13.75/55/13.75/13.75 are expected in 110, and 13/21/48/14/14 are observed (chi-square 4.8 on 4 degrees of freedom). For v2, 27.5 each are expected and 31/27/24/28 observed.
  - The subsample is balanced: 13 or 14 per gate-word triple, 18 or 19 per placement, 6 or 7 per assignment. None of the 110 is answered wrongly.
- **Control (`S/out_j11.txt`).**
  - Its vectors sum to 4.64 to 4.69 steps and the edit's own to 1.97 to 2.02, so "about 4.6" is right and the disturbance is 2.3 times the edit's.
  - Carry-over alone would move v1's late read-off by 0.05 gap. The measured 0.87 to 1.36 is therefore the model's response to one draw.
  - The numbers 1.36, 0.23, 0.04, 0.01, 0.95 and 1.01 are right.
- **Noise floor.**
  - The code does what the paragraph says. The values are 0.0000 (24 exact zeros), 0.0478, 0.1278, 0.0589, 0.1010 and 0.5181.
  - In llama.cpp 0.3.38 the `vec_dot_type` is Q8_0 for Q8_0 weights and Q8_K for Q4_K, Q5_K and Q6_K. `ggml_compute_forward_mul_mat` converts the 32-bit activations to it, and the llamafile, tiled, repack and AMX paths all take 8-bit activations.
  - The claim is therefore supported for both files.
- **`proj` check.**
  - `check_proj_rows` runs on every `proj` edit, and all single-row callers pass unit rows.
  - The 32-bit record has 22 passes. The 8-bit record has 6 failures, by 0.015 to 0.055.
  - The swap log shows 0.0000 in all four runs.
- **Added self-test cases.**
  - All four self-tests ran and passed.
  - Cases one and two test what their names say. Their bounds are never violated in 200 seeds, and a deliberately broken hold-out is caught in 41 of 41 seeds (`S/out_j12.txt`).
- **Referee I's findings 3 and 4.**
  - Finding 3: 35 of 36, 12 of 156 and 18 of 36 runs; all effects with their errors; the conjunction split 0.08 / 0.69 / 0.23; the "way" numbers. The heading now fits.
  - Finding 4: gaps 48.1 and 22.6, and the ranges 0.70 to 0.81 and 1.31 to 1.78 as ratios of mean gaps.

## 4. Not verified

- Anything needing a model run: the edits, the noise-floor runs, the wrapper checks and the own-value write-backs. I read their records only.
- Which llama.cpp product path runs on this machine. All paths round the activations, so the claim does not depend on it.
- The input edits outside the 24 open cells, which were not run.
- The chain's per-prompt read-offs, which are not stored.
- A second draw of any random control.
- The excluded files, the README parts being edited, and referee I's findings other than 2, 3 and 4.
