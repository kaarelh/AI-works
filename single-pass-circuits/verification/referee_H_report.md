# Referee H: report on the changes made in answer to referee G

Snapshot: commit 6865c088 (`snapshot/single-pass-circuits/`). Line numbers are those of
`README_snapshot.md` (identical to the snapshot's `README.md`). I loaded no model, ran no forward pass and
downloaded nothing. Everything was recomputed with scripts of my own in `work/` (named below) from the
per-prompt values of the two two-level files, the stored split, iteration and run files, and the saved
states of the probe run. I wrote only in `work/` and this file. Where I relied on the author's code for a
convention I say so under "Coverage". My context was compacted twice during the review, the second time
after this report was drafted. After it I ran the scripts for the two-level numbers, the stored probe
numbers, the numbers by gate line, the converged fit and the two-run counts once more and read the logs
of the refits again, and checked the numbers of the findings against them at four or five decimals
(`work/h16_roundings.py`, `work/h17_roundings2.py`, `work/h18_misc.py`). That pass moved eight of my own
figures by 0.01 (I had rounded them from three-decimal output) and changed no finding.

## What I found

The numbers hold. Every number of the changed passages that can be computed from the stored values came
out as printed: the two-level numbers from the per-prompt logit differences of both draws, all 542 entries
of the three new tables of `lm_depth2_edit` as printed in `verification/tables.md`, the probe numbers from
the split file and from my own refit of the saved states (which gives the stored logistic-regression
accuracy in all 360 entries, and the stored values by fold and by gate line), the iteration counts, and
the counts of the two-run table. The analyses quoted from referee G are quoted correctly and marked as
the referee's, with one exception (finding 4). I made them again with my own code and got the referee's
numbers: the two look-up analyses and the ranking exactly at two decimals, the planted code
approximately (my random directions are not the referee's), and the fit run to convergence with the same
counts (55 of 360 entries, 15 of 1,200 cases at most).

The faults are in what is concluded and in the records: 1 ERROR, 1 INCONSISTENCY, 2 OVERSTATEMENTS,
7 NOTES.

- "Limits", the section's closing paragraph and one phrase say without qualification that the gate's
  word changes the output's interaction in both draws only for the gate on the first two lines. The
  section's own parenthesis, and the paragraph on the two forms, use a difference for the gate on the
  first and third line that has the same sign in both draws at each value of `c` (finding 1).
- The short answer and the closing paragraph conclude "not a value that the last gate reads" from where
  the word's difference lies. The ground they give (it lies where `c` is 0, in a cell where an OR in the
  middle should be hidden) is true of the circuit itself. What the numbers carry is narrower and is in the
  section: an OR in the middle is not read where it should be (finding 2).
- "The control is an upper bound on what a probe gets without the gate's own line" does not hold in the
  left-out-combination test, by the file's own entries by gate line (finding 3).
- "Referee G found the same for every fit" is not what the report says: the referee could not check the
  fits at the tokens whose states are not saved, which are 1,260 of the 2,286 entries of the table that
  paragraph is about and include all 18 large differences (finding 4).

## Findings

### 1. INCONSISTENCY. "Only for the middle gate on the first two input lines", against the section's own numbers by the value of `c`

Location: README 1786–1789 ("Limits": "the gate's word changes the output's interaction in both draws of
the solved examples only for the middle gate on the first two input lines"); 1456–1458 (closing
paragraph: "the output has such a difference in both draws for one middle gate"); 1443 ("the one gate
whose word shows in the output in both draws"); and, unchanged but next to a changed parenthesis,
1235–1237 ("For the other two middle gates the output shows the gate word shifting the threshold and
nothing more that holds in both draws"). Against README 1385–1390 and 1409–1416. The short answer (84–86,
"Averaged over the third input") and 1357–1358 ("taken over both values of `c`") carry the qualification
and are right.

Compared with: `work/h01_d2.py` and `work/h15_halfdiff_by_c.py` (half the difference between the words at
each value of `c`, with the four pairs of groups as the units), `work/h02_cells_edits.py` (edit shifts by
value of `c`).

What differs. Taken over both values of `c` the statement is right: half the difference is −0.05 ± 0.06
and +0.04 ± 0.04 for the first and third line and +0.38 ± 0.07 and −0.24 ± 0.04 for the second and third.
Without that qualification it is contradicted by the section itself. For the gate on the first and third
line:

| | half the difference where `c` is 0 | where `c` is 1 | the first minus the second |
|---|---|---|---|
| first draw | +0.22 ± 0.12 (3 of 4 pairs of groups positive) | −0.31 ± 0.08 (4 of 4 negative) | +0.53 ± 0.17 |
| second draw | +0.31 ± 0.08 (4 of 4) | −0.23 ± 0.06 (4 of 4) | +0.55 ± 0.12 |

The README prints these four halves at 1388–1390 and says that they cancel. That is the step the seventh
referee objected to in finding 1 of that report, taken once more: a mean over `c` of two halves of
opposite sign, each of which holds in both draws, is read as nothing "that both draws show". The section
then relies on this very gate at 1409–1411 and 1415–1416 ("That is shown for the gates on the first two
lines and on the first and third"): with an OR on the first and third line the interaction has OR's sign
where `c` is 0 (−0.41 ± 0.08 and −0.22 ± 0.03, all eight groups negative) and AND's sign where `c` is 1
(+0.22 ± 0.08 and +0.72 ± 0.06). So the gate's word does change the output's interaction for a second
gate in both draws; what is special about the first two lines is that the change does not cancel over
`c`.

Two consequences. (a) "Limits", the closing paragraph and 1443 need the words "taken over both values of
`c`". (b) "so the edit has nothing to move that both draws show, and the test says nothing about them"
(1387–1388) is too strong for the first and third line. By value of `c` there is a difference for the
edit to move there, and the stored shifts can be set against it: where `c` is 0, 2D shifts the logit
difference by −0.01 to +0.08 against +0.22 and +0.31, and where `c` is 1 by −0.02 to +0.08 against −0.31
and −0.23 (both words, both draws, three tokens; standard errors 0.01 to 0.03 over 16 prompts). The
shifts do not change sign with `c` as the difference does, so the test reads the same way for this gate,
on a smaller scale. For the second and third line a difference at one value of `c` exists in one draw at
a time (+0.67 ± 0.02 where `c` is 0 in the first draw, −0.52 ± 0.10 where `c` is 1 in the second); the
shifts there are −0.02 to +0.10 and −0.01 to +0.05. The difference between the two values of `c` is
about the same for all three gates in both draws (+0.98 ± 0.19, +0.53 ± 0.17, +0.59 ± 0.16 and
+1.28 ± 0.27, +0.55 ± 0.12, +0.55 ± 0.23, positive in every pair of groups); these are the numbers of the
earlier version that the seventh referee's finding 2 was about.

### 2. OVERSTATEMENT. "Not a value that the last gate reads", concluded from where the difference lies

Location: README 88–90 (short answer: "Nor does the last gate read that difference as a value. Nearly all
of it is where the third input is 0 ..., which is where the last gate reads an AND in the middle and
should hide an OR"); 1462–1464 (closing paragraph: "the difference that the word makes in the output is
not a value that the last gate reads: nearly all of it lies where `c` is 0, in the one cell where the
model tells the two circuits apart, and with an OR in the middle that is a cell where the last gate
should hide the gate"); 1428 ("nearly all").

Compared with: the table at 1363–1370 (recomputed), the cell means (`work/h02_cells_edits.py`), the
shares by cell (`work/h15_halfdiff_by_c.py`), and the circuit's own values (in units of the answer the
interaction is +1 under AND and 0 under OR where `c` is 0, and 0 and −1 where `c` is 1).

What differs.

(a) The ground is one that the circuit shares. In the circuit half the difference between the words is
the same at both values of `c`, and the half at `c` = 0 lies in exactly that cell (`a` = `b` = 1, `c` =
0) for exactly that reason: there the last gate reads the AND and hides the OR. A model that computed
both circuits would satisfy "with an OR in the middle that is a cell where the last gate should hide the
gate" word for word, and in that model the difference would be a value that the last gate reads. In this
cell the language model has the right sign under both forms in both draws (+1.78 and −0.22; +0.62 and
−1.09), as 1422 says. So that the difference lies there is no evidence about reading. What departs from
the circuit is the other half: where `c` is 1, where the last gate should read an OR and hide an AND,
half the difference is +0.36 ± 0.04 and +0.08 ± 0.06 against +1.34 and +1.36, and the cell `a` = `b` = 0,
`c` = 1 has a positive mean logit difference under both forms. That shows that an OR in the middle is not read where it should
be. About an AND in the middle it shows nothing: the difference is where the last gate reads the AND,
which is the circuit's own pattern. This is the seventh referee's point 2a, and README 1406–1408 states
it; the two summaries drop it. With an AND on the first two lines the mean logit difference has the
right sign in all eight cells in both draws. What the section has against "read as the circuit says"
under that word is the interaction that stays in the margins where the last gate hides the gate
(+0.84 ± 0.03 and +1.16 ± 0.13, README 1397), and a value that is added to the answer without being
gated gives exactly that (1461–1462 says so of what the line passes on). The numbers carry what 1394–1403 says, word by
word: with an OR in the middle the part is missing or reversed where the last gate reads the gate, and
with an AND most of it is still there where the last gate hides it. They do not carry the summary
"the difference ... is not a value that the last gate reads" on the ground given.

(b) "Nearly all of it" is 0.79 of it in the first draw and 0.95 in the second. In the first draw the
part where `c` is 1 (+0.36 ± 0.04, a fifth of the total) is nine standard errors from zero. "Most" is
right for both draws.

(c) "In the one cell". The cell `a` = `b` = 1, `c` = 0 gives 0.74 and 0.63 of the difference where `c` is
0 (2.00 of 2.69 and 1.72 of 2.72, in units of twice the half difference), which is 0.59 and 0.60 of the
whole difference that the word makes. The seventh referee wrote "mostly". In the second draw the other
three cells with `c` = 0 differ between the forms by −0.88 to −0.97 each, and the contrast with them is
the rest.

### 3. OVERSTATEMENT. "The control is an upper bound on what a probe gets without the gate's own line"

Location: README 583–585. The sentence is the author's own (`responses.md`, G5).

Compared with: the entries `by_gate_line` of `results/lm_probe_splits_coder3b_tree.json`, and my own
refit of the six gate probes under the two left-out tests with per-case outcomes (`work/h06_refit.py
part3`, `work/h07_gate_line.py`, `work/h10_byline.py`; it gives the stored accuracy in all 216 entries and
the stored values by gate line).

What differs. The two facts before the "so" are right: 196 of 410, 198 of 395 and 206 of 395 of the
control's test cases are second gate lines in the two left-out tests, and 64 of 64, 66 of 66 and 69 of 69
on new text prefixes. The conclusion needs one more premise, that a probe which knows the operands scores
at least as high as one that does not. That is plausible where the test cases are like the fitted ones.
In a test that leaves something out it need not hold, and in the left-out-combination test the file shows
it failing. At layers 24 to 34, the control on first gate lines (operands unknown) and on second gate
lines (operands given away), with the share of the fit's more frequent value among the same cases in
brackets:

| | unseen pair: first gate lines | second gate lines | unseen combination: first | second |
|---|---|---|---|---|
| AND | 0.66 to 0.67 (0.72) | 0.79 to 0.84 (0.76) | 0.65 to 0.67 (0.72) | 0.69 to 0.76 (0.76) |
| OR | 0.81 to 0.84 (0.81) | 0.78 to 0.81 (0.71) | 0.81 to 0.84 (0.81) | 0.70 to 0.73 (0.71) |
| XOR | 0.34 (0.48) | 0.53 to 0.56 (0.47) | 0.33 to 0.34 (0.00) | 0.25 to 0.28 (0.00) |

On an unseen combination the XOR control is lower where the prompt gives the operands away, and the
probe at the second operand token, which has the operands on every line, reads 0.27 to 0.34 on first
gate lines and 0.16 to 0.21 on second. That is the README's own argument at 630–633: a rule that is linear in the two
values and fits three combinations gives the fourth the wrong value, so on an unseen combination knowing
more about the operands can cost. For the OR the second gate lines gain nothing over the constant guess
there either. A constant guess is also a probe "without the gate's own line", and it gets more than the
control for the AND on an unseen combination (0.74 against 0.68 to 0.71, README 605–607) and for the
XOR on an unseen pair (0.47 against 0.39 to 0.46 at layers 22 to 34). So the control is not an upper
bound in the left-out-combination test, and the sentence should be limited to the tests in which the
numbers support it: on new text prefixes by argument, and on an unseen pair for the AND and the XOR by
the table above. No comparison of the section changes its direction through this. On an unseen
combination the text gives the constant guess next to the control, and what it concludes there rests on
the cases with the gate's rarer value. There the control on first gate lines, which is the one without
the operands, is not above the pooled control that the text quotes (AND: 0.27 to 0.32 against 0.28 to
0.36; OR: 0.37 against 0.35 to 0.37; on second gate lines 0.26 to 0.43 and 0.33 to 0.37;
`work/h19_rarer_byline.py`). For the XOR on an unseen combination the probe is compared with a control
of 0.26 to 0.31 and is further below the first gate lines' 0.33 to 0.34. A smaller point of wording: the
gate's word is on the gate's own line; what the control lacks is the operands' names ("where the line
has not yet named its operands", as 580 has it).

### 4. ERROR (in a quotation; small in consequence). "Referee G found the same for every fit"

Location: README 2008; the same in 1983 ("no fit reaches the limit"). Related: the fixed sentence "So the
fit does not stop at its iteration limit" in `lm_probe_runs` (`src/report_tables.py`, new last
paragraph; `verification/tables.md`), and `responses.md`, G3 ("no fit of the other splits or of the
pooled probes").

Compared with: `verification/referee_G_report.md`, finding 3 and "Coverage"; my count of the two-run
table by token (`work/h14_runs_iters.py`).

What differs. The referee's statement is "false for every fit that can be redone from the saved states:
none of 4,104 reaches the limit", and it goes on: "I could not check the probes at the name, newline and
answer tokens, whose states are not saved; the 18 differences of more than four test cases are there",
and under "Coverage": "Whether those fits reach the iteration limit I do not know." The pooled probes the
referee refitted are those at the gate word and the two operand tokens. The paragraph at 2001–2014 is
about the 2,286 accuracies of the two-run table. By my count 1,260 of them are at tokens whose states are
not saved (name 270, value 36, newline 270, answer tokens 684), and all 18 differences of more than four
test cases are in the probe at the name token (largest 19 of 1,659). For these nobody has an iteration
count: not the referee, and not `--iters_only`, which covers the 126 fits of the 60-to-40 split. So "it
was false" is shown for the 126 fits and for the referee's 4,104, and for the probe with the large
differences the iteration limit has not been excluded as their cause. `responses.md` records the gap
correctly in its last paragraph ("the probes at the tokens whose states are not saved ..., where the 18
large differences between the two runs are"); the README's two sentences do not. No result of the report
depends on it.

### 5. NOTE. On an unseen pair of lines the comparison with the control pools two kinds of case

Location: README 603–605 (AND and OR), 626–627 and 641–646 (XOR and the ranking).

Compared with: my refit by gate line (`work/h10_byline.py`), from the same per-case outcomes that give the
stored pooled values; the ranking is the seventh referee's statistic, which I get as quoted when pooled
(0.61 to 0.65 with six of six folds above one half at every layer; 0.40 to 0.48 at the gate's word).

Once the text says that the control differs by gate line (581–585), the pooled comparisons can be split
the same way. Left-out pair, layers 24 to 34, probe at the second operand token against the control:

| | first gate lines | second gate lines |
|---|---|---|
| AND | 0.89 to 0.93 against 0.66 to 0.67 | 0.83 to 0.86 against 0.79 to 0.84 |
| OR | 0.89 to 0.92 against 0.81 to 0.84 | 0.82 to 0.90 against 0.78 to 0.81 |
| XOR | 0.57 to 0.67 against 0.34 | 0.53 to 0.59 against 0.53 to 0.56 |
| XOR, ranking within the left-out pair (layers 22 to 34) | 0.68 to 0.74 against 0.28 to 0.30 | 0.54 to 0.58 against 0.45 to 0.57 |

On second gate lines the AND and the XOR read hardly better at the second operand token than at the
gate's word, and the XOR's ranking is above one half in three or four of the six folds at both tokens.
The "weak component that is common to the pairs of lines and has XOR's sign" (646–647) is carried by the
first gate lines, where all six folds are above one half at every layer at the operand token and none at
the gate's word. This supports "readable, and no more than that" and does not change a conclusion; the
pooled figures hide it. On new text prefixes the like-for-like comparison holds up: on second gate lines
alone the AND reads 0.91 to 0.93 (74 cases) and the OR 0.94 to 0.96 (72 cases) at the second operand
token, against 0.78 to 0.88 and 0.76 to 0.82 at the gate's word. (One line on an unchanged sentence,
612–613: with the rarer value on an unseen combination the OR reads 0.50 to 0.61 against 0.37 on first
gate lines, 38 cases, and 0.26 to 0.44 against 0.33 to 0.37 on second, 57 cases, so "for an OR only the
unseen pair of lines shows it" is true of the pooled cases; the AND reads 0.57 to 0.62 against 0.27 to
0.32 and 0.43 to 0.47 against 0.26 to 0.43.)

### 6. NOTE. "Over all 24 groups ... −0.09 ± 0.20 and −0.18 ± 0.21" pools two opposite patterns; and what the OR form says for the second and third line

Location: README 1412–1417.

Compared with: `work/h01_d2.py`.

The numbers are right, and "a model that computed the circuit would have it positive in every group" is
true. But the 24-group mean averages the two forms, which is what the sixth referee objected to in the
neighbouring pooled numbers (1401–1403). (The seventh referee's report has the same pooled figures under
"What stands", so the sentence follows that report; the split by form is mine.) With an AND in the middle, reads minus hides is +0.61 ± 0.20 and
+0.61 ± 0.19 (positive in 9 and 10 of 12 groups), the sign the circuit has; with an OR it is
−0.79 ± 0.21 and −0.97 ± 0.20 (positive in 2 and 1 of 12). Within a group reads minus hides is the
interaction where `c` is 0 minus the interaction where `c` is 1 under either form, so these are eight
times the three-input coefficients by form of the section's first table. The pooled number adds nothing
to the sentence before it and reads as if neither form had the circuit's sign.

"For the gate on the second and third lines the OR form says nothing either way" is right about the
contrast (0.09 ± 0.16 and 0.28 ± 0.28). In the first draw that form does say something about hiding: the
part is +0.81 ± 0.08 where the last gate reads the gate and +0.91 ± 0.09 where it should hide it, where
the circuit has none. The second draw has no part there (+0.03 ± 0.12 and +0.31 ± 0.19).

### 7. NOTE. The account by cell: one "wrong" that is half ties, and a ± without its units

Location: README 1421–1425.

Compared with: `work/h02_cells_edits.py`.

(a) "It is positive under both forms, so with an OR in the middle the model is wrong there." In the first
draw the mean with an OR in the middle is +0.16 ± 0.09, and two of the four prompts have a logit
difference of exactly zero, which the README's accuracy counts as half right. The seventh referee's
wording, that no prompt of that cell has a negative logit difference in either draw, is the exact one.
(b) The four ± of this paragraph (0.28, 0.42, 0.12, 0.11) combine the two forms' standard errors as if
the forms were independent samples; the table heading says so, the README sentence names no units. The
table just above takes the same kind of difference over the four pairs of groups, and so taken the four
are 0.17, 0.39, 0.13 and 0.06. No statement changes.

### 8. NOTE. "Better for the last two input lines than for the first two" belongs mostly to the fit

Location: README 594–598.

Compared with: my refit of the look-up by the line left out (`work/h06_refit.py part2`): the default fit
(equal to the stored `fold_acc` in all 72 values), the class-mean direction by fold, and a fit run to
convergence (float64, tolerance 1e-8).

The ranges are right (0.70 to 0.78 and 0.88 to 1.00). The sentence gives them for the logistic
regression only, after saying that the class-mean direction reads better (0.90 to 0.94). By the line left
out the class-mean direction reads 0.87 to 0.90, 0.84 to 0.91, 0.89 to 0.96 and 0.95 to 1.00 at layers 22
to 30, and 0.81, 0.82, 0.82 and 0.83 at layer 32. So the common direction serves the first two lines at
0.84 to 0.91, and most of the gap of 0.70 to 0.78 against 0.88 to 1.00 is the logistic regression's. In
support of 592–594: the alternation for the fourth line (1.00 at layers 8 and 12, 0.49 to 0.52 at layers
6, 10 and 14) is the same in the converged fit, so "the fit finds it at some layers only" is a property
of the fit's optimum and not of where the solver stops.

### 9. NOTE. Records

Location: README 1983–1987 and 2016–2026.

(a) "The notes concern ..." lists six of the seven notes. The one left out is the referee's finding 7
("good to about one test case"), which the paragraph at 2001–2014 does treat. (b) "Each is changed where
it stood" cannot hold for the rounding of halves, where nothing was changed (`responses.md`, G10:
"Accepted as a note"). (c) The paragraph at 2016–2026 is correct for the snapshot and will need the
present report added.

### 10. NOTE, code and figure

Location: `src/report_tables.py`, `lm_probe_runs`, the new last paragraph; `src/figures.py`, `lm_probe`.

(a) "So the fit does not stop at its iteration limit. It stops on the solver's tolerance." is a fixed
string. The counts printed before it are computed, and nothing asserts that they are zero, so the
sentence would print unchanged if a fit reached the limit. The neighbouring claim ("each difference is
one test case") is guarded by an assertion. With the stored file the sentence is true of the 126 fits.
(b) In the top-left panel the dotted guesses (0.73, 0.76, 0.55) are those of the solid lines' test cases
(125, 115, 114). The dashed control has other test cases (64, 66, 69) with guesses 0.75, 0.77 and 0.58.
The text gives both for AND and OR (602–603); the note in the figure does not say whose guess is drawn.

### 11. NOTE. "The gate's word" in the short answer

Location: README 84–86 against 1789–1791.

"Limits" now says that the two forms differ in both gate words at once, so that these prompts cannot
separate what the middle gate's word does from what the last gate's word does. The short answer, the
paragraph at 1355–1358 and the closing paragraph speak of what "the gate's word" changes without it. The
"Suppose" argument is not affected, because it averages over the two forms.

Outside the scope, one line: `src/check_readme.py` cannot fail on a two-decimal number, since every value
from 0.00 to 2.17 occurs somewhere in `tables.md`; the figures quoted from referee G pass it for that
reason and not because a table has them.

## Checked and found right

Two-level numbers (part A), from `ld`, `ld_edit` and `meta` of both files (`work/h01_d2.py`,
`work/h02_cells_edits.py`, `work/h15_halfdiff_by_c.py`). My own gate value, value of `c`, answer and
"reads" flag equal the stored `mid`, `c`, `answer` and `opens` in all 192 prompts of both files; accuracy
0.872 and 0.815 with 7 ties each.

- The table at 1363–1370, all 24 means and standard errors: first draw +1.16 ± 0.24, −1.53 ± 0.13,
  +1.34 ± 0.17, −0.19 ± 0.08; +0.84 ± 0.03, +0.12 ± 0.05, +0.36 ± 0.04, +0.48 ± 0.02; +1.00 ± 0.12,
  −0.70 ± 0.05, +0.85 ± 0.08, +0.15 ± 0.05; second draw +2.03 ± 0.53, −0.69 ± 0.12, +1.36 ± 0.29,
  +0.67 ± 0.25; +1.16 ± 0.13, +1.00 ± 0.18, +0.08 ± 0.06, +1.08 ± 0.14; +1.59 ± 0.31, +0.16 ± 0.14,
  +0.72 ± 0.16, +0.88 ± 0.18. The units are as stated: four groups, and four pairs of groups for the last
  two columns. The earlier ± 0.37 is the parts taken as eight groups (0.367).
- 1375–1392: +0.85 ± 0.08 and +0.72 ± 0.16; +0.15 and +0.88; −0.16 as the mean of +0.69 and −1.00; the 2D
  shifts −0.03 to +0.05 with the AND (+0.02, +0.05, −0.02 and −0.03, +0.02, +0.00) and −0.03 to +0.02 with
  the OR (+0.00, +0.01, −0.03 and −0.02, +0.02, −0.01); where `c` is 0, −0.02 to +0.05 under either word
  (16 prompts per word and draw); −0.05 and +0.04, +0.38 and −0.24; +0.22 and +0.31, −0.31 and −0.23; 1.5
  and 0.6 standard errors with the three pairs of lines as units (0.393 ± 0.260 and 0.172 ± 0.285).
- 1394–1403: +1.16 and +2.03, +0.84 and +1.16, −0.12 and −1.00, +1.53 and +0.69; pooled +0.52 against
  +1.19 and +0.52 against +0.92.
- 1405–1417: 1.66 ± 0.16 and 1.69 ± 0.12; 0.62 ± 0.00 and 0.94 ± 0.08; 0.09 ± 0.16 and 0.28 ± 0.28;
  −0.09 ± 0.20 and −0.18 ± 0.21 over 24 groups (positive in 11 of 24 in both draws).
- 1419–1429: 2.00 ± 0.28 and 1.72 ± 0.42, on the right side of zero under both forms in both draws; 0.59
  ± 0.12 and 0.53 ± 0.11; the ranges 0.44 to 1.16 and 0.78 to 1.28; +1.34 and +1.36 against +0.36 and
  +0.08; in the circuit half the difference is the same at both values of `c`.
- The short answer (0.85 and 0.72; 0.05 at most; 1.34 and 1.36 against 0.36 and 0.08), the parenthesis at
  1231–1235 (the OR's interaction over both values of `c` is +0.16 ± 0.14 in the second draw and −0.70 ±
  0.05 in the first), and "64 prompts per draw" in "Limits".
- `verification/tables.md`, the three new tables of both draws: 542 printed entries rebuilt from my
  numbers and compared as text, none differs (`work/h11_tables_md.py`).

The "Suppose" argument (1372–1375). Under its supposition it is sound. A term k times the gate's value
has the interaction +k under an AND and −k under an OR, so half the difference between the words is the
mean of k over the two forms, provided that what else contributes to the interaction is the same under
both words, which is what "the mean of the two words" stands for; and writing the other value moves the
output by k. The scale matches the edit: D contains half of a stored value's direction (1242–1243), so 2D
writes a whole value, and the row for both values of `c` is to be set against the shift over all 32
prompts of a cell and the row for `c` = 0 against the 16 prompts with `c` = 0, as the text does. One
check the README does not make: if the AND's and the OR's values lay on different directions, 2D would
write half a value. The stored 4D edit at the end of the line covers that; for the gate on the first two
lines it shifts the logit difference by +0.03 ± 0.02 and +0.05 ± 0.02 (first draw, AND and OR) and
−0.04 ± 0.02 and −0.02 ± 0.01 (second draw), against 0.85 and 0.72.

Probe numbers (part A). Labels and splits rebuilt from the saved text prefixes alone (`work/hcommon.py`:
own parser and evaluator; 600 circuits, all with complementary first-level pairs; fold sizes, counts of
new prefixes, guesses and counts by gate line equal the stored file, `work/h04_structure.py`). From the
stored file (`work/h03_probe_json.py`) and from my refit (`work/h06_refit.py`), which gives the stored
logistic-regression accuracy in every entry refitted:

- The control: 196 of 410, 198 of 395 and 206 of 395 second gate lines; 64 of 64, 66 of 66 and 69 of 69
  on new prefixes.
- The look-up: 0.99 to 1.00 from layer 6 (255 cases, guess 0.50); 0.56 to 0.77 and 0.53 to 0.67 at
  layers 6 to 20; the fourth line at 1.00 (0.997) at layers 8 and 12 and 0.52, 0.49, 0.52 at layers 6, 10
  and 14; 0.90 to 0.94 at layers 22 to 30; 0.83 to 0.88 at layers 22 to 34; 0.70 to 0.78 and 0.88 to 1.00
  by the line left out.
- AND and OR: 0.91 to 0.94 and 0.89 to 0.91 (125 and 115 cases, guesses 0.73 and 0.76); the control 0.78
  to 0.88 and 0.76 to 0.82 (64 and 66 cases, all second gate lines, guesses 0.75 and 0.77); unseen pair
  0.86 to 0.89 and 0.86 to 0.90 against 0.73 to 0.75 and 0.79 to 0.81; unseen combination 0.78 to 0.80
  and 0.73 to 0.78 against 0.68 to 0.71 and 0.76 to 0.78, constant guess 0.74 and 0.76; the rarer value
  0.51 to 0.55 (107 cases; 0.28 to 0.36; 0.00 to 0.13) and 0.36 to 0.51 (95 cases; 0.35 to 0.37).
- XOR: 0.59 to 0.67 on the 114 new cases (guess 0.55); 0.55 to 0.62 on an unseen pair (395 cases; 0.46
  to 0.54 at layers 0 to 20; 0.33 to 0.46 at the gate's word over all layers, 0.39 to 0.46 at layers 22
  to 34); 0.23 to 0.27 against 0.26 to 0.31 on an unseen combination; the constant guess of that test
  0.00; six folds above one half at layers 26 to 32 (5, 4 and 5 at layers 22, 24 and 34).
- The figure: the first panel has the dashed control lines; the dotted levels are 0.73, 0.76, 0.55 (left),
  0.74, 0.76, 0.47 (middle) and 0.74, 0.76, 0.00 (right), as the code and the note say. I compared the
  stored image with the stored numbers and did not draw it again.

Iteration counts and the two runs (`work/h14_runs_iters.py`, `work/h06_refit.py part1`). The file has 126
fits, limit 300, largest count 200 (the look-up at layer 4), none at the limit, none warned, and all 126
give the split file's count of right test cases. My own refit of the 126 gives the same iteration count
and the same count of right cases in every one, and no convergence warning. The two-run table: 2,286
entries; class-mean readoff, number of cases and guess equal in all; the logistic regression differs in
176, by one test case in 136, by two to four in 22 (9 at the name token, 5 at the newline, 3 and 2 at the
first operand, 2 at the second, 1 at the answer tokens), by more in 18, all in the probe at the name
token, largest 19. Of the 126 entries of the 60-to-40 split the split file differs from the second run
in 5 and from the first in 2, by one test case each. The ranges that the probe section quotes from the
probe table are the same in both run files (2013–2014; `work/h20_table_ranges.py`): 0.85 to 0.87 and 0.85 to 0.86; 0.74 to 0.83 and
0.76 to 0.87, with 0.87 at layer 2; 0.41 to 0.57; at most 0.61; the earlier 0.69 to 0.75; and the first
and fourth input at the last prompt token (0.996 and 1.00 at layer 2).

Quotations of referee G (part D). Each is in the report as quoted and is marked as the referee's (617–621,
635–637, 642–652, 1378–1382, 1429–1432, 1880–1883, 1989–1999, 2008–2012), with the one exception of
finding 4. I made the four analyses of the saved states again (`work/h08_more.py`, `work/h09_planted.py`,
`work/h10_byline.py`):

- AND and OR formed from two look-up probes at the second operand token on an unseen pair, layers 24 to
  34: 0.890 to 0.912 and 0.911 to 0.934 (quoted 0.89 to 0.91 and 0.91 to 0.93).
- The XOR formed from the two look-ups: 0.737 to 0.765 at layers 22 to 26 and 0.825 to 0.853 at layers
  28 to 32 (quoted 0.74 to 0.76 and 0.83 to 0.85), where the fitted probe gets 0.55 to 0.62.
- The ranking within a left-out pair: 0.606 to 0.652 at layers 22 to 34, six of six folds above one half
  at each of the seven layers; 0.396 to 0.480 at the gate's word (quoted 0.61 to 0.65 and 0.40 to 0.48).
- The planted XOR code, with three random directions of my own at layers 24 and 28: 0.99 to 1.00 at four
  standard deviations, 0.66 to 1.00 at two, 0.37 to 0.64 at one (quoted 0.96 to 1.00, 0.63 to 0.98, 0.34
  to 0.58); without a planted code the test gives the stored 0.25 and 0.24.
- The fit run to convergence (float64, tolerance 1e-8; `work/h12_conv_all.py`,
  `work/h13_conv_summary.py`, `work/h08_more.py`): 55 of the 360 entries change, the largest by 15 of
  1,200 cases (the look-up with a named line left out at layer 30; 12 at layer 26) and by 3 at most
  outside that probe. These are the referee's counts. Every range that the probe section quotes moves by
  0.01 at most, and that includes the ranges added after the referee's report: the control on new text
  prefixes does not move (0.78 to 0.88 and 0.76 to 0.82), and by the line left out 0.70 to 0.78 becomes
  0.70 to 0.79 while 0.88 to 1.00 stays.
- "No fit reaches the limit" for the probes of the split file: in my refit of all of them (3,438 fits
  with the default settings) the largest iteration count is 247, which is the referee's figure, and 196
  in the two left-out tests. Finding 4 concerns the fits that neither of us could make.

Inferences (part B) that I attacked and that stand: the scale of the edit test (above); "the first two
lines are the only pair" in its qualified form; what the form with an AND in the middle cannot tell apart
(1405–1408); the account by cell as a description (1419–1427); "the test does not exclude a weak code"
(a planted code with the classes one standard deviation apart raises the test from 0.25 to 0.34 or more
in the referee's runs and to 0.37 or more in mine, so a common code of that strength is excluded and a
weaker one is not); "all six folds ... once in 64 times ... the figure
is rough"; the three sentences of "Limits" other than the "only" of finding 1.

Consistency (part C). Nothing left in the README says what the seventh referee objected to. I searched
the whole file for "only the AND", "only an AND", "comes from the AND", "AND side", "depends on the value
of `c`", "follows the value of `c`", "whatever the word", "iteration limit", "about one test case",
"below one half by construction", "which line is named", "serves all four lines", "32 prompts per draw"
and "six AI referees"; the hits are the passages that report the earlier versions (1379–1382, 1429–1432,
1976–1983, 2006). The short answer, the section and "Checks" agree with one another; "Limits", the
closing paragraph and 1443 differ from them as finding 1 says. Step 7 of "A way to test for variables"
agrees with the probe section.

Records (part E). `responses.md`, G1 to G10, describe what the diff shows, with the reservation of finding
4 for G3 ("no fit ... of the pooled probes" holds for the pooled probes that the referee could refit). The
remark on the rounding of halves that G10 points to is at 1986. The figure of G2 that the README leaves
out is right (+0.79 ± 0.46 and +0.97 ± 0.41 with the three pairs of lines as units). The counts of the seventh report (one
inconsistency, one overstatement, one small error, seven notes), its commit and its list of what was not
covered are as that report has them. "Where referee G's report gives the same quantity ... my tables have
the referee's values" holds for all six quantities named. `verification/README.md` lists the seventh
report.

Code (part F). The three new tables of `lm_depth2_edit` compute what their headings say (read line by
line, and all printed entries recomputed): the interaction with AND's sign under both words; the
standard errors over the four groups of a cell and, for the last two columns, over the four pairs of
groups with the same lines and slot; `c` = 0 minus `c` = 1 and reads minus hides within group; the 2D
shifts over the 16 prompts of a cell with `c` = 0; the cells with the standard error "that the two give
together". The circuit's values named in the headings are right. `--iters_only` fits the same rows with
the same call as the 60-to-40 split, in one process, and records the count that `readoffs` now exposes;
it tests for the warning by its category. The docstring's new sentence is right (0 for an XOR, 0.74 and
0.76 for an AND and an OR). The figure code draws what the note says and asserts that the guess of a
left-out test is one number per kind.

## Coverage

Not checked, or checked against stored output only:

- Any forward pass. The per-prompt values of the two-level files, the states of the probe run and all
  result files are taken as given.
- The states of the two-level runs, which are not among my materials: D, its lengths and cosines, the
  fourth statistic, and that 2D is what the edit wrote. The definition of D and of the edit are taken
  from the README (1239–1244, 1303–1313).
- Probes at tokens whose states are not saved (name, value, newline, answer tokens): compared between
  the two run files only.
- I did not run the author's table code, `checks.py`, `check_readme.py` or `lm_probe_splits.py`. I
  compared `verification/tables.md` with my numbers and refitted with my own code.
- The planted code was made with my own random directions, not the referee's, so its ranges agree only
  approximately. The referee's scripts are not among my materials; where my versions of the referee's
  analyses agree at two decimals I take the definitions to be the same.
- `responses.md` outside the section "Referee G" (I read the three notes added to F2, F3 and F4), the
  reports of referees A to F, and every part of the README outside the changed passages except where a
  changed sentence refers to it (the tables at 1315–1328 and 1340–1353, the paragraph at 1239–1313).
- The figure was compared with the stored numbers by eye, not redrawn.

Where I relied on the author's code or text for a convention: the field names of the result files and the
sign of the edit shift (from the brief); which rows each probe uses, how the four splits are formed and
what "prior" means (read in `src/lm_probe_splits.py`); the settings of the fit (states standardised by
the training fold in float32, `LogisticRegression(C=0.1, max_iter=300)`, and the class-mean readoff;
read in `src/lm_probe.py`); which entries of the two run files correspond to the seven probes of the
split file (read in `lm_probe_runs`). Everything else, including the gate values, the "reads" flag, the
labels of the probe run and the folds, is my own code.
