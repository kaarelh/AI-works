# Referee D: errors found in the report, checked against its tables

## What was reviewed, and how

- Reviewed text: `/tmp/claude-0/s/147155282820/scratchpad/refD/README_snapshot.md` (1,224 lines, frozen 07:46 UTC), against
  `/tmp/claude-0/s/147155282820/scratchpad/refD/tables_snapshot.md` and the figures in
  `/tmp/claude-0/s/147155282820/scratchpad/refD/figures/`. Line numbers below are those of the snapshot.
- Where a table does not print a quantity I read the result JSON in `/workspace/AI-works/single-pass-circuits/results/`
  (read-only, one thread) and say so. No model and no project script was run. Nothing in the project was changed.
- Skipped as instructed: every `[[TODO ...]]` and its sentence, "A second model", "What can be read at the gate lines",
  and in "Which model, and how well it does the task" everything about AND/OR alone, shuffled names, eight examples and
  the Python format.
- The working copy moved while I worked. The project's `README.md` was rewritten at 08:31, 08:48 and 08:58 UTC (now
  1,340 lines); `verification/tables.md` was regenerated at 08:31; `results/lm_anova_coder3b_asym*.json`,
  `results/lm_depth2_coder3b*.json` and `results/lm_terms_*` were rewritten between 07:54 and 08:38, after the snapshot.
  For each finding, "Now:" says whether the quoted sentence is still in the 08:58 README (searched at 08:59; the result
  was the same for the 08:48 file). A finding without a "Now:" line has all its quoted sentences still present, except
  finding 33, which says so. I did not referee text that is new since the snapshot.
- Labels. ERROR: the sentence contradicts the table or arithmetic. INCONSISTENCY: two places of the report, or a figure
  and the text, disagree, or a number is attached to a condition other than the one the sentence names.
  OVERSTATEMENT: the wording says more than the numbers do. NOTE: minor, or cannot be checked from the tables, or a
  condition that should be stated.

## Findings, most serious first

### 1. ERROR. The weighted-count account of the two-level failures is wrong as arithmetic

Sections: "Two levels: a weighted count of the inputs" (lines 868–871, 884–885) and "The question and the short answer"
(lines 61–63).

> "OR(AND(a, b), c) is 1 exactly when a + b + 2c is at least 2, and AND(OR(a, b), c) exactly when it is at least 3. The
> model's count gives `c` 1.2 to 1.4 times the weight of `a` or `b`, where the circuits need 2, and the model fails where
> the difference matters"

> "In both forms the model puts `a` and `b` together well above `c` alone (+1.30 against +0.11, +0.23 against −0.22),
> where the circuits need the two to tie."

> Short answer: "Each of these circuits is a threshold of such a count, so the model gets 0.87 of them right, and it
> fails in the cells where its weights are not the ones the circuit needs"

Compared with: table "Pretrained LM: two-level circuits ... (lm_depth2_coder3b.json; ... seed 7)", sub-tables "The logit
difference as an exact sum of one term per non-empty subset of the three inputs" (rows "AND>OR | model: coefficient":
−0.68, −0.72, −0.89; "OR>AND | model: coefficient": −0.56, −0.56, −0.79) and "Mean logit difference by the three inputs in
their roles"; the same table for the second draw (lm_depth2_coder3b_shots8.json); `verification/checks_geometry.txt`
line 13.

What differs:

- The circuits do not need a weight of 2. a + b + w·c is an exact threshold function for OR(AND(a, b), c) for every w > 1
  (any threshold in (1, min(2, w)]) and for AND(OR(a, b), c) for every w > 1 (any threshold in (max(2, w), 1 + w]). In
  each circuit the cells (1, 1, 0) and (0, 0, 1) have the same answer, so the circuit needs them on the same side of the
  threshold. It does not need them to tie.
- The project's own check contradicts the sentence. `planted()` in `src/checks.py` plants
  `ld = (a + b + 1.4c) − (1.2 if the last gate is OR else 2.2)`, and `verification/checks_geometry.txt` line 13 reports
  "accuracy of the planted count 1.00". A weight of 1.4 is inside the README's "1.2 to 1.4".
- With the model's own first-draw coefficients, the single-input terms put all eight cells on the right side if the mean
  logit difference of the form lies in (0.51, 0.85) for OR(AND(a, b), c) and in (−0.79, −0.33) for AND(OR(a, b), c). The
  means of the eight cell means in the table are +0.56 and −0.10. In the first form all eight cell means are on the
  correct side with these weights; (0, 0, 1) is at +0.11 (right on 0.62), a thin margin and not a wrong weight. In the
  second form the offset is too high by at least 0.23, which is exactly where (1, 1, 0) stands (+0.23, right on 0.25).
  What the table shows is a misplaced threshold in one form and a thin margin in the other.
- Second draw: the ratio of `c` to `a` or `b` is 1.06 to 1.10 in the first form (−0.77, −0.80, −0.85) and 1.6 to 1.9 in
  the second (−0.35, −0.30, −0.57). The second form, with a ratio near the "needed" 2, still has (1, 1, 0) right on 0.50
  only. The first form's (0, 0, 1) is at −0.51 because its mean is +0.25 where (0.72, 0.82) is needed.
- What can be said: with w close to 1 the admissible window for the threshold is narrow (w − 1 in units of the count), so
  these two cells are the fragile ones. That is a statement about margin, not about a needed weight.

Now: the short answer reads "its weights and its threshold are not the ones the circuit needs", and the section now
gives the means +0.56 and −0.10. "where the circuits need 2" and "where the circuits need the two to tie" are still
present.

### 2. INCONSISTENCY. Short answer gives the layer-7 probe numbers that the body replaced

Section: "The question and the short answer" (lines 26–27).

> "the value can be read off its last token by a linear probe (0.99 to 1.00 for gates of depth 1 and 2, XOR gates
> included)"

Compared with: table "Small model (tiny_L8): when does a value arrive?", sub-table "Held-out accuracy of a linear probe
for the gate's value at the newline of the gate's own line". Layer 6: depth 1 AND, OR, XOR = 1.00, 0.99, 0.99; depth 2 =
0.91, 0.97, 0.95. Only layer 7 has 0.99, 1.00, 0.99 at depth 2, and the report's Model section and the table's own
footnote say layer 7 of a circuit token is read by nothing. The body (lines 250–252) says "at layer 6 at 0.99 to 1.00
for every gate type at depth 1 and 0.91 to 0.97 at depth 2".

Now: still present.

### 3. INCONSISTENCY (figure against text). `figures/lm_behavior.png` shows other numbers than the text and the table

Section: "Which model, and how well it does the task" (lines 417–424, figure at line 435).

> "it gets 0.98, 0.70 and 0.62 at depths 1, 2 and 3 ... and gets both members of a pair right in 0.96, 0.42 and 0.25 of
> pairs" ... "both members right in 0.65 of pairs for an AND inside an OR, 0.69 for an OR inside an AND, and 0.19 to
> 0.39 for the five forms with an XOR"

Compared with: table "Pretrained LM: behaviour", rows "AND/OR/XOR, sequential names" (0.98/0.96, 0.70/0.42, 0.62/0.25)
and the sub-table by gates (0.65, 0.30, 0.69, 0.19, 0.31, 0.30, 0.39). The text matches the table. The figure does not:

| | text and table | figure |
|---|---|---|
| accuracy, depth 2 / depth 3 | 0.70 / 0.62 | about 0.73 / 0.63 |
| both right, depth 2 / depth 3 | 0.42 / 0.25 | 0.50 / about 0.31 |
| AND inside OR | 0.65 (23 pairs) | 0.74 (n=46) |
| AND inside XOR | 0.30 (20) | 0.50 (n=40) |
| OR inside AND | 0.69 (29) | 0.76 (n=58) |
| OR inside XOR | 0.19 (27) | 0.19 (n=54) |
| XOR inside AND | 0.31 (13) | 0.46 (n=26) |
| XOR inside OR | 0.30 (20) | 0.30 (n=40) |
| XOR inside XOR | 0.39 (18) | 0.50 (n=36) |

Cause: `lm_behavior()` in `src/figures.py` plots the stored fields `acc`, `pair_acc` and `by_signature` of
`results/lm_behavior_coder3b_mixed_n300.json` (0.733, 0.627; 0.5, 0.313; 0.739, 0.5, 0.759, 0.185, 0.462, 0.3, 0.5),
which were computed with a tie counted as the answer 0. `report_tables.py` recomputes with the tie rule. The figure
shows two XOR forms at 0.50 where the text says "0.19 to 0.39". Its "n" is the number of prompts (twice the pairs) under
an axis labelled "share of pairs".

Now: the project's `figures/lm_behavior.png` is byte-identical to the snapshot's.

### 4. INCONSISTENCY (figure against text). `figures/lm_ans.png` in the snapshot is from an earlier run

Section: "Two levels: a weighted count of the inputs" (lines 925–936, figure at line 941).

Text and table "Pretrained LM: the answer tokens (lm_ans_coder3b_andor.json ...)": held from layer 0, middle gate 0.82
(n=40) / 0.00 (n=40); input c 0.77 (59) / 0.00 (21); input a 0.53 (18) / 0.07 (62); the answer 0.84; random 0.06 / 0.09.
At layer 26: 0.85 / 0.00; 0.65 / 0.00; 0.81; random 0.00 / 0.10.

Snapshot figure: held from layer 0, middle gate 0.57 (n=42) / 0.00 (n=38); input c 0.38 (58) / 0.00 (22); input a 0.60
(20) / 0.32 (60); the answer 0.55; random 0.10 / 0.08. At layer 26: 0.83 / 0.00; 0.66 / 0.00; 0.81; random 0.02 / 0.03.
The left panel disagrees with the text by up to 0.39.

Now: the project's `figures/lm_ans.png` was regenerated at 08:02 and shows the numbers of the text.

### 5. INCONSISTENCY. Item 2 of the procedure states a two-level result that holds for one draw only and is not in the body

Section: "A way to test for variables", item 2 (lines 1035–1036).

> "at two levels it has the same sign whether the last gate is an AND (−0.90) or an OR (−0.45), where an AND needs a
> positive one"

Compared with: "Mean logit difference by cell (value of the middle gate, value of c)", column "interaction". First draw
(lm_depth2_coder3b.json): last gate OR −0.45, last gate AND −0.90. Second draw (lm_depth2_coder3b_shots8.json): last
gate OR −0.01, last gate AND +0.23. In the second draw the signs differ and the AND has the positive sign the sentence
says it lacks. The body's two-level section reports neither interaction; the second draw's value is nowhere in the
README.

Now: still present.

### 6. INCONSISTENCY. "0.40 to 0.65" is said of edits that include the GT edits, which reproduce less

Sections: "The question and the short answer" (lines 55–58) and "Limits of this work" (line 1121).

> "For a gate whose operands are not interchangeable ... with the other unrelated. These edits reproduce 0.40 to 0.65 of
> what really flipping the operand does"

> "The edits at the answer tokens reproduce 0.40 to 0.65 of what really flipping an operand does"

Compared with: table "the edit against the prompt with the variable really flipped (lm_operands_coder3b_asym.json; 140
test prompts)", rows "all cells", column "slope": first operand 0.37 (from layer 0), 0.43 (from layer 24); second operand
0.34, 0.38. Second draw (…_asym_shots11.json): 0.53 and 0.26. The GT section itself says "each reproduces 0.34 to 0.43
of the real change, less than for AND and OR". The range 0.40 to 0.65 is that of four rows of the AND/OR/XOR table only.

Now: the short-answer sentence is still present. The Limits sentence now reads "The edits along one direction at the
answer tokens reproduce 0.40 to 0.65"; the range is unchanged.

### 7. INCONSISTENCY. The short answer's "three quarters" is the mixed-gate run; the circuits the model does give three fifths

Section: "The question and the short answer" (lines 41–42).

> "About three quarters of an input's effect on the answer goes from the input's line straight to the answer tokens
> without passing through any gate line."

Compared with: table "Pretrained LM: route split (whole lines, all layers)", column "avoiding gate lines".
lm_paths_coder3b_mixed.json: 0.76 ± 0.05 and 0.73 ± 0.05 (30 pairs each, of which 25 and 19 are forms with XOR; the
AND/OR forms inside this run give 0.52 ± 0.05 on 5 pairs and 0.55 ± 0.08 on 11). lm_paths_coder3b_andor_fine.json: 0.60
± 0.04 and 0.61 ± 0.04 (40 pairs each). The body says "three fifths in the circuits of AND and OR, which are the ones it
mostly gets right". Everything the short answer goes on to say about two levels is about AND/OR circuits.

Now: still present.

### 8. INCONSISTENCY. Part 1 quotes one-layer numbers of a different edit than the one the paragraph defines

Section: "Moving the value at one use site" (lines 164–169).

> "The edit: at one operand token of a gate line, at every layer from layer 3 on, set the coordinate along that layer's
> value direction to the mean coordinate of the other value. ... For an operand that is a gate, an edit at one layer is
> either too early or overwritten (at most 0.48 for a depth-1 operand); for an input one layer is enough (0.97 and 0.98
> at layers 3 and 4)."

Compared with: table "Small model (tiny_L8): edits at one layer only", sub-table "One operand token of a reading gate,
whole vector, one layer": input 0.97, 0.98 at layers 3, 4; depth 1 at most 0.48. These are the whole activation taken
from another run. The one-layer version of the edit the paragraph defines is stored in `results/tiny_L8_edge.json`
(keys `mean|L`, mode "mean" of `intervene_edge` in `src/causal_tiny.py`) and is not printed: input 0.74 (layer 3), 0.91
(layer 4) of 332; depth 1: 0.41, 0.60, 0.65, 0.20 at layers 3 to 6 of 100. For the defined edit "0.97 and 0.98" would be
0.74 and 0.91, and "at most 0.48" would be at most 0.65. Item 11 of "A way to test for variables" uses the same numbers
but says "replacing the activation", which is what they are.

Now: still present.

### 9. OVERSTATEMENT. "No token shows the pattern of a stored value"; the README shows three of six tokens and leaves out the nearest

Section: "Two levels: a weighted count of the inputs" (lines 913–915).

> "No token shows the pattern of a stored value in both draws. The nearest is the end of the middle gate's own line,
> where from layer 28 the operands' terms have 0.37 to 1.12 of the component that a stored value needs"

Compared with: "The states", rows "a's / b's / c's own term along the gate-word part", for all six tokens and both
draws. The README's table has three tokens. Omitted "Token: middle gate's line, second operand" (components of a, b; c;
a stored gate value gives 1, 1; 0):

| | layer 24 | layer 28 | layer 32 | layer 35 |
|---|---|---|---|---|
| first draw | +0.57, +1.00; +0.26 | +0.41, +0.47; +0.15 | +0.16, −0.15; −0.10 | +0.03, −0.52; −0.02 |
| second draw | +0.09, +1.09; +0.16 | +0.25, +0.93; +0.15 | +0.49, +0.79; +0.12 | +0.47, +0.86; +0.47 |

At layer 24 this token is nearer to (1, 1; 0) in the first draw than any layer-24 entry of the README's table (whose
nearest are +0.42, +0.39; +0.09 at the last prompt token and +0.31, +0.35; +0.18 at the end of the line, both first
draw), and `b`'s component is 0.79 to 1.09 at layers 24 to 35 in the second draw. It is
one of the two tokens that the next section edits as the place "where the gate's value can be read". The other omitted
tokens (the token that names `c`; the last gate line's newline) do not show the pattern.

Also: "from layer 28 ... 0.37 to 1.12" holds at layers 28 and 32. At layer 35 the same rows have +0.31, −0.22; +0.36
(first draw) and +0.85, +0.75; −0.26 (second draw). The cosine range later in the same paragraph includes layer 35. The
README gives no noise level for this statistic, so there is no stated criterion for "shows the pattern".

Now: removed. The paragraph and its table were replaced (a table of the length of D and a new "fourth statistic").

### 10. OVERSTATEMENT and INCONSISTENCY. "Up to layer 20 the pair term hardly depends on the gate word at all"

Section: "Two levels: a weighted count of the inputs" (lines 919–921).

> "Up to layer 20 the pair term hardly depends on the gate word at all (its cosine between the AND version and the OR
> version of a prompt is +0.77 to +0.97 at layers 8, 12, 16 and 20 at the three tokens, and +0.53 to +0.89 from layer 24
> on)"

Compared with: "The states", rows "ab term: cosine between AND and OR as middle gate, same lines" and "gate-word part:
length over the ab term".

- The two ranges are the first draw only. Second draw, layers 8 to 20: newline 0.88, 0.89, 0.90, 0.75; token naming the
  middle gate 0.87, 0.88, 0.87, 0.84; last prompt token 0.95, 0.92, 0.94, 0.73. Its minimum is 0.73, outside "+0.77 to
  +0.97". The preceding sentence ("0.16 to 0.37") pools both draws; this one does not say which draw it is.
- The same table gives the size of the dependence. "gate-word part: length over the ab term" is 0.24 to 0.53 at layers 8
  to 16 (three tokens, both draws), and at layer 20 it is 0.68 and 0.71 at the newline and 0.74 at the last prompt token
  in the second draw. A part two thirds to three quarters as long as the term at layer 20 does not fit "hardly depends on
  the gate word at all".
- "Up to layer 20" does not hold below layer 8: at layer 4 the cosine row has +0.34, +0.03, +0.33 (first draw) and the
  length row 1.14, 1.40, 1.16.

Now: the sentence is still present; the cosine ranges are now given for both draws.

### 11. OVERSTATEMENT. GT: "nearly the same direction", "depends little on which variable fills the role"

Section: "A gate whose operands are not interchangeable" (lines 784–790, 811).

> "At layer 28 the value of `var1` as first operand moves the state along nearly the same direction as the value of
> `var3` as first operand (0.65)" ... "each along a direction that depends little on which variable fills the role"

Compared with: table "the answer token's state as a function of the four inputs (lm_anova_coder3b_asym.json ...)",
sub-table "The term of an operand's own value, compared between two gate lines". GT, layers 24 to 32: "same input line,
same slot" 0.90 to 0.91; "another input line, same slot" 0.59 to 0.72. Second draw (…_asym_shots11.json): 0.89 to 0.92
against 0.47 to 0.56. Changing the variable lowers the cosine from about 0.9 to 0.5–0.7 in both draws. 0.65 is a mean
over pairs of different lines, not a value for `var1` and `var3`.

In the same section:

- "by layer 32 the two roles point against each other (−0.21 and −0.31), as 'first minus second' needs". The project's
  planted "difference of the operands" gives −1 on this statistic (`verification/checks_geometry.txt` line 7); −0.21 is
  much nearer to unrelated than to opposed, and the second draw has +0.09.
- "Each passes the two-set test": the rates are 0.36 and 0.26 of the answers that should change (0.37 and 0.32 from
  layer 24), where the really flipped prompt changes 0.75 and 0.65 (README's own table).
- The README's cosine table (lines 767–776) joins two prompts without saying so: the GT rows are from the run with six
  solved examples and five described gates, the AND rows from the run with four examples and three gates
  (lm_anova_coder3b_allcells.json). The same holds for item 8 of "A way to test for variables" ("0.90 for AND and 0.03
  for that gate at layer 28").

Now: all quoted sentences still present.

### 12. INCONSISTENCY. GT: "Up to layer 20" is true from layer 8 only

Section: "A gate whose operands are not interchangeable" (lines 780–781).

> "Up to layer 20 the term belongs to the input line. It is the same vector whichever slot names the line (0.97 to 0.98)
> and a different one for another line (0.22 to 0.51)"

Compared with: the same sub-table, row "GT | another input line, same slot": L4 +0.82, then L8 +0.28, L12 +0.22, L16
+0.46, L20 +0.51. At layer 4 another line's term has cosine 0.82, not "0.22 to 0.51", and "same input line, other slot"
is 0.96 at L4. `figures/lm_roles.png` (snapshot), GT panel, shows the "another input line" curve between about 0.58 and
0.86 at layers 2 to 6. The one-gate section says "From layer 8 to layer 20" for the same statement.

Now: still present.

### 13. ERROR (small). "at most 0.11 up to layer 28"

Section: "A gate whose operands are not interchangeable" (lines 764–765).

> "The rows for OR differ from those for AND by at most 0.06, and those for XOR by at most 0.11 up to layer 28"

Compared with: table (lm_anova_coder3b_allcells.json), same sub-table, L28: "AND | another input line, other slot" +0.75,
"XOR | another input line, other slot" +0.62. The difference is 0.13. (The OR figure is right for the layers the README
shows; at L35, not shown, it is 0.07.)

Now: corrected to "at most 0.13", with "In the layers shown" added.

### 14. OVERSTATEMENT. "share little at layer 8": the 0.09 to 0.23 are means over pairs of lines that range from 0.00 to 0.92

Sections: "One gate: what the answer tokens hold" (lines 561–564); short answer (line 44: "every input has a direction
of its own").

> "Each input's value has a direction of its own in this code, and the four directions overlap. The effect of one input
> line's value and the effect of another's share little at layer 8 (their inner product is 0.09 to 0.23 of the inner
> product of two estimates of the same line's effect ...)"

Compared with: table "the effect of each input line's value at the last prompt token (lm_operands_coder3b_allcells.json
...)". 0.09, 0.23, 0.16 are the rows "another input line, same slot" for AND, OR, XOR at L8, each a mean over six pairs
of lines. The rows "another input line, same slot: smallest and largest of the six pairs of lines" give, at L8, +0.00 to
+0.92 (AND), +0.06 to +0.85 (OR), +0.02 to +0.71 (XOR), and at L12 +0.06 to +0.98, +0.19 to +0.74, +0.15 to +0.73. One
pair of lines shares 0.71 to 0.92 of its effect at layer 8. In `results/lm_operands_coder3b_allcells.json`
(`lines.by_pair_of_lines`) that pair is the second and third input lines. The quoted range is over gate types and hides
the spread over pairs.

Now: still present.

### 15. OVERSTATEMENT. "prompt by prompt" and "a correlation of 0.81 to 0.96 across prompts"

Section: "One gate: which direction the answer is built from" (lines 616, 699–701; figure caption line 668).

> "it reproduces 0.40 to 0.65 of the real shift of the logit difference, with a correlation of 0.81 to 0.96 across
> prompts"

Compared with: table "the edit against the prompt with the variable really flipped (lm_operands_coder3b_allcells.json;
278 test prompts)", column "r". The quoted values are the "all cells" rows, which pool truth-table cells whose real
shifts have opposite signs (AND: +1.85, +3.67, −1.69, −3.77). The edit steps towards the other class mean, so its
direction is set by the operand's value, and for AND, OR and GT the sign of the real shift is set by the operand's value
too. A pooled correlation is then high as soon as the edit moves the output the right way in each cell, whether or not
the edit and the real change agree from prompt to prompt. Within a cell, for the first operand from layer 0: AND +0.35,
+0.51, −0.28, +0.57; OR +0.34, +0.90, +0.72, +0.34; XOR +0.76, +0.63, +0.73, +0.52. For GT (…_asym.json), where the
README's table has "r 0.81": −0.19, +0.04, +0.18, +0.29. For AND, OR and GT most of the pooled correlation is agreement
between cell means, not between prompts. For XOR, where the sign of the real shift depends on the other operand as
well, the within-cell values (0.52 to 0.76) are nearer the pooled 0.85.

Now: still present.

### 16. OVERSTATEMENT. Heading and reading of the gate-line edits

Section: "What the gate lines pass on: one coordinate, added to the answer" (heading line 943; lines 966–972).

> "What the middle gate's line passes on is carried by the one coordinate ... The decomposition of the previous section
> says what stands on it: mostly the operands' own values (at the end of the middle gate's line at layer 24 the terms of
> `a` and `b` hold 0.22 to 0.25 of the variance each and their pair term 0.10 to 0.11)"

Compared with: table "one coordinate at the gate lines (lm_inplace_coder3b_andor.json ...)" and, for the shares, "The
states / Token: middle gate's line, newline", column L24.

- The heading speaks of "the gate lines". The row "last gate, at its line | should change" has whole line +0.53, the two
  readoff tokens +0.22, one coordinate +0.24, class mean +0.29. For the last gate's line the coordinate carries under
  half of what the line passes on. The text discusses the middle gate's line only.
- The quoted shares are shares of the whole state of the newline token, not of the coordinate that was edited. No table
  takes the coordinate apart. At the same token and layer `c`, which the middle gate does not read, holds as much as `a`
  or `b` (AND>OR: a 0.22, b 0.25, c 0.21; OR>AND: 0.22, 0.22, 0.22), and ac and bc hold as much as ab (0.10 to 0.11).

Now: still present.

### 17. OVERSTATEMENT. "The class-mean direction of `c` does as well as the middle gate's"

Section: "Two levels: a weighted count of the inputs" (lines 931–934).

> "The class-mean direction of `c` does as well as the middle gate's (0.65 of 59 and 0.00 of 21 at layer 26; 0.77 and
> 0.00 when held)"

Compared with: table "the answer tokens (lm_ans_coder3b_andor.json ...)", sub-table "One layer, all answer tokens", ×1
rows: at layer 26 the middle gate's direction changes 0.85 of 40 and the direction of `c` 0.65 of 59 (layer 28: 0.86
against 0.75). Held from layer 0: 0.82 against 0.77. At layer 26 it is 20 points lower, on a different set of prompts.

NOTE in the same passage: "the answers that change are those of the cells near zero". In "the push along the middle
gate's direction, by cell of the last gate" the cell AND, middle gate 1, c 0 (−0.56) does not change, and it is nearer
zero than three cells that do (−1.09, +0.96, +1.30). What separates the cells is whether the push points towards zero
and is longer than the distance, not the distance alone.

Now: still present.

### 18. ERROR (minor). "the cells on the wrong side of zero are these"

Section: "Two levels: a weighted count of the inputs" (lines 885–888).

> "The first circuit needs `c` alone on the side of 1 and gets it on 0.62 of the prompts; the second needs `a` and `b`
> together on the side of 0 and gets it on 0.25. The right panel of the figure shows the same thing: the mean logit
> difference of each of the 16 cells lies close to what the three single-input terms give, and the cells on the wrong
> side of zero are these."

Compared with: "Mean logit difference by the three inputs in their roles" and the right panel of
`figures/lm_depth2.png`. By its mean, one cell is on the wrong side: AND(OR(a, b), c) at (1, 1, 0), +0.23 with answer 0.
OR(AND(a, b), c) at (0, 0, 1) is at +0.11 with answer 1, on the right side. In the second draw it is the other way
round: the first form's (0, 0, 1) is at −0.51 (wrong side) and the second form's (1, 1, 0) at −0.32 (right side).

Now: still present.

### 19. ERROR (minor). "at its best from layer 28 (0.86, 0.97, 0.60)"

Section: "One gate: which direction the answer is built from" (lines 731–733).

> "and from layer 28 about half (0.40, 0.19, 0.21), while the edit along the answer's own direction is at its best from
> layer 28 (0.86, 0.97, 0.60)"

Compared with: table "edits at the answer tokens, one-gate circuits (lm_operands_coder3b_allcells.json ...)", sub-tables
"Held from a starting layer to the last layer", rows "the answer". XOR: 0.57 from layer 0, 0.62 from layer 24, 0.60 from
layer 28. For XOR the best is from layer 24.

NOTES on the same paragraph and the one above it:

- "from layer 28 about half (0.40, 0.19, 0.21)": against the from-layer-0 rates (0.67, 0.64, 0.47) these are 0.60, 0.30
  and 0.45 of them.
- Lines 696–697, "carries about half of the operand edit's effect (slope 0.25 to 0.40)": against the shared direction's
  slopes (0.62, 0.65, 0.50) these are 0.40, 0.49 and 0.80.
- Line 674, "both about as often as the average over all lines": own line 0.55, 0.50, 0.36 and unused lines 0.60, 0.51,
  0.39, against 0.67, 0.64, 0.47 for the average over all lines (README's own table).

Now: still present.

### 20. INCONSISTENCY. Item 7 attaches the four-input minimum to the two-input parity

Section: "A way to test for variables", item 7 (line 1068); body at lines 587–590.

> Item 7: "it read the parity of two inputs at 0.92 to 1.00"

Compared with: table (lm_anova_coder3b_allcells.json), sub-table "Reading values off the last prompt token". From layer
8, "probe for the parity of the two operands" is 0.98 to 1.00 at the printed layers (0.96 to 1.00 over all stored
layers) and "probe for the parity of another pair of inputs" 0.97 to 1.00. The 0.92 is the minimum of "probe for the
parity of all four inputs" (0.93 at the printed layers; 0.917 at layer 31 for AND in the JSON). The body has it right:
0.96 to 1.00 for the operand pair, and 0.92 to 1.00 for the other targets.

NOTE on the body: "It reads the parity of two inputs the gate does not use". The row is "another pair of inputs":
`pair_other_ls` in `src/lm_anova.py` pools the five pairs other than the operand pair, four of which contain one
operand. Only one of the five is two inputs the gate does not use.

Now: both still present.

### 21. INCONSISTENCY. Item 6 pairs a depth-1 probe value with a pooled, all-layer replacement

Section: "A way to test for variables", item 6 (lines 1062–1066).

> "Take the candidate tokens' states at one layer from the prompt in which the variable really differs. ... In the small
> model the newline of a gate's line reads at 0.99 and carries 0.17."

Compared with: the newline probe sub-table (0.99 to 1.00 at depth 1, 0.91 to 0.97 at depth 2, layer 6) and "Tokens of a
gate's own line replaced at all layers" (newline: 0.17 over all depths; 0.14, 0.19, 0.17, 0.27 at depths 1 to 4). The
0.17 is a replacement at all layers, where the item describes a swap at one layer; the one-layer newline replacement in
"edits at one layer only" is at most 0.13 (layer 5). The matching pair for depth 1 is 0.99 and 0.14.

Now: still present.

### 22. INCONSISTENCY. "The README no longer argues from these cosines"

Section: "Checks" (line 1213), against "One gate: what the answer tokens hold" (lines 602–603).

> Checks: "The cosine between the effects of the two operands ... The README no longer argues from these cosines."

> Body: "The two operand slots cannot be told apart on it (cosine 0.96 to 1.00 at layers 8 to 28)"

The body sentence is an argument from that cosine (tables "depth-1 circuits, unedited", column "cosine of the two
operands' effects", and "Cosine between the directions used for the edits", row "first and second operand").

Now: both still present.

### 23. OVERSTATEMENT. Short answer: "the place seed 0 hardly uses, and about half of the effect passes there"

Section: "The question and the short answer" (lines 27–32).

> "Seed 2 leaves the value of a first-level gate at the end of the gate's own line, the place seed 0 hardly uses, and
> about half of the effect passes there."

Compared with: table "Small model: the trained models side by side", rows "newlines of gate lines, alone" and "...
frozen" (circuits where the input reaches the last gate only through other gates): seed 0 0.40 ± 0.04 and 0.67 ± 0.04;
seed 2 0.53 ± 0.05 and 0.55 ± 0.06. On the one test that both runs share, "hardly uses" is 0.40 and "about half" is
0.53; the differences are 2.0 and 1.7 standard errors. The body says of seed 0: "The newline route is the minor one. It
is not unused." The "hardly" rests on other tests (0.17 for replacing the newline, 0.23 in all circuits), which the
short answer does not separate from this one.

Now: still present.

### 24. OVERSTATEMENT. Causal wording from single runs in Part 1

Section: "Other training runs, and what the curriculum asked for" (lines 330, 389–391).

> "It pays in accuracy: 0.89 at depth 2, 0.81 at depth 3 and 0.78 at depth 4, against 0.99, 0.97 and 0.93 for seed 0"

> "What the queries did in seed 0 is make the stored value legible to the output head at the operand token"

The numbers match the tables. Both sentences state a cause from a comparison of one run with one run; seeds 1 and 2 had
the same queries and are not legible (0.76 and 0.65). The paragraph's last sentence ("with one run on each side I cannot
say that the queries are the reason") applies to both and contradicts the second.

Now: still present.

### 25. NOTE. Two levels: which term tells the forms apart, and how certain the 0.20 is

Section: "Two levels: a weighted count of the inputs" (lines 861–865).

> "The one whose sign tells the two forms apart is the pair term of `a` and `b` ... In the model it is +0.06 and −0.14.
> The gate word moves it the right way, by 0.20."

- In the README's own circuit rows the signs of ac and bc also differ between the two forms (−0.125 against +0.125).
  The next sentences use this.
- Both gate words differ between the two forms, so the 0.20 is not the effect of one gate word.
- Table row "gate-word part of the pair term": +0.197 ± 0.19 (first draw) and +0.086 ± 0.22 (second draw), standard
  deviations over 12 pairs of groups. The second-draw value is about 1.4 standard errors from zero. The README quotes
  "0.08 of the summed terms" for the second draw without the spread.

### 26. NOTE. Ranges whose ends are not the ends of the printed tables

Correct over all 36 stored layers of `results/lm_anova_coder3b_allcells.json` or
`results/lm_operands_coder3b_allcells.json`, but not what the printed layers give, so they cannot be checked from the
tables:

| README (section, line) | printed layers | all stored layers |
|---|---|---|
| "0.96 to 1.00 ... from layer 8 on" (answer tokens hold, 588) | 0.98 to 1.00 | 0.9635 (OR, L25) to 1.00 |
| "(0.92 to 1.00)" (590) | 0.93 to 1.00 | 0.9167 (AND, L31) to 1.00 |
| "0.70 to 0.78 at layers 8 to 20" (593) | 0.72 to 0.75 | 0.696 (XOR, L11) to 0.784 (XOR, L15) |
| "0.71 to 0.92 ... when the line is an operand" (598) | 0.71 to 0.91 | 0.706 to 0.919 (XOR, L7) |
| "cosine of 0.60 to 0.93" (which direction, 692) | 0.60 to 0.90 | up to 0.929 (XOR, L18) |

Taken from the printed layers, where the stored layers go further:

- "makes no difference at any layer (0.96 to 1.12 on the same scale)" (line 565): stored 0.962 (XOR, L26) to 1.142 (OR,
  L14).
- "pairs of inputs carry another 0.22 to 0.26" at layers 8 to 20 (line 557): stored 0.198 (XOR, L18) to 0.281 (OR,
  L11).

In no printed table:

- "The first operand's value read off it is right for 0.65 to 0.74 of the prompts" (lines 606–607). In the JSON
  (`readoff.x`, last token) this holds for layers 8, 16, 20, 24, 26, 28, 32 (0.651 to 0.745); over all layers it is
  0.640 (L19) to 0.748 (L29). The sentence names no layers.

### 27. NOTE. Numbers that are in no printed table

"Files and reproduction" says "the tables above are excerpts of its output". These in-scope numbers are not in
`tables_snapshot.md`; `check_readme.py` can pass them only because the digits occur elsewhere or through its list of
exceptions. I found them correct in the result files or the referee's report unless marked.

- Part 1: "774 edits"; "332 of 333 readoffs" (table prints 1.00 and the count 333); seed 2 "carries 0.55 of the effect
  at layer 6 and at most 0.04 before layer 4", "at most 0.05 at any layer", "flips 0.33 ... where the line's two operand
  tokens flip 0.59"; referee A's "0.91 to 0.94" and "0.76 to 0.81".
- Part 1, not checkable: "comes from two of its 30 cases" (line 295); the result file stores means only.
- Part 2: "22 and 14 of these pairs are distinct circuits" (line 441); the items of finding 26.
- Checks, not checkable (superseded runs): "0.47 against 0.52", "15 of 15 and 6 of 6", "0 of 6 and 3 of 15".

### 28. NOTE. The tracing numbers are those of one of the two runs

Section: "Most of an input's effect goes straight to the answer tokens" (lines 441–447).

> "(AND/OR circuits, 24 pairs, and 16 more in which the flipped input feeds the middle gate ...) ... (0.98 ... at layer 0,
> 0.89 at layer 12) ... (0.08 at layer 21, 0.48 at layer 24, 0.96 at layer 27)"

Table "causal tracing (single site, single layer)": every quoted number except "0.11" is from lm_trace_coder3b_d2.json
(24 pairs); the figure is that run too. In lm_trace_coder3b_d2_path.json (16 pairs) the answer tokens' row is −0.13,
−0.17, −0.19, −0.13, −0.12 at layers 9 to 21 (copying them moves the output the wrong way) and 0.45, 0.97 at layers 24,
27. "at any layer" means the 12 layers tested (every third).

### 29. NOTE. "the best of seven", "70%", "stays at 1.00"

Sections: short answer (lines 39–40); "Which model, and how well it does the task" (line 427).

- "the best of seven small open models I screened": in the screening table Phi-4-mini is higher at depth 1 (0.98 against
  0.95) and depth 4 (0.70 against 0.68), gemma-2-2b-it at depth 3 (0.65 against 0.63); 0.80 against 0.78 at depth 2 is
  one circuit of 60. No criterion is stated.
- "70% of depth-2 circuits": the highest of the three draws of solved examples in the body (0.70, 0.65, 0.53).
- "depth-1 accuracy stays at 1.00": with the examples used it is 0.98; the other two draws give 1.00.

### 30. NOTE. GT section, smaller points

- Lines 816–817, "The real prompts' last row also shows ... 0.23": 0.23 is in the first of the two real-prompt rows
  (second to last row of the README's table). The last row has 0.14.
- Line 824, "so the failure on LT belongs to the model and not to the examples": this rests on two draws of the
  examples. It removes the one confound named (three examples ending in LT with answer 0), not the examples in general.

### 31. NOTE. Limits

Section: "Limits of this work" (lines 1112–1113; the next thing in the line is a TODO marker).

> "every mechanism experiment used one draw of them"

The body reports second draws for the GT run and for the two-level decomposition.

### 32. NOTE. Files and reproduction

Section: "Files and reproduction" (lines 1172–1175).

> "The runs that are compared prompt by prompt (the one-gate edits, the swap test and the partial swaps; the same three
> for the gate with unequal operands) were made with two threads ...; the two-level decomposition, the second draws of
> the solved examples and the second model's runs were made with three."

- The snapshot's body reports no partial swap, and no swap test or partial swap for the gate with unequal operands. The
  snapshot's tables contain an `lm_terms_coder3b_allcells` table and no such table for the unequal gate
  (`results/lm_terms_coder3b_asym.json` is dated 08:00, after the snapshot).
- The second draws of the behaviour runs (`lm_behavior_coder3b_mixed_shots8.json`, `..._shots9.json`) record 2 threads
  in their arguments, not three. The second draws of the GT run and of the two-level decomposition record 3.
- The thread table numbers (278, 279, 244, 88, 87, 1, 0, 0) match table `lm_threads`.

### 33. NOTE. Checks

Section: "Two levels" (lines 900–901) and "Checks".

> "For a token that holds the circuit's answer the three numbers are 1, 1 and 3. On planted states the statistic returns
> these values (`checks.py geometry`)."

`verification/checks_geometry.txt` (07:26) line 12 tests a planted gate value (1, 1; 0) and line 13 a planted count
(gate-word part zero). No line plants a stored answer; "1, 1 and 3" is arithmetic there, not a tested case. Now:
rewritten; the 08:58 text says the check plants both cases and a third. I did not check that claim.

### 34. NOTE. One-gate sections, smaller points

- Line 617, "64 each for AND and OR": about 180 AND and OR prompts each are answered correctly with a nonzero logit
  difference (accuracy 0.94 of 192); 64 is a random subsample, as the note under table `lm_threads` says. The sentence
  reads as if 64 were all of them.
- Line 538, "on 10 of 16 for `XOR, var3, var1`": the table has accuracy 0.62; in the JSON that line has 9 right and 2
  ties, which the tie rule counts as 10. `XOR, var4, var1` has 10 right.
- Line 573, "From layer 28 the term of the operand pair grows, from 0.09 at layer 28 to 0.10 (AND)": for AND the growth
  from 0.09 to 0.10 is within rounding.

### 35. NOTE. Part 1, smaller points

- Short answer line 20, "Gates further down follow, XOR gates included": the split by gate type exists for the reading
  gate only (0.91 of 1,662). `score_edge` in `src/causal_tiny.py` keys every category by the kind of the reading gate;
  there is no split by the kind of the gate further down.
- Short answer line 33, "from depth 2 on (0.87 to 0.89, against 0.99)": these are the depth-2 values. At depths 3 and 4
  the table has 0.81 and 0.78, 0.78 and 0.77, against 0.97 and 0.93.
- Lines 155–157: the cosines "with the pooled direction" are with a direction that contains each depth's own tokens.
- Line 364, "Until step 4,400 the training of both runs": three runs with named queries on gates are discussed.
- Lines 109–110, "Both numbers are reported throughout, with gates not downstream of `x` as a third set": Part 2 has no
  third set.
- Lines 214–220: the "tokens" column of the later-readoff table is the count at layer 6 (the source table's header says
  "tokens (at layer 6)"; the README's header says "tokens"). The layer-5 column has other denominators: 393, 224, 465,
  320 and 2,118 for the five rows (`results/tiny_L8_edge_readoff.json`, counts under `interv`).
- Seed 2 (lines 352–353): the text gives 0.55 at layer 6 and "at most 0.04 before layer 4"; the stored values at layers
  4 and 5 are 0.22 and 0.28 (`results/tiny_L8_s2_trace.json`, keys `path1|nl|4` and `path1|nl|5`) and are not
  mentioned.

### 36. NOTE. Quantities used without a definition

- Swap table (lines 627–631), "share of the real change of the logit difference": it is the least-squares slope through
  the origin, pooled over the three gates (table "from which layer on the answer tokens hold ...", column "slope, all
  test prompts"). The README defines the slope only later, for the edit table.
- Line 605, "operand steps".
- Line 798, column "r" of the GT edit table.
- Line 267, "the interchange objective".
- Lines 893–902: the stored-value statistic has no stated tolerance (see finding 9).

## Outside the scope, seen in passing

"A second model" was not reviewed. One number pair in it does not match the snapshot table and is still in the 08:58
README: "1.00 at depth 1 and 0.67 at depth 2 with the three gates mixed, both members of a pair right in 0.38 of pairs"
(lines 991–992) against table "Pretrained LM: behaviour", row "second model (Phi-4-mini) ... | 2 | 50 | 0.69 | 0.75 |
0.36".

## Coverage

Counts are approximate numbers of in-scope figures checked against `tables_snapshot.md` (or a result file where
stated). "All matched" means every number is the right row, column and denominator apart from the findings listed.

| section | numbers checked | result |
|---|---|---|
| The question and the short answer | about 45 | every number occurs in the right row; findings 1, 2, 6, 7, 14, 23, 29, 35 are about what the numbers are attached to |
| Task and scoring | 1 | matched (0.641) |
| Part 1: Model; Where a value can be read | about 45 | all matched |
| Part 1: Moving the value at one use site | about 60 | all matched except finding 8 |
| Part 1: The readoffs at later tokens follow; A variable is the set of its use sites | about 45 | all matched (note in 35) |
| Part 1: The variable's own line | about 55 | all matched; "two of its 30 cases" not checkable |
| Part 1: During training | 9 | all matched |
| Part 1: Other training runs | about 90 | all matched; five numbers only in result files (27); findings 23, 24 |
| Part 2: Which model (in-scope parts) | about 70 | all matched; figure does not (finding 3) |
| Part 2: Most of an input's effect goes straight to the answer tokens | about 45 | all matched (notes 27, 28) |
| Part 2: One gate: what the answer is made of | about 45 | all matched (note 34) |
| Part 2: One gate: what the answer tokens hold | about 60 | all matched at the stated layers; findings 14, 20, 26 |
| Part 2: One gate: which direction the answer is built from | about 200 | all matched except finding 19; finding 15 |
| Part 2: A gate whose operands are not interchangeable | about 150 | all matched except finding 13; findings 11, 12, 30 |
| Part 2: Two levels | about 190 | all matched; findings 1, 9, 10, 17, 18, 25; figure `lm_ans.png` (4) |
| Part 2: What the gate lines pass on | about 45 | all matched; finding 16 |
| A way to test for variables | about 45 | numbers matched; findings 5, 20, 21 |
| Limits of this work | about 10 | numbers matched; findings 6, 31 |
| Files and reproduction | about 12 | file list, thread table, 4 cores and 15 GB matched; finding 32 |
| Checks | about 12 | 21 `lm` checks, 13 geometry cases, 0.72 to 1.00 matched; 5 numbers of superseded runs not checkable; findings 22, 33 |

Figures. All 19 figures that in-scope text embeds were opened (8 `tiny_L8_*`; `lm_behavior`, `lm_trace_coder3b_d2`,
`lm_paths`, `lm_anova`, `lm_lines`, `lm_window`, `lm_operands`, `lm_roles`, `lm_depth2`, `lm_ans`, `lm_inplace`). Two do
not show what the text says (`lm_behavior.png`, finding 3; the snapshot's `lm_ans.png`, finding 4). `lm_roles.png`
contradicts "Up to layer 20" (finding 12), and the right panel of `lm_depth2.png` contradicts "the cells on the wrong
side of zero are these" (finding 18). The other 15 agree with the text. The check was by eye, from the plotted values
and annotations.

Not reached, or not possible:

- The skipped sections and sentences, and `lm_probe.png`.
- Whether the tables are right: I compared the report with the tables and, in a few places, with result files. I did not
  rerun any experiment or `report_tables.py`. The screening and behaviour numbers were compared with the tables only.
- Text added to the working README after the snapshot (the partial swaps, the rewritten stored-value paragraph, the new
  short answer). The "Now:" lines are a search for the quoted sentence in the 08:58 file, nothing more.
- The snapshot's tables against the regenerated result files. At least one table has moved since: the GT rows "another
  input line" at L4, L8 and L16 were +0.82, +0.28, +0.46 in the snapshot and are +0.81, +0.27, +0.45 in
  `verification/tables.md` of 08:31. For GT and two-level quantities I therefore used the snapshot tables only.
- `verification/referee_C_report.md` was not read.
