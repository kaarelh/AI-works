# Referee O: the second half of Part 4 (write-ins without a direction), the chat scripts, the Part 4 table functions

Reviewed: the draft `/tmp/claude-0/s/147155282820/scratchpad/nl/part4_draft2.md` (92 lines, as of 06:26; line numbers below are its own); `src/lm_depth2_write.py` and `src/lm_depth2_write_sizes.py` as of 06:38 (with `inpa`); `results/lm_depth2_write_coder14b_q5.json` (06:15: nine conditions at `three:26`, open cells, all 288 moves); `results/lm_depth2_write_sizes_coder14b_q5.json` (06:38); `src/lm_chat_report.py`, `src/lm_chat_warn.py`; and `nl_write`, `nl_write_sizes`, `nl_reader`, `nl_chat`, `nl_warn` with their helpers in `src/report_tables.py`.

Versions. The first version of this report was complete at 07:10. The write script (07:14, 07:17) and the table script (07:15) then changed in response to it. The table script changed again at 07:24, 07:28 and 07:37. The change of 07:28 is in tables of the first half of Part 4, and the change of 07:37 adds the table `nl_tokens` for the queued split of the three tokens; neither alters the functions reviewed here. `scratch/nl_queue6.sh`, then `scratch/nl_queue7.sh` (07:31, which replaces the earlier queues and drops the `inp` and `inpa` runs), queued controls. Findings 2.1 to 2.10 describe the files as they were before those changes and cite their line numbers; 2.11, written between 07:20 and 07:45, covers the changes. Since 07:10 I have also reworded the opening of 2.1 and point 2.2(g) without changing what they say, corrected one figure in 2.2(c) (0.87 to 0.86), added one sentence to 2.8(c), the last two sentences of the verdict and the last paragraph of "Runs that would settle the open points", and brought sections 3 and 4 up to date (three more kinds checked, 17 in all; what has arrived since).

I loaded no model. I edited no file in the project, in `runs/` or in the draft folder; at the end the result file and the sizes file are byte-identical to the copies I worked from. Two side effects. My scripts import project modules, so Python may have refreshed its bytecode cache in `src/__pycache__/` before 07:15, when I turned that off. And I ran `git status` once at 07:41, which changes no file of the work tree but can refresh the file times git keeps in its index. My scripts are `a_recompute.py` to `s_tokens_table.py` in `/tmp/claude-0/s/147155282820/scratchpad/refO/`. They call the project's code only where a comparison with it is the point (`weights()`, `layout()`, `index_of()`, `make_pairs()`). I also ran the write script's self-test and the table functions, which load no model.

Conventions. An assignment is written (first operand, second operand) of the middle gate, in the order the middle line names them. Shifts are in logits of `1` minus `0`, given as mean ± standard error over the 12 open cells of a form (one move per cell), unless a line says otherwise. "Own vector" is the draft's "gate word's own vector" (kind `dd`), "other word's vector" is `xdd`.

## 1. Verdict

Every number in the draft's table and paragraphs reproduces from the result file with my own code. The written vectors are the ones the docstring defines, for every kind including `inp` and `inpa`. The sizes file reproduces to rounding, and its vectors D, V and G are what Part 3's coordinate swaps wrote. The first bold claim (nothing that belongs to the placement is needed) holds, and holds at a finer level than the draft shows.

The other four bold claims say more than the runs show, for one common reason. "Way" pools the 144 moves, and the pooled figure hides how strongly the outcome depends on which operand changes and on which operand is at 1 in the base. Split that way, the same result file shows two things. The code of which operand is at 1, written alone, moves the answer by 2 to 4 logits under an AND, so "the operands' code is not what the answer takes" does not hold as worded (2.1). And the OR's vector works in prompts with an AND from one of the two bases with one operand at 1 and hardly from the other, so "the answer takes either word's vector" is established for prompts with an OR only (2.2).

No number in the table needs correcting. Seven sentences need rewording (2.9). The standard errors of the "all" column are too small by a factor of 1.4 to 2 if the unit is taken to be the pair of input lines, which is the level at which the written vectors vary (2.5). The queued `inp` and `inpa` runs need controls before they can support a statement about "the code of a given input's value" (2.7). The code changes made after 07:10 in response to this report agree with my numbers. The tables have one latent failure (`nl_reader` with an `inp` or `inpa` run, which the current queue no longer makes), and they will show the newly queued controls as pooled ways only (2.11).

## 2. Findings, in order of severity

### 2.1 "The operands' code is not what the answer takes" (lines 54 to 62) does not hold as worded

The claim rests on one number: the other form's version of the change (`xcell`) has a way of −0.003 ± 0.009 in prompts with an AND. That number is right, but it is a pooled figure over the moves that change the gate. The runs of `own`, `cell` and `xcell` also contain the 144 moves that do not change the gate, and the moves that change it can be split by which operand changes. Both show the answer taking the operands' code.

(a) The swap of which operand is at 1, written alone. Between (0,1) and (1,0) the gate does not change under either word, so the written vector holds the code of which operand is at 1 and nothing of the gate's value. With an AND in the middle:

| move | unedited target minus base | whole state | mean difference, other placements | same change under the other word |
|---|---|---|---|---|
| (0,1) to (1,0) | −1.34 ± 1.24 | −2.29 ± 0.57 | −2.43 ± 0.56 | −2.25 ± 0.53 |
| (1,0) to (0,1) | +1.34 ± 1.24 | +4.16 ± 0.79 | +3.47 ± 0.59 | +2.09 ± 0.62 |

The sign is the same in 12 of 12 cells for five of the six entries and in 11 of 12 for the last. The shifts are 1.6 to 3.1 times the natural difference between the two prompts, and as large as what the class difference does on a move that turns the gate off (−2.87). The other form's version does 60 to 93 per cent of what the own form's mean difference does, so this code is largely shared by the two gate words and the answer reads it.

The draft's own table `nl_write` already shows the size of the effect in its column "gate stays, mean size of the shift": 0.159 gaps for `xcell`, against 0.113 for the whole state and 0.099 for the mean difference. The text does not mention that column.

(b) The same base and the same change of the gate, with the targets differing only in which operand goes to 0. With an AND, base (1,1):

| target | whole state | mean difference, other placements | class difference | own vector |
|---|---|---|---|---|
| (0,1): the first operand goes to 0 | −1.27 ± 0.31 | −1.52 ± 0.34 | −2.87 ± 0.61 | −2.38 ± 0.54 |
| (1,0): the second operand goes to 0 | −5.40 ± 0.93 | −5.41 ± 0.94 | −2.87 ± 0.61 | −2.38 ± 0.54 |

The paired difference between the two rows is −4.12 ± 0.75 for the whole state and −3.89 ± 0.69 for the mean difference from other placements (same sign in 12 of 12 cells; ± 1.03 and ± 1.12 with pairs of input lines as the unit). The gate's change is the same in both rows. What differs is the operands' code, and it decides whether the write-in carries 0.14 or 0.52 of the way. Within this class of moves, 45 per cent of the variance of the whole state's shift is between the two targets.

(c) Why the pooled figure is zero. The part of the mean difference that knows which operand changed (mean difference minus class difference) is −1.41 ± 0.32 and +1.52 ± 0.35 logits on the two moves that turn an AND on, and +1.35 ± 0.29 and −2.54 ± 0.45 on the two that turn it off. The signs are opposite for the two operands, so the pool nets +0.020 ± 0.012. The same holds for `xcell` on the moves that turn an AND on: −1.56 ± 0.32 where the first operand changes and +0.56 ± 0.28 where the second does. "It moves nothing" describes the sum, not the moves.

(d) What `xcell` can and cannot show. `xcell` holds the part of the operands' code that is written the same way under both gate words. A zero for it leaves open that the answer reads operand code that is specific to the gate word, and (b) and (c) show such code at work: on the move where the second operand goes to 0, the part of the own form's mean difference that knows which operand changed is −2.54 ± 0.45, and the other form's whole version of that change gives −0.20 ± 0.04.

(e) Two smaller points in the same paragraph. "All of that is in the moves between none and both" (line 59): by my count 78 per cent of the numerator is; the moves between none and one carry +0.042 ± 0.011, which is not zero. And the lengths quoted for `xcell` (0.72 of the real difference at the newline, as long as the own vector) are means over all moves. On the moves where `xcell` is a pure operand code under an AND (one operand at 1 against both), it is 0.49 of the real difference at the newline and 0.59 of the own vector, and 0.44 and 0.53 at the token in the last line (layer 30). At the second operand it is 0.85 and 1.37.

Fix. Print the shifts by ordered pair of assignments (12 per form) for every write-in; the pooled table cannot carry this section alone. Restate the claim as what the pooled runs show: "pooled over the moves that change the gate, the other form's version of the operands' change carries nothing towards the target under an AND". Replace the last sentence of the paragraph (lines 61 to 62): under an AND the answer does read which operand is at 1 from these three tokens. The queued single-token runs (`own@use`, `own@m_nl`) will say at which token; adding `cell@m_b:26` would test the natural guess that it is the second operand's own token.

### 2.2 "The answer takes either word's vector" (lines 64 to 75): shown for prompts with an OR; with an AND it comes from one base; the two closing generalisations are not supported

(a) With an OR in the middle the statement holds in every type of move. The AND's vector moves the answer further than the OR's own in each of the four distinct runs of a cell: +2.62 against +1.92 from (0,0); −3.56 against −2.53 from (0,1); −2.75 against −1.63 from (1,0); −1.80 against −0.92 from (1,1). The ratios are 1.36 to 1.96. The surplus over the whole state (+0.061 ± 0.012) keeps its size with pairs of input lines as the unit (± 0.013).

(b) With an AND in the middle the figure 0.131 comes mostly from one base. Target (1,1):

| what is added | base (0,1) | base (1,0) |
|---|---|---|
| unedited target minus base | +9.13 ± 0.78 | +10.47 ± 0.73 |
| whole state | +4.88 ± 0.69 (0.53 of the way) | +8.35 ± 0.79 (0.80) |
| AND's own vector | +4.94 ± 0.54 (0.54) | +6.67 ± 0.61 (0.64) |
| OR's vector | +5.23 ± 0.36 (0.57) | +1.33 ± 0.30 (0.13) |
| OR's value vector | +5.07 ± 0.46 | +2.22 ± 0.33 |

The paired difference between the two bases for the OR's vector is −3.90 ± 0.45 logits. From base (0,1) the OR's vector does as much as the AND's own; from base (1,0) it does a fifth; on the three moves that turn an AND off it does 0.29 of the own vector (−0.69 against −2.38); from (0,0) nothing. Base (0,1) supplies 61 per cent of the numerator of the pooled 0.131. Within the class "one operand at 1 to both", the OR's vector's shift correlates −0.55 with the whole state's over the 24 moves. So "the tokens accept the OR's vector for an AND that is on" (lines 73 to 74) holds when the first operand is 0 and the second is 1, and not when it is the other way round. Shifts of 2 to 4 logits are also what vectors with no gate content produce in these prompts (2.1a), so +5.23 from one base and +1.33 from the other cannot be read as the gate's value being accepted until the sign control of (h) is run.

(c) "The AND's vector is the stronger signal in both kinds of prompt" (lines 74 to 75) does not separate strength from length. From the saved states, the other word's vector over the own vector has length 0.71 to 0.84 in prompts with an AND and 1.29 to 1.45 in prompts with an OR at layers 30 to 34 (means over the three tokens and the 21 written layers: 0.86 and 1.33). If the effect grew in proportion to length, the ratios 0.45 and 1.47 would become 0.52 and 1.11 per unit length: with an OR the two vectors do about the same per unit length, with an AND the own vector does twice as much. The queued dose runs can check the proportionality; until then the sentence should say that the AND's vector is also the longer one.

(d) "What is written differs by gate word and what is read does not" (lines 72 to 73) is not shown. In prompts with an AND the OR's vector does 0.45 ± 0.04 of what the AND's does; in prompts with an OR it does 1/1.47 = 0.68 ± 0.05. If one linear reader served both kinds of prompt, the product of the draft's two ratios would be 1 whatever the lengths; it is 0.66 ± 0.08 (± 0.10 with pairs of input lines as the unit). This test assumes that each word's vector reads the same at the two values of c, because the open cells of the two forms have different c; `ddc` will say whether that holds.

(e) An alternative the paragraph does not exclude: both vectors move the answer through a third direction that they share in different amounts. The author's own table (`nl_reader`, second table, layer 30, token in the last line) gives the coordinates along the "input code": own vector +0.53 with an AND and +0.29 with an OR; other word's vector +0.11 in prompts with an AND and +0.65 in prompts with an OR. The other word's vector has 0.21 of the own vector's coordinate in one kind of prompt and 2.2 times in the other, the same ordering as the ways (0.45 and 1.47). A reader along such a direction would give "AND's vector stronger in both" without accepting either word's vector as such. The argument in lines 66 to 69 excludes only the reader that is parallel to the own vector.

(f) "From layer 30 on" (lines 66 to 67) is true for layers 30 and 34, the two the table prints. Coordinate of the other word's vector along the own vector, by layer 30 / 34 / 40 / 46: with an AND, second operand +0.21 / +0.20 / +0.15 / +0.05, newline +0.25 / +0.22 / +0.01 / −0.39, token in the last line +0.17 / +0.15 / +0.13 / +0.05; with an OR, +0.11 / +0.09 / +0.02 / +0.02, +0.46 / +0.35 / +0.04 / −0.41, +0.43 / +0.38 / +0.30 / +0.18. The cosine of the two vectors at the newline is negative again from layer 41 (−0.43 at 46). The smaller coordinates strengthen the argument; the sentence needs the right layers.

(g) At the token in the last line the two vectors differ in more than the gate word. The own vector contains this form's step in its open cells, where the step that turns the gate on also turns the answer on. The other word's vector is taken at the same c, where the other form's last gate hides its middle gate, and the part of it that comes from this form is a step that leaves this form's gate alone; none of its source steps changes the answer. This asymmetry works against the other word's vector, so it does not threaten the direction of the claim, but it makes the ratios hard to read. The newline of the middle line comes before the last line is read and is free of the asymmetry.

(h) Missing control for the sign. Every run adds +v to a base whose gate is off and −v to a base whose gate is on, so the sign of the vector is confounded with the base. The data hold one case where a vector lowers the answer whatever its content: under an OR the other form's swap of which operand is at 1 gives −2.92 ± 0.30 in one direction (12 of 12 cells) and +0.20 ± 0.09 in the other. `xcell`'s pooled zero under an AND shows that not every vector of this size moves the answer towards the target, which is a partial control; a run with the sign reversed is the direct one.

Fix. State the claim per kind of prompt: established with an OR; with an AND, give the table in (b). Drop or qualify lines 72 to 75. Runs: `dd*-1@three:26,xdd*-1@three:26` (`parse` accepts a negative dose); `xdd@m_nl:26` next to the queued `dd@m_nl:26`; a kind `xddc` (the other word's vector from the other form's open cells: one entry `("dd", True, True)` in `KIND`); `xdd` at doses that match the own vector's length (about 0.75 for prompts with an OR, 1.15 with an AND).

### 2.3 "One vector for each gate word carries most of it" (lines 45 to 52) holds for the pooled way, not move by move

(a) The pooled statement is right: 0.265 against 0.317, 84 per cent. The difference is +0.052 ± 0.020 with cells as the unit and ± 0.031 with pairs of input lines.

(b) "It follows the whole state move by move (correlation +0.895)". The correlation is mostly the two-cluster structure of the moves: positive shifts where the gate turns on, negative where it turns off. With every shift counted towards its target the correlation is +0.73, and within one class of moves it is +0.42 to +0.73 (in units of the gap, as in the table; +0.76 and +0.45 to +0.71 in logits). By exact move the own vector's shift is 0.44 to 1.87 times the whole state's: with an AND, −2.38 against −5.40 where the second operand goes to 0 and against −1.27 where the first does; with an OR, −0.92 against −0.52 from (1,1). One vector cannot follow a dependence on which operand changes, and 2.1 shows the whole state has one.

(c) "One fixed vector, the same in every prompt with that gate word" (lines 49 to 50) is not what was run. The vector written is a held-out mean that differs by pair of input lines (three per form) and is taken at the base's own c; only open cells were run, so each word's vector was written at one value of c. What the runs support is "a vector that does not depend on the placement or on which operands are at 1". `ddc` and the hidden cells are the test of the rest.

(d) The runs do not single out the difference in differences. The class difference (0.277) and the plain value vector (0.275) do as well; with an AND they do slightly better (+0.029 ± 0.008, +0.024 ± 0.009). The informative reading runs the other way and the text could say so: removing the other form's step from the class difference costs 0.012 ± 0.008.

Fix. Keep the heading claim with "pooled over the moves" attached. Replace "follows the whole state move by move" by the within-class correlation or by the table of exact moves. Reword (c).

### 2.4 The last paragraph (lines 79 to 86): "not a sum over the routes", "ceiling", and a missing mirror case

(a) "What reads these tokens is not a sum over the routes." The numbers show that the same vector shifts the logit difference by +5.8 from a base with one operand at 1 and by +0.3 from a base with none. That is non-additivity on the logit scale. A reader that sums the routes and then applies a threshold gives the same pattern, and for an AND a threshold on summed evidence is the natural computation. The sentence should claim that the answer is not additive in the two routes.

(b) "A ceiling well below 1." The whole state is not an upper bound for a write-in at these tokens: with an OR the AND's vector and the AND's value vector carry more than it (+0.061 ± 0.012, +0.103 ± 0.012). "The whole state of the target carries 0.35 and 0.28" says what is known. The two forms' pooled ways differ by 0.071 ± 0.037, so "depends on the gate word" is weak at the pooled level; the per-class pattern is what differs clearly.

(c) The mirror case under an OR is not mentioned, and it qualifies "with an AND in the middle the answer also takes the operands from elsewhere". From base (1,1) to (0,0) under an OR the whole state carries −0.52 ± 0.11 of −8.56 (0.06 of the way) and the own vector −0.92 ± 0.12, against 0.30 to 0.37 from a base with one operand at 1. So a state that says "the OR is off" is not followed when both operands are at 1. The base dependence is in both forms.

(d) The base dependence has a second dimension that the paragraph leaves out: which operand is at 1. With an AND the whole state carries 0.53 of the way from (0,1) and 0.80 from (1,0), and 2.1(b) and 2.2(b) give larger contrasts. Part of what the draft calls the other route passes through the three tokens themselves: which operand's value the written states hold changes the outcome by 4 logits (2.1b).

### 2.5 Standard errors: the cell is not the unit at which the written vectors vary

(a) For every kind but `own`, the four cells of a form whose middle gate reads the same pair of input lines receive the same written vector, because the mean is taken over the same eight other placements. The jackknife over cells treats them as independent. Leaving out one pair of input lines at a time (three per form, six in all) gives:

| quantity | value | ± by cell (draft) | ± by pair of input lines |
|---|---|---|---|
| way, whole state, all | +0.317 | 0.021 | 0.029 |
| way, mean difference, all | +0.307 | 0.022 | 0.037 |
| way, own vector, all | +0.265 | 0.020 | 0.024 |
| way, other word's vector, all | +0.217 | 0.024 | 0.048 |
| whole state minus mean difference | +0.010 | 0.021 | 0.039 |
| whole state minus own vector | +0.052 | 0.020 | 0.031 |
| mean difference minus class difference | +0.030 | 0.007 | 0.009 |
| class difference minus own vector | +0.012 | 0.008 | 0.014 |
| other word's vector over own, AND / OR | 0.45 / 1.47 | 0.04 / 0.12 | 0.03 / 0.18 |

A jackknife over three groups per form is itself imprecise, so these are indications. The whole state shares no vector and still has a larger error by pairs of lines, so cells on the same lines are alike in their base prompts too. Line 26 should say that cells on the same pair of input lines share the written vector, and the "all" column should carry the larger error or both.

(b) For the kinds whose vector depends on the gate's change only (`val`, `dd`, `xdd`, `xval`), 48 of the 144 moves repeat a run with the same base and the same vector: from (1,1) under an AND, and from (0,0) under an OR, the three targets get one vector. The repeats return identical answers (spread 0.0000 in all 24 groups). The count "144 moves" is 96 distinct runs for these kinds. The jackknife by cell absorbs this; the description should say it. Caching by base and weights in `main()` (lines 496 to 514 cache only `none`) would save a third of each such condition.

(c) The pooled "way" is a mean of the moves weighted by the distance to the target. The classes it pools range from 0.03 (AND, none to both) to 0.68 (AND, one to both) for the whole state, and the AND form supplies 58 per cent of the denominator of the "all" column. It is sound for comparing two write-ins on the same moves, with the limit that opposite effects cancel in it (2.1c).

(d) All nine conditions use one few-shot prefix (4 shots, seed 7) and one quantisation. The errors describe variation over cells under that prefix. `runs/acts/coder14b_q5_depth2_shots8.npz` exists (by its name, states under an 8-shot prefix; I did not open it); nothing in this section uses it.

### 2.6 What Part 3's coordinate swaps wrote of the own vector (for the [PAIRS] paragraph)

The vectors D, V and G of `lm_depth2_write_sizes.py` (lines 74 to 85) are what Part 3's `Dfix`, `Vfix` and `Gfix` wrote. The formula is the same (`src/lm_depth2_swap.py`, lines 19 to 24 and 189 to 204: the base's state plus the projection of source minus base on held-out unit directions from `place_vectors`), and the states are the same: the arrays `X_mid_arg2`, `X_mid_nl`, `X_mid_use` that Part 3 took its directions from equal the tokens file's `m_b`, `m_nl`, `use` exactly at the layers I compared (26, 30, 40).

On Part 3's own 48 directed pairs, the coordinate of the written vector along the own vector, in units of its length (second operand / newline / token in the last line):

| layer | own word's direction (Vfix) | plane (Gfix) | D (Dfix) | real difference |
|---|---|---|---|---|
| 26 | 0.33 / 0.41 / 0.45 | 0.34 / 0.45 / 0.46 | 0.08 / 0.03 / 0.06 | 0.36 / 0.47 / 0.53 |
| 30 | 0.45 / 0.64 / 0.66 | 0.45 / 0.64 / 0.66 | 0.23 / 0.43 / 0.46 | 0.50 / 0.69 / 0.73 |
| 34 | 0.44 / 0.62 / 0.66 | 0.44 / 0.62 / 0.66 | 0.22 / 0.37 / 0.44 | 0.51 / 0.68 / 0.74 |
| 40 | 0.41 / 0.59 / 0.62 | 0.42 / 0.59 / 0.62 | 0.17 / 0.25 / 0.38 | 0.50 / 0.64 / 0.71 |
| 46 | 0.43 / 0.72 / 0.58 | 0.44 / 0.73 / 0.57 | 0.17 / 0.10 / 0.32 | 0.51 / 0.75 / 0.65 |

So "two thirds" (the comment in `scratch/nl_queue5.sh` and the dose `dd*0.66`) is right for the own word's direction and the plane at two of the three tokens in layers 28 to 40. At the second operand it is 0.45, and the three-token mean at layer 30 is 0.58. On the same 48 pairs Part 3's `Vfix` carried 0.142 ± 0.025 and the full own vector carries 0.272 ± 0.038 (taken from the all-moves runs), a ratio of 0.52, which fits proportionality with what was written.

The D row does not fit this account. The D swap wrote 0.23 to 0.46 of the own vector at layer 30 (mean 0.37) and under 0.1 at layer 26, yet it carried 0.135, half of the full vector's effect. D is the direction of the sum of the two words' vectors, so it also writes part of the other word's vector, which the answer takes with an OR (2.2a). The explanation for the D row has to count both vectors.

Two limits. The sizes file's statistics are means over the 144 moves; on the 48 pairs the coordinates at layer 30 differ from them by 0.01 at most, and the table above is the like-for-like one. And the coordinate condition of `lm_depth2_cross.py` is `Dproj`, which leaves the rest of the state to the model; the sizes vectors do not describe that edit.

### 2.7 `inp` and `inpa`: the code is right; what the two vectors contain limits what their runs can show

Code and definition (no run exists; I reviewed these as asked in the note sent during the review). `weights()` returns exactly the vectors of the docstring: against my own vector, `inp` at layer 34 and `inpa` at layers 26, 30 and 40, for all cells and all ordered moves, the relative difference is 0 (the weights do not depend on the layer). `inp` averages 32 prompts: the base's form, the four placements on another pair of input lines whose middle gate stands in the other slot of the last line, all four assignments, c at 1 (weight +1/16) minus c at 0. `inpa` averages 64 prompts: the base's form, the eight other placements, both values of b and of c, a at 1 (+1/32) minus a at 0; it does not depend on the base's c or slot. Neither uses a prompt on the base's own pair of input lines. `parse` refuses both at any token but `use` (line 170), and the sizes script loops over `SOURCE` and takes each code from its source token at the same layer (lines 88 on). The `nl_reader` rows and the second table for `inpa` read the right fields; its `inp` table reproduces from the saved states at all six layers.

What the vectors contain, from the saved states at layer 30:

(a) `inp` is not one code for "c is 1". The code depends on the operands of the middle gate. Taken from single assignments, the codes have a cosine of +0.99 for (0,1) against (1,0), +0.73 to +0.87 for assignments one operand apart, and +0.36 (AND>OR) and +0.54 (OR>AND) for (0,0) against (1,1); random halves of the placements give +0.95 to +0.96. The vector written is an average over these. In three of the four assignments the last gate's answer changes with c, and in the fourth ((1,1) in AND>OR, (0,0) in OR>AND) it does not, so the change of the answer can be part of the average. The dependence is as strong where c is named first in the last line as where it is named second (the code with the middle gate at 1 differs from the code with it at 0 by 0.94 and 0.98 of the code's length in AND>OR, by 0.74 and 0.75 in OR>AND), so the docstring's reason for `inpa` (an output mixed in) applies to both slots of `inp`. The codes of the two slots have a cosine of +0.85 at layer 30 and +0.70 at layer 40.

(b) `inpa` is not one code for "a is 1" either. The code differs between the forms (cosine +0.83; the difference is 0.56 of the code's length). One possible source is a partial result of the gate at the first operand: an AND with a at 0 is decided there, as is an OR with a at 1. The code also depends on the other inputs: the cosine between the code with b at 0 and with b at 1 is +0.77, against +0.95 to +0.97 for random halves.

(c) Neither is orthogonal to the own vector, and both are longer. At the token in the last line, layer 30: `inp` has cosine +0.53 (AND) and +0.29 (OR) with the own vector and 1.38 and 1.81 times its length, so its coordinate along the own vector is about 0.7 and 0.5 of that vector's length. `inpa` has cosine +0.53 and +0.22 and 1.46 and 1.59 times the length: about 0.8 and 0.35. At layer 26 both are 3.5 to 3.9 times as long as the own vector, so `inp*0.5` and `inpa*0.5` still write nearly twice its length there.

Consequence. If `inp` or `inpa` moves the answer, three readings remain open: the answer takes a generic input code; it takes the own vector's direction, of which these codes contain a third to three quarters; or, for `inp`, it takes the last gate's answer. The runs as queued cannot tell them apart.

Fix. (1) Take the c code separately from the source prompts where the last gate's answer does not change with c and from those where it does. (2) Take the a code from the other form as well, or split it into the part common to the two forms and their difference. (3) Write the part of the own vector along the input code and the part orthogonal to it as two conditions; both are still made of mean differences only. (4) Report the length ratio by layer next to any dose.

### 2.8 The chat scripts (code and design only, as asked; the result file held the `states` stage when I read it, and the first runs arrived from 07:02)

What is right. The text is identical with and without an edit: the first turn is the circuit block and the assistant marker in every condition; `ask()` then appends the digit `said[b]`, the unedited model's stored answer (`lm_chat_report.py` lines 251, 293), and each question is decoded from the same position after `_mem_rm` (lines 131 to 134). No edit is active while the answer digit, the question or the reply is decoded: `first_turn` clears `lm._edits` (line 121) and the edited states act through the kept keys and values. Edits go to the right tokens and layers: token indices are those of the raw runs within the circuit block (`block_ids`, line 94), the wrapper applies an edit by index within the decoded call (`lm_gguf.py` lines 236 to 257), and the states come from the chat-format run of the source prompt by label, at layers 22 to 46. `flip5` sets the last gate's line from the same source. `noise` is one unit direction per run and token, the same at every layer, scaled to the flip's change at that token and layer (lines 257 to 258, 275 to 277). `same` takes a prompt of the same cell with the same gate value and other operands. All as the docstring says. The scoring in `nl_chat` and `nl_warn` is right: reversed-run indexing (`^ 1`) and pair grouping follow from the asserted order, the ways use the sham reply of the paired prompt as target, the jackknife leaves out a pair with both directions, and `where` compares digits 4 and 5 by the correct indices. In `lm_chat_warn.py` the flip uses states stored under the same notice, the notice sits between the last example and the circuit's header, and the plain prefix is asserted equal to the chat prefix.

Design points, most serious first.

(a) `same` exists for half the runs, all in one direction. `make_pairs` pairs the odd prompt of a cell ((1,1) under an AND, (0,0) under an OR) with one other, and `same_value_source` returns None when the base is the odd prompt (lines 159 to 161). So `same` covers only bases with the AND off or the OR on, 48 of the 96 runs. `nl_chat` prints n, but its `flip` row covers all 96, so a difference between the two rows mixes the control with the direction of the flip. Add a `flip` row restricted to the bases where `same` exists.

(b) `noise` is a weak control for "as large a change with no content". A random direction in 5,120 dimensions has almost no projection on anything the later layers read, while a real change of the same length lies in the directions in which states vary. The flip beating `noise` on `detect` or `where` would show that structured changes are easier to report than isotropic ones, not that the model reports the content. A control of the same length and structure is available without new machinery: the `same` change rescaled to the flip's length at each token and layer, or the flip's change taken from another cell.

(c) In open cells the edit can change the answer the model would give, while the transcript holds the unedited answer. A `detect` or `where` reply can then come from that mismatch and not from the middle line's states. The hidden cells do not have this problem, and `nl_chat` prints them separately; the text should rest the claim on the hidden cells. The first edited runs to arrive fit this reading (the flip, 96 runs, as `nl_chat` printed them at 07:27; I did not review them further): the `detect` reply moves by +0.028 ± 0.008 logits in open cells and by −0.004 ± 0.007 in hidden cells, and no run answers yes.

(d) The `told` question asks which value "your computation held" after stating that the states were overwritten with the opposite value. In the sham the statement is false, and under the flip the right reply is not defined (the text's value or the written one). The way towards the paired prompt's reply is well defined; a reading of it as right or wrong is not.

(e) The AUROC pools runs with different bases and has no error; "share raised" is the paired figure and should lead. `self` is run in the queue but `nl_chat` prints no row for it.

(f) `lm_chat_warn.py`: the notices differ in length (`kept` is the shortest) and each has one wording. `warned` minus `told` isolates the instruction and `told` minus `kept` mixes the information with the length. A lower way after `warned` would show that this wording changes how far the edit carries, which is the stated aim; the error is over pairs under one wording and one prefix.

### 2.9 Sentences whose wording does not match the numbers

1. Line 59: "all of that is in the moves between none and both". 78 per cent; none to one carries +0.042 ± 0.011.
2. Lines 61 to 62: "The operand pair's code is two thirds of the variation of these tokens, and the answer is not read from it." See 2.1.
3. Lines 66 to 67: "from layer 30 on". True at layers 30 and 34; see 2.2(f).
4. Lines 71 to 72: "The plain value vectors give the same pattern (0.47 ± 0.04 and 1.66 ± 0.13)". These are the other word's value vector over the own vector (`dd`). Over the own value vector, which is the like-for-like ratio, they are 0.43 ± 0.04 and 1.72 ± 0.15. Say which.
5. Lines 46 to 47: "follows the whole state move by move". See 2.3(b).
6. Lines 49 to 50: "the same in every prompt with that gate word". See 2.3(c).
7. Lines 85 to 86: "not a sum over the routes" and "ceiling". See 2.4.

Also `nl_reader`'s note "if the answer read only the part of a written vector that lies along the word's own vector, the two would be equal" (`report_tables.py` lines 4756 to 4759) assumes a response proportional to the coordinate and a reader parallel to the own vector; it should say so.

### 2.10 Small code notes

`summarise` and `nl_reader` use Python's `hash()` of a tuple with strings as the group id (`lm_depth2_write.py` line 267, `report_tables.py` line 4715). The value changes between processes; it is used within one call only, so nothing is wrong, but a key that does not depend on the hash seed would be safer. The docstring of `lm_depth2_write.py` (lines 51 to 55) names `xcnt` as the test between a value code and a count code; no `xcnt` run exists, and `xcell` on the one-to-both moves stands in for it (−0.021 ± 0.014 pooled, with the split of 2.1c).

### 2.11 Added after 07:10: the changes made in response to this report agree with my numbers; one latent failure and four gaps in the tables

After 07:10 the write script and the table script changed, and `scratch/nl_queue7.sh` (07:31) replaced the earlier queues (see Versions at the top). I checked the changes against my own numbers, with no model.

What is right. The new kind `xddc` returns my own vector for every cell and ordered move at three token-layers (864 vectors, relative difference 0). For a base in an open cell it is the vector that `dd` writes in the other form's open cells on the same pair of input lines. `summarise` no longer uses `hash()`, and its new error with pairs of input lines as the unit gives the figures of 2.5(a): 0.029, 0.037, 0.024 and 0.048 in `nl_write`; 0.039, 0.009, 0.014 and 0.031 for the steps and 0.03 and 0.18 for the ratio of the other word's vector in `nl_reader`. The script's self-test passes (35 checks). The new table `nl_moves` prints the shifts by ordered pair of assignments; every entry I had computed for 2.1, 2.2 and 2.4 agrees with it, as do +0.997, 0.96 and 0.69 for the mean difference against the whole state. `nl_reader`'s note now states its two assumptions. In `nl_chat` the row `flip|same` is the flip on the runs for which `same` has a source, as its label says, and the `detect` table leads with paired counts. The docstring now says that no `xcnt` run was made and that `xcell` stands in for it.

I then ran the table functions on result files shaped like the ones the queues will leave, with made-up values for the conditions that have not run (`o_dryrun.py` for queues 5 and 6, `q_dryrun7.py` for queue 7, `p_dryrun_chat.py` for the chat run; the files stay in my scratch folder). On the shape of queue 7, `nl_write`, `nl_moves`, `nl_reader` and `nl_chat` all run through. Six things come out.

(a) A latent failure. `nl_reader` stops with a `KeyError` when an `inp` or `inpa` run stands next to a `dd` run on the same tokens and moves. Its ratio table reads `along_dd` for each kind at every token of the sizes file, and the sizes file lists `inp` and `inpa` among its kinds while holding them at the token in the last line only. Queue 5 would have produced that case; queue 7 drops the `inp` and `inpa` runs, so nothing queued triggers it now. If it is triggered, `report_tables.py` run without arguments prints none of the tables after `nl_reader`. Printing a dash where a token has no entry for the kind fixes it. The fault was in the function when I first read it, and I missed it then.

(b) Queue 7 repeats runs that exist, which gives a check. Queues 5 and 6 had the controls at the three tokens on the pairs with no `own`, `dd` or `xdd` at dose 1 beside them, and `nl_reader` skips a group of conditions that has no `dd` at dose 1. Queue 7 adds those runs. They repeat 48 of the 288 existing runs, with the same base and the same written vector, so they should return what the existing runs give on those moves: way +0.319 ± 0.047 (whole state), +0.303 ± 0.050 (mean difference), +0.279 ± 0.040 (value vector), +0.272 ± 0.038 (own vector) and +0.214 ± 0.035 (other word's vector: 0.126 ± 0.038 with an AND, 0.341 ± 0.034 with an OR), and a ratio of the other word's vector to the own of 0.42 ± 0.12 and 1.50 ± 0.14. A difference would mean that the runs do not repeat or that the code path has changed.

(c) `xddc` appears in neither `NL_STEPS` nor the list of kinds of `nl_reader`'s ratio table, so its comparison with `dd` and `xdd` is not printed. In that table the rows of `ddc` have five cells under a header of eight: the sizes file has no `ddc`, and the three coordinate cells are left out where a dash is due.

(d) `nl_moves` leaves out the runs on the pairs and the doses other than 1. The sign-reversed runs, `xddc` and the length-matched doses will then be shown as pooled ways only, and the pooled way is the figure that hid the dependence on the base (2.2b). The pairs can carry the split: each of the 12 types of move that change the gate has four cells there, and the existing runs show the contrast on them (other word's vector under an AND: +5.50 ± 0.37 from base (0,1), +1.15 ± 0.30 from base (1,0)). On the pairs the two bases are never in the same cell, so the contrast is unpaired.

(e) The row label `flip|same` of `nl_chat` contains the column separator of the table. In the three tables of `nl_chat` that row then has one cell more than the header, and each of its numbers sits one column to the right of its heading. Another name for the row, or an escaped bar, fixes it.

(f) For a group of conditions that holds `own` alone (queue 7's `own@m_b:26`), `nl_moves` prints the heading of its comparison against the whole state above an empty table.

The table `nl_tokens`, added at 07:37 for the split of the three tokens (queue 7, step 3), runs on the same made-up file with rows as wide as its headers, and its columns for the three tokens together are the stored runs and equal my numbers by move. Its last table takes the sign of a move from the gate's change, where `summarise` takes it from the unedited answers. On the stored runs the two agree: the unedited answer moves with the gate in all 144 moves that change it, and the ways are equal to four digits (+0.3170, +0.2650 and +0.2173 for the whole state, the own vector and the other word's vector). That last table gives no standard errors.

Two points on what the queued runs can show. `xdd@m_nl:26` alone is still not queued. Queue 7 has `xdd@m_nl+use:26` on all moves, which includes the token in the last line, where the asymmetry of 2.2(g) sits, and `xdd@use:26` on the pairs. The newline's share can then be had only as a difference between runs, which assumes that the effects of the tokens add. And each of the two doses of `xdd` matches the own vector's length in one kind of prompt only (1.15 with an AND, 0.75 with an OR), so each is to be read in its own form. By the same measure of length `xddc` has 0.85 and 1.20 of the own vector's, so at dose 1 the caveat of 2.2(c) holds for it too.

Line numbers in 2.1 to 2.10 are those of the files as I read them. In the write script of 07:17 the edit loop of `main()` is at lines 519 to 545 and the token check of `parse` at line 175.

### Runs that would settle the open points

`dd*-1@three:26,xdd*-1@three:26` (sign); `xdd@m_nl:26` and `cell@m_b:26` (which token); `xddc@three:26` after adding the kind (other word's vector from its open cells); `xdd*0.75@three:26` and `xdd*1.15@three:26` (length); `xcnt@three:26` (the docstring's own test); the split versions of `inp` and `inpa` of 2.7. The table by ordered pair of assignments needs no run.

Queue 7 (07:31) holds the sign, `xddc` and length runs on the pairs and a split of the three tokens on all moves (`own@m_b`, and `own`, `dd`, `xdd` at `m_nl+use`), and it drops `inp` and `inpa`. Still missing from the list above: `xdd@m_nl:26` alone and `xcnt`.

## 3. Checked and found correct

Table (lines 28 to 38). All nine rows, three columns each, with their errors, recomputed from `ld`, `ld_edit` and the stored moves with my own definition of "way" and my own leave-one-cell-out jackknife: every entry agrees to the printed digit. The correlations and slopes agree (they are computed on shifts in units of the cell's gap, slope through zero). The check row: 96 distinct bases, mean |shift| 0.061 and largest 0.275 logits from storing the states in 16 bits.

Numbers in the text. +0.010 ± 0.021, +0.052 ± 0.020, 0.030 ± 0.007, 0.012 ± 0.008, 0.45 ± 0.04, 1.47 ± 0.12, 0.061 ± 0.012, 0.47 ± 0.04, 1.66 ± 0.13 all reproduce. The shifts by class in gaps reproduce: +0.43 of +1.10 and +0.04 of +0.95 (`xcell`, OR); +0.53 of +0.89 and +0.03 of +1.21 (own vector, AND); +0.60 and +0.04 (whole state). Each has a table behind it (`nl_write`, `nl_reader`, `nl_write_sizes`, `nl_contrast`).

The first bold claim. Over the 24 types of move (form by ordered pair of assignments) the mean shift under the mean difference from other placements follows the whole state's with correlation +0.997 and slope 0.96; the largest difference is 0.69 logits. That includes the moves that do not change the gate and the ones where the whole state moves the answer away from the target (AND, (1,0) to (0,0): +2.27 against +1.60). This is stronger support than the pooled 0.307 against 0.317.

Moves and prompts. My own index of the 192 prompts, built from the prompt texts, equals `index_of(layout(z))`. All 288 stored moves are in open cells and name the right base and target. `ld` in the result file equals the npz. 144 moves change the gate.

Vectors (`b_vectors.py`, `f_layers.py`, `k_xddc.py`, `n_valc.py`). `weights() @ states` equals my own vector from the docstring for `own`, `cell`, `xcell`, `cellc`, `xcellc`, `cnt`, `xcnt`, `cntc`, `val`, `xval`, `valc`, `dd`, `xdd`, `ddc`, `xddc`, `inp`, `inpa`, that is for every kind but the empty `none`, for every cell and ordered move, at three or four token-layers (relative difference at most 1e-15; `valc`, `cntc` and `xddc` were added to the check after 07:10). Weights add to zero. No kind but `own` uses a prompt on the base's own pair of input lines. Signs of `dd` and `xdd` are as documented: for a base with an AND and a move that turns it on, `dd` is +AND form (both) −AND form (one) −OR form (both) +OR form (one), and `xdd` is +OR form (one) −OR form (none) −AND form (one) +AND form (none), all at the base's c. The main loop writes base plus dose times the vector at every layer 26 to 46 at the labelled tokens.

Sizes (`c_sizes.py`). My recomputation of all seven statistics for 13 kinds, three tokens, six layers and three groups agrees with the sizes file to 1e-15. The file of 06:38 equals the file of 06:22 on every number present in both. The quoted 0.72, "as long as" (1.00) and 1.65 are right as means over all moves, and the coordinates in `nl_reader` are right at layers 26, 30 and 34. The cosine range in lines 64 to 65 matches table `nl_contrast` of the first half; from class means over all placements I get +0.17 to +0.32 at layers 28 to 34 and −0.32 to −0.38 at 24 and 26.

Part 3 against Part 4. On the 48 directed pairs Part 3's whole-state swap of these three tokens and this section's `own` give ways of 0.3187 and 0.3191; single runs differ by 0.11 logits on average and 0.38 at most, which is of the order of the 16-bit check (0.06 on average, 0.28 at most).

Table functions. `nl_write`, `nl_write_sizes` and `nl_reader` print what my code computes, including every ratio in `nl_reader`'s first table and all six layers of its input-code table. With the table script of 07:24 they print the same numbers, and the columns and the table added since 07:10 agree with mine (2.11). The changes of 07:28 and 07:37 touch `nl_shares`, `nl_split` and the list of tables and add `nl_tokens` (2.11); the functions named here are the same text as at 07:24.

## 4. Not checked

Nothing that needs the model: the controls of 2.2 and 2.7, the dose response, and whether the chat prompt's token sequence is the one the model's own template would give (I did not load a tokenizer). No result exists yet for the pairs, the hidden cells, Phi-4 or the controls of queue 7, and the `inp` and `inpa` runs have been dropped, so [INP], [PAIRS], [HIDDEN] and [PHI4] are unreviewed. Of the chat runs, the unedited condition and the flip had arrived by 07:27; `nl_chat` runs on them without error, and I did not review those results beyond the one sentence in 2.8(c). The dry runs of 2.11 used made-up values for the conditions that have not run: they show whether the table functions run and what they print, and no number. `nl_warn` was read but not run on data, and I did not review the new table function `nl_chat_states` or the changes of 07:24 and 07:28 to tables of the first half. I did not review Parts 1 to 3 or the first half of Part 4, and took `layout`, `place_vectors`, `held_out`, `tokens_of` and `circuit_positions` as given except where my own index or my own directions reproduce their output. I did not test a second few-shot prefix.
