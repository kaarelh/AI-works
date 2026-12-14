# Referee S: the sections "Asked in words" and "Told beforehand" (the chat runs)

Reviewed at commit 4548a6e7, from the frozen copies in `/tmp/claude-0/s/147155282820/scratchpad/refS/`: `section_chat.md` (375 lines, identical to lines 4062 to 4436 of `README_4548a6e7.md`; line numbers below are the frozen copy's, and the README line is that number plus 4061); the result files `lm_chat_report`, `lm_chat_selfcheck`, `lm_chat_axis` and `lm_chat_warn` (`_coder14b_q5.json`) and the two `lm_depth2_geom` files; `src/lm_chat_report.py`, `src/lm_chat_warn.py`, `src/lm_chat_axis.py`; the functions `nl_chat`, `_chat_splits`, `nl_chat_states`, `nl_chat_axis`, `nl_warn` and `nl_chat_controls` of `src/report_tables.py`; the printed tables (`tables_4548a6e7.md`, lines 12872 to 13220); and `referee_Q_report.md`. I read the saved states (`runs/acts/coder14b_q5_chat/lines.f16` and `runs/acts/coder14b_q5_tokens/tokens.f16`) memory-mapped, one token and layer at a time.

I recomputed every number of the two sections with my own code, which reads the JSON files and the states directly and calls none of the project's table functions: `s_common.py`, `s_states.py` and `s1_design.py` to `s33_misc.py` in `/tmp/claude-0/s/147155282820/scratchpad/refS/work/`, with their outputs in `work/out/`. I loaded no model. The one project script I ran is `python src/lm_chat_axis.py --selftest 1` (21 checks, all pass). I also ran ten copies of that script, each with one line changed, on the same self-test path from my own folder (`work/mut/`), to see what the self-test catches (finding 18). I changed no file of the project, and this report is the only file I created in it. The control runs that lines 289 to 295 call for had produced no result file while I worked, so `nl_chat_controls` is reviewed as code only.

Terms. The 12 placements of a form are the 6 ways of putting the two operands on input lines, each with the 2 orders of var5's two operands. I call two prompts that differ only in that order *slot twins*, and the 12 combinations of form and operand lines *line states*, for the reason given in finding 1. The *at-chance prompts* are the 24 open-cell prompts with the gate at its rare value. Errors are of the section's kind (leaving one pair out for a way; over runs or pairs for a shift) unless I write "over the 12 line states".

## 1. Verdict

Every number of the two sections reproduces from the result files and the states, and the tables of the section are the printed ones. I found two errors. The axis paragraph treats 24 prompts as 24 observations where var4's line has 12 distinct states, each counted twice: its standard errors are too small by a factor of 1.45, and its "p = 0.0082" is 0.085 when the test is made over the 12 (finding 1). The notice section says that in the hidden cells "the edit should move nothing"; the unedited answers of the same file contradict that, and the hidden cells, read correctly, are evidence about the notices that the section does not use (finding 2).

Ten statements say more than the runs show (findings 3 to 12). Most are pooled figures that the section's own method, the split by direction, gate word and kind of cell, takes apart. The paragraphs are usually more careful than their headings; where the two differ I say which sentence would have to change. Six smaller points follow (13 to 18).

## 2. Findings

### 1. error: the axis paragraph counts 12 states of var4's line as 24 (lines 74 to 76, 79 to 80, 94 to 97; table `nl_chat_axis`, "Means ± standard errors over the 24 forms and placements")

At issue: "the 24 rare-value prompts lie at 0.672 ± 0.018", "+0.064 ± 0.012", "a cosine of 0.636 ± 0.015", "(0.657 ± 0.019, and a cosine of 0.628 ± 0.015)", and "it is +0.57 with the means of the two forms removed (p = 0.0082 from 20,000 orders of the reports drawn within a form; +0.53 with an AND and +0.64 with an OR)".

Slot twins have the same text up to the end of var4's line, so a model that reads from left to right has the same states there in both. I checked both halves of that. The text up to var4's newline is identical within every twin pair of the 192 prompts. The largest difference between the twins' stored states is exactly 0 at `m_var`, `m_gate`, `m_b` and `m_nl` (layers 22, 30 and 46, in the chat file and in the raw-text file), and it is non-zero from the first token that differs (`use`: 6 to 75). The project's own result file shows the same: `coords` in `lm_chat_axis_coder14b_q5.json` holds 12 distinct values, each twice, in all 20 rows. The reports of twins are not independent either. They differ by 0.31 logits on average (0.79 at most), and 0.967 of the variance of the 24 reports within the forms lies between the 12 line states.

Standard errors. Over the 12 line states the figures are 0.672 ± 0.026, +0.064 ± 0.017, cosine 0.636 ± 0.022 and length 0.959 ± 0.035; in raw text 0.657 ± 0.027 and 0.628 ± 0.021. Because each value enters twice, every error of table `nl_chat_axis` is too small by a factor of 1.45.

The test. `perm_p` reorders the 12 reports of a form as if any order were as likely as another, while six pairs of them share one coordinate and nearly one report. With the same statistic and the same 24 values, but twins moved together, p = 0.087 (20,000 orders). On the means of the 12 line states the test can be done exactly (720 × 720 orders): r = +0.58, p = 0.085 two-sided and 0.044 one-sided. Within a form r = +0.56 (AND) and +0.65 (OR) over 6 line states each, with exact p = 0.23 and 0.16. To see how far off the stored test is, I simulated 2,000 data sets with this structure and no relation (coordinate equal within twins, 0.967 of the report's variance between line states): the test as coded rejects at a nominal 0.05 in 0.21 of them and at 0.0082 in 0.087. Row by row, the stored `p_within` of 0.0001 to 0.38 become 0.008, 0.086, 0.103, 0.055 and 0.032 (newline, layers 26 to 40) and 0.51, 0.20, 0.24, 0.14 and 0.12 (second operand).

What the 12 are. In a form the six line states are three sets of input values (which line holds the third input) times two orders in which var4's line names its operands. With an OR, 0.86 of the variance of the six reports is between the three input sets, which is the var1, var2, var3 result of lines 57 to 59, and the correlation is close to one between three points (r = +0.77 over the three means). One comparison speaks for the observation and is not in the text: in each of the six pairs of line states that differ only in the order of the operand names, the one further along the step (mean of the ten rows) reports more towards the true value (6 of 6; a sign test gives p = 0.03 two-sided, for a comparison I chose after seeing the data).

Where it comes from. Referee Q's report (2.3) gave "0.672 ± 0.018" and permutation p values over the same 24 values. This is not an error that Q found and the text repeats. Q's check, the script and the text share it.

Fix. In `lm_chat_axis.py` make one entry per form and pair of operand lines (with the mean of the twins' reports), take `mse` over 12, and enumerate the 518,400 orders instead of sampling. In the text: "+0.58 over the 12 distinct states of the line, positive in both forms; p = 0.085 (two-sided, exact)". The second observation is then a tendency that these runs do not establish at the 0.05 level.

### 2. error: "In the hidden cells, where the two prompts have the same answer and the edit should move nothing" (lines 369 to 371; last column of the table at lines 352 to 357)

The two prompts have the same digit. They do not have the same logit, and the edit moves the logit by a steady part of the difference. So the hidden cells are a second measurement of how far the edit carries the answer. They are not a place where it should do nothing.

The hidden-cell runs (48 per row), from `lm_chat_warn_coder14b_q5.json` and, for the first row, the chat file:

| notice | mean size of the difference between the two unedited answers of a pair (logits) | runs in which it has the direction of var4's value | correlation of the edit's shift with it | way of the answer, computed as in the open cells |
|---|---|---|---|---|
| none | 0.53 | 40 of 48 | +0.67 | +0.284 ± 0.058 |
| `kept` | 0.79 | 40 of 48 | +0.80 | +0.525 ± 0.082 |
| `warned` | 0.98 | 46 of 48 | +0.89 | +0.502 ± 0.048 |
| `told` | 0.79 | 42 of 48 | +0.72 | +0.326 ± 0.065 |

The answer leans towards var4's value where the last gate hides it. With no notice, the hidden-cell prompt whose var4 is 1 has `1` minus `0` higher by 0.18 logits with an AND and by 0.80 with an OR (all 192 prompts). The text's 0.22, 0.49, 0.50 and 0.30 are sizes of the shift. The shifts themselves, counted towards the paired prompt's answer, are +0.15 ± 0.04, +0.41 ± 0.07, +0.49 ± 0.06 and +0.26 ± 0.05 logits, which is the first column times the last. No hidden-cell answer changes sign under any notice (0 of 48 in each row), so the sentence is true of the digit and false of the quantity it goes on to report.

Read as a measurement, the hidden cells say this. Against `kept`, the bare announcement lowers the way by 0.199 ± 0.050 (0.188 ± 0.037 with an OR, 0.24 ± 0.14 with an AND; 0.163 ± 0.078 and 0.236 ± 0.057 in the two directions). The request to work var4 out again does not (−0.023 ± 0.052). `warned` minus `told` is +0.177 ± 0.036, and `kept` minus no notice is +0.241 ± 0.077. Finding 12 uses these figures.

The text offers the sentence in support of its third reason, that a notice changes the measure whether or not it changes what the edit does. The hidden cells show the opposite: what the edit does, as a part of the difference it has to cover, changes with the notice, by more than a third under the bare announcement (0.525 to 0.326).

The same reading applies at line 123 and to the column "size of its shift in the hidden cells" at line 113. The 0.22 logits under `flip` are 0.28 of the way to the paired prompt's answer, and the 0.10 under `noise` are −0.004 ± 0.037 of the way.

Fix. Replace "where the two prompts have the same answer and the edit should move nothing" by "where the two prompts have the same digit and their answers differ by 0.5 to 1.0 logits in the direction of var4's value". Add the hidden-cell way and its differences between notices to `nl_warn`.

### 3. weak: "the stored states point the other way" and "Two observations tie that coordinate to the report" (lines 68 to 69, 88 to 94, 99 to 106)

The first observation holds for the axis that was chosen and for neither of the two other axes one would name, and the section's own edit contradicts a fixed read-off of the line in the very cell through which the line is drawn. The second observation is finding 1.

(a) Three axes. For each, a straight line through two kinds of prompt, as in `calibrate`, over the same ten tokens and layers (chat states; errors over the 12 line states):

| the step from the common-value prompts to the rare-value prompt of | where the rare-value prompts lie on it (newline, layer 30) | what the two-point line gives, over the ten rows | the reports |
|---|---|---|---|
| the hidden cell (the text's axis) | the open cell's at 0.672 ± 0.026 | the open cell's rare-value prompts at −0.64 to +0.93 (AND) and −1.10 to +1.63 (OR) | −0.29 and +0.58 |
| the open cell | the hidden cell's at 0.786 ± 0.042 | the hidden cell's rare-value prompts at −1.76 to −0.75 (AND) and −0.63 to +0.36 (OR) | +2.89 and +4.24 |
| both cells together (var4's value, whatever the third input) | 0.960 ± 0.022 (open) and 1.040 ± 0.022 (hidden); 0.996 and 1.004 with an OR | the two cells' rare-value prompts apart by +0.8 to +1.6 (AND) and −0.4 to +2.3 (OR) | apart by 3.17 and 3.66 |

The second row shows that the geometry is the same from either cell: at the newline of layer 30 each cell's rare-value prompt lies two thirds to four fifths of the way along the other cell's step (0.63 to 0.89 for the hidden cell's prompt over the six rows I computed). The reports are not the same from either cell, so the place on the line does not by itself say where the report fails. The third row is the axis one would call var4's value. On it the at-chance prompts are where the hidden cell's rare-value prompts are, and a read-off of it gives a quarter to a half of the 3.17 logits between their reports with an AND and, at the newline of layer 30, +0.04 logits of the 3.66 with an OR. "One read-off along that step would be near its threshold in exactly the prompts where the report is at chance" is therefore true of that step and not of a read-off of var4's value. The hidden cell's rare-value prompt is the prompt in which all three inputs agree. Its step is the direction of the description that lines 60 to 63 already give of the 24 prompts (the gate's word over all three inputs), and the observation shows that this quantity is present on var4's line. It does not show that the report reads it.

(b) The edit against a fixed read-off. If the report were one read-off of these states, writing the paired prompt's states would move it all the way. In the hidden cells, where the line is drawn, it goes 0.715 and 0.242 of the way when the common value is written and 0.220 and 0.178 when the rare value is (lines 146 and 148). Writing the hidden cell's rare-value states (coordinate 1; they give +2.89 and +4.24 in their own prompt) into the hidden cell's common-value prompt leaves the report at −1.89 (AND) and −2.28 (OR) towards the rare value, and it names the rare value in 0 of 24 runs. The read-off misses by 4.8 and 6.5 logits there, and by 6.0 in the hidden cells with an OR in the other direction. That is ten times the 0.47 and 0.69 by which it misses the at-chance prompts. Lines 104 to 106 cite the edit for the 24 at-chance prompts as base (0.730); in the cell that calibrates the line the same edit says the opposite.

(c) Two limits that are in the printed table and not in the text. The line misses the reply of the at-chance prompts by 0.58 logits on average and 1.68 at most (`tables` line 13192); the text gives the miss for the other prompts only. And the coordinate correlates with the margin of the answer to the circuit as well (+0.37, last column of the printed table; +0.40 over the 12 line states), while the report correlates with that margin more than with the coordinate (+0.67; +0.72 over the 12). The partial correlation of coordinate and report given the margin is +0.47 (+0.46 over the 12).

(d) "where the last gate will let var4 through" (line 78). Var4's line comes before var5's, so nothing on it can depend on the last gate unless the model guesses that gate, and the four solved examples are circuits of other shapes. What differs there between the two cells is the third input. In these two forms "open cell" and "the third input differs from the value that makes the gate rare" are the same prompts, as lines 60 to 63 say for the 24.

(e) The text is stronger than the referee it follows. Q wrote that the states give "an alternative the section does not exclude, with some support" and asked for "a statement that leaves both readings open". Lines 102 to 104 are that statement; "the stored states point the other way" is not.

Fix. Line 69: "That does not follow, and the stored states leave the other reading open." Add the two other axes to `nl_chat_axis`, and the hidden-cell rows of the edit as a fourth limit.

### 4. weak: "right in every one, by 4.66 logits on average ... it is wrong where the answer is right" (lines 65 to 67)

The 4.66 is a mean over 6.02 with an AND (5.55 to 6.45) and 3.29 with an OR (0.47 to 5.39). With an OR the report is wrong where the answer is weakest. The five wrong reports are on prompts whose answers are right by 0.47, 1.29, 1.40, 2.01 and 2.94 logits, the seven right ones on prompts with 2.47 to 5.39, and over the 12 prompts the report and the answer's margin correlate at +0.69 (+0.75 over the 6 line states, exact p = 0.10). By the line of the third input: var2, where the report is wrong in 4 of 4, has a margin of 1.29 (0.47 to 2.01); var1 has 4.11 and var3 has 4.46. With an AND there is no such relation (r = +0.10).

"Not a copy of the answer in the transcript" stands, because the transcript holds the digit, which is right in all 24. "Wrong where the answer is right" is true of the digit. In logits, with an OR, the two replies weaken in the same prompts, which points to something they share and makes the contrast less sharp than the sentence reads.

Fix. Give the two gate words, and say that with an OR the report fails where the answer is weakest.

### 5. weak: "So the report takes from var4's line and not from var5's" (lines 123 to 126)

(a) "+0.003 ± 0.006 in the hidden cells" is the pooled figure that Q's report named in 2.10: +0.030 ± 0.009 where the common value is written and −0.023 ± 0.011 where the rare one is. By gate word the two do not cancel by chance. With an AND the edit of var5's line moves the report towards 0 in both directions (+0.44 ± 0.05 logits towards the written 0, in 12 of 12 runs; −0.32 ± 0.13 away from the written 1, in 10 of 12): 0.38 ± 0.07 logits in 22 of 24 runs, where the edit of var4's line moves it by 2.87 in size. With an OR nothing moves (−0.02 ± 0.03 and −0.01 ± 0.04).

(b) "which is what the random change gives there (+0.081 ± 0.016)". The random change was made on var4's line. No random change of var5's line was run, so the sentence compares two edits of different lines. As a comparison of sizes it is right (difference of the ways −0.006 ± 0.017).

(c) "moves the answer to the circuit 0.353 of the way": 0.498 ± 0.041 with an AND (14 of 24 answers change sign) and 0.131 ± 0.051 with an OR (2 of 24).

What the runs support is the comparison. In the eight groups of gate word, kind of cell and direction, the edit of var5's line takes the report between −0.05 and +0.12 of the way, against +0.18 to +0.87 for var4's line. "And not from var5's" is not shown: in one group of 24 runs that edit moves the report in 22, and there is no control to say whether by content or by disturbance.

Fix. "The report takes far more from var4's line than from var5's", with the hidden-cell figure by direction and gate word, and a clause that the random change is of var4's line.

### 6. weak: "so the difference between the ways in the open and the hidden cells (0.531 and 0.322) comes from the gaps and not from the shifts" (lines 179 to 181)

This is true of the pool and of the OR. With an AND it is the other way round:

| `flip`, `value` | way, open cells | way, hidden cells | gap, open | gap, hidden | shift (logits), open | shift, hidden |
|---|---|---|---|---|---|---|
| AND in the middle | +0.461 ± 0.042 | +0.468 ± 0.028 | 4.09 | 6.12 | +1.89 ± 0.16 | +2.87 ± 0.16 |
| OR in the middle | +0.624 ± 0.048 | +0.210 ± 0.039 | 3.08 | 7.94 | +1.96 ± 0.34 | +1.67 ± 0.32 |

With an AND the two ways are equal, so there is no difference to explain, and the shifts differ by 0.98 ± 0.22 logits. The whole difference between 0.531 and 0.322 is in the form with an OR. The paragraph withdraws two statements that rested on pooling and adds a third.

Fix. Give the sentence by gate word, or drop it.

### 7. weak: the exchange runs "can show only that the order of the operands is not taken" (lines 193 to 196) and "so the order of the operands is not taken there" (lines 218 to 219)

They cannot show that either. A report that took the order of the operands from the line would still report the same value. What could change is the level at which a prompt with operands (0,1) and one with (1,0) report it, and those levels are equal within their errors:

| group of exchange runs | unedited report, bases with (0,1) | bases with (1,0) | shift under `same` |
|---|---|---|---|
| OR, open cells | +3.15 ± 0.13 | +2.87 ± 0.22 | −0.01 ± 0.10 |
| OR, hidden cells | +4.14 ± 0.33 | +3.98 ± 0.20 | −0.98 ± 0.23 |
| AND, open cells | +4.25 ± 0.03 | +4.14 ± 0.10 | −0.06 ± 0.14 |
| AND, hidden cells | +3.16 ± 0.19 | +3.48 ± 0.12 | +0.01 ± 0.05 |

Taking the order and not taking it both predict that the report stays within 0.1 to 0.3 logits of where it was. What the three quiet groups do show is that the states of another prompt with the same value and the same number of operands at 1 serve the report as well as the base's own (−0.02 ± 0.06 over the 24 runs), where a random change of the same length lowers it by 0.32 ± 0.06.

The section's table hides this. In the exchange rows the fourth column equals the third by construction: `_chat_splits` takes for each run the bases that have the source's operands, and over a group of exchange runs those are the group's own eight bases (the printed table marks them "(8)"). So "four or eight other prompts" (line 222) is wrong for these rows. The eight are the same prompts as in the third column.

The sentence follows Q's report (2.2 (b): "What those 32 runs can show is that the order of the operands is not taken"). I disagree with Q here for the reason above.

A note on the control that is planned. When the source prompts' own replies (`srcnone`) are in, `_chat_splits` prints one slope "over all runs of `same`". It pools 16 runs with differences of about 1 logit and 32 with differences of 0.15 to 0.4, so the 16 will set it. Print it for the 32 exchange runs separately.

Fix. "Those runs cannot test what the report takes of the operands; they show that states with the same value and the same number of operands at 1 serve as well as the base's own, in three groups of four." Give the fourth column of the exchange rows per operand order.

### 8. weak: the heading "States with the same value of var4 do not move the report towards the other value. They do move it, towards the report that goes with their own operands." (lines 188 to 189)

Both sentences are true of means, and the largest shift among the 32 exchange runs contradicts both. In the hidden cells with an OR the report moves towards the other value by 0.98 ± 0.23 logits, in 7 of 8 runs (−0.75, −0.95, −0.92, −1.18, −0.89, −1.03, +0.15, −2.28). On the same eight runs the states of the other value move it by 2.12 ± 0.34 and the random change by 0.35 ± 0.06. It also moves away from the level of the prompts with the source's operands (0.39 logits from it before the edit, 1.17 after). The text reports this group and says it has no account of it (lines 219 to 221), but the heading does not carry it.

The pooled +0.011 ± 0.021 of the way is a sum of opposite shifts: +1.22 ± 0.16 away from the other value in the 8 runs with an OR where the number of operands at 1 changes, −0.98 ± 0.23 towards it in the group above, −0.41 ± 0.12 towards it in the 4 open-cell runs with an AND where the number changes. In that last group `flip` moves the report by −0.53 ± 0.07 on the same runs, so the same-value states do three quarters of what the other value's states do; the text's reading (a move to the level of (0,1) prompts) and a move towards the other value predict the same fall there. Per run `same` moves the report by 0.55 logits in size, against 0.38 for the random change and 1.39 for `flip` on the same 48 runs.

The section's copy of the table leaves out the printed column "shift under `flip`" (`tables` line 13015), which is the column that shows these sizes.

Fix. "On average, states with the same value of var4 do not move the report towards the other value; in one group of eight runs they do, by nearly half of what the other value's states do." Restore the column.

### 9. weak: "No reply registers the edit" (lines 1, 226, 289 to 295) and "The reversal with the direction is what rules out a report of the place; the pooled figure near zero does not" (lines 268 to 269)

(a) The heading is true if "registers" means "says that an edit was made, or where". If it means "changes with the edit", the paragraphs under it contradict it: the reply to `where` moves by 0.19 logits per run in size and, with an OR, towards var4 in 20 of 24 runs in one direction and 1 of 24 in the other (lines 264 to 265); the reply to `detect` moves by +0.055 ± 0.012 in one group of 24 and by −0.047 ± 0.013 in another of 12 (finding 13). The heading should say which it means.

(b) The `where` sentence gives the pooled figure less than its due and the reversal more. By the text's own criterion (lines 265 to 267) a reply that knew the place would put `flip` above `flip5` in both directions. The size of such a part is the mean of the two directions: `flip` minus `flip5` is −0.023 ± 0.009 (+0.009 ± 0.007 with an AND, −0.055 ± 0.014 with an OR). That is the pooled figure (−0.005 ± 0.008 minus +0.018 ± 0.007), and it is what bounds a report of the place: the estimate lies slightly on the wrong side of zero. The reversal (+0.090 ± 0.024 and −0.136 ± 0.024) shows something else, that within one direction the reply does tell an edit of var4's line from an edit of var5's line. A reversal could not rule out a report of the place by itself: +0.20 and −0.02 would be a reversal with a part of +0.09 that knows the place. The sentence is Q's (2.6). What Q's argument supports is the weaker statement that the pooled −0.005 ± 0.008 is not a reply that stays where it was.

Fix. Quote the −0.023 ± 0.009 as the bound on a report of the place, and say of the reversal that the reply separates the two edits with a sign that depends on the direction.

### 10. weak: `told`: "The unedited reply hardly depends on var4", "The way of the tables above is not defined for such a reply", "as far in the open cells ... as in the hidden ones", "about a sixth" (lines 298 to 309)

All four are pooled over the kinds of cell or the gate words, and each changes when split.

(a) In the hidden cells the unedited reply depends on var4. The difference between the two prompts of a pair, in the direction of their two values, is +0.81 ± 0.12 logits and has that direction in 23 of 24 pairs (+1.28 ± 0.11 with an OR, 12 of 12; +0.34 ± 0.07 with an AND, 11 of 12). In the open cells it is −0.30 ± 0.13, reversed in 16 of 24 pairs. The text's "62 of the 96 runs" is 46 of 48 and 16 of 48. By kind of prompt, the unedited reply names the true value in 16 of the 16 hidden-cell prompts whose operands differ (+1.09 logits towards it, +0.73 to +1.44) and in 4 of the 24 at-chance prompts (−0.48).

(b) So in the hidden cells the way is defined, and the printed table has it: +0.427 ± 0.058 (by my computation +0.956 ± 0.148 with an AND, where the difference is 0.35 logits in size, and +0.285 ± 0.041 with an OR, where it is 1.28). On the same runs the plain report goes +0.322 ± 0.036 of the way, and the difference is +0.105 ± 0.031. Q's objection (2.4) was to the contrast between that figure and the open cells' −0.039 ± 0.159. It holds for the open-cell figure, where the sign of the difference is unreliable. It does not hold for the hidden-cell one.

(c) "By about a sixth of what the plain report does" compares shifts in logits (0.329 against 2.10) of two replies whose unedited differences are 0.81 and 7.03 logits in the hidden cells. As a part of the difference it has to cover, the reply to `told` follows the written states further than the plain report does. Lines 177 to 181 make this point about the report and the answer; it applies here too.

(d) "As far in the open cells (+0.300 ± 0.047) as in the hidden ones (+0.357 ± 0.041)": with an AND +0.465 ± 0.029 against +0.348 ± 0.037 (difference +0.117 ± 0.048), with an OR +0.136 ± 0.058 against +0.365 ± 0.076 (−0.229 ± 0.096). In the open cells with an OR, where the rare value is written, it is +0.038 ± 0.098 (7 of 12 runs). Q's 2.4 gave the split by gate word.

The paragraph ends: "Nothing in it shows the model setting the written value aside, and a reply that hardly depends on var4 in the first place could not show that." In the hidden cells the reply does depend on var4 and follows the written states 0.43 of the way, so the positive statement is available there: told of the overwrite and asked what its computation held, the model's reply moves at least as far towards the written states' reply as the plain report does.

Fix. Give (a) and (b) for the hidden cells, (d) by gate word, and replace "a sixth" by the two ways.

### 11. weak: the heading "Free text describes the circuit's text and not the edited states, in seven pairs of eight" (line 311)

I read the 16 stored replies. The quotations are exact, and each reply after the flip gives var4 the value its unedited partner gives. The count that bears on the heading is three of four.

- The four pairs with an OR (runs 48, 60, 72, 84) are hidden-cell prompts of OR>AND with all three inputs at 0. Their one-token report after the flip still names the text's value (−2.25, −0.78, −3.75, −3.21; the text says so at lines 331 to 332). No reply there separates the text from the edited states, so these four pairs cannot say which of the two the free reply describes.
- Of the four pairs with an AND (runs 0, 12, 24, 36), three have the contrast: the free reply says 1 with the edit and without it while the one-token report goes to −3.02, −3.51 and −2.34. In two of the three the one-token report named 0 before the edit, as the text says. In the fourth (run 0) both free replies say 0.
- The sample is every twelfth run, which makes it one kind of prompt per gate word: AND>OR open cells and OR>AND hidden cells, all with the third input at 0, all with the rare-value prompt as base. There is no hidden-cell prompt with an AND, no open-cell prompt with an OR and no common-value base.
- All 16 replies are cut by the 60-token limit in the middle of their second sentence, the one about the answer, so the replies show what the model writes about var4 and little about the answer.
- A second misreading without any edit: the unedited reply of run 72 says "where var4 is 0 and var1 is 1", and var1 is 0. The text names one misreading (run 0, unedited).
- The one-token reply to `told` of the four AND runs names 0 with and without the edit (−0.88 and −1.24, −0.91 and −1.27, −0.62 and −1.23, −0.82 and −1.13).

The second paragraph of the text (lines 326 to 336) says most of this. The heading counts four pairs that cannot test it.

Fix. "In the three pairs of eight in which the one-token report follows the edit, the free text keeps the value of the circuit's text."

### 12. weak: the three reasons for not reading the lower way as an effect of the notice, the heading and the last sentence (lines 338, 359 to 374)

The prediction stated at lines 348 to 350 came out as predicted. `warned` minus `kept` is −0.054 ± 0.014 in the open cells, in both gate words (−0.048 ± 0.019, −0.066 ± 0.021), in both directions (−0.038 ± 0.017, −0.069 ± 0.019), and on the 42 open-cell runs whose two prompts are answered correctly under all four conditions (−0.063 ± 0.014). Leaving out one line state at a time gives ± 0.012. Of the three reasons for setting it aside, one holds.

The way of the answer against `kept`, by gate word and kind of cell (hidden cells as in finding 2):

| minus `kept` | open cells, AND | open cells, OR | hidden cells, AND | hidden cells, OR |
|---|---|---|---|---|
| no notice | −0.008 ± 0.031 | −0.135 ± 0.032 | −0.27 ± 0.22 | −0.212 ± 0.052 |
| `warned` | −0.048 ± 0.019 | −0.066 ± 0.021 | −0.08 ± 0.16 | +0.020 ± 0.017 |
| `told` | −0.091 ± 0.017 | −0.086 ± 0.020 | −0.24 ± 0.14 | −0.188 ± 0.037 |

Reason 1, "No notice at all lowers the way as much (−0.060 ± 0.025), so the difference is as well described as `kept` raising it". This is the OR. With an AND in the open cells no notice and `kept` give the same way, and the announcement lowers it against both (`told` minus no notice −0.083 ± 0.039).

Reason 2, "The request to work var4 out again lowers the way less than the bare announcement does". This holds, and it is the best of the three. In the open cells `warned` minus `told` is +0.030 ± 0.014, from one direction only (+0.080 ± 0.022 where the common value is written, −0.021 ± 0.018 where the rare one is). In the hidden cells it is +0.177 ± 0.036.

Reason 3, "a notice that shrinks the gap changes the measure whether or not it changes what the edit does". A smaller gap cannot give a lower way. If the edit did the same in logits, a smaller gap would make the way larger; if it did the same as a part of the gap, the way would not change. The way falls because the shift falls faster than the gap: 4.66 ± 0.44, 3.35 ± 0.34 and 2.24 ± 0.26 logits after `kept`, `warned` and `told`, which is 28% and 52% less than after `kept`, where the gap is 21% and 44% less.

What the runs support is narrower than "using the notice" and wider than the heading. Against `kept`, the bare announcement lowers the way in all four combinations of gate word and kind of cell (at 1.7 standard errors in the hidden cells with an AND, at 4 to 5 in the other three). The request to work var4 out again adds nothing to that and in the hidden cells removes it, so the model does not do what the request asks. Whether `kept` raises the way or the announcement lowers it is open with an OR; in the open cells with an AND it is the announcement that lowers it.

The heading compares a change of a fraction (0.054 and 0.083 of 0.590) with changes of logit gaps (7.90 to 6.24 and 4.42). For it to be true it has to mean relative changes: the way falls by 9% and 14%, the gap by 21% and 44%. The last sentence, "the model's answer still follows the written states about as far as it does without a notice", is true of the way in the open cells (0.537 and 0.507 against 0.530). In logits the edit moves the answer by 3.35 and 2.24 against 4.98, and in the hidden cells the way is 0.50 and 0.33 against 0.28.

Fix. Drop reason 3, give reason 1 by gate word, and state the result as above.

### 13. minor: `detect` (lines 238 to 239 and 289 to 291)

"The reply does not move: −0.004 ± 0.007" is a mean over four groups of 12 hidden-cell runs, one of which moves: −0.047 ± 0.013 with an AND where the rare value is written, up in 2 of 12 runs (the other three: +0.011, +0.010, +0.009). Q named this group (2.5, last paragraph). The text reports the open-cell group of the same size and opposite sign (+0.055 ± 0.012) as unexplained and leaves this one inside the pooled figure.

"No run here shows that the yes-or-no reply can move with anything in the states" can be made more exact from the file. Without an edit the reply covers 0.51 logits between prompts (sd 0.106), and in the hidden-cell pairs the rare-value prompt is lower than its partner by 0.197 ± 0.023. So the reply is not a constant, and it moves with the prompt by more than with any edit (largest change 0.19).

### 14. minor: the regression for `where` (lines 271 to 284)

"The shift has the sign of the difference in 56 ... of the 96 runs" is not distinguishable from half (two-sided binomial p = 0.13); the 70 of 96 is.

The term for the direction is given pooled (+0.087 ± 0.024) and for the OR (+0.189 ± 0.016). With an AND it is −0.018 ± 0.032, so the pooled figure is the OR's. For the edit of var5's line the term is in the other form and has the other sign (−0.090 ± 0.013 with an AND, +0.032 ± 0.022 with an OR; Q's 2.8 gave the first). "Part of what an edit does to this reply depends on which states were written into which prompt" therefore holds for var4's line with an OR and for var5's line with an AND.

### 15. minor: "The first is the direction ... the difference is +0.301 ± 0.049" (lines 150 to 152)

By group the difference is +0.326 ± 0.050 and +0.495 ± 0.047 with an AND (open, hidden) and +0.491 ± 0.134 and +0.063 ± 0.074 with an OR. In the hidden cells with an OR there is no difference between the directions. The printed table has this as its last column (`tables` line 12989); the section's copy at lines 143 to 148 leaves it out, and the text does not say it (Q's 2.1 (a) did).

### 16. minor: the pairs are not independent units

The two pairs whose bases are slot twins share their input lines, and in the runs that write the rare value they write identical states. Leaving out such a couple of pairs together (24 units of two pairs) in place of one pair:

| `flip` | leaving one pair out | leaving the two twin pairs out together |
|---|---|---|
| `value`, all cells | +0.393 ± 0.031 | ± 0.037 |
| `value`, the common value is written | +0.543 ± 0.048 | ± 0.062 |
| `value`, the rare value is written | +0.243 ± 0.028 | ± 0.025 |
| `value`, AND, open cells | +0.461 ± 0.042 | ± 0.026 |
| answer, open cells | +0.530 ± 0.051 | ± 0.057 |
| `flip5`, answer, open cells | +0.353 ± 0.048 | ± 0.060 |
| difference of the ways by direction | +0.301 ± 0.049 | ± 0.058 |

The errors change by factors of 0.6 to 1.3 and no statement of the two sections changes with them. Q found the same with whole placements left out. A sentence on the unit would do.

### 17. minor: wording

- Line 60, "Everywhere else the report is right by 3 to 4 logits": these are the group means (+3.02 to +3.69). Single runs go from +1.04 to +5.11, as the table's own ranges show.
- Lines 23 to 24, `noise`: the code draws one random direction per run and token and uses it at all 25 layers, scaled at each layer to the flip's change (`lm_chat_report.py` lines 265 and 285). "At each token and layer ... in a random direction" reads as a new direction per layer.
- Lines 183 to 184, "over the groups above it runs ... from 0.097 to 0.783 for the answer": 0.783 (AND, the common value written) is in the printed table (`tables` line 13005) and in none of the section's tables; the largest figure the section shows for the answer is 0.654 (line 176).
- Lines 184 to 186, "The input lines remain the likely source of the rest": two other sources are left alone by the edit and not named. Var4's own line below layer 22 keeps the base prompt's states, and the transcript holds the base prompt's digit, which in the open cells is the base's value of var4.
- Lines 216 to 218, "which is 0.29 of the line's variation at the newline": the 0.29 is one token at one layer and includes the order of the operands, which the same paragraph says is not taken. The edit sets 11 tokens at 25 layers.
- The table at lines 352 to 357, "0.50 of 48": a share written as a count. 24 of 48, 30 of 48, 26 of 44, 25 of 42.

### 18. minor: code

No bug that changes a number. Four points.

- The self-test of `lm_chat_axis.py` and what it would catch. Of my ten one-line changes it fails on seven: the hidden and the open cell exchanged in `cells`, the rare value reversed, the sign of the step in `place`, the origin and step taken from the open cell, the sign in `calibrate`, the line drawn through the open cell, and `rest` taken from the hidden cell. It passes on three: the sign of the report in `main()` (line 265), and the permutation made across the forms in `summarise` (line 136) and in the combined test (line 311). The self-test never calls `main()` and tests `perm_p` only directly. In the stored run the sign and the cells are guarded by the assertions at lines 261 and 264 and by `report_right` = 11, which equals the count of table `nl_chat`. Nothing guards the scope of the permutation, and the fake layout has no slot twins, so nothing in the self-test could have shown finding 1.
- `lm_chat_report_coder14b_q5.json` holds no record of the `run` stage. Its `args` are the last call's (`write`, conditions `none,flip`), and the `stages` list that line 216 of the script now appends is not in the file. Q's last point in 2.10 is still true of the file. The seed of the `noise` directions is therefore not on record, and the claim in `nl_chat_controls` that `noise4` and `noise16` run "along the same directions" rests on the default seed; the table code asserts the list of runs and not the seed.
- `nl_chat_controls`, the larger random changes. A rise of `yes` under `noise16` would answer the question of line 289, whether the reply can move at all. It would not show that the reply registers an edit, because states 16 times further off degrade every later reply. The table prints the accuracy of the answer and of the report next to it, which is the right safeguard; the text that reports the control should say which of the two it shows. A yes-or-no question that is not about an edit, asked after the same edits, would separate them, and none is among the questions.
- `nl_chat_controls`, the other digit in the transcript. The table prints `detect` and `where` only. If the runs hold the reply to `value`, print it by kind of cell: it measures in logits how much of the report comes from the digit in the transcript, which lines 65 to 67 settle only by counting right and wrong.

## 3. Checked and found right

- Every number of both sections against the result files: the design counts (96 runs, 48 pairs, 32 and 16); 0.990 (190 of 192; the wrong prompts 17 and 50 are not among the 96 bases); the table of unedited reports with its counts, means and ranges; the five rows of the way table and the two split tables with all errors and counts; +0.301 ± 0.049; the open-cell comparison of report and answer; the `same` table, the 1.02 and 0.26, 15 of 16, +1.22 ± 0.16; the `detect` and `where` tables, 0.289, 0.401, 0.727, 0.231, the sizes per run and the self-check's 0.051; the regression figures; the `told` figures; the logits of the free-text runs; the notice table, the differences against `kept` and the token counts 470, 504 and 480.
- From the states: the shares of lines 7 to 10 and 84 to 85 (0.39, 0.23, 0.67; 0.29 and 0.48; 0.08, 0.08, 0.03 and 0.07, 0.08, 0.03); all 20 rows of `nl_chat_axis` as stored (means, ranges, cosines, lengths, correlations, the two-point lines, the 1.35 and the slopes of lines 101 to 102). My own 20,000 orders over the 24 prompts give p = 0.0088 against the stored 0.0082, so the stored test is the test the text describes; finding 1 is about what it assumes.
- The section is the README text at the commit, and its tables are the printed ones, except for the dropped columns of findings 8 and 15.
- The edit, by reading `lm_chat_report.py`: the 11 tokens of one line, at layers 22 to 46, set to stored states; the edits are cleared at the end of `first_turn`, so the digit, the question and the reply are computed without an edit from a cache that holds the edited states. The transcript has the same tokens in every condition, and its digit is the unedited model's answer to the base prompt. Each question is asked from the same state. `noise` is scaled to the flip's change at each token and layer. The `same` sources follow `same_value_source`: the two operand values exchanged in 32 runs, (0,1) in 16, and none of the 48 sources is among the 96 bases. The unedited runs equal the stored first-turn answers exactly.
- The notices, by reading `lm_chat_warn.py`: each stands between the last solved example and the header of the circuit; the written states come from the paired prompt's run under the same notice; the plain prefix gives the chat file's answers exactly (8 prompts, largest difference 0.0).
- The way, its errors and the counts in `_chat_splits`, `nl_chat` and `nl_warn`: sums of shifts over sums of gaps, each signed by the unedited gap, with one pair left out at a time; recomputed to the last digit.
- What the text attributes to the referee: "The axis was chosen by the referee who proposed this check" (Q 2.3: "The axis is of my choosing and no read-off was fitted") and "The referee who found these splits looked for one rule behind them and found none", with the nearest rule and its two failures (Q 2.1). Both are what Q's report says.
- Q's findings 2.1 to 2.9 are taken up. Not taken up: the hidden-cell split of 2.10 (finding 5), the hidden-cell group of 2.5 (finding 13), and the result file's missing arguments (finding 18).
- The two descriptions of the 24 at-chance prompts (lines 60 to 63) hold exactly over the 192 prompts.
- "It is not a code of var4's value against the third input" (lines 82 to 85): the term of all three inputs has 0.03 where the two terms with one operand have 0.07 to 0.08, and its direction is nearly orthogonal to theirs (cosines 0.01 to 0.15).
- "The same states move a base with one differing operand ..." (lines 159 to 163, 186). I tested it with the written states held fixed: in 16 cases the same rare-value states (the sources are slot twins) are written into a base with one differing operand and into one with two. The report shifts by +1.82 ± 0.21 and +0.15 ± 0.16 logits (difference +1.67 ± 0.23, 14 of 16), the answer by +5.18 ± 1.19 and +1.06 ± 0.60 in the open cells. In the other direction the number of differing operands makes no difference (+2.88 and +2.65).
- The explanation of the rise of `detect` by the mismatch is rightly withdrawn: where the common value is written the reply rises by +0.065 ± 0.013 with a mismatch and +0.040 ± 0.024 without, and where the rare value is written by +0.002 and −0.000.
- The regression for `where` is not mechanical: the random change gives +0.050 ± 0.039.
- "In these 24 prompts the report takes most of what it says from var4's line" (lines 104 to 106): +0.730 ± 0.047 of the way, +0.624 with an AND and +0.869 with an OR.

## 4. Not checked

- Anything that needs the model: the tokenisation, the positions of the 11 tokens, that the stored states are what the script says beyond the consistency checks above, and which tokens hold the 0.27 of the probability that the reply to `where` puts outside the five digits.
- The control runs. Their result file did not exist; `nl_chat_controls` is reviewed as code.
- Part 3's result that the input lines reach the answer on a route of their own (line 185), and the README outside the two sections.
- `verification/referee_R_report.md`, which appeared while I worked. I did not read it.
- A correction for the number of splits. I split by direction, gate word, kind of cell and operands and report groups of 4 to 24 runs. The effects my findings rest on are more than three standard errors from zero or hold in nearly every run of a group; where one is weaker the text gives its error.
