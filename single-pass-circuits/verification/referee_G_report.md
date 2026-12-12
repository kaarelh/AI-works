# Referee G: report on the changes made in answer to referee F

Snapshot: commit 79fa3861 (`snapshot/single-pass-circuits/`). Line numbers are those of the snapshot's
`README.md` (identical to `README_snapshot.md`). I loaded no model and ran no forward pass. Everything was
recomputed from the result files, the saved states of the probe run (`states/coder3b_probe_tree.npz`) and
the model-free circuit code, with scripts of my own in `work/` (named below). Where I reran a function of
the author I say so.

## What I found

The numbers hold. I rebuilt the labels and the splits of the probe run from the saved text prefixes alone,
refitted every probe of `lm_probe_splits.py`, and got the stored file in all 360 entries (class-mean
readoff, constant guess and logistic regression); every number of the probe section follows from my
per-case outcomes. Every number of the two-level paragraphs, of the behaviour paragraphs and of the table
of the two probe runs that I recomputed is right, and every ± I checked names its units correctly. The
18th planted case does fail when "read" and "hidden" are exchanged. The records in "Checks" and in
`responses.md` agree with referee F's report.

Ten findings: 1 ERROR, 1 INCONSISTENCY, 1 OVERSTATEMENT, 7 NOTES.

- The two-level text says in six places that in the second draw only an AND as middle gate shows in the
  output. The section's own table by the value of `c`, and its paragraph on `c`, say that with `c` = 0 the
  interaction follows the middle gate's word under both words in both draws, by the same amount (+1.34 and
  +1.36). The two cannot both stand as written (finding 1).
- "The interaction follows the value of `c` and not the last gate" is carried by the form with an OR in
  the middle alone, and for the second and third input lines that form shows no dependence on `c` in
  either draw (finding 2).
- "The fit, which stops at its iteration limit at some layers" is false for every fit that can be redone
  from the saved states: none of 4,104 reaches the limit. The conclusion drawn from it stands for another
  reason (finding 3).
- The probe section's conclusions stand. Two tests of my own that the README does not have support them:
  two look-up probes alone, with no probe fitted to a gate, read AND and OR on an unseen pair of lines as
  well as the gate probes do, and a planted common code of the XOR's value is found by the
  left-out-combination test once it is strong enough to be read at all (findings 4 and 5, and "Checked and
  found right").

## Findings

### 1. INCONSISTENCY. "In the second draw only the AND shows in the output", against the section's own numbers by the value of `c`

Location: README 85–86 ("and in the second draw only when that gate is an AND"); 1203–1204 ("In the
second draw all of it comes from the AND"); 1326–1329 ("so in the second draw the output of a circuit with
an OR there has no interaction with OR's sign ... all of that difference is on the AND side"); 1381–1382;
1710–1711 ("only an AND as the middle gate on the first two input lines shows in the output in both
draws"); 1885–1886. Against README 1342–1343, 1349–1352 and the table rows at 1317–1318. The same reading
is in `responses.md`, F4.

Compared with: the per-prompt logit differences of `results/lm_depth2_edit_coder3b*.json`, recomputed in
`work/g11_d2_recompute.py` and `work/g13_d2_decomp.py` (own gate values, own "reads" flag, asserted equal
to the stored ones).

What differs. The "part with an OR" of −0.16 ± 0.14 in the second draw is the mean of two halves that the
README's table prints: +0.69 ± 0.12 where `c` is 0 (the four groups: +0.75, +1.00, +0.50, +0.50) and
−1.00 ± 0.18 where `c` is 1. So in the second draw the output of a circuit with an OR on the first two
lines does have an interaction with OR's sign, in the half of the prompts where `c` is 0, and README
1349–1350 says exactly that ("Where `c` is 0 the interaction of `a` and `b` follows the middle gate's word
in both forms"). The number the README gives there, the part averaged over the two words, is +1.34 and
+1.36 for the two draws where `c` is 0. That is the same in both draws.

What differs between the draws is something else. Write the raw interaction of `a` and `b` under each
word (the "part" is this with the sign of the word). On the first two lines:

| | AND | OR | half the difference between the words | mean of the two words |
|---|---|---|---|---|
| first draw, `c` = 0 | +1.16 | −1.53 | +1.34 | −0.19 |
| first draw, `c` = 1 | +0.84 | +0.12 | +0.36 | +0.48 |
| first draw, both | +1.00 | −0.70 | +0.85 | +0.15 |
| second draw, `c` = 0 | +2.03 | −0.69 | +1.36 | +0.67 |
| second draw, `c` = 1 | +1.16 | +1.00 | +0.08 | +1.08 |
| second draw, both | +1.59 | +0.16 | +0.72 | +0.88 |

The design identifies the difference between the two words (the README says so at 1328–1329), and it is
about the same in the two draws (+0.85 and +0.72). The second draw adds an interaction of AND's sign that
does not depend on the word (+0.88 against +0.15). A "part per word" counts that word-independent term for
the AND and against the OR. "All of that difference is on the AND side" therefore rests on taking zero
interaction as what the model would show without a gate, and the README's own paragraph on `c` shows that
this is not so (where `c` is 1 the interaction "has AND's sign or is absent, whatever the word").

Consequence. The conclusion of the edit test does not change: the 2D shifts in the cell with an OR on the
first two lines are as small as in the cell with an AND (README table, +0.00, +0.01, −0.03 and −0.02,
+0.02, −0.01). What changes is the description in the short answer, the section, its closing paragraph,
"Limits" and "Checks": what both draws share on the first two lines is the difference between the two
words where `c` is 0, and the edit test need not be said to rest on the AND cell alone.

### 2. OVERSTATEMENT. "What the output's interaction depends on is the value of `c` and not whether the last gate reads the middle gate"; "The other two pairs of lines show the same difference"

Location: README 1348–1357; the closing paragraph 1386–1388; "Checks" 1888–1889; `responses.md`, F3.

Compared with: `work/g11_d2_recompute.py` and the by-word computation in this report (from `work/d2.pkl`,
my per-set parts). The README's numbers are right: I get +0.98, +0.53, +0.59 and +1.28, +0.55, +0.55 with
standard errors 0.29, 0.16, 0.26 and 0.26, 0.18, 0.20 over 8 groups, and +1.34, +1.36, +0.36, +0.08.

What differs. (a) With an AND in the middle the last gate is an OR, and "`c` is 0" and "the last gate
reads the middle gate" are the same prompts. In that form the circuit also predicts a positive difference,
so the form cannot tell the two readings apart. All the evidence for "`c` and not the last gate" is in the
form with an OR in the middle. By word, the part where `c` is 0 minus the part where `c` is 1 (four groups
per cell; pairs of lines in the README's order):

| | first and second line | first and third | second and third |
|---|---|---|---|
| first draw, AND in the middle | +0.31 ± 0.24 | +0.44 ± 0.33 | +1.09 ± 0.37 |
| first draw, OR in the middle | +1.66 ± 0.16 | +0.62 ± 0.00 (four equal groups) | +0.09 ± 0.16 |
| second draw, AND | +0.88 ± 0.44 | +0.16 ± 0.22 | +0.81 ± 0.23 |
| second draw, OR | +1.69 ± 0.12 | +0.94 ± 0.08 | +0.28 ± 0.28 |

For the second and third lines the OR form shows no dependence on `c` in either draw. The pooled +0.59 and
+0.55 of that pair come from the AND form, where the circuit predicts the same sign. For that pair the
contrast "reads minus hides" is as large as the contrast in `c` (+0.50 ± 0.29 and +0.27 ± 0.27 against
+0.59 ± 0.26 and +0.55 ± 0.20, 8 groups), so the sentence "The other two pairs of lines show the same
difference" holds for the first and third lines and not for the second and third. (b) With the three
pairs of lines as the units, which is what README 1195–1199 argues for the neighbouring statistic, the OR
form's difference is +0.79 ± 0.46 and +0.97 ± 0.41. It is large and beyond doubt for the first two lines
(all four groups in both draws) and for the first and third lines; it is not a property of all three.
(c) The sentence at 1349–1350, "where `c` is 1 it has AND's sign or is absent, whatever the word", is true
of the first two lines only. In the README's own table the interaction where `c` is 1 has OR's sign under
the AND on the second and third lines (−0.66 ± 0.31 and −1.06 ± 0.12) and on the first and third in the
first draw (−0.41 ± 0.09), and OR's sign under the OR on the second and third in the first draw (+0.81).
The paragraph does not say that these two sentences are about the first two lines.

What stands: over all 24 groups the difference in `c` is +0.70 ± 0.14 and +0.79 ± 0.14 and "reads minus
hides" is −0.09 ± 0.20 and −0.18 ± 0.21, so the part does not follow the last gate, and "The last gate
does not treat it as the value of a variable" is supported for the gate on the first two lines and on the
first and third. A simpler statement of the same numbers, for the first two lines: half the difference
between the two forms' interactions where `c` is 0 (+1.34, +1.36) is mostly the one prompt cell `a` = `b`
= 1, `c` = 0, where the two circuits' answers differ and the model separates the forms by 2.00 and 1.72
logits; where `c` is 1 the forms' answers differ in the cell `a` = `b` = 0, which the model separates by
0.59 and 0.53 and gets wrong with an OR in the middle (no prompt of that cell has a negative logit
difference in either draw). These are the two cells of README 1176–1183, so the
dependence on `c` restates which of them the gate words move, and is not a second fact.

### 3. ERROR. "The fit, which stops at its iteration limit at some layers"

Location: README 1913–1915; `src/report_tables.py` line 545 (`lm_probe_runs`); `verification/tables.md`
line 458. Small in consequence.

Compared with: `work/g04_fits.py` (the seven probes of `lm_probe_splits.py` under its four splits, 3,546
fits), `work/g21_pooled.py` (the probes of `lm_probe.py` at the gate word and the two operand tokens, for
the targets "own" and "ref": the probe fitted to all kinds and the probes fitted to one kind, 558 fits),
`work/g22_order.py`. Same call as the scripts (standardised float32 states, `C=0.1`, `max_iter=300`), one
thread.

What differs. No fit reaches the limit of 300 iterations and none raises a convergence warning. The
largest count is 247 in the split fits (200 in the prompt split, which the 126 entries of the sentence
use) and 275 in the pooled fits (gate word, layer 12). My refit gives the stored split file in all 360
entries and nevertheless differs from the first run in 2 of the 126 and from the second in 5, as the table
says; in the pooled probes it differs from the first run in 32 of 90 entries and from the second in 26, by
4 test cases at most. The fit stops on the solver's default tolerance, well short of the optimum, and
where it stops depends on the order of the arithmetic: with the training rows permuted (the same problem)
the count of correct test cases changes by one in 5 of the 6 entries in which the three computations
differ, at 76 to 227 iterations. A fit run to convergence (float64, tolerance 1e-8) needs 196 to 511
iterations in those entries.

So the README's conclusion is right and better founded than it says: the same states give different fits,
and the difference need not lie in the forward pass. The stated cause is wrong. No file in the snapshot
records a convergence warning either. I could not check the probes at the name, newline and answer
tokens, whose states are not saved; the 18 differences of more than four test cases are there.

### 4. NOTE. XOR: what the left-out-combination test can exclude, and the "weak part"

Location: README 615–624.

Compared with: `work/g24_power.py` (planted code), `work/g25_auc.py`, `work/g09_idec.py`,
`work/g23_idec_all.py`, `work/g27_sum_of_lookups.py`.

(a) The sentence "A probe that has the gate's value on a direction common to the combinations is right on
a new one" is not obvious, because the fit also has the three other combinations of the same pair to
learn from. I planted the XOR's value on a random direction of the real states (second operand token,
layers 24 and 28, two directions) and ran the same fit. With the classes 4 standard deviations apart along
that direction the left-out-combination test gives 0.96 to 1.00; with 2 apart (a probe along the direction
alone reads 0.78 to 0.84) it gives 0.63 to 0.98; with 1 apart (0.65 to 0.71 alone) it gives 0.34 to 0.58,
and the left-out-pair test 0.60 to 0.80. So 0.23 to 0.27 excludes a code that could be read, as the README
says, and not a weak one. "Does not hold the XOR's value in a form that a linear probe finds" (620–621) is
right for the first and too wide for the second; the next sentences concede it.

(b) The weak part has more behind it than "all six folds above one half at layers 26 to 32, which chance
does once in 64 times". One half is not the null: the control at the gate's word is below it (0.33 to
0.46; 0 to 2 folds of 6 above one half), because a probe that stores the inputs' assignment is
anti-predictive on a pair left out. And the accuracy uses a threshold that is misplaced on an unseen pair
(on the first and second line the probe answers 1 in 0.05 to 0.19 of the cases of every cell). Without a
threshold: within a left-out fold, a case with XOR value 1 has the larger decision value than a case with
value 0 with probability 0.61 to 0.65 at layers 22 to 34 (mean over folds), above one half in all six
folds at each of the seven layers; at the gate's word 0.40 to 0.48. The interaction of the two operand
values in the decision function has XOR's sign in six of six folds at each of these layers, and in three
or four at the gate's word. So a pair-general component with XOR's sign is there from layer 22. I cannot
say that it is the XOR's value: any non-additive function of the two operands with that sign would do.

(c) In support of the README's reading: on an unseen pair, the two operands' values read by two look-up
probes at the second operand token give the XOR's value at 0.74 to 0.76 at layers 22 to 26 and 0.83 to
0.85 at layers 28 to 32, where the probe fitted to the XOR's value gets 0.55 to 0.62. The operands are
there in a line-general code and the gate's value is not.

### 5. NOTE. AND and OR on new text prefixes: the control is neither drawn nor quoted there

Location: README 592–597 and 640–642; `figures/lm_probe.png`, top row.

Compared with: `results/lm_probe_splits_coder3b_tree.json` and my refit (`work/g07_readme_numbers.py`).

The section defines the same probe at the gate's word as "what a probe gets from the rest of the prompt",
and the figure's legend and README 640–642 announce it for the top row. The first panel has no such line,
and the text sets the readings on new prefixes against the constant guess only (0.91 to 0.94 and 0.89 to
0.91 against 0.73 and 0.76). The file has the control: at the gate's word on new prefixes an AND reads
0.78 to 0.88 and an OR 0.76 to 0.82 at layers 24 to 34 (64 and 66 cases, guesses 0.75 and 0.77). These
cases are all on the second gate line, where the operands follow from the first gate line (the pairs are
complementary), so the control is not free of the operands there, and that holds for about half of the cases of
the control in the other two tests as well. In the same paragraph "the AND reads 0.78 to 0.80 against
0.68 to 0.71 at the gate's word" on an unseen combination leaves out that the constant guess gets 0.74
there (it is in the figure's note); the rarer-value figures that follow carry the claim. The middle panel
has no guess line (0.74, 0.76 and 0.47 by the table). None of this changes "readable, and no more than
that".

### 6. NOTE. The look-up with a named line left out, by fold

Location: README 585–590.

Compared with: my refit by fold (`work/g07_readme_numbers.py`).

The ranges are right. By fold they are uneven. The probe fitted to the first three lines reads the fourth
at 1.00 at layers 8 and 12 and 0.96 at layer 20, and at 0.49 to 0.52 at layers 6, 10 and 14: a direction
that serves the fourth line exists from layer 8, and whether the fit finds it changes from layer to
layer. From layer 22 the logistic regression reads the first and the second line at 0.70 to 0.78 and the
third and fourth at 0.88 to 1.00 (the README gives layer 24). "Up to layer 20 that code depends on which
line is named" and "from layer 22 one direction serves all four lines" describe the average and the
class-mean direction; they are sharper than the folds.

### 7. NOTE. "The logistic regression is good to about one test case"

Location: README 1910–1912.

Compared with: `work/g20_runs.py` (own count from the three JSON files) and the converged refit
(`work/g04_fits.py f64`, `work/g05_compare.py`).

My count gives the table: 2,286 entries, 176 differ, 136 by one, 22 by two to four, 18 by more (largest
19), all 18 in the probe at the variable's own name; 126, 5, 5 and 2. The README leaves out the 22; 13 of
them are in other probes (largest 4 of 1,659 cases). "Good to about one test case" is repeatability
between runs. Against a fit run to convergence, 55 of the 360 entries of the split file change, by up to
15 of 1,200 cases (the named-line look-up at layer 30; 12 at layer 26) and by 3 at most elsewhere. The
quoted ranges move by 0.01 at most (0.83 to 0.88 becomes 0.83 to 0.89; 0.23 to 0.27 becomes 0.22 to 0.27;
0.86 to 0.89 becomes 0.87 to 0.89), and no statement changes.

### 8. NOTE, code. A sentence of the docstring of `lm_probe_splits.py`

Location: `src/lm_probe_splits.py`, lines 32–33: "In B that share is below one half by construction".

It is 0.74 for an AND and 0.76 for an OR in the script's own output (the frequent value's folds get it
right), and 0.00 for an XOR. The table and the figure's note have the right numbers.

### 9. NOTE, code. What the 18th planted case does not cover

Location: `src/checks.py`, `check_geometry`, lines 463–480; README 1803–1804.

Compared with: `work/g40_planted.py`, which reruns the author's `depth2_real_flip` on the planted logit
difference with the condition copied from `checks.py`.

The case does what the README says. As planted the condition is true (read 0.30, hidden 0.00); with the
flag for "reads" inverted, which is what exchanging the two columns amounts to, it is false; with the
middle gate's word exchanged in the labels it is false. It tests the function's dictionary and not the two
things on either side of it: the flag stored by the run (the case supplies its own) and the lines of
`lm_depth2_edit` that put the entries into columns (`rd = x[True]`, `c0 = x[w == "AND"]`, lines 1541 to
1554). Both are right by my recomputation from the per-prompt values: the stored flag equals the rule in
all 192 prompts of both files, and the table's columns equal mine.

### 10. NOTE. Halves on the grid

Location: README 1312 (−0.12 ± 0.05); "Checks" 1904–1907.

The part of an OR on the first two lines where the last gate reads it, first draw, is exactly −0.125 (the
four groups: −0.125, −0.25, −0.125, 0). The table code prints −0.12 and referee F's report has −0.13. The
same rounding gives 0.62 for the depth-3 accuracy of 0.625. "My tables have the referee's values" holds up
to this.

## Checked and found right

Probe section (part A).

- A1, the script. `lm_probe_splits.py` read in full. My labels come from the prefix strings alone
  (`work/gcommon.py`: own parser and evaluator, no project code): 600 circuits equal to the stored ones,
  all with complementary first-level pairs, 587 distinct prompts, 237 test prompts. Folds built by me give
  the script's sizes. The assertion that no left-out fold shares a prefix with its training fold, except
  at the gate's word, is in the code (lines 133–139) and holds in my rebuild.
- A2, the numbers. Counts of repeated prefixes 36 of 150, 42 of 167, 42 of 157, 219 of 474; 24
  combinations, every test case repeating one of the fit; no repeated prefix in the second-level sets.
  The 120 repeated states at the second operand token are bit-identical to the training state in 0.96 of
  the cases and within about 0.01 of its norm in the rest. Refit: all 360 entries of the stored file. From my
  per-case outcomes: 0.99 to 1.00 (255, 0.50); 0.56 to 0.77, 0.53 to 0.67, 0.90 to 0.94, 0.83 to 0.88,
  and 0.76, 0.78, 0.90, 1.00; 0.91 to 0.94 and 0.89 to 0.91 (125, 115; 0.73, 0.76); 0.86 to 0.89 and 0.86
  to 0.90 against 0.73 to 0.75 and 0.79 to 0.81; 0.78 to 0.80 against 0.68 to 0.71; 0.73 to 0.78 against
  0.76 to 0.78; 0.51 to 0.55 (107; 0.28 to 0.36; 0.00 to 0.13); 0.36 to 0.51 (95; 0.35 to 0.37); 0.69 to
  0.75; 1.00 on the 36; 0.59 to 0.67 (114, 0.55); 0.55 to 0.62 (395; 0.46 to 0.54; 0.33 to 0.46); 0.23 to
  0.27 against 0.26 to 0.31; six folds above one half at layers 26 to 32 (5, 4 and 5 at layers 22, 24 and
  34); second level from the second run's states 0.85 to 0.87 (84, 0.70), 0.85 to 0.86 (79, 0.78), 0.74
  to 0.83, 0.76 to 0.87 with 0.87 at layer 2, 0.41 to 0.57 (74, 0.59), at most 0.61 (146, 0.55). The last
  prompt token (1.00 from layer 2 for the first and fourth input; 0.996 at layer 2 for the first) I could
  compare with the two run files only; they agree.
- A3, the inferences. "The look-up stands": yes. "AND and OR stand as readable, and no more than that",
  and the sentence on a probe that sums (603–607): supported by a test the README does not have
  (`work/g26_operands_at_arg2.py`, `work/g27_sum_of_lookups.py`). At the second operand token the first
  operand's value reads 0.88 to 0.94 at layers 6 to 20 and 0.95 to 0.99 from layer 22 on new prefixes. On an unseen pair of lines it reads 0.54 to
  0.68 up to layer 20, 0.78 at layer 22 and 0.86 to 0.91 from layer 24; the second operand's value 0.89 to
  0.94 from layer 22. The gate's value formed from these two look-ups alone, with no probe fitted to a
  gate, is right on an unseen pair in 0.89 to 0.91 of the AND cases and 0.91 to 0.93 of the OR cases at
  layers 24 to 34 (0.82 to 0.88 and 0.79 to 0.85 on the rarer value), which is as good as the gate probes
  (0.86 to 0.89 and 0.86 to 0.90). So the AND and OR readings carry no evidence of a computed gate, and
  the rise at layers 22 to 24 is where the first operand's value becomes readable on an unseen pair at
  that token. "XOR does not stand": yes, see finding 4. The second-level paragraph and the sentence on
  the last prompt token follow from their numbers.
- A4, the figure. Every drawn series and guess line equals the table (top-left guesses 0.73, 0.76, 0.55;
  bottom-left 0.58, 0.64, 0.55; bottom-middle 0.50 and 0.59; the note's 0.74, 0.76, 0.00). See finding 5
  for what is not drawn.
- A5, the two runs. Table `lm_probe_runs` recomputed (finding 7); the function read. The ranges that the
  section quotes from the probe table are the same in both run files (second level, last prompt token,
  0.69 to 0.75). The run arguments differ in `out` and `save_acts` only.

Two-level section (part B), recomputed from the per-prompt logit differences.

- The table by draw, pair of lines and middle word: every part, read, hidden, ± over four groups and the
  three 2D columns. 0.39 ± 0.11 and 0.17 ± 0.16 (24 groups); 1.5 and 0.6 standard errors with the pairs
  as units (0.393 ± 0.260, 0.172 ± 0.285); +0.85 ± 0.08 and +0.72 ± 0.37; +0.52 against +1.19 and +0.52
  against +0.92; −0.03 to +0.05 and −0.02 to +0.05 on the 16 read prompts; +0.048 ± 0.007 and +0.036 ±
  0.006, the same where read and where hidden; by pair +0.041 ± 0.013, +0.049, +0.055 and +0.014 ± 0.012,
  +0.059, +0.035; no sign change with D; the unedited rows 1.34, 1.53, 1.25, 1.16 and 0.99, 1.09, 1.17,
  0.90; accuracy 0.87 and 0.82. The ranges of "The edits themselves do little" follow from the first
  table.
- The fourth-statistic sentence (1262–1270) against `tables.md`: +0.43, +0.43, +0.39, +0.26 against a
  control of −0.01 to +0.25; +0.78 and +0.77 against +0.63; +0.22 and +0.53 inside; `c` −0.09 to +0.15;
  mean 0.38. The margin of the fourth number is 0.01. 0.85 to 0.96, 0.91 to 1.04 and "18 per cent at
  most" follow from the table (D is the longer one in 9 of 12 cells). I did not recompute these from
  activations, which I do not have.
- "Limits" (1710–1714): 32 prompts per draw, 16 where read: right as counts; see finding 1 for the
  reading.

Behaviour paragraphs (part C), `work/g30_behavior.py`: circuits drawn again with the project's sampler in
a loop of my own, answers checked with my own evaluator.

- `_behavior_circuits` draws as `lm_behavior.py` does (same generator, same order of calls, same shapes).
- 16 distinct pairs and 20 prompts of 150 pairs; 8 and 12 of 40; the one wrong depth-1 prompt at +0.125
  each of 6 and 4 times; 19 of 20 and 11 of 12; 130 of 150 and 34 of 40; every accuracy and both-right
  share of 461–482, the shares by form among them (0.65, 0.69, 0.19 to 0.39); −0.06 ± 0.04 and −0.12 ± 0.08 (0.062 ± 0.037: a cost of 0.14 is within two standard
  errors, and so is none); 0.53 and 0.65, +0.12 ± 0.05 on the same 50 pairs; −0.13 ± 0.04 and −0.03 ±
  0.04 on the same 40; −0.22 ± 0.03 on the same 100; −0.06 ± 0.06 and −0.04 ± 0.06 on the same 30; 0.67
  and 0.69. Which comparisons share test circuits is as the README says. With distinct pairs as the units
  the differences are −0.125 ± 0.045, −0.007 ± 0.048 and +0.112 ± 0.053: no statement changes.
- The eight solved examples share no circuit with the four: with seed 7 the four are accepted at the
  third attempt (circuits 9 to 12 of the stream) and the eight at the first.
- README 1766–1769: up to four of the 20 distinct depth-1 prompts differ between repeats, by 0.125 at
  most except in one run (0.188, the Python session with eight examples).

Planted case (part D): finding 9. The stored output has 18 PASS lines.

Records (part E).

- Referee F's report has one error, four overstatements, one inconsistency and twelve notes: 18 findings,
  as "Checks" and `responses.md` say. The correction notes at E2 and E17 are there and say what findings
  17 and 1 of the report say.
- The two statements that rest on referee F's scripts (1893–1899) are in the report as quoted: the same
  five assignments failing under each gate word, no left-out prompt right once the term of all four
  inputs is removed, and the largest rise of a standard error (0.036 and 0.037 to 0.044 and 0.045).
- "Where referee F's report gives the same quantity ... my tables have the referee's values": true for
  the counts of prefixes, the bounds 0.59 to 0.67, 0.91 to 0.94 and 0.89 to 0.91, the parts by word and
  form, the paired excess and the counts of distinct prompts (finding 10 for one rounding).
- "A quarter of the test cases ... had the text prefix of a training case": 0.24, 0.25 and 0.27.
- F1 to F18 describe what the README and the code now say, with the two reservations of findings 1 and 2
  (F4 and F3 repeat the readings discussed there) and of finding 3 (F2 gives no cause, the README does).

Other changed sentences (part F).

- Short answer 45–47 and step 7 (1642–1646) repeat the section's numbers correctly.
- "Files and reproduction": the states take 0.8 GB; the probe line is in `run_all.sh` twice (lines 95 and
  98), the comment at line 97 says where the second run's file was first written, and the stored file's
  `out` argument agrees with that. `run_all.sh` line 101 gives the split script the first run's file to
  check against; the table then compares with both runs.

## Coverage

Not checked, or checked against the table output only:

- Any forward pass. The states of the probe run and all result files are taken as given.
- Probes at tokens whose states are not saved (the variable's name, the newline, the answer tokens): the
  last-prompt-token readings and 1,260 of the 2,286 entries of the two-run table were compared between
  the two run files and not refitted. Whether those fits reach the iteration limit I do not know.
- The two-level states: the fourth statistic, the lengths and cosines of D. Compared with `tables.md`.
- The statements resting on referee F's scripts: compared with referee F's report, not recomputed (the
  one-gate activations are not among my materials).
- `checks.py` was not run as a whole; I reran one function for the 18th case and counted the PASS lines of
  the stored output.
- The figure code was not read line by line; I compared the drawn figure with the tables by eye.
- The clause of README 636–638 that sets the last-prompt-token reading against the tracing: I checked the
  reading, not the tracing.
- `check_readme.py`, the responses to referees A to E, Part 1, and all text that the diff does not touch.
- My two added tests of the probe section (findings 4 and 5, A3) are single analyses on one run of 600
  circuits with one draw of the solved examples, with folds that share training data. I give them as
  support or as qualification, not as results.

What went wrong on my side: one shell command failed on its syntax and was repeated; two of my scripts
stopped with an indexing error in their last print statement, after the output used here had been
written. My session's context was compacted once, so the parts done before that (the structure checks,
the first refit, the recomputation of the two-level table) are reported from my notes and from the files
in `work/`, which I did not rerun afterwards except where a later script reads them. I wrote only inside
`work/` and this file, used no git, and set `PYTHONDONTWRITEBYTECODE=1` throughout; the snapshot holds no
bytecode file and no file newer than the brief.
