# Referee A report: the code behind Part 1 (small transformer)

*This is the report of an AI referee (a separate agent with no access to the author's reasoning), saved as
delivered. It reviewed the repository as it stood between 03:30 and 04:50 UTC on 2026-12-12; README line
numbers refer to that version. The scripts it mentions were in a scratch directory that is not part of the
repository. The author's responses are in `responses.md`.*

Reviewed 03:30 to 04:50 UTC on 2026-12-12, read only. Nothing under /workspace/AI-works was changed, no process was signalled, no Hugging Face model was loaded. README lines 1 to 240 did not change during the review. Line numbers are those of the live files at 04:45. In /workspace/AI-works/single-pass-circuits/src/exp_tiny.py lines 1 to 569 are identical to my 03:34 snapshot, with which the stored results reproduce; `role_routes` (line 570) and `query_vars` (line 696) were appended at 04:43 to 04:45. The seed-1 files in /workspace/AI-works/single-pass-circuits/results/ appeared from 04:13 on.

The two central numbers reproduce to the count with my own code and hold on fresh circuits. The findings concern how far they generalise, what the training asked for, and sentences that rest on small cells or on a quantity that cannot come out otherwise.

All my scripts and their printed outputs are in /tmp/claude-0/s/147155282820/scratchpad/referee_A/ ; a script `ref_X.py` there has its output in `out_ref_X*.txt`.

## 1. Findings, most serious first

### 1. [A] The second training seed does not show the use-site code for gate variables

Where: /workspace/AI-works/single-pass-circuits/README.md:13-26 and :550 (`[[TODO limits: seeds sentence]]`); /workspace/AI-works/single-pass-circuits/results/tiny_L8_s1_routes.json.

Part 1 and the summary describe seed 0. Seed 1, same recipe, ends at accuracy 0.865 (depth 2: 0.889), and at its use sites only input values behave as Part 1 says. The same script of mine on the same 800 circuits for both checkpoints (/tmp/claude-0/s/147155282820/scratchpad/referee_A/ref_seed1.py and /tmp/claude-0/s/147155282820/scratchpad/referee_A/ref_node_ck.py):

| | seed 0 | seed 1 |
|---|---|---|
| class-mean edit at one use site: reading gate flips when it should | 0.92 (1104) | 0.74 (978) |
| gates below flip when they should | 0.74 (1084) | 0.49 (874) |
| gates not below keep their answer | 0.985 | 0.942 |
| reading gate flips, operand of depth 0 / 1 / 2 / 3 / 4+ | 0.97 / 0.94 / 0.91 / 0.82 / 0.62 | 0.94 / 0.53 / 0.40 / 0.42 / 0.33 |
| whole activation of the operand token from a run with the other value, all layers, same depths | 0.99 / 0.88 / 0.86 / 0.54 / 0.31 | 0.98 / 0.15 / 0.08 / 0.05 / 0.06 |
| every use site, do(variable): should flip / should stay | 0.89 (1451) / 0.94 | 0.66 (1256) / 0.92 |

The stored seed-1 files agree (one use site 0.73 of 506, by depth 0.91, 0.59, 0.27, 0.39, 0.41; whole activation 0.95, 0.11, 0.11, 0.00, 0.06; every use site 0.64 of 2651). I reran the author's `routes --l0s 3` on seed 1: 8 of 9 entries identical, the random control differs by its draws.

In seed 1, replacing the operand token's whole activation at every layer flips the reading gate in 15% of the should-flip cases for depth-1 operands. The reader does not take a gate operand's value from that token. "Every use site holds its own copy" holds for inputs in both seeds and for gates in seed 0 only. The summary's "In a small transformer trained on the task, yes" is one of two seeds.

### 2. [B, and it bears on the headline] The curriculum trained "the value of the named variable at a token that names it", for gates too; the README says input look-up

Where: /workspace/AI-works/single-pass-circuits/src/train_tiny.py:11-12, :107-113, :168-170; README.md:93-94, :233, :551-554.

Until about step 4,400 of 10,000 every training circuit carried 1 to 4 named queries `[answer] [v_k]`, drawn from all lines (`rng.sample(range(len(c)), ...)`, gates included), with the loss at the name token and the value of `v_k` as target. The README describes the curriculum as "a first phase of plain look-up of input values by name". The first checkpoint kept (step 3,500) lies inside the named-query period (training log: `"named": 1` at step 3500, `0` at 4500).

Demonstration (/tmp/claude-0/s/147155282820/scratchpad/referee_A/ref_named.py and /tmp/claude-0/s/147155282820/scratchpad/referee_A/ref_named_dir.py):
- The final seed-0 model still answers named queries: 0.995 for inputs, 0.93 / 0.84 / 0.77 / 0.68 for gates of depth 1 to 4.
- The model's own output head applied at an operand token gives the named operand's value in 1.00 / 0.97 / 0.91 / 0.84 / 0.73 of tokens for depth 0 to 4. That is the layer-7 column of the README's readoff table (1.00 / 0.96 / 0.87 / 0.82 / 0.72).
- The use-site value direction has cosine 0.96 with the output direction of logit(1) minus logit(0) at layer 7, and 0.57, 0.52, 0.58, 0.66 at layers 3 to 6. The two readings agree at 0.934 of use sites.
- Named-query accuracy for depth-1 gates keeps rising after its supervision ends: 0.83, 0.87, 0.88, 0.93, 0.93, 0.93 at steps 3500, 4000, 5000, 7000, 9000, 10000.
- Seed 1 answers named queries for gates at 0.73 / 0.65 / 0.64 (depth 1 to 3). It is the seed in which the use-site code for gates is missing.

The representation Part 1 reports is one that an auxiliary objective asked for. The edits show that readers use it. They do not show that a model trained on the task alone forms it. A run with named queries restricted to input lines, followed by `routes`, would settle it. The "Limits" paragraph names the per-gate answer queries and not this.

### 3. [A] The depth-4 "exception" at the newline is two outliers among 30 ratios

Where: README.md:224-227; exp_tiny.py:563-565.

The README says the newlines of path gates carry "0.13 or less, with one exception: the newline of a depth-4 gate at layer 6 (0.38, 30 cases)", that the own-line table "shows the same exception (0.27 for depth-4 gates)", and that for the deepest gates the end of the defining line carries part of the value.
- 0.38 is a mean of unbounded ratios. On the author's 200 pairs my code gives the same 0.381, with standard error 0.21 and median 0.02. Two of the 30 tokens contribute 6.01 and 2.60; without them the mean is 0.10 (/tmp/claude-0/s/147155282820/scratchpad/referee_A/out_ref_trace_author.txt).
- "0.13 or less" is also broken by the next block of the same table: depth-5 newline at layer 6 is 0.14 (23 cases).
- Deeper gates are lower in the same stored data: own-line table 0.13 (39), 0.07 (14), 0.00 (11) at depths 5, 6, 7; tracing -0.02 at depth 6.
- On my circuits: tracing gives 0.11 ± 0.03 for depth 4 (76 tokens), the same as depth 2 (0.11 ± 0.02, 164 tokens). Newline replaced at all layers, gates below that flip: 0.14 (2893), 0.22 (1542), 0.17 (853), 0.19 (428), 0.13 (220), 0.04 (112), 0.01 (78) for depths 1 to 7+. The author's 400 circuits with three other choices of gates give 0.17, 0.25, 0.21 at depth 4.
- The two "exceptions" are not independent. Tracing uses the first 301 circuits of the seed-123 stream that `routes` also uses.

Fix: drop the exception and the sentence built on it; report a median or the share of answers that flip beside the mean ratio (the new `role_routes` already stores such a share).

### 4. [A] The per-depth numbers of the class-mean edit rest on 28 and 16 cases

Where: README.md:147-149 and :545-546 (item 9).

"0.95, 0.97, 0.88, 0.93 for operands of depth 0 to 3; 0.69 at depth 4, 16 cases": the depth-3 figure is 26 of 28. Two samples of 2,000 own circuits give 0.96, 0.95, 0.89, 0.76 (178), 0.68 (82), 0.63 (43) and 0.96, 0.96, 0.91, 0.79 (185), 0.56 (104), 0.50 (48) for depths 0 to 5. That is about 0.78 at depth 3 and 0.61 at depth 4: a steady fall from depth 2, not "keeps working" up to depth 3. The copied coordinate gives 0.99, 0.84, 0.63, 0.30, 0.22 and 0.98, 0.82, 0.61, 0.39, 0.18, so the comparison the sentence makes survives. Item 9's "0.46 at depth 3, against 0.93" is about 0.35 against 0.78. The stored every-use-site file shows the same fall: 0.92, 0.86, 0.80, 0.84, 0.51 (39), 0.29 (21).

### 5. [A for the sentence; the count is right] "0 of 338" cannot be anything else

Where: README.md:190-191; exp_tiny.py:455; /workspace/AI-works/single-pass-circuits/src/report_tables.py:684.

"The variable's own answer query never changes under this edit (0 of 338): the model has no single representation of the variable that both its readers and its own answer draw on." The own answer query sees only tokens up to the end of the variable's own line, and every use site is on a later line. No edit at use sites can reach it. In my runs the largest change of the own logit difference is exactly 0.0 for the class-mean edit, the first-site edit, the random edit, and for replacing every use site by a large random vector (/tmp/claude-0/s/147155282820/scratchpad/referee_A/out_ref_node_authorcases.txt). The number says nothing about representations. The own-line table points the other way: replacing the two operand tokens of the defining line changes the gate's own answer (0.89) and the gates below (0.78).

### 6. [B] Layer 7 of a token that is not an answer query is read by nothing, and several headline numbers are taken there

Where: README.md:21, :24, :125, :132, :161-167, :198.

There is no block after layer 7 and the logits of main-sequence tokens are unused. Dropping the layer-7 part of a held edit changes every answer by exactly 0.0, and every layer-7 entry of the stored one-layer tables is 0.00. So:
- "layers 3 to 7" is layers 3 to 6.
- The probe headline "0.99 to 1.00 for gates of depth 1 and 2" is read at layer 7. At layer 6, the last layer anything can read, the stored probe gives 0.99 to 1.00 for depth 1 and 0.91, 0.97, 0.95 for depth 2 (mine: 0.94 to 0.96).
- "332 of 332" is the layer-7 readoff. At layer 6 it is 332 of 333 (mine: 678 of 679; in behaviour, other readers of the same variable keep their answer in 0.985 of 646).
- The "layer 7" columns of the readoff tables describe what block 7 writes and nothing reads.

Related: the model's output head at the newline of a gate line gives that gate's value as well as the answer query does (0.950 against 0.951 over 3,793 lines; signs agree in 0.986; correlation of the two logit differences 0.997). The newline runs the answer computation in parallel, which is why a probe reads it. "Readable and not used" stands.

### 7. [B] Denominators

a. README.md:129-130 says the table is "for 556 edits". There are 774 edits, 748 with the reading gate answered correctly before the edit. 556 is the denominator of the first column only.

b. report_tables.py:700 (also :777-780 and /workspace/AI-works/single-pass-circuits/src/figures.py:724-726) prints as "tokens" the layer-7 denominator beside layer-6 rates. Denominators differ by layer because tokens whose readoff is wrong before the edit are dropped per layer. README.md:161-170 inherits it: at layer 6 the counts are 435, 281, 524, 333, 2253 (not 418, 279, 485, 332, 2163), and 219, 198, 127, 172 for the depth split (not 213, 179, 119, 186). The rates are right.

### 8. [B] Sentences stronger than the data

a. README.md:236-237, "so the model never went through a phase of storing values at the end of the defining line". The first checkpoint is step 3,500, where depth-2 accuracy is already 0.86. Also /workspace/AI-works/single-pass-circuits/run_all.sh:37 says these checkpoints are written by train_tiny.py; train_tiny.py:187 overwrites one file and nothing in src/ writes runs/snaps.

b. README.md:51, "so values cannot be guessed from the circuit's shape". On 18,454 gates the gate word alone guesses 0.64 right and the majority value over input assignments 0.65 (0.70 for AND and OR, 0.60 for XOR). figures.py:424 and :432 draw chance at 0.5. The model's 0.70 at depth 7 and more is to be read against 0.65.

c. README.md:128-129, "an edit at one layer is either too early or overwritten". For input operands, 60% of the cases, the stored one-layer replacement gives 0.97 and 0.98 at layers 3 and 4. Item 8 (README.md:541-544) has it right.

d. README.md:19-20, "no single place holds a variable". An input's value token is such a place up to layer 2 (0.92 to 0.97 with one layer replaced), and a gate's two operand tokens on its own line are one for its answer and its readers (finding 5).

### 9. [C] What the controls do and do not exclude

Where: exp_tiny.py:391-393; README.md:19, :138. Run: /tmp/claude-0/s/147155282820/scratchpad/referee_A/ref_edge_extra.py (1,200 circuits, 2,306 edits).
- A destroyed token passes the three "should stay" columns. With the operand token replaced by a random vector of the same norm at layers 3 to 6, the reading gate stays in 0.998, gates below stay in 0.968, gates not below in 0.992.
- The same damage flips the reading gate in 0.39 of the should-flip cases (0.36 for XOR readers). The floor for a strong edit is about 0.39, not the 0.13 of the random coordinate. The claim survives: 0.92 against 0.39, with 0.27 for the midpoint of the class means and 0.008 for the token's own class mean.
- The random coordinate is moved by the displacement of the copied-coordinate edit, with a new direction at every layer. Its value depends on what else runs in the same call: 0.13 stored, 0.15 with starting layer 3 run alone.

### 10. [C] Labels, recipe, checks, uncertainty

- report_tables.py:633: the cosine row "depth 4" is depth 4 or more (exp_tiny.py:267); on my circuits exactly depth 4 gives 0.87 and 4 or more 0.81. report_tables.py:621: "depth 6" is 6 or more (exp_tiny.py:291).
- exp_tiny.py:314: the row the README calls "a gate below the edit that should stay" includes the reading gate itself.
- report_tables.py:609: "accuracy when the value needs the deepest operand" has no counts; 0.50 at depth 9 is 10 gates.
- run_all.sh:29 has `node_edges --n 800`. The stored seed-0 file is `--n 400` (800 variables; my rerun with 400 is identical), the seed-1 file written at 04:46 has 1,600. run_all.sh:22 would write a checkpoint with two keys; the stored tiny_L8.pt has five.
- /workspace/AI-works/single-pass-circuits/src/causal_tiny.py:13-14 says gates are scored only if the model is right under base and counterfactual inputs. The code (:87, :192) tests the base run only, as the README says. So for do(input) the ceiling of "should flip" is the model's accuracy on the really flipped prompt, 0.94 on my circuits.
- No number carries an uncertainty. Over ten 400-circuit test sets drawn the author's way the reading gate flips in 0.907 to 0.937 and gates below in 0.755 to 0.808. Starting layer 3 was the best of nine on the test circuits (0.926 against 0.924 and 0.923 for layers 2 and 4, so the choice is harmless). The checkpoint table and the tracing use subsets of the same seed-123 circuits.
- /workspace/AI-works/single-pass-circuits/src/checks.py:121-171 tests the runner: branch equals truncated prompt, no-op edit, full patch, coordinate set. All pass. It does not touch the scoring functions, the class definition behind the directions, the table labels, or the two structural zeros (findings 5 and 6). /workspace/AI-works/single-pass-circuits/src/check_readme.py looks for each decimal anywhere in the table output and skips integers, so 556, 332 and the token counts are outside it.

## 2. What I re-implemented

Only `tiny_runner.load_tiny` and `run`, and `circuits.random_circuit` for sampling, are reused. The evaluator, the direction estimate, the case selection and the scoring are mine.

| quantity | stored | mine |
|---|---|---|
| One use site, class-mean coordinate, do(edge): reading gate flips / gates below flip / reading gate stays / gates below stay / not below | 0.93 (556) / 0.79 (497) / 0.99 (192) / 0.96 (593) / 0.99 (824) | author's 774 edits: 515/556, 394/497, 191/192, 568/593, 818/824 (identical counts). Same edits, my direction circuits: 0.928 / 0.785 / 0.995 / 0.958 / 0.987. Own 1,200 circuits: 0.921 (1675) / 0.763 (1571) / 0.986 (566) / 0.956 (1825) / 0.983 (2266) |
| same, XOR readers | 0.93 (329) | 306/329 on the author's edits; 0.917 (1016) on mine |
| Every use site, do(variable): should flip / should stay / unrelated | 0.87 (1549) / 0.96 (1048) / 0.99 (1064) | author's 800 variables: identical counts and rates. Own circuits, two samples: 0.85 (1476) / 0.94 / 1.00 and 0.89 (1451) / 0.94 / 1.00 |
| first use site only: all, then 1 / 2 / 3+ readers | 0.60; 0.85 / 0.48 / 0.39 | author's variables: 0.60; 0.85 / 0.48 / 0.39. Own: 0.58; 0.78 / 0.51 / 0.38 |
| random coordinate at every use site | 0.14 | 0.14 on the author's variables, 0.15 on mine; destroyed tokens 0.41 to 0.42 |
| Own line replaced at all layers: own answer / gates below flip / stay, for newline; both operand tokens; whole line | 0.06 / 0.17 / 0.97; 0.89 / 0.78 / 0.95; 0.86 / 0.80 / 0.95 | 0.06 / 0.14 / 0.98; 0.90 / 0.75 / 0.96; 0.85 / 0.77 / 0.95 (770 gates) |
| Readoff at use sites, layers 3 to 7, depth 1 | 0.66 0.72 0.95 0.99 0.96 | 0.67 0.72 0.93 1.00 0.97 |
| Readoffs after the edit at layer 6: reading gate / further down / same variable at another reader | 0.80 (435) / 0.48 (281) / 332 of 333 | 0.76 (808) / 0.44 (603) / 678 of 679 |
| Probe at the newline, depth-1 XOR, layers 5 / 6 / 7 | 0.96 / 0.99 / 1.00 | 0.97 / 0.99 / 1.00 |
| Tracing: value token at layers 2 / 3; depth-1 operand tokens at layer 3; depth-4 newline at layer 6 | 0.97 / 0.01; 0.33, 0.28; 0.38 (30) | 0.97 / 0.02; 0.34, 0.34; 0.11 (76) |
| Attention from an operand token: name L0, value L3, gate word L3, operand tokens L5, newline L6 | 0.91, 0.59, 0.79, 0.26, 0.30 | 0.91, 0.60, 0.80, 0.27, 0.32 (own forward pass) |
| Accuracy at depths 1 to 6; all gates | 1.000 0.992 0.971 0.932 0.889 0.780; 0.952 | 1.000 0.997 0.967 0.918 0.873 0.791; 0.950 (18,454 gates) |
| Input's value token, one layer (embedding, 0, 2, 3), whole activation | 0.97 0.95 0.94 0.01 | 0.94 0.93 0.92 0.02 |
| Cosine of depth-specific and pooled direction, layer 6, depths 0 to 4+ | 0.99 0.97 0.95 0.93 0.84 | 0.99 0.97 0.96 0.93 0.81 (estimated on separate circuits) |

## 3. Checked and found correct

- `circuits.py` evaluate, do, do_edge, descendants, depths against my own evaluator: 70,121 counterfactual evaluations, 0 disagreements, 25,990 of them edge cases whose operand has several readers.
- `tiny_runner.run` against my own float64 forward pass written from the state dict: 229 answers within 2.8e-5; residuals at all layers within 2.6e-4 with cache index l+1 = after block l; the position map equals my own tokenisation; a held one-coordinate edit agrees within 2.7e-5.
- Stored files reproduce bit for bit with the author's code: routes (starting layers 3 and -1; the random control at 3 differs by its draws), edge_readoff, node_edges (n = 400), behavior, attention, edge, dev2 at steps 3500 and 6000.
- Direction circuits (seed 777) and test circuits (seed 123) share no circuit. Probe train and test sets are split by circuit. Class means and directions come from the direction circuits only.
- Target and sign of the edit: the coordinate is set to the mean coordinate of the other value's class; "everything except" restores the base coordinate; edits act after the block and before caching.
- Case selection and denominators of `score_edge` and of the node scoring, reproduced to the count.
- Columns of tiny_interventions, tiny_node_edges, tiny_wavefront, tiny_single_layer, tiny_trace, tiny_attention, tiny_development map to the right JSON entries and layers, apart from 7b and 10.
- README Part 1 numbers match the tables: accuracy; the readoff table and cosines; the edit table and the sentences after it (XOR 0.93 of 329, AND 0.94, OR 0.91; starting layers 0.86 to 0.93, 0.51, 0.17); downstream rates; the node table; the own-line table; the learned direction "no better than 0.10"; attention; tracing 0.97, 0.01, 0.33, 0.28; the training numbers; items 7 and 8 of "A way to test for variables".
- `checks.py tiny` and `checks.py circuits` pass.

## 4. Not checked, and why

- `sweep` (8 minutes), `das` (13 minutes), `trace` and `probe_tiny.py` were not rerun with the author's code under the 2-minute limit. The numbers the README takes from trace, probe and the input-token rows of sweep were re-implemented instead. The learned-direction numbers were only compared between JSON and log.
- Overlap between test circuits and the circuits seen in training: the training stream is not stored.
- Seed 2 (still training at 04:41). Seed-1 files other than `routes` at starting layer 3 were read, not reproduced.
- Figures: I read the code and looked at three PNGs (behavior, interventions, downstream).
- Code added after 04:38: `role_routes` was read and not run; `query_vars` and the runner's new `resid_ans` output were not reviewed.
- Part 2.
