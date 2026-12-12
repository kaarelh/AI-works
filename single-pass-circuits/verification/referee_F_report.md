# Referee F: the changes made after referee E, the probe paragraph, and the behaviour variants

Frozen copy: `/tmp/claude-0/s/147155282820/scratchpad/refF/`. README line numbers are those of
`README_snapshot.md`; "tables N" is line N of `tables_snapshot.md`. My scripts and their printed outputs are
in `work/` (`f01` to `f16`). No language model was loaded. Everything below comes from the result files, the
saved activations of the two one-gate runs, the table output, and the circuit sampler run without a model.

## What I found

One sentence written in answer to referee E is false by the numbers that stand in the lines above it: the
README now says that in the second draw the components of the gate's two inputs along D "are no larger than
the control", and six of the eight numbers are larger than every control value at their token.

The probe paragraph, which no referee had read, claims more than its test can carry. A quarter of the test
cases of the first-level gate probes, and nearly half of those of the look-up probe, have exactly the token
prefix of a training case, so the probe is tested there on a state it was fitted on. Nine in ten XOR test
cases repeat a training case's combination of input values and operand lines. The sentence that what a
probe reads of an XOR "the model has computed" does not follow from such a test, by step 7 of the README's
own procedure.

In the two-level section the three readings I was asked about hold in substance. Two are stated more widely
than the per-prompt values allow. In the second draw the gate's part on the first two input lines comes
from the AND as middle gate alone. And "at least as large where the last gate should hide the gate" is the
mean of two forms that behave in opposite ways. The third reading, that the 2D edit at the line's two tokens
does something small that a random direction does not, is right; its control is a single random direction.

The numbers of the behaviour paragraph are all right. Its depth-1 figures rest on 12 to 20 distinct prompts
with one wrong prompt among them, and "more examples do not raise depth-2 accuracy" compares two sets of
solved examples that have no example in common.

Every other number that I compared with the tables or recomputed from the result files agrees; the list is
in "Checked and found right". I found no error in the changed code. One thing went wrong on my side and is
put right; it is described at the end of "Coverage".

## Findings

### 1. ERROR. "No larger than the control" (two levels, the fourth statistic)

Location: README 1171 to 1172: "In the second the numbers for the gate's two inputs are no larger than the
control, so nothing there shows a partial code of the gate's value on its own line". The same sentence is in
`verification/responses.md`, E17 (lines 623 to 625).

Compared with: the README's own sentences at 1163 to 1170, and tables 936 to 938 and 941 to 946 (second
operand of the middle gate's line, second draw) and 987 to 989 and 992 to 997 (end of the line, second
draw), columns L28 and L32.

What differs. At the gate's second operand the components along D are +0.22 and +0.53 for `a` and +0.78 and
+0.77 for `b`. The control has twelve values at those two layers (each input along the gate-word part of the
ac term and of the bc term), from +0.05 to +0.63; the largest is `a` along the ac part at layer 32. Both
numbers of `b` are larger than every control value. Those of `a` are not. At the end of the line the
components are +0.43 and +0.43 at layer 28 and +0.39 and +0.26 at layer 32, and the control there runs from
-0.01 to +0.25, as the README says at 1166 to 1167. All four are larger than every control value, the last
by 0.01. So six of the eight numbers for the gate's two inputs exceed the largest control value at
their token.

Like for like (an input along D against the same input along the gate-word part of the other pair it
belongs to): `a` has 0.22 and 0.53 against 0.35 and 0.63; `b` has 0.78 and 0.77 against 0.50 and 0.43; at
the end of the line `a` has 0.43 and 0.39 against 0.18 and 0.06, and `b` 0.43 and 0.26 against 0.17 and 0.07.

Referee E's finding 17 carried the phrase "no larger than its own control" in its heading. Its body said
that components of +0.22 to +0.78 stand next to a control that reaches +0.63. The README took over the
heading. The other numbers of the paragraph are right, including those of the first draw.

### 2. OVERSTATEMENT, and an INCONSISTENCY with step 7. What the gate-line probes are tested on

Location: README 542 to 553. In particular 543 ("tested on prompts that do not occur in its training
set"), 544 to 545 (the constant guess "is the floor to compare with"), and 551 to 553 ("XOR is not such a
threshold, so what a probe reads of it the model has computed, and it reads less well: 0.69 to 0.75 at
layers 22 to 34 (150 cases, guess 0.53), against 0.50 to 0.59 at the gate word"). Compared with README 1499
to 1501 (step 7).

Compared with: `work/f04_probe_dups.py`, which regenerates the 600 circuits of the probe run from its seed
without a model. Its numbers of training cases and test cases and its constant guesses equal those stored
in `results/lm_probe_coder3b_tree.json` for every probe the paragraph quotes, so the split is the one the
run used. Also `work/f12_probe_combos.py`, `work/f05_probe_capacity.py`, and tables 190 to 220.

What differs.

(a) The test prompts are new as whole prompts. The state at a token inside a prompt depends only on the
text before it, and for the tokens of the first two gate lines that text often occurs in the training
prompts too. Test cases whose text up to the probed token equals that of a training case of the same probe:

| probe | test cases | same prefix as a training case | on the first gate line | on the second |
|---|---|---|---|---|
| depth-1 XOR, own value, second operand | 150 | 36 | 27 of 65 | 9 of 85 |
| depth-1 AND, same | 167 | 42 | 37 of 88 | 5 of 79 |
| depth-1 OR, same | 157 | 42 | 41 of 84 | 1 of 73 |
| input named by a first operand token | 474 | 219 | 204 of 237 | 15 of 237 |
| depth-1 gate named by a first operand token (AND, OR, XOR) | 84, 79, 74 | 0 | | |
| depth-2 gate, own value (AND, OR, XOR) | 33, 58, 146 | 0 | | |

For a repeated prefix the probe meets a state it was fitted on (up to the 16-bit rounding of a batch), and
the label is fixed by the prefix: no training prefix of these probes carries both labels. So the constant
guess is not the floor for the first-level probes. Repeating the label of a seen prefix, and giving the
training set's more frequent value otherwise, scores 0.58 for XOR (0.62 with a coin toss for the unseen
prefixes), 0.80 for AND, 0.82 for OR and 0.73 for the inputs, where the README's brackets give 0.53, 0.69,
0.79 and 0.52. And the first level is not compared with the second like for like: the second-level probes
have no repeated prefix.

(b) The probe can store its training cases. Fitted with the script's settings (standardised activations,
C = 0.1) to 244 states of this model with random labels, it gets 0.89 to 1.00 of them right, depending on
the layer (`f05`). The states are last-token states of the one-gate run, because the probe run saves no
activations; the point is the number of cases against the width of the state, which is the same.

(c) The quoted XOR numbers are close to that floor. The probe fitted to XOR alone reads 0.46 to 0.49 at
layers 0 to 4, 0.60 to 0.70 at layers 6 to 20 and 0.69 to 0.75 at layers 22 to 34 (tables 195). At layers 0
to 4 it is below the score of (a), so there it either does not yet tell the repeated prefixes apart or is
below one half on the new ones. Layers 6 to 20 are near the score of (a): if the 36 repeated cases are all
right, the other 114 are right at 0.47 to 0.61. Under the same assumption at layers 22 to 34, the other 114
are right at 0.59 to 0.67; their more frequent value has 0.55, and one standard error of a share of 114
cases is 0.047. The class-mean readoff of the same quantity is 0.47 at every layer. The probe fitted to all
kinds (tables 194) rises more clearly, from 0.52 to 0.66 at layers 0 to 20 to 0.71 to 0.80 at layers 22 to
34, which under the same assumption leaves 0.62 to 0.74 on the 114. The result file keeps no outcome per
test case, so these are bounds and not measurements.

(d) The inference does not follow in either case. Step 7 of the README says that a probe tested on new
prompts with old input assignments "only has to tell the assignments apart", and reports a probe that read
the parity of two operands at 0.96 to 1.00 fourteen layers before the gate line matters. The probe run has
four inputs, so all 16 assignments are in the training set, and 138 of the 150 XOR test cases have a
combination of input values and of the two lines the gate reads that occurs among the XOR probe's training
cases (`f12`). The comparison with the gate word does not control for this, because a stored combination
needs the pair of lines the gate reads, and at the gate word that pair has not been named. On the first
gate line (65 of the 150 test cases) the text up to the gate word does not fix the gate's value: 14 of the
16 training prefixes there carry both values. On the second gate line (85 cases) it does fix it in this
run, but only by elimination: in all 600 circuits the two first-level gates read all four inputs between
them, so the second gate's pair is the one the first left over (`work/f16_probe_gateword.py`). The gate
word lacks what either reading needs, the named pair. So the test as run cannot separate a computed XOR
from a probe that has learnt which combinations give 1.

(e) What stands under the same bounds. The look-up: at layers 8 to 34 at least 0.988 of the 255 cases with a
new prefix are right, and the class-mean direction, one direction that cannot store cases, reads 0.93 to
0.96 at layers 22 to 28, where the sum of the four inputs would give 0.69. AND and OR at their own line:
0.91 to 0.94 and 0.89 to 0.91 on the cases with a new prefix, whose more frequent values have 0.73 and
0.76. At layer 0 the logistic regression for the look-up reads 0.73, which equals the score of (a) and
would leave 0.51 on the 255 cases with a new prefix; the class-mean direction reads 0.48 there. That fits a
probe that stores prefixes. It also fits a look-up that the first layer has begun, and the result file
cannot tell the two apart.

An outcome per test case in the result file, or a test split by prefix or by combination, would decide
how much of 0.69 to 0.75 is of each kind.

### 3. OVERSTATEMENT. "At least as large where the last gate should hide the gate" (claim ii)

Location: README 85 to 86 (short answer), 1226 to 1232.

Compared with: `work/f01_edit_recompute.py` on the per-prompt values of
`results/lm_depth2_edit_coder3b.json` and `..._shots8.json`; tables 1789 and 1864, which have the pooled
values +0.52 and +1.19, +0.52 and +0.92 as the README gives them.

What differs. The pooled values are right, and they average two forms with opposite patterns. For the
middle gate on the first two input lines, mean and standard error over the four groups of a form:

| middle gate (last gate) | draw | where the last gate reads it | where it hides it | reads minus hides, within group |
|---|---|---|---|---|
| AND (OR) | first | +1.16 ± 0.24 | +0.84 ± 0.03 | +0.31 ± 0.24 |
| AND (OR) | second | +2.03 ± 0.53 | +1.16 ± 0.13 | +0.88 ± 0.45 |
| OR (AND) | first | -0.13 ± 0.05 | +1.53 ± 0.13 | -1.66 ± 0.16 |
| OR (AND) | second | -1.00 ± 0.18 | +0.69 ± 0.12 | -1.69 ± 0.12 |

With an AND in the middle the part is larger where the last gate reads it, in both draws, and it is far
from zero where the circuit hides it. With an OR in the middle it is absent (first draw) or reversed
(second) where the last gate reads it, and present only where the last gate hides it. "At least as large
where hidden" describes the pooled means and comes from the OR form alone. Pooled over the two forms, reads
minus hides within a group is -0.67 ± 0.40 in the first draw and -0.41 ± 0.53 in the second (8 groups), so
the pooled numbers by themselves do not separate the two cases.

Whether the reading is justified: the conclusion that the last gate does not treat this part as the value
of a variable holds in each form separately, and more plainly than in the pooled numbers. The sentence that
states the pattern is true of the mean and of one form, and false of the other form.

### 4. OVERSTATEMENT. "The one case in which the output has a part that goes with the gate in both draws" (claim i)

Location: README 81 to 84, 1114 to 1117, 1218 to 1221, 1568 to 1571.

Compared with: `f01`; tables 1789 to 1791 and 1864 to 1866, which agree with the README's by-lines table.

What differs. The by-lines values are right, and the first two input lines are the only pair whose part is
positive in both draws. In the second draw that part belongs to one gate word. With AND as the middle gate
it is +1.59 ± 0.30 over the 8 sets (the four groups have 2.44, 1.44, 1.56, 0.94); with OR it is -0.16 ±
0.33 (-0.25, +0.25, -0.38, -0.25). The pair coefficient of the logit difference shows the same: +0.40 with
AND, where the circuit has +0.125, and +0.04 with OR (four groups: +0.06, -0.06, +0.09, +0.06), where the
circuit has -0.125. In the first draw both forms contribute: +1.00 ± 0.13 and +0.70 ± 0.32, with
coefficients +0.25 and -0.18. So in the second draw an OR on the first two lines leaves no interaction
with OR's sign in the output. What follows the gate's word there is the difference between the two words,
and all of it is on the AND side.

The standard errors of the by-lines table are over 16 sets, two per group. The two sets of a group are not
independent, and in the OR form they are far apart (finding 3). With the 8 groups as the units the part is
+0.85 ± 0.08 in the first draw and +0.72 ± 0.37 in the second.

Whether the reading is justified: yes, on fewer prompts than the text says. By the README's own rule (where
the output has no such part the edit has nothing to move), the edit test rests in the second draw on the 32
prompts with AND on the first two lines, not on "64 prompts per draw". On those prompts the result holds.
2D shifts the logit difference by -0.03 ± 0.01 at the end of the line, +0.02 ± 0.02 at the line's two
tokens and 0.00 ± 0.01 at the naming token, against a part of +1.59. In the first draw, AND form: +0.02 ±
0.02, +0.06 ± 0.02 and -0.02 ± 0.02, against +1.00.

For reference, the other cells by gate word (8 sets each, first and second draw): OR on the second and
third lines +0.86 ± 0.06 and +0.17 ± 0.12; AND on the second and third lines -0.11 ± 0.26 and -0.66 ±
0.18; AND on the first and third -0.19 ± 0.16 and +0.33 ± 0.10; OR on the first and third +0.09 ± 0.13 and
-0.25 ± 0.18.

### 5. INCONSISTENCY, minor. "No longer than" against lengths of 0.85 to 0.96

Location: README 1137 to 1141, and the closing paragraph at 1250 to 1251 ("at the end of the gate's line it
is no longer than the same part for a pair the gate does not compute").

Compared with: the README's table at 1127 to 1134 and tables 518 to 519 and 990 to 991, columns L24, L28,
L32.

What differs. The README gives the control's length over D's. At the end of the middle gate's line, the one
place where the README now says the comparison is clean, the ac control is 0.96, 0.93 and 0.90 as long as D
in the first draw and 0.88, 0.85 and 0.87 in the second; the bc control is 1.00, 1.01, 1.04 and 0.93, 0.91,
0.91. So D is longer than the ac control in all six cells, by 4 to 18 per cent, and longer than the bc
control in the second draw, by 8 to 10 per cent. It is "no longer" only than the bc control in the first
draw. The numbers show D about as long as the controls and somewhat longer in the second draw.

### 6. OVERSTATEMENT, minor. "More examples do not raise depth-2 accuracy"

Location: README 478 to 481.

Compared with: `work/f06_behavior.py`, which prints the solved examples of each run from
`lm_tools.default_shots`; tables 38 to 39.

What differs. The numbers are right: 0.65 with eight examples and 0.71 with four, 30 pairs each. The eight
examples are a new draw. `default_shots(8, seed=7)` has no circuit in common with `default_shots(4,
seed=7)`. The same paragraph shows that the draw of the examples moves depth-2 accuracy between 0.53 and
0.70 with mixed gates. So the run compares two sets of examples that differ in number and in content, and
the difference cannot be read as the effect of the number. On the same 30 test pairs (27 distinct) it is
-0.06 ± 0.06. For the Python notation with four examples it is -0.04 ± 0.06 on the same test pairs.

### 7. NOTE. The 2D edit at the line's two tokens against the random direction there (claim iii)

Location: README 1234 to 1237.

Compared with: `f01`, paired per prompt.

The claim holds. At the line's two tokens 2D shifts the logit difference by +0.048 ± 0.007 more than the
random direction in the first draw and +0.036 ± 0.006 in the second, over the 192 prompts, and by the same
amount where the last gate reads the middle gate and where it hides it (+0.049 and +0.047; +0.036 and
+0.035). At the end of the line and at the naming token the paired difference is between -0.007 and +0.003.

Three limits of the control. First, the random direction is one direction per layer, drawn with seed 0 in
`lm_depth2_edit.py`, `shifts()`: the same for every prompt, for both tokens, at all three places and in
both runs. The ± is over prompts and says nothing about how much directions differ. Second, a control of
D's own kind, the gate-word part of the ac term, was run at the end of the line only. Third, by pair of
lines the excess over the random direction is +0.041 ± 0.013 and +0.014 ± 0.012 for the gate on the first
two lines, and +0.049 and +0.055 (first draw), +0.059 and +0.035 (second) for the other two gates. So the
small effect is not larger for the one gate that shows in the output, and in the second draw it cannot be
told from the random direction for that gate.

### 8. NOTE. The depth-1 behaviour figures rest on 12 to 20 distinct prompts

Location: README 458 to 463 (0.98 and 0.96; 0.95 and 0.90), 472.

Compared with: `f06` and `work/f07_behavior_repeats.py`. I regenerated the test circuits of all 14 behaviour
files from their seeds; answers and gate signatures match the stored ones in every file.

A depth-1 circuit has two inputs and one gate, so few exist. The 40 pairs of the AND/OR run are 8 distinct
pairs (12 distinct prompts), the 40 pairs of the XOR run are 8 distinct prompts, and the 150 pairs of the
mixed run are 16 distinct pairs (20 prompts). The whole shortfall at depth 1 is one prompt, `var1: 0 |
var2: 1 | var3: AND, var2, var1`, which gets +0.125, one grid step on the wrong side. It occurs 4 times
among the 80 prompts of the AND/OR run (hence 0.95, and 0.90 for both members) and 6 times among the 300 of
the mixed run (0.98 and 0.96). With each distinct prompt counted once the figures are 11 of 12 and 19 of
20. At depth 2 the pairs are mostly distinct: 34 of 40 for AND/OR, 38 of 40 for XOR, 130 of 150 for the
mixed run, whose 22 ties are 18 distinct prompts.

### 9. NOTE. "Costs little or nothing" (shuffled names)

Location: README 465 to 467; tables 59.

The difference is right: -0.062 ± 0.037 recomputed. The two runs use different test circuits (40 pairs, 34
of them distinct, against 100). Both members of a pair are right in 0.80 against 0.68 of pairs, a
difference of -0.12 ± 0.08. A cost of 0.14 in accuracy is within two standard errors, so the data are
compatible with no cost and with a cost of that size.

### 10. NOTE. The draws of the solved examples: which comparisons share test pairs

Location: README 471 to 477, 483 to 485.

With AND and OR alone the two other draws were run on the same 40 test pairs as the usual one. Paired, the
differences are -0.13 ± 0.04 for the draw with seed 8 and -0.03 ± 0.04 for seed 9, so one of the two
differs from the usual draw. With mixed gates, 0.53 and 0.65 (50 pairs) are on other test pairs than the
0.70 (150 pairs); between themselves, on the same 50 pairs, they differ by +0.12 ± 0.05. The accidental
draw against the usual examples under shuffled names, on the same 100 pairs: +0.22 ± 0.03. The dependence
on the examples therefore rests on the draw with seed 8 and on the accidental one. The summary sentence at
483 to 485 puts 0.63 "with the fourth" draw next to 0.78 to 0.91 for the other three: the 0.63 is under
shuffled names and the three others are under sequential names (the usual draw has 0.85 under shuffled
names).

### 11. NOTE. "26 prompts with a logit difference of exactly zero against 6"

Location: README 684 to 685, in a sentence about XOR. Compared with `work/f02_onegate_second_draw.py` and
tables 1896 and 1960. The 26 is the count over all 576 prompts of the second draw: 23 XOR and 3 AND. The 6
of the first draw are all XOR.

### 12. NOTE. "0.68 to 0.69 at layer 16 for all three gates"

Location: README 699 to 704, and step 7 at 1502 to 1503. Compared with `work/f03_loo_quad.py`, whose
leave-one-assignment-out accuracies equal the stored ones, and with `work/f13_gate_line_share.py` and
`work/f14_loo_without_quad.py` on the saved activations of the two one-gate runs.

The 0.68 to 0.69 is 11 of 16 left-out assignments. An assignment is right or wrong as a whole (layer 16:
AND 10 right, 5 wrong, 1 mixed; OR 11, 5, 0; XOR 9, 5, 2), and the same five assignments fail in all three
gates. The term of all four inputs is largely the same vector under every gate line at that layer (mean
cosine between two gate lines 0.88 to 0.93, `f13`), so the three gates are close to one set of 16 units
seen three times and are not three confirmations. The neighbouring layers: 0.48, 0.41, 0.46 at layer 15; 0.66, 0.67, 0.61
at layer 17; 0.54, 0.49, 0.44 at layer 18.

The reading that a product of all four inputs is present at layer 16 is supported. With the term of all
four inputs taken out of the states of each gate line, the same probe is right on none of the left-out
prompts, at layers 8, 12, 16 and 20 of either draw (`f14`). So the share to expect without such a term is
zero and not one half. The term is small in both draws. At layer 16 it has 0.015 of the variance within a
gate line in the second draw and 0.008 in the first, where the probe is right on 0.06 to 0.13 of the
left-out prompts and the term is as alike between gate lines (cosine 0.91 to 0.93). The share alone does
not decide the outcome: at layer 8 of the second draw the term has 0.032 and the probe is right on 0.33 to
0.40, and the terms of three inputs are about twice as large there as at layer 16 (0.053 together against
0.027). So the draws differ in the size of this term against the other small terms, which is what the
README's "more" and "enough" say, and not in whether it is there.

One phrase of the same sentence is wider than the data: "before the gate line makes any difference" (README
704; "to the state" at 656 to 657 and 1501). At layers 8 to 20 the gate line does change the last token's
state. Of the variance of the state over the 576 prompts, 0.26 to 0.47 lies between gate lines in the first
draw and 0.40 to 0.52 in the second, and 0.09 to 0.36 and 0.14 to 0.34 between the three gate words
(`work/f15_gate_line_share_layers.py`, even layers 8 to 20). What does not depend on the gate line there is
the code of the inputs, as README 620 to 621 says: of the variance within a gate line, 0.93 to 0.98 (first
draw) and 0.88 to 0.96 (second) is common to all 36 gate lines, against 0.67 and 0.63 at layer 24.

### 13. NOTE. Probe paragraph, smaller points

(a) README 554 to 557 sets the named depth-1 AND (0.85 to 0.87 at layers 22 to 34) against a guess of 0.70,
and the named OR (0.85 to 0.86) against 0.78. The same probes read 0.74 to 0.83 (AND) and 0.76 to 0.87
(OR) at layers 0 to 20 (tables 215, 220), and the OR probe reads 0.87 at layer 2. A probe gets that much
from the inputs. Against those values layers 22 to 34 add at most 0.13 for AND. For OR they add nothing to
the 0.87 of layer 2 and 0.01 to the 0.85 of layer 20. That supports "mostly missing" more strongly than the
brackets do. The OR
value is also within two standard errors of its guess (79 cases).

(b) The constant guess is the share of the more frequent value among the test cases, not among the training
cases. For the named XOR the two differ: the probe's 0.41 at layer 0 is 1 - 0.59.

(c) `src/lm_probe.py`, lines 12 to 13, calls a row of the pooled probe "a lower bound on what a probe
fitted to that kind alone would read". For the depth-1 OR the pooled probe is above the per-kind probe at
16 of the 18 layers (0.93 to 0.96 against 0.90 to 0.94 at layers 22 to 34), and for the depth-1 XOR at five
of the seven layers from 22 on. This is a comment in the code and not a claim of the README.

(d) `figures/lm_probe.png`: the footnote in the first panel is cut off at the panel's right edge ("...
(colour of its ki").

### 14. NOTE. "An operand paired with an unused input 0.47"

Location: README 687 to 689; tables 2827. The 0.47 is the sum of four subsets (each operand with each
unused input) and the 0.31 is one subset, the operand pair. Per subset it is 0.12 against 0.31. "More of
the parity is taken with the wrong input than with the right one" compares four subsets together with one.

### 15. NOTE. The units behind the ± of the route tables (part E of the task)

Location: README 511 to 518 and 1334 to 1338; `report_tables.lm_paths`; `src/lm_paths.py`.

Compared with: `work/f09_paths_units.py`, `work/f10_paths_reversed.py` on `results/lm_paths_*.json`.

A record is a circuit with one of its inputs flipped. The circuits are sampled distinct, but a circuit can
enter with two of its inputs, and a pair of prompts can enter from both sides. Mixed gates, 60 records: 55
circuits, 56 distinct pairs of prompts, 100 distinct prompts of 120. AND and OR, 80 records: 66 circuits,
64 distinct pairs (16 pairs entered from both sides), 98 distinct prompts of 160. Second model, 60 records:
50 circuits, 56 pairs, 96 prompts. For a pair entered from both sides the "gate lines frozen" share of one
record is exactly 1 minus the "gate lines alone" share of the other, because the forward passes are the
same; I confirmed that on the stored values.

Recomputed with the pair of prompts, the circuit, or the connected set of records that share a prompt as
the unit, the standard errors change little. The largest rise is in the AND/OR rows for an input of the
middle gate: ± 0.036 and ± 0.037 become ± 0.044 and ± 0.045 with the 31 distinct pairs as units. No other
standard error rises by more than 0.006 under any of the three units, and one falls by 0.009. No statement
in the README depends on the difference.

The route test of Part 1 (`tiny_role_routes`) stores means and standard errors only, so I could not check
its units.

### 16. NOTE, code. What the 17th planted case does not test

Location: `src/checks.py`, `check_geometry`, the last case.

The case passes. I ran `checks.py geometry` on the snapshot: 17 PASS, and the output is identical to
`verification/checks_geometry.txt`. The two standard errors in its message follow by hand:
sqrt(2.56/23/24) = 0.0681 and sqrt(5.12/47/48) = 0.0476. The planted logit
difference has the same gate term where the last gate reads the middle gate and where it hides it, so the
case would also pass with those two cells exchanged, and `by_lines_open`, which feeds the columns "where
the last gate reads the gate" and "where it hides it" of the by-lines table, has no assertion. My
recomputation (`f01`) gives the table's values for both, so they rest on that.

### 17. NOTE. `verification/responses.md`, section "Referee E"

E1 to E16 and E18 describe what the README and the code now say, and I found nothing claimed as changed
that is not changed. Two remarks. E17 describes the README correctly, and the sentence it describes is the
false one of finding 1. E2 says that "the two such numbers in 'A second model'" now say "standard
deviation". One does (README 1436). The other, "-0.19 ± 0.12", was replaced by the three values by pair
of lines and their mean.

### 18. NOTE. "Reproduces about what the operand's own term carries" (second model)

Location: README 1393 to 1403; tables 4378 ff. and 4913 to 4924.

The numbers are right. For AND the edit along the role direction reproduces 0.37 of the real change where
the operand's own term carries 0.43. For OR it reproduces 0.20 where the term carries 0.35, a little over
half of it. In the first model the same comparison is 0.62 against 0.85 and 0.65 against 0.68. So "the
decomposition says why" covers AND. For OR it covers part: had the edit kept the share of the own term
that it has in the first model, its slope would be about 0.33, and it is 0.20.

## Checked and found right

Two levels, recomputed with my own code from the per-prompt values (`f01`, `work/f11_ld_equal.py`):

- Every cell of the edit table (README 1186 to 1199), with the two new random-direction rows and the three
  rows for the unedited model: means, standard errors, 96 prompts per cell, 24 pairs, 24 sets.
- All entries of the by-lines table (README 1209 to 1216); "standard errors 0.01 to 0.03" and "0.01 to
  0.04" for the edits.
- 0.39 ± 0.10 and 0.17 ± 0.13 over 48 sets; 1.5 and 0.6 standard errors with the three pairs of lines as
  units; "twice the move of the pair term" (2 x 0.1966 = 0.3932 and 2 x 0.0859 = 0.1719, the mean parts).
- The 12 moves of the pair term: positive in 10 and in 6; 0.90 and 0.85 of their variance between the pairs
  of lines; +0.43, -0.02, +0.19 and +0.36, +0.02, -0.12; 0.20 ± 0.13 and 0.09 ± 0.14; positive in all four
  pairs of groups on the first two lines in both draws.
- "No answer changes sign in any row with D": no change of sign among all 192 prompts in any D row of either
  draw; the answers counted as changed are moves onto a tie, at most 3 of 84.
- The ranges -0.02 to +0.03, -0.01 to +0.02, +0.04 to +0.05, -0.00 to +0.01, -0.03 to +0.03, 0.03 to 0.09,
  0.20 to 0.28, and 1.2 to 1.5 against 0.9 to 1.2.
- The formula -(4/3)(term of a + term of b - pair term) for an AND, with the other sign of the pair term
  for an OR (by hand).
- The column a + b + 1.5c.
- The stored summaries of both edit files equal my recomputation for every condition. The unedited logit
  differences of the edit runs equal those of the decomposition runs in all 192 prompts of either draw (all
  eight coefficients of all 24 groups).
- The lengths and cosines of D: 0.85 to 0.96, 0.85 to 1.09, 0.91 to 1.05, +0.85 to +0.97, 0.24 to 0.57
  (tables 518 to 519, 569 to 570, 722 to 723, 990 to 991, 1041 to 1042, 1194 to 1195 and the range rows).
- The numbers of the fourth statistic in both draws (tables 461 to 477, 512 to 528, 936 to 946, 987 to
  997), apart from the sentence of finding 1.

Short answer: 0.60, 0.51, 0.39 against 0.55, 0.50, 0.36; random 0.03 to 0.06; "at most 0.03"; -0.21 and
+0.09 at layer 32; 0.85 and 0.72; 0.37 and 0.20 against 0.62 and 0.65 (tables 3650 ff. and 4374 ff.).

One gate, second draw (README 682 to 707): 0.94, 0.93, 0.74 against 0.80; -1.88 against -3.03; the shares
0.33, 0.41, 0.09 and 0.39, 0.31, 0.07 and 0.31, 0.47 (tables 2825 to 2827); the cosines 0.96 to 0.98, 0.20
to 0.29, 0.78 and 0.70, 0.87 and 0.81, 0.59 and 0.54; the ranges 0.14 to 0.16 against 0.17 to 0.19, 0.30 to
0.39 against 0.20 to 0.28, 0.93 to 0.97, 0.91 to 0.96, 0.98 to 1.00, 0.68 to 0.89, 0.26 to 0.69 (tables
3268 to 3282 and 3299 to 3315). Steps 2 and 7 of the procedure give the same numbers.

The gate with unequal operands: "for AND the two slots give the same numbers to within 0.03 at every layer
shown" (largest difference 0.032, at layer 24, from `results/lm_anova_coder3b_allcells.json`).

A second model: 1.00, 0.69, 0.36; the routes 0.96 ± 0.04, 0.88 ± 0.04, 0.07 ± 0.05, 0.19 ± 0.05; within
circuits with an XOR 0.97 ± 0.04 against 0.80 ± 0.05 and 0.90 ± 0.04 against 0.84 ± 0.04, with 29 and 23
pairs (recomputed, `f10`; the two differences are 2.6 and 1.2 standard errors, and the text's "about one"
is said of the second); the cosines 0.74 to 0.81, 0.53 to 0.56, 0.72 to 0.79, 0.86 to 0.92, 0.83 to 0.90
(recomputed from `results/lm_anova_phi4mini_allcells.json`); 0.25, 0.10, 0.43 against 0.31, 0.13, 0.45;
one of the 33 OR answers; 0.03, 0.03, 0.12 of 64, 64, 130 against 0.07, 0.04, 0.29; the shares 0.43, 0.35,
0.07 and 0.43, 0.41, 0.48 against 0.85, 0.68, 0.06 and 0.62; 0.84 against 0.74 with slope 0.76 (tables 4754
to 4788); the controls, 2 and 1 of 258 by up to 0.25 and 2 and 3 of 278 by 0.125; at two levels -0.01 with
standard deviation 0.12, 1 of 12, -0.09, -0.31, -0.17, mean -0.19, 3.0 standard errors.

Limits: "64 prompts per draw" is 8 groups of 8 prompts (but see finding 4). Files and reproduction: the
threads paragraph agrees with tables 4926 to 4941 and with the `--threads` argument of every run in
`run_all.sh`; the header comment of `run_all.sh` still says "2 threads per process". Checks: "17 cases".

Probe paragraph: every range, number of cases and guess, against tables 190 to 220 and the result file:
0.99 to 1.00 (474, 0.52); 0.93 to 0.96; 0.93 to 0.95 (167, 0.69); 0.92 to 0.94 (157, 0.79); 0.69 to 0.75
(150, 0.53); 0.50 to 0.59; 0.85 to 0.87 (84, 0.70); 0.85 to 0.86 (79, 0.78); 0.41 to 0.57 (74, 0.59); at
most 0.61 (146, 0.55); 1.00 from layer 4 at the last prompt token (the table has 1.00 from layer 2). The
probes quoted are the per-kind logistic regressions, as the text says, in `report_tables.lm_probe` and in
`figures.lm_probe`, and the dotted lines are the guesses of the test cases. The only shape the run can
produce is the tree with the last gate on the two first-level gates, as the file name says.

Behaviour: every number of README 458 to 485, recomputed from the stored raw values (`f06`): 0.95, 0.91,
0.74, 0.71; 0.90, 0.80, 0.42, 0.35; 1.00, 0.62, 0.61, 0.50; 23 and 24 of 80; 0.85 against 0.91 and -0.06 ±
0.04; 0.78 and 0.88; 0.63 (0.20) and 0.85 (0.68); 0.65 and 0.71; 0.67 and 0.69; 0.53 and 0.65; 0.65, 0.69
and 0.19 to 0.39. What the text says about the runs is true of the code: the runs with AND and OR alone
and with XOR alone use the usual four examples, which contain all three gate words; the accidental run
changed the examples' circuits; `random_same` keeps the usual circuits and shuffles their names; the Python
notation is `x9 = x3 & x5`.

Code (part C): `depth2_real_flip` takes each pair once and gives 24 pairs per cell, 24 sets per column and
16 per pair of lines; its output equals my independent numbers. The additions to `lm_depth2` (moves by pair
of groups and by pair of lines, the share of variance, the three-unit standard error, the ranges over every
layer) and to `lm_depth2_edit` (the three unedited rows, the counts of sign changes and ties, the by-lines
table, the test of the stored values, which prints "agree" for both files) print what their headings say.
`lm_depth2_edit.py` stores the corrected values. `lm_ranges_second_draw` calls `lm_ranges` on the two
second-draw files. The counts of the do-nothing controls in `lm_operands` and `lm_window` are computed as
their sentences say; I compared the printed counts with the README and did not recompute them from the
result files.

## Coverage

I did not check the following.

- The forward passes. No model was loaded, so every result file is taken as given.
- The outcome of each probe test case. The result file does not keep them, so finding 2 gives bounds.
- The units behind the ± of the Part 1 tables: only means and standard errors are stored.
- Text unchanged since referee E, outside the probe paragraph and the behaviour paragraphs. I read the
  two-level section and the one-gate sections in full and compared numbers only in the changed passages.
- Figures other than `figures/lm_probe.png`.
- `check_readme.py` and the modes `circuits`, `tiny` and `lm` of `checks.py` (the last needs a model).
- The reports of referees A to D and the responses to them.
- The zero-step and written-back control counts from the result files (compared with the table output
  only).

One thing I did that I should not have. Three of my scripts (`f04`, `f06`, `f07`) imported `circuits`,
`prompts` and `lm_tools` from the snapshot's `src/`, and Python wrote three bytecode files into
`src/__pycache__/` of the snapshot, which is outside the directory I was allowed to write in. I noticed it
later, confirmed by the timestamps and the module names that the directory was created by my first import
and held only those three files, and removed the three files and the directory. The source files of the
snapshot were never changed; the modification time of the `src/` directory is now later than it was. My
later runs set `PYTHONDONTWRITEBYTECODE=1`. The live project directory was not touched: its newest bytecode
file is from 10:46, before I started.
