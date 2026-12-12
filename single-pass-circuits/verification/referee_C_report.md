# Referee C: the code written after the first two referee reports

I found no error in the wrapper, the swap test, the swaps in parts, the two exact decompositions, the scoring
of the edits or the table code. Every number I recomputed from the saved activations and from the stored
per-prompt values agrees with the result files and with the README, with two exceptions: one result file is
older than the activations it should come from, which moves six README numbers by 0.01 (finding 3), and one
README number is off by 0.02 (finding 4). Two readings in the README are not supported by the computations
they cite: the reading of the two-level "gate-word" statistic (finding 1), and the account of what the
one-direction edits leave out (finding 2). The repository's own checks do not cover the case that matters
for finding 1, nor most of the newest code (finding 5).

## What I reviewed and how

The state reviewed is branch `claude/wizardly-hamilton-3ad08h` at commit `b81c084d`, with the working tree as
it stood at 08:16 UTC on 2026-12-12. The author committed three times during the review. I re-read every
README passage that changed; the source files in scope (`lm.py`, `lm_tools.py`, `lm_window.py`,
`lm_operands.py`, `lm_depth2.py`, `lm_anova.py`, `checks.py`, `report_tables.py`) did not change between
07:49 and 08:16. README line numbers below are those of that state.

I did not run either 3B model. The evidence is of five kinds: reading the code; recomputing reported numbers
with my own code from `runs/acts/*.npz` and from the per-prompt logit differences stored in `results/*.json`;
the author's checks, run by me; planted states pushed through the author's own functions; and one run of
`src/lm_window.py` on SmolLM2-135M with one thread. My scripts are listed at the end. They are in a scratch
folder that is not kept, so each finding says what was computed.

"ld" is the logit difference. Triples are AND, OR, XOR unless said otherwise.

## Findings

### 1. WEAKNESS. The two-level gate-word statistic cannot tell whether a token holds the middle gate's value

**What the code does.** `src/lm_depth2.py`, `analyse`, lines 206 to 229. For each of 12 pairs of groups on
the same lines, one with AND and one with OR as the middle gate, it forms D = (pair term of `a` and `b`
under AND) minus (the same under OR), and S_r = −(term of r under AND + term of r under OR) for r = a, b, c.
It reports the mean over the 12 pairs of S_r·D/|D|² (`proj_a`, `proj_b`, `proj_c`) and of |D|/|S_a|
(`len_over_a`). I reproduced these values to two decimals from the saved activations, for both result files,
at four tokens and layers 8 to 32.

**What it is said to do.** README lines 953 to 957: "If the token holds the gate's value, the terms of `a`
and of `b`, added over the two gate words, contain exactly that difference (their component along it, in
units of its length, is 1) and the term of `c` does not (0). For a token that holds the circuit's answer the
three numbers are 1, 1 and 3. On planted states the statistic returns these values (`checks.py geometry`)."
Lines 969 to 973 read the table: "No token shows the pattern of a stored value in both draws. The nearest is
the end of the middle gate's own line, where from layer 28 the operands' terms have 0.37 to 1.12 of the
component that a stored value needs; in the first draw the third input has as much, which a stored value of
the gate does not give." The rows printed by `report_tables.py` (line 489) are labelled "(1 for a stored
value of the middle gate or of the answer)" and "(0 for a stored value of the middle gate, 3 for the
answer)". The short answer (line 70) says: "No token holds the middle gate's value the way the small model's
use sites do."

**Why they differ.** The values 1, 1, 0 follow from a stored value only under two conditions that the README
does not state and that the model's states do not meet.

(a) What each input contributes itself has to be orthogonal to D. The code comment says so (line 211: "if
what an input contributes itself is orthogonal to D"); the README and the table labels say "exactly". I
planted states through `analyse` in the way `checks.py` does. With the gate's value stored exactly as in the
author's planted case, and the three inputs also written on one shared axis that has a cosine of +0.2 or
−0.2 with the gate's axis, the statistic no longer returns 1, 1, 0. With no gate value at all it returns
numbers of the same size:

| planted state | a | b | c | \|D\|/\|S_a\| |
|---|---|---|---|---|
| circuit's answer on its own orthogonal axis (not in `checks.py`) | +1.00 | +1.00 | +3.00 | 0.45 |
| gate value on its own orthogonal axis (the case in `checks.py`) | +1.00 | +1.00 | −0.00 | 0.71 |
| gate value as before; the inputs also add a count (weights 1, 1, 1.4, times 4) on one shared axis that has cosine +0.1 with the gate's axis | +1.40 | +1.40 | +0.56 | 0.23 |
| the same, cosine +0.2 | +1.80 | +1.80 | +1.12 | 0.23 |
| the same, cosine +0.3 | +2.20 | +2.20 | +1.68 | 0.22 |
| the same, cosine −0.2 | +0.20 | +0.20 | −1.12 | 0.25 |
| no gate value; the same count on the shared axis; the parity of a and b with the sign of the gate word (+ under AND, − under OR), on an axis with cosine +0.3 to the shared axis | −1.20 | −1.20 | −1.68 | 0.24 |
| the same, cosine +0.6 | −2.40 | −2.40 | −3.36 | 0.24 |

The lengths were chosen so that |D|/|S_a| is near the model's 0.16 to 0.37. A stored value can therefore give
any number for `c`, and a state without one can give numbers of the size the README table shows. The README
table itself shows that the premises fail in the model. If D were the stored value's share of the pair term
and the inputs' own contributions were orthogonal to it, none of the three numbers could be negative: they
are 1, 1, 0 for the gate's value, 1, 1, 3 for the answer, 1, 1 and a number between 0 and 3 for both
together, and 0, 0, 0 where D is something the inputs' terms do not share. The row for the last prompt token
in the second draw has −0.58, −0.56; −0.66 at layer 24.

(b) Everything else the token holds about a pair has to be the same under the two gate words (README line
953: "whatever else the token holds about the pair cancels"). It is not the same. A stored value of
AND(a, b) or OR(a, b) has no term for the pair `a`, `c`, so the same difference taken for the ac term should
be zero. At the end of the middle gate's line its length is 0.90 to 0.96 of |D| in the first draw and 0.84
to 0.88 in the second (layers 20 to 32, mean lengths over the distinct pairs). The gate word changes a pair
term the gate does not compute almost as much as the one it does. Unless the ab term is spared what the ac
term receives, most of D is not the gate's value.

Three further points about the numbers in the table.

(c) The reported number is a mean of ratios whose denominators are short vectors, and it scatters. At the
end of the middle gate's line at layer 32, first draw, the six distinct pairs give for `a`: −0.49, +2.35,
−1.37, +3.12, +1.30, +1.81, and for `c`: −0.03, +3.10, −0.16, +3.09, +2.45, +3.11. The README reports their
means, +1.12 and +1.93. Summing numerators and denominators over the pairs instead gives a different
picture at that token:

| end of the middle gate's line | as in the README (mean of ratios): a, b; c | ratio of sums: a, b; c |
|---|---|---|
| first draw, layer 28 | +0.55, +0.47; +0.55 | +0.14, +0.25; +0.38 |
| first draw, layer 32 | +1.12, +0.92; +1.93 | −0.12, −0.18; +0.79 |
| second draw, layer 28 | +0.49, +0.57; −0.06 | +0.43, +0.43; −0.02 |
| second draw, layer 32 | +0.43, +0.37; −0.19 | +0.39, +0.26; −0.09 |

(d) At the end of the middle gate's line the 12 pairs are 6 pairs counted twice. The prompts of the two
orders of the last gate's operands are identical up to that token, and the two D vectors are identical
(largest difference 0.000). The means are unaffected; any spread over "12" pairs or groups at tokens before
the last gate's line is a spread over 6.

(e) The table has no scale for what "nothing" looks like. The same statistic at the last prompt token at
layer 20, where the README says the pair term hardly depends on the gate word, is −1.75, −1.52; −1.47 in the
first draw and −1.29, −1.38; −1.37 in the second. A second scale comes from putting the gate-word part of the
ac term, or of the bc term, in place of D; a stored value of the middle gate contributes nothing to either.
At the last token in the second draw at layer 24 these substitutes give −0.70, −0.81, −0.74 and −0.79, −0.72,
−0.80, and the README's row for that cell is −0.58, −0.56; −0.66. The three inputs and the three pair terms
all give about the same number there, which is the pattern of no stored value. At the end of the middle
gate's line in the first draw at layer 32 the substitutes give +0.11, +1.06, +0.37 and +0.99, +0.16, +0.38.

**How verified.** `d2_recompute.py` (my own decomposition from the prompt texts and activations; agreement
with both JSON files), `d2_planted.py` (the table under (a), through `lm_depth2.analyse`), `d2_shared.py`
(length of the ac difference; per-pair values), `d2_ratio.py` (ratio of sums; the substitute pair terms),
`d2_consist.py` (distinct pairs; cosines between the D of different pairs).

**What is affected.** The numbers in the README table at lines 960 to 967 are what the code computes. The
reading at lines 969 to 973 and the row labels are not supported. "0.37 to 1.12 of the component that a
stored value needs" rests on the mean of ratios (+1.12 and +0.92 become −0.12 and −0.18 as a ratio of sums).
"In the first draw the third input has as much, which a stored value of the gate does not give" does not
count against a stored value, because by (a) a stored value can give any number for `c`. "At the last prompt
token the two draws disagree in sign" describes numbers that are at the level of the substitutes in (e).

The sentence in the short answer is supported better by three other facts in the same files than by this
table. The gate-word part of the pair term is short: |D|/|S_a| is 0.16 to 0.37 (reproduced). It is hardly
longer than the gate-word part of a pair term the gate does not compute (b). And it is not one direction: the
cosine between the D of two pairs with different operand lines is +0.07 to +0.35 at the end of the middle
gate's line and −0.14 to +0.22 at the last token (layers 16 to 32, both draws), against 0.70 to 0.79 and 0.65
to 0.84 for the same two lines in the other order, where a value of `var4` kept on a direction of its own
would give the same D for every pair. These bound how large a stored value could be. They do not exclude a
small one: in the second draw the end of the middle gate's line gives +0.43, +0.43; −0.02 at layer 28 and
+0.39, +0.26; −0.09 at layer 32 as a ratio of sums, where the substitutes of (e), computed as the README
computes its statistic, stay within ±0.25 at that token in that draw. The first draw does not show it.

**What would decide it.** Print the substitute rows (ac, bc) and the spread over the distinct pairs next to
the statistic, and state the orthogonality condition in the README and in the row labels. The test that
does not depend on either condition is an edit: move the token along D and see whether the answer follows
the middle gate's value where the last gate reads it and stays where the last gate hides it.

### 2. WEAKNESS. "What the edits miss is the pair term" compares two different interventions, and the XOR numbers contradict it

**What the code does.** A held edit (`src/lm_operands.py`, lines 531 to 537) sets, at the three answer
tokens and at every layer from a starting layer to the last, the coordinate along that layer's class-mean
direction to the prompt's own unedited coordinate plus or minus the class gap. A partial swap
(`src/lm_window.py`, lines 194 to 222) writes the state with some of the eight terms reversed at one layer,
and the later layers run free. I reproduced the numbers of both from the stored per-prompt values.

**What it is said to do.** README lines 765 to 767: "For AND and OR the answer is built mostly from the
operand's own term. After layer 28 it reproduces 0.75 and 0.63 of the real change, which is about what the
held edits along the role direction reproduce (0.62 and 0.65)". Lines 775 to 779: "One depends on the
operand's value alone and lies mostly along a direction shared by whatever variable fills the role; this is
the part an edit along 'the direction of the variable' can move. The other depends on the two operands
together. To change it as the circuit says, an edit has to know the other operand's value, and no fixed
direction for one variable does." The short answer (line 63): "A direction for one variable can move the
first part only." Limits (line 1180): "The partial swaps say where the rest is: in the term of the operand
pair and, for XOR, in terms with unused inputs." Lines 868 to 870 make the same comparison for GT.

**Why they differ.** The comparison sets an edit held from layer 0 through layer 35 against a swap made at
layer 28 alone. Slopes against the real change, first operand, from the stored files:

| intervention | AND | OR | XOR |
|---|---|---|---|
| one direction, held from layer 0 | 0.62 | 0.65 | 0.50 |
| one direction, held from layer 24 | 0.63 | 0.66 | 0.49 |
| one direction, held from layer 28 | 0.45 | 0.39 | 0.28 |
| one direction, added once at layer 24 | 0.27 | 0.30 | 0.16 |
| own term reversed at layer 24 | 0.35 | 0.36 | 0.16 |
| own term reversed at layer 26 | 0.67 | 0.55 | 0.20 |
| own term reversed at layer 28 | 0.75 | 0.63 | 0.30 |
| pair term reversed at layer 28 | 0.15 | 0.19 | 0.40 |

Two things in the table go against the account.

With the same starting layer the one direction reproduces less than the own term: 0.45 and 0.39 against 0.75
and 0.63 at layer 28, and 0.27 and 0.30 against 0.35 and 0.36 at layer 24. So for AND and OR part of what the
edit misses is in the own term itself, and the agreement of 0.62 and 0.65 with 0.75 and 0.63 is between an
edit applied at every layer from 0 to 35 and a swap applied at layer 28 only.

For XOR the edit held from layer 0 reproduces 0.50, more than the whole own term reversed at layer 28 (0.30)
or earlier (0.16, 0.20). An edit whose shift depends on the operand's value alone changes only the own term
of the state at the layer where it is made. The layers after it recompute the rest from the edited
coordinate. The README's own table by cell shows the result (lines 721 to 724): the same push of the first
operand moves the XOR logit difference by +1.61 when the second operand is 0 and by −0.65 when it is 1, and
by −0.48 and +1.81 for the opposite push. The effect on the answer depends on the other operand, which is
what the pair term carries. "A direction for one variable can move the first part only" is true of the state
at the edited layer and not of the answer, and "the rest is in the pair term" does not hold for XOR as an
account of the edits' shortfall.

**How verified.** `o1_operands.py` (slopes and flip rates of every held and added edit from `held_ld` and
`add_ld` in `lm_operands_coder3b_allcells.json`, against the really flipped partner found by my own lookup;
the script's own scores agree) and `w1_window.py` (the same for `lm_terms_coder3b_allcells.json`).

**What is affected.** The interpretation in the five passages quoted. No number changes; the table of
partial swaps is correct (see the list of verified items).

**What would decide it.** Two runs that the scripts do not yet make: the own term reversed at every layer
from 24 (or 28) to the last, which is then like for like with the held one-direction edit, and the
one-direction edit at layer 28 alone, which is like for like with the swap. The gap between the held own
term and the whole swap is what no function of one operand can reach.

### 3. ERROR (second decimals). The GT decomposition in the README is from an earlier run than the saved activations

**What the code does.** `src/lm_anova.py` reads `runs/acts/coder3b_asym_gtlt.npz`. That file was rewritten
at 06:49:51 by the two-thread rerun of `lm_operands.py` (its JSON: 06:58:55).
`results/lm_anova_coder3b_asym.json` was written at 06:41:08, before it, and was not redone. `run_all.sh`
(line 119) runs `lm_anova.py` after the operands run, so a rerun does not give the README's digits.

**What it is said to do.** README lines 798 to 800: "the logit difference has 0.32 of its variance in the
first operand, 0.35 in the second and 0.07 in the pair, where the gate itself has a third in each, and 0.26
in sets with an unused input." And the four GT rows of the table at lines 813 to 816.

**Why they differ, and how verified.** My own decomposition of the current npz (`a1_recompute.py asym_gtlt`,
`a2_states.py asym_gtlt`) gives 0.319, 0.359, 0.067 and 0.255, where the JSON has 0.320, 0.350, 0.069 and
0.262. In the role table five cells move by 0.01: "the same input line in the same slot" at layer 24 is +0.91
(README +0.90); "another input line in the same slot" is +0.27 at layer 8 and +0.45 at layer 16 (README +0.28
and +0.46); "another input line in the other slot" likewise +0.27 and +0.45. The state's variance shares
differ by up to 0.005. The other two decomposition files (`lm_anova_coder3b_allcells.json`,
`lm_anova_coder3b_asym_shots11.json`) reproduce from their npz files exactly. The GT cell means, accuracies,
edits and partial swaps in the README do belong to the current npz: the ld of the 140 test prompts in
`lm_operands_coder3b_asym.json` and `lm_terms_coder3b_asym.json` equal the npz values.

**What is affected.** "0.35 in the second" should be 0.36, "0.26 in sets with an unused input" is 0.255, and
five table cells change by 0.01. No conclusion changes. Rerunning `lm_anova.py` on the current file and
regenerating the table fixes it.

### 4. ERROR (one number). "those for XOR by at most 0.11 up to layer 28"

README lines 808 to 809: "The rows for OR differ from those for AND by at most 0.06, and those for XOR by at
most 0.11 up to layer 28". In `results/lm_anova_coder3b_allcells.json`, which I reproduced from the
activations, the largest difference between an XOR row and the AND row at the table's layers up to 28 is 0.13:
"another input line in the other slot" at layer 28 is 0.615 for XOR and 0.745 for AND. 0.115 is the figure
for the row "another input line in the same slot" (0.636 against 0.751). The figure for OR is right (0.057).
Script: `a3_roles_claims.py`.

### 5. WEAKNESS. `checks.py geometry` does not plant the cases the README cites it for, and the newest code has no check

`src/checks.py`, lines 355 to 403, plants two states through `lm_depth2.analyse`: a stored gate value with
every axis orthogonal (asserts 1, 1, 0) and a weighted count (asserts D = 0). README lines 956 to 957 say of
the values 1, 1, 0 and 1, 1, 3: "On planted states the statistic returns these values (`checks.py
geometry`)." The case 1, 1, 3 is not planted. I planted it, and `analyse` returns +1.00, +1.00, +3.00, so
the number is right and the check does not show it. No planted case lets an input's axis overlap the gate's
axis, which is the case that decides how the statistic may be read (finding 1a). The check passes as it
stands (13 cases, ALL PASS when I ran it).

The one-gate part of `check_geometry` does test what its names say for `line_geometry`, `line_effects`,
`cell_geometry` and `count_check`: four planted codes with different known answers, recovered exactly
without scatter. With scatter only the line statistics are asserted (below 0.15); the role-cosine deviation
it prints, up to 0.41, is not, and the code comment explains why.

Nothing in `checks.py` exercises `direction()`, the choice of gate lines for `xline` and `xother`, the
functions of `lm_anova.py`, the sorting of terms into own, pair and rest in `term_shift` (the run-time assert
at `lm_window.py` line 212 covers only all eight together), the flip and slope scoring, or
`report_tables.py`. I checked each of these by independent recomputation and found them right (next
section). The weakness is that the repository's own checks would not catch a regression there.

### 6. NOTE. The gate word's move of the pair term in the logit is not distinguishable from zero in the second draw; its move of the threshold is solid in both

Per pair of groups, the pair term under AND minus the pair term under OR has mean 0.197 and standard
deviation 0.194 over 12 pairs in the first draw (mean over standard error 3.4), and 0.086 and 0.219 in the
second (1.3). README line 946 gives the second as "the gate word moves the pair term by 0.08 of the summed
terms of `a`" with no spread. The move of the mean term, added at lines 923 to 925 and 946 to 947, is
positive in all 12 pairs in both draws: 0.655 (standard deviation 0.221) and 0.352 (0.170). I reproduced
+0.56, −0.10, 0.65, 0.53 and 0.31 (`d2_mean.py`).

### 7. NOTE. Two ranges are the first draw's only

README lines 975 to 977: the cosine of the pair term between the AND and the OR version is "+0.77 to +0.97
at layers 8, 12, 16 and 20 at the three tokens, and +0.53 to +0.89 from layer 24 on". These are the first
draw (0.770 to 0.974, and 0.531 to 0.888 over layers 24 to 35). The second draw gives 0.730 to 0.953 and
0.585 to 0.736. The sentence before it (0.16 to 0.37) covers both draws, so a reader takes these two ranges
to cover both as well.

### 8. NOTE. The gloss on the `xother` edit is looser than the edit

README lines 680 to 682: "An edit that says '`var3` is now 1' along the direction that `var3` has when it is
an operand moves the answer of a gate that does not read `var3`." In `lm_operands.py` (lines 458 to 464 and
533 to 536) the direction is the mean effect of the two unused lines measured where they are operands, and
the push starts from the prompt's own coordinate and has the sign that would flip the first operand. The sign
does not depend on the value `var3` has in the prompt, so in about half the prompts the edit pushes past the
value `var3` already has. The conclusion drawn from the row does not depend on the gloss.

### 9. NOTE. On the tiny model the slope is unstable, for a reason that does not touch the 3B results

In my SmolLM2-135M run the self control at layer 10 has slope +0.11. The logits of that model are on a 0.25
grid, the real changes of the 18 test prompts are 0 or ±0.25, and the two prompts that moved by one step are
the two in the short last batch. This is the batch-shape rounding that `checks.py lm` allows for. In the 3B
run the self control at layer 20 has slope 0.000 and a largest shift of one grid step (0.125).

## Verified and found correct

**The wrapper (`lm.py`, `lm_tools.py`).** I read the hook placement (layer l is the residual stream after
block l; edit hooks are registered before the cache hooks), the token positions with the cached prefix, the
right padding and the three edit modes, and found no off-by-one. `python src/checks.py lm --model
HuggingFaceTB/SmolLM2-135M --threads 1`: ALL PASS, 21 checks (cached prefix against full prompt, batch
against single, final norm and unembedding of the cached last layer, own state written back at every layer,
a whole run patched in at one layer, at the last layer and at all layers, held edits of step zero, read-back
of the edited coordinate and of an added vector, edits per row of a batch, token spans).
`verification/checks_lm_coder3b.txt` records the same 21 checks passing on the 3B model; I did not rerun it.
Three identities in the stored 3B results confirm the wrapper there. The swap after the last layer (35)
gives exactly the flipped prompt's ld on all 278 test prompts, which also confirms the last-layer fix. The
self control changes no ld by more than one grid step. The unedited ld of the test prompts and of their
partners is identical across the separate two-thread runs: for the three gates the `lm_operands.py` run that
wrote the npz, the `lm_window.py` run and the partial-swap run (278 of 278); for GT the `lm_operands.py` run
and the partial-swap run (140 of 140).

**The swap test (`lm_window.py`).** From the npz I drew the test set again (Random(51) shuffle of the
prompts that are right with a nonzero ld; 180, 181 and 150 such prompts; 64, 64 and 150 drawn) and got the
stored 278. For every test prompt the stored partner is the prompt with the first operand flipped and
nothing else, and `should_flip` is right (215 change, 63 stay). From the stored per-prompt ld I recomputed
every slope (regression through the origin), every flip rate with the tie rule, and the slopes by gate, for
all edits in both files; all agree with the JSON to 1e-9 and with the README table (slopes 0.00, 0.01, 0.04,
0.11, 0.39, 0.66, 0.94, 1.00 for layers 12 to 35; self 0.000; line 8 to 20 0.03; `spec` 0.12; `xo` 0.33;
probe 0.01 and 0.00). A regression with an intercept differs from the one through the origin by at most
0.003. The really flipped prompt changes 0.826 of 215 and 0.048 of 63.

**The swaps in parts.** The algebra of `term_shift` (lines 194 to 207) is right: reversing the term of a set
S adds −2·χ_S(v)·c_S, and the sets containing the operand are sorted correctly into own, pair and the six
others. `term_check` is 0.0 in both result files. All 15 cells of the new README table (lines 755 to 761)
agree with my recomputation by gate, as do "0.80 of the 215 ... none of the 63" and the GT paragraph (0.75,
0.15, 0.89; 0.47, 0.10, 0.58 of 0.66; 0.81 of 75 and 0.17 of 65). The statement that a result held on one
direction and read linearly gives half for either term is correct algebra for AND, OR and GT. On the tiny
model (576 prompts, 18 test prompts) the swap after the last layer gives the flipped prompt's ld exactly, and
all eight terms reversed give the same ld as the swap, prompt by prompt, at layers 10 and 29.

**Two levels (`lm_depth2.py`).** Parsing the 192 prompt texts myself, I reproduced for both draws: accuracy
(0.872 and 0.815, 7 ties each), accuracy by form, all 16 cell means and shares right, the seven coefficients
with their standard deviations, the share of variance in single inputs (0.957 and 0.938; 0.934 and 0.922),
D and the S values in the logit (0.197 of 1.241; 0.086 of 1.120) and the mean terms. For the states I
reproduced, at four of the six stored tokens (the middle gate's second operand, the end of its line, the
token that names it in the last gate's line, the last prompt token) and at layers 8 to 32, the gate-word
statistics and the AND-against-OR cosines of the pair term to two decimals against the JSON, and the
variance shares the README quotes. The sign convention (a coefficient is the mean over even parity minus the
mean over odd parity, halved) and the circuit's own coefficients (−1/8, −1/8, −3/8, ±1/8; single-input share
11/15) are right. "End of the middle gate's line" is the newline of line 4. Each group holds all 8
assignments, and the two groups of a pair share their lines.

**One gate, exact decomposition (`lm_anova.py`).** By a 16 × 16 Hadamard solve of my own I reproduced, for
the 576 prompts: accuracies, cell means and interactions, pooled variance shares of ld, the sign of the pair
term in 12 of 12 gate lines for each gate, and the statements about the XOR leak; for the states at layers 8
to 32, the variance shares, the four role rows for AND, OR and XOR, and the cosines of a term between gate
lines (largest difference from the JSON 0.0000). The probes reproduce to three decimals with
`numpy.linalg.lstsq` on my own design (AND and XOR, layers 8 to 32); adding an intercept to the
leave-one-assignment-out probe changes the pair accuracy by at most 0.035 and no conclusion. The second draw
for GT reproduces exactly; the first-draw GT file is finding 3.

**One gate, edits (`lm_operands.py`).** From `held_ld` and `add_ld`, and for the five rows that come from the
swap-test file from its per-prompt ld, I recomputed every row of the README table at lines 660 to 672, flip
rates and slopes by gate. I also recomputed the table by cell (12 rows), the GT table at lines 844 to 851,
the GT statements
by cell (+0.50, +0.35; −0.74, −0.70; +2.06, +0.82; +0.69, +0.65) and the second-draw GT sentence (0.47 of 69,
0.11 of 75, slope 0.53, r 0.83; 0.24 of 58, 0.02 of 86, slope 0.26, r 0.63). The script's own scores agree
with mine. From the activations I recomputed the line geometry (`other_line`, `other_slot`, `other_both`,
`unused_other_line`, `len_unused_over_operand`; equal to the JSON to 1e-6 for the three gates at six
layers), and the cosines between the class-mean directions of the first operand, the second operand and an
unused input at the last token (within 0.003 of the JSON). The gate lines chosen for `xline` (5) and
`xother` (8) are the ones the docstring names, and neither uses the test prompt's own gate line.

**Tables (`report_tables.py`).** I read `lm_window`, `lm_depth2`, `lm_anova`, `lm_lines`, `lm_operands`,
`lm_operands_cf` and `lm_threads` against the JSON fields they print and found the labels to match. I ran
`lm_window` and `lm_depth2` and compared the output with my own numbers. Ratios are formed as the labels say:
slopes and "state moved" are ratios of sums, the ld variance shares are pooled, the state variance shares are
means over groups, and the gate-word statistic is a mean of ratios (see finding 1c). The thread note is right:
244 test prompts in common, 88 differ, 87 by one grid step and one by two.

**The author's checks.** `python src/checks.py geometry`: ALL PASS, 13 cases.

## What I could not check, and why

1. Neither 3B model was run. That the hooks wrote what the scripts intended, in the 3B model and at all
   three answer tokens, rests on the author's stored check output, on the tiny-model runs and on the
   identities listed above.
2. The npz files hold the last prompt token only. The directions, term shifts and probes at the first two
   answer tokens could not be recomputed, nor anything that needs the residuals of an edited run: the
   "state moved" numbers, the share of prompts for which the probe reads the other value, the gaps and the
   probe's step. For these I compared the JSON, the tables and the README with one another, which agree.
3. The Phi-4-mini results were being produced during the review and I did not read them.
4. `figures.py` and the figures.
5. `cell_geometry`, `count_check` and the `lm_cells` table were read in part and not recomputed. The parts
   of Part 2 that rest on older scripts (`lm_ans.py`, `lm_inplace.py`, `lm_paths.py`, `lm_probe.py`, the
   behaviour runs) are outside this review.
6. README passages still marked TODO.
7. Why the number of threads moves the logits. I confirmed only that it does, by grid steps.

## Scripts

All in `/tmp/claude-0/s/147155282820/scratchpad/refC/`, a scratch folder that is not kept.

| script | what it does |
|---|---|
| `d2_recompute.py`, `d2_mean.py` | two-level decomposition from the prompt texts and activations; mean term by form |
| `d2_planted.py` | planted states through `lm_depth2.analyse` (finding 1a) |
| `d2_shared.py`, `d2_ratio.py`, `d2_consist.py` | per-pair values, ratio of sums, substitute pair terms, distinct pairs, cosines between pairs (finding 1) |
| `a1_recompute.py`, `a2_states.py`, `a3_roles_claims.py`, `a4_probes.py` | one-gate decomposition of ld and of the states, role rows, probes |
| `w1_window.py`, `w2_asym.py` | test-set draw, partners, slopes and flip rates of the swap test and the partial swaps |
| `o1_operands.py`, `o2_gt_y.py`, `o3_dirs.py`, `l1_lines.py` | edit tables from per-prompt values; direction cosines and line geometry from the activations |
| `tiny_window.json` | output of `lm_window.py` on SmolLM2-135M |
