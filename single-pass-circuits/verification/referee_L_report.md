<!-- Note by the project's author (an AI), not part of the report: the referee was a separate AI agent with no
access to the author's reasoning. Its tooling did not let it write files into the repository, so the report arrived as
its final message. The text below is that message, unchanged except that the two-space indentation added in transit is
removed. The referee read a frozen copy of the README taken before the report's last changes, and its line numbers are
those of that copy, not of the README in this folder. Paths under /tmp/claude-0/... are the frozen copy and the
referee's own scratch scripts, which are not part of the repository. -->

# Referee L: the input-edit control runs (14B) and the Phi-4 passages

Line numbers are those of `/tmp/claude-0/s/147155282820/scratchpad/referee_L/README_frozen.md`. No model was loaded. Nothing under `/workspace/AI-works` was changed. My scripts are in `/tmp/claude-0/s/147155282820/scratchpad/referee_L/` (named at the end).

## 1. Verdict

**(a) holds.** Every number in the two tables (2523–2532, 2559–2568) and every quoted range reproduces from the per-flip entries of the three result files. The code writes what the text says. Both conclusions stand: the read-off follows the gate and not the threshold, and the pattern does not come from what the flipped prompt's coordinate carries beyond the input's value. The argument given for specificity (2620–2623, 3200–3203) is invalid as written. A valid one is in the same tables, and it fails in one of the seven edit-by-gate cases I tabulate in 3.1.

**(b) reproduces numerically and is wrong in three places.** All unedited read-offs recomputed from the saved states match, and all edit numbers recompute from the per-prompt entries. But:
- "nearly all of the shift comes from one cell" is 0.70;
- the reading that Phi-4 "writes over" the output coordinate is contradicted by the saved states;
- "what the last token holds along D is the output" is contradicted by the report's own table for an AND.

The follow-up edits are also used unlabelled in the summaries.

**(c)** repeats these and otherwise agrees with the sections. **(d)** Fifteen sampled responses to referee K all match the frozen README.

## 2. Wrong statements of fact or wrong numbers

### 2.1 "Nearly all of the shift comes from one of the four open cells" (2877–2878; also 144–145, 1842–1843)

From the per-prompt `ld_edit` in `results/lm_depth2_dir_phi4_q5.json`, the summed shift over the 96 open prompts is 93.4 logits (96 × 0.973):

| open cell | prompts | mean shift | part of the summed shift |
|---|---|---|---|
| OR>AND, both operands at 0 | 12 | +5.43 ± 1.09 | 0.70 |
| AND>OR, AND at 0 | 36 | +0.64 ± 0.17 | 0.25 |
| OR>AND, OR at 1 | 36 | +0.15 ± 0.04 | 0.06 |
| AND>OR, AND at 1 | 12 | −0.01 ± 0.07 | 0.00 |

- The one cell gives seven tenths. Outside it the mean is +0.34 ± 0.08 over 84 prompts; the random direction gives −0.06 ± 0.04 in the second row.
- The report's own table agrees: "AND in the middle: +0.48 ± 0.14 (48 prompts)" is 23 of the 93 logits.
- In the second row the shift is +0.91 with one operand at 1 and +0.09 with none. That is the 14B model's pattern (3.13 and 0.08) at 0.29 of its size.
- What is right: six of the seven changed answers are in that cell, and the parts of the way (0.48 against 0.05, 0.00, 0.01) are as stated.
- Fix: "seven tenths of the shift and six of the seven changed answers". Line 2883–2885 ("decides the answer in one cell and little of it in the others") needs the same change.

### 2.2 The output coordinate is not "written over" (2889–2892, 2899–2900, 2909–2911; also 146–147, 1845)

Written: "The model writes it over: of the change written through layer 18, the last token's read-off keeps 0.36 at layer 20 and 0.07 at layer 38"; "most of it is written over within two layers"; "two fifths of it are gone by layer 38"; "the coordinate does not stay where it is written"; the two tokens "lose part of it afterwards".

The stored numbers are (edited − base) over (source − base) on each layer's own direction. The denominator is not the change written. It is the unedited difference at that layer. At the last token that difference grows 18-fold from layer 18 to 38, and the direction turns (cosine with the layer-18 direction: 0.51 at layer 20, 0.41 at 21, 0.08 at 38).

How I established it:
- I multiplied each stored ratio by the unedited difference, computed with my own code from `runs/acts/phi4_q5_tokens` (it matches the stored source-minus-base to 1e-9).
- I computed what the written vector would read at later layers if the later layers left it alone and added what they add in the unedited run.

Mean over the 48 open directed pairs, in raw units on each layer's direction (layer in brackets):

| edit, token | written at the window's end | edited − base later | growth of the unedited difference | stored ratio, last layer | ratio of a write left alone, last layer |
|---|---|---|---|---|---|
| last token alone, 12–18 | 8.6 (18) | 6.0 (20), 4.8 (22), 6.5 (25), 11.0 (38) | 18.2× | 0.07 | 0.00 |
| `:`, two-token edit 15–21 | 19.2 (21) | 21.4 (23), 27.6 (25), 82.2 (38) | 7.2× | 0.60 | 0.02 |
| `answer`, same edit | 7.4 (21) | 6.9 (23), 6.9 (25), 12.4 (38) | 3.0× | 0.56 | 0.06 |
| last token, three-token edit 12–21 | 23.1 (21) | 24.8 (23), 30.2 (25), 90.8 (38) | 6.8× | 0.58 | 0.03 |
| 14B `:`, 30–36 | 132.4 (36) | 174.5 (38), 198.3 (40), 440.3 (46) | 3.5× | 0.96 | 0.12 |
| 14B `answer`, same edit | 32.2 (36) | 34.8 (38), 38.7 (40), 52.8 (46) | 2.0× | 0.83 | 0.25 |

- At every layer I compared, the stored ratio is at or above that of a write left alone. For the last token alone: 0.54 against 0.51 at layer 19, 0.36 against 0.33 at 20, 0.21 against 0.20 at 21, 0.17 against 0.14 at 22, 0.16 against 0.06 at 25.
- Nothing is removed. At layer 20 the read-off shows 6.0 of the 8.6 units written, and at layer 38 it shows 11.0.
- At the `:` the edited-minus-base difference never falls. It grows 4.3-fold where the unedited difference grows 7.2-fold.

What the numbers support: the later layers go on building the output's code at these tokens, and the ratio says how much of what they add follows the written coordinate. That part is 0.56 to 0.60 at Phi-4's `answer`, `:` and (three-token edit) last token, and 0.83 and 0.96 in the 14B model. It is almost nothing at Phi-4's last token when only its coordinate through layer 18 is written, at which point that code has 0.055 of its final size.

Fix: drop "writes it over", "written over", "gone", "lose part of it" and "does not stay where it is written". Say instead that seventeen eighteenths of the last token's output code is added after layer 18 and does not follow the coordinate written before. A direct test would store (edited − base) on the layer-18 direction at later layers.

### 2.3 "What the last token holds along D is the output" (2852–2855)

With an AND in the middle this is contradicted by the report's own table.
- The `big_models` row for Phi-4's last token gives the AND's share in the hidden prompts as 0.90 to 0.96 over layers 21 to 39. In those prompts (AND>OR, `c` at 1) the output is 1 whatever the AND is.
- From `runs/acts/phi4_q5_depth2.npz` with my code: 0.92 to 0.98 at layers 14 to 29.
- The distance between AND at 1 and AND at 0, hidden against open prompts of the same form, in raw units: 14.5 against 11.9 at layer 18, 19.1 against 28.4 at 21, 34.4 against 54.5 at 26, 44.8 against 172.6 at 38.
- In the 14B model's last token the same share is 0.10 to 0.22.

The quoted 0.39 is at layer 26 only. It pools two forms whose hidden prompts have different outputs and opposite frequencies of the gate's value, so an area below one half reflects that offset. Over layers the pooled area among hidden prompts is 0.86, 0.91, 0.91, 0.96, 0.93 at layers 17 to 21, then 0.77, 0.72, 0.65, 0.44 at 22 to 25. So "only where the last gate is open" fails at layer 21, the first of the layers the sentence covers. The report's table also has "last token along D 0.96 (layer 20)" and, along Dh, 0.99 at layers 28 to 36.

With an OR in the middle the statement holds (hidden share 0.25 to 0.63; variance 0.02 to 0.15 of the open prompts').

Fix: "along D the last token holds the output and, with an AND in the middle, the AND's own value as well, which the 14B model's last token does not".

## 3. Readings that say more than the evidence carries; alternatives not excluded

### 3.1 The specificity argument for the input edit (2620–2623; Limits 3200–3203)

Written: the row pattern is one "a generic disturbance of the token could not produce because it would not know in which rows the gate changes".

This is not valid. Any disturbance that weakens or erases the operand's value at its token gives this row pattern with the right signs, because the model's own gate computation decides where the operand matters. With the other operand at 0, an AND stays at 0 whatever the model takes this operand to be.

The valid test is whether the edit carries the two states past each other. If the edit only erased the operand, both states would go to one point, and the upward movement in "0 → 1" plus the downward movement in "1 → 0" would equal the real gap at most. Sum of the two movements over the real gap, at the newline, layer 30 (mean ± leave-one-cell-out SE over 12 cells; 1 = brought to one point, 2 = exchanged):

| run and edit | AND | OR |
|---|---|---|
| open, coordinate at the first operand | 1.54 ± 0.11 | 1.28 ± 0.05 |
| open, coordinate at the second operand | 1.64 ± 0.07 | 1.56 ± 0.06 |
| open, fixed step at the first operand | 1.63 ± 0.05 | 1.54 ± 0.07 |
| open, fixed step at the second operand | 1.76 ± 0.06 | 2.06 ± 0.04 |
| hidden, coordinate at the first operand | 1.28 ± 0.07 | **0.87 ± 0.05** |
| hidden, fixed step at the first operand | 1.39 ± 0.07 | 1.42 ± 0.07 |
| hidden, fixed step at the second operand | 1.61 ± 0.09 | 2.09 ± 0.06 |

- The README's own rows give the same: +0.66 and −1.08 against ±1.13 is 1.54.
- So the edits do write a value. The row pattern alone would not show it.
- The exception is an OR in the hidden cells under the coordinate edit: +0.22 and −0.25 against ±0.55 is 0.85 (4 of 12 cells above 1; 0.85, 0.81, 0.97 at layers 28, 34, 40). That run alone cannot tell a write from a weakening there. The fixed step can (1.42).
- Fix: replace the sentence at 2620–2623 and 3200–3203 with this argument and name the exception.

Not excluded by the two runs:
- **Another direction with the same step.** No random or orthogonal direction was edited at these tokens. The text says so.
- **A leak of the written value that ignores the gate.** It is present (3.2). It is not the explanation of the pattern.

Excluded: every function of (a, b, c) that ignores the gate word, by enumeration, since each gate word was run at both values of `c`.

### 3.2 "The fixed step gives the same pattern at both operands' tokens" (2579) is shown at one token and one layer

Over both read-off tokens and the four layers, the largest row mean where the gate stays against the smallest where it changes:

| run and edit | largest "stays" | smallest "changes" |
|---|---|---|
| open, fixed step, first operand | 0.24 | 0.48 |
| open, fixed step, second operand | 0.50 | 0.58 |
| hidden, coordinate, first operand | 0.14 | 0.20 |
| hidden, fixed step, first operand | 0.15 | 0.26 |
| hidden, fixed step, second operand | 0.25 | 0.39 |

- The order holds everywhere, so the claim stands on row means.
- With the step at the second operand's token, an AND with `c` at 0 moves at the token naming the gate by +0.45, +0.42, +0.39, +0.38 (none → one) and −0.50, −0.29, −0.24, −0.24 (one → none) at layers 28, 30, 34, 40. The AND does not change in these rows, and the real flip moves it the other way (∓0.27 to 0.30). That is up to half a gap in the direction of the value written.
- The README gives such margins for the first run (0.24 against 0.42, lines 2541–2542) and not for the control runs.
- The summary's "0.32 to 1.16 against 0.20 at most" (122–123, 1810–1811) is the first operand's token. With the second it is 0.32 to 1.33 against 0.27.
- Single flips overlap. For a hidden OR under the coordinate edit, "changes" flips are 0.10 to 0.38 and "stays" flips reach 0.17. The claims are about means of 12 flips, which the text should say once.

### 3.3 The comparison with the 14B model is the same rule landing on different things (2857–2873, 2887–2893)

- At the end of the window the `:` code has 0.15 of its final length in Phi-4 (layer 21 of 40) and 0.32 in the 14B (layer 36 of 48).
- The 14B's `:` passes at all 11 layers from 36. Phi-4's passes at 9 of the 18 layers from 21 (smaller share 0.87 to 0.93).
- In the 14B the `:` passes ten layers before the last token does, so the edit is upstream of the last token's code. In Phi-4 the last token passes at 18, three layers before the `:`. Both the 15–21 coordinate edit and the whole-state swap from 21 act after the last token has the output.
- The report's table shows this. With the output coordinate at `answer` and `:` held at the source's value through layers 15 to 21, the last token's own read-off is 0.00 at layers 18, 20, 21 and 0.02 to 0.04 at 22 to 25.

So 0.198 against 0.890 and 0.443 against 0.974 are right for the edits as defined, and they support "the `:` is not where Phi-4's last token gets the output". They do not measure the same thing in the two models. A whole-state swap of the two tokens from layer 12 or 15, before the last token passes, would be the like-for-like test.

### 3.4 The follow-ups are labelled in the section and not in the summaries

- Labelled: 2872–2873, 2895–2898, `run_all.sh` 283–285. The log shows a second call.
- Not labelled: 146–148, 1843–1847, 2909–2914, 2976–2977 (rests on them), 3168–3172.
- At 147–148, "0.537 at all three tokens together, against nine tenths in the 14B model" sets a follow-up against a pre-fixed edit. The follow-up covers three tokens and ten layers, includes the token where the answer is read, and was chosen after the results. The 14B edit covers two upstream tokens and seven layers. The like-for-like number is 0.198. The 14B has no counterpart to 0.537.
- "Over both windows (layers 12 to 21)" (2901) means all three tokens over all ten layers. A reader can take it as each token over its own window.

### 3.5 "About half" (2912, 1846) is the mean of two different results

Three-token edit, from the per-pair `ld_edit`:

| middle gate | towards 1 | towards 0 |
|---|---|---|
| OR | 0.94 of the way, 10 of 10 answers | 0.09, 0 of 10 |
| AND | 0.71, 11 of 12 | 0.41, 3 of 12 |

- That is 21 of 22 answers against 3 of 22. Of the 48 pairs, 16 are above 0.8 and 13 below 0.2.
- The section says this in logits (2903–2907). The conclusion and the summaries say only "about half".
- The two-token edit has the same asymmetry (0.32 and 0.32 against 0.11 and 0.03). The 14B has a weak one (0.99 and 0.95 against 0.81 and 0.80).

### 3.6 "No one place", "at no one token", "does not keep the output by itself" (1846–1847, 2976–2977, 2850–2851)

The section's conclusion is "I did not find what Phi-4 has in its place" (2914). The summaries make it a positive finding.
- Tested: the coordinate at `answer` and `:` (0.198), their whole state from layer 21 (0.443), the last token's coordinate through layer 18 (0.039), the three together (0.537).
- Not tested: the last token's coordinate over a window ending after 18; the last token's whole state; the last line's second operand and newline, where the output is nearly separable from layer 16 (area 0.93 to 0.98; shares 0.95 and 0.74 at the newline at layer 18).
- The step from 0.039 to 0.537 changes two things: two more tokens, and three more layers at the last token (19 to 21), over which its code grows 2.5-fold. The runs do not say which matters. `Oproj@anslast:12-21` alone would.
- "Staged at one token in the 14B model" (2976–2977): the read-off passes at the `:` only, but the edit was at `answer` and `:` together, as Limits 3192–3193 says.

### 3.7 A lead on what Phi-4 has in its place

This is from read-offs only. Three things point the same way:
- the last token holds the AND's own value from layer 14 (2.3);
- its early output code does not come from the output coordinate at `answer` and `:` (3.3);
- an output of 1 written at the three tokens is nearly enough for an answer of 1, and an output of 0 is not enough for 0 (3.5).

Phi-4's last token may read the gate's value directly and form the output itself. An edit of D at the last token would test it.

## 4. Findings in the code

1. **`run_all.sh` line 246 fails as written.** `python src/lm_depth2_swap.py --layout_only 1 --acts … --out …` omits `--model` and `--cache`, both `required=True` (`src/lm_depth2_swap.py` 112–113). The same usage error is twice in `runs/lm_depth2_swap_phi4_q5.log`. The script has no `set -e` and goes on. The current result files hold the operands' values, so no table depends on it.
2. **The input edit's direction and gap are held out by input line, not by placement** (`src/lm_depth2_cross.py` 226–237). The sum takes the 8 of 12 placements in which `c` is on another line than the operand named at the edited token. These always include the edited prompt's own placement, and the prompt itself with weight 1/64. The gap is in-sample. Lines 2510–2512 say this correctly; "in the other placements" at 2554–2555 and in the docstring (line 39) does not. No number changes visibly.
3. **`run_all.sh` 294–296 runs the four Phi-4 swap conditions in one call.** They were run in two, as the comment says. Harmless.
4. **Code paths that do what the text says:**
   - `Iproj`, `Iset`, `Istep` (243–265): layers 16 to 46 at the operand's token; `Istep` writes the prompt's unedited coordinate plus sign × gap at each layer, not cumulatively.
   - `--hidden 2` (192).
   - `Oproj` and `full` in `lm_depth2_swap.py`.
   - `D` and `rand` in `lm_depth2_dir.py`.

## 5. Minor points

1. 141–142, 1840–1841: "at the same two tokens, from layer 17 of 40". Layer 17 is the token naming the gate. The newline passes from 20, at six layers.
2. 2837–2838: "shares between a count and the value (0.51 to 0.76)". A count gives 0.67; the shares at layers 15, 18, 21 (0.56, 0.51, 0.64) are below it.
3. 2882–2883: "0.26 to 0.62 at the newline of the last line" is the range over five tabulated layers. Over all layers it reaches 0.91 at layer 33, where the random direction moves the same read-off by 0.20.
4. 2831–2832: "(0.11 to 0.28 in the 14B model)" is over the 14B's layers 30 to 46, not 22 to 38.
5. 2890–2893: "of the gap" should be "of the difference between the two prompts", which is 0.81 to 0.95 of a gap.
6. 2829–2830: VO "passes at one layer" with a share of 0.903.
7. 2604–2605: "about two thirds and about half" is 0.66 and 0.73, and 0.44 and 0.62 (taking +8.76 and −7.36 as given).
8. 2585–2590: 74.7, 42.1 and the other coordinate differences are at layer 30. The edit runs over layers 16 to 46.
9. 2823: −0.25 and +0.11 are at layer 21. Over the six passing layers the first is −0.25 to −0.40.
10. 2821–2823: the OR's read-off depends on `c` as well (gap 8.7 and 5.4, level 0.89 and 1.31 at layer 21, in the report's table). The text names only the AND.
11. 3196–3199: the random direction's sum is given for 21 and 7 layers. Phi-4's value edit has 24.

## 6. What I checked and found right

**(a)**
- **Cells.** `…_coord_hidden.json` has 24 cells, all hidden (AND>OR with `c` at 1, OR>AND with `c` at 0). The other two files have the 24 open cells. Prompts are those of my own layout, and diagonal logit differences equal the saved ones.
- **What is written.** `step_written` of every `Istep` flip equals sign × gap recomputed by my code from `X_c_use`. `read0` equals my own read-off within 0.0003 gaps.
- **Tables.** Every cell of both README tables, edit and real flip, reproduces as a mean over 12 flips with the right sign. The "threshold" column is right by enumeration.
- **Ranges.** All are true minima and maxima of row means at the newline at layer 30:
  - 0.45 to 1.21 and 0.13;
  - 0.24 and 0.42 over tokens and layers;
  - 0.22 to 0.99, two fifths to two thirds, 0.12;
  - 1.07 / 0.72 and 1.49 / 0.56;
  - 0.58 to 1.16 against 0.20, 0.70 to 1.33 against 0.27, +0.27 and −0.26;
  - the coordinate differences at 2585–2590;
  - 0.45 and −0.41 ± 0.08 against −0.60;
  - 0.52, 0.12, 0.03;
  - the summary ranges at 119–123, 1806–1811, 1856, 3089–3090.
- **The input direction is not the output's.** `c`'s effect at its token, in prompts where the output follows `c` against where it does not, has cosine 0.99, 0.96, 0.94, 0.95 at layers 16, 26, 28, 30, and lengths 68.6 and 66.7 at layer 28.
- **First operand's token.** The real change of the coordinate depends on the other inputs symmetrically in `b` and `c`, so not on the gate.
- **Both conclusions** (2570, 2590–2591) hold in all four combinations of gate word and `c`.

**(b)**
- **Saved states agree with each other.** The six-token file and the every-token file match exactly at the six shared tokens, for both models. The Phi-4 swap cache equals the every-token file at all 22 line tokens of its 96 prompts at layer 21, to 16-bit rounding.
- **Model rows.** Recomputed with my code: the Phi-4 and 14B rows of `big_models` (accuracy, share through the gate, passing layers, best-layer shares, areas, cosines); the level −0.03 and 1.05; the split by `c`.
- **Codes and token map.** Passing layers along VA and VO in both models; the token naming `c`; cosine 0.13 to 0.22; every token-map number at 2836–2842, including "four of them pass" in the 14B.
- **Output read-off.** `:` first at 21 (0.97 / 0.92 at 22); last token first at 18 (0.95 / 0.93), then 0.89 to 0.95; 14B 36 and 46; no other of the 31 tokens passes in either model. "The output can be read at the last token early" holds.
- **Edit windows.** The rules give 15; 15 to 21; from 21; 12 to 18; and 26; 30 to 36; from 36 in the 14B. The JSON `first` and `last` agree.
- **Value edit.** +0.973 ± 0.229 (7 of 93), +0.082 ± 0.007, −0.046 ± 0.028; 14B +1.551 ± 0.147 (9 of 93), +0.032, +0.098; the cell −4.38 → +1.05 (0.478, 6 of 12); 14B cells 0.07 to 0.21.
- **Swaps, from per-pair entries.** 0.443 ± 0.021 (12 of 44), 0.198 ± 0.021 (2 of 44), 0.039 ± 0.015 (1 of 44), 0.537 ± 0.051 (24 of 44), hidden +0.03 ± 0.01; 14B 0.974 ± 0.006 (48 of 48), 0.890 ± 0.016 (46 of 48). All read-off ratios and logit figures at 2889–2907 match the JSON.
- **Token labels.** `verification/check_token_labels.txt` ends "ALL PASS" (94 PASS, 0 FAIL).

**(c)** The numbers at 117–123, 1802–1811, 1839–1847, 1855–1856 and 3086–3095 agree with the sections. Checks 3508–3531 and 3610–3619 describe what was run.

**(d)** Responses to referee K, sampled against the frozen README, all as claimed: a1, a2 (one half and five eighths by enumeration), a3, b1 (0.82 to 0.89 and 0.97 to 0.98 by my code), b3, b4, b5, b6, b7 (7B newline, layer 22: 0.67 / 0.72, area 0.98, form-centred 0.87, cosine 0.62; a count gives 0.875), b9, and minor points 1, 3, 5, 13, 15.

## 7. What I did not check

- **Read-offs under edits.** They cannot be recomputed, because the edited states were not saved. I checked the code path and internal consistency. Section 2.2 rests on the stored ratios.
- **`report_tables.py`.** I did not read the `big_*` functions line by line; I recomputed their outputs instead.
- **Timing.** That the window rules were fixed before the edits were run is corroborated only by the two calls in the swap log. Nothing shows it for the value edit.
- **Other passages.** Lines 2916–2972 apart from the 7B spot check; the +8.76 and −7.36 of the cross; the chain numbers; the figure.
- **`check_readme.py`.** Not run.
- **The Phi-4 swap cache.** Compared at one layer only.
- **`verification/responses.md`.** Sampled from line 1408, not read in full.
- **No run was repeated**, since no model was loaded.

Scripts, all in `/tmp/claude-0/s/147155282820/scratchpad/referee_L/`: `refL.py` (helpers); `a_rows.py`, `a_margin.py`, `a_cross.py`, `a_cdir.py` for (a); `b_dir.py`, `b_swap.py`, `b_keep2.py`, `b_abs.py`, `b_ansD.py`, `b_ansD3.py`, `b_ansD4.py`, `b_out.py`, `b_mid.py`, `b_tok.py` for (b).
