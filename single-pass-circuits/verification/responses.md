# Responses to the referee reports

Two AI referees reviewed the project while it was being written: referee A the small-model code and Part
1, referee B the pretrained-model code and Part 2. Their reports are in `referee_A_report.md` and
`referee_B_report.md` as delivered. A third AI referee read the code that was added after those two
reports (`referee_C_report.md`), a fourth compared the README with the tables and figures
(`referee_D_report.md`), a fifth read the two-level edit test and the text changed after the fourth
report (`referee_E_report.md`), a sixth read the text changed after the fifth report, the probe section
and the behaviour paragraphs (`referee_F_report.md`), a seventh read only what had changed after the
sixth report (`referee_G_report.md`), and an eighth only what had changed after the seventh
(`referee_H_report.md`). Part 3, the larger models, was written later. A ninth referee read it before its
last sections existed (`referee_I_report.md`), a tenth read the sections written after that
(`referee_J_report.md`), an eleventh the text of Part 3 that was still unread (`referee_K_report.md`), a
twelfth the runs of Part 3 that no referee had read (`referee_L_report.md`), and a thirteenth what had
changed after the twelfth report (`referee_M_report.md`). Part 4 was written after that. A fourteenth
referee read the first draft of its saved-state half (`referee_N_report.md`), a fifteenth the write-ins
and the code of the chat runs (`referee_O_report.md`), a sixteenth the saved-state half as rewritten
after the fourteenth report (`referee_P_report.md`), a seventeenth the section on the chat runs
(`referee_Q_report.md`), an eighteenth the two sections on the write-ins as rewritten after the fifteenth
report (`referee_R_report.md`), a nineteenth the section on the chat runs as rewritten after the
seventeenth report, with the section on the notices (`referee_S_report.md`), a twentieth those two
sections as rewritten after the nineteenth report, with the script behind one of their paragraphs and the
write-ins at both gate lines (`referee_T_report.md`), and a twenty-first drafts of the summary of Part 4
against the two halves that it summarises (`referee_U_report.md`). No human has reviewed any of it.
Below, each finding is followed by what I did. "README" means the README of this folder as published;
table names are those of `src/report_tables.py`, whose full output is in `tables.md`.

The sections of Part 4 were moved from the README to `PART4.md` after the last of these responses was
written, because the README had passed the size up to which GitHub displays a file. The summary of Part 4
stayed in the README. Where a report or a response to referees N to U says "the README" of a section of
Part 4, the text is now in `PART4.md`; the sections' headings are one level higher there and nothing else
was changed in the move.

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
cell means of 160 random prompts. Referee C then showed that the projections can be read as I read them
only under two conditions that the model's states do not meet (C1 below); the README's paragraph was
replaced again.

**Second draw of the solved examples** for the two-level decomposition and for the asymmetric gates. Both
are in the README next to the first draw, with the places where the two draws disagree.

**Thread count.** With 16-bit weights the number of threads changes logit differences by one or two steps of
the grid, which changes which prompts are ties and therefore which prompts a seeded draw selects as test
prompts. I found this when a partial-swap run made with three threads had 279 test prompts where the swap run
it was to be compared with, made with two, had 278 (table `lm_threads`). The partial swaps were run again with
two threads, together with the full swaps at the same layers, and the README says which runs used which
count. No answer of a common test prompt has a different sign between the two counts.

## Referee C (code added after the first two reports)

Referee C read the code of the additions above, recomputed their numbers from the saved activations and from
the per-prompt values in the result files, and found no error in the code. The report has two findings
about what the README read into correct numbers (C1, C2), two numbers to correct (C3, C4), one finding
about the checks (C5) and four notes.

**C1. The two-level gate-word statistic cannot tell whether a token holds the middle gate's value.**
Accepted. The values 1, 1, 0 follow from a stored value only if what the inputs contribute themselves is
orthogonal to D and if nothing else in the pair term depends on the gate word. The README stated neither
condition, and the model's states meet neither. Four things were done.

(i) `lm_depth2.py` now also computes what the referee asked to see next to the statistic: the components as
a ratio of sums over the pairs of groups as well as a mean of ratios; the same statistic with the gate-word
part of the ac term and of the bc term in D's place; the length of those two differences over D's; the
cosine of D between middle gates on different input lines and on the same two lines in the other order; and
the number of distinct pairs at each token (6 before the last gate's line). Both result files were analysed
again from the saved activations, and every value stored before is unchanged.

(ii) The README paragraph and its table were replaced. The claim now rests on three facts that need no
assumption: D is 0.16 to 0.37 as long as the summed terms of `a`; the same difference for the pairs ac and
bc, which the gate does not compute, is 0.85 to 1.09 as long as D; and D for middle gates on different
input lines has a cosine of +0.07 to +0.32. The projection statistic is given as a ratio of sums, with its
assumption and with the substitutes as its scale, and the text says that the first draw shows nothing and
that the second leaves room for a partial code at the end of the middle gate's own line. The row labels of
table `lm_depth2` state the two conditions.

(iii) The test the referee named as the one that decides was made (`lm_depth2_edit.py`, table
`lm_depth2_edit`, both draws of the solved examples). A token is held at every layer at its unedited state
plus or minus 2D, with the sign that writes the gate's other value, and prompts in which the last gate
reads the middle gate are compared with prompts in which it hides it. At the end of the middle gate's
line, at the line's two tokens, and at the token that names the gate in the last gate's line, the logit
difference changes by at most 0.05, where really changing the gate through `a` changes it by 1.2 to 1.5; a
random direction of the same length does as much, and reading and hiding prompts do not differ. The
controls show that the end of the middle gate's line passes almost nothing on whatever it holds (its whole
state from the prompt with `a` flipped moves the answer by 0.03 to 0.09), and that the class-mean
difference of the gate's value at the line's two tokens moves it by 0.20 to 0.28, equally in reading and in
hiding prompts. So the README now says that nothing at these tokens passes the test for a variable, and
that a small code that nothing reads is not excluded. In each run the unedited logit differences equal the
stored ones (0 of 192 differ) and the edit with no shift changes none.

(iv) `checks.py geometry` now plants the stored answer (1, 1, 3) and the referee's case in which the
inputs' contributions overlap with the gate's direction (1.80, 1.80, 1.12), and checks the shifts of the
edit script on a planted stored value (2D is exactly what changing the stored value adds).

The sentence of the short answer was "No token holds the middle gate's value the way the small model's use
sites do." It now names what it rests on: the part of a token's state that could be that value is short and
is not one direction, and moving a token along it changes no answer.

**C2. "What the edits miss is the pair term" compared two different interventions, and the XOR numbers
contradict it.** Accepted. The old text set an edit held at every layer from 0 to the last against a swap
made after layer 28 alone, and it said that a direction for one variable can move only the part of the
answer that depends on that variable alone. Three things were added.

(i) The one-direction edits made once after layers 24, 26 and 28, with the later layers left to run
(`lm_addonce_coder3b_allcells.json`: the role's direction, the direction of the operand's own line and
that of the two lines the gate does not read). This is like for like with the swaps in parts. The run has
the same test prompts and the same unedited logit differences as the held-edit run.

(ii) The swaps in parts after the last layer (`lm_terms35_coder3b_allcells.json`). The referee asked for the
own term held at every layer from 24 to the last. Because a held swap writes the whole state of the answer
tokens at every layer, it leaves the last answer token after the last layer in exactly the unedited state
with that term reversed, whatever the starting layer, so it is the swap of that term after the last layer,
and that is the run I made.

(iii) The real change of the logit difference taken apart in the same three groups of terms (table
`lm_output_terms`). It needs no run, only the stored logit differences of the 16 prompts of a gate line. It
agrees with (ii) to within 0.02, which checks the two against each other: one is computed from logit
differences alone, the other by writing states into the model.

The README subsection is now "The state taken apart, and what an edit along one direction reaches", with
one table for all of these, and the short answer, the paragraph on GT, step 4 of the procedure and the
limits were rewritten from it. What it says now: at the output 0.85 (AND) and 0.68 (OR) of the real change
depends on the operand's value alone, which is the most that an edit can reproduce if its effect does not
depend on the other inputs, and the held edit along the role's direction reproduces 0.62 and 0.65. Added
once, the direction reproduces most of what the own term carries after layer 24 and about half of it after
layer 28, so part of what the edit misses is in the own term, as the referee said. For XOR 0.06 of the real
change depends on the operand alone and the held edit reproduces 0.50, so the layers after the edit combine
the edited coordinate with the other operand. The sentences "a direction for one variable can move the first
part only" and "the rest is in the pair term" are gone.

**C3. The GT decomposition was from an earlier run than the saved activations.** Fixed. `lm_anova.py` was
run again on the current activations (`lm_anova_coder3b_asym.json`), and the README now has 0.36 for the
second operand, "a quarter" for the sets with an unused input (0.255), and the five corrected cells of the
role table; `figures/lm_roles.png` was redrawn. `run_all.sh` runs the decomposition after the run that
saves the activations, so a rerun gives these digits.

**C4. "Those for XOR by at most 0.11 up to layer 28".** Fixed: 0.13, as the referee computed. The sentence
now begins "In the layers shown", because at layer 35, which the table does not show, the rows for OR
differ from those for AND by 0.07.

**C5. `checks.py geometry` did not plant the cases the README cited it for, and the newest code has no
check.** Accepted, and addressed in part. The check now plants the stored answer (1, 1, 3) and a stored
gate value whose direction overlaps with what the inputs contribute themselves (1.80, 1.80, 1.12, the
referee's case), and the README cites it for both and for the conclusion that the statistic can mislead in
either direction. Not addressed: there is still no check script for the class-mean directions, the choice
of gate lines for the own-line and unread-line directions, `lm_anova.py`, the sorting of the terms in
`term_shift`, the scoring of flips and slopes, or `report_tables.py`. They rest on the referee's
recomputation. The README's Checks section now says so, and names what the runs test themselves.

**C6 (note). The gate word's move of the pair term in the output is not distinguishable from zero in the
second draw.** Written into the README: for both draws, in how many of the 12 pairs of groups each move has
the circuit's sign, and the mean move of the pair term over its standard error (3.4 and 1.3). The table
`lm_depth2` prints these.

**C7 (note). Two ranges were the first draw's only.** The README gives both draws' ranges.

**C8 (note). The gloss on the edit along the unread lines' direction was looser than the edit.** Reworded
to what the edit is: a push along the direction that the two unread lines have where they are operands,
made in the sense that would flip the first operand.

**C9 (note).** No change; on the 3B model the control that writes a prompt's own states back has slope
0.000.

**What the referee could not check.** The second model's results, the figures, and the passages then
marked as unfinished were outside the review; referee D compared the README with the tables and figures
afterwards. The edit script of C1 (iii), the output-level decomposition of C2 (iii) and the table functions
`lm_depth2_edit`, `lm_likeforlike` and `lm_output_terms` were written after the report. Referee E read them and
recomputed their output (see below).

## Referee D (README against the tables and figures)

Referee D compared a frozen copy of the README (07:46 UTC on 12 December) with the table output and the
figures, sentence by sentence, and read the result files where a table did not print a quantity. The report
has 36 findings: one error of substance (D1), three small errors (D13, D18, D19), eleven inconsistencies
between two places of the report or between a figure and the text, nine overstatements, and twelve notes.
Line numbers in the report are those of the frozen copy. Some passages had changed by the time the report
arrived, and the report says so under "Now:".

**D1 (error). The account of the two-level failures was wrong as arithmetic.** Accepted; the error was
mine. "Where the circuits need 2" and "need the two to tie" were false: a + b + w·c is a threshold function
of both circuits for every w above 1. The section now says what the arithmetic gives. Any w above 1 will
do, the window in which the threshold may lie is w − 1 wide, and with the model's own single-input terms as
weights the first form's mean logit difference must lie between +0.52 and +0.85 and the second's between
−0.79 and −0.32. The model's means are +0.56 and −0.10, so the first form is just inside its window and the
second is outside by 0.23, which is where its one wrong cell stands. The second draw is described the same
way (first form: window +0.72 to +0.82, mean +0.25; second form: mean −0.10, inside −0.52 to −0.08). Table
`lm_depth2` now computes the windows ("A weighted count as a threshold"), so these numbers are not derived
by hand. The short answer says that the model fails "in the cells nearest the threshold, where the
threshold is misplaced or the margin is thin".

**D2. The short answer gave the probe's layer-7 numbers.** Corrected to the layer-6 values of the body
(0.99 to 1.00 at depth 1, 0.91 to 0.97 at depth 2).

**D3. `figures/lm_behavior.png` was drawn without the tie rule.** `figures.py lm_behavior` now computes the
rates from the raw logit differences with the same function as the table and labels the bars with the
number of pairs. The redrawn figure shows 0.98, 0.70, 0.62 and 0.96, 0.42, 0.25 by depth and 0.65, 0.30,
0.69, 0.19, 0.31, 0.30, 0.39 by form, as the text and the table do.

**D4. `figures/lm_ans.png` in the frozen copy was from the run before the last-layer fix.** It had been
redrawn from the corrected run before the report arrived. All figures were redrawn from the final result
files at the end (`figures.py all`).

**D5. Item 2 of the procedure stated an interaction that holds for one draw of the examples.** Rewritten
with both draws (last AND −0.90 and +0.23; last OR −0.45 and −0.01) next to the one-gate interactions, and
the share of the variance in single inputs is given over both draws (0.92 to 0.96).

**D6. "0.40 to 0.65" was said of edits that include those on the gate with unequal operands.** The short
answer and the Limits now give both ranges: 0.40 to 0.65 for AND, OR and XOR, and 0.26 to 0.53 for the gate
with unequal operands over its two draws.

**D7. "Three quarters" in the short answer was the mixed-gate run.** The short answer now gives both
numbers: about three quarters with the three gates mixed, three fifths in circuits of AND and OR alone.

**D8. Part 1 quoted one-layer numbers of a different edit than the one it defined.** The paragraph now
gives the numbers of the edit it defines (one coordinate at one layer: at most 0.65 for a depth-1 operand,
0.74 and 0.91 for an input at layers 3 and 4) and names the other (the whole activation: 0.48, 0.97, 0.98).
Table `tiny_single_layer` prints both.

**D9. "No token shows the pattern of a stored value", with three of six tokens shown.** The paragraph that
the finding quotes had been replaced after referee C's first finding. The new text now also reports the
token the referee names, the gate's second operand, with the control that gives the statistic a scale. In
the second draw that token comes nearest to the pattern of a stored value (+0.22, +0.78; +0.13 and +0.53,
+0.77; +0.15 at layers 28 and 32, where the control reaches +0.63), and the text says that the second draw
leaves room for a partial code on the gate's own line. The edit test moves that token together with the
end of the line, and the answer does not follow (+0.04 to +0.05 in all four columns).

**D10. "Up to layer 20 the pair term hardly depends on the gate word at all."** Rewritten from the two
table rows the referee names, for both draws, without layer 4 and without layer 20 in the claim. At layers
8 to 16 the cosine between the two versions of the term is +0.86 to +0.97 and the gate-word part is 0.24 to
0.53 as long as the term; at layers 24 to 35 they are +0.53 to +0.89 and 0.48 to 0.94; layer 20 lies
between.

**D11. GT: "nearly the same direction", "depends little on which variable fills the role", "point against
each other", "passes the two-set test", and table rows from two prompts.** All accepted. The text now says
that two input lines in the same slot share a part of the direction and not all of it (0.59 to 0.72,
against 0.90 to 0.91 for one line on two gate lines), and that the two slots end up nearly unrelated and
not opposite (−0.21 and −0.31 at layer 32, where one direction read with opposite signs gives −1; +0.09 in
the second draw). "Passes the two-set test" was replaced by the rates themselves next to those of the
really flipped prompts (0.26 to 0.37 against 0.75 and 0.65). The sentence above the table and item 8 of the
procedure say that the AND rows come from the prompt with three gates and four solved examples. The short
answer and the Limits were changed to match.

**D12. GT: "Up to layer 20" holds from layer 8.** Corrected to "From layer 8 to layer 20".

**D13 (small error). "at most 0.11 up to layer 28".** Corrected to 0.13.

**D14. "share little at layer 8" hid a range of 0.00 to 0.92 over pairs of lines.** Table `lm_lines` now
prints the statistic for each pair of input lines, and the text gives them: at layer 8, `var2` and `var3`
share 0.71 to 0.92, `var1` with either 0.24 to 0.50, and `var4` with any other 0.00 to 0.24.

**D15. "prompt by prompt" and "a correlation of 0.81 to 0.96".** The text now says that most of that
correlation is agreement between the cells of the truth table and gives the correlations within a cell
(−0.28 to +0.90 for AND and OR, +0.52 to +0.76 for XOR).

**D16. Heading and reading of the gate-line edits.** The heading names the middle gate's line. The text
gives the last gate's line as well (the coordinate carries 0.24 and 0.29 of 0.53). The sentence that read
the variance shares of the whole token as the content of the coordinate was removed; the text says that the
coordinate was not taken apart, that `c` holds as much of that token's variance as `a` or `b`, and that all
three pair terms hold the same share. The edit test on all 192 prompts is cited for the same conclusion.

**D17. "The class-mean direction of `c` does as well as the middle gate's."** Now "nearly as well", with
both pairs of numbers (0.65 against 0.85 at layer 26; 0.77 against 0.82 when held). "The cells near zero"
became "the cells that such a push carries across zero".

**D18 (small error). "the cells on the wrong side of zero are these".** One cell of the 16 has its mean on
the wrong side, and the text says so.

**D19 (small error). "at its best from layer 28 (0.86, 0.97, 0.60)".** Given by gate: from layer 28 for AND
and OR (0.86, 0.97) and from layer 24 for XOR (0.62; 0.60 from layer 28).

**D20. Item 7 gave the four-input minimum for the two-input parity.** Item 7 has 0.96 to 1.00 for the
parity of the two operands. The body says "another pair of inputs", which is what the table row pools.

**D21. Item 6 paired a depth-1 probe value with a pooled replacement.** Item 6 now has the depth-1 pair
(0.99 to 1.00 and 0.14) and says that the newline is replaced at all layers.

**D22. "The README no longer argues from these cosines."** The Checks paragraph now says which cosine the
body still uses: the plain cosine between the two class-mean directions of the edits (0.95 to 1.00 at
layers 8 to 28), which has no noise correction. The comparisons between lines and between slots come from
the exact decomposition.

**D23. Short answer on seed 2.** Given with its numbers and against seed 0 on the same test (0.53 ± 0.05
against 0.40 ± 0.04).

**D24. Causal wording from single runs in Part 1.** Reworded. Seed 1 "is also less accurate", and the text
says that two runs cannot show the arrangement to be the cause; the paragraph on the named queries no
longer says that they produced the use-site code.

**D25 (note). Which term tells the forms apart, and how certain the 0.20 is.** The text says that all three
pair terms change sign between the forms, that the pair term of `a` and `b` is the one that belongs to the
middle gate, and that both gate words differ between the forms. The 0.20 is given with its spread (± 0.19
over the 12 pairs of groups) and the second draw's 0.08 with its distance from zero (1.3 standard errors).

**D26 (note). Ranges whose ends were not the ends of the printed tables.** New table `lm_ranges` prints,
for each quantity that the README quotes as a range over layers, the smallest and the largest value over
every stored layer, with the gate and layer where it occurs. The README's ranges were corrected to it.

**D27 (note). Numbers in no printed table.** "774 edits" became the stored 748 (556 and 192), which
`tiny_interventions` prints. `tiny_downstream` prints "332 of 333". New tables `tiny_own_line` and
`tiny_trace_newlines` print seed 2's newline numbers, and the text now gives layers 4 and 5 as well.
"Two of its 30 cases" was removed, because the result file stores means only. `lm_trace` prints the counts
of distinct circuits. The Checks paragraph says that the old numbers of the superseded runs are in the
history of the working branch and cannot be recomputed from `results/`.

**D28 (note). The tracing numbers were those of one of the two runs.** The paragraph says which numbers are
the first set's, gives the second set's (value token 0.68, 0.26, 0.03; answer tokens −0.12 to −0.19 at
layers 9 to 21, then 0.45 and 0.97), and says that every third layer was tested.

**D29 (note). "the best of seven", "70%", "stays at 1.00".** Now "one of the two best of seven", with the
sentence that the screen does not separate the first two; "53% to 70% of depth-2 circuits, depending on
which solved examples are in the prompt"; and "1.00 (0.98 with the examples used here)".

**D30 (note). GT, smaller points.** The sentence about the 0.23 names the right row and gives the other
(0.14). "Belongs to the model and not to the examples" was narrowed to what two draws show: the failure on
LT is not caused by the three examples that end in LT with the answer 0.

**D31 (note). Limits: "every mechanism experiment used one draw".** Rewritten to say which experiments were
repeated with a second draw of the solved examples and which were not.

**D32 (note). Files and reproduction.** The paragraph on threads was rewritten from the arguments recorded
in the result files. New table `lm_run_threads` lists the number of threads for every result file (the
second draws of the behaviour runs used two, as the referee says), and each line of `run_all.sh` was
compared with it.

**D33 (note). The planted answer.** `checks.py geometry` now plants a stored answer (1, 1 and 3) and a
third case in which the inputs' own contributions overlap with the gate's direction, and
`checks_geometry.txt` was regenerated.

**D34 (note). One-gate sections, smaller points.** The text says that the 64 test prompts for AND and for
OR are drawn at random from about 180; "10 of 16" became the table's 0.62 (9 right and 2 ties); the pair
term's growth is described from layer 20 on for all three gates (0.04, then 0.09 at layer 28, then 0.10,
0.12 and 0.21 at layer 32).

**D35 (note). Part 1, smaller points.** "XOR gates included" now stands next to the number it belongs to
(the reading gate, 0.91 of 1,662). The short answer gives depths 3 and 4 as well (0.77 to 0.81, against
0.93 to 0.97). The sentence on the pooled direction says that it contains each depth's own tokens. "Both
runs" became "all three runs". The scoring sentence says that the third set exists in Part 1 only. The
later-readoff table's header says "tokens (layer 6)" and the text gives the layer-5 counts. Seed 2's
values at layers 4 and 5 (0.22 and 0.28) are in the text.

**D36 (note). Quantities used without a definition.** The slope is defined before the swap table; an
"operand step" is defined (the first operand's coefficient in the regression); the last column of the GT
edit table is named and explained; the interchange objective is defined where it is first used; and the
stored-value statistic is given with a control as its scale (D9).

**Outside the scope, seen in passing.** The second model's "0.67 … 0.38" against the table's 0.69 and 0.36:
the section was rewritten from the final runs, with the table's numbers.

**What the referee did not review.** "A second model", "What can be read at the gate lines", the passages
then marked as unfinished, and everything written after the frozen copy. Referee E read "A second model"
and the text changed after the frozen copy, with two exceptions that were being rewritten from reruns at
the time: the paragraph under "What can be read at the gate lines", and the behaviour variants (AND and OR
alone, shuffled names, eight examples, the Python notation).

## Referee E (the two-level edit test, and the text changed after referee D)

Referee E read the code of the two-level edit test and the table functions written after referee C's
report, recomputed the two edit runs and the statistics of the changed sections from the stored per-prompt
values and the saved activations with scripts of their own, and compared every passage changed since
referee D's frozen copy with the tables. No model was loaded. The report has 18 findings: three errors, two
inconsistencies, five overstatements and eight notes. Line numbers in the report are those of its frozen
copy of the README. The numbers held, with one exception in the code (E10); most findings are about what
the numbers show.

**E1 (overstatement). The two-level edit test was compared with a scale that is mostly not the gate.**
Accepted; this is the finding that changed most. I had set the edits (at most 0.05) against the change that
really flipping `a` makes where that changes the middle gate (1.2 to 1.5). Flipping `a` moves the logit
difference by 0.9 to 1.2 where the gate does not change, so most of that change is the count and not the
gate. The README's edit table now has three rows for the unedited model: the change where the gate
changes, the change where it stays, and their difference within each set of four prompts that differ only
in `a` and `b`, which is what a stored value of the gate could carry (first draw +0.35 ± 0.12 and +0.44 ±
0.17; second draw +0.08 ± 0.22 and +0.26 ± 0.15). A second table gives that part and the edits by the pair
of input lines that the middle gate reads. The text now says that the comparison which carries weight is
the middle gate on the first two input lines, the one case with such a part in both draws (0.85 and 0.72,
against −0.03 to +0.03 for the edits along D), that for the other two middle gates the edit has nothing to
move, and that the pooled columns would show little by themselves. "About a fifth of the real change" is
gone; the text gives the algebra of the class-mean difference instead (for an AND it is −(4/3)(term of `a`
+ term of `b` − pair term), so it is mostly the inputs' own terms). The closing paragraph of the section
and the short answer were rewritten to match, and the section says that its first version used the wrong
scale. New in `report_tables.lm_depth2_edit`: the three rows, the table by pair of lines, and the pooled
value with the pairs of lines as units; new public function `depth2_real_flip`, which the edit script now
uses as well.

**E2 (overstatement). "3.4 standard errors" counted 12 dependent pairs of groups as independent.**
Accepted. The 12 pairs of groups are three pairs of input lines, each in two orders and two slots, and 0.90
(first draw) and 0.85 (second) of the variance of the 12 moves lies between the pairs of lines. The README
now gives the move by pair of lines (+0.43, −0.02, +0.19; +0.36, +0.02, −0.12), the mean with the pairs of
lines as the units (0.20 ± 0.13 and 0.09 ± 0.14; 1.5 and 0.6 standard errors), and says that the earlier
3.4 and 1.3 counted the 12 as independent. What the draws share is one middle gate, the one on the first
two input lines, whose pair term moves the right way in all four pairs of groups in both draws. "(± 0.19
over the 12 pairs of groups)" now says "standard deviation", and so do the two such numbers in "A second
model", which also gives the three pairs of lines for that model (−0.09, −0.31, −0.17; 3.0 standard errors
with the lines as units). Table `lm_depth2` prints the move by pair of groups and by pair of lines, the
share of variance between lines, and the three-unit standard error, and its old sentence says "with the 12
pairs of groups taken as independent".

*Correction after referee F (finding F17).* Of "the two such numbers in 'A second model'" only one now
says "standard deviation". The other, −0.19 ± 0.12, was replaced by the three values by pair of lines and
their mean.

**E3 (error). "No edit changes an answer that should stay" (second model).** Accepted; the sentence was
false by the table above it. The text now says that the reversal of the pair term changes one of the 33 OR
answers that should stay, and that the edit along the direction of an input the gate does not name changes
0.03 of 64 AND answers, 0.03 of 64 OR answers and 0.12 of 130 XOR answers where none should change, next
to what the model does when such an input is really flipped (0.07, 0.04 and 0.29).

**E4 (inconsistency). "A direction for one operand reaches the first kind of term only."** Accepted. The
explanation holds for AND and OR and not for XOR. The paragraph now makes the claim for AND and OR (slopes
0.37 and 0.20 against 0.62 and 0.65; own-term shares 0.43 and 0.35 against 0.85 and 0.68), and says that
XOR does not fit it in either model: the operand alone carries 0.07 of the real change, the edit reproduces
0.44, so the later layers combine the edited coordinate with the other operand, as in the first model. The
short answer gives the AND and OR slopes in place of "0.20 to 0.44".

**E5 (overstatement). "None of this depends much on the solved examples."** Accepted. The paragraph on the
second draw of the one-gate run now has two parts: what repeats (the output shares, the late role
directions) and what does not. With the second draw each input alone carries 0.14 to 0.16 of the variance
at layers 8 to 20 (0.17 to 0.19 with the first), the pairs 0.30 to 0.39 (0.20 to 0.28), the probe for the
parity of two inputs is right on a left-out assignment for 0.68 to 0.89 of the prompts, and the probe for
the parity of all four for 0.26 to 0.69 (0.68 to 0.69 at layer 16), where the first draw has 0.00 to 0.17.
The text says that the mark of a probe that has memorised assignments belongs to the first draw, and what
the two draws share. XOR's accuracy, interaction and ties are given for both draws. The first-draw
paragraph points to the second, and step 7 of the procedure gives both draws. New table
`lm_ranges_second_draw` prints the ranges over every stored layer for the second draw. (The referee's
range for the parity of two inputs, 0.69 to 0.89, is 0.68 to 0.89 in that table.)

**E6 (error). "In the Qwen model they change nothing."** Accepted. In the Qwen model's one-gate runs the
zero-step edit moves 2 of 278 logit differences and the states written back move 3, by 0.125; in the second
model they move 2 and 1 of 258, by up to 0.25. The paragraph says so, and tables `lm_operands` and
`lm_window` now print these counts.

**E7 (inconsistency). A range for "layers 8 to 16" was the range of three printed layers.** Accepted. The
text has +0.85 to +0.97 and 0.24 to 0.57, and table `lm_depth2` prints the range over every layer for
layers 8 to 16 and for layers 24 to the last, per run.

**E8 (overstatement). The random direction was a control at one of the three edited places.** Accepted,
and run. `lm_depth2_edit.py` now adds a random direction of the length of 2D at the line's two tokens and
at the naming token as well, and both draws were run again. The repeat gives the same unedited logit
differences and the same values for the ten earlier conditions in all 192 prompts of either draw. At the
line's two tokens a random direction shifts the logit difference by −0.00 and +0.01 in the first draw
and by +0.01 and +0.01 in the second, where 2D shifts it by +0.04 to +0.05, so the text now says that this
one edit does something small, the same where the last gate reads the middle gate and where it hides it. "Moving any of
these tokens along D does nothing" is gone. The text also says that no answer changes sign in any row with
D and that the small shares are moves onto a tie; the table code counts both.

**E9 (overstatement, minor). "It does not" have the gate's sign at the second level.** Accepted. Step 2 of
the procedure now says that the interaction is small and does not follow the gate word, and marks −0.90 as
the one value with the wrong sign.

**E10 (error, code). The standard error of the really flipped prompt counted every pair twice.** Accepted;
the error was mine. The loop entered each pair of prompts from both sides. `depth2_real_flip` counts every
pair once, the edit script stores the corrected values, the table says what was wrong, and a 17th planted
case in `checks.py geometry` builds a logit difference with a known gate term and tests the means, the
values by pair of lines and the standard error (0.0681; it would be 0.0476 with pairs counted twice). No
number in the README was affected, because it quoted the means only.

**E11 (note). At the naming token and at the last prompt token D mixes the two gate words.** Accepted. The
text now says that the comparison with the pair of `a` and `c` is clean only at the end of the middle
gate's line, and that at the last prompt token a stored answer gives exactly 1, so the 0.95 to 1.09
measured there bound nothing.

**E12 (note). What the planted cases do and do not test.** Accepted as stated. "Can mislead in either
direction" became what the planted cases show: a state that holds the gate's value can miss the pattern,
and the opposite error was not planted. "Checks" records the gaps the referee lists (the ratio of sums is
asserted for the third input only; the control statistics and the class-mean edit have no planted case)
and that the summaries of the edit runs rest on the referee's recomputation. I did not add planted cases
for these.

**E13 (note). Files and reproduction.** Already corrected when the report arrived: the edit script is in
the table of files with what it does, the sentence on its states says that it runs the same prompts again
and compares its unedited logit differences with the stored ones, and "the same three runs" became "the
edits and swaps on the gate with unequal operands".

**E14 (note). `check_readme.txt` was missing.** The file is in `verification/` and was regenerated at the
end.

**E15 (note). The column "a + b + 2c" did not match the text.** Accepted. The column is now a + b + 1.5c,
and the sentence before the table says so.

**E16 (note). The second model's role cosines lacked their comparison.** Accepted. The text gives the
cosines for the same input line (0.86 to 0.92 in the same slot, 0.83 to 0.90 in the other) next to those
for different lines, and says that part of the direction still belongs to the line.

**E17 (note). The "partial code" reading.** Accepted. The sentence now says that in the second draw the
numbers for the gate's two inputs are no larger than the control, so nothing shows a partial code and
nothing excludes one.

*Correction after referee F (finding F1).* The sentence described here was false. I had taken over the
heading of referee E's finding and not its body: six of the eight numbers for the gate's two inputs are
larger than every control value at their token. The README's sentence was replaced; see F1 below.

**E18 (note). Smaller points of wording.** All taken. The short answer says "of the answers that should
stay at most 0.03 change" and "nearly unrelated by layer 32". The second-model section notes that the edit
with both terms reversed changes more OR answers than the really flipped prompt (0.84 against 0.74) and
that I have no account of it. "Avoids the gate lines more completely" became "at least as completely", with
the comparison within circuits that have an XOR (0.97 ± 0.04 against 0.80 ± 0.05 for an inner input; 0.90 ±
0.04 against 0.84 ± 0.04 for an outer one). "The same number at every layer" became "the same numbers to
within 0.03 at every layer shown". `figures.lm_behavior` has the adjacency test of the table code.

**What the referee did not review.** The forward passes behind the result files (no model was loaded); the
paragraph under "What can be read at the gate lines" and the behaviour variants, which were being rewritten
from reruns; text unchanged since referee D; and the units behind the standard errors of the small-model
tables and of the route tests. The README's "Checks" section says so.

## Referee F (the text changed after referee E, the probe section, the behaviour paragraphs)

Referee F read the passages changed in response to referee E, the section "What can be read at the gate
lines" and the behaviour paragraphs, which no referee had read, and the changed code. The referee
recomputed from the result files, the saved activations of the two one-gate runs, the table output and
the circuit sampler, with scripts of their own, and loaded no model. The report has 18 findings: one
error, four overstatements (one of them also an inconsistency with the README's own procedure), one
inconsistency and twelve notes. Line numbers in the report are those of its frozen copy of the README.
Every number of mine that the referee recomputed held; the findings are about what the numbers show and
about what a test can carry.

**F1 (error). "No larger than the control" (two levels, the fourth statistic).** Accepted. The sentence
was false by the numbers in the lines above it. The README now says that six of the eight numbers for the
gate's two inputs are larger than every control value at their token: all four at the end of the line
(+0.26 to +0.43, against a control that reaches +0.25) and those of `b` at the second operand (+0.78 and
+0.77, against +0.63), while those of `a` there (+0.22 and +0.53) are inside the control's range and `c`
has −0.09 to +0.15. It says that at the end of the line this is what a code of the gate's value at about
four tenths of its full size would give, and why I do not count it as a finding: the ratios have no
standard error, the first draw's controls show that a ratio of this size can mean nothing, and the edit
moves this token along D without moving the answer. The conclusion is that the statistic leaves a partial
code open in the second draw and does not show one. A correction note stands at E17 above.

**F2 (overstatement, and an inconsistency with step 7). What the gate-line probes are tested on.**
Accepted; this is the finding that changed most. The test prompts were new as whole prompts only. I ran
the probe experiment again with the states saved (`lm_probe.py --save_acts`) and wrote
`src/lm_probe_splits.py`, which fits the same probes to the stored states under four splits: the old
split with the test cases divided by whether their text prefix occurs in the training set; a pair of
input lines left out (6 folds); a combination of a pair of lines and two values left out (24 folds); and,
for the look-up, a named input line left out (4 folds). The same probe at the gate's word is the control.
My counts of repeated prefixes equal the referee's (36 of 150, 42 of 167, 42 of 157, 219 of 474), and
every test case repeats a combination of lines and two values of the fit (table `lm_probe_splits`, first
table). The readings on new prefixes that the referee derived as bounds are the measured values, because
the repeated cases are all read correctly at those layers: 0.59 to 0.67 for an XOR, 0.91 to 0.94 for an
AND, 0.89 to 0.91 for an OR. The results: the look-up stands (0.99 to 1.00 on new prefixes from layer 6;
one direction common to the named lines from layer 22). AND and OR stand as readable (0.86 to 0.89 and
0.86 to 0.90 on an unseen pair of lines, against 0.73 to 0.75 and 0.79 to 0.81 at the gate's word), with
the caveat the README had already, that a probe can form a threshold of the operands' sum itself. The XOR
claim is withdrawn: 0.55 to 0.62 on an unseen pair of lines and 0.23 to 0.27 on an unseen combination,
which is no better than the gate's word and is what a probe that has learnt the combinations gives. The
section was rewritten in full, the figure redrawn with the three stricter tests, step 7 of the procedure
gained the lesson about text prefixes, and the short answer has one sentence on it. The probe run was
thereby made twice, and table `lm_probe_runs` compares the two: every class-mean readoff, count and guess
is equal, and of the 2,286 logistic-regression accuracies 176 differ, 136 of them by one test case and
the 18 largest in a probe that reads nothing. The split script, fitting the second run's states in
another process, differs from that run's own fits in 5 of 126 entries by one test case each, so the
logistic regression is good to about one test case and the difference need not lie in the forward pass.
I did not repeat the referee's test of how well the probe fits random labels (part b of the finding).
(Note added after referee G's report: "good to about one test case" is how far two runs of the same fit
agree, and the cause that the README gave for the difference was false. See G3 and G7.)

**F3 (overstatement). "At least as large where the last gate should hide the gate" pooled two forms.**
Accepted. Table `lm_depth2_edit` now prints the part that goes with the gate by pair of input lines and
by the word of the middle gate, where the last gate reads it and where it hides it, and the README has
that table for both draws. With an AND on the first two input lines the part is larger where it is read
(+1.16 and +2.03) than where it is hidden (+0.84 and +1.16); with an OR there it is absent or reversed
where read (−0.12 and −1.00) and present where hidden (+1.53 and +0.69). The by-form table led to what
replaced the pooled reading: within a group the part follows the value of `c` (the part where `c` is 0
minus the part where `c` is 1 is +0.98, +0.53, +0.59 in the first draw and +1.28, +0.55, +0.55 in the
second for the three pairs of lines, where the circuit has zero). The README says that the earlier
pooled numbers averaged two opposite patterns and who pointed it out.

(Note added after referee G's report: the reading that replaced the pooled one, "the part follows the value
of `c`", was itself too wide. See G2.)

**F4 (overstatement). "The one case in which the output has a part that goes with the gate in both
draws."** Accepted. The short answer, the section, its closing paragraph and "Limits" now say that the
case is an AND as middle gate on the first two input lines: +1.00 ± 0.12 and +1.59 ± 0.31 over the four
groups, against +0.70 ± 0.05 and −0.16 ± 0.14 with an OR there. With the 8 groups as units the part for
that pair of lines is +0.85 ± 0.08 and +0.72 ± 0.37, which the table prints next to the value over 16
sets. The edit test is said to rest on 32 prompts per draw, 16 of them prompts where the last gate reads
the gate, and the 2D shifts on those prompts are given (−0.03 to +0.05).

(Note added after referee G's report: "the case is an AND as middle gate" was a wrong reading of the −0.16,
and the standard error ± 0.37 took the 8 groups as one sample. See G1.)

**F5 (inconsistency, minor). "No longer than."** Accepted. Both places now say "about as long as", with
the lengths at the end of the line (the ac control 0.85 to 0.96 of D's length and the bc control 0.91 to
1.04) and that D is the longer one in most cells, by 18 per cent at most.

**F6 (overstatement, minor). "More examples do not raise depth-2 accuracy."** Accepted. The README says
that the eight examples share no circuit with the four, so the run does not separate the number of
examples from their content, and gives the paired differences on the same 30 test pairs (−0.06 ± 0.06;
−0.04 ± 0.06 for the Python notation). Table `lm_behavior_repeats` prints them and counts how many of the
four usual examples occur among the eight (none).

**F7 (note). The 2D edit against the random direction.** Accepted as stated. The README gives the paired
excess (+0.048 ± 0.007 and +0.036 ± 0.006 over the 192 prompts) and the limits of the control: one random
direction per layer, drawn once, so the ± is over prompts and says nothing about how much directions
differ; and for the gate on the first two input lines the excess is not larger than for the other two
(+0.041 ± 0.013 and +0.014 ± 0.012 against +0.049, +0.055, +0.059 and +0.035). I did not run more random
directions, and the control of D's own kind was run at the end of the line only.

**F8 (note). The depth-1 behaviour figures rest on 12 to 20 distinct prompts.** Accepted. Table
`lm_behavior_repeats` draws the test circuits of every behaviour run again from its arguments (answers
and gates equal the stored ones) and prints the distinct pairs and prompts, the accuracy with each
distinct prompt counted once, and the depth-1 prompts that are not always right. The README gives the
counts and names the one wrong prompt.

**F9 (note). "Costs little or nothing" (shuffled names).** Accepted. Now "costs little, and the runs do
not say how little": −0.06 ± 0.04 in accuracy and −0.12 ± 0.08 in the share of pairs with both members
right, on different test circuits, so no cost and a cost of 0.14 are both within two standard errors.

**F10 (note). Which comparisons of the draws share test pairs.** Accepted. The README says for each
comparison whether the test pairs are the same and gives the paired differences (+0.12 ± 0.05 between
the two other draws on the same 50 pairs; −0.13 ± 0.04 and −0.03 ± 0.04 with AND and OR on the same 40
pairs; −0.22 ± 0.03 under shuffled names on the same 100 pairs), says that the dependence on the examples
rests on two draws, and the summary sentence separates sequential names (0.78 to 0.91) from shuffled
names (0.85 and 0.63).

**F11 (note). The 26 ties.** Accepted. The README says 26 of 576, of them 23 XOR and 3 AND, and that the
six of the first draw are all XOR. The table of the unedited run prints the ties by gate.

**F12 (note). "0.68 to 0.69 at layer 16 for all three gates."** Accepted. The README says that the three
gate words are one result and gives the referee's account with its source: 11 of the 16 left-out
assignments, the same five failing under each gate word, the term of all four inputs nearly the same
vector under every gate line, and no left-out prompt right once that term is removed. These facts rest on
the referee's scripts; no table of mine prints them. "Before the gate line makes any difference" was
reworded in the three places to "before the code of the inputs begins to depend on the gate line", with
the remark that the gate line does shift the state as a whole at those layers.

**F13 (note). Probe paragraph, smaller points.** (a) The rewritten section sets the second-level AND and
OR readings against the same probes at layers 0 to 20 (0.74 to 0.83 and 0.76 to 0.87, the OR probe 0.87
at layer 2). (b) "Guess" is defined in the section and in the table as the share of the more frequent
value among the test cases. (c) The comment in `lm_probe.py` that called the pooled probe a lower bound is
corrected. (d) The figure was redrawn and the cut-off footnote is gone.

**F14 (note). "An operand paired with an unused input 0.47."** Accepted. The sentence says that the four
such pairs carry 0.47 together and that each of them takes less than half as much as the right pair.

**F15 (note). The units behind the standard errors of the route tables.** No number changed. The README's
"Checks" section reports the referee's recomputation (the largest rise of a standard error is less than
0.01) as resting on the referee's scripts, and says that the units of the small-model tables are still
unexamined, because their result files store means and standard errors only.

**F16 (note, code). What the 17th planted case does not test.** Accepted. An 18th case plants a logit
difference whose gate term is there only where the last gate reads the gate, and half as large with an OR
in the middle, and asserts the values by pair of lines where read and where hidden, by group, and by set.
`checks.py geometry` passes all 18.

**F17 (note). `responses.md`, section "Referee E".** Accepted. Correction notes stand at E17 and E2
above.

**F18 (note). "Reproduces about what the operand's own term carries" (second model).** Accepted. Now "the
decomposition says why for AND and in part for OR": 0.37 against 0.43 for AND; for OR 0.20 against 0.35,
a little over half, where the Qwen model has 0.65 against 0.68, and the README says that I have no account
of the remainder.

**What the referee did not review, and what nobody has.** Referee F loaded no model, so the forward
passes behind the result files are taken as given. The report lists as unread: the outcome of each probe
test case (the result file kept none; the second run now supplies them), the units behind the standard
errors of the Part 1 tables, text unchanged since referee E outside the probe and behaviour paragraphs,
figures other than `lm_probe.png`, `check_readme.py`, the modes `circuits`, `tiny` and `lm` of
`checks.py`, and the reports of referees A to D with their responses. No referee has read anything
written in response to this report: the new probe section, `lm_probe_splits.py`, the redrawn figure, the
tables by gate word, by form and by the value of `c` with the paragraphs built on them, the table of
repeated prompts, and the 18th planted case. The README's "Checks" section says so. (Referee G has since
read these; see the next section.) The slip that the
report describes at its end (three bytecode files written into the referee's frozen copy and removed)
concerned that copy and not the project folder.

## Referee G (what changed after referee F)

Referee G read only what had changed in response to referee F, in the state of commit `79fa3861`: the
rewritten probe section with `lm_probe_splits.py` and the redrawn figure, the tables by gate word, by
form and by the value of `c` with the paragraphs built on them, the table of repeated prompts, the
two-run comparison, the 18th planted case and the records. The referee loaded no model and recomputed
from the result files and the saved states with scripts of their own. The numbers held: the referee's
fit gave all 360 entries of `lm_probe_splits_coder3b_tree.json`, and the two-level, behaviour and two-run
numbers came out as printed. The report has ten findings: one inconsistency, one overstatement, one small
error and seven notes. Line numbers in the report are those of its frozen copy of the README. Two
sentences of the probe section had been made more exact after that copy was frozen (commit `3b1336a2`);
finding 6 concerns one of them.

**G1 (inconsistency). "In the second draw only the AND shows in the output."** Accepted. I had read the
part per word of −0.16 for an OR on the first two lines, second draw, as "no interaction with OR's sign",
and rested the edit test on the cell with the AND. The −0.16 is the mean of +0.69 ± 0.12 where `c` is 0
and −1.00 ± 0.18 where `c` is 1, which the README's own table printed. Table `lm_depth2_edit` now prints
the interaction of `a` and `b` itself by gate word and by the value of `c`, with half the difference
between the words and the mean of the two words; my values are the referee's (first draw, `c` 0, `c` 1,
both: +1.16, −1.53, +1.34, −0.19; +0.84, +0.12, +0.36, +0.48; +1.00, −0.70, +0.85, +0.15; second draw:
+2.03, −0.69, +1.36, +0.67; +1.16, +1.00, +0.08, +1.08; +1.59, +0.16, +0.72, +0.88). The README has that
table for the gate on the first two lines and says what the referee says: the difference between the two
words is about the same in the two draws, the second draw adds an interaction of AND's sign that the word
does not change, and the part per word counts that term for the AND and against the OR. The edit test is
set against half the difference between the words, +0.85 ± 0.08 and +0.72 ± 0.16, with the 2D shifts in
both cells (−0.03 to +0.05 with the AND, −0.03 to +0.02 with the OR) and where `c` is 0 (−0.02 to +0.05
under either word; a new column of the table). The standard errors are now over the four pairs of groups
that differ only in the form; the earlier +0.72 ± 0.37 took the 8 groups as one sample, which counts the
difference between the two words' own means as noise. The sentence that says why half the difference is
the right scale (a term proportional to a stored value gives the interaction that term's size, with a
plus sign under an AND and a minus sign under an OR) is mine and no referee has read it. Changed places:
the short answer, the parenthesis in the paragraph on the pair term, the paragraph on the comparison that
carries weight, the section's closing paragraph, "Limits" (the test rests on 64 prompts per draw, and the
two forms change both gate words at once) and "Checks". (Later: in three of these places I wrote that the
word changes the interaction in both draws only for this gate and left out "taken over both values of
`c`"; see H1.)

**G2 (overstatement). "What the output's interaction depends on is the value of `c` and not whether the
last gate reads the middle gate"; "the other two pairs of lines show the same difference."** Accepted.
The table now prints the part where `c` is 0 minus the part where `c` is 1 by gate word and pair of
lines, and over all 24 groups, and the two forms by cell; the values are the referee's (with an OR in
the middle +1.66 ± 0.16, +0.62 ± 0.00, +0.09 ± 0.16 and +1.69 ± 0.12, +0.94 ± 0.08, +0.28 ± 0.28; over
24 groups +0.70 ± 0.14 and +0.79 ± 0.14, reads minus hides −0.09 ± 0.20 and −0.18 ± 0.21; the cell `a` =
`b` = 1, `c` = 0 separated by 2.00 and 1.72, the cell `a` = `b` = 0, `c` = 1 by 0.59 and 0.53, with no
negative logit difference there under an OR in the middle). The README's paragraph now says that with an
AND in the middle the two readings are the same prompts, that the form with an OR tells them apart for
the gates on the first two lines and on the first and third, and that it shows nothing for the second
and third. The sentence "where `c` is 1 it has AND's sign or is absent, whatever the word" is gone; the
new table shows it for the first two lines, where it is true. The account by cell is adopted for the
gate on the first two lines, with the referee's remark that the dependence on `c` restates it. I did not
put the referee's figure with the three pairs of lines as units (+0.79 ± 0.46 and +0.97 ± 0.41) into
the README, which gives the three pairs one by one. (Later: the mean of reads minus hides over all 24
groups averaged two opposite patterns, and the summary I drew from where the difference lies went too
far; see H6 and H2.)

**G3 (error). "The fit, which stops at its iteration limit at some layers."** Accepted. I had stated the
cause without checking it. `lm_probe_splits.py --iters_only` now fits the 126 probes of the 60-to-40
split again in one process and stores the iteration counts (`results/lm_probe_iters_coder3b_tree.json`):
the largest is 200 of a limit of 300, no fit raises a convergence warning, and all 126 give the stored
count of right test cases. Table `lm_probe_runs` prints this and no longer names the limit as the cause;
the README's "Checks" says that the earlier cause was false. That no fit of the other splits or of the
pooled probes reaches the limit (largest 275), and that the fit stops on the solver's tolerance at a
point that depends on the order of the arithmetic, is the referee's finding, which the README quotes as
such. (Later: the referee's finding covers the fits that can be made again from the saved states. I had
written "no fit reaches the limit" in the README, and the logs of the runs show that one probe at a token
whose states are not saved does reach it; see H4.)

**G4 (note). XOR: what the left-out-combination test can exclude, and the weak part.** Accepted. (a) The
sentence now reads "on a direction common to the combinations, strongly enough", the conclusion is that
the state holds no code of the XOR's value from which a linear probe could read it, and the next
sentences say that the test does not exclude a weak code, with the referee's planted-code figures. (b)
The paragraph on the unseen pair of lines says that one half is not the level to compare with (the
control is at 0.33 to 0.46) and gives the referee's ranking within a left-out pair (0.61 to 0.65 against
0.40 to 0.48 at the gate's word), with the referee's reading: a weak component common to the pairs of
lines with XOR's sign, which need not be the XOR's value. (c) The XOR formed from two look-up probes
(0.74 to 0.76 and 0.83 to 0.85 against 0.55 to 0.62) is quoted. The three analyses are marked in the
README as the referee's, not repeated by me.

**G5 (note). AND and OR on new text prefixes: the control was neither drawn nor quoted.** Accepted. The
figure's first panel has the dashed lines of the same probe at the gate's word, and the second and third
panels have dotted lines for the constant guess (the more frequent value of the cases the probe was
fitted to: 0.74, 0.76, 0.47 and 0.74, 0.76, 0.00). The note in the figure says which guess is drawn
where, and that the control's cases in the first panel are all second gate lines. The text quotes the
control on new prefixes (0.78 to 0.88 and 0.76 to 0.82; 64 and 66 cases; guesses 0.75 and 0.77), says in
the paragraph on the tests that the rest of the prompt gives the operands away on a second gate line
(about half of the control's cases, all of them on new prefixes), and gives the constant guess next to
the readings on an unseen combination (0.74 and 0.76). The sentence that calls the control "an upper
bound on what a probe gets without the gate's own line" is mine. (Later: it does not hold in the
left-out tests and is replaced; see H3.)

**G6 (note). The look-up with a named line left out, by fold.** Accepted. "Depends on which line is
named" is now "is mostly particular to the line named"; the paragraph says that the figures are means
over the four lines left out, gives the fourth line (1.00 at layers 8 and 12, 0.49 to 0.52 at layers 6,
10 and 14), and from layer 22 the ranges by line over all layers (0.70 to 0.78 for the first and second,
0.88 to 1.00 for the third and fourth) in place of layer 24 alone.

**G7 (note). "The logistic regression is good to about one test case."** Accepted. The README now says
that the logistic regression does not repeat exactly, gives the 22 entries that differ by two to four
test cases next to the 136 and the 18, and says that these counts measure agreement between two runs of
the same fit and not the distance from a converged one, with the referee's comparison (55 of 360 entries
change, by up to 15 of 1,200 test cases; quoted ranges move by 0.01 at most). The sentence under table
`lm_probe_runs` was changed in the same way.

**G8 (note, code). Docstring of `lm_probe_splits.py`.** Corrected: the constant guess of the
left-out-combination split is 0 for an XOR by construction and the share of the more frequent value for
an AND and an OR (0.74 and 0.76).

**G9 (note, code). What the 18th planted case does not cover.** Accepted. The README's list of planted
cases says that the case tests the function that sorts the sets into "read" and "hidden", and that the
stored flag and the table's columns are covered by the referee's recomputation and by no check script.

**G10 (note). Halves on the grid.** Accepted as a note. The table code rounds a half on the 0.125 grid
to the even digit (−0.12 for −0.125, 0.62 for 0.625). "Checks" says so where it compares my values with
referee F's.

**What the referee did not review, and what nobody has.** Referee G loaded no model. The report lists
as not covered: the forward passes; the probes at the tokens whose states are not saved (the name, the
newline and the answer tokens, where the 18 large differences between the two runs are); the states of
the two-level runs; referee F's scripts; `checks.py` as a whole and the figure code line by line. The
referee's context was compacted once during the review. When this section was written no referee had
read what I changed in response to the report: the two-level paragraphs named under G1 and G2 with the
three new tables of `lm_depth2_edit`, the sentences added to the probe section, the lines added to the
figure, the `--iters_only` mode and its table text, and the changed sentences of the short answer,
"Limits" and "Checks". Referee H has read them since (next section).

## Referee H (what changed after referee G)

Referee H read only what had changed in response to referee G, in the state of commit `6865c088`: the
two-level paragraphs on the gate on the first two input lines and on the value of `c` with the three
tables added to `lm_depth2_edit`, the sentences added to the probe section and the lines added to its
figure, the `--iters_only` mode and its table text, the quotations of referee G, and the records. The
referee loaded no model and recomputed from the result files and the saved states with scripts of their
own. The numbers held. Every number of the changed passages came out as printed, with all 542 entries of
the three new tables, the 126 iteration counts and the counts of the two-run table; the referee's refit
gave all 360 entries of the split file; and the four analyses quoted from referee G and the fit run to
convergence, made again with separate code, came out as quoted. The report has eleven findings: one
inconsistency, two overstatements, one error in a quotation and seven notes. Line numbers in the report
are those of its frozen copy of the README. The referee's context was compacted twice, and the report
says that the numbers of the findings were checked again after the second time. Where the report gives a
quantity that my tables also print, the values agree.

**H1 (inconsistency). "Only for the middle gate on the first two input lines", against the section's own
numbers by the value of `c`.** Accepted. Taken over both values of `c` the statement is right, and four
places left the qualification out: the sentence after the parenthesis in the paragraph on the pair term,
the phrase about the excess over the random direction, the section's closing paragraph and "Limits". All
four now carry it. The larger fault was the step behind it. For the gate on the first and third line half
the difference between the words is +0.22 ± 0.12 and +0.31 ± 0.08 where `c` is 0 and −0.31 ± 0.08 and
−0.23 ± 0.06 where `c` is 1, the same sign in both draws at each value, and I had written that it cancels
and that the test therefore says nothing about that gate. That is the reading of a mean over `c` that
referee G had objected to in G1, made once more. Table `lm_depth2_edit` now prints the 2D shifts where
`c` is 1 next to those where `c` is 0, the two halves side by side with their difference over the four
pairs of groups (+0.98 ± 0.19, +0.53 ± 0.17, +0.59 ± 0.16 and +1.28 ± 0.27, +0.55 ± 0.12, +0.55 ± 0.23,
positive in every pair of groups), and the ranges of the shifts by the value of `c` for each gate. The
README sets the shifts for the gate on the first and third line against the halves: −0.01 to +0.08 where
`c` is 0 and −0.02 to +0.08 where it is 1, where a stored value's shift would change sign. For the gate
on the second and third line it says that a difference at one value of `c` shows in one draw at a time.
Two sentences there are mine and unreviewed: that the test has less margin for the gate on the first and
third line (the largest shift is +0.08 where the difference is +0.22 and +0.31), and the shifts for the
gate on the first two lines where `c` is 1 (−0.05 to +0.08, against +0.36 and +0.08).

**H2 (overstatement). "Not a value that the last gate reads", concluded from where the difference
lies.** Accepted. The ground I gave, that the difference lies where `c` is 0 in a cell where an OR in the
middle should be hidden, is true of the circuit itself: the circuit has half of the difference in that
cell for that reason. The short answer and the closing paragraph now say what the numbers carry. Where
`c` is 1 the last gate should read an OR in the middle, the model has little of the difference there
(+0.36 ± 0.04 and +0.08 ± 0.06 against +1.34 and +1.36), and in the cell with `a` and `b` 0 and `c` 1 no
prompt has a negative logit difference in either draw. About an AND in the middle that shows nothing;
what the section has there is the interaction that stays where the last gate hides the gate (+0.84 and
+1.16). A new paragraph after the account by cell says so. "Nearly all" is now "most", and the table
prints the shares (0.79 and 0.95 of the two halves' sum lie where `c` is 0; the cell with `a` and `b` 1
gives +2.00 of +2.69 and +1.72 of +2.72 of the difference there, 0.74 and 0.63). The table also prints
in how many of the eight cells the mean logit difference has the sign of the circuit's answer (8 under
(a AND b) OR c and 7 under (a OR b) AND c for the gate on the first two lines, in both draws), which
the new paragraph uses.

**H3 (overstatement). "The control is an upper bound on what a probe gets without the gate's own
line."** Accepted. The sentence is replaced. On new text prefixes all of the control's cases are second
gate lines, so by argument it gets at least what a probe without the operands would get. In the two
left-out tests that argument fails, and the README gives the two facts that show it from my own tables:
on an unseen combination the XOR's control reads 0.25 to 0.28 on second gate lines against 0.33 to 0.34
on first, and the constant guess (0.74) beats the AND's control (0.68 to 0.71). Table `lm_probe_splits`
has a new table by gate line, from the `by_gate_line` entries of the split file; its values are the
referee's. The wording "without the gate's own line" is gone: what the control lacks is the operands'
names. I did not take the referee's bracketed shares of the more frequent value by gate line into the
README; my result file does not store them.

**H4 (error in a quotation). "Referee G found the same for every fit."** Accepted, and the answer turned
out to be in my own logs. Referee G's statement covers the 4,104 fits that can be made again from the
saved states, and mine the 126 of the 60-to-40 split; for the probes at the name, value, newline and
answer tokens neither of us had an iteration count, as referee H says. The logs of the two probe runs
and of the split run have what scikit-learn printed. A fit prints one notice when it starts (about the
parameter C) and a convergence warning when it stops at its iteration limit, and the fits come in a
fixed order, so the number of notices before a warning names the fit. `src/probe_log_warnings.py` does
that count and checks that each log has exactly as many notices as its result file has fits (1,242 in
both runs). The first run has 16 convergence warnings and the second 17, each "after 300 iteration(s)",
and all 33 are in one fit: the probe at the name token fitted to all kinds, at layers 4 to 34 in the
first run and 2 to 34 in the second. That is the fit with all 18 differences of more than four test
cases. The split run has 3,438 fits and no convergence warning. So the cause I first gave was true of
one probe, the one that reads nothing, and false of the others; referee G's correction was right for
the fits it covered; and my sentence "no fit reaches the limit" was wrong. The README's "Checks", the
text under table `lm_probe_runs` and the note at G3 above now say this. The result is in
`results/lm_probe_warnings_coder3b_tree.json`, the script's output in `probe_log_warnings.txt`, and the
three logs are kept gzipped in `logs/` (logs are otherwise not in the repository). What is still not
known: the iteration counts of the other probes at tokens whose states are not saved. They raise no
warning, and that is all the logs say.

**H5 (note). On an unseen pair of lines the comparison with the control pools two kinds of case.**
Accepted. The README gives the comparison by gate line from the new table: on first gate lines the AND
reads 0.89 to 0.93 against 0.66 to 0.67 at the gate's word and the OR 0.89 to 0.92 against 0.81 to 0.84;
on second gate lines 0.83 to 0.86 against 0.79 to 0.84 and 0.82 to 0.90 against 0.78 to 0.81. On new
text prefixes it gives the like-for-like figures on second gate lines (0.91 to 0.93 and 0.94 to 0.96; 74
and 72 cases). For the XOR it says that the first gate lines carry the weak component (0.57 to 0.67
against 0.34; on second gate lines 0.53 to 0.59 against 0.53 to 0.56) and quotes the referee's ranking
by gate line (0.68 to 0.74 against 0.28 to 0.30; 0.54 to 0.58 against 0.45 to 0.57). The referee's line
on the cases with the rarer value by gate line is quoted after the sentence it qualifies ("for an OR
only the unseen pair of lines shows it" is true of the pooled cases). The ranking by gate line and the
rarer value by gate line are the referee's analyses; my result file does not have them.

**H6 (note). The mean over 24 groups pools two opposite patterns; the OR form on the second and third
line.** Accepted. The README now gives reads minus hides by form: +0.61 ± 0.20 and +0.61 ± 0.19 over
the 12 groups with an AND in the middle (positive in 9 and 10), −0.79 ± 0.21 and −0.97 ± 0.20 over the
12 with an OR (positive in 2 and 1). The mean over all 24 stays in a parenthesis as the earlier
version's number. The conclusion is now stated for an OR in the middle. For the gate on the second and
third line the README gives the part where the gate is read and where it is hidden in both draws
(+0.81 ± 0.08 and +0.91 ± 0.09; +0.03 ± 0.12 and +0.31 ± 0.19). The table prints the numbers by form.

**H7 (note). The account by cell: a "wrong" that is half ties, and a ± without its units.** Accepted.
(a) "The model is wrong there" is replaced by the count: no prompt of the cell has a negative logit
difference in either draw, two of the four are exactly zero in the first draw (mean +0.16 ± 0.09) and
all four are positive in the second. (b) The difference between the forms is now taken within the four
pairs of groups, with its standard error over the four (2.00 ± 0.17, 1.72 ± 0.39, 0.59 ± 0.13,
0.53 ± 0.06), and the sentence names the units. The table prints both versions.

**H8 (note). "Better for the last two input lines than for the first two" belongs mostly to the fit.**
Accepted. The phrase is gone. The README gives the logistic regression's ranges by line as before and
then the referee's class-mean figures by the line left out (0.87 to 0.90, 0.84 to 0.91, 0.89 to 0.96 and
0.95 to 1.00 at layers 22 to 30), marked as the referee's refit, and says that most of the gap is the
logistic regression's. It also quotes the referee's remark that the alternation for the fourth line is
the same in a fit run to convergence.

**H9 (note). Records.** Corrected. (a) The list of referee G's notes in "Checks" now has all seven.
(b) "Each is changed where it stood" now excepts the rounding of halves. (c) The paragraph on what no
referee has read is rewritten for this report.

**H10 (note, code and figure).** Corrected. (a) The sentence under table `lm_probe_runs` is now formed
from the counts: it says "none of these fits stops at its iteration limit" only if no fit of the file
reaches the limit or raises the warning, and prints a line in capitals otherwise. (b) The note in the
probe figure says that the dotted guesses of the top-left panel are those of the solid lines' test cases
and gives the control's own (0.75, 0.77, 0.58).

**H11 (note). "The gate's word" without the caveat.** Accepted. The short answer has a sentence in
brackets before the passage, the paragraph on the comparison that carries weight says that "the gate's
word" stands for the form in the rest of the section and why, and the closing paragraph says "the
gate's word, which here means the form".

**Outside the referee's scope, one line: `check_readme.py` cannot fail on a two-decimal number.** True,
and I checked it: every two-decimal value from 0.00 to 2.17 occurs somewhere in `tables.md`. "Checks"
now says what the script can and cannot catch.

**Also added, from the part of the report on what was found right.** The referee notes a check that the
README did not make: if an AND's and an OR's value lay on two different directions, 2D would write half
a value, and the stored edit of twice the length covers that case. Table `lm_depth2_edit` now prints
that edit by gate and word, and the README quotes it for the gate on the first two lines (+0.03 ± 0.02
and +0.05 ± 0.02; −0.04 ± 0.02 and −0.02 ± 0.01).

**What the referee did not review, and what nobody has.** Referee H loaded no model. The report lists as
not covered: any forward pass; the states of the two-level runs (D, its lengths and cosines, the fourth
statistic, and that 2D is what the edit wrote); the probes at tokens whose states are not saved; my
table code, `checks.py`, `check_readme.py` and `lm_probe_splits.py` as programs (the referee compared
`tables.md` with numbers of their own); referee G's scripts; `responses.md` outside the section on
referee G; and the README outside the changed passages. No referee has read what I changed in response
to this report: the passages named under H1 to H8 and H11, the new tables and columns of
`lm_depth2_edit`, `lm_probe_splits` and `lm_probe_runs`, `src/probe_log_warnings.py` and my reading of
the logs under H4, the changed figure note, and the paragraphs of "Checks" on referee H and on the two
runs. I compared each new number with the table output myself. The README's "Checks" section says so.

## Referee I (Part 3, before its last sections were written)

Referee I read Part 3 in the state of commit `0362fcaa`, with the two paragraphs changed in `ccebe963`:
the sections on behaviour, on the middle gate's value and its two directions, on the last gate's value,
on the direction edit and the swaps, on the crossed routes, and on the output's coordinate. The sections
on the coordinate crossed between assignments, on inputs at their use sites, on chains of three gates and
on other models did not exist yet, and the referee did not read the noise-floor script. The referee loaded
no model and recomputed from the saved states and the raw result files with scripts of their own. The
numbers held. Every table value the referee recomputed agreed to the printed precision: the read-off along
D, "way" and its standard error for all 20 swap conditions, the direction edit, the crossed routes, all 20
cells of the output's read-off table, the rows of VA and VO, the cosines of `big_geometry`, and both
behaviour tables. All 445 decimals of the text occurred in the tables. What the report found is two errors
of fact, eleven numbered statements that say more than their tables support (one of them the main reading
of a section), a list of minor points, and gaps in the self-tests. The referee's tooling did not let it
write a file, so the report is its final message, saved as delivered in `referee_I_report.md`. The scripts
it cites were in the session's scratch folder and are not in the repository. Line numbers in the report
are those of the README at `ccebe963`.

**I1 (error). The controls of the output's read-off reach 0.81, not 0.76.** Accepted. Table `big_last`
shows every second layer from 24, and the states start at layer 22; the last line's first operand has 0.81
at layer 23. The sentence now reads "0.81 or less (0.76 or less from layer 24, the first layer the table
shows)", and the table has a note with the largest value of each control over all saved layers.

**I2 (error). The middle gate's value can be separated at the `:` of `answer`.** Accepted. The sentence
"at the answer tokens no threshold separates the middle gate's value" was true along D and false of the
token. `lm_depth2_tokens.py --do sep` now computes what the referee computed: the area under the curve
along D and along Dh (the direction from the prompts with a hidden middle gate), over all prompts, the
open ones and the hidden ones, with and without centring, with the shares in the hidden cells and the
cosines with the output's direction. My values agree with the referee's table (0.99, 1.00, 1.00, 1.00 at
layers 32 to 35 among the hidden prompts with nothing subtracted; shares 0.92 to 0.97; cosine of Dh with
the output's direction −0.23 to −0.30). The paragraph on the answer tokens is rewritten around it: along D
the `:` separates the value where the last gate is open and is below chance where it is hidden, because D
there has turned towards the output's direction, and along Dh the `:` holds the last gate's operand for a
few layers in a code of its own. (Referee K later had both statements narrowed: the cosine with the
output's direction is 0.48 to 0.62 at these layers, and the code along Dh is evidence in the hidden
prompts only; see c10 and b8 below.) I also added what the referee did not compute, the cosine of Dh at the `:`
with the middle value's directions on the gate lines (at most 0.14). The read-off is not followed by an
edit: the value along Dh at the `:` was not written. "Limits" says so.

**I3 (overstatement, the main reading of a section). With an AND in the middle the two routes do not
add.** Accepted, and the section is rewritten. Its heading said that the answer adds the gate's value to a
tally of the operands. The heading now reads "they add with an OR, and with an AND the answer needs
both". The section gives the referee's table of each side's effect by what the other side says (table
`big_cross` prints it with standard errors over the cells for both sides), the two-way split of a pure
conjunction (0.08, 0.69, 0.23) next to the model's shares so that 0.154 can be read, and the count of
single runs with the answer 1 in each entry. The sentence that the step-shaped answers "are this sum" is
gone. The narrower statement that the referee confirmed is kept: what the input lines hand on is never a
second computation of the gate. (Referee K later showed from the four forms that it does move with both
gate words; see b2 below.) The "about half" of the swap section now says that it is an average over
unlike cases and gives two of them (+8.81 of +9.74 logits and +1.72 of +13.32).

**I4 (overstatement). The direction edit does not write "the other value".** Accepted. The text now says
that the step is the mean of the two forms' gaps, gives the two gaps at the newline at layer 28 (48.1 and
22.6) and how far the step takes a prompt of each form (0.70 to 0.81 of the way with an AND, 1.31 to 1.78
times with an OR, over the three tokens at layers 28 to 36), calls the edit a push of one size, and gives
its result by form (+1.77 ± 0.26 and +1.34 ± 0.14). Table `big_tokens` prints the gaps by form and the
place the step takes a prompt of each form to.

**I5 (overstatement). By the report's own yardstick the last gate's value forms at the `:`, not at
`answer`.** Accepted. The heading and the two sentences name the `:` alone. The text says what the numbers
at `answer` are (AUC 1.00, share 0.93 with a last OR and 0.63 to 0.72 with a last AND), that a state with
the output under one gate word and a count under the other gives exactly that, and that a high share
under a last OR alone is already there at layer 26 before the middle gate's value exists. Both patterns
are now cases of `lm_depth2_tokens.py --do selftest` (see below).

**I6 (overstatement). "Nearly every token of the last gate's line" is four of eleven.** Accepted. The
sentence gives the four tokens with their shares at layer 30, the newline at 0.90, and the gate word and
the comma after it at 0.66 and 0.55.

**I7 (overstatement). The two-direction picture holds at the newline in a window.** Accepted. The section
now says that it holds at the newline from layer 28 to 34 and at the token naming the gate from layer 30
through 46, and that at the newline it dissolves: cosine zero by layer 40 and −0.45 at layer 46, shares
0.72 and 0.57, single-operand terms longer than the pair term. It says that these are the marks by which
the same section judges the 3B model. Table `big_codes` prints the later layers.

**I8 (overstatement). The cosine of −0.36 does not show that the two gate words "start apart".**
Accepted. The paragraph now gives the three cosines (+0.56, −0.36, −0.81 at layers 28, 36 and 46) and the
referee's reading: a positive cosine needs a part of the pair term that keeps its sign when the gate word
changes, which no value of the gate gives, and that part shrinks against the part that flips. I did not
test what the common part is, and the text says so.

**I9 (overstatement). The AUC is centred per placement, which the definition did not say, and at the
second operand it needs an offset between the forms.** Accepted. The definition says that each placement's
projections are centred and why. `--do sep` computes the three variants (centred per placement, nothing
subtracted, centred per placement and form). At the newline the result does not depend on the centring at
layer 28 (0.99, 0.99, 0.97) and does at layer 46 (0.96 against 0.67), and both are in the text. At the
second operand the text now says that one threshold works only with the help of an offset between the
gate words (0.89 with each form centred, shares 0.58 to 0.76). The header of `big_tokens` says that a
count which lies one unit higher under an OR is separated completely.

**I10 (overstatement). "Widening the swap does not raise it" compares rows that differ in the first
layer.** Accepted in the text only. The sentence now says that the wider set was swapped from layer 28
and the three tokens from layer 26, so the two rows do not show what the extra tokens add. I did not run
the wide set from layer 26; "Limits" lists it.

**I11 (overstatement). "The last token reads only that" is 0.91.** Accepted. The heading says "takes nine
tenths of its answer from it", and the closing paragraph says "a reader that takes nine tenths of its
answer from it". The half logit beside the coordinate was already described in the section.

**I12 (overstatement). The sign statements about the crossed tables hold for means of twelve cells.**
Accepted. Each statement now names means and gives the single runs: 35 of 36 runs with the answer 1 in the
two entries with positive means and 12 of 156 in the seven others, and 18 of 36 where the means are −0.26
and −0.38. Table `big_cross` prints the counts and, for the runs in which the two sides give the gate
different values, whose value the sign follows.

**I13 (error of record). No result exists for Phi-4.** True when the referee read it: the section on the
models named Phi-4 before its runs were made. The runs were made afterwards: Phi-4's 192
two-level prompts with six tokens at every layer, every token of the circuit block at layers 12 to 38, its
accuracy by depth, and four edits. The section on the other models is written from them. Referee K read
its part on the read-offs; the paragraphs on Phi-4's token map and edits were written after that.

**The sentence withdrawn during the review.** I had written that the middle gate is computed once, at its
own line, and replaced it before the report arrived with "the cross does not say in what form the gate
lines hand the value on; the next section asks that". The referee notes that no section did. The section
on the coordinate crossed between assignments now follows directly and is that section.

**Minor points.** Each is changed where it stood. The standard error of "way" is described as leaving one
run out, with the two directions of a pair counted as separate runs. D is the mean of VA and VO, not
their sum. "A seventh" in the heading refers to the coordinate swap, and the direction edit's own range
(0.07 to 0.21 of the way) is next to its table. The random direction "does nothing" became "+0.10 ± 0.02,
a fifteenth as much", with the statement that the control is one draw per token and layer. The hidden
prompts are called a weak test taken alone, with the reason (the two prompts of a hidden pair are 0.61
logits apart). The check on hidden prompts is cited for the token that names the gate, where it has
content. "The last gate is computed as well" became a statement about behaviour. AND>XOR at 0.54 is named
with the six forms. The rows of the swap table that take a coordinate say what the rest of the state is
held at, and that the two kinds of row are complements. The cosines between VA and VO are said to be
between one placement and the sum over the others, with the first two columns as the ceiling. The run
counts are 96, 192 and 384 by kind of edit. "One coordinate of 5,120" is one per token and layer along a
direction that turns (cosine 0.43 between layers 36 and 46), and "final layer" is layer 46, the last one
saved. The 0.61 is the mean size and +0.55 the signed mean. The +0.04 ± 0.03 of the last row is set next
to the 0.03 that writing a prompt's own 16-bit states back makes. `lm_gguf.py` now refuses a `proj` edit
whose rows are not orthonormal, and `checks.py lm` has a check for it.

**The self-tests.** The referee ran three cases that `lm_depth2_classes.py --selftest 1` lacked, and I
added the three: noise and nothing else; a value on a direction that differs by pair of input lines; a
count with an offset for the gate word. All vectors of my cases are orthogonal by construction, so the
expected values can be derived. In the second case the held-out direction must not find the value
(cosine −0.010 between own and held-out direction, AUC 0.317 where 0.5 is chance), and the same sum taken
over all placements must (1.000); the bound on the AUC is wide, |AUC − 0.5| < 0.35, because the held-out
direction's noise overlaps the tested prompts' value code by chance with a spread of about 0.14, and a
comment in the code derives that. My shares in this case are 0.38 where the referee's construction gave
0.76 and 0.71; the constructions differ, and the referee's point that a share alone can mislead is in the
README ("Neither is enough alone"). For `lm_depth2_tokens.py --do selftest` the referee named two missing
patterns, a count that saturates and a count of mid and `c` with an offset for the last gate's word. I
added "the output under a last OR, a count of mid and `c` under a last AND" (AUC 1.000 with shares 1.000
and 0.671) and "'some input is 1' on one direction, no gate computed" (shares 0.998 and 0.117), which are
the two patterns the data at `answer` resemble. A pure count with an offset has no direction in this
construction, because its pair term does not depend on the gate word, so the referee's 1.000 for it is
along the count's own direction and my cases plant the patterns that do give a direction. I also added
cases for the three variants of centring, for a value on different directions in the open and the hidden
prompts, and for the gap within each form. "No self-test exercises an edit" stands for the self-tests.
What exercises the edits is listed in the README's "Checks": the wrapper's 22 checks on a 32-bit file of
the 0.5B model, the unedited runs of every edit script against the saved logit differences, the
agreement of the swap script and the cross script on the runs they share, and the read-offs at edited
tokens.

**What the referee did not review, and what nobody had when this was written.** By the report's own list:
anything that needs a model run; that the token positions are the tokens named; the read-offs under
edits, which come from states that are not saved; the three-level chains; the noise floor; the
conditions `Dproj`, `Iproj` and `Iset` of the cross script and `--do usesites`; `check_readme.py`; the
figures; the provenance of the model files beyond their headers. Since then referee J has read the
chains, the noise floor, the conditions `Dproj`, `Iproj` and `Iset` and `--do usesites`, and the token
labels are checked for the three vocabularies by `src/check_token_labels.py`, which reads texts and loads
no weights. No referee has run a model for Part 3.

## Referee J (the sections of Part 3 that referee I had not read)

Referee J read, in the state of the working tree after commit `4a92ed48`, the four sections of Part 3
that were written after referee I's copy: the coordinate crossed between assignments, the inputs at their
use sites with the edit of an input's coordinate, the chains of three gates, and the paragraph on the
noise floor of the quantized models. The referee also read the check of the rows of a coordinate edit,
the three self-test cases added for referee I, and what I had changed for referee I's findings 2, 3 and
4. The section on other models, the summary, the short answer, "Limits" and "Checks" were being written
and were excluded. The referee loaded no model and recomputed from the saved states and the per-run result
files with scripts of their own. No number was wrong: each matched its table, the tables matched the
result files, a rerun of the chain analysis gave all 19,058 numbers of its result file again, and the
referee's own code on the saved states gave the read-off tables. The report has one statement of fact
that said more than its table (F1), five readings that went further than the evidence (F2 to F6), and
eight groups of smaller points. The referee's tooling did not let it write a file, so the report is its
final message, saved as delivered in `referee_J_report.md`. The scripts it cites were in the session's
scratch folder and are not in the repository. Where a number of the report is now in the README, I
computed it again with my table code and quote the table.

**F1 (statement of fact). A small change of a state need not change the rounding, and the largest change
was not the one quoted.** Accepted. The paragraph on the noise floor now says that a change "can change
the rounding downstream", gives the largest change at each of the three sizes (0.13, 0.27 and 0.15, with
means of 0.05, 0.04 and 0.06), and says that with the 8-bit file of the 0.5B model the smallest vector
leaves 8 of the 24 prompts unchanged. "A single run is uncertain by about a tenth of a logit" became "by
about a twentieth of a logit on average and by up to a quarter". Table `big_noise` has a new column with
the number of prompts that do not change. The sentence of "Limits" and the item of the method list that
quoted the old figure are changed to match.

**F2 (reading). In a chain of three gates the gate in the middle is never a stored value.** Accepted, and
it changes a heading and a conclusion. The section was headed "the first value is as clean as before, the
later ones are finished further on" and closed with "the variables appear one after the other at the ends
of their lines, in the order of the circuit". By the test the report applies everywhere else, one
threshold and a share above 0.9 under both gate words, v2 fails at all seven tokens and all saved layers,
which is the test that the 3B model's middle gate failed. The heading now reads "the first gate and the
output are stored as values, the gate between them is not". A new paragraph gives v2's best pair of shares
by token (0.71 / 0.86 at the newline of its line, 0.77 / 0.86 at the token that names it, 0.81 to 0.87 at
the later tokens, 0.89 / 0.91 with the operands' codes projected out), says where v1 passes (from layer
28) and that the output passes at the `:` of `answer` alone. (Referee K's b3 later corrected the layers
at which the output passes: layer 30 and from layer 37 on.) Table `big_chain` prints, per variable and
token, the saved layer at which the smaller of the two shares is largest; its values are the referee's.
The closing paragraph, item 6 of the summary and the sentence of the short answer are rewritten.

**F3 (reading). The edit of an input's coordinate reaches the answer without the gate.** Accepted. "The
edit, which can only reach the gate" is gone. A new paragraph gives the row that contradicts it: in "AND:
one → none" the gate's read-off stays (−0.03 and −0.12) and the answer falls by 1.20 ± 0.48 and
2.52 ± 0.62 logits, 0.45 and 0.63 of the real flip, as large a part as in the rows where an AND changes.
It concludes what the referee proposed, that part of what the answer takes from an operand passes through
the operand's token in the gate line without showing in the gate's read-off.

**F4 (reading). Two gaps in the argument that the gate is computed from the input's coordinate.**
Accepted, and both gaps were tested with new runs. (b) The edit of the first operand's coordinate was run in
the 24 cells where the last gate hides the middle gate, in which "at least two of the three inputs are 1"
changes in exactly the rows where the gate stays. The gate's read-off at the newline at layer 30 moves by
0.22 to 0.99 of a gap where the gate changes and by 0.12 at most where only the threshold changes (table
`big_cross`, file `lm_depth2_cross_coder14b_q5_coord_hidden.json`). With the open cells, each gate word
has now been run with each value of `c`. (a) A new condition, `Istep`, writes the prompt's own coordinate
plus or minus a fixed gap taken from `c`'s token in other placements, so what is written depends on
neither the other operand nor the gate word. It was run at both operands' tokens in the open and in the
hidden cells (`lm_depth2_cross_coder14b_q5_step.json` and the same hidden file). The pattern holds: at the
first operand's token the read-off moves by 0.32 to 1.16 of a gap where the gate changes against 0.20 at
most where it stays, and at the second operand's by 0.44 to 1.33 against 0.27. The referee's suspicion
about the second operand's token was right in one respect, which the README now states: there the flipped
prompt's coordinate differs by about two thirds as much in the rows where the gate stays as in the rows
where it changes (42.1 and 41.0 against 67.5 and 60.0), so the first edit wrote less where the gate stays.
The section has a new table and three new paragraphs. Its heading, item 2 of the summary, the short
answer, item 16 of the procedure and "Limits" now state the claim for the gate's read-off, quote the first
operand's token, and name the controls. Not done: a random direction at these tokens, and the same edits
on the forms with the same word twice, which the cautions of the section say.

**F5 (reading). The row "v2 stays" averages changes of both signs.** Accepted. The edit table of the
chain has a new column, the change of the logit difference counted in the direction of the value written,
with its standard error over prompts (table `big_chain` prints the groups with their counts). The new
paragraph says that v1 is written to 1 in 28 of the row's prompts and to 0 in 20, that a change which
follows the written value appears in the row's mean at a sixth of its size, and that the −0.01 and +0.01
of v2's read-off therefore bound such a change at about a tenth of a gap. For the answer it gives the
leak: +0.11 ± 0.02, +0.13 ± 0.03 and +0.07 ± 0.03 logits towards the value written in the three rows
where the answer should stay, against +0.02 ± 0.01, +0.00 ± 0.02 and +0.01 ± 0.02 under the control, a
tenth of what the edit does where the answer should change. "In every row the signs and the zeros are the
circuit's" is now said of the four rows in which v2 moves. I did not make the edit runs again to store
the read-offs prompt by prompt. "Limits" says that they are stored as means over a class of prompts.

**F6 (reading, small). Two statements about the control.** Accepted. "The answer does not move under any
of the three" became "under none of the three controls does the answer move towards the new answer", with
what the output's control does (−0.22 ± 0.03 and −0.22 ± 0.04 in the two classes of prompts, towards 0 in
both, which counts for the new answer in one class and against it in the other). "The largest change of a
read-off under a control is 0.15" is now said of the six read-offs of the table, next to the largest of
all twenty that were stored (0.60, v1 read at the `:` of `answer` under the output's control, a token
this control edits and at which v1 is not separated). The control table prints that column.

**F7 (minor). The paragraph on Dh, written for referee I's second finding.** Accepted. The referee
pointed out that among the hidden prompts the gate word is tied to `c`, so the gate's value there equals
a function that ignores the gate word (the two operands add up to more than `c`: "all three inputs are 1"
where `c` is 1 and "some operand is 1" where `c` is 0), and tested that alternative in the open prompts
with the same `c`. (My first wording of the example in the README named only the first of the two, which
referee K's a1 corrected.) `lm_depth2_tokens.py --do sep` now computes the pair
combination of the four assignments, (1, 1) − (1, 0) − (0, 1) + (0, 0), along Dh in the hidden and in the
open cells of each form, with two planted cases in the self-test, and table `big_tokens` prints it. At
layers 32 to 35 it is +41.8 to +49.7 in the hidden cells with an AND and −0.4 to +7.1 in the open cells
with an OR and the same `c`, and −11.8 to −19.3 against +3.1 to +12.4 for the other pair, so the
alternative fails there. By layer 46 the two members of each pair are alike (+86.7 against +58.8, −33.3
against −52.8), and the text says that Dh no longer depends on the gate word at that layer. My numbers are
not the referee's because the statistic differs: the referee fitted an AND shape and an OR shape to each
set of cells, and the pair combination is the first minus the second (at layer 32 in the open cells with
an OR, the referee's +5.7 and +6.1 and my −0.4). "D is below chance" is now said from layer 28 on. The
reason given for it covers layers 32 on; for layers 28 to 31, where the cosine is −0.08 to +0.34, the text
says that I have no explanation.

**F8 (minor). The unit of the read-off.** Accepted. The text says that the unit is the mean of the two
forms' gaps over all prompts of the other placements, that in the open cells an AND's two values lie 1.07
units apart and an OR's 0.72, and that the comparison of an edit with its real flip does not depend on the
unit. Table `big_cross` prints the two distances at the four layers under each table of the edit.

**F9 (minor). "0.13 of a gap at most" was one token and one layer.** Accepted. The sentence now gives the
margin over both tokens and the four layers: the largest change in a row where the gate stays is 0.24 of a
gap, the smallest in a row where it changes 0.42.

**F10 (minor). Wording in the same two sections.** Each is changed where it stood. "Fourteen layers
later" became "fourteen layers after the edit starts". The comparison of the coordinate with the whole
state gives the OR rows as well (−2.07 against −2.31, and +1.46 against +3.12, under half). The largest
changes with a prompt's own values written back are said to be the largest of 8 runs in the first two
cells. "By 0.31 to 0.43 of a gap at layer 30" names the newline. The standard errors of the coordinate
cross are said to be over the 12 cells of a form, and the closing swap numbers to be means over 4 pairs.

**F11 (minor). The use sites.** Accepted. "Absent up to layer 10" became "weak", with the AUC of 0.70 to
0.80 that one threshold already reaches there. "Full size at layers 26 to 28" became "most of its size",
with the 74.5 of layer 30. The AUC of 1.00 from layer 24 on is said to be after centring each placement;
`--do usesites` now also computes it with nothing subtracted (1.00 from layer 24 to 42, and 0.88 to 0.97
at layers 44 and 46 for the middle gate's two operands), and table `big_usesites` prints those rows.

**F12 (minor). The wrapper checks.** Accepted. Both places now say that three of the six checks that fail
with the 8-bit file are equal in exact arithmetic and that the other three write back a state that the
check keeps in 16 bits. "Checks" says that the refusal of rows that are not orthonormal is in the
llama.cpp wrapper only and that the wrapper of Part 2 still accepts any rows.

**F13 (minor). The self-tests.** Accepted. The case whose bounds the referee found fitted to one draw is
now repeated over 20 more draws with bounds that hold in all of them (shares between 0.477 and 0.692, the
largest cosine 0.066; the test asks for a share below 0.8 and a cosine below 0.1). The chain self-test
has a negative case: a count of v2's operands next to v2's value, which one threshold separates
completely (AUC 1.000) and which must not pass as a stored value (shares 0.860 and 0.860).

**F14 (minor). Other.** "With an OR they nearly are" is now said of the input lines' three numbers, with
the gate lines' described separately (small throughout, smallest where the input lines say both). The
path to the llama.cpp source that I had given the referee was wrong, and nothing in the repository
depends on it.

**What the referee did not review, and what nobody has.** By the report's own list: anything that needs a
model run (the edits, the noise-floor runs, the wrapper checks, the own-value write-backs, of which the
referee read the records only); which product path of llama.cpp runs on this machine; the input edits
outside the 24 open cells, which had not been run; the chain's read-offs prompt by prompt, which are not
stored; a second draw of any random control; the files and README parts excluded above; and referee I's
findings other than 2, 3 and 4. Since then the input edits were run in the 24
hidden cells and with a fixed step (F4 above), and referee K read the passages changed for this report
other than those of F4, which did not exist yet.

## Referee K (eleventh review: the Part 3 text that no referee had read)

Referee K read a frozen copy of the README: the section on the other models, the forms with the same word
twice in the cross of the routes, the list of findings at the head of Part 3, the short answer's
paragraph on the larger models, items 14 to 17 of the procedure, the paragraphs of "Limits" and "Checks"
on Part 3, and what I had changed for referee J. The referee loaded no model and no saved states, and
recomputed from the result files. The report is `referee_K_report.md`; its line numbers are those of the
frozen copy. No decimal disagreed with its table. Three statements of fact were wrong, nine readings said
more than their evidence, and there were sixteen minor points.

**a1. The example function in the Dh paragraph is wrong.** Corrected. "All three inputs are 1" equals the
gate's value in five of the eight hidden assignments, not in all. The README, the header of the check in
table `big_tokens`, and the docstring and a comment of `src/lm_depth2_tokens.py` now name the function
that the self-test plants: the two operands add up to more than `c`, which is an AND of the operands
where `c` is 1 and an OR where `c` is 0. The check itself was right and is unchanged.

**a2. "About two thirds" for the threshold's read-off in the hidden cells.** Corrected to the referee's
enumeration: one half for "at least two of the three inputs are 1", five eighths for a count of the three
inputs. The sentence says that both numbers are by enumeration of the eight hidden assignments.

**a3. "The edit adds about one" step.** Corrected in three places. The chain section and "Limits" now say
that the edit's own vectors sum to about two steps if each layer's addition is carried on unchanged (the
tenth referee's calculation), against about 4.6 for the random direction over 21 layers, and nearly three
against about two over the 7 layers of the output's edit. The header of the chain's edit table says the
same. I did not recompute referee J's sums.

**b1. The forms with the same word twice do not "give the read-off again" where a last AND hides an AND.**
Accepted and taken further. The classes script now stores the areas with each form centred and within the
open and the hidden prompts, and the levels by the value of `c`; table `big_models` prints them in two
new tables. The README has a new paragraph in the read-off section and a rewritten paragraph in the
section on the other models. They say that the read-off of an AND depends on the third input in the
mixed forms too (at the newline, share 0.97 to 0.98 with `c` at 1 and 0.82 to 0.89 with `c` at 0; the two
values 60.0 apart against 32.0 at layer 30), that in AND>AND the share is 0.96 to 0.98 where the last gate
is open and 0.66 to 0.78 where it hides the gate, with the two values a quarter as far apart, and that
part of the loss goes with `c` at 0 and part with the last gate. The hidden-cell area that the referee
could not compute for these forms is now in the table (0.95 at the token naming the gate). The summary
item on the gate's read-off carries the qualification. I did not find out what sets the all-zero prompt
apart with `c` at 0, and the README says so.

**b2. The direct route does move with the gate words.** Accepted. The two sentences are replaced, and a
new paragraph sets the four forms side by side (one-operand level 0.48, 0.68, 0.71 and 0.86), says that
each gate word moves the level by about a fifth of the way and that the two shifts cancel in the mixed
pair, and draws the twin the referee names for AND>AND. "Tally" is gone from the 3B paragraph: the 14B
model "sends something cruder than the gate's value", and the 3B's 0.51 to 0.59 are marked as from the
mixed forms. The sentence at the referee's lines 2244 to 2247 and the "one thing does change with the
form" sentence are rewritten to cover both same-word forms.

**b3. The chain's output does not pass "from layer 30".** Corrected: it passes at layer 30 by a hair
(0.90 and 0.94) and from layer 37 on, and at layers 31 to 36 the share under an AND is 0.86 to 0.89 with
an AUC of 1.00. Table `big_chain` now has a column with every passing layer and a sentence for the layers
between the first and the last that fail. The README notes that the layers that fail are the layers of
the output's edit.

**b4. "Holds the variables", "every variable I looked for".** Accepted. The heading of the short answer's
paragraph, the first sentence of Part 3 and the closing paragraph of its summary now except the second
gate of a chain.

**b5. "The answer to the question changes with the size of the model."** Accepted. The sentence now says
that the answer differs between the 3B models and the two models of 14B to 15B parameters, and the
section on the other models keeps "four models are too few for a rule about size".

**b6. Phi-4 does not have "the same split by gate word".** Accepted. The section now says that an AND's
value has a direction of its own in both models and an OR's only in the 14B model, with the numbers along
VO at both tokens (0.86 at most at the newline; one layer at 0.90 and 0.85 to 0.89 at layers 22 to 38 at
the token naming the gate), and table `big_codes` prints, for every file, the layers at which the own
share passes along VA and along VO.

**b7. The 7B model does not stand "between" the 3B and the 14B by the test.** Accepted, and the check the
referee could not run was run. With each form centred the 7B's area at the newline falls from 0.98 to
0.87, where a count of the operands gives 0.88 (table `big_models`, second table). The heading now says
that the 7B model does not hold the value, and the paragraph ends: the read-off is a tally of the
operands that is shifted with the gate word and bent towards the gate's value, and it is not the value.

**b8. Dh is evidence in the hidden prompts only.** Accepted. The paragraph now says that the code along Dh
is the pattern of a value held in the hidden prompts only, with the referee's numbers for the open
prompts (under a third of the pattern with an AND, none with an OR; areas 0.91, 0.91, 0.83 and 0.75 at
layers 32 to 35 against 1.00).

**b9. The claim that referee J's fourth finding questioned stood in more places.** Accepted. The two
control runs were finished after this report (F4 under referee J above), and each place is rewritten from
them: the closing paragraph of the summary of Part 3 ("for an input the gate's read-off follows two fifths
to nearly all of the way"), the sentence that points to the section on the inputs (the edit was run in the
hidden cells as well), item 16 of the procedure, the sentence of "Limits", and the body under the heading,
which now speaks of the gate's read-off. The range in the short answer, in item 2 of the summary and in
item 16 is now that of the first operand's token alone: 0.45 to 1.08 against 0.08 at most in the open
cells, as the referee computed, and 0.22 to 0.99 against 0.12 at most in the hidden ones.

**Minor points.** (1) The "from layer N" statements of the section on the other models now list the
layers ("20 to 24 and 26"; "28 and 30 to 33"). (2) The 3B's cosine is now quoted over all layers (0.48,
with areas 0.86 and 0.90). (3) Both exceptions are in the text: the token naming `c` passes at layers 29
to 35 in the 14B model and at none in Phi-4, and the last token's shares along D pass at layers 21 to 39
in Phi-4, which the paragraph on the output explains. (4) The sentence on coarser weights now says that I
did not test it and gives my expectation as one. (5) Summary item 5 and the short answer now say that the
coordinate was written at `answer` and its `:` together and give 0.890 of the way, 46 of 48 and 110 of
110. (6) "Two layers later" is replaced by "from the same layer". (7) "Changes the answer" is replaced by
the shift in logits and the tenth of the answers that change. (8) "Almost only" is replaced by the two
numbers. (9) The five leftovers are rewritten: Part 3's first sentence, "all of this is one model", the
192 prompts of two forms, the other families of models, and the class sizes (13 to 48 for the first
gate's edit, 24 to 57 for the other two). (10) "Mostly the direction of the output" now gives the cosine
at four layers (0.48, 0.62, 0.77, 0.91). (11) The sentence on what the gate lines add in OR>AND gives the
three numbers. (12) The sentence on one direction per layer is limited to the layers quoted, with the
cosines at layer 46. (13) A new check, `src/check_token_labels.py`, prints the token texts at each of the
31 labels for every two-level prompt and for each model file, Phi-4's included
(`verification/check_token_labels.txt`: all pass; 43 tokens per circuit block in the three vocabularies).
It reads vocabularies only. (14) The count of self-test lines is corrected (14 lines, 13 cases, six of
them without a stored value). (15) The closing paragraph of "Checks" no longer says that I compared
numbers of passages that did not exist at the freeze; it lists what was written after it. (16) "0.04 or
less" is now "below 0.05".

**What the referee did not review, and what nobody has.** Referee K loaded no model and no saved states.
The report lists as not covered: the form-centred area for the 7B model and the area within the hidden
cells of the same-word forms (both now computed by my code and printed), referee J's step sums, tables
`big_swap` and `big_dir_edit` against `tables.md` directly, most of the code, and the passages that were
placeholders at the freeze. No referee has read what I wrote after this report: every passage named
above, the new tables of `big_models`, `big_codes` and `big_chain`, the two control runs on the input
edit, the edits on Phi-4 and its token map, and `check_token_labels.py`. I compared each new number with
the table output myself. (Added later: referee L then read the two control runs, Phi-4's token map
and the edits on Phi-4; see the next section.)


## Referee L (twelfth review: the runs of Part 3 that no referee had read)

Referee L read a frozen copy of the README and the result files and saved states behind three sets of runs
that only I had read: the two control runs of the input edit on the 14B model (hidden cells, fixed step),
Phi-4's states at every token, and the edits on Phi-4. It also read the summaries that rest on them and
sampled my responses to referee K. The referee loaded no model and recomputed from the result files and
the saved states with its own code. The report is `referee_L_report.md`; its line numbers are those of the
frozen copy. Every number of the two control runs and of the Phi-4 passages reproduced. Three statements
were wrong, six readings said more than their evidence, the referee gave one lead, and there were three
findings in the code and eleven minor points. Three sets of runs were made in response (below), and the
tables gained the measures the referee used, so that each of its numbers that the README now quotes is
printed by my code.

**2.1 "Nearly all of the shift comes from one cell."** Corrected to seven tenths of the shift and six of
the seven changed answers (0.70 of the summed shift). Table `big_dir_edit` now prints the open cells one
by one for both models and for the random direction: mean shift, part of the summed shift, answers
changed, and the shift by the number of operands at 1. It reproduces the referee's table. The section now
also says what the referee saw in the second cell: where an AND at 0 is written to 1, Phi-4 has the 14B
model's pattern at about three tenths of its size (+0.91 with one operand at 1 and +0.09 with none,
against +3.13 and +0.08). The sentence that the coordinate "decides the answer in one cell and little of
it in the others" is reworded accordingly, in the section, the short answer and item 7.

**2.2 The output coordinate is not "written over".** Accepted: the numbers I had read did not show it.
The stored ratio divides by the unedited difference at each layer, which keeps growing after the edit
ends, on a direction that turns. I removed "writes it over", "written over", "gone", "lose part of it" and
"does not stay where it is written" from the section, the short answer and item 7, and rewrote the
corresponding sentence about the 14B model ("the coordinate stays where it was put"). The direct test
that the referee named was then run, and in one of four cases it shows a partial taking back, as described
at the end of this item. `src/lm_depth2_swap.py` now stores the
read-offs in the state's own units, and table `big_swap` prints, for each token at which a condition
writes the output's coordinate: the unedited difference and its growth since the last written layer, the
edited run's difference, the ratio, the ratio that a vector left in place would give, and the cosine of
the layer's direction with that of the last written layer. My numbers agree with the referee's table
(8.6 written, then 6.0, 4.8, 6.5, 11.0; growth 18.25; and so on). The referee named the direct test: what
is read later on the direction along which the coordinate was written. The script now stores it
(`on_end_dir`), and the four conditions that write the output's coordinate were run again for it (three
on Phi-4, one on the 14B model). The second runs reproduce the first: the logit differences are identical
and every other stored number agrees to 1e-13. The test gives a more mixed answer than either the first
version or the report. At Phi-4's `:` all of what was written through layer 21 stays (0.94 to 1.04 of it
at the later layers). At `answer` 0.59 of it is there at layer 38, where the unedited difference on that
fixed direction has itself fallen to 0.75. At the last token, of what was written through layer 21, 0.84
to 0.96 stays; of what was written through layer 18, 0.73 is there at layer 20, 0.48 at layer 25 and 0.45
at layer 38, while the unedited difference on that direction grows to 1.69 times its size. So the report's
"nothing is removed" holds for three of the four token-and-window cases, and at the last token after layer
18 about half of the written coordinate is taken back. (Corrected later: it holds for two of the four,
the `:` and the last token over layers 12 to 21. At `answer` 0.59 is left where the model's own difference
has fallen to 0.75, as the sentences above say. Referee M found the count wrong; see 2.2 in the next
section.) The README says both, and says that the first
version's numbers (0.36 and 0.07) were the wrong measure of it. In the 14B model the edited run reads
0.98 to 1.04 of the amount written at `answer` and 1.05 to 1.47 at the `:` on the fixed direction, as the
paired prompt's own difference does (1.00 to 1.07 and 1.06 to 1.48): the later layers build on the written
coordinate as on the model's own. The rerun also stored the 14B model's last-token read-off under this
edit, which the first run had not: 0.37 of the difference between the two prompts at layer 40 and 0.85 at
layer 46, against 0.12 at Phi-4's layer 38.

**2.3 "What the last token holds along D is the output."** Corrected. With an AND in the middle the last
token of Phi-4 holds the AND's own value as well: its share is 0.90 to 0.96 in the prompts where the last
gate hides the AND, where the output is 1 whatever the AND is, against 0.32 at the best layer of the 14B
model's last token. The paragraph now says so and no longer quotes the pooled area of 0.39, which mixes
two forms whose hidden prompts have different outputs.

**3.1 The specificity argument for the input edit.** Accepted. The pattern over the rows does not show a
write: an edit that removed the operand's value would give the same rows. The sentence is replaced, in
the section (the paragraph "Does the edit write a value, or only disturb the token?", which stands where
the first of the "Three cautions" stood), in "Limits", in item 2 of the head of Part 3, in the short
answer and in item 16 of the procedure, by the referee's test, whether the two edited prompts pass each
other, and the exception is named (the first operand's coordinate under an OR in the hidden cells, 0.87 ±
0.05).
Table `big_input_summary` prints the measure for every condition, form, read-off token and layer; it
reproduces the referee's seven rows. The control that the referee found missing was then run: the same
step with the same signs along a random direction orthogonal to the input's direction, in the open and in
the hidden cells (`Irand`, `Irandl` in `src/lm_depth2_cross.py`; results in
`results/lm_depth2_cross_coder14b_q5_rand.json` and `..._rand_hidden.json`). Held over the layers, the
random direction moves the gate's read-off by 0.12 of a gap at most in any row and gives a measure of 0.02
to 0.23, where the edits give 1.28 to 2.09 at the newline at layer 30. With a new direction at every
layer, which displaces the state further than the edit does (2.22 steps against 1.27 at layer 30), the
read-off of an AND rises by 0.14 to 0.40 of a gap in the one row where writing the operand to 1 would turn
the AND on, no other row moves by more than 0.08, and the measure is 0.06 to 0.28. So the referee's point
is borne out, that a disturbance can produce rows of the right kind, and the disturbance does not make the
two prompts pass each other. Each control is one draw, and neither is a direction that carries something
else about the operand; the README says so. The table also prints how far each fixed-step edit displaces
the state if every layer's addition were carried on (`carried_steps`: 1.27 steps at layer 30 for the edit,
1 for the held direction, 2.22 for the new direction at every layer).

**3.2 The fixed step's pattern was shown at one token and one layer.** The margins over both read-off
tokens and the four layers are now in the text for each control run, with the narrowest case named: with
the step at the second operand's token, the read-off of an AND with `c` at 0 moves at the token naming the
gate by up to half a gap in the direction of the written value in rows where the AND does not change. The
summaries now quote the range over both operands' tokens (0.32 to 1.33 against 0.27), and the text says
once that the statements are about means over 12 cells and that single flips overlap.

**3.3 The comparison with the 14B model is not like for like.** Accepted. The section now says that in
Phi-4 both edits at `answer` and its `:` act after the last token already holds the output, gives the
referee's evidence from my table (the last token's read-off does not move while the two tokens are held),
and reports the like-for-like edit, which was then run: the whole state of the two tokens from layer 12,
before the last token passes. It gives 0.469 ± 0.024, against 0.443 from layer 21. So the two models
differ in what the two tokens carry and not only in when the rule edits them. With the two tokens' whole
states taken from the paired prompt from layer 12, the last token's read-off of the output has moved by
0.03 of the difference between the prompts at layer 18 and by 0.09 at layer 25. A third new run takes the
whole gate lines from the paired prompt: the answer goes 0.710 ± 0.047 of the way (0.54 in the 14B model),
and the last token's read-off of the output has moved by 0.66 to 0.71 from layer 18 on. The section now
says that Phi-4's last token takes its early code of the output from the gate lines and not from the two
tokens before it.

**3.4 The follow-ups were not labelled in the summaries.** The short answer, item 7, the section's
conclusion, the closing paragraph on the four models and "Limits" now say which edits on Phi-4 were fixed
by a rule in advance and which were chosen after results had been seen. The comparison of 0.537 with the
14B model's nine tenths is gone: the like-for-like number is 0.198, and the 14B model has no counterpart
to the three-token edit. "Over both windows" is replaced by "each over layers 12 to 21". (Corrected later:
when this response was written, the section's conclusion and the closing paragraph on the four models did
not carry the label, as referee M found. They do now. And two of the five follow-up conditions were chosen
after the read-offs and before any edit had finished, not after results; see 2.3 and 2.4 in the next
section.)

**3.5 "About half" is the mean of two different results.** The conclusion and the summaries now give the
two directions: towards 1 the three-token edit takes the answer 0.94 and 0.71 of the way and changes 21
of 22 answers; towards 0 it takes it 0.09 and 0.41 of the way and changes 3 of 22. Table `big_swap`
prints the split for every condition at the answer tokens, in both models.

**3.6 "No one place", "at no one token", "does not keep the output by itself".** Reworded to what was
tested and not found. The section lists what was edited and names three things that were not: the last
token's whole state, the tokens of the last gate's line taken alone, and the gate's value coordinate at
the last token. The edit the referee named to separate tokens from
layers, the last token alone over layers 12 to 21, was run. It gives 0.217 ± 0.038: the three further
layers raise the last token's own part from 0.039 to 0.217, and the two earlier tokens raise it from
there to 0.537. "Staged at one token in the 14B model" now says that the read-off passes at the `:` and
that the edit was at `answer` and its `:` together.

**3.7 A lead on what Phi-4 has in its place.** The section now states the lead as the referee's and as
untested: Phi-4's last token may read the gate's value itself and form the output there. The new runs
add that the last token's early code of the output follows the states of the gate lines and not those of
`answer` and its `:`, which fits the lead and does not test it. The edit of D at the last token was not
run.

**Code 1. `run_all.sh` line 246 fails as written.** `--model` and `--cache` are no longer required
arguments of `src/lm_depth2_swap.py`; they are asserted when edits are run. The line now works as
written.

**Code 2. The input edit's direction is held out by input line, not by placement.** The README sentence
at the fixed step, the docstring and the table text now say "in the same placements as the direction",
and the paragraph that introduces the edit says that these are 8 of the 12 placements, the edited
prompt's own among them.

**Code 3. The Phi-4 swap conditions were in one call.** `run_all.sh` now has the calls as they were made.

**Code 4** lists code paths that do what the text says; nothing to change.

**Minor points.** (1) The short answer and item 7 give both tokens' first layers (17 at the token naming
the gate, 20 at the newline). (2) The second operand's shares are described as around the level of a
count and below it at the earliest layers. (3) The downstream read-off at the newline of the last line is
given at the tabulated layers and at its largest (0.91 at layer 33), with the random direction's 0.20
there; table `big_dir_edit` prints the range over all layers. (4) The 14B model's cosine is given with
its layers (30 to 46). (5) "Of the gap" is replaced by the difference between the two prompts. (6) VO is
said to pass at one layer only just. (7) "About two thirds and about half" is replaced by the two ranges.
(8) The coordinate differences are marked as taken at layer 30. (9) The one-operand levels are marked as
taken at layer 21. (10) The OR's dependence on `c` is added. (11) The random direction's sum is given for
the 24 layers of Phi-4's value edit as well. (Corrected later: the figure given, about five steps, took
the step as equal at every layer. With the stored steps it is 2.80 to 3.74; see 2.5 in the next section.)

**What the referee did not review, and what nobody has.** The referee loaded no model. Its report lists
as not covered: the read-offs under edits (the edited states are not saved), the `big_*` table functions
line by line, the timing of the window rules, lines 2916 to 2972 of the frozen copy apart from the 7B
spot check, the chain numbers, `check_readme.py`, and most of `verification/responses.md`. No referee has
read what I wrote after this report: every passage named above, the three sets of runs made in response,
the new code in `src/lm_depth2_cross.py` and `src/lm_depth2_swap.py`, and the new tables. I compared each
new number with the table output myself. (Added later: referee M then read these passages, the result
files of the three sets of runs, the new code and the responses above; see the next section.)

## Referee M (thirteenth review: the changes made after referee L)

Referee M read a frozen copy of the README with a diff of what I had changed for referee L, my responses
to referee L, and the code added to `src/lm_depth2_cross.py`, `src/lm_depth2_swap.py` and
`src/report_tables.py`. The referee loaded no model and recomputed from the result files and the saved
states with its own code, among other things the read-off on the fixed direction that the swap script now
stores. The report is `referee_M_report.md`; its line numbers are those of the frozen copy. Every number
that can be recomputed reproduced, and the referee found no defect in the new code that affects a result.
Five statements were wrong or unsupported, none of them a headline number. Of six readings the referee
examined, three said more than the runs carry and a fourth was overstated in one summary. There was one
finding in the code, one in a docstring, and four minor points. In response the tables gained what the
referee computed, so that each of its numbers that the README now quotes is printed by my code, and one
set of runs was made: both random-direction controls of the input edit with a second draw of the
directions.

**2.1 "The two routes combine much as in the 14B model."** Wrong with an OR in the middle, and corrected.
Table `big_swap` now splits every condition by the direction of the edit, not only the edits at the answer
tokens, and prints the split pooled over the two forms as well. It reproduces the referee's four numbers:
Phi-4 0.92 ± 0.03 towards 1 and 0.28 ± 0.08 towards 0, the 14B model 0.34 ± 0.09 and 0.33 ± 0.07. The
counts of answers differ from the referee's in what they count: the table counts the pairs that the model
answers correctly on both sides (10 of 10 and 2 of 10 on Phi-4), the referee all 12. The paragraph now
puts the two models side by side. With an OR in the middle a 1 on either route is close to enough for
Phi-4's answer, where the 14B model's two routes add. With an AND the two models are alike towards 0 (0.79
in both) and differ towards 1 (0.81 ± 0.08 against 0.57 ± 0.12). The paragraph also says that these
statements about Phi-4 rest on the six ordered pairs of assignments per form that a swap between two
prompts gives, and not on a cross of all assignments.

**2.2 "At `answer` and its `:` ... the later layers leave the written coordinate in place."** Wrong for
`answer`, as my own section says. The paragraph on referee L under "Checks" now reads: in place at the `:`
and at the last token over the longer window; at `answer` 0.59 of it is left at layer 38, where the
model's own difference on that direction has fallen to 0.75 of its size; about half is taken back at the
last token after layer 18. My response 2.2 to referee L said "three of the four token-and-window cases".
It is two, and a note at that response says so.

**2.3 Response 3.4 to referee L claimed labels in two places that did not have them.** Right. The
section's conclusion now starts from the two edits that were fixed in advance and says that the rest comes
from runs chosen later, three of them after the first results were known. The closing paragraph on the
four models says that the early code follows the gate lines "by a swap that was not fixed in advance". A
note at response 3.4 records that its claim was false when it was written.

**2.4 "Chosen after the read-offs and the first results had been seen."** The file times support only
"after the read-offs", as the referee found, and I checked them again: `scratch/big_queue20.sh`, which
holds the two conditions, was last written at 10:57:35, and the first edit of Phi-4 finished at 11:15:00.
The section and "Limits" now say that these two were chosen after the read-offs had been seen and before
any edit had finished, and that the other three were run after referee L's report, when the first results
were known. The paragraph on referee L under "Checks" no longer says "after the results had been seen".

**2.5 "About five steps."** The figure was the root of the number of layers, which takes the step as
equal at every layer. `src/lm_depth2_dir.py --sizes_only 1` now computes, from the directions and steps of
the run and its own draw of the random directions, how far each edit displaces the state if every layer's
addition is carried on, and stores it in the result file; table `big_dir_edit` prints it. For Phi-4's
value edit the random control sums to 2.80, 3.74 and 3.20 steps of the last layer at the three tokens (the
referee: 2.8, 3.7 and 3.2) against 1.37, 1.62 and 1.51 for the edit. For the 14B model's it sums to 3.25,
4.43 and 3.83 (the referee: 3.3, 4.4 and 3.8) against 1.47, 1.83 and 1.59. The referee's 1.35 to 1.50 for
Phi-4's edit comes from its own directions; mine are the held-out directions and steps that the run used.
"Limits" gives these numbers in place of "about 4.6" and "about five", and says that the figure for the
chain edits is still the tenth referee's, which takes equal steps. The two result files are otherwise
unchanged (compared key by key with the copies made before).

**3.1 "So these edits write a value."** Accepted in all its parts, and the three things the referee
names as settling it were done: the tables print the measure net of the rows where the gate stays, a
second draw of the controls was run, and the larger control was run at the second operand's token. The
conclusion now stands where it holds net of the leak, which is at the end of the gate's line and, at the
token naming the gate, from layer 30 on.

*The measure also counts the leak.* Table `big_input_summary` now prints, beside each measure, the same
measure with the movement of the two flips in which the gate stays taken from the numerator (the flip
written to 1 less the flip written to 0, same denominator), pooled over the cells of a form and counted
cell by cell. It reproduces the referee's numbers: 1.26 ± 0.07 to 1.94 ± 0.08 for the fixed step at the
newline at layer 30 and 1.13 ± 0.06 at the least over the four layers; 1.20 to 1.54 for the coordinate
edits in the open cells; 1.17 ± 0.07 and 1.00 ± 0.09 for the first operand's coordinate in the hidden
cells; at the token naming the gate at layer 28, 1.04 ± 0.07, 1.06 ± 0.12 and 1.10 ± 0.07, and 1.22 or
more from layer 30 on. The count by cell is mine. Net of that part the fixed step is above 1 in 8 to 12
of the 12 cells of a case at the newline at layer 30, where the uncorrected measure is above 1 in all 12
in seven cases and in 10 in the eighth. One cell has no measure at one token and layer, because its two
unedited prompts lie in the wrong order there by 0.002 of a gap (hidden cells, OR in the middle, first
operand's pair, token naming the gate, layer 28). The table names it, counts that entry out of 11 and
keeps the cell in the pooled measures. The section has a new paragraph that defines the subtraction,
gives these numbers and limits the conclusion as above. It says that at the token naming the gate at
layer 28 three of the eight cases of the fixed step cannot be told from 1.

*The controls cannot bound the leak.* The section and "Limits" now say so: the controls' directions are
orthogonal to the input's direction, and the rows in which the gate stays are what measures that part.

*What the controls show, with a second draw.* Both controls were run again with other directions
(`--seed 1`; the two calls are in `run_all.sh`), at both operands' tokens, in the open and in the hidden
cells. The unedited runs of both halves reproduce the saved logit differences (largest difference
0.0000). The section says that the open and the hidden cells of a draw share their directions, as the
referee found, and that the second draw is the only repetition. What the two draws give:

- Pooled over the cells of a form, over both draws, both read-off tokens and the four layers, the measure
  is 0.02 to 0.24 for the smaller control and 0.06 to 0.39 for the larger, and 0.00 to 0.30 and 0.08 to
  0.47 net of the rows where the gate stays. The fixed step gives 1.15 ± 0.06 at the least, and 1.04 ±
  0.07 net.
- "No control cell passes" does not hold as a statement about every cell. Of the 2,684 entries of the
  controls (a cell at one token and one layer) two are above 1: one of the second draw at 1.14 before
  the subtraction, and one of the first draw at 1.18 after it (0.46 before it; the referee's largest
  single cell, 0.85, is the largest of the first draw before the subtraction, and my table has it). Both
  are hidden cells with an OR, read at the token naming the gate at layer 28, where the two unedited
  prompts lie a tenth of a gap apart, and no read-off in them moves by more than 0.108 of a gap. The
  table prints both and the section reports both.
- The row that the larger control moved in the first draw moves again with other directions: by 0.13 to
  0.21 of a gap in the open cells (first draw 0.15 to 0.27) and by 0.14 to 0.29 in the hidden cells (0.14
  to 0.40). So it is what a disturbed operand at 0 does beside a 1 and not what one draw's +r does.
  Within a draw the sign still goes with the operand's value. The opposite assignment was not run, and
  the section says so.
- At the second operand's token the larger control does more than at the first. In the open cells it
  moves all four rows in which the gate changes towards the real change, three of them by 0.07 to 0.33
  of a gap. It also lowers the read-off of an AND by 0.08 to 0.16 in the row of the leak, where the step
  lowers it by 0.24 to 0.50 at the token naming the gate. So a part of what I had called a leak of the
  written value may be what any disturbance of that token does; the section puts it at a third to a half
  of that fall. The rise in the opposite row (0.38 to 0.45 under the step) has no counterpart under a
  control. With this condition the referee's "no control lowers a read-off by more than 0.12" becomes
  0.19.
- "A disturbance of the token can produce rows of the right kind" no longer rests on one row of one
  draw, and has a size: rows at up to a third of the real change, and a measure under a half.
- Writing a prompt's own values back along the random directions changes the logit difference by 0.03 to
  0.21 in thirteen of the fourteen control runs and by 0.63 in one (the smaller control at the first
  operand's token, second draw, open cells). The section reports it.

*Summaries.* The short answer now gives the net figure (1.26 to 1.94) and names the end of the gate's
line. Item 2 of the head of Part 3 and item 16 of the procedure give both figures with the token and
the layer. All three quote both controls: 0.39 at most, 0.47 net of that part, and 0.40 of a gap as the
largest movement of a row.

*Not done.* The opposite sign assignment within one draw, a control direction that carries something
else about the operand (its name or its line), and more than two draws. The first operand's coordinate
under an OR in the hidden cells still does not show a write (0.87 ± 0.05, and 1.00 ± 0.09 net), which
"Limits" states.

**3.2 "A 1 on the output's coordinate is nearly enough, and a 0 is not."** The section has a new
paragraph after the numbers. With an OR in the middle every edit on Phi-4 has the asymmetry (the gate
lines 0.92 against 0.28, the value coordinate 0.48 against 0.01), and the paragraph gives the referee's
reason: every edit towards 1 starts from the prompt with both operands at 0, and every edit towards 0 from
a prompt whose untouched input lines say that an operand is 1. With an AND it belongs to the coordinate
(0.71 against 0.41, where the gate lines give 0.81 and 0.79 and the whole states of the two tokens 0.59
and 0.50). The paragraph also says that the coordinate was held through layer 21 of 40, that the three
tokens read 0.56, 0.59 and 0.58 of the way at layer 38 pooled over both directions, and that the runs
therefore do not say whether the later layers put a 1 back or the answer is read elsewhere. The short
answer, item 7 and the section's conclusion now carry the window and the remark on the OR. None of the
three runs that the referee names as settling it was made: the read-offs by direction, the coordinate held
to layer 38, and a cross by assignment. "Limits" lists them as not done.

**3.3 "About two thirds from the gate lines."** The paragraph now says that the two thirds is pooled over
both directions, under which the answer goes 0.86 ± 0.05 of the way towards 1 and 0.56 ± 0.07 towards 0
(table `big_swap` now prints both), and that the swap does not say where in the gate lines the code is
formed. It reports the referee's own test at the newline of the last gate's line in words, because no
table of mine prints it, and says that swapping each gate line by itself was not run. Item 7 and the
section's conclusion say that where in the gate lines the code is formed was not separated.

**3.4 "Not one of timing."** The section now says "as far as the two starting layers that were run show
(21 and 12)". The short answer's "show ... where the rest comes from" is replaced by "point to the gate
lines for part of the rest".

**3.5 "About half is taken back."** The sentence now adds that this is one window at one token, pooled
over both directions of the edit.

**3.6 Fixed in advance.** Supported; nothing to change.

**Code. The branch for answer-token edits skips a self-check.** The sentence under "Checks of Part 3" now
says that every swap run that reads the gate lines writes them back onto themselves, and that the two
processes that ran answer-token edits a second time skip that check and write the answer tokens' stored
states back instead. The docstring of `Irandl` in `src/lm_depth2_cross.py` no longer says "about the
square root of the number of layers"; it gives the two figures that the script computes.

**Minor points.** (1) The four ranges are marked as taken at the layers the tables show. (2) "The four
coordinate edits were run a second time" is now three of Phi-4's four and the 14B model's, and "each in a
new process" is two processes, one per model. (3) The sum of the parts is given by form: with an AND the
three tokens carry more than their parts (0.56 against 0.12 and 0.22), with an OR the parts add up (0.51
against 0.33 and 0.18), with the remark that the windows of the two edits differ. (4) "About three fifths"
is now "between a half and three fifths".

**What the referee did not review, and what nobody has.** The referee loaded no model, so the values
stored by edited runs are as the runs left them. It did not execute `src/report_tables.py` or
`src/check_readme.py`, and it did not read the unchanged sentences inside the passages it was given. No
referee has read what I wrote after this report: every passage named above, the second draw of the
controls, the code added to `src/lm_depth2_dir.py` and `src/report_tables.py`, and what the tables newly
print (in `big_input_summary` the net measure, the counts and the largest single cells by cell, the
second draw and the list of control entries above 1; in `big_swap` the split by direction for every
condition; in `big_dir_edit` the carried sizes). I compared each new number with the table output
myself.

## Referee N (fourteenth review: the saved-state half of Part 4, before it entered the README)

Referee N read the first draft of the first half of Part 4 (the description of the saved states without
an assumed direction), the tables printed for it, and `src/lm_depth2_geom.py`, `src/lm_depth3_shares.py`,
`src/check_shares.py` and five table functions. The referee loaded no model, checked the labels of every
prompt against its text, and recomputed a sample of every kind of number from the saved states with its
own code. The report is `referee_N_report.md`. It exists in two versions: the first is in commit b203eacc;
the second corrects the first in place, because the referee found that some of its own evidence was
produced by construction, and adds finding 24. The file in the repository is the second version, and the
responses below are to it. The referee found no wrong number and no bug in a code path. It found 5 errors,
13 weak points and 6 minor ones in what the numbers were said to show. The half was rewritten from the
start in response, so the "draft lines" of the report are those of a text that no longer exists; the
README's Part 4 was written after this review, and no referee has read the rewritten half.

**1. The test of Parts 1 to 3 was misdescribed, and it does not pass for the functions the circuit never
computes.** Right. The section now says what the table shows: a class-mean direction that transfers
between placements, scored with a threshold free in each placement, also reads functions the circuit never
computes; Part 3 did not rest on that test and asked two more things (its lessons 8 and 14). Table
`nl_readable` gained a third part with those two criteria for the form's own gate, the other gate and the
XOR of the operands (`readable_pooled` and `share4` in the result file). Only the form's own gate passes
both, at layers 28 to 34.

**2. "About an eighth of the token's variation is what the gate word adds."** Right: the eighth was the
difference between two shares, not a share. The script now computes the share of the variation that
differs between the two gate words (`word_share()`; exact; 0 without the word, 1/3 for a value on one
vector, 1/2 with a vector for each word, all in the self-test), and `nl_shares` prints it. The text gives
both: the gate word changes 0.24 to 0.25 of the variation at layers 28 to 34 (0.086 and 0.171 at layers 24
and 26, before either grouping is ahead), and the part that separates the gate's two values is a
difference of 0.10 to 0.15 between the forms, which under the stated assumption corresponds to a value
code of an eighth to a sixth of the variation.

**3. The argument from the two open cells.** Right, including the correction in the second version. The
claim that the open cells test for a shared threshold code is removed from the text, the docstring and the
caption. The self-test that planted another code is replaced by two: a threshold on the inputs shared by
the two forms changes no cosine, and a function of the number of all inputs at 1 that depends on the gate
word gives −1.000 in the open cells. After the first version I had added a column with the other word's
vector taken from the other placements, as that version advised; the second version withdraws the advice,
and the column is gone from the table (the field stays in the result file, and the self-test shows that it
is +0.20 by construction). The table now gives the cosines between the two words' vectors in the open and
in the hidden cells next to what one shared vector would give (`cos_single_open`, `cos_single_hidden`,
with a self-test of that reference). It reproduces the referee's reference values (0.64, 0.64, 0.62 and
0.80, 0.79, 0.79). The text says: a tenth to a third of what one shared vector would give in the open
cells, about half in the hidden cells, neither pair clean, and Part 3's summary (two directions that share
a part) stands with the size of the shared part left open between the two.

**4. "From layer 28."** Right. The ranges are stated for layers 28 to 34, the row of layer 40 is in the
table, and the text says that little of the shared part is left at the newline by layer 40.

**5. "Only at the `:` of `answer` in the last layers is a token mostly a function of one variable."**
Right: the fresh inputs c and d have larger shares on their lines than any gate value. The sentence is
gone. The chain table prints c and d, and the text says that the single variable with the largest share on
a later gate's line is that line's fresh input (0.42 and 0.48).

**6. v_AND and v_OR were read as the value's code.** Right. The section now states the assumption under
which Part 3 read them as the values' directions and says that without it each vector holds everything the
gate word changes at that step. `contrast()` gained the absolute length, the part of each vector that is
the own form's step along the direction of the same vector in the other placements (`own_part`), and that
step in the form's own unit (`own_step`), with a self-test (a value on a vector per word gives 1; a state
in which the AND form sets the class with one operand at 1 apart along the OR's vector gives one half). The
table sets the newline next to the gate word's own token as the baseline. The numbers reproduce the
referee's: lengths 76.2 and 59.6 against 31.9 and 36.4; own form's part 0.86 and 0.89 for the AND, 0.49
and 0.79 for the OR; own steps 0.53 and 0.59 against 0.30 and 0.36. The text says that the AND's vector is
mostly the AND form's own step and that about half of the OR's vector at c = 0 is a step of the AND form.
"The new facts are their size" is removed. Not done: the referee's items (d) and (e) are not printed as
separate quantities; the table of class distances (`nl_shape`) holds the step lengths.

**7. The comparison by form used the control where it is not valid.** Right. `nl_shares` now prints, for
each grouping (by the AND of the operands, by the OR), the share in the form where it is the gate's value
minus the share in the other form, which is the comparison the control licenses, and the text uses those
columns and the change from layer 24.

**8. For a two-valued variable the share is the squared length of the difference of class means.** Right,
and the text says so: the share measures a mean shift like a class-mean read-off, and what it adds is that
no direction is chosen and that the control is exact. What is not a mean shift is described by the word
share and by distances. The text gives what unrelated vectors give (0.14 and 0.43).

**9. "A code of how many inputs are at 1 in which each count has a point of its own."** Right: the split
shows a vector for each input line at layer 24, not a count code. The claim is removed. A new measure
(`line_codes()`, with three self-tests) compares the single-input terms between placements by line and by
role: at layer 24 the same line gives 0.80 to 0.91 whatever its role and another line 0.39 to 0.44; by
layer 30 the role counts as much as the line.

**10. "The OR's value is not a principal axis of the code even where the gate is an OR."** Right: the
principal axes are of what repeats, and a stored value would not have to be one. The text makes no
statement from the principal axes any more.

**11. "Pulled towards the gate's value and never merged."** Right. The paragraph gives the distances and
says what they show (the class on which the value differs moves away; classes with the same value stay 0.51
to 0.65 apart) and that four points per cell show no more than that.

**12. "Phi-4 gives the same description."** The heading and the text now name the difference (with an OR
the share of the read-off stays below 0.9, and the difference across the forms is smaller for the OR). The
text makes no statement about the names of principal axes, so the referee's corrected point about the
first axis of Phi-4's AND form has nothing left to apply to.

**13. Chains.** Right on all three. The table prints c and d. The sentence about "(v1*, c) nearly as
much" now says that on the later lines most of the pair's share is the fresh input, so the pair's share
says little there about the earlier gate's value. "Most ... does not depend on the earlier gate's word" and
"about two thirds of the first gate's" are removed. I did not add the referee's exact measure (the share
of the part that varies with a and b that differs between the first gate's words): the claim it tests is
gone.

**14. The read-off section: parity is not held out; the three-point explanation.** Right. The parity is
out of the text's table, and the caption of `nl_readable` says that it is the same function of the input
lines in every placement. The three-point explanation is removed. The text says instead that `b AND c` and
both gates are read from line codes alone, and that the XOR of the operands is the exception; a self-test
plants three line vectors and nothing else and gets 0.875 for `b AND c`, 0.83 for each gate and 0.50 for
the XOR. A second self-test (a table of unrelated vectors by gate word and line values) gets 1.00 for the
parity.

**15. The rows of the token in the last line.** The text keeps one such row and says that it is outside
the exact control, because the two forms differ in the last gate's word as well.

**16. Presented as new, already in Part 3.** Right. The text now cites Part 3 for the two criteria, for the
size of the value's part (0.22 and 0.07 of the variance), for the two directions that share a part, and
for the second gate's threshold in the chains (0.98).

**17. Self-tests and the check script would pass with some of the code wrong.** The chain self-test now
compares every starred grouping with an exact value from an independent enumeration and has a stored
output case (8 checks). `check_shares.py` recomputes all groupings over both forms and in each form, the
word share, and all 18 chain groupings, and is run for both models (`check_shares.txt`: largest difference
5.55e-17 and 1.11e-16 two-level, 0.00e+00 chains). The geometry self-test has 31 checks.

**18 to 23 (minor).** 18: the caption says that the cosine between the two vectors of one cell is +0.33
by construction, and the self-test measures it. 19: the sentence is removed. 20: "nearly the same share"
is now "at most 0.03 ahead"; the baselines for unrelated vectors are given in the two-level section. 21:
the caption says that the 12 placements are 6 distinct prefixes at the tokens of the middle line. 22: the
introduction and the heading are rewritten. 23: the tables print the word share, the differences across
forms, the chain columns c and d, the two criteria, and the contrast by cell.

**24. "Repeats over the placements" is high by construction in half of the cells.** Right, and it applied
to my text and to a table column. `contrast()` now gives the cosine with the same vector in the other
placements for the open and the hidden cell apart; the table prints both and says that only the open cell
says something; the text quotes the open cell with the gate word's token as the baseline (+0.79 to +0.82
against +0.46 to +0.47 for the AND, +0.63 to +0.65 against +0.29 to +0.32 for the OR). The self-test has
the referee's case N1 and gets +0.22 and +0.87 for the two kinds of cell, +0.20 for the other word's vector
from the other placements, 0 for the open and the hidden cells inside a placement and +1/3 for the same
c. I also checked the quantities the referee lists as not checked for this effect. For the same made-up
state the share that repeats is about 0.3 (the term of all three inputs repeats in full), the plain value
vector has a cosine of +0.50 with the other placements, and the class steps +0.87 and +0.22; these are in
the self-test, and the captions of `nl_split` and `nl_shape` now carry a caution. The text of Part 4 uses
none of those columns. The line-code cosines are 1 for the same line and 0 for another line in that state,
which is the meaning the text gives them ("the code belongs to its line").

After each change of the script the three result files were recomputed and compared field by field with
the previous versions: every field that existed before is unchanged (34160, 42700 and 23912 stored values
compared; 0 differences), and only new fields were added.

## Referee O (fifteenth review: the write-ins of Part 4 and the chat scripts, before their sections entered the README)

Referee O read a draft of the write-in section (92 lines, written from the first nine conditions),
`src/lm_depth2_write.py`, `src/lm_depth2_write_sizes.py`, the two chat scripts and five table functions.
The referee loaded no model and recomputed every number of the draft from the result file with its own
code. The report is `referee_O_report.md`. It found no wrong number and no vector that differs from its
definition. It found that four of the draft's five bold claims said more than the runs show, for one
reason: the draft argued from figures pooled over the moves, and the pooled figure hides how much a
write-in's effect depends on which operand changes and on which operand the base prompt has at 1. The
section was written again from the start around the moves. Referee R read the rewritten sections (the
eighteenth review, below); the "lines" of this report are those of a draft that no longer exists.

**2.1 "The operands' code is not what the answer takes."** Right, the claim did not hold. It is gone. The
section now gives, for each form, the table of the answer by what the rest of the prompt says and what
the written tokens say (`nl_cross3`), and says what the referee's tables show: under an AND the answer
takes which operand the written states have at 1, on moves that leave the gate alone ((1,0) to (0,1)
+4.16 ± 0.79, (0,1) to (1,0) −2.29 ± 0.57) and on the moves that turn the gate off (−1.27, −2.35 or −5.40
by the assignment the states come from). Table `nl_moves` prints every ordered pair of assignments for
every kind, as the referee asked, and the split of the three tokens (table `nl_tokens`) says at which
token that part sits. The sentences about the other form's difference (`xcell`) were cut down to what its
table shows.

**2.2 "The answer takes either word's vector."** Right. The section states the result by form: with an OR
in the middle the AND's vector moves the answer further than the OR's own on all four distinct runs; with
an AND the OR's vector does as much as the own from the base (0,1), a fifth from (1,0) and under a third
where the AND turns off. "What is written differs by gate word and what is read does not" and "the AND's
vector is the stronger signal" are gone. The controls the referee listed were run on the pairs: (a) Sign:
either word's vector reversed moves the answer the other way (−0.066 ± 0.013 and −0.068 ± 0.014 of the
way pooled); under an AND it does nothing to a prompt whose gate is on. (b) Length: with an OR in the
middle the AND's vector times 0.75, about the OR's own length, does what the OR's own vector does on each
of the six types of move, so the surplus that 2.2(a) describes was length; with an AND in the middle the
OR's vector times 1.15 still does as much as the own from the base (0,1) and a sixth of it from (1,0).
(c) The other word's vector made from that form's open cells does what the one made from its hidden cells
does (+0.204 ± 0.036 against +0.214 ± 0.035). (d) Which token: the other word's vector was written at the
newline alone and at the naming token alone, next to the own vector, and it keeps the pattern of the
three tokens at each. In prompts with an OR the AND's vector carries 0.092 ± 0.013 of the way at the
newline and 0.166 ± 0.027 at the naming token, against 0.050 ± 0.008 and 0.138 ± 0.028 for the OR's own;
in prompts with an AND the OR's vector carries 0.019 ± 0.007 and 0.038 ± 0.010, against 0.041 ± 0.010 and
0.136 ± 0.031 for the AND's own. The alternative of point (e), a third direction that both vectors share
in different amounts, is not excluded by any run here, and the section says so.

**2.3 "One vector for each gate word carries most of it."** Right: it holds for the pooled figure. The
heading and the text now say "pooled", give the table by move, and replace "follows the whole state move
by move" by the figures over the 12 types of move (correlation +0.964, slope 0.78, differences up to 3.01
logits). "The same in every prompt" is now "computed without the prompt it is written into"; the vector
from the other value of c and the hidden cells are reported in their own paragraph (the vector from the
other value of c carries +0.268 ± 0.037 of the way against +0.272 ± 0.038, and in the hidden cells the
own vector shifts the answer by +0.007 ± 0.004 of a gap towards the target's gate value). The text says
that the value vector and the class difference do as well in the pooled figure and that taking the other
form's step out of the class difference costs 0.012 ± 0.008.

**2.4 The last paragraph.** Right on all four points. "Not a sum over the routes" and "ceiling" are gone.
The dependence on the base prompt is now presented as what it is, the conjunction that Part 3's cross of
the routes found, and the section cites Part 3 for it. The mirror case under an OR (states that say "off"
written where the rest says both: −0.52 of −8.56) and the dependence on which operand is at 1 are in the
tables and the text.

**2.5 Standard errors.** The pooled table gives both errors, by cell and with a pair of input lines of a
form as the unit (`se_lines`; the referee's figures 0.029, 0.037, 0.024 and 0.048). The text says that
the three vectors that depend only on the direction of the gate's change write the same thing for every
target, so three moves are one run, and "Limits" says that these conditions have 96 distinct runs, that
cells share their solved examples and that everything is from one prefix and one quantisation. The states
under the 8-shot prefix that the referee noticed were not used.

**2.6 What Part 3's coordinate wrote of the own vector.** The README now has the paragraph "Part 3's
coordinate was this vector at about two thirds of its length", with the referee's reading: the coordinate
along the own word's direction wrote the own vector at 0.62 to 0.69 of its length at two tokens and 0.46
to 0.49 at the second operand's token, carried 0.142 ± 0.025 on the pairs, and the own vector at 0.66
times its length carries 0.136 ± 0.020. The paragraph says that D does not fit this account, for the
referee's reason.

**2.7 `inp` and `inpa`.** The runs were dropped, for the referee's reason: the two vectors are not codes
of one input's value (each depends on the other inputs and on the form), they are longer than the own
vector and have a third to three quarters of their length along it, so a result would have had three
readings. The kinds remain in the script with their self-tests, and no statement in the README rests on
them. The split versions the referee proposed were not run.

**2.8 The chat scripts.** (a) The table has a row for the flip on the 48 runs for which `same` exists,
and the text compares `same` with that row. (b) The text calls the random change what it is (as large a
change with no content), "Limits" says why beating it shows little, and the control the referee proposed
(the same-value change scaled to the flip's length) was not run. (c) The claim that the model does not
report an edit rests on the hidden cells, and the text gives the open cells next to them. The reason it
first gave for the rise in the open cells, the mismatch with the transcript, was withdrawn after the
seventeenth review. (d) For `told` the text reports the shift towards the written value, and the way only
in the hidden cells, where the unedited reply depends on var4; it says that the question has no right
answer (rewritten after the seventeenth and nineteenth reviews). (e) The paired counts lead and the AUROC
has no error attached. The check with the line set to its own states is now a file in `results/` and a
line of `nl_chat` (0.069 logits on average for the first-turn answer, 12 runs). (f) The section on the
notices says that they differ in length and have one wording each. Added after the report, and read by no
referee before the sixteenth and seventeenth reviews: the table by kind of prompt, and the regression of
the two replies about the edit on the unedited replies of the source and the base prompt.

**2.9 Seven sentences.** All seven were in paragraphs that were rewritten; none survives. The note of
`nl_reader` states its two assumptions.

**2.10 Small code notes.** `summarise` and `nl_reader` use a group id that does not depend on the hash
seed. The docstring says that no `xcnt` run was made and that `xcell` stands in for it.

**2.11 Tables.** (a) `nl_reader` no longer reads `inp` or `inpa` in its ratio table. (b) The runs on the
pairs that repeat existing runs returned the figures the referee predicted: +0.319 for the whole state,
+0.303 for the mean difference, +0.279 for the value vector, +0.272 for the own vector and +0.214 for the
other word's vector, each the figure the referee had worked out from the runs on all moves. (c) `xddc` is
in the steps and in the ratio table, and short rows are padded. (d) `nl_pairs` prints the runs on the
pairs by type of move, so the sign-reversed runs, `xddc` and the doses are not shown as pooled ways only.
(e) The row is called `flip, runs of same`. (f) The empty comparison table is not printed. The run
`xdd@m_nl:26` was added (on the pairs; its figures are under 2.2). `xcnt` was not run.

## Referee P (sixteenth review: the rewritten saved-state half of Part 4)

Referee P read the first half of Part 4 as it was rewritten after referee N (the description of the saved
states without a chosen direction; commit 09f4cdb6), the five tables it quotes, `src/lm_depth2_geom.py`,
`src/lm_depth3_shares.py`, `src/check_shares.py`, the three result files and the section "Referee N"
above. The referee loaded no model, parsed every prompt's text with its own loader, and recomputed the
tables from the saved states with code that calls no project function. The report is
`referee_P_report.md`. It was written twice; the file in the repository is the second version, which keeps
the 14 findings and their labels and changes the evidence for some of them, and the responses below are to
it. The referee found every number right (largest difference from its own recomputation 2.7e-15) and no
bug in a code path. It found 3 errors, 8 weak points and 3 minor items in what the numbers were said to
show. I accept all 14. Finding 5 goes further in the text than the referee asked, and finding 12 less far;
both are explained below. The half was rewritten again, section by section, and no referee has read the
text as it now stands.

What was added in response. The script `src/lm_depth2_geom.py` gained four measures, each with planted
cases in its self-test: `value_form()` (the exact split of what the gate word changes by whether two
stored values could give it), `value_account()` (three counts of the size of a value's code on a form's
own states), `line_codes_fine()` (the line and role cells split by which roles are compared, plain and
with one direction removed), and in `contrast()` the lengths of the two forms' steps and the own step's
share of the vector's squared length. The script can now read its states from the depth-2 file itself, so
the same measures were run on the second draw of the solved examples
(`results/lm_depth2_geom_coder14b_q5_shots8.json`) and on the first draw at every layer from 22 to 46
(`results/lm_depth2_geom_coder14b_q5_dense.json`; `src/check_draw2_states.py` shows that the two files of
the first draw hold the same states). The two main result files were computed again with the added fields:
of the 35,120 and 43,900 numbers that the committed files held under `by_token`, none changed. The tables
gained the shares by form, the two tables of `value_form` and `value_account`, the finer cells, new
columns in `nl_contrast`, and a table `nl_draws` that sets the two draws side by side.

**1. Phi-4: "the OR's value has no read-off that passes Part 3's criteria" (error).** Right. The sentence
contradicted Part 3. The paragraph now keeps the three read-offs apart. Along the class-mean direction of
each form, which is this half's read-off, the OR's share is 0.85 to 0.87 in Phi-4, and that is the level
of the 14B model's second draw (0.85 to 0.88), so this read-off shows no difference between the models.
Part 3's result is given as Part 3 has it: along the common direction D an OR's value passes in Phi-4 (at
the newline at layers 20 to 24 and 26), and along the OR's own vector VO it does not (0.86 at the best).
The heading no longer says "with its known difference for the OR", and the sentence that the difference
across the forms is smaller for the OR in Phi-4 is gone, since the 14B model shows the same on most layers
and draws.

**2. The column "that step, in the form's distance from none to both" is a component of the step
(error).** Right. The column is now named "component of the own form's step along the direction" in
`nl_contrast`, with the length of the step next to it in the same unit and the lengths of both forms'
steps in the state's own units. The two sentences are rewritten for the component (0.48 to 0.53 in the
open cell with an AND, 0.28 to 0.37 with an OR), the step's own length is given beside it (0.76 to 0.78
and 0.67 to 0.73 of the distance), and the README's table now shows the component for the open cell only,
because in the other cell the placements share a state and the component is large by construction (0.45
at the gate word's token with c at 1, where no value exists).

**3. "The code of the value is between an eighth and a sixth of what the newline holds" (weak).** Right
on all five points. The size claim is dropped, and the heading no longer says "a modest shift". The text
now says what the two columns show (0.10 to 0.15 more share where a grouping is the gate's value, 0.07 to
0.12 on the second draw, against at most 0.053 at the gate word's token), prints the four shares by form
for both draws, and says what the referee's point (d) says: most of the column "by the OR" is the fall of
the OR grouping's share in the AND form, and in the OR form the grouping by the gate's value gains 0.04 to
0.05 where the other grouping gains up to 0.04. The size is given by word with the measure named
(`value_account`): for an AND the fall of the form's variation when the value times the word's vector is
taken out and the share that the best multiple accounts for agree, at a fifth to a quarter of the AND
form's variation (multiple 0.82 to 0.87), with what the same fit gives where no value was detected (0.04
to 0.09) stated beside it; for an OR the two counts fitted to the OR form's own states give about a tenth
at the most, not far above the fit's level at the gate word's token. My numbers agree with the referee's
table to within 0.002. "Four to five times
the value's part" is gone.

**4. Everything is from one draw (weak).** Right. The measures were run on the second draw, and table
`nl_draws` gives the two draws side by side for every quantity the referee lists. The text now gives both
draws or says which statement is from one. The statements that failed on the second draw are changed: the
OR's share with this half's read-off is above 0.9 at layers 29 to 35 on the draw of the text and at no
layer on the second, so the text says that a direction taken from the OR form alone does not reliably
pass Part 3's second criterion; nothing is said any more about layer 40, where the draws part; the OR
form's share of v_OR is given for both draws (0.42 to 0.45 and 0.31 to 0.36 at c = 0). The text says that
the gate word's own token is not in the second draw's file, so its baselines are from one draw, and that
the chains and Phi-4 have one draw each.

**5. "The operands' codes belong to their role"; "re-codes the inputs"; "is not the gate's value"
(weak).** Right, and the section is rewritten around the control that the referee proposes
(`line_codes_fine()`; my cells agree with the referee's table). The heading is now "The inputs' codes
stay on their lines; from layer 28 the two operands share a component along the gate word's vector". The
text says that the operands' becoming alike is a common component along the gate word's vector, where a
stored value puts it, and that with that direction removed operands on different lines are less alike
than at layer 24 in three of the four cells; that an operand's term stays on its line; and that at layer
24 no value is detected although the gate word already changes 0.086 of the variation (point d). On the
third input I claim less than the referee's "about half is left in the AND form … two thirds in the OR
form". With the direction removed, two operand terms of one line also become less alike from layer 24 to
layer 30 (by 0.07 to 0.13), so only the difference between the two falls can be put down to the third
input. Inside one placement all three pairs of terms fall alike with an AND on both draws, and with an OR
the third input's cosines fall more than the operands' (clearly on the first draw, a little on the
second). The text gives these numbers, names the control's limit (it removes the direction that the
placements share, so a part of a value's code that differed between placements would stay in), and rests
the statement that the gate's line changes how the third input is written on the exact split instead: the
third input's term in the difference between the two forms, which no value of a gate of a and b has, is
0.105 to 0.112 of what the gate word changes.

**6. "For an AND the vector is mostly what its name says": the own-part column does not carry it
(weak).** Right. The README's table no longer shows the column. Its caption in `nl_contrast` says that it
is not bounded by one half and 1 and that the rows of the gate word's token are its baseline. The text
rests the statement on what does change at layer 28: the lengths of the two forms' steps in state units
(the AND form's step where the AND changes is 70 to 87 long against 44 to 55 for the OR form's, where the
two were equal at layer 24), the vector's length, its repetition over placements and over c, and the
component of the own step, each with its baseline. The version of the column that uses no held-out
direction is printed and quoted with its baseline (0.83 to 0.88, against 0.63 to 0.86 where no value was
detected), and the text says that this share alone shows little. For the OR the text now says what the
referee says stands: at c = 0 the OR form's own step supplies less than half of the vector's squared
length and is no longer than the AND form's step over the same change. For Phi-4 the baselines are given,
and the text says that the OR form's share is what it is at the gate word's token.

**7. "Most of what the gate word changes is something other than the value" (weak).** Right. The first
leg is replaced by the exact split (`value_form()`; my table agrees with the referee's to the third
decimal): at least two fifths of what the gate word changes at layers 28 to 34 is not of the form that two
stored values give, on both draws, and up to 0.58 to 0.60 has that form, as 0.39 to 0.40 has at the gate
word's token and 0.435 and 0.460 at the newline at layers 24 and 26. The text says "between two fifths
and all". I added one qualification that the report does not make: a value whose vector changed with the
third input would give the pair terms with the third input, so the part that no such value can give is
the two operands' terms differing and the third input's term, about a quarter of what the word changes.

**8. Chains: "each gate's line repeats the two-level picture" (weak).** Right. The paragraph now says
that the shares order the three gates as Part 3's test did and cannot say more: it gives the own value
against its controls on each line, says that Part 3's test passed for the first gate and failed for the
second gate and for the output at the newline of the last line (with Part 3's shares), that a lead does
not tell a stored value from a read-off that leans on the fresh input, and it gives the floors for 16
states (0.07 and 0.20) with the entries that are at the floor.

**9. The self-test passes with 12 of 15 planted errors (weak).** Right. The self-test gained cases for
each quantity that no check read (42 checks now, from 31): the pooled other gate from a stored value, one
threshold with offsets by form and placement, the share with a code of c along the vector, the
separation of a count on a line, cosines inside a placement that differ for the three pairs, the two
kinds of cell for unrelated vectors, and the own form's step in closed form on states with a part that
depends on c. `src/check_selftest_mutations.py` plants the referee's 15 errors and 10 more for the new
measures, one at a time, in a temporary copy of the script and runs the self-test on each: 25 of 25 make
it fail (`selftest_mutations.txt`). The first run of that check caught 24; the one it missed, the
contrast vector of `value_account` taken at one value of c, got a planted case of its own.

**10. "does not touch the hidden ones (self-test)" (small error).** Right. The sentence now says that
such a function gives exact opposites in the open cells and can give any cosine from −1 to +1 in the
hidden ones, cites the table's caption and not the self-test, and concludes that the hidden cells may
overstate or understate what the two vectors share.

**11. Phi-4: "the two words' vectors behave as in the 14B model" (weak).** Right. The paragraph gives
Phi-4's baselines at the gate word's token for every number, says that lengths and repetition behave as
in the 14B model, and says of the cosines between the words what the referee's table shows: both pairs of
cells rise from their baselines by a little over half as much as in the 14B model, the open cells never
get above zero, and a shared part in Phi-4 rests on a rise from a negative baseline and on the hidden
cells. The shares by form and the two counts of the value's size are given for Phi-4 as well.

**12. The XOR's read-off, and "two of these need no more than the codes of the operands" (minor).**
Point (b) is right and the text follows it: `b AND c` is explained by three line vectors; the other gate
is not (five sixths), and what reads both gates with an AUROC of 1 is a count of the operands along one
line, with the other gate already read with 0.92 and 0.90 at layer 24. On point (a) I did not adopt the
stronger conclusion that the token holds more of the pair than the gate's value supplies. The four
reference cases of the report (line codes, a stored value, both) all leave the XOR below the measured
0.84 and 0.97, but they are not all the cases without a further code of the pair: a count of the operands
and the gate's value written on one axis with opposite signs put the two one-operand states at one end of
that axis, and the XOR is then read with an AUROC of 1. The text therefore says only that the XOR's
read-off shows a code of the pair that is not a sum of two operand codes, that the gate's own value is
one such code (0.75 by itself, in the self-test), and that the read-off is not by itself evidence of a
code beyond the value.

**13. `nl_shape`: "has moved away" treats the OR like the AND (minor).** Right. The paragraph now gives
the steps in state units: the AND form's step from one to both grows from 28.1 and 28.8 to 76.0 and 87.0
against 26.3 and 27.7 to 44.8 and 54.7 for the OR form's same change, and the OR form's step from none to
one grows as much as the AND form's (32.0 and 27.2 to 57.8 and 60.9, against 33.6 and 28.7 to 60.5 and
54.9), so the table's 0.73 and 0.72 for the OR come from the unit.

**14. Small points (minor).** a: the layers are now given as 29 to 35 for the draw of the text and none
for the second. b: "third table". c: the lessons are cited as those of the section "A way to test for
variables". d: the text says that the two criteria are asked here of class-mean directions taken in each
form separately, where Part 3 asked them of the common direction D, and that the two read-offs give
different answers for the OR; the difference in pooling is in the report and not in the text. e, f, j:
the sentences are gone with the size claim. g: the paragraph gives the cosines and the references
themselves and no ratio. h: "where no value was detected". i: the sentence now says "at layers 26 to 30".
k: the +0.027 for the OR at layer 12 is stated with the 0.013 at Phi-4's gate word token. l: no change
needed. m: the table was rebuilt and its columns are described in order.

The referee's table on my responses to referee N is right where it says a response claimed more than was
done: response 6 said that `own_step` came with a self-test, and it had none until now; response 12 named
the Phi-4 difference wrongly (finding 1); response 14's "both gates are read from line codes alone" is
five sixths, not 1 (finding 12). Not checked by any referee: the text of this half as rewritten after
this review, the four new measures and their self-test cases (which I wrote and tested against planted
states and planted errors myself), table `nl_draws`, and the second draw's result file beyond the cells
that the referee compared with its own numbers.

## Referee Q (seventeenth review: the section on the chat runs)

Referee Q read the section "Asked in words" as it stood at commit e936703c (a frozen copy of 137 lines),
the two result files of the chat runs, `nl_chat` and `nl_chat_states` with their printed output,
`src/lm_chat_report.py`, and, for two findings, the stored states of the chat runs. It loaded no model
and recomputed every number with scripts that do not call the project's table code. The report is
`referee_Q_report.md`, as delivered. The referee found every number and standard error of the section
right and no error in `nl_chat`. It found that three claims about the report of var4 said more than the
runs show (2.1 to 2.3), that five further points needed correcting (2.4 to 2.6, 2.8, 2.9), and that
several sentences were loosely worded (2.7, 2.10). I accept all ten findings. The section was rewritten
from its title down, and a subsection on the notices was added that the referee did not see. No referee
has read the section as it now stands, the new code named below, or the control runs.

What was added in response. `nl_chat` gained a block of tables (the function `_chat_splits` in
`src/report_tables.py`) that splits the same runs by the direction of the edit, the number of differing
operands, the gate word and the kind of cell; sets the report against the answer in logits; gives the
`same` runs by what their source changes; gives `told` as a shift towards the written value; gives
`detect` and `where` by direction with their sizes run by run; and gives the regression on one difference
with a term for the direction. Every figure of the referee's that the README now quotes is printed by
that block, and I compared the block with the report figure by figure. They agree except for three
standard errors that differ in the last digit (± 0.16 for the referee's ± 0.17 in 2.2, ± 0.21 for ± 0.22
in 2.1, ± 0.012 for ± 0.011 in 2.3; before rounding mine are 0.1646, 0.2147 and 0.01155).
`nl_chat_states` gained the column for the part of the pair's share that is not the value's. A new
script, `src/lm_chat_axis.py`, repeats the referee's analysis of the stored states for finding 2.3 with
its own self-test (21 checks on planted states) and writes `results/lm_chat_axis_coder14b_q5.json`; the
table is `nl_chat_axis`. Three control conditions were added to `src/lm_chat_report.py` and queued
(`scratch/nl_queue9.sh`), into a result file of their own so that the file the referee checked stays as
it was: the random change at 4 and 16 times the flip's length, no edit with the other digit in the
transcript, and the unedited replies of the prompts that `same` takes its states from. They had not run
when this response was written; the README states the gap they are meant to close as a limit.

**2.1 "The report follows an edit of var4's line": a mean over groups of runs that behave differently.**
Right, and it changed the title and the main claim. The section now gives the referee's two tables (by
direction and number of differing operands; by gate word and kind of cell), with the count of runs in
which the edited reply names the written value: 38 of 96, none of the 48 in which the rare value is
written. The title reads "the report of var4 moves with the states of var4's line, far enough to name the
written value only when that value is the gate's common one". The three sentences that rested on the
pooling are withdrawn by name in the text: "as far as the answer does (0.531 against 0.530)" is replaced
by the two forms (the report goes less far than the answer with an AND and further with an OR), by the
two gaps (3.59 and 9.40 logits) and by the shifts in logits; the difference between open and hidden cells
is said to come from the gaps and not from the shifts; and "the other half" is replaced by the range over
the groups (0.049 to 0.869 for the report, 0.097 to 0.783 for the answer). The referee's nearest rule
(the gate's word applied to what the written line and the input lines say together) is given as a summary
that fails in one group and for the answer, not as a finding. I looked for a rule that fits all groups as
well and found none.

**2.2 "The gate's value and not the operands": contradicted by the 16 `same` runs that can test it.**
Right. The paragraph's heading now says that states with the same value do not move the report towards
the other value and do move it towards the report that goes with their own operands. The text says that
32 of the 48 runs exchange the two operand values and can show only that their order is not taken; gives
the eight groups as a table; states the result of the 16 runs in which the number of operands at 1
changes (1.02 logits from the level of prompts with the source's operands before the edit, 0.26 after, 15
of 16 closer; +1.22 ± 0.16 logits with an OR against +0.01 ± 0.17 for the random change); reports the
fourth exchange group (−0.98 ± 0.23) as unexplained; says that the control exists in one direction only;
and replaces "two thirds" by the 0.29 that tells apart operand pairs with the same value, which
`nl_chat_states` now prints. The referee's point that the fourth column is taken from other prompts is
stated as a limit, and the queued condition `srcnone` asks `value` of the 48 source prompts themselves. I
did not take over the referee's last paragraph on the answer to the circuit under `same` (a slope of
+0.254 ± 0.060 in the hidden cells): I have not recomputed it, and the README makes no claim about it
beyond the pooled +0.002 ± 0.027.

**2.3 "A report in words is therefore not a look at a stored value" does not follow.** Right, and this is
the finding that taught me most. The sentence is withdrawn in the text. I repeated the referee's analysis
with my own script and got the same figures: along the step from the hidden cell's common-value prompts
to its rare-value prompt, the 24 prompts in which the report is at chance lie at 0.672 ± 0.018 at the
newline of layer 30, the other open-cell prompts at +0.064 ± 0.012, the cosine of the two cells' steps is
0.636 ± 0.015, and the correlations with the report are +0.43 and +0.55 at the newline of layers 30 and
34 and +0.56 and +0.60 at the second operand. I added four things. The same coordinates on the raw-text
states (0.657 ± 0.019), which show that the mixing of the third input into var4's line is not made by the
conversation. A permutation test that keeps each prompt's form, because the two forms differ in both
quantities. One test over all ten rows in place of ten uncorrected ones (r = +0.57 within the forms, p =
0.0082). And a check of the referee's remark that one read-off "would be near its threshold in exactly
these 24 prompts": a line through the hidden cell's two kinds of prompt puts these prompts between −1.10
and +1.63 logits where they report −0.29 and +0.58. The same check also shows the limits of that reading,
which the README states: the line misses the open cell's other prompts by 1.35 logits on average, and the
slope among the 24 prompts is not the line's. The text leaves both readings open and cites the 0.730 of
the next table. The breakdown of the OR form's replies by the line of the third input (finding 2.7) is
printed by the same script, which is the one that knows the placement.

**2.4 `told`: two quoted figures are artifacts of the measure.** Right. The paragraph now says that the
way is not defined for a reply whose unedited difference has no reliable sign (0.65 logits on average,
the sign of the two values in 62 of 96 runs), and gives the row of shifts in logits towards the written
value in place of the three ways and the `same` figure. The comparison with the plain report is stated as
a ratio (about a sixth), with the referee's caution that a reply which hardly depends on var4 could not
show the model setting the written value aside.

**2.5 The explanation of the small rise of `detect` in the open cells is contradicted by a split of the
same runs.** Right. The explanation is withdrawn in the text and replaced by the split (+0.055 ± 0.012
against +0.001 ± 0.009, with the mismatch in 14 and 10 of the 24 runs) and by the comparison run by run
with a rewrite of the same states (0.050 against 0.051), which the referee pointed out was the strongest
statement available and missing. The text says that I have no explanation for the group that rises. The
queued condition `swapdigit` measures directly what a mismatch between the transcript and the model's own
answer does to this reply with no edit at all.

**2.6 "The model does not report the edit": limits not stated; the `where` figures hide a shift by
direction.** Right. The heading now reads "No reply registers the edit, within the limits of these
questions". The `where` shifts are given by direction and gate word in a table, with the sentence that
the reversal with the direction, and not the pooled figure near zero, is what rules out a report of the
place. A paragraph states what the claim leaves open: no positive control for the yes-or-no reply, one
wording, the first token, one model, one set of solved examples, and the fact that nothing abnormal is
written. The queued conditions `noise4` and `noise16` are the positive control the referee asked for
("one condition with a much larger change would settle it").

**2.7 "There the report is at chance" and the description of the 24 prompts.** Right. The text says
"right in 11 of them", gives the two forms apart (with an AND near zero and leaning wrong; with an OR
decided by where the third input stands, 4 of 4, 0 of 4 and 3 of 4), and says that the set has more than
one description that these runs cannot tell apart. I checked the breakdown by the third input's line
myself before quoting it.

**2.8 The regression.** Right on all three points. The regression is now given in one coefficient on the
difference between the source's and the base's unedited reply, with the share of variance and the sign
count, so that "about half of the way" describes a slope and is no longer said of the runs. The term for
the direction is reported (+0.087 ± 0.024; with an OR +0.189 ± 0.016), with the referee's argument that
nothing the written states carry in their own run can give it, since the unedited reply does not differ
within pairs (+0.025 ± 0.037, which the table now prints). For `detect` the README quotes the
coefficients on the difference and the comparison with the random change, and no longer the +0.132 ±
0.067.

**2.9 Free text.** Right. The heading says "in seven pairs of eight". The text now says that in the
eighth pair both replies give the wrong value, describes both, and says that the edit cannot be held
responsible; that the free reply says var4 is 1 in three of the four AND runs; that in two of those three
the contrast with the one-token reply is there before any edit; that all four are prompts of the kind in
which the one-token report is at chance; and that in the four OR runs the edited one-token reply still
names the text's value. I read the 16 replies again against each of these statements.

**2.10 Wording and small points.** All five taken. "And of that line only" is gone: the claim is now that
the report takes from var4's line and not from var5's, which is what was tested. `flip5` is described as
setting var5's line to its states in the paired prompt. The open-cell figure for `flip5` (+0.075 ± 0.012)
is given next to the random change there (+0.081 ± 0.016). The text says that `same` has 48 runs, all in
one direction. `src/lm_chat_report.py` now appends the arguments of every call to a list `stages` in the
result file; for the calls already made, the commands are in `run_all.sh` as they were.

What no referee has checked: the rewritten section and the subsection on the notices; `_chat_splits` and
`nl_chat_axis` in `src/report_tables.py`; `src/lm_chat_axis.py`; the three control conditions and their
runs; `nl_warn` and `src/lm_chat_warn.py`, which referee Q listed as not checked.

## Referee R (eighteenth review: the two sections on the write-ins)

Referee R read the sections "Write-ins made of mean differences" and "One vector for each gate word" as
they stood at commit 4548a6e7 (a frozen copy), `src/lm_depth2_write.py` in full, the table and figure
code for the write-ins, and the result files. It loaded no model. It recomputed every number of the two
sections with scripts of its own, which parse the prompts' texts and import no project module, built the
written vectors a second time and compared them with `weights()` on 3,936 vectors, and ran the script's
self-test. The report is `referee_R_report.md`, as delivered. The referee found every number right and no
error in the code, the tables or the figure code. It found three claims that single cells or single
contrasts contradict (1 to 3), six that say more than the runs show (4 to 9), and five minor points (10
to 14). I accept all fourteen. Both sections were rewritten where the findings touch them. No referee has
read them as they now stand.

What was added in response. A table `nl_runs` in `src/report_tables.py` (with the helpers `_jk` and
`_demean`) prints every figure of the referee's that the README now quotes: two write-ins compared in
single runs and by type of move; the pooled figure by the direction of the gate's change and by where
the middle gate is named in the last line; two write-ins as pooled figures with the error of their
difference; every type of move by that position, with the error over the 6 pairs of operand lines; the
contrasts between written states, paired within the cell; the number of cells above zero for every entry
of the four-by-four tables, for the write-ins and for Part 3's cross; the two words' vectors by distinct
run; and every write-in at an operand token by the input line of the second operand. I compared its
output with the report figure by figure and found no difference. The table of what the gate word changes
(under `nl_shares`) gained one column for finding 10. No run was made for this report.

**1. "Nothing in it belongs to the placement."** Right. The heading now reads "Averaged over the
placements, a difference of two means reproduces the whole state's effect; in single cells it does not".
The paragraph says why the agreement of the type means shows less than it seems to: averaged over the 12
placements the mean-difference vectors are the same vector as the cells' own differences, so an answer
that responded linearly and alike in every placement would give equal type means whatever the
placement's own part of the state held. It then gives the single runs: the two write-ins differ by 0.73
logits on average and 6.26 at most, against a mean shift of 2.06 and a stored precision of 0.061; within
a type of move they correlate at +0.64 with a slope of 0.56; in 21 of 288 runs the two edited answers
lie on different sides of zero; the difference correlates at +0.61 between the two cells of a pair of
operand lines; and the written vectors have a cosine of +0.67 to +0.74 and 0.82 to 0.88 of the length,
which the project's own table printed and the section had not quoted. "Is the same wherever the operands
sit" is gone. The conclusion is now the one the referee gives: the part of a cell's change of state that
the other placements do not share has no net effect on average, and in the single cell it moves the
answer by about a third as much as the whole change does.

**2. "They cannot turn it off where the rest says both."** Right. The text now says that the states of
(0,0) or (0,1) leave the answer above zero in 11 and 12 of the 12 cells, and that the states of (1,0)
turn it off in half of the cells: in 5 of the 6 where the gate is named second in the last line and in 1
of the 6 where it is named first. The comparison with Part 3 is made like for like (−5.58 and −0.37 for
gate lines that say (0,0) and (0,1); −2.53, below zero in 10 of 12 cells, for gate lines that say
(1,0)).

**3. "Not the second operand's value", the reading, and the premise of the prediction.** Right on all
counts. The first sentence now reads "is not only the second operand's value, and with an AND it
includes that value". The referee's two tables of contrasts are in the README, printed by `nl_runs`. The
reading "how the gate stands once its second operand is known, given what the first operand left open"
is kept for the OR, where the rows fit it, and withdrawn for the AND, with the contradiction stated: it
says that the token has nothing to add where the first operand is 0, and the states of (0,0) and (0,1)
differ there by 2.32 and 2.44 logits. For the AND the text gives the description in two parts (the
second operand's value, and a lowering by about 3.6 logits for the state of (1,0) where the rest has the
first operand at 1), the contrast that it leaves unexplained, and its dependence on the placement. "The
one assignment in which the second operand decides an AND" is gone. The paragraph on the saved states
now gives the shares of the terms (the second operand's own term is the largest in both forms, table
`nl_split`). The distances between assignments in finding (f) are not printed by the project's tables
and are not quoted.

**4. The prediction is not a test of the reading.** Right. The paragraph was rewritten before the two
runs at the operand tokens had been made. It no longer presents them as a test of the reading, which
finding 3 had already settled for the AND. It names three accounts of the lowering that the state of
(1,0) brings: one with no counterpart at the first operand's token, the first operand's plain value read
after layer 26, and a signal that the gate is decided at the first operand. It says that the runs cannot
separate the last two, what result would count against which account, that Part 3's cross already has the
cancellation for the whole lines, and that the rise to be cancelled is under a logit in the four cells
with the second operand on var2. `nl_runs` reports every write-in at an operand token by the line of the
second operand. The run that the referee proposes to separate the plain value from a signal of decision
(the first operand's token set to its state in the other form's prompt with the same inputs) was not
made. A change of the answer in that run would not separate a signal of decision from the gate word
itself, which the token's state also holds (the gate word changes 0.081 to 0.094 of its variation at
layers 28 to 34), so only the outcome "no change" would be informative. It is named in the Limits as an
open test. (Added after the two runs had been read: with both operand tokens written the rise is
cancelled, +0.27 ± 0.32 logits against +3.58 ± 0.78 with the second operand's token alone, which counts
against the first account. The first operand's token alone lowers the answer of a prompt whose first
operand is 1 on three of the four moves of that kind, as the other two accounts said. It also raises the
answer by 3.09 ± 0.49 logits on the move from (0,1) to (0,0), on which the first operand stays at 0 and
about which no account said anything. So none of the three accounts describes the result. The section now
reports that at each operand token and under both gate words two states with the same value of the
token's own operand move the answer differently, and it gives two readings of that which the runs do not
separate. Both readings were made after the runs.)

**5. Every figure for turning the gate off averages two unlike halves.** Right, and the section did not
mention it. A paragraph headed "How far the tokens turn a gate off depends on where the gate is named in
the last line" now gives the split with its error (0.150 ± 0.017 against 0.361 ± 0.034 of the way), by
form, for each of the six types of move with the count of pairs of operand lines, the denominators, the
point that at the second operand's token the written states are identical so that the split belongs to
what reads the token, the same split in Part 3's cross for the OR, and the opposite split on the rises
that leave an AND off. The paragraphs on the two tokens give their ranges by position ("turn it off by
0.79 to 1.73" is now also 0.23 to 0.54 and 1.35 to 2.91). "About a third" is said to stand for 0.36 to
0.39 where a gate turns on and for 0.15 or 0.36 where it turns off. The dose tables of the later commit
are means over two cells of each position; the text now says so, and that the dose runs are too few to
split.

**6. "At the newline and the naming token the one vector does what the whole states do."** All six
parts taken. The heading and the conclusion now speak of the whole states' average effect on each type
of move. The single runs are given (0.75 logits of 1.74 on average; +0.54 within a type of move), the
correlation over type means is said to be carried largely by the sign of the gate's change, and two
types are given in which the vector does more and less than the whole states. The pooled figures 0.179
and 0.185 carry the error of their difference at both levels (−0.005 ± 0.016, ± 0.026) and the two
directions of which the equality is the sum. "Depend little on which assignment" is restricted to the
OR, with the AND's −0.94 ± 0.37. The shifts of single cells on the moves that leave an AND off (0.62 to
1.24 logits, +0.63 between the two cells of a pair) are in the paragraph on the split by token, with the
conclusion the referee draws: the two tokens' whole states also hold something about the operands that
depends on the placement and cancels in the mean. "One vector for each gate word" is now "one vector for
each gate word and pair of input lines, computed from the placements on the other pairs of lines in the
form's open cells".

**7. The other gate word's vector.** (a) The text now says "a scaled copy of the form's own vector" and
gives the ratio by distinct run (1.21 to 1.37 with an OR; 0.30 to 0.35 in three of four with an AND, and
neither vector moves the answer by more than 0.25 logits from the base with no operand at 1). (b) The
two correlations are gone. (c) The lengths: the runs with matched lengths of commit 644c4385, which the
referee did not review, answer this (the AND's vector times 0.75 in prompts with an OR, the OR's times
1.15 in prompts with an AND), and the paragraph gives the lengths. (d) The text says that the AND's
vector in a prompt with an OR and the AND's own vector in a prompt with an AND are computed from
different prompts, and points to the run that takes the other word's vector from the other value of the
third input (+0.204 ± 0.036 against +0.214 ± 0.035 of the way). (e) "The uneven pattern is gone" is now
the two contrasts with their errors and "not distinguishable from zero".

**8. The saved-state sentence quotes layers 28 to 34.** Right. The sentence now gives the later layers
(0.035 and 0.040 at layer 40, 0.064 and 0.084 at layer 46, level with the newline's 0.056 and 0.087) and
says that "about the operands and not about the gate's value" describes the token at layers 28 to 34 and
not in the last third of the layers that were written. Of the two fixes the referee offers I took the
first. The run that writes the second operand's token at layers 26 to 34 only was not made.

**9. Standard errors.** The units are stated where the runs are introduced: the 12 cells of a form are 6
ordered pairs of operand lines in 2 positions, with the same stored states at the operand tokens and the
newline in the two cells of a pair. `nl_runs` gives every type of move by position and with the 6 pairs
as units, and the text quotes that error for the column of the second operand's token, where it is the
larger one (0.39 to 1.08 in the first six rows). The pooled figures of the split by token carry the
error of their difference at the level of cells and of pairs of input lines.

**10. Shares of different wholes.** Right. The table has a new column, the part "a against b" on the
scale of the token's own variation, and the text gives both: 0.318 to 0.394 of what the gate word
changes at the second operand's token, which is 0.052 to 0.066 of the token's variation, against 0.031
to 0.036 at the first operand's token, 0.033 to 0.034 at the newline and 0.025 to 0.034 at the gate
word's own token. It concludes as the referee does that only the second operand's token has more of it
than a token that cannot know the operands.

**11. "The lowest answer in each of the three rows."** Replaced by the three paired differences: 2.27 ±
0.65 and 3.05 ± 0.66 below the states of (0,0) where the rest has the first operand at 1, and not
distinguishable from them where the rest says (0,1).

**12. "Close to the whole state on every move."** Now "within a logit of the whole state on every type
of move", with the two paired differences the referee gives (0.95 ± 0.18 short on the move to (0,1), in
all 12 cells; −1.68 ± 0.87 from the base (1,0) with an AND).

**13. "Most of what Part 3 found."** Now "between half and four fifths".

**14. Wording.** (a) "The vectors of the last two columns." (b) "Each taken with the sign of the gate's
change." (c) "A move between two assignments on which the OR has the same value shifts the answer by
0.62 logits at most on average over the cells", and the three assignments with the OR on are said to be
"not quite alike", with the 0.68 ± 0.25. (d) "Raise" for "turn on", with the number of cells that end
above zero (9 and 6 of 12), and a sentence that the unedited model answers three of the 48 open prompts
with an AND wrongly.

What no referee has checked: `nl_runs` and the two sections as rewritten; the text, tables and figure of
commit 644c4385 (the write-ins times a factor, the reversed and length-matched vectors, the vectors from
the other value of the third input, the hidden cells); the paragraph on Part 3's coordinate; the Phi-4
write-ins; and the two runs at the operand tokens.

## Referee S (nineteenth review: the sections on the chat runs and on the notices)

Referee S read the sections "Asked in words" and "Told beforehand" as they stood at commit 4548a6e7 (a
frozen copy), the three scripts of the chat runs, the table code, the result files and the saved states.
It loaded no model. It recomputed every number of the two sections with code of its own, which reads the
result files and the states directly and calls none of the project's table functions, and it ran ten
copies of `src/lm_chat_axis.py` with one line changed in each, to see what that script's self-test
catches. The report is `referee_S_report.md`, as delivered. The referee found that every number
reproduces. It found two errors (1 and 2), ten statements that say more than the runs show (3 to 12) and
six smaller points (13 to 18). I accept all eighteen. Both sections were rewritten where the findings
touch them. No referee has read them as they now stand.

What was added in response. `src/lm_chat_axis.py` was rewritten around the unit that finding 1 names. It
groups the 24 forms and placements into the 12 distinct states of var4's line, asserts that the stored
states of the two members of a group are identical at every token and layer it uses, and computes every
mean, error and test over the 12, with an exact permutation test in place of the sampled one. It also
places the prompts along two further steps (finding 3) and stores what the new tables need. Table
`nl_chat_axis` prints the result. A block "Further splits of the same runs, by gate word, kind of cell
and direction" under `nl_chat` (function `_chat_more`) and three blocks under `nl_warn` print every
figure of the referee's that the README now quotes. I compared their output with the report figure by
figure and found no difference. One model run was added (see 18); it had not finished when this response
was written.

**1. The axis paragraph counts 12 states of var4's line as 24.** Right, and the error was mine, in the
design of the check. Two placements that differ only in the order of var5's two operands have the same
text up to the end of var4's line, so their states there are the same numbers, and I counted them as two
observations. All figures of the paragraph are now over the 12 states, with the two reports of a state
averaged: 0.672 ± 0.026 where the text had 0.672 ± 0.018, and for the one test over all rows p = 0.085
two-sided (0.044 one-sided; all 518,400 orders of the reports within a form) where it had 0.0082, with
+0.56 and +0.65 inside the two forms (p = 0.23 and 0.16). The paragraph says that the runs show a
tendency and do not establish it at the usual level. It gives the comparison in favour that the referee
found, 6 of 6 pairs of states with the operand lines in the other order (p = 0.031), as one chosen after
the data were seen.

**2. "In the hidden cells, where the two prompts have the same answer and the edit should move
nothing."** Right, and the sentence was false. The two prompts have the same digit as answer. Their
answers differ by 0.53 to 0.98 logits on average, in the direction of var4's value in 40 to 46 of the 48
runs, and the edit carries the answer +0.284 ± 0.058, +0.525 ± 0.082, +0.502 ± 0.048 and +0.326 ± 0.065
of that difference (no notice, `kept`, `warned`, `told`). The section's table has these two columns in
place of the "mean size of the shift", the text reads the hidden cells as a second measurement, and a
second table gives the differences between notices for both kinds of cell and both gate words. The chat
section has the same correction: there the hidden-cell answer goes +0.284 ± 0.058 of the way under the
flip and −0.004 ± 0.037 under the random change. (Added after the twentieth review: the column of the
chat section's first table that gave the size of the shift in the hidden cells, which the referee had
named as open to the same misreading, was left as it was in the first rewrite. It now gives the way of
the answer there.)

**3. "The stored states point the other way" and "Two observations tie that coordinate to the report."**
Right on all five points. (a) The step is a choice. The script and the table now have two other steps,
and the text gives what they show: a line through the open cell's two kinds of prompt puts the hidden
cell's rare-value prompts at −1.76 to −0.75 (AND) and −0.63 to +0.36 (OR) where they report +2.89 and
+4.24, and a line along the step of var4's value puts the two cells' rare-value prompts +0.77 to +1.62
and −0.44 to +2.33 apart where their reports are 3.17 and 3.66 apart. The text says that "near its
threshold where the report is at chance" holds for the hidden cell's step and not for a read-off of
var4's value, and that the hidden cell's step is the direction of the gate's word applied to all three
inputs. (b) The edit contradicts a fixed read-off in the cell through which the line is drawn. A new
table, "The flip against a fixed read-off of var4's line", prints the eight groups, and the text gives
the two that the referee names: the report stays at −1.89 and −2.28, 4.78 and 6.53 logits short, and
names the rare value in 0 of 24 runs. (c) The limits that were in the printed table and not in the text
are in the text: the misses of 0.58 on average and 1.68 at most, the 1.35 for the open cell's other
prompts, and the correlations with the margin of the answer (+0.40, +0.72, and +0.46 with the margin
taken out). (d) "Where the last gate will let var4 through" is gone: var4's line comes before var5's, and
what differs there between the two cells is the third input. (e) The wording: "leave the other reading
open" for "point the other way", "connect that step to the report, and neither is strong" for "tie that
coordinate to the report", and the conclusion that the stored states do not decide between a read-off of
a line that mixes in the third input and a further computation with an error of its own.

**4. "Right in every one, by 4.66 logits on average ... wrong where the answer is right."** Right. The
margin is given by gate word (6.02 with an AND, 3.29 with an OR), and the text says that with an OR the
two replies weaken in the same prompts: the report is wrong where the third input is var2, where the
answer is right by 1.29 logits (0.47 to 2.01) against 4.11 and 4.46 elsewhere; report and margin
correlate at +0.69 over the 12 prompts and +0.75 over the 6 states (p = 0.10), and at +0.10 with an AND.
"Not a copy of the digit in the transcript" is kept as a statement about digits (the digit is right in 24
and the report in 11).

**5. "So the report takes from var4's line and not from var5's."** Right. Now "far more from var4's line
than from var5's", with the groups: with an AND in the hidden cells the edit of var5's line lowers the
reply in both directions, by 0.38 ± 0.07 logits in 22 of 24 runs; over the eight groups its way runs from
−0.05 to +0.12, against +0.18 to +0.87 for the edit of var4's line. The text says that "nothing from
var5's line" is not shown and that the random change was of var4's line, with none of var5's line run,
and it gives the answer's way under the edit of var5's line by gate word (0.498 ± 0.041 and 0.131 ±
0.051).

**6. "Comes from the gaps and not from the shifts."** Right, that holds with an OR only, and the text now
says so: with an OR the ways are +0.624 ± 0.048 and +0.210 ± 0.039, with shifts of +1.96 ± 0.34 and +1.67
± 0.32 against gaps of 3.08 and 7.94; with an AND the two ways are equal and the shift is larger in the
hidden cells by 0.98 ± 0.22 logits.

**7. The exchange runs.** Right. The 32 runs in which the source has the base's two operand values
exchanged cannot test what the report takes of the operands, and the text says that in those words; "so
the order of the operands is not taken there" is gone. The exchange rows are out of the first table,
where their fourth column equalled the third by construction, and have a table of their own, with the
unedited reports of bases with (0,1) and with (1,0) side by side.

**8. The heading on `same`.** Right. It now reads "On average, states with the same value of var4 do not
move the report towards the other value; in one group of eight runs they do. Where the number of operands
at 1 changes, they move it towards the report that goes with their own operands." (The second sentence
was in the heading when this response was first written and was left out of the quotation, as the
twentieth referee noted.) The column "shift under `flip`" is back in both tables. The group is described:
in the hidden cells with an OR the report falls by 0.98 ± 0.23 logits in 7 of 8 runs, nearly half of what
the other value's states do there (−2.12 ± 0.34) and more than the random change (−0.35 ± 0.06), and away
from the level of the prompts with the source's operands (0.39 logits from it before, 1.17 after). I have
no account of it, and the text says so. The text also gives the size of the shifts in single runs (0.55
for `same`, 0.38 for the random change, 1.39 for the flip), which the pooled +0.011 ± 0.021 hides.

**9. "No reply registers the edit."** Right. The heading of the section and the heading of the paragraph
now say that no reply says that an edit was made or where, and the paragraph on what the result leaves
open says that both replies are computed from the states and move with them. For `where` the test is the
difference between the two edits with the two directions of a pair averaged, −0.023 ± 0.009 (+0.009 ±
0.007 with an AND, −0.055 ± 0.014 with an OR), and the text says what the reversal shows: the reply tells
the two edits apart, with a sign that depends on which value was written.

**10. `told`.** Right. The paragraph is rewritten by the kind of cell. In the hidden cells the unedited
reply does depend on var4 (+0.81 ± 0.12 logits, 23 of 24 pairs), the way is defined, and the flip takes
this reply +0.427 ± 0.058 of the way, against +0.322 ± 0.036 for the plain report. In the open cells the
reply does not depend on var4, and the two artifacts of the earlier version came from there. "As far in
the open cells as in the hidden ones" is now given with the two opposite differences by gate word that
cancel in it, and "about a sixth" is said of the shift in logits only.

**11. The heading on free text.** Right. The heading now says that the free reply keeps the text's value
in three of the four pairs in which the one-token report follows the edit. The text says that the eight
runs are not a sample of the 96 (all have the rare-value prompt as base; four with an AND in open cells,
of the kind whose report is at chance, and four with an OR in hidden cells), that the replies are cut at
60 tokens, and that in the four runs with an OR the one-token reply keeps the text's value too, so that
nothing follows from them. It gives the second misreading that the referee found in an unedited reply.

**12. The three reasons.** Right. The third is withdrawn in the text: with the same shift a smaller gap
gives a larger way, and the way is lower after the two announcements because the shift falls by more than
the gap (to 0.72 and 0.48 of its size after `kept`, where the gap falls to 0.79 and 0.56). The first is
given by gate word: with an AND in the open cells, no notice and `kept` give the same way and the
announcement is below both; with an OR every notice raises the way over no notice. The heading and the
last paragraph now state what the runs show. The edit carries the answer no less far after the request to
work var4 out again than after the bare announcement (+0.030 ± 0.014 in the open cells, +0.177 ± 0.036 in
the hidden ones). The prediction made beforehand, `warned` below `kept`, comes out in the open cells
(−0.054 ± 0.014, with both gate words, in both directions, and −0.063 ± 0.014 on the 42 runs answered
correctly under every condition) and not in the hidden cells. Whether the announcement lowers the way or
the assurance raises it is not decided, since with no notice the way is as low as after the announcement.
(Added after the twentieth review: the referee also gave the open cells' +0.030 by the direction of the
edit, +0.080 ± 0.022 where the common value is written and −0.021 ± 0.018 where the rare one is. The
first rewrite left that out, and the text has it now.)

**13. `detect`.** In the text: the hidden-cell group that moves (with an AND where the rare value is
written, −0.047 ± 0.013, up in 2 of 12, against +0.009 to +0.011 in the other three), the open-cell rise
by gate word (+0.067 ± 0.012 with an AND), and, in the paragraph on what the result leaves open, the
spread of the unedited reply over the prompts (0.51 logits, standard deviation 0.106; the rare-value
prompt lower by 0.197 ± 0.023 in the hidden cells) against the largest change under any edit in any run
(0.19).

**14. The regression for `where`.** In the text: the shift has the sign of the difference in 56 of 96
runs after the edit of var4's line, which cannot be told from half (p = 0.13), and in 70 of 96 after the
edit of var5's line; the direction's term is given by gate word and by edit (+0.189 ± 0.016 and −0.018 ±
0.032; −0.090 ± 0.013 and +0.032 ± 0.022).

**15. The direction by group.** The last column of the table is back, and the text gives the four
differences, with the group in which the two directions do not differ (the hidden cells with an OR,
+0.063 ± 0.074).

**16. The pairs are not independent units.** A paragraph after the first table says so and gives the
consequence: with the two pairs that share the states of var4's line left out together, the errors of the
main figures change by factors of 0.61 to 1.29 (table "The unit of the errors", seven figures). The
tables keep the errors from leaving one pair out, as the section defines them. No statement of the
section depends on which of the two errors is used.

**17. Wording.** All six points. The reports of the other rows are "right in every run", with the means
(+3.02 to +3.69) and the range of single runs (+1.04 to +5.11). `noise` is described as one direction for
each run and token, used at all 25 layers. The 0.783 has a pointer to the table that prints it. The three
sources that the edit leaves alone are named (the input lines, var4's line below layer 22, the
transcript's digit), with the statement that the runs do not separate them. The 0.29 is said to be of one
token at one layer and to include the order of the operands. The notice table has counts (24 of 48, 30 of
48, 26 of 44, 25 of 42).

**18. Code.** (a) The self-test of `lm_chat_axis.py` has 45 checks where it had 21. The reading of the
report and of the answer is now a function (`reports`) that the self-test calls; the fake layout has slot
twins; and there are checks that the orders of the test are drawn within a form, in `summarise` and in
the combined test, that the 24 entries count as 12 states, and that entries grouped as one state must
share their coordinate. I made eight one-line changes of the new script, among them the three that the
referee found uncaught (the sign of the report, and the orders drawn across the forms in each of the two
tests) and the error of finding 1 (every entry counted as a state). The self-test fails on all eight. The
seven changes of the referee's that the old self-test caught fall under checks that are unchanged; I did
not run those copies again. (b) The missing record of the `run` stage. The result file of the reviewed
runs is left as it is. Whether its `noise` runs used the default seed is tested by the first step of the
control runs, which repeats four runs of `none` and of `noise` with the default seed and compares them
with the stored ones: the largest difference is 0.0000 logits. So the larger random changes of the
control runs lie along the stored directions. (c) and (d) The control runs had not finished when this was
written. The text that reports them is to say which of the two things a rise of `yes` under the larger
random changes would show. The reply to `value` with the other digit in the transcript, which the control
runs did not ask for, is measured in a run of its own (`scratch/nl_queue11.sh`, result file
`results/lm_chat_swapvalue_coder14b_q5.json`). (Added after the runs had finished. (c) No run answers yes
under any control. After the random change 16 times as long, which makes one answer to the circuit in six
wrong, the reply rises by 0.029 ± 0.012 logits, and with the wrong digit in the transcript and no edit it
rises by 0.150 ± 0.013, more than after any change of the states. So the text does not have to choose
between the two readings of a rise: there is none to speak of, and it says that the no is no evidence
about whether the model has access to the edits. A yes-or-no question that is not about an edit was not
asked, so the runs do not show that the model can say yes to any question in this place. (d) With the
other digit in the transcript and no edit, the report in the 24 prompts at chance moves towards that
digit by 0.14 ± 0.10 logits and is right in 11 of them as before, so the counting of right and wrong
reports had it right for those prompts. Elsewhere the digit does more than the section had allowed for:
the report of the true value falls by 0.90 ± 0.20 logits in the open cells' prompts with the common
value, and in the hidden cells by 2.00 ± 0.14 where the wrong digit is var4's other value and by 1.08 ±
0.16 where it is var4's own value. No named value changes there. The section has a paragraph on it, and
the limits say that the report depends on the transcript as well as on the states. The table is the last
one of `nl_chat_controls`.)

What no referee has checked: the two sections as rewritten, the new version of `src/lm_chat_axis.py` and
its result file, the blocks added to `nl_chat`, `nl_chat_axis` and `nl_warn`, and the control runs.

## Referee T (twentieth review: the chat sections as rewritten, the axis script, the write-ins at both gate lines)

Referee T read the sections "Asked in words" and "Told beforehand" as rewritten after the nineteenth
review, the paragraph and table on the write-ins at both gate lines and at single tokens,
`src/lm_chat_axis.py` in full, the table functions of the chat runs, the two chat scripts, the nineteenth
report and my response to it. It loaded no model and did not read the saved states. It recomputed every
figure of the reviewed text from the result files with code of its own, enumerated the 518,400 orders of
the exact test itself, and planted 18 one-line errors in a copy of the axis script. The report is
`referee_T_report.md`, as delivered. No figure differed from its recomputation. Its fourteen findings are
about the unit behind a figure or a test, about what a figure is a figure of, and about wording. I accept
all fourteen. The text was changed where they touch it, and no referee has read it as it now stands.

What was added in response. `src/lm_chat_axis.py` has new functions for findings 1 and 3 (`perm_aligned`,
`layouts_averaged`, `pair_signs` and `by_state`, with two helpers), and its self-test has 68 checks where
it had 45. Table `nl_chat_axis` prints the test with the layouts kept together, the three pairs of
operand lines, and the reports by state. Blocks added to `nl_chat` print the rewrite of a line's own
states on its 12 runs next to the edits on the same runs, the counts by pair, and the most likely digit
of the reply to `where`. Table `nl_write` prints the correlation of each write-in with the whole state
for the shifts towards the target, and the differences from the whole state paired on the same moves at
single tokens. I compared the new output with the report figure by figure and found no difference. No
model run was needed.

**1. The sign test and the one-sided p take the two gate words as independent.** Right. The 12 states are
six layouts of the operand lines, each under an AND and under an OR, and the test that reorders the
reports of the two forms separately assumes that the two words are independent draws. The text keeps p =
0.085 for that test and says what it assumes. It adds that over the six layouts the two words'
coordinates correlate at +0.60 and their reports at +0.62 (six points, so not established either), that
with the layouts reordered alike under both words the same statistic has p = 0.13 (720 orders), and that
with the two words averaged the correlation is +0.46 with p = 0.35. The one-sided 0.044 and the sign
test's 0.031 are gone. The comparison of the states with the same operand lines in the other order is now
given as three pairs of lines seen under both words, with three of three at p = 0.25, and the text says
that it uses the mean of the ten rows and that single rows give 4 to 6 of the 6 comparisons. The
paragraph's conclusion was already that the runs show a tendency and do not establish it; it now has no
figure below 0.05 on either side of that sentence. The limits and step 20 of the method section quote
0.085 and 0.13 together.

**2. The correlations +0.924 and +0.851 come mostly from the two directions of the moves.** Right. Half
of the 48 moves turn the gate on and half turn it off, so the signed shifts of any write-in that pushes
towards its target correlate with the whole state's: a fixed push would reach +0.821, and the other
form's mean difference, which carries 0.053 of the way, has +0.340. The text now gives the correlation of
the shifts towards the target, +0.749 for the mean difference (+0.710 among the moves that turn the gate
on, +0.850 among those that turn it off), +0.688 for the value vector and +0.561 for the gate word's own
vector, and it quotes +0.924 only to say why it says less. The slope through zero is out of the text. The
three-token figures have the same correction in the table (+0.782 and +0.797 towards the target). I
checked whether the same inflation is in the headline of the write-in half, the correlation of +0.997
over the 24 types of move between the mean difference and the whole state at the three tokens. It is not:
within the six types that turn the gate on the correlation is +0.996, within the six that turn it off
+0.991, and within the twelve that leave it +0.993 (computed from the type means of table `nl_moves`; the
three figures are not printed by a table and are not quoted in the README).

**3. Errors and counts over 12 prompts where there are 6 states.** Right. The paragraph on the unedited
report now states the unit before its first figure: the 12 prompts of a gate word are 6 states of var4's
line, each in two prompts that differ only after that line. With an AND the report is −0.29 ± 0.16 logits
towards the true value over the 6 states, with 2 of the 6 on the right side. With an OR it is +0.58 ±
0.67, right in both states whose third input is var1, wrong in both whose third input is var2, and split
in one of the two whose third input is var3. "Decided either way by where the inputs stand" became
"differs with where the inputs stand", with the statement that the split by the third input's line was
found in the data and is the sharpest of the 15 ways of pairing six states, which is p = 0.067 and cannot
be less in this design. The correlation of report and margin with an AND is given over the states (−0.11)
next to the figure over the prompts (+0.10).

**4. The rewrite figure 0.051 has no n and its signed mean is the size of the rises.** Right. The text
says that the figure is from 12 runs, all with an AND in the middle, in which only var4's line was
written back, and that on those runs the three edits move the reply by 0.058 to 0.070, so the comparison
is like for like. It gives the signed figure: the rewrite raises the reply by +0.021 ± 0.019, in 10 of
the 12 runs. And it draws the consequence that the referee names: mean rises of 0.02 to 0.03 in the table
are not told apart from the effect of writing stored states at all. The split by direction (+0.055
against +0.001), which a rewrite effect does not explain, is still reported as unexplained.

**5. Three counts of pairs given as counts of runs.** Right, each was doubled. They are now 20 of the 24
pairs, 31 of the 48 pairs (8 of the 24 open-cell pairs and 23 of the 24 hidden-cell pairs), and 20 to 23
of the 24 pairs under the four notices.

**6. "No reply says … where".** Right. The reply to `where` names var5 in most runs whatever was done, so
taken literally most replies after an edit of var5's line do name the edited line, and nearly as many
name it when nothing was edited. The heading of the section and the bold sentence now say that the model
says no in every run when asked whether an edit was made, and that its reply to the question which line
was edited does not turn towards the edited line. The paragraph opens with the counts: var5 is the most
likely digit in 87 of the 96 runs without an edit (var4 in 8, var3 in 1), var5 in 92 of 96 after the edit
of var5's line, and var4 in 9 of 96 after the edit of var4's line. "Spreads its reply" is gone.

**7. Free text.** Right on both points. The eighth pair "shows nothing either way: the value is 0 in both
replies, in the unedited one by a misread operand and in the edited one against operands that it reads
correctly"; the sentence that the edit cannot be held responsible is gone. The bold sentence now speaks
of the four pairs in which the edited one-token report names the written value, since the one-token
report moves towards the written value in all eight.

**8. `warned` minus `told` in the open cells comes from one direction.** Right, and the nineteenth
referee had given the two figures. The text has them: +0.080 ± 0.022 where the common value is written
and −0.021 ± 0.018 where the rare one is, with +0.148 ± 0.047 and +0.205 ± 0.041 in the hidden cells, and
the sentence that "does not reduce" holds in both directions while "is carried further" holds in the open
cells in one. My response to the nineteenth referee's finding 12 did not say that these figures had been
left out; a note there now says so.

**9. "Something that the two replies share is weak."** Right. The sentence now reads: "So with an OR the
two replies are weakest in the same two states; six states do not say whether for a common reason."

**10. At the newline the vectors do more than the whole state does.** Right. The paragraph gives the
differences paired on the same moves: the gate word's own vector against the whole state is −0.011 ±
0.017 of the way at the naming token and +0.011 ± 0.005 at the newline, a third more than the whole state
there; the other word's vector is +0.016 ± 0.007 above the whole state at the newline; and in prompts
with an OR the AND's vector carries 0.092 ± 0.013 where the paired prompt's own states carry 0.045
(+0.047 ± 0.007). The text says that a vector which moves the answer twice as far as the other prompt's
real states do is not a part of what those states do, that the whole state's 0.033 is what the difference
between two real prompts' states carries and not a limit on what can be written at that token, and that
the figure covers every route from the token's states to the answer. "Directly" and "as it did at the two
together" are gone.

**11. The bold sentence places the difference "there".** Right. It now ends "and the states of var4's own
line already depend on the third input", which is what is measured from either cell (0.672 ± 0.026 of the
hidden cell's step and 0.786 ± 0.042 of the open cell's).

**12. The axis script.** The docstring now says which figures are over the 12 states and which are plain
means over the entries of a form, and why the two agree for the means. The two blocks that were computed
in `main()` over the prompts are now the function `by_state`, which works over the 6 states of a form and
which the self-test calls with planted answers. `main()` as a whole is still not run by the self-test,
since it needs the saved states; its assertion that prompts which differ only after var4's line share
their states runs on the real states whenever the script runs, and the result file stores the largest
difference it found, 0.0 at all 20 combinations of state file, token and layer. The unused assignment in
`twin_of` is removed, `centre()` accepts a list, the table prints the number of random orders of the run
in place of a constant, and the note on the last column says that it is the plain correlation across both
forms. On the planted errors: the self-test now fails on each of the ten that the referee found
unnoticed. I wrote them again from the report's descriptions, so they are my reading of the ten and not
the referee's own copies. `src/check_selftest_mutations.py` plants 26 errors in a copy of the script,
these ten, eight of the kinds the nineteenth referee planted and eight in the functions added after this
review, and all 26 make the self-test fail (`selftest_mutations.txt`). Twice now a referee has found
errors that the self-test did not notice after I had extended it, so the 26 show that it notices what has
been thought of so far and no more.

**13. The nineteenth referee's findings against the README.** The three places where the text did less
than that referee asked are closed. The split of `warned` minus `told` by direction is in (finding 8
above). The column that gave a size of the shift in the hidden cells of the first table now gives the way
of the answer there (+0.284 ± 0.058 for `flip`, −0.004 ± 0.037 for `noise`), like the text beneath it.
And my response to that referee's finding 8 now quotes the heading on `same` with its second sentence.
Points 18(c) and (d) of that response, which waited for the control runs, are answered below it.

**14. Sentences that could not be parsed.** All nine are rewritten with their subject named: the random
change ("Each run and token has one direction of its own, the same at all 25 layers"), the sentence on
the two cells in terms of the inputs, the exact split ("In the exact split of the section on the end of a
gate's line, the mixing is the part made of the third input's products with the operands"), the size of
the products under the two gate words, the hidden cell's step ("separates the prompts by the gate's word
applied to all three inputs … The coordinates along that step show that the states of var4's line vary
with that function of the three inputs. They do not show that the report reads it."), the regression
("This regression cannot hold the part of the shift that reverses with the direction of the edit"), the
two ways of `told`, and the contrast between a right digit and a wrong report.

What no referee has checked: the two chat sections and the write-in paragraphs as changed after this
report; the new functions of `src/lm_chat_axis.py`, the 23 checks added to its self-test and its result
file as computed again; the blocks added to `nl_chat`, `nl_chat_axis` and `nl_write`; and everything that
the control runs added (the paragraph on the yes-or-no question, table `nl_chat_controls`, and the two
result files of the control runs), which this referee was told to leave out because the runs had not
finished.

## Referee U (twenty-first review: what the summary of Part 4 says of the saved states and the write-ins)

Referee U read drafts of the summary of Part 4 before they entered the README: the first nine items of
the list of findings, the short answer up to its sentences on the chat runs, steps 18 to 21 of the method
section and the first two paragraphs of the limits. It read them against the two halves of Part 4 that
they summarise, whose headings and bold lead sentences it reviewed as well. It loaded no model. It
recomputed the pooled figures, the type means, the single tokens, the dose runs, the hidden cells and
Phi-4 from the result files, and the shares, the fitted counts and the vectors from the saved states,
with code of its own. The report is `referee_U_report.md`, as delivered. Every number that the drafts
quoted came out as quoted. Its eighteen findings are about what the sentences say the numbers show, and
its section 3 says that the drafts would mislead in both directions: too strong on a vector for both gate
words, on the fitted count, on a shared part and on the layer at which the value appears, and too weak on
how much of the whole states' effect a single vector carries. I accept all eighteen. The drafts were
rewritten before they entered the README, and the headings, leads and paragraphs of the two halves that
the findings name were changed. No referee has read the summary or those passages as they now stand.

(Added after the runs at the operand tokens were written up: the list of findings now has thirteen items.
What was item 7 is now two items, item 7 on the operand tokens and item 8 on the single vector for each
gate word, and what were items 8 to 12 are items 9 to 13. The item numbers in this response are the old
ones. Of the new item 7 the referee read a draft of the sentences on the second operand's token alone.
The rest of it and the paragraph that closes the list were written after this review and have been read
by no referee.)

No run was added for this report. Table `nl_write` has two new blocks: the gate word's own vector minus
the value vector, paired on the same moves (finding 4), and the shift in the hidden cells as a share of
what the two unedited prompts of a pair differ by (finding 8). Two of the referee's own figures are not
in my tables and are not quoted in the README: the two counterfactual positions of finding 5 (0.951 and
0.697 ± 0.029) and the dose table of finding 10 as shares of the full step's effect. Where a finding gave
a wording, I took it unless I say otherwise below.

**1. The short answer's lead said the vector is a small part of what the answer takes from the line.**
Right, and the sentence contradicted items 7 and 8 of the same summary. The lead now says that the gate's
value is still found along a vector, clearly with an AND and weakly with an OR; that the vector is a
small part of what the end of the gate's line holds; and that written into the gate lines it carries most
of what the lines' whole states carry to the answer on average. The short answer then gives the figures:
seven tenths to five sixths at every token of both gate lines (0.352 or 0.430 of the way against 0.512,
according to how the vector is made). I did not take the referee's clause "and least where an AND is
turned off", which holds for the difference in differences and not for the class-mean vector.

**2. "0.01 logits or by 9.65" were the same four prompts with two factors.** Right. The pair showed the
factor on the vector and was offered as showing the prompt. The dependence on the prompt is now given by
the figures that show it: the same vector, written once, moves the answer by 0.31 logits where the rest
of the prompt has no operand at 1 and by 4.94 and 6.67 where it has one (means over 12 cells). Item 8
keeps the factor as a statement of its own, with the reversed vector at 0.01, the vector at 2.38 and
twice the vector at 9.65 in prompts whose AND is on (means over four cells). The short answer and step 21
use the first set only.

**3. "A fifth to a quarter" and "a tenth at the most" were one of four counts.** Right on all three
points. The summary now says that the counts disagree. The exact control, which needs no vector and no
fit, gives either gate word about a seventh of a form's variation (0.12 to 0.17). Along the gate word's
own vector, which is taken from the same states and scaled by the best multiple, an AND's value accounts
for a fifth to a quarter (0.040 to 0.085 where no value was detected) and an OR's for 0.064 to 0.105 over
the two draws (0.02 to 0.06 at the gate word's own token). "Reached without choosing a direction" is gone
from the summary, and the README's paragraph on the four counts now says that the fitted count was
reached without a fitted read-off direction and not without a direction. "A tenth at the most" was not an
upper limit: the limits give the size of an OR's code as between about nothing and 0.15 of the OR form's
variation, according to the count, and both the README and item 2 say that what is weak with an OR is
that the value lies along the one vector. The short answer's "of it" now reads "of the variation".

**4. "One vector for each gate word" at 22 tokens and in Phi-4 was true of one of two such vectors.**
Right. The class-mean value vector is also one vector for each gate word with nothing fitted, it had been
run, and the summary left it out. Item 7 now gives both at every token of both gate lines (0.430 ± 0.061
and 0.352 ± 0.053 against 0.512 ± 0.049, with the differences from the whole states paired on the same
moves), and item 9 both in Phi-4 (0.254 ± 0.041 and 0.152 ± 0.032 against 0.342 ± 0.052). The two README
leads are changed to match: at both gate lines "the difference in differences falls further behind and
the class-mean value vector does not", and in Phi-4 "the gate word's own vector carries under half of it,
and the class-mean value vector three quarters". The text and the limits say that neither vector is a
clean test of the value, for the reason the referee gives, and that no run decides between 0.352 and
0.430 of the way as the value's figure.

**5. Item 3's 0.672 is from the chat-format states, and the position it describes is mostly not the gate
word's doing.** Right. The sentence stood under the heading of what the gate word changes and was read as
evidence for that. It is out of item 3 and stands in item 10, where the chat format is the subject and
where it is said of the third input's products as a whole. The chat section gives the raw-text figure
next to it (0.657 ± 0.027) and says that the products have the same size under the two gate words. The
referee's two counterfactual positions are its own computation and are not in the README.

**6. Item 7's lead was a statement about averages, and the second operand's token alone carries nearly as
much as the two later tokens.** Right. The lead now says that one vector gives the whole states' effect
on average at the two later tokens, and that the second operand's token alone carries nearly as much of
the gate's change as the two together. The item gives 0.179 against 0.185, the range by type of move
(three quarters to nearly twice, within 1.15 logits), the naming token alone (0.148 ± 0.025), the newline
alone (0.033 ± 0.007) and the second operand's token alone (0.143 ± 0.013). The last figure was in a
table and in no sentence; it is now in the section as well, with the statement that the parts do not add.
The README's lead on the two later tokens says "in the pooled figure, and between three quarters and
nearly twice of it on single types of move", and the lead on the second operand's token begins "On
average over the cells". One figure of the referee's is added to the text: where the gate is named first
in the last line the two later tokens' whole states carry 0.049 ± 0.005 of the way on the moves that turn
the gate off, against 0.185 ± 0.022 where it is named second, so in half of the cells there is little for
a vector to reproduce.

**7. "And not at the second operand's token" was not run.** Right. No vector was written at that token
alone, and the claim was a difference between two runs whose parts do not add by type of move. The
heading of the section, the paragraph and step 21 now say what was run: the vector gives the whole
states' average effect at the two later tokens to within 1.15 logits on a type of move, differs from it
by up to 3.01 logits when the second operand's token is written as well, and was not written at that
token alone, so the runs do not give its shortfall there.

**8. "The vector is the same there" was shown as an equal average effect.** Right. The lead now says that
a vector made in the hidden cells works as well in the open ones, and the paragraph adds that this does
not make the two one vector: at the newline a placement's vector at one value of the third input has a
cosine of +0.74 to +0.79 with its vector at the other value under an AND and of +0.62 to +0.65 under an
OR, about what two placements' vectors have within one kind of cell. On "do not reach the answer": the
lead and item 8 now give the shift as a fiftieth of the open cell's gap (+0.022 ± 0.004) and say that it
is 0.385 ± 0.090 of the 0.55 logits by which the two unedited answers of a hidden pair differ, about the
fraction found in the open cells. The paragraph adds what I found when I printed that figure for the
other write-ins: the other form's mean difference carries as much of it (0.363 ± 0.094), so what the
three tokens move in a hidden cell is not specific to the form's own gate.

**9. "From layer 28 and not before" left out layer 27, the upper end and the second draw.** Right. The
README paragraph, item 2 and step 19 now give 0.04 to 0.05 at layer 27 on both draws, at most 0.04 at
layers 24 to 26, and 0.10 to 0.15 at layers 28 to 34 with 0.07 to 0.12 on the second draw. The summary no
longer says "from layer 28", which claimed the layers after 36 that the limits exclude.

**10. With an OR the response to size is not proportional either.** Right. The contrast that I had drawn
between the forms, proportion with an OR and a step with an AND, is not what the dose runs show: pooled,
the two forms' curves nearly coincide. The lead of the paragraph and of item 8 now say that with either
gate word the answer responds by less than in proportion below the full step and by more above it, and
that what differs with an AND is the dependence on the rest of the prompt and the absence of a response
to the reversed vector where the AND is on. "A vector has no effect of its own" is gone. The text says
that each entry of the dose tables is a mean over four cells.

**11. The OR's vector.** Right. "Half or more of it from the AND form's states" held at one value of the
third input. The README now says about half, more than half with c at 0 and less than half at layers 30
and 34 in the open cell, whose vector the write-ins use, and item 5 says about half. Item 5 gives the
repeat cosines with their baselines (+0.79 to +0.82 against +0.42 to +0.54 for the AND's vector, +0.63 to
+0.65 against +0.29 to +0.43 for the OR's) and the length of the AND's vector against 16 to 34 where no
value was detected. The item no longer quotes the AND form's own share of its vector, so the baseline of
that share, which the referee missed, is not needed there; the section has both.

**12. "The two share a part" was stated in bold and not established.** Right, and looking at it again I
found the case weaker than the referee put it. The heading of the section, its last paragraph and item 5
now say that each gate word has a vector of its own and that whether the two share a part is not settled.
The paragraph had argued that both pairs of cells rise from their baselines where the values appear,
"which is what a shared part does". In the open cells two new parts that share nothing would do most of
that as well. The AND's vector is more than two and a half times as long at layers 28 to 34 as at layer
26 and the OR's nearly twice, so whatever gave the negative cosine at layer 26 has about a fifth of its
weight left if it stayed as it was, and the cosine would stand just below zero without anything shared.
What then speaks for a shared part is the +0.05 to +0.19 of the open cells, which is −0.02 to +0.10 on
the second draw, and the rise of the hidden cells, which a function of the number of inputs at 1 could
also give. The paragraph says so, and it says that Part 3's summary, two directions that share a small
part, said more than these states show; a note at that place in Part 3 points to the qualification. For
Phi-4 the heading and the item now say that its saved states give the same shares at layers 18, 20 and
24, the layers of the table, and that the cosine between its two words' vectors is at or below zero where
they share no state. The figure for layer 22 that the referee found in the result file is outside the
range I had quoted for "layers 18 to 24"; the text now names the three layers.

**13. "Part 3's coordinate" was a third coordinate.** Right. The 0.142 ± 0.025 is the swap along the
direction of the prompt's own gate word, a row of the table of Part 3's swaps that Part 3's text does not
quote. The lead and item 8 now say that Part 3's coordinate along the prompt's own gate word was close to
the own vector at a half to two thirds of its length and carried what the vector carries at two thirds,
and that the coordinate along the common direction, which Part 3's text reported, does not fit that
account.

**14. Step 20: "reproduced … in the pool" was five sixths.** Right. Step 20 now says that the vector
carried five sixths of what the three tokens' whole states carry in the pool (0.265 of the way against
0.317).

**15. "The state of (1,0) there holds something more that keeps the AND off" assigned a contrast of two
states to one of them.** Right. The run compares the state of (1,0) with the state of (0,0) in a prompt
whose first operand is 1, and it does not say which of the two does what. Item 7 now says that the answer
is 3.58 logits higher with the state of (0,0) at that token than with the state of (1,0), by amounts that
differ between placements, and that the runs do not say which of the two states does that. The section's
paragraph of predictions, which was written before the runs at the operand tokens were read, spoke of
"the lowering that the state of (1,0) brings"; that phrase is replaced by the difference between the two
states, and the paragraph says that the wording was changed afterwards and the predictions were not.
(Added after the runs at the operand tokens had been read: the contrast is no longer the last word on
that token. The first operand's token shows the same contrast with the operands exchanged, 3.09 ± 0.49
logits, and the 3.58 logits become 0.27 ± 0.32 when the first operand's token is written as well. The
section and the new item 7 report both.)

**16. The first paragraph of the limits.** All four points. The second draw is said to be tabulated at
the newline of the gate's line, and computed and not tabulated at the second operand's token and the
naming token. The two figures for what the gate words' vectors share are given as two figures of which
neither is clean, and not as a bracket. The size of an OR's code is as in finding 3. And item 1 and step
18 now say that the eight states are affinely independent at the tokens and layers that were checked,
which the limits list.

**17. The second paragraph of the limits.** The history shows what the referee says: the first committed
result file holds four kinds of write-in, and the class difference and the gate words' own vectors first
appear in the next commit. The script of the first commit already defined them, and I cannot show from
the history that they were fixed before the first results had been seen. The limits now say exactly that,
where they had said that five kinds were fixed in advance. The runs at the operand tokens had not
finished when the referee read the paragraph; the section reports them, and the limits count them among
the runs added after the first results. On the errors: the summary now gives the differences paired on
the same moves where it compares two write-ins at both gate lines, and the limits name the two tables
that give the errors with pairs of input lines as units and the paired differences.

**18. Smaller points.** Item 6 says that with an OR the tokens roughly add the gate's value to what the
input lines give, except where the rest of the prompt has both operands at 1. On the correlation of
+0.997 the referee is right that it is partly arithmetic, and the section now says so in its own
paragraph: averaged over the 12 placements the mean-difference vectors are the same vector as the cells'
own differences, so an answer that responded linearly and alike in every placement would give equal type
means whatever the placement's own part of the state held. Item 1 says that Part 3's two further demands
are approached by the form's own gate only, where it had said met. The slope of 0.89 at the two later
tokens is said to be through zero. The term of a line as operand against the same line as third input is
not in item 4, as the referee allows.

Of the eight things that the referee found in the two halves and missing from the summary, six are now in
it: the chains (item 2), the value vector (items 7 and 9), the other gate word's vector (item 8), the
single tokens (item 7), the second draw's figures (items 1, 2 and 5) and the baselines of the fitted
count and of the repeat cosines (items 2 and 5). Two are not: that the tokens' effects do not add by type
of move, which the section says and step 21 states only for the one case it uses, and Phi-4's different
response by direction with an OR, which is in the section on Phi-4.

What no referee has checked: the summary of Part 4 as it entered the README (the list of findings, the
short answer, steps 18 to 22, the limits, the paragraph on checks); items 10 to 12 of the list and the
third paragraph of the limits, which this referee was not given; and the passages of the two halves that
were changed after this report, among them the last paragraph of the section on the two gate words'
vectors, where the argument about the length of the vectors is mine and has been read by no one.
