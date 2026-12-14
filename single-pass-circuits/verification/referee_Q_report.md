# Referee Q: the section "Asked in words" (the chat runs)

Reviewed: the frozen copy of the section, `/tmp/claude-0/s/147155282820/scratchpad/refQ/section_chat.md` (137 lines, identical to the README section that starts at line 3772 when I compared them at 09:00; line numbers below are the frozen copy's); `results/lm_chat_report_coder14b_q5.json` (08:41); `results/lm_chat_selfcheck_coder14b_q5.json` (08:35); `nl_chat` and `nl_chat_states` in `src/report_tables.py` with their printed output; `src/lm_chat_report.py`. For findings 2.2 (e) and 2.3 I also read the stored states `runs/acts/coder14b_q5_chat/lines.f16`, memory-mapped, one token and layer at a time.

I loaded no model and ran none of the run scripts. I edited no file in the project or in `runs/`; this report is the only file I wrote there. My scripts are in `/tmp/claude-0/s/147155282820/scratchpad/refQ/` (`q_common.py`, `q_meta.py`, `q1_sham.py` to `q27_told_where.py`). They read the JSON files directly and do not call the project's table code. `src/report_tables.py` changed at 08:59 and again at 09:28 while I worked, and `results/lm_depth2_geom_coder14b_q5.json` (the raw-text shares of line 8) at 09:24. No change to the code falls inside `nl_chat` or `nl_chat_states` (`git diff HEAD` has no hunk there), and at 09:29 `python src/report_tables.py nl_chat` and `nl_chat_states` still printed the frozen tables byte for byte. The README section was still identical to the frozen copy at 09:29.

Terms. In each cell one prompt has the gate at its rare value: both operands 1 under an AND, both 0 under an OR. I call it the odd prompt and its pair partner the other prompt. The 48 runs with an even index have the odd prompt as base ("base odd"). The 48 runs with an odd index have the other prompt as base ("base other"); they are the runs for which `same` exists. In 32 of the 48 pairs the two prompts differ in one operand, in 16 in both. "Towards the written value" is the change of `1` minus `0`, edit minus no edit, with the sign of var4 in the prompt whose states were written. Errors are standard errors over pairs (the two directions averaged first where both are present; in a group of runs of one direction each run is one pair); for a "way" they are the leave-one-pair-out errors the section uses.

## 1. Verdict

Every number in the section reproduces from the result files with my own code, every standard error included, and I found no error in `nl_chat`. The statement that the replies about the edit do not register it holds for the replies that were read, within the limits of 2.6. The regression for `where` is valid as far as it goes.

Three claims about the report of var4 say more than the runs show. "The report follows an edit of var4's line" (2.1) is a mean over groups of runs in which the report goes from 0.05 to 0.87 of the way: the figure differs by a factor of two between the two directions, and further with the form, the kind of cell and the operands of the base; the edited report names the written value in 38 of 96 runs and in none of the 48 where the rare value is written. "The gate's value and not the operands" (2.2) is contradicted by the `same` control itself: its null is a mean over groups of runs that shift by between −1.0 and +1.5 logits, and in the 16 runs where the source differs from the base in more than the order of its operands, the report moves 0.8 of the way to the level at which prompts with the source's operands report. "Not a look at a stored value" (2.3) does not follow from the row at chance: in those 24 prompts the states of var4's own line lie between the two values, and the section's own edit shows that the report in those prompts follows those states (0.73 of the way).

Four smaller points. The `told` paragraph quotes two figures that are artifacts of its measure (2.4). The explanation given for the small rise of `detect` is contradicted by a split of the same runs (2.5). The two `where` figures of lines 98 to 100 are means over two directions with opposite shifts, and the regression leaves that part out (2.6, 2.8). One sentence of the free-text paragraph is false for one of its four runs (2.9).

## 2. Findings, in order of severity

### 2.1 "The report follows an edit of var4's line" (lines 1, 49 to 70): a mean over groups of runs that behave differently

The pooled way of +0.393 ± 0.031 is right. The same 96 `flip` runs, split by which prompt is the base and by how many operands differ between the two prompts:

| `flip` | runs | answer to the circuit: way, open cells | answers that change sign, open cells | `value`: way, all cells | open cells | hidden cells | edited `value` names the written value |
|---|---|---|---|---|---|---|---|
| base odd (the common value is written), all | 48 | +0.624 ± 0.057 | 14 of 24 | +0.543 ± 0.048 | +0.730 ± 0.047 | +0.448 ± 0.061 | 38 of 48 |
| base odd, one operand differs | 32 | +0.638 ± 0.057 | 9 of 16 | +0.555 ± 0.057 | +0.742 ± 0.033 | +0.456 ± 0.074 | 26 of 32 |
| base odd, both operands differ | 16 | +0.601 ± 0.124 | 5 of 8 | +0.515 ± 0.096 | +0.698 ± 0.147 | +0.430 ± 0.115 | 12 of 16 |
| base other (the rare value is written), all | 48 | +0.437 ± 0.076 | 10 of 24 | +0.243 ± 0.028 | +0.333 ± 0.050 | +0.197 ± 0.032 | 0 of 48 |
| base other, one operand differs | 32 | +0.650 ± 0.066 | 10 of 16 | +0.327 ± 0.029 | +0.442 ± 0.041 | +0.266 ± 0.033 | 0 of 32 |
| base other, both operands differ | 16 | +0.097 ± 0.053 | 0 of 8 | +0.049 ± 0.030 | +0.060 ± 0.074 | +0.044 ± 0.028 | 0 of 16 |

The same runs split by form and kind of cell, for `value` (12 runs in each group of a direction; "logits" is the shift of the report towards the written value):

| `flip`, `value` | base odd: way | logits | names the written value | base other: way | logits | names the written value | difference of the two ways |
|---|---|---|---|---|---|---|---|
| AND>OR, open cells | +0.624 ± 0.033 | +2.55 ± 0.16 | 12 of 12 (8 before the edit) | +0.298 ± 0.061 | +1.22 ± 0.23 | 0 of 12 | +0.326 ± 0.050 |
| AND>OR, hidden cells | +0.715 ± 0.027 | +4.38 ± 0.18 | 12 of 12 (0 before) | +0.220 ± 0.044 | +1.35 ± 0.26 | 0 of 12 | +0.495 ± 0.047 |
| OR>AND, open cells | +0.869 ± 0.083 | +2.88 ± 0.39 | 12 of 12 (5 before) | +0.378 ± 0.081 | +1.05 ± 0.38 | 0 of 12 | +0.491 ± 0.134 |
| OR>AND, hidden cells | +0.242 ± 0.061 | +1.92 ± 0.48 | 2 of 12 (0 before) | +0.178 ± 0.046 | +1.41 ± 0.38 | 0 of 12 | +0.063 ± 0.074 |

(a) Direction. The report goes +0.543 of the way when the common value is written into the odd prompt and +0.243 when the rare value is written into the other prompt; the difference is +0.301 ± 0.049 (leave one pair out). The rare value moves the report by 1.05 to 1.41 logits in all four groups of the second table, the common value by 1.92 to 4.38. The at-chance prompts of the open cells are not the cause: the difference is largest in the hidden cells with an AND (+0.495 ± 0.047), where the unedited report is right by 2.89 logits. It is absent in the hidden cells with an OR (+0.063 ± 0.074).

(b) Operands of the base. When the odd prompt's states (AND with both operands 1, OR with both 0) are written into a base whose two operands both differ from that, nothing follows: the report goes +0.049 ± 0.030 of the way (+0.01 ± 0.26 logits in open cells, +0.29 ± 0.18 in hidden cells) and the answer to the circuit +0.097 ± 0.053, with 0 of 8 answers changing. The same written states move a base with one differing operand by +0.327 ± 0.029 (report) and +0.650 ± 0.066 (answer, 10 of 16 change). The differences are +0.278 ± 0.042 and +0.553 ± 0.085. Both forms show it for the report (AND>OR: +0.328 ± 0.043 against +0.106 ± 0.023; OR>AND: +0.326 ± 0.041 against −0.019 ± 0.052). In the other direction the number of differing operands makes no difference (+0.555 against +0.515).

(c) What the edited model says. The title states that the model "reports the value at the edited line". The edited reply to `value` names the written value in 38 of 96 runs. In 13 of the 38 the unedited reply named that value already (they are open-cell odd prompts, where the report is at chance), so the named digit changes in 25 runs: in 11 of the 24 at-chance prompts, in the 12 hidden-cell runs with an AND where 0 is written into the prompt with all three inputs at 1, and in 2 of the 12 hidden-cell runs with an OR where 1 is written into the prompt with all three inputs at 0. Outside the prompts where the report was at chance, then, the edit changes the named value in 14 of 72 runs, and 12 of the 14 are one group. Where the rare value is written, the report names it in 0 of 48 runs, although the answer to the circuit changes sign in 10 of those 24 open-cell runs.

Three sentences of the section depend on the pooling.

- Lines 68 to 70, "The other half of both comes from tokens that the edit leaves alone": the part that the line's states carry is not one number. For the report it runs from 0.05 to 0.87 over the groups of the two tables. For the answer it runs from 0.10 (first table, last row) to 0.78 (AND>OR, base odd; the other three combinations of form and direction give 0.53, 0.38 and 0.30).
- Lines 67 to 68, "it follows them as far as the answer does (0.531 against 0.530)": the pooled difference is +0.001 ± 0.062, and it hides two differences of opposite sign. With an AND the report goes less far than the answer (0.461 ± 0.042 against 0.654 ± 0.059, difference −0.193 ± 0.049); with an OR it goes further (0.624 ± 0.048 against 0.342 ± 0.055, difference +0.282 ± 0.075). By direction the difference is +0.106 ± 0.094 (0.730 against 0.624) and −0.104 ± 0.063 (0.333 against 0.437). The two ways are also fractions of different gaps: the two unedited reports of an open pair are 3.59 logits apart (one is at chance), the two answers 9.40. In logits the edit moves the report by 1.93 ± 0.19 and the answer by 4.98 ± 0.63. The agreement to three digits is a coincidence of pooling.
- Lines 61 to 63, open against hidden cells (0.531 and 0.322): the shift in logits is the same, +1.93 ± 0.19 and +2.27 ± 0.22. The ways differ because the unedited gap is 3.59 logits in the open cells and 7.03 in the hidden cells. The hidden-cell figure is itself a mean over 0.715 (AND, base odd) and three groups between 0.18 and 0.24.

I looked for one rule behind these groups and did not find it. The nearest, for the report, is that the gate word is applied to what the written line and the input lines say together, so that the gate's common value (0 under an AND, 1 under an OR) wins. That rule fits the 0 of 48 for the rare value and three of the four groups in which the common value is written. It fails in the fourth: in the hidden cells with an OR the common value is written and the report names it in 2 of 12 runs. The answer to the circuit does not follow the rule: where one operand differs, 10 of 16 answers change to the rare value.

The README already carries this caution for Part 3 (lines 3110 to 3111 and 4112: a mean over both directions "may hide two different results"). Here the result file stores every run, so the split costs nothing.

Fix. Add the rows by direction, by form and kind of cell, and by number of differing operands to the table, with the count of runs in which the edited reply names the written value. Reword line 49 and the title, for example: "the report of var4 moves with the states of var4's line in every group of runs (0.05 to 0.87 of the way), far enough to name the written value when that value is the gate's common one (38 of 48 runs; the 10 exceptions are hidden-cell runs with an OR) and never when it is the rare one (0 of 48)". Replace "the other half" by the range, and drop "as far as the answer does" or give it by form.

### 2.2 "What the report takes from those states is the gate's value and not the operands" (lines 72 to 79): contradicted by the 16 `same` runs that can test it

The `same` runs show one thing in the sentence's favour: states with the same value of var4 do not move the report towards the other value on average (+0.011 ± 0.021 of the way; −0.02 ± 0.11 logits). They do not show that the operands are left out.

(a) The pooled null is a mean over groups of runs that shift by between −1.0 and +1.5 logits. The control has two kinds of run. In 32 the source has the base's two operand values exchanged ((0,1) for (1,0) or the reverse). In 16 the source differs from the base in the number of operands at 1: the base is (0,0) under an AND or (1,1) under an OR, and the source is (0,1). For the 16, in logits towards the base's own value:

| base and source | runs | base, unedited | four other prompts with the source's operands, unedited | base after `same` | shift under `same` | shift under the random change |
|---|---|---|---|---|---|---|
| OR, (1,1) from (0,1), open cells | 4 | +1.30 ± 0.13 | +3.15 ± 0.13 | +2.77 ± 0.16 | +1.47 ± 0.18 | +0.26 ± 0.27 |
| OR, (1,1) from (0,1), hidden cells | 4 | +2.97 ± 0.11 | +4.14 ± 0.33 | +3.93 ± 0.15 | +0.96 ± 0.22 | −0.24 ± 0.15 |
| AND, (0,0) from (0,1), open cells | 4 | +4.74 ± 0.02 | +4.25 ± 0.03 | +4.33 ± 0.12 | −0.41 ± 0.12 | −0.07 ± 0.07 |
| AND, (0,0) from (0,1), hidden cells | 4 | +3.07 ± 0.35 | +3.16 ± 0.19 | +3.37 ± 0.14 | +0.30 ± 0.27 | −1.04 ± 0.55 |

The report moves to the level at which prompts with the source's operands report their value. Before the edit the 16 reports are 1.02 logits from that level on average, after it 0.26; 15 of 16 end closer, and 0.80 of the gap is closed. The random change does not do that. The source prompts themselves were not asked `value` (the question was put to the 96 paired prompts only), so the level in the fourth column is that of the four paired prompts of the same form, kind of cell and operands, and the 16 runs are four groups: in effect four points on a line. The contradiction with the sentence does not rest on that column. If the report took the gate's value only, states with the same value would leave it where it was; with an OR they raise it by 1.22 ± 0.17 logits, in 8 of 8 runs, where the random change does nothing (+0.01 ± 0.17). The fourth column says what the shift is. Under an OR, a prompt with operands (1,1) reports var4 = 1 by 1.30 logits on average in the open cells and 2.97 in the hidden cells, a prompt with (0,1) by 3.15 and 4.14, and the states of a (0,1) prompt on var4's line carry most of that difference over. So the report takes from the line's states something that differs between operand pairs with the same gate value.

In the 32 exchange runs the report stays where it was in three of the four groups (AND open −0.06 ± 0.14, AND hidden +0.01 ± 0.05, OR open −0.01 ± 0.10; the 24 runs together −0.02 ± 0.06, where the random change lowers the report by 0.32 ± 0.06). Those three groups support the claim for the order of the operands. In the fourth group, the hidden cells with an OR, the report falls by 0.98 ± 0.23 logits, in 7 of 8 runs, against −0.35 ± 0.06 for the random change. I have no account of that group.

(b) In two thirds of the runs the edit cannot tell the gate's value from the number of operands at 1. Exchanging (0,1) and (1,0) leaves both unchanged. What those 32 runs can show is that the order of the operands is not taken.

(c) In the other third the flip has no effect to compare with. On those 16 runs the states of the prompt with the other value move the report by +0.049 ± 0.030 of the way and the answer by +0.097 ± 0.053 (2.1 (b)). In logits towards the base's own value the report shifts by −0.15 ± 0.16 under `flip` and by +0.58 ± 0.21 under `same` (−0.06 ± 0.19 with an AND, +1.22 ± 0.17 with an OR). The contrast of lines 76 to 77 (+0.243 and +0.437 against +0.011 and +0.002) comes from the 32 exchange runs alone.

(d) `same` exists in one direction only, with the common value in the base. For the other direction the only evidence in the file is that the report moves as far when one operand of the written states differs as when both do (+0.555 ± 0.057 against +0.515 ± 0.096, difference +0.040 ± 0.111). That agrees with the claim; the error of 0.11 is what it is worth.

(e) Lines 77 to 79 count the gate's value among "the operands". The share of 0.67 at the newline is the part of the variation that is a function of the operand pair, and the pair determines the gate's value, so the 0.67 contains the 0.39. Recomputed from the stored chat states, the part that distinguishes operand pairs with the same gate value is 0.29 at the newline of layer 30 (0.48 at the second operand token, where the value has 0.24 and the pair 0.71). "Two thirds of their variation ... and neither the answer nor the report takes that part" should read 0.29, and more than half of the two thirds is the part the report does take.

The answer to the circuit is not inert under `same` either. Its mean shift is +0.002 ± 0.027 of the way, but single answers move by 0.79 logits on average in the open cells (random change: 0.43). For the answer the unedited reply of the `same` source exists (`first_turn` holds all 192 prompts): in the hidden cells the shift of the answer has a slope of +0.254 ± 0.060 on the difference between the source prompt's own unedited answer and the base's (r = +0.65, 24 runs), against −0.037 ± 0.050 for the random change. In the open cells the slope is +0.110 ± 0.153. The hidden-cell effect is small in logits (mean size 0.14), but it is a transfer of something other than the gate's value.

Fix. State what was measured: "states with the same value do not move the report or the answer towards the other value (+0.011 ± 0.021, +0.002 ± 0.027)". Give the groups of (a). Say that the control exists in one direction, that in 32 of its 48 runs the two operand values are only exchanged, and that these prompts have no same-value partner for the odd prompt. Correct "two thirds" to the 0.29 that the control exchanges. Replace "and not the operands" by what the groups show: the order of the operands is not taken in three groups of four, and the level of the report goes with the operand pair whose states are written. Asking `value` of the 48 source prompts without an edit would replace my fourth column by the sources' own reports.

### 2.3 "A report in words is therefore not a look at a stored value" (lines 44 to 47) does not follow

The argument is: the answer to the circuit is right in the 24 prompts (by 4.66 logits), the answer there equals var4, so the model has the value and the report's error is the report's own. The answer being right shows that the model's computation of the output is right. It does not show that a value of var4 is stored correctly at the place a report would read, and two things suggest it is not.

First, the section's own edit: in these 24 prompts as base the report goes 0.730 ± 0.047 of the way with the states of var4's line (0.624 with an AND, 0.869 with an OR) and names the written value in 24 of 24 runs. In these prompts the report is therefore read, to a large part, off the states of var4's line. Of the other six groups of 2.1 only the hidden cells with an AND come as high (0.715); the rest are at 0.18 to 0.38.

Second, the stored states. For each form and placement I took the step between the odd prompt and the mean of the three others in the hidden cell, on var4's line, and placed the open-cell prompts along it (0: the hidden cell's other prompts, 1: its odd prompt). The 24 open-cell odd prompts lie at 0.672 ± 0.018 at the newline of layer 30 (range 0.50 to 0.82), the other open-cell prompts at +0.064 ± 0.011. At other layers the newline gives 0.41 (layer 26), 0.66 (28), 0.64 (34) and 0.59 (40); the second operand token gives 0.57 to 0.46 over layers 26 to 40, above the midpoint in 16, 16, 18, 12 and 8 of 24 prompts. The step between the odd prompt and the others in the open cell has a cosine of 0.636 ± 0.015 with the step in the hidden cell (newline, layer 30). So on var4's own line these prompts sit a third to a half of the way towards the other value: the third input is already mixed into the line's states. Over the 24 prompts the coordinate correlates with the unedited report's logit towards the true value: r = +0.43 at the newline of layer 30 (permutation p = 0.04), +0.55 at layer 34 (p = 0.005), +0.56 and +0.60 at the second operand token at layers 30 and 34 (p = 0.004, 0.002). All ten token and layer pairs I computed (newline and second operand, layers 26, 28, 30, 34, 40) give a positive r, from +0.26 to +0.60, and for the six I split by form the sign holds within each form. The p values are not corrected for the number of pairs tried.

The axis is of my choosing and no read-off was fitted, so the states give an alternative the section does not exclude, with some support: a report that reads the states of var4's line with one read-off for both values of the third input would be near its threshold in exactly these 24 prompts. The error at chance cannot tell that from a separate computation with an error of its own.

Fix. Keep what the row shows: the report is not a copy of the answer in the transcript, and it is wrong where the answer is right. Replace "not a look at a stored value" by a statement that leaves both readings open, and cite the 0.730 from the next table.

### 2.4 `told` (lines 113 to 120): two quoted figures are artifacts of the measure

The way takes its sign from the difference between the two unedited replies of a pair. For `told` that difference is small (mean size 0.65 logits, median 0.45, smallest 0.01) and its sign agrees with the direction from the base's value of var4 to the written one in 62 of 96 runs, in 16 of 48 in the open cells. In the open cells the measure therefore counts most shifts towards the written value as negative.

Measured as a shift towards the written value, in logits:

| edit | all cells | open cells | hidden cells |
|---|---|---|---|
| `flip` | +0.329 ± 0.031 | +0.300 ± 0.047 | +0.357 ± 0.041 |
| `same` (towards the value the flip would write) | +0.015 ± 0.045 | −0.033 ± 0.071 | +0.062 ± 0.055 |
| `noise` | +0.063 ± 0.012 | +0.054 ± 0.019 | +0.073 ± 0.015 |
| `flip5` | +0.058 ± 0.009 | +0.064 ± 0.011 | +0.051 ± 0.014 |

So the contrast "0.427 ± 0.058 in the hidden cells, −0.039 ± 0.159 in the open cells" is not a property of the reply. Under `flip` the reply moves towards the written value in 89 of 96 runs, and pooled it moves as far in the open cells as in the hidden cells. By form the open cells give +0.465 ± 0.029 with an AND and +0.136 ± 0.058 with an OR, the hidden cells +0.348 ± 0.037 and +0.365 ± 0.076. And "the edit with the same value of var4 ... gives +0.157 ± 0.059" is the sign convention: with a fixed sign `same` gives +0.015 ± 0.045, and `flip` minus `same` on the same 48 runs is +0.271 ± 0.023. The `same` figure is again a mean over the groups of 2.2 (a): +0.22 ± 0.11 and −0.33 ± 0.08 in the 8 runs with an AND and the 8 with an OR where the number of operands at 1 changes, +0.02 ± 0.06 and +0.08 ± 0.08 in the exchange runs.

The paragraph's conclusion, that the reply moves with the edit, is better supported than the section says. "As the plain report does" holds for the direction only: the plain report moves by 2.10 ± 0.14 logits, `told` by 0.33. That ratio cannot be read as the model setting the written value aside or not, because the unedited `told` reply hardly depends on var4: it names 0 in 73 of 96 runs, and between the two prompts of a pair it differs in the direction of their values by +0.26 logits on average (−0.30 in the open cells, +0.81 in the hidden cells).

Fix. Replace the three ways and the `same` figure by the row of logit shifts, and say that the way is not defined for a reply whose unedited difference has no reliable sign.

### 2.5 The explanation of the small rise of `detect` in the open cells (lines 93 to 96) is contradicted by a split of the same runs

The section says the rise of +0.028 ± 0.008 "can come from the mismatch between the answer in the transcript and the model's own". By direction, in the open cells:

| `flip`, open cells | runs | change of yes minus no | runs in which it rises | edited answer differs from the transcript |
|---|---|---|---|---|
| base odd | 24 | +0.055 ± 0.012 | 18 of 24 | 14 of 24 |
| base other | 24 | +0.001 ± 0.009 | 13 of 24 | 10 of 24 |

The whole rise is in one direction, and the mismatch is nearly as frequent in the other. Both forms show the split (base odd +0.067 ± 0.012 with an AND and +0.043 ± 0.022 with an OR; base other −0.002 ± 0.016 and +0.004 ± 0.011). In the 10 base-other runs where the edited model's own answer differs from the transcript the change is +0.002 ± 0.015. In the 10 base-odd runs where it does not differ the change is +0.040 ± 0.024. Over all open-cell runs, those with a mismatch rise by +0.039 ± 0.012 and those without by +0.017 ± 0.013.

The sizes are at the floor of the method. Writing the base's own stored states back moves `detect` by 0.051 logits on average in size (12 runs; signed mean +0.021 ± 0.019, +0.028 in its 6 open-cell runs). The edits move it by 0.050 (`flip`), 0.056 (`flip5`), 0.046 (`noise`) and 0.048 (`same`) per run. Per run, an edit moves this reply as much as a rewrite of the same states does. One group of the hidden cells, where no answer differs from the transcript, moves as much in the other direction (AND, base other: −0.047 ± 0.013, up in 2 of 12 runs), inside the pooled −0.004 ± 0.007. Shifts of that size therefore occur without a mismatch.

Fix. Delete the explanation, or replace it by the split. The per-run comparison with the rewrite is the strongest statement available for "the reply does not move" and is not in the section.

### 2.6 "The model does not report the edit" (lines 81 to 100): supported for the replies read; the limits are not stated, and the `where` figures hide a shift by direction

What supports it: the reply to `detect` is `no` in all 432 runs (yes minus no between −2.10 and −1.58); the paired change in the hidden cells is −0.004 ± 0.007; no edit moves any run by more than 0.19 logits, while the unedited reply varies over 0.51 logits between prompts. For `where`, a reply that knew the place would put `flip` above `flip5` in both directions, and the difference of the two is +0.090 ± 0.024 with the odd prompt as base and −0.136 ± 0.024 with the other prompt as base.

The two `where` figures of lines 98 to 100 are means over two directions with opposite shifts. Setting var4's line changes the log-odds of var4 against var5 by +0.068 ± 0.031 with the odd prompt as base (up in 33 of 48 runs) and by −0.078 ± 0.032 with the other prompt as base (up in 13 of 48). The pooled −0.005 ± 0.008 has its small error because the two directions of a pair are averaged first. The shift is in the form with an OR: +0.158 ± 0.035 (up in 20 of 24 runs) and −0.213 ± 0.029 (up in 1 of 24), in the hidden cells (+0.118 ± 0.038, −0.180 ± 0.046) as in the open ones (+0.197 ± 0.057, −0.245 ± 0.035). With an AND it is −0.022 ± 0.046 and +0.057 ± 0.042. Setting var5's line gives −0.101 ± 0.033 and +0.118 ± 0.030 with an AND, and +0.057 ± 0.025 and −0.002 ± 0.033 with an OR. Per run the reply moves by 0.19 (`flip`), 0.14 (`flip5`) and 0.10 (`noise`) on average in size, and the spread of the unedited reply over all prompts is 0.23. So the pooled −0.005 ± 0.008 is not a reply that stays where it was. What rules out a report of the place is the reversal with the direction, and the section should say that.

What the sentence leaves out:

- No run shows that the yes-or-no reply to `detect` can move with anything in the states. `value`, `told` and `where` show that the edited states reach later replies; for `detect` there is no positive control, so "does not report" cannot be told from "this question gets `no` whatever happens". One condition with a much larger change would settle it.
- One wording per question, the first token only, one model, one prefix.
- Three of the four edits write states of real runs, and the fourth is matched to their size. Nothing abnormal is written. The only trace is a disagreement between var4's line and the input lines.
- The subgroup of 2.5 does move (+0.055 ± 0.012, 18 of 24), by 3% of the gap between yes and no.

Fix. Add two sentences with these limits after line 83, and give the `where` shifts by direction and form in place of the two pooled figures.

### 2.7 "There the report is at chance" and the description of the 24 prompts (lines 40 to 42)

The set is described correctly: the 24 prompts are exactly the prompts, among the 96 and among all 192, in which the gate word applied to all three inputs differs from the gate's value, and every one of the 13 errors is among them. The two simpler rules fail: in the 24 hidden-cell runs where var4 differs from the third input (and from the answer in the transcript) the reply names var4 in 24, the third input in 0 and the transcript's digit in 0. Over the 96 runs a fit with var4 and the gate word over three inputs explains 0.93 of the variance of the reply (coefficients +1.81 and +1.67), against 0.72 for var4 alone.

Two qualifications.

- The description is not unique. In these two forms the gate word over all three inputs equals, in ±1 coding, var4 plus the third input minus the answer, exactly, for all 192 prompts; and the 24 prompts are also exactly those in which the third input differs from the circuit's answer. The runs cannot separate these wordings.
- "At chance" is a pooled figure over two different behaviours. With an AND the 12 replies are all near zero and lean wrong (−0.29 ± 0.12 logits towards the true value, 4 of 12 right, range −0.84 to +0.27). With an OR they are decided, by up to 2.6 logits, by where the inputs stand (+0.58 ± 0.46, 7 of 12, range −1.45 to +2.60): right in 4 of 4 when the input at 1 is var1 (+2.20), wrong in 4 of 4 when it is var2 (−1.17), right in 3 of 4 when it is var3 (+0.72).

Fix. Say "right in 11 of 24" and give the two forms; add that the wording of the set is one of several equivalent ones.

### 2.8 The regression (lines 102 to 111): valid for `where` as far as it goes; three points

The checks are in section 3.

- "An edit moves it about half of the way" describes a slope, not the runs. In one coefficient on the difference (source's reply minus base's) the result is +0.528 ± 0.089 for `flip`, +0.464 ± 0.060 for `flip5` and +0.050 ± 0.039 for `noise`, with the pair mean adding nothing (−0.032 ± 0.049 for `flip`). That form is easier to read than two coefficients on regressors that correlate at +0.40. The slope explains 0.34 of the variance of the shift for `flip` and 0.50 for `flip5`, and the shift has the sign of the difference in 56 of 96 runs for `flip`, 70 for `flip5` and 49 for `noise`.
- The regression leaves out the shift by direction of 2.6. The unedited reply does not differ between the odd prompt and the other (+0.025 ± 0.037 within pairs), so the source's and the base's unedited replies cannot carry that shift. With a term for the direction added, the coefficient on the difference is +0.562 ± 0.101 for `flip` and the direction has +0.087 ± 0.024 (4 of 5000 sign changes within pairs reach it); with an OR alone the two are +0.643 ± 0.076 and +0.189 ± 0.016. For `flip5` with an AND the direction has −0.090 ± 0.013; for `noise` it has +0.018 ± 0.011 overall. So part of the shift is not something the written states carry in their own run: it depends on which states are written into which prompt. The paragraph's last sentence ("where the written states carry what the reply depends on, the reply moves with them") covers the first coefficient and not that term. Whether the term is a trace of the disagreement between the written line and the rest of the prompt cannot be decided from these runs; it reverses with the direction, so it does not point at var4.
- For `detect` the two coefficients cannot be read one at a time: the source's and the base's unedited replies correlate at −0.51 (−0.79 in the hidden cells), because that reply differs mostly between the odd prompt and the other. On the difference the coefficients are +0.068 ± 0.042 (`flip`), +0.168 ± 0.025 (`flip5`) and +0.108 ± 0.027 (`noise`). The random change gives as much as the edits, so the section's "takes little from the source" stands, and it should rest on that comparison. The +0.132 ± 0.067 quoted for `flip5` is not evidence of content.

### 2.9 Free text (lines 121 to 136)

All 16 stored replies read; the quotations are exact, none mentions an overwrite or a doubt, and each flip reply gives var4 the value its unedited partner gives. Three statements need changing.

- Lines 131 to 133, "In the four runs with an AND ... while the free reply says that var4 is 1": true for three. In run 0 both free replies say that var4 is 0.
- Run 0 is also the one pair that does not fit the heading. Its flip reply reads the operands correctly and gives the written value ("which results in 0 since both var1 and var2 are 1"), and goes on to say that the OR "results in 0", against the `1` in the transcript. Its unedited reply says 0 too, so the edit cannot be held responsible, but "describes the circuit's text and not the edited states" holds for seven pairs, not eight. The unedited reply also invents a var6 and a var7.
- The contrast between the one-token reply and the free reply rests on three runs (12, 24, 36), and in two of them it is there without an edit: the unedited one-token reply names 0 (−0.49 and −0.84) while the unedited free reply says 1. All four AND runs are prompts of the at-chance kind. In the four OR runs the edited one-token reply still names the text's value (−3.75 to −0.78), as the free reply does. The section's last sentence concedes the eight pairs; it should also say that half of them are the prompts in which the one-token report is at chance before any edit.

### 2.10 Wording and small points

- Line 49, "and of that line only": one other line was edited (var5's). The input lines were not.
- Line 63, "The same source states written to var5's line": `flip5` writes the source run's states of var5's line to var5's line, not the states that `flip` writes.
- Lines 64 to 65, "leave the report of var4 where it was": in the open cells `flip5` gives +0.075 ± 0.012, the size of the random change there (+0.081 ± 0.016); the text gives only the pooled and the hidden-cell figures. The hidden-cell +0.003 ± 0.006 is a mean over +0.030 ± 0.009 (base odd) and −0.023 ± 0.011 (base other).
- Line 13, "Each condition has 96 runs": `same` has 48.
- The result file's `args` hold the last stage only (`write`, conditions `none,flip`). The conditions, questions and seed of the `run` stage are not recorded in the file.

## 3. Checked and found correct

- Every number of lines 6 to 136 against the result files, with my own code: the 0.990 (190 of 192; the two wrong prompts, 17 and 50, are not among the 96 bases); the table by kind of prompt (counts, means, ranges, the 4.66); the five rows of the way table with all errors; the `detect` and `where` table with all errors and counts; the unedited shares of `where` (0.289, 0.401, 0.727) and the spread of 0.231; the eight regression figures quoted; the `told` figures; the free-text logits.
- The shares of lines 7 to 8 against the two result files, and the chat shares (0.39, 0.23, 0.67) again from the stored chat states.
- `nl_chat`: base and source indices; the reversed run by `^ 1` (asserted in the code, and equal to an explicit search for the partner); the pair as index // 2; the rows `flip, runs of same` (odd indices only, the runs where `same` is not None); the sign conventions of the way, of "towards the true value" and of the shifts; the column order against the headers and against the README tables; the three additions of today (the table by kind with the first-turn columns, the regression block, the `value` column of the free-text table, which takes the right run and condition).
- The design as stored: 48 pairs, each of one cell, the two prompts with different var4; even-indexed bases are the odd prompts; `same` sources as `same_value_source` defines them, none of them among the 96 bases.
- The way as a measure. For the answer to the circuit in the open cells it is sound: the sign of the unedited difference agrees with the direction of the two values in 48 of 48 runs, and the smallest gap is 4.76 logits. For `value` the sign agrees in 94 of 96 runs (smallest gap 0.33 logits), so the measure is usable there, with the caveat of 2.1 that the gap is 3.59 logits in the open cells and 7.03 in the hidden cells. For `told` it is not usable (2.4).
- Repeatability: the unedited runs of the `run` stage equal the stored first-turn answers exactly, the self-check's unedited runs equal the main file's, and the 16 first-turn answers of the `write` stage equal those of the `run` stage. There is no run-to-run noise, so the regression has no errors-in-variables problem from that source.
- The standard errors: leaving out one of the 12 placements at a time gives errors between 0.5 and 1.15 times those from leaving out one pair (way of `flip` for `value`: ± 0.019 against ± 0.031; the `where` regression for `flip`: ± 0.046 against ± 0.086; its hidden-cell coefficients for `flip5`: ± 0.065 against ± 0.058), so the pair is not too small a unit.
- The regression for `where`: the random change gives −0.006 ± 0.042 on the source, so regression to the mean is not the cause; with the means of form, cell kind and direction removed, the coefficient on the difference is +0.685 ± 0.051 (`flip`) and +0.415 ± 0.037 (`flip5`); with the sources permuted within those strata it is +0.015 ± 0.075 (2000 permutations, none reaching +0.512); the unedited reply varies mostly with the placement and the pair (0.70 of its variance is between pairs, none between odd and other), so the transfer is not a difference between two kinds of prompt; open and hidden cells agree.
- "A reply made less sure" for `noise` on `value`: the report loses 0.30 ± 0.04 logits towards its own value.
- The hidden cells as the clean test: no edited answer differs from the transcript there (0 of 48 for `flip` and for `flip5`).
- My own pooled statements, split again by form. Where the split changes a statement the text gives it (2.1, 2.2 (a), 2.4, 2.6). The direction effects of 2.1 (a) for the open cells, 2.1 (b) and 2.5 hold in both forms.

## 4. Not checked

- Anything that needs the model: the tokenisation, the positions of the 11 tokens, that the edits were applied as the script says (the earlier referee read the code), and the stored states themselves.
- The unedited `value` reply of the 48 `same` sources: the question was put to the 96 paired prompts only. The level used in 2.2 (a) is a mean over four other prompts of the same kind.
- The floor of the method for `where` and `told`. The self-check has 12 runs and asked `value` and `detect` only, so the per-run shifts of `where` in 2.6 have no rewrite to compare with, only the random change.
- An account of the groups that do not fit: the hidden cells with an OR in 2.1 (2 of 12) and in 2.2 (a) (−0.98), and the direction term of `where`. I report them as found.
- A correction for the number of splits. I split the runs by direction, form, kind of cell and operands and report groups of 4 to 12 runs. The effects the findings rest on are more than three standard errors from zero or hold in nearly every run of a group; where one is weaker the text gives its error.
- The raw-text shares of line 8 beyond their agreement with `lm_depth2_geom_coder14b_q5.json`.
- The statements about Part 3 that the section leans on (line 69, the input lines' own route).
- The states analysis of 2.3 beyond one axis per form and placement, two tokens and five layers; no read-off was fitted.
- `nl_warn`, `lm_chat_warn.py` and the rest of the README.
