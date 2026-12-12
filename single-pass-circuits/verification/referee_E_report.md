# Referee E: report on the README snapshot and on the code written since the last code review

**What I found, in plain words.** The new edit-test code does what the README says it does, with one
error in a statistic that the README does not quote: the standard error it prints for the real change
counts every pair of prompts twice and is too small by a factor of 1.4 (finding 10). I found no number in
the new or changed text that is missing from the tables or attached to another condition than the one
named, with one small exception (finding 7). Where I recomputed numbers with my own code from the stored
per-prompt values and the saved activations, they came out the same. The problems are in what the text
says the numbers show. The two-level edit test is set against the wrong scale: the README compares the
edit (at most 0.05) with "really changing the gate through `a`" (1.2 to 1.5), but flipping `a` moves the
logit difference by 0.9 to 1.2 also where the gate does not change, so the part of that change that goes
with the gate is 0.35 to 0.44 in the first draw, two to three standard errors from zero, and 0.08 to 0.26
in the second, where it cannot be told from zero. The "3.4 standard errors" for the pair term treats 12
pairs of groups as independent when nine tenths of their variance lies between three pairs of input
lines; with those as the units it is 1.5. In the new section on the second model, one sentence is false
by the README's own table ("No edit changes an answer that should stay"; one answer of 33 does), one is
false by the tables ("in the Qwen model they change nothing"), and the explanation of why one-direction
edits reach less ("reaches the first kind of term only") is contradicted by the XOR column of the same
section's table and by what the README says about XOR in the first model. "None of this depends much on
the solved examples" leaves out the one probe result of the preceding paragraphs that does not replicate
with the second draw. The rest is small.

Counts: 3 ERROR, 2 INCONSISTENCY, 5 OVERSTATEMENT, 8 NOTE (18 findings).

## What was reviewed, and how

Reviewed: the frozen snapshot in `/tmp/claude-0/s/147155282820/scratchpad/refE/` and nothing in the live
project folder except the data files I was allowed to read
(`/workspace/AI-works/single-pass-circuits/results/*.json`, `/workspace/AI-works/single-pass-circuits/runs/acts/*.npz`).

- `README_snapshot.md`: all 1,565 lines read. Every line range that `README_changes_since_referee_D.diff`
  marks as new or changed was compared, number by number and statement by statement, with
  `tables_snapshot.md` (which is byte-identical to `verification/tables.md`), except the parts I was told
  to skip (see Coverage).
- `src/lm_depth2_edit.py` read in full; `src/lm_depth2.py` (`analyse`, the D statistics); in
  `src/report_tables.py` the functions `lm_depth2` (threshold table), `lm_depth2_edit`, `lm_likeforlike`,
  `lm_output_terms`, `lm_ranges`, `lm_run_threads`, `lm_threads`, `lm_lines`, `lm_trace`, `lm_behavior`,
  `tiny_own_line`, `tiny_trace_newlines`, `tiny_single_layer`, `tiny_interventions`, `tiny_downstream`,
  `tiny_trace`; `src/checks.py` (the two-level cases of `check_geometry`); `src/figures.py`
  (`lm_behavior`); `src/check_readme.py`; the held-edit code of `src/lm_operands.py`; `run_all.sh`.
- Recomputation with my own scripts, all in `/tmp/claude-0/s/147155282820/scratchpad/refE/work/`:
  `re_edit.py`, `re_yardstick.py` and `re_yardstick2.py` (every summary of the two edit runs from the
  per-prompt logit differences; the real effect of flipping `a`, with each pair of prompts counted twice
  as in the project's row and once), `re_ties_edit.py` and `re_ties_onegate.py` (whether the small shares
  of changed answers are changes of sign or moves onto a tie), `re_len.py` and `re_D.py` (lengths, cosines and all D
  statistics from the saved activations), `re_cluster.py` (the pair-term move by pair of groups),
  `re_andor_json.py`, `re_andor_json2.py` (ranges over every layer), `re_output_terms.py` (variance shares,
  output terms, slopes and flip rates of both models from per-prompt values), `re_phi4_ranges.py`,
  `re_shots8_probe.py`, `re_zero.py`, `re_behavior.py`, `re_shots_asym.py` (the solved examples of the
  GT/LT prompts, rebuilt without a model), `my_check_readme.py` (my own version of the number check).
- I ran `python src/checks.py geometry` on the snapshot's code (synthetic activations; no model is loaded):
  16 PASS, ALL PASS, the same lines as `verification/checks_geometry.txt`.
- No language model was loaded and no project script that runs one was started. So the forward passes
  behind the result files were not repeated: I checked that the code is what the README describes and that
  the stored per-prompt outputs give the reported numbers, not that a rerun gives the stored outputs.
- I wrote only in `work/` and in this file. Nothing else was changed (the `src/__pycache__` files in the
  snapshot carry the snapshot's own timestamp and were not written by me).

## Findings, most serious first

### 1. OVERSTATEMENT. The two-level edit test is compared with a scale that is mostly not the gate

Location: "Two levels: a weighted count of the inputs", README lines 1127 to 1133: "Moving any of these
tokens along D does nothing. The logit difference changes by at most 0.05, where really changing the gate
through `a` changes it by 1.2 to 1.5", and "0.20 to 0.28 for the class-mean difference of the gate's value,
which is about a fifth of the real change". The same scale is the last row of the edit table, line 1125
("+1.34 | +1.53 | +1.25 | +1.16").

Compared with: my recomputation from the per-prompt logit differences in
`results/lm_depth2_edit_coder3b.json` and `results/lm_depth2_edit_coder3b_shots8.json`
(`work/re_yardstick.py`, `work/re_yardstick2.py`). Effect of really flipping `a`, signed towards `a`'s new
value (for AND and OR this is also the sign of the gate's new value), mean ± standard error over 24 pairs
of prompts each (a pair is a prompt with `a` = 0 and the same prompt with `a` = 1; the 48 prompts of the
README's row are these 24 pairs, each entered from both sides with the same value, see finding 10):

| | first draw: last gate reads the middle gate | hides it | second draw: reads it | hides it |
|---|---|---|---|---|
| `a` flipped where that changes the middle gate (the README's row) | +1.344 ± 0.142 | +1.531 ± 0.088 | +1.250 ± 0.202 | +1.161 ± 0.128 |
| `a` flipped where the middle gate does not change | +0.995 ± 0.067 | +1.094 ± 0.130 | +1.167 ± 0.173 | +0.901 ± 0.219 |
| difference: the part of the real change that goes with the gate | +0.349 ± 0.157 | +0.438 ± 0.157 | +0.083 ± 0.266 | +0.260 ± 0.254 |

(Taking the difference within each set of prompts that share the form, the lines, the slot and `c`, which
pairs every case of the first row with one of the second, gives the same means with standard errors 0.120,
0.168, 0.224 and 0.149.)

What differs: the numbers 1.2 to 1.5 are right and in the table, but 0.71 to 0.93 of them is what `a`
adds whether or not the gate changes, which is the README's own account of this model (a weighted count).
A value of the middle gate stored along D could at most carry the third row. Its mean over the two
columns is 0.39 in the first draw and 0.17 in the second, which is twice the move of the pair term between
the two forms (0.197 and 0.086; `tables_snapshot.md` lines 315 and 770), as the algebra of the
decomposition requires. The README reports that move a page earlier as "0.20 ... 0.16 of them" and says of
the second draw that it is "nothing more that can be told from zero". So the scale of the edit test is the
quantity whose distance from zero finding 2 is about, and:

- First draw: the conclusion stands, with a smaller margin than the text suggests. The edits along D give
  0.00 to 0.05 against 0.35 ± 0.16 and 0.44 ± 0.16, a factor of 7 to 9, not the factor of 24 to 30 that
  "0.05 against 1.2 to 1.5" suggests, and the scale is itself only 2.2 and 2.8 standard errors from zero.
- Second draw: the gate-specific part of the real change is 0.08 ± 0.27 in the column "reads it" and
  0.26 ± 0.25 in the column "hides it". The edit (−0.01 ± 0.01 at the end of the line, +0.04 ± 0.01 at the
  line's two tokens) cannot be told from that scale, so in this draw the test has almost no power, and the
  README presents the two draws as two replications of the same null.
- "About a fifth of the real change" for the class-mean difference at the line's two tokens (+0.27, +0.28,
  +0.22, +0.20): against the third row it is 0.79 and 0.65 of the gate-specific part in the first draw, and
  2.6 times and 0.75 of it in the second. The README's reading of that row (it is passed on equally
  where the last gate hides the gate, so it is not the gate's value being read) still holds, and for a
  reason the code's own comment gives: within a group of 8 the class-mean difference of an AND's value is
  −(4/3)(term of `a` + term of `b` − pair term), so it is mostly the two inputs' own terms.

The README does say, in the last sentence of the paragraph, that the real change is as large where the
last gate hides the middle gate. It does not say that it is nearly as large where the gate does not change
at all, which is the comparison the scale needs.

### 2. OVERSTATEMENT. "3.4 standard errors from zero" counts 12 dependent pairs of groups as 12 independent ones

Location: "Two levels", README lines 1055 to 1057: "The pair term moves the right way in 10 of the 12
pairs in the first draw (the mean move is 3.4 standard errors from zero) and in 6 of 12 in the second,
where the mean move is ... 1.3 standard errors from zero". Code: `src/report_tables.py`, `lm_depth2`,
line 438 (`D / (D_sd * sqrt(n/(n-1)) / sqrt(n))` with n = 12); table lines 318 and 773 of
`tables_snapshot.md`.

Compared with: my recomputation from `results/lm_depth2_coder3b.json` and `..._shots8.json`
(`work/re_cluster.py`). The 12 pairs of groups are 6 ordered pairs of input lines times the 2 slots of the
middle gate in the last gate's line. The move of the pair term, by pair:

| middle gate reads | first draw: slot 0, slot 1 | second draw: slot 0, slot 1 |
|---|---|---|
| var1, var2 | +0.531, +0.438 | +0.547, +0.422 |
| var2, var1 | +0.375, +0.359 | +0.297, +0.172 |
| var1, var3 | +0.016, +0.031 | +0.016, +0.078 |
| var3, var1 | −0.109, −0.031 | −0.016, +0.000 |
| var2, var3 | +0.234, +0.141 | −0.094, −0.109 |
| var3, var2 | +0.266, +0.109 | −0.188, −0.094 |

What differs: the arithmetic is right (mean 0.197, 10 positive, 0.197 / 0.058 = 3.4), but the 12 values
are not 12 independent observations. In the first draw 0.90 of their variance is between the three
unordered pairs of lines (means +0.426, −0.023, +0.188), in the second 0.85 (+0.359, +0.020, −0.121). With
the three pairs of lines as the units the mean is 1.52 standard errors from zero in the first draw (2
degrees of freedom) and 0.60 in the second; with the six ordered pairs, 2.33 and 0.89. In the first draw
the pair term moves the right way when the middle gate reads `var1` and `var2` (+0.43) or `var2` and
`var3` (+0.19) and not when it reads `var1` and `var3` (−0.02); in the second draw it does so only for
`var1` and `var2` (+0.36) and moves the wrong way for `var2` and `var3` (−0.12). So what is the same in
the two draws is one pair of lines, and the first draw does not show a pair term that "moves the right
way" in general either. The sentence that follows in the README ("in the second draw the output shows the
gate word shifting the threshold and nothing more that can be told from zero") is then true of the first
draw as well, once the lines are the units. Three related points:

- The threshold statement is not affected: the mean term moves the right way in 12 of 12 in both draws and
  in every pair of lines.
- The second model's "circuit's sign in 1 of the 12 pairs of groups (−0.19 ± 0.12 ...)" (README lines
  1309 to 1310) survives the same treatment: all three pairs of lines are negative (−0.09, −0.31, −0.17),
  3.0 standard errors with the lines as units (the table prints −5.4, line 1228 of `tables_snapshot.md`).
- "0.20 (± 0.19 over the 12 pairs of groups)" (line 1013), "−0.01 ± 0.12" and "−0.19 ± 0.12" (lines 1308
  to 1310) are standard deviations over the 12 groups or pairs. The README says so for the coefficient
  table of the first model (lines 994 to 996) and not at these three places, and in "A second model" the
  other "±" (the route shares, lines 1221 to 1223) are standard errors. Next to "1 of the 12 pairs",
  "−0.19 ± 0.12" reads as 1.6 standard errors; by the table's count it is 5.4.

### 3. ERROR. "No edit changes an answer that should stay" is contradicted by the table above it

Location: "A second model", README lines 1269 to 1270: "No edit changes an answer that should stay."

Compared with: the README's own table in that section (line 1255), row "after layer 24, only the term of
the operand pair reversed", column OR: "0.18, 0.03" (the second number is the share among the 33 OR
prompts that should stay); `tables_snapshot.md` line 4567 (`lm_window_phi4mini_allcells`: "where it says
they should not: 0.01 (0.00; 71)") and line 4586 of the by-gate table below it ("OR, stays": 0.03).
Outside the README's table, the held edit along an unused input's direction, where every answer should
stay, changes 0.03 of 64 AND answers, 0.03 of 64 OR answers and 0.12 of 130 XOR answers
(`lm_operands_phi4mini_allcells`, rows "an unused input, by its own class gap", lines 3379, 3390, 3401).

What differs: one edit of the table changes one of the 33 answers that should stay. I counted it from the
per-prompt values in `results/lm_window_phi4mini_allcells.json`: it is a change of sign, not a move onto a
tie. The edit along an unused input's direction, which is not in the README's table, changes the sign of
2 of 64 AND answers, 2 of 64 OR answers and 15 of 130 XOR answers (and moves 2 more onto a tie), where
none should change. The sentence is true of the other ten edit rows of the table.

### 4. INCONSISTENCY. "A direction for one operand reaches the first kind of term only" disagrees with the XOR column of the same table and with the README's account of XOR in the first model

Location: "A second model", README lines 1272 to 1279: "The edits along one direction reach less than in
the Qwen model (slope 0.20 to 0.44 for the role direction, against 0.50 to 0.65), and the decomposition
says why ... A direction for one operand reaches the first kind of term only." The short answer repeats it
(lines 94 to 96): "The pair of operands carries 0.32 of the variance of its AND ... so an edit along one
operand's direction reproduces less of the real change (0.20 to 0.44)."

Compared with: the same section's table and `lm_output_terms`. For XOR in the second model, 0.07 of the
real change depends on the operand alone, the own term reversed after layer 24 reproduces 0.11, and the
held edit along the role direction reproduces 0.44 (own line 0.50, unread lines 0.48). And "The state
taken apart", README lines 851 to 853, on the first model: "For XOR such an edit could reach 0.06, and the
held edit reaches 0.49. The layers after the edit combine the edited coordinate with the other operand".

What differs: in the second model too the one-direction edit for XOR reaches six times what the first
kind of term carries, so it does not reach "the first kind of term only"; the README's own explanation for
the first model applies. And "reach less than in the Qwen model ... the decomposition says why" holds for
AND (0.37 against 0.62, own-term share 0.43 against 0.85) and OR (0.20 against 0.65, 0.35 against 0.68)
but not for XOR: the slopes are 0.44 and 0.50, the own-term shares 0.07 and 0.06, and the pair share is
lower in the second model (0.48) than in the first (0.62). The top of the quoted range, 0.44, is the XOR
value, the one the explanation does not fit.

### 5. OVERSTATEMENT. "None of this depends much on the solved examples" omits the probe result that does not replicate

Location: "One gate: three directions ..." (the paragraph that begins "None of this depends much on the
solved examples", README lines 654 to 662).

Compared with: the second-draw table `lm_anova_coder3b_allcells_shots8` (`tables_snapshot.md` lines 2521
ff.; rows "new assignment: ..." at lines 2624 to 2645) and the stored statistics in
`results/lm_anova_coder3b_allcells_shots8.json` (`work/re_shots8_probe.py`), against the first-draw
statements of the paragraphs before (README lines 593 to 647):

| statement about the first draw | first draw | second draw (not in the README) |
|---|---|---|
| probe for the parity of all four inputs on an assignment left out of the fit, layers 8 to 20: "0.00 to 0.17 ..., below chance, which is what a probe that had memorised the other fifteen assignments would do" | 0.00 to 0.17 | 0.26 to 0.69 (0.61 to 0.69 at layers 16 and 17 for all three gates) |
| the same probe for the parity of two inputs, layers 8 to 20: "0.70 to 0.78" | 0.70 to 0.78 | 0.69 to 0.89 |
| "Each of the four inputs alone carries 0.17 to 0.19 of the variance" | 0.17 to 0.19 | 0.14 to 0.16 |
| "pairs of inputs carry another 0.20 to 0.28" | 0.20 to 0.28 | 0.30 to 0.39 |
| cosine of a single input's term between gate lines "0.96 to 0.99", of a pair's "0.94 to 0.97" | as quoted | 0.93 to 0.97 and 0.91 to 0.96 |

What differs: the paragraph reports the quantities that replicate (and one that does not, the XOR pair
share 0.31 against 0.46, which it states). It leaves out that with the second draw the left-out-assignment
probe for the parity of all four inputs gives 0.26 to 0.69 at layers 8 to 20 in place of 0.00 to 0.17. It
is nowhere near zero, and at layers 16 and 17 it is above one half for all three gates (0.61 to 0.69), so
the pattern that the README reads as the mark of a probe that has memorised the other fifteen assignments
belongs to the first draw only. It also leaves out that the parity of two inputs is read on a new
assignment up to 0.89 of the time, and that pairs of inputs carry half as much of the state's variance
again. The README's reading of the early code ("an input's value moves the state along a direction that
does not depend on the other inputs", the parity probes having only memorised assignments) rests on these
first-draw numbers. The numbers the paragraph does quote are right (I checked 0.94/0.93/0.74,
0.33/0.41/0.09, 0.39/0.31/0.07, 0.31 and 0.47, 0.96 to 0.98, 0.20 to 0.29, 0.78/0.70, 0.87/0.81, 0.59/0.54
against the table), and the count regression replicates (held-out R² 0.78 to 0.91 at layers 24 and 26,
against 0.83 to 0.90 in the first draw; `tables_snapshot.md` lines 1736 to 1754 and 1800 to 1818).
For XOR the paragraph gives the second draw's accuracy (0.74) without the first draw's (0.80), and does
not give the interaction, −1.88 against −3.03 (`tables_snapshot.md` lines 1722, 1786, 1794). The second
draw also has 26 prompts with a logit difference of exactly zero against 6.

### 6. ERROR. "in the Qwen model they change nothing"

Location: "A second model", README lines 1281 to 1283: "A held edit with a step of zero, and the answer
tokens' own states written back, change no answer in this model either, but they move single logit
differences by up to 0.25, two steps of the 16-bit grid; in the Qwen model they change nothing."

Compared with: `tables_snapshot.md` line 3125 (`lm_operands_coder3b_allcells`: "Control: the held edit
with a step of zero changes no logit difference by more than 0.125") and line 4287
(`lm_window_coder3b_allcells`: own stored states put back, "largest change of a logit difference 0.125");
my count from `results/lm_operands_coder3b_allcells.json` (`work/re_zero.py`): the zero-step edit held
from layer 0 and from layer 24 each change 2 of 278 logit differences by 0.125, none in sign; in the
second model 2 of 258 by up to 0.25.

What differs: in the Qwen one-gate runs, which are the runs this section is set next to, both controls
move logit differences too, by one grid step. The models differ by one grid step in two prompts, not by
"nothing" against "something". (The Qwen runs on the gate with unequal operands and the two-level edit
runs do have 0.000.)

### 7. INCONSISTENCY. A range quoted for "layers 8 to 16" is the range of layers 8, 12 and 16

Location: "Two levels", README lines 1084 to 1086: "At layers 8 to 16, at the three tokens and in both
draws, the cosine ... is +0.86 to +0.97, and the part that depends on the gate word is 0.24 to 0.53 as
long as the term."

Compared with: the per-layer statistics the project stores (`ab_and_vs_or_same_lines` and
`gate_specific.len_over_ab` in `results/lm_depth2_coder3b.json` and `..._shots8.json`;
`work/re_andor_json.py`, `work/re_andor_json2.py`). Over every layer from 8 to 16 the cosine is 0.846 to
0.974 and the length 0.244 to 0.566; the extremes 0.846 and 0.566 are both at layer 9, second draw, at the
token that names the middle gate. The README's endpoints are those of the three printed layers (0.861 to
0.974; 0.244 to 0.528).

What differs: 0.85 and 0.57 in place of 0.86 and 0.53. Small, but the other ranges of this kind in the
README are taken over every stored layer (`lm_ranges`), and `lm_ranges` does not cover the two-level
quantities. The second range of the sentence, layers 24 to 35, does hold over every layer (0.531 to 0.888
and 0.475 to 0.943).

### 8. OVERSTATEMENT. "A random direction of the same length does as much" covers one of the three places edited

Location: "Two levels", README lines 1127 to 1129: "Moving any of these tokens along D does nothing ...
A random direction of the same length does as much."

Compared with: `DEFAULT_CONDS` in `src/lm_depth2_edit.py` and the tables at `tables_snapshot.md` lines
1640 ff. and 1680 ff.; the stored summaries of both runs.

What differs: the random direction was run at the end-of-line token only (`rand@nl`: +0.01, +0.02, −0.01,
−0.00). At the line's two tokens, 2D gives +0.047 ± 0.010, +0.055 ± 0.010, +0.043 ± 0.008, +0.040 ± 0.010,
which is 4.6, 5.7, 5.2 and 4.2 standard errors from zero, and there is no random-direction control at
those two tokens. So that I do not apply here a looser standard than in finding 2: with the three pairs of
input lines as the units the shift is positive in all three pairs in every column (3.1 to 5.3 standard
errors, 2 degrees of freedom), and in 10 or 11 of the 12 groups (`work/re_edit_cluster.py`). "Moving any
of these tokens along D does nothing" is therefore shown for the end of the line and for the naming token
(−0.02 to −0.01), not for the two-token edit, which moves the logit difference by a small amount that is
not zero. The effect is the same where the last gate reads the middle gate and where it hides it, so the
conclusion about a variable does not change.

Checked and right in the same sentences: "at most 0.02 of the answers change in any row with D" (line
1128) and "moving a token along it changes no answer" (line 1139; short answer, lines 81 to 82) agree once
the tie rule is taken into account. In no row with D does an answer change sign in either draw. The 0.02
are three prompts of 84 that move onto a logit difference of exactly zero, each counted one half (4D at
the end of the line and 2D at the line's two tokens, first draw); in the second draw the largest is two
such prompts of 78. I counted these from the per-prompt edited logit differences.

### 9. OVERSTATEMENT (minor). "it does not" have the gate's sign at the second level

Location: "A way to test for variables", step 2, README lines 1329 to 1332: "at the second level of a
two-level circuit, between the middle gate's value and the third input, it does not (for a last AND −0.90
with one draw of the solved examples and +0.23 with the other; for a last OR −0.45 and −0.01)".

Compared with: `tables_snapshot.md` lines 283, 284, 738, 739. The numbers are right and attached to the
right draw and gate. An AND has a positive interaction and an OR a negative one, so +0.23 (last AND, second
draw) and −0.45 (last OR, first draw) have the gate's sign, −0.01 is zero, and only −0.90 has the wrong
sign. What the four numbers show is that the interaction is small next to the one-level values (+1.75,
−2.26) and does not follow the gate word reliably, which is weaker than "it does not".

### 10. ERROR (code and tables; the README does not quote the number). The standard error of the row "`a` is really flipped" counts every pair of prompts twice

Location: `src/lm_depth2_edit.py`, lines 174 to 183 (`real_flip_a`); printed by
`report_tables.lm_depth2_edit` at `tables_snapshot.md` lines 1656 and 1696: "+1.34 ± 0.10 (48) | +1.53 ±
0.06 (48)" and "+1.25 ± 0.14 (48) | +1.16 ± 0.09 (48)".

Compared with: the per-prompt logit differences in the two result files (`work/re_yardstick2.py`).

What differs: the loop takes every prompt i whose partner j (the same prompt with `a` flipped) has the
other value of the middle gate, and appends (ld[j] − ld[i]) · sign[i]. The partner j is in the same set
(whether the last gate reads the middle gate depends on the last gate and `c` only), its own partner is i,
and its sign is the opposite one, so it appends the same number. The 48 values are 24 values, each twice;
I confirmed this on both result files. The standard error is computed as SD/√48. Over the 24 distinct
pairs it is 0.14, 0.09, 0.20 and 0.13 in place of 0.10, 0.06, 0.14 and 0.09, larger by the factor
√(47/23) = 1.43. The means are not affected, and the README quotes only the means of this row, so no
number in the README changes. But the row is the scale of the edit test, and its uncertainty is what
finding 1 turns on. The rows for the edits do not have this problem: there each prompt is a separate
edited run. The README discloses the same situation for another table ("A pair of prompts used in both
directions counts twice, and the number of distinct pairs is in brackets", line 1172); there the two
directions are two different edited runs, and here they are one subtraction entered twice, with "(48)"
printed beside it.

### 11. NOTE. At the naming token and at the last prompt token, D mixes the two gate words, and one of the three "facts" does not discriminate there

Location: "Two levels", the D table (rows "token that names the middle gate in the last gate's line" and
"last prompt token") and lines 1078 to 1081 ("D is also no longer than what the gate word does to a pair
term that the middle gate does not compute ... so most of D need not be the gate's value").

Compared with: `src/lm_depth2.py` (`analyse`, the `pairs`) and `src/lm_depth2_edit.py` (`shifts`, `kA =
("AND", "OR") + k[2:]`, `kO = ("OR", "AND") + k[2:]`). The two groups of a pair differ in both gate
words. At the end of the middle gate's line the last gate's line has not been read, so there D is the
effect of the middle gate's word alone and the comparison with the pair `a`, `c` is a clean control. At
the other two tokens D also contains whatever depends on the last gate's word. At the last prompt token a
state that held nothing but the circuit's answer would have |D for `a`, `c`| / |D| = 1 exactly (the
circuit's coefficients for ab and ac are ±0.125 with opposite signs in the two forms), so the measured
0.95 to 1.09 there is what a stored answer gives and bounds nothing. The README says "The two forms differ
in both gate words" for the logit difference; the D table and its three "facts" carry no such caveat for
these two tokens.

### 12. NOTE. What the planted cases in `checks.py geometry` do and do not test

Location: `src/checks.py`, `check_geometry`, lines 355 to 444; README "Checks" and lines 1094 to 1097.

I ran the checks on the snapshot's code: all 16 pass. Each two-level PASS line asserts what it says, with
these gaps:
- "planted stored answer: ... 1 and 1, the third input's is 3, also as a ratio of sums" asserts the ratio
  of sums for `c` only (`proj_c_sum`), not for `a` and `b`. In every planted case all 12 pairs of groups
  are built alike, so a ratio of sums cannot differ from a mean of ratios, and the aggregation over pairs
  that the README's numbers use ("Computed as a ratio of sums over the pairs of groups") is not exercised.
  The control statistics (`sub_ac_*`, `sub_bc_*`, the "scale of what means nothing") have no planted case.
  I recomputed all of them from the saved activations and they agree (see the list below).
- The edit check covers the shifts `D1`, `D2`, `zero`, `rand`, `Dac` and `cmflip`. It does not cover `cm`,
  the only edit row of the README table that is clearly not zero, nor `summary` (sign of the shift, the
  split into reads and hides, the flips), nor the loop in `main` that turns shifts into held edits. I
  recomputed the summaries of both runs from the per-prompt values and the lengths and cosine of 2D and
  `cm` from the saved activations; they agree exactly. The "Checks" section says that the scoring of flips
  rests on referee C's recomputation; for this script, which is newer than that review, it rested on
  nothing until now. A planted case would not have caught the error of finding 10 either, unless it
  compared the standard error with one computed over distinct pairs.
- "so the statistic can mislead in either direction" (line 1097): the planted cases show one direction (a
  stored gate value that gives 1.80, 1.80, 1.12 and not 1, 1, 0). No planted case shows a state without a
  stored value that gives 1, 1, 0.

### 13. NOTE. "Files and reproduction" does not list the edit-test script, and two phrases about runs are loose

Location: README lines 1457 to 1470 (the table of paths) and 1484 to 1487.

- `src/lm_depth2_edit.py` is not in the table of paths; the string `lm_depth2_edit` does not occur in the
  README. The table gives `src/lm_depth2.py`, `src/lm_ans.py` for "the two-level experiments". The script
  is in `run_all.sh` (lines 143 and 144, both draws, `--threads 3`), so the runs are reproducible; the
  README does not say where the edit test of its rewritten section is.
- "the edit test that uses its states": the edit run computes the unedited states of the same 192 prompts
  itself (`run_circuits` with a cache, line 105) and takes only the logit differences of the decomposition
  run for comparison (`ref_differs`). Both runs used three threads, and the lengths I recomputed from the
  decomposition run's saved activations equal those the edit run stored, so nothing depends on this.
- "and for the same three runs on the gate with unequal operands": there are two such result files
  (`lm_operands_coder3b_asym`, `lm_terms_coder3b_asym`, both with two threads); the swap test and the
  swaps in parts are one run there.

### 14. NOTE. `verification/README.md` lists a file that is not in `verification/`

`verification/README.md` line 9 describes `check_readme.txt`, "output of `python src/check_readme.py`".
The snapshot's `verification/` folder has no such file. My own version of the check
(`work/my_check_readme.py`) finds 1,899 decimal numbers in `README_snapshot.md`; all occur in
`tables_snapshot.md` except 0.5 (line 110) and 3.7 (line 785), which are on the script's list of numbers
quoted from elsewhere or derived.

### 15. NOTE. The column "a + b + 2c" of the cells table does not match the text around it

Location: "Two levels", README lines 1028 to 1037 against lines 1018 to 1021 and 1039 to 1045. The text
gives `c` "a weight w between 1 and 2" and reports 1.2 to 1.4 (1.07 to 1.10 in the second draw); the
column uses w = 2. With w = 2 the cell where only `c` is 1 and the cell where `a` and `b` are 1 have the
same count, 2. The text below the table calls the first "the cell with the smallest count among those
whose answer is 1" and the second "the cell with the largest count among those whose answer is 0", which
is true for w below 2 and not for the column printed.

### 16. NOTE. "What is written then belongs to the role again" (second model) is quoted without its comparison

Location: "A second model", README lines 1265 to 1267. The cosines between different input lines (0.74 to
0.81 in the same slot, 0.72 to 0.79 across slots, from layer 20 on) are right over every stored layer
(`work/re_phi4_ranges.py`: 0.745 to 0.814 and 0.716 to 0.791). The cosines for the same input line, which
the section on the first model gives next to them, are 0.86 to 0.92 (same slot) and 0.83 to 0.90 (other
slot) in this model. So about 0.1 of cosine still belongs to the line, as in the first model; the reader
of this section cannot see that.

### 17. NOTE. The "partial code" reading of the second-operand token is no larger than its own control

Location: "Two levels", README lines 1102 to 1106: "comes nearest to the pattern, in the second draw:
+0.22, +0.78; +0.13 and +0.53, +0.77; +0.15 at layers 28 and 32, where the same control reaches +0.63 ...
So the first draw shows nothing, and the second leaves room for a partial code". The numbers are right.
Components of +0.22 to +0.78 for the gate's two inputs next to a control that reaches +0.63 are "room"
only in the sense that nothing excludes it; the text is cautious, and I record it because the sentence is
the only positive statement about a stored gate value in the section.

### 18. NOTE. Smaller points of wording

- Short answer, line 56: "and answers that should stay, stay." The README's own table (lines 708 to 722)
  has 0.03 for AND with the unread lines' direction, which is one answer of 35 that changes sign, and 0.02
  twice (OR with the shared direction, AND with the second operand's), each of which is one answer of 28
  that moves onto a tie and counts a half. The really flipped prompt itself changes 0.06 and 0.04 of the
  answers that should stay (`tables_snapshot.md` line 4306).
- "A second model", the README's table, row "after layer 24, both reversed": 0.84 of the OR answers that
  should change do, more than the really flipped prompt changes (0.74). The text does not comment on an
  edit that does more than the real change.
- "A second model", line 1220: "An input's effect avoids the gate lines more completely than in the Qwen
  model." The composition is disclosed (29 and 23 of 30 pairs are in circuits with an XOR; 25 and 19 in the
  Qwen run). Within the forms with an XOR the difference is 0.97 ± 0.04 against 0.80 ± 0.05 for an inner
  input and 0.90 ± 0.04 against 0.84 ± 0.04 for an outer one, so it is supported for inner inputs and
  within one standard error for outer ones.
- "A gate whose operands are not interchangeable", line 919: "For AND the two slots give the same number
  at every layer." At layer 24 the table above it has 0.91 and 0.88.
- Short answer, line 59: the roles "end up nearly unrelated (cosine −0.21 ... and +0.09 ...)". These are
  the values at layer 32 (the Limits section says so); at the last layer they are −0.24 and +0.01.
- `src/figures.py`, `lm_behavior`: the recomputation by gates has no test that the two members of a pair
  are adjacent in the raw list, which the table code has (`report_tables.lm_behavior`, line 104). The
  figure's values equal the table's (I compared all ten bars and both curves), so nothing is wrong now.

## Checked and found right

Scope A, code:

- `src/lm_depth2_edit.py` against the README's description. D is computed per prompt from its own pair
  of groups (the same `a`, `b` and slot, AND against OR as the middle gate), at every layer, from the
  unedited states of the edit run itself; it is in-sample, which favours finding an effect and leaks no
  answer. The sign is `1 − 2·mid`, so the edit writes the gate's other value, and the shift is (edited −
  unedited) times that sign, averaged over the prompts of a set, with the standard error SD/√n. "Reads"
  is `c == 0` for a last OR and `c == 1` for a last AND; I recomputed it as "the circuit's answer changes
  when the middle gate is set to its other value" and got the same 96 and 96 prompts. Flips are counted
  among prompts answered correctly without a tie, an edited logit difference of exactly 0 counting one
  half. The random direction is one unit Gaussian vector per layer (seed 0), the same for all prompts,
  scaled to the length of 2D at that layer. The class-mean difference is that of the gate's value within
  the prompt's own group of 8. The flipped state is used only where flipping `a` changes the gate (48 and
  48 prompts). The tokens are line 3 `arg2` and `nl`, and in line 4 the operand token of the middle gate's
  slot. The state is set at every layer of the model.
- Both edit runs recomputed from their per-prompt logit differences (`work/re_edit.py`): every stored
  summary (shift, standard error, n, n_right, flip, for reads and hides, and the real flip of `a`) agrees
  exactly; accuracy 0.8724 and 0.8151; 7 ties in each; the zero-shift control changes 0 of 192 logit
  differences in both. This shows that the summaries are what the code says they are. It does not show
  that each statistic is the right one: my recomputation followed the code and so reproduced the standard
  error of the real-flip row, which is wrong (finding 10).
- In the rows with D, in both draws, no answer changes sign; every non-zero share of changed answers in
  those rows is prompts that move onto a logit difference of exactly zero (`work/re_ties_edit.py`). Of the
  edit rows only the class-mean difference at the line's two tokens changes the sign of any answer (2 of
  84 and 4 of 78 where the last gate reads the middle gate, none where it hides it).
- `len_2D`, `len_cm` and `cos_2D_cm` of the edit run recomputed from the saved activations of the
  decomposition run (`work/re_len.py`): equal.
- `lm_depth2.analyse`, D statistics, recomputed from the saved activations (`work/re_D.py`): every range
  of the README's D table for the three tokens and both draws, the ratio-of-sums components (+0.14, +0.25;
  +0.38 and −0.12, −0.18; +0.79; +0.43, +0.43; −0.02 and +0.39, +0.26; −0.09), the controls (−0.73 to
  +0.55; −0.01 to +0.25; +0.63; +0.81) and the second-operand numbers. The cosine "on different input
  lines" excludes pairs that differ only in the slot, which before the last gate's line are the same
  prompt prefix.
- `report_tables.py`: the threshold-window arithmetic of `lm_depth2` checked by hand for both forms;
  `lm_depth2_edit`, `lm_likeforlike`, `lm_output_terms`, `lm_ranges`, `lm_lines` (with the per-pair rows),
  `lm_run_threads`, `lm_threads`, `lm_trace`, `tiny_own_line`, `tiny_trace_newlines`, and the additions to
  `tiny_single_layer`, `tiny_interventions`, `tiny_downstream`: the code prints what the table headings
  say. `lm_trace`: 24 pairs in 22 distinct circuits and 16 in 14, recounted from the JSON files. All
  slopes "against the real change" are least-squares slopes through the origin, as the text says.
- Independent recomputation from per-prompt values for both language models (`work/re_output_terms.py`):
  the variance shares of the logit difference, the output terms (0.85/0.09/0.94/0.06, 0.68/0.21,
  0.06/0.62/0.68/0.32; second model 0.43/0.43, 0.35/0.41, 0.07/0.48), the held-edit slopes and flip rates
  of the role, own-line, unread-line and random directions.
- `checks.py geometry` run on the snapshot: 16 PASS. Counts of PASS lines in `verification/`: 12, 4 × 4,
  21 × 2, 16, as the README says.
- `figures.lm_behavior`: uses the tables' tie rule; `figures/lm_behavior.png` shows the table's values.
  `figures/lm_depth2.png` agrees with the coefficient and cells tables.

Scope B, README against the tables (new or changed text):

- "The question and the short answer": every number of the new or changed sentences, for the small model
  (0.93 of 556, 0.91 of 1,662, 0.99 of 192, 0.79 of 497, 0.13, 332 of 333, 0.87, 0.96, 0.99 to 1.00, 0.91
  to 0.97, 0.17 against 0.78, 0.94, 0.53 ± 0.05 against 0.40 ± 0.04, 0.87 to 0.89, 0.77 to 0.81, 0.35
  against 0.83 and 0.04 to 0.11) and for the language models (0.98 to 1.00, 0.00 to 0.04, 0.01, 0.60/0.51/
  0.39 against 0.55/0.50/0.36, 0.03 to 0.06, 0.40 to 0.65, 0.26 to 0.53, 0.85 and 0.68, 0.62 and 0.65, 0.06
  and 0.50, 0.75/0.63/0.30, 0.76 to 0.87, 0.92 to 0.96, 0.73, 0.87 and 0.82, 0.85, 0.93 to 1.00, 0.88 to
  0.96, 0.02 to 0.08, 0.89 to 0.96, 0.32 and 0.05, 0.20 to 0.44).
- Part 1, all changed text: the edit tables, the larger sample, the rows by depth and gate type, the
  downstream readoffs, the own-line table, the route test (0.79 ± 0.02, 0.23 ± 0.02, 0.43 ± 0.03, 0.55 ±
  0.03; 217 circuits: 0.67, 0.40, 0.18 ± 0.02, 0.83 ± 0.03), the tracing (0.97, 0.01, 0.33, 0.28, "0.13 or
  less", 0.38, "30 cases or fewer"), the attention numbers, the checkpoints, and every number of "Other
  training runs" for seeds 1 and 2 and the control (including 0.94, 0.87 ± 0.02, the newline tracing 0.04,
  0.22, 0.28, 0.55, "at most 0.05", 0.33 against 0.59 and 0.14 against 0.94, the named queries and the
  output head).
- One gate: the ranges of `lm_ranges` against every range statement of the decomposition section; the
  per-pair statements (0.09 to 0.23, 0.71 to 0.92, 0.24 to 0.50, 0.00 to 0.24, 0.47 to 0.57, 0.96 to 1.14,
  0.61 to 0.69, 0.71 to 0.84); the swap table; the direction table; the cell table; 0.40 to 0.65, 0.81 to
  0.96, −0.28 to +0.90 and +0.52 to +0.76; the table of partial swaps with "to within 0.02", "to within
  0.06", "0.80 of the 215", "No edit ... more than 0.66".
- "A gate whose operands are not interchangeable": every number of both draws, the roles table cell by
  cell including "OR ... at most 0.06" and "XOR ... at most 0.13 up to layer 28", the edit table, the
  swaps in parts. "Three of the six solved examples end in an LT gate with the answer 0 and none ends in
  GT", and the second draw's "GT and LT each end two examples, once with the answer 1 and once with 0": I
  rebuilt the examples from the sampler without a model (`work/re_shots_asym.py`) and both are true.
- "Two levels": the coefficient table, the windows, the cells table, the second-draw paragraph, the D
  table, the edit table (every cell), "standard errors 0.01 to 0.03", "0.03 to 0.09", "0.20 to 0.28"; the
  paragraph on the 160 random prompts (0.85 of 40, 0.82, 0.00 and 0.10, 0.06 and 0.09, 1.0 to 1.8, 0.65 of
  59, 0.77, 0.53 of 18, 0.07 of 62, 0.93 to 1.00); "What the middle gate's line passes on".
- "A second model": every number (screening, behaviour, routes, accuracy, the cell means and
  interactions, the variance shares, 0.43, 0.29, the probe numbers, all twelve rows of the edit table with
  the prompt counts, the cosines over every stored layer, the output and state terms, the two-level
  accuracy, the 16 cells, the coefficients, 0.68 and 0.88). The algebra of "the pattern of OR(a, b, c)"
  and "the sign of AND(a, b, c)" is right. Apart from findings 3, 4 and 6 the section's statements follow
  from its numbers, and the short answer's paragraph on the second model agrees with the body.
- "A way to test for variables", "Limits of this work", "Files and reproduction" (thread counts by file,
  88 of 244, 87 and 1), "Checks": consistent with the body and the tables apart from the findings above.
  The Limits statement of which runs have a second draw matches the result files.

## Coverage

Scope A:

1. `src/lm_depth2_edit.py`: read in full, compared with the README section point by point, summaries and
   scales recomputed. Not checked: the forward passes (no model was loaded), so the stored per-prompt
   logit differences of the edited runs are taken as given; the correctness of the held "set" edit inside
   `src/lm.py` is taken from `verification/checks_lm_coder3b.txt` (21 PASS, not rerun).
2. Additions to `src/lm_depth2.py` (`analyse`): read; all D statistics recomputed from saved activations.
3. `src/report_tables.py`: every function named in the task read; their output compared with my
   recomputation for `lm_depth2` (D part), `lm_depth2_edit`, `lm_output_terms`, `lm_likeforlike` (slopes
   and flips of the held edits), `lm_trace` (counts), `lm_threads`. The small-model table functions were
   read and their output compared with the README, not recomputed from the JSON files.
4. `src/checks.py`: the five two-level cases read line by line and run. The other eleven cases were run and
   not read again.
5. `src/figures.py`, `lm_behavior`: read, compared with the table code, figure inspected. Other figure
   functions not read; of the other figures only `lm_depth2.png` was looked at.

Standard errors: I examined what the units are behind the standard errors of the two-level statistics
(findings 2, 8 and 10). For the route test I checked only that its pairs are not mirror images of one
another (30 pairs from 26 to 30 distinct circuits in each column of the two runs quoted). I did not examine
the standard errors of the small-model tables in this way, and I found the error of finding 10 late, by
recounting pairs for finding 1, so I cannot rule out that another statistic I confirmed by following the
code has a fault of the same kind.

Scope B: all new or changed text was checked against the tables as listed above. Not checked, as
instructed: every `[[TODO ...]]` marker and its sentence; the paragraph under "What can be read at the gate
lines"; in "Which model, and how well it does the task", everything about AND/OR alone, shuffled names,
eight examples and the Python format. Also not checked: text unchanged since referee D, except where I
needed it to judge a changed passage; the claims in `verification/responses.md`, except where they touch
the items above; the second model's wrapper checks (`verification/checks_lm_phi4mini.txt`, read as a count
of PASS lines only); and whether a rerun of any language-model result reproduces the stored files.
