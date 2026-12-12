# Responses to the referee reports

Two AI referees reviewed the project while it was being written: referee A the small-model code and Part 1,
referee B the pretrained-model code and Part 2. Their reports are in `referee_A_report.md` and
`referee_B_report.md` as delivered. A third AI referee read the code that was added after those two reports
(`referee_C_report.md`), and a fourth compared the README with the tables and figures
(`referee_D_report.md`). No human has reviewed any of it. Below, each finding is followed by what I did.
"README" means the README of this folder as published; table names are those of `src/report_tables.py`, whose
full output is in `tables.md`.

## Referee A (Part 1)

**1. The second training seed does not show the use-site code for gate variables.** Accepted, and it changed
the headline. The summary now says the use-site code for gate values is what one of three training runs
learned. The section "Other training runs, and what the curriculum asked for" reports all three seeds side by
side (table `tiny_seeds`), with the route test by token class (`tiny_role_routes`) that shows where each run
carries an input's effect: operand tokens that name gates in seed 0, operand tokens that name inputs in seed
1, and those plus the newlines of the gate lines in seed 2. Inputs are held the same way in all three.

**2. The curriculum trained "the value of the named variable at a token that names it", for gates too.**
Accepted. The model section now describes the named queries as they were (any line, gates as often as inputs,
until step 4,400) and says that this is direct supervision of the representation reported. The section on the
other runs gives the named-query accuracies and the output head's reading at operand tokens for each seed
(`tiny_named`). I also trained the control the referee proposed, the seed-0 recipe with named queries on
input lines only (`results/tiny_L8_inq.pt`). It still stores gate values at use sites in part: the tokens that
name gates alone carry 0.35 of an input's effect (0.83 in seed 0, 0.04 to 0.11 in seeds 1 and 2), and a
one-coordinate edit at a use site changes 0.82 of the readers of a depth-1 gate that should change. So the
named queries on gates are not what creates the code; they made the stored value legible to the output head
(0.96 against 0.67). The result is in the same section and in the limits, with the caveat that it is one run.

**3. The depth-4 "exception" at the newline is two outliers among 30 ratios.** Accepted. The exception and
the sentence built on it are gone; the README now says that the cells for deeper gates hold 30 cases or fewer,
that the largest mean comes from two of its 30 cases, and that nothing is drawn from them. The route tests
report the share of answers that change beside the mean ratio.

**4. The per-depth numbers of the class-mean edit rest on 28 and 16 cases.** Accepted. The per-depth numbers
now come from a run five times as large (2,000 circuits, 3,845 edits; `routes_big` files): 0.96, 0.96, 0.90,
0.85, 0.63, 0.51 for operands of depth 0 to 5, with the counts, and the README says the edit weakens with
depth. Item 9 of the procedure uses the same run (0.37 against 0.85 at depth 3; 158 cases).

**5. "0 of 338" cannot be anything else.** Accepted. The sentence is gone. In its place the README says what
the own-line table shows: what a gate's value is computed from sits in one place, the two operand tokens of
its defining line, which both the gate's own answer query and its readers draw on.

**6. Layer 7 of a token that is not an answer query is read by nothing.** Accepted. The model section says
so; edits are described as layers 3 to 6; the probe numbers are those of layer 6 (0.99 to 1.00 at depth 1,
0.91 to 0.97 at depth 2); "332 of 332" is now "332 of 333", read at layer 6; the readoff tables stop at
layer 6. The README also reports the referee's related observation, which I reproduced: the output head at a
gate line's newline gives the gate's value as often as the answer query does.

**7. Denominators.** Accepted. (a) The README says there are 774 edits and that each column of the table is
its own set of gate answers, with the counts in the last row. (b) The token counts in the downstream table
are now those of the layer shown (435, 281, 524, 333, 2253 and 219, 198, 127, 172); `report_tables.py` and
`figures.py` print the layer-6 denominators.

**8. Sentences stronger than the data.** Accepted, all four. (a) "Never went through a phase of storing
values at the end of the defining line" is replaced by what the checkpoints can show, with the statement that
the first one lies inside the named-query period; the comment in `run_all.sh` about the checkpoints is
corrected. (b) "Values cannot be guessed from the circuit's shape" is replaced by the measured floor (a guess
from the gate word is right for 0.64 of the gates), and the accuracy figure draws that floor. (c) The
one-layer sentence now separates gate operands (at most 0.48) from input operands (0.97 and 0.98). (d) "No
single place holds a variable" is narrowed in the summary to what was shown: no single place holds a gate's
value for all of its readers.

**9. What the controls do and do not exclude.** Accepted. The README reports the destroyed-token control
(the token replaced by a random vector of the same norm at layers 3 to 6 flips the reading gate in 0.36 of
the cases where it should, against 0.92), which is the relevant floor for a strong edit.

**10. Labels, recipe, checks, uncertainty.** The labels "depth 4" and "depth 6" in `report_tables.py` now say
"or more"; the row that includes the reading gate says so; the accuracy table prints counts. `run_all.sh`
has `node_edges --n 400`, which is how the stored files of all seeds were made, and writes checkpoints in the
stored format. The docstring of `causal_tiny.py` now says that only the base run is tested. The README quotes
the referee's spread over ten test sets as the uncertainty of the two central numbers, and the Checks section
lists what `checks.py` and `check_readme.py` do not cover.

## Referee B (Part 2)

**F1. Held edits wrote the last layer in the wrong units.** Accepted; this was a bug of mine. `lm.py` took
the last layer's activation from the model's `hidden_states`, which the library returns after the final norm
for the last entry. The cache now comes from forward hooks on the blocks, so every layer, the last included,
is the block's output. Every run with a held edit was made again: the one-gate run
(`lm_operands_coder3b_allcells.json`), the asymmetric gates (`lm_operands_coder3b_asym.json`) and the
depth-2 run (`lm_ans_coder3b_andor.json`). Each stores the edited logit difference of every prompt, reports
the answers that change by cell of the truth table, and includes the held edit with a step of zero, which
changes no answer (largest change of a logit difference: one step of the 16-bit grid, 0.125). `checks.py lm`
gained the checks that would have caught it (a token's own state written back at every layer including the
last; whole-run patching at the last layer; zero-step held edits from the first and from the last layer;
read-back of edits at the last layer; different edits on the rows of one batch) and passes on both 3B models
(`checks_lm_coder3b.txt`, `checks_lm_phi4mini.txt`). What the correction changed in the README: the XOR table
of the old version is gone; the level of the corrected flip rates is similar for the operand directions (0.47
against 0.52 for the first operand of an XOR) and different for the answer's own direction, which now works
better from layer 28 than from layer 0 for AND and OR; the depth-2 pattern "works when it lowers the middle
gate and fails when it raises it" was the artifact the referee described, and the corrected numbers are in
the depth-2 section. Two stored files made before the fix hold unedited geometry only
(`lm_ans_*_andor_geom.json`); the tables leave their last layer out.

**F2. "One axis" and "a count" are not distinguished from one axis per named variable.** Accepted, and it
changed Part 2 more than any other finding. The role-averaged cosines cannot tell the two apart, as the
referee's synthetic test shows. Three additions address it. (i) The effect of each input line's value is now
computed separately for every gate line and compared across gate lines (`line_geometry`, table `lm_lines`):
at layer 8 different lines share 0.09 to 0.23, so there the variables do have directions of their own; the
shared part is about half at layers 16 to 20 and 0.6 to 0.9 from layer 24. (ii) Because all 16 input
assignments occur for every gate line, the state and the logit difference are decomposed exactly into terms
per set of inputs (`lm_anova.py`, table `lm_anova`). (iii) Edits are made along directions taken from the
operand's own line, from the two other lines, and along the part of the own line's direction that the other
lines do not share, and each is compared with the prompt in which the operand is really flipped
(`lm_operands_cf`, `lm_window`). The README's sections on one gate are rewritten around these, state what the
earlier version got wrong, and keep the count check as one sentence about the role-averaged axis. The
sentence "if the model kept x and y on separate axes these two effects would be orthogonal" is gone.

**F3. Cell-geometry estimator.** Fixed before the report, as the referee found. The label that said
"finite-population factor" for every file now distinguishes complete runs (exact cell means, no error bar)
from sampled ones. The leftover point (a), that a cosine below 1 in a complete run is not by itself a sign of
separate axes, is why the README no longer argues from these cosines.

**F4. Ties.** Accepted. A logit difference of exactly 0 now counts one half in accuracy, AUROC and flip rates,
is not a right answer when "both members right" is counted, and is never a test prompt. The behaviour files
that stored no raw values were run again. The README's behaviour numbers are the tie-aware ones (depth 2 with
mixed gates: 0.70, both right 0.42).

**F5. Probe rows are subsets of pooled probes.** Accepted. `lm_probe.py` now also fits one probe per kind of
variable (table column "probe fitted to"), stores the share of the more frequent value for every row, and
separates the first and the second non-final gate. The probe paragraph of the README quotes the per-kind
probes with their base rates.

**F6. "Shuffling the variable names" also changed the solved examples.** Accepted. `lm_behavior.py` has
`--shots_naming random_same`, which keeps the default example circuits and only shuffles their names; the
README quotes that run and says what the older number confounded.

**F7. Tracing: commas, and groups of tokens.** Accepted. The tracing paragraph says "group of tokens", lists
what a group is, and says that the commas of a gate line and the space before a value were not copied.

**F8. Count check.** Accepted. The direction is now the operand's effect in the cells where the answer cannot
change (the same definition as elsewhere), and R² is reported on prompts the regression was not fitted to
beside the fitted half.

**F9. Smaller points.** Random control: in `lm_operands.py` and `lm_ans.py` it is now one direction per
prompt, the same at every layer and token; `lm_inplace.py` was not rerun, and its table and the README say
that its random direction is new at every layer and token. Reused pairs: the tables print the number of
distinct pairs, and the README gives it where pairs are counted; standard errors use `ddof = 1` everywhere.
`run_all.sh` now carries the arguments the stored files were made with and writes `verification/tables.md`.
The "160 to 587" sentence is corrected (192 prompts in the space, 160 used; 587 belongs to the probe run).
Labels: the table of the one-gate edits was rewritten. Asymmetric prompt: the run was
repeated with a draw of the six solved examples in which GT and LT each end one example with the answer 0
and one with the answer 1 (`lm_operands_coder3b_asym_shots11.json`). LT comes out negative in all four cells
with that draw too, so the README no longer says the LT result may be read from the examples; it gives both
draws and says where they agree (the two roles separate at layer 24) and where they do not (whether the roles
end up opposed).

**The `lm` checks.** Accepted; see F1. The tolerances are now one or two grid steps (0.26 to 0.3) for logit
differences and a tenth of the step for read-back, and the checks run at the last layer as well as in the
middle. Still not covered by any check script: the direction estimates, the flip scoring, and the table
code. `checks.py geometry` tests the geometry estimators on synthetic activations with known answers
(`checks_geometry.txt`), including the referee's two cases (one shared axis, one axis per line).
`check_readme.py` still only tests that every decimal in the README occurs in the table output.

## Additions after the two reports that no referee asked for

These were made after referees A and B had reported, so neither of them read the code. Referee C read it
afterwards (next section), and my own checks are named with each item.

**Swap test** (`lm_window.py`, table `lm_window`). The states of the three answer tokens after one layer are
replaced by their states in the prompt where the first operand is really flipped. It needs no direction, so it
does not depend on any choice of estimator. Its two controls are in the table: the prompt's own stored states
written back change no logit difference, and a swap after the last layer gives the flipped prompt's answer
exactly (slope 1.00).

**Partial swaps** (the `term:` edits of `lm_window.py`). The same replacement, restricted to terms of the exact
decomposition: the operand's own term, the term of the operand pair, and the six terms that also contain an
input the gate does not read. On the small test model, reversing all eight terms that contain the operand
gives the flipped prompt's state to within rounding, which is the check that the terms are assigned correctly.

**Exhaustive two-level decomposition and the gate-word test** (`lm_depth2.py`, table `lm_depth2`). All 192
prompts of the two forms that mix an AND and an OR, decomposed exactly over the three inputs, with a test for a
stored middle-gate value that does not depend on a class-mean direction: the part of the pair term that changes
with the middle gate's word, and the projections of the three single-input terms on it. `checks.py geometry`
plants both alternatives in synthetic states (a stored gate value, and a weighted count) and the statistics
return the planted answer in each (`checks_geometry.txt`). This replaced a section that argued from the
cell means of 160 random prompts.

**Second draw of the solved examples** for the two-level decomposition and for the asymmetric gates. Both
are in the README next to the first draw, with the places where the two draws disagree.

**Thread count.** With 16-bit weights the number of threads changes logit differences by one or two steps of
the grid, which changes which prompts are ties and therefore which prompts a seeded draw selects as test
prompts. I found this when a partial-swap run made with three threads had 279 test prompts where the swap run
it was to be compared with, made with two, had 278 (table `lm_threads`). The partial swaps were run again with
two threads, together with the full swaps at the same layers, and the README says which runs used which
count. No answer of a common test prompt has a different sign between the two counts.

## Referee C (code added after the first two reports)

[[TODO referee C]]

## Referee D (README against the tables and figures)

[[TODO referee D]]
