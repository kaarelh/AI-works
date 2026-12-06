# Referee report 3: the small machine (Section 9 and item 7 of "Answers in brief")

Scope: Section 9 of `note.md` ("On a small machine"), item 7 of "Answers in brief", and the definitions of Section 1 that they use. All my programs and their outputs are in `verification/machine/`; file names below are relative to that folder.

Which text: `note.md` and `README.md` were changed while I was reviewing (file times 11:11 and 11:12 on 6 December 2026). This report refers to the text after that change. I compared the two versions of Section 9. Three things changed:

* a sentence in parentheses was added on look-ahead pointers ("Checked and found correct", item 10);
* the sentence on "the regime of cheap end pointers" was rewritten (finding 6);
* a placeholder line was replaced by the paragraph "A larger variant" with its table, and the brief got a bullet on it (findings 11, 16 and 17, and "Checked and found correct", item 13).

Everything else in Section 9 is as I first read it.

## Verdict

**I found no wrong number.** Every entry of every table of Section 9, every percentage and ratio in its prose, and every number of item 7 of the brief comes out of `results/bf_mc.txt` under my own analysis exactly as printed, to the last digit.

**The program is right.** An interpreter that I wrote from the prose of Section 9 alone, before reading the C code, agrees with `code/bfworld.c` exactly:

* on all 8^L tapes for every L from 1 to 9 (at L = 9: 1524 tallies, all equal, including the saved `results/bf_exact9.txt`);
* tape by tape for L from 1 to 7 (2 396 744 tapes), for the world run and for the completed-history pointer on every N from 1 to 300.

**The saved run is statistically sound.** My own Monte Carlo (5·10^8 tapes, my interpreter, my random numbers) agrees with it within error. A direct sampling of the prior from its definition in Section 1 (independent world tape and pointer tape, no formula) agrees with the μ and μ^c table.

**What is wrong is a set of statements about the run that are stronger than the files support.** None of them changes a printed digit, with one exception that the note half-concedes (finding 7).

* Two statements are false as worded: "0 runs were left undecided" (finding 1) and "one standard error of every probability below is at most 1.1·10^−5" (finding 2).
* The check against exact enumeration covers little of the numbers that carry the section's conclusions (finding 3).
* The saved Monte Carlo file cannot be regenerated from its seed (finding 5).
* One sentence of "What the machine shows" claims more than one measured price can carry (finding 6).

**The paragraph "A larger variant" was added while I was reviewing.** Its numbers also come out of its saved file as printed, and my interpreter agrees with the C program for that variant on all tapes of up to 7 commands. Two of its conclusions need care:

* "The last being-moment is cheaper still, about 3 bits" holds only for worlds of up to 256 being-moments, the cell modulus. The author's own file has 3.5 bits at 300, and my run has 3.7 at 1000, still rising. In worlds of one cell modulus the two machines give the same 3.0 bits (finding 11).
* The 0.12% of undecided runs are mostly infinite or very long worlds. Leaving them out biases the tail entries of the table by up to 0.3 percentage points, more than their last printed digit (finding 16).

The rest are small.

## Findings

### 1. ERROR (of statement; no printed digit changes). Some pointer runs were left undecided.

Quoted: "Every run halts or repeats a state, so every tape is classified exactly; 0 runs were left undecided." And in the brief: "2·10^9 random programs, each classified exactly".

What is wrong:

* The statement is true of the 2·10^9 world runs. `results/bf_mc.txt` has `cap 0`, `more 0`, `over 0`.
* It is not true of the completed-history pointer runs. The third number of each `g N` line of `results/bf_mc.txt` counts the pointer runs that the program gave up on. It is between 16 and 26 for every N from 1 to 300, and 6215 in all. `results/machine.out` itself prints "undecided forks at N=16: 1.20e-08".
* The cause is the step cap `CAP_FORK` = 2^22 (4.2 million steps) in `bfworld.c`. The machine has 2^18 memory states (4 head positions times 16^4 cell contents) at each program position, a loop can pass through a large part of them at several positions, and the cycle detection needs up to about three loop lengths. The header comment of `bfworld.c` ("with the defaults every run is classified exactly") has the same slip.
* Separately, "every run halts or repeats a state" holds with probability one and not for every tape. A tape with no `H` and no loop is read for ever. The C program would report such a run as `over` after 1024 commands; there were none.

Evidence:

* `analyse_saved_run.out`, part A, counts the undecided pointer runs in the saved file.
* `referee_mc_3e8_second.txt` (header lines): my interpreter has no step cap. In 3·10^8 tapes, 912 pointer runs needed more than 2^22 steps. They come from 5 tapes at N = 1, where the author's rate predicts 3.9. All 912 are loops; none halts. They needed 6.4 to 7.7 million steps to confirm. Five of the tapes are printed there, for example `!++-!![>-][<<-->]]+]`.
* So the treatment in `machine.py` (these runs are not counted in G) is the right one in every case I saw. The possible bias of G(N) is at most 1.3·10^−8.

Suggested fix: say "0 world runs were left undecided; 16 to 26 pointer runs per N (about 10^−8) reached the step cap and are counted as not halting". Or raise `CAP_FORK` to 2^26, the cap of the world runs; such runs are too rare for this to cost anything measurable. Write "with probability one" for the first clause.

### 2. ERROR (of statement). The standard error bound holds for the tallied probabilities only.

Quoted: "One standard error of every probability below is at most 1.1·10^−5."

What is wrong:

* The bound is sqrt(1/(4n)) = 1.118·10^−5 for one tallied outcome. It holds for A(n), B(n), E and G(N).
* It does not hold for the shares, which are conditional probabilities. For example "rank 1 has 51.2%" has standard error 1.7·10^−5 (binomial among the 0.4022·n runs that halt with events: 1.76·10^−5). "50.4% have one being-moment" has 1.6·10^−5. The rows of the μ and μ^c table have up to 1.9·10^−5.
* It says nothing about the ratios and the bits of the rank table, where the error is far larger: (A + G)/A is 914 ± 6 at rank 100, 1043 ± 8 at 256, 3664 ± 50 at 200, 9672 ± 210 at 300. The note gives the 2.3% for A(n) in a parenthesis later, so this part is disclosed, but the brief quotes "198 to 9672" bare.

Printed digits that the run does not determine. I mapped 132 printed numbers of Section 9 to their values and standard errors (`rounding_margins.out`). 113 are more than two standard errors from a rounding boundary. 9 are between one and two. These 10 are within one:

| printed | value ± s.e. in the saved run | my 5·10^8 tapes give |
|---|---|---|
| 9672 (ratio at rank 300) | 9672 ± 210 | 9378 |
| 914 (rank 100) | 913.5 ± 6.1 | 908 |
| 1043 (rank 256) | 1043.2 ± 7.5 | 1031 |
| 198 (rank 128) | 198.44 ± 0.64 | 197 |
| 9.3·10^−6 (A(256)) | (9.263 ± 0.068)·10^−6 | 9.4·10^−6 |
| 9.8·10^−7 (A(300)) | (9.80 ± 0.22)·10^−7 | 1.0·10^−6 |
| 13.2 bits (rank 300, last row) | 13.240 ± 0.032 | 13.20 |
| 17.7 bits (rank 300, second row) | 17.681 ± 0.032 | 17.64 |
| 0.476 (world of 256, completed-history pointers, middle) | 0.476494 ± 0.000017 | 0.477 |
| 0.0172 (G(32)) | 0.0172479 ± 0.0000030 | 0.0172 |

* That some rounded numbers sit near a boundary is ordinary and no error. It matters for the four ratios, which the brief quotes to four digits.
* All three runs pooled (2.5·10^9 tapes) give A(300) = 9.86·10^−7 ± 2.0%, a ratio of 9611 and 13.23 bits.

Evidence: `bootstrap_se.out` (parametric bootstrap, 2000 replicates; its point values equal my brute-force values); `rounding_margins.out`; `compare_derived_pooled_5e8.out`.

Suggested fix: "One standard error of each tallied probability A(n), B(n), E, G(N) is at most 1.1·10^−5; of the shares, at most 1.9·10^−5; the ratios of the rank table are limited by A(n)". Print the rank-300 column with fewer digits ("about 10^4", "13 bits"), and in the brief "about 200 to about 10^4".

### 3. GAP. The check against exact enumeration covers little of what the section concludes from.

Quoted: "Check against exact enumeration: all 8^9 tapes of nine commands, which resolve 74.6% of the probability." And in the brief: "checked against exact enumeration".

What is missing: the 74.6% is the share of the whole world distribution. The share of each quoted quantity that is decided within nine commands, and so is tested at all, is much lower where it matters (`coverage_of_exact9.out`):

| quantity | share decided within nine commands |
|---|---|
| E (infinitely many being-moments) | 39% |
| G(1) | 34% |
| G(N), N from 2 to 300 | 12% to 25% |
| A(4), A(5) | 10%, 3% |
| A(64), A(128) | 14%, 8% |
| A(100), A(256) | 1.0%, 2.6% |
| A(200), A(300) | 0 |

* So the rows of the rank table for ranks 100 to 300, the plateau of G and most of E rest on the program being right on longer programs. The enumeration does not test that, and neither does `test_machine.py` (4 and 5 commands).
* The cross-check also uses the same `run()` function on both sides. It tests the sampling and the bookkeeping, not the interpreter.

What I did about it: my independent interpreter and Monte Carlo test exactly this part, and find nothing (see "Checked and found correct", items 6 and 7). The gap is in what the note can claim from its own files, not in the numbers.

Suggested fix: state the coverage per quantity in one sentence, and cite an independent Monte Carlo for the rest.

### 4. MINOR. The 158 statistics are not independent.

Quoted: "over 158 independent statistics the largest |z| is 3.02 and the mean z² is 0.97".

* The three numbers are right (`analyse_saved_run.out`, part B: 158, 3.016, 0.9730; the largest is B(48), observed 4001 against 3814.7 expected).
* The statistics are counts of mutually exclusive outcomes of the same 2·10^9 tapes: cells of one multinomial sample. The counts of the two largest cells (A(0) and A(1) within nine commands, probabilities 0.451 and 0.159) have correlation −0.39.
* The conclusion stands. A Pearson chi-square over the 158 cells plus the remainder cell is 153.5 on 158 degrees of freedom (upper tail 0.59). The chance that the largest of 158 independent |z| exceeds 3.02 is 0.33.
* The threshold "at least 25 expected counts" in `machine.py` excludes no cell; the note does not mention it and need not.
* The three skipped statistics A(305), A(496), A(1006): my own runs keep restricted tallies without a limit on events. Against the exact masses they give z = −0.84, −0.47, −0.55 (298, 56, 41 observed; 312.9, 59.6, 44.7 expected; `compare_mc_pooled_5e8.out`, part 2).

Suggested fix: "158 statistics (cells of one multinomial sample)", or quote the chi-square.

### 5. GAP. The saved Monte Carlo run cannot be regenerated, and predates the present source.

Quoted (README): "./bfworld mc 2000000000 20261206 9 ../results/bf_mc.txt". Note: "2·10^9 random command tapes (seed 20261206)".

* `bfworld.c` gives each thread its own generator and hands out tapes with `schedule(dynamic, 4096)`. Which generator serves which tape depends on timing. With the same seed, two runs on two threads gave different tallies (about 750 lines of the output differ); on one thread they are identical (`author_mc_reproducibility.out`). The saved file was made with 4 threads. So the seed does not determine `results/bf_mc.txt`.
* The README, in its version of 11:12, now says this ("a rerun reproduces the saved counts statistically … and not exactly"). The note still gives only the seed.
* All four saved run files (`bf_mc.txt`, `bf_exact9.txt`, `bf_big_mc.txt`, `bf_big_exact7.txt`) lack the header line `NL 301` that the present `bfworld.c` writes. They were produced by an earlier build of the program.
  * For the two enumerations this is harmless: the present source reproduces `results/bf_exact9.txt` and `results/bf_big_exact7.txt` exactly, apart from that line and the thread count (`author_exact_L9_rerun.txt`, `author_big_exact_L7_rerun.txt`).
  * For the two Monte Carlo files it cannot be shown, for the reason above.
* `code/machine.py` on the two saved files of the main run does reproduce `results/machine.out` and `machine.json` byte for byte (`author_rerun/`).

Suggested fix: `schedule(static)`, or seed each chunk from its index, so that the seed fixes the result; say in the note, as the README does, that the saved file is one realisation; regenerate the files with the final source.

### 6. UNCLEAR. "The regime of cheap end pointers … where the probability that the world ends before the population doubles is 0.4 to 0.7."

Quoted (text of 11:11): "A machine like this one puts a world whose end the pointers can read in the regime of cheap end pointers: between pen = 1 and pen = 5 in the language of Section 8, where the probability that the world ends before the population doubles is 0.4 to 0.7 given the rank alone."

The sentence I first read said "where the posterior of Section 8 is doom-laden". The new one is better, and its numbers are right:

* In the terms of Section 8 the measured price is pen = log(A(1)/G(N)), the extra cost of "the last" over "the first". It is 1.1 bits at N = 2, 3.0 at N = 16, and 4.3 to 4.4 for N from 100 to 300. So "between pen = 1 and pen = 5" is right, with the large worlds at the upper end.
* Table E gives for N < 2n: 0.669 and 0.694 at pen = 1, 0.378 and 0.501 at pen = 5. "0.4 to 0.7" is right. For worlds of a hundred or more the machine is near the pen = 5 column, where the probability is 0.38 to 0.50, no more than SSA's 0.50.

One thing still does not follow from the measurement.

* *Which pointers.* In Table E the penalty pen is paid by three modes that use N, and at pen = 1 the posterior is carried by all three (backward 42 to 45%, uniform 29 to 30%, doublings 22 to 24%). The small machine has exactly one pointer that uses the end, "the last", as Section 9 says itself ("this is the one use of the total that the machine offers"). It prices the first row of Table E (N = n: 0.125 to 0.167 at pen = 5). It says nothing about the price of "j before the end", of the uniform mode or of the doublings mode. So the machine does not put a world at "0.4 to 0.7"; it shows that one of the three modes can be that cheap.

Suggested fix: add "if the other pointers that use the total were as cheap as 'the last', which this machine cannot show: it has only 'the last', the first row of Table E".

### 7. MINOR. The last row of the μ^c table is printed on the wrong side of a rounding boundary.

Quoted: "given a finite world of at least 12: the last | 0.74% | 4.9%", and below it: "With it, the last row would be about 0.01 percentage points higher and the other rows would change by less than their last digit."

* The value is 4.9475%. The correction that the note describes is +0.0107 points, giving 4.958%, which prints as 5.0%.
* The parenthesis is right in each of its claims:
  * the mass is 2.05·10^−4, printed as 2.0·10^−4;
  * the correction is 0.0107 points;
  * no other row changes in its last digit (`analyse_saved_run.out`, part F).
* The assumption behind it (G(N) = G(300) beyond 300) also holds. I measured G(N) up to N = 2000 with 10^7 tapes: it stays between 0.00936 and 0.00958 (± 0.00003). With the measured values the correction is +0.0100 to +0.0107 points (`g_beyond_300.out`).
* The direct sampling, which has the pointer "the last" at every N, gives 4.957% ± 0.004 (`compare_pairs_16e8.out`). In it, 1.91·10^−6 of the pairs end at the last being-moment of a completed world of more than 300; the note's estimate of that weight is 1.94·10^−6.

Suggested fix: print 4.95% and say "4.96% with it", or run the pointer on all N and print 5.0%.

### 8. MINOR. "16 bits of memory".

Quoted: "once the commands are fixed it has 16 bits of memory"; in the brief: "eight commands and 16 bits of memory".

The cells hold 16 bits. The head position is two more bits of state that a program can use: `>+!]H` makes 61 being-moments because of it. The state space is 4·16^4 = 2^18 per command, as the header of `bfworld.c` says. Suggested fix: "16 bits of cells and a 2-bit head position".

### 9. MINOR. Places where the description of the machine is silent.

I did not need the C code to decide any of these; my guesses all matched. But each had to be guessed.

* The initial content of the cells is not stated. (All zero.)
* "An advance past the last being-moment returns, and sets the current cell to 0": it is not said that every later `!` does the same, not only the first failed one. (Every one does.)
* "The matching `[`" is the usual nesting in the program text, fixed when the `]` is read. A reader could also think of a run-time stack. (It is the static nesting.)
* For the completed-history pointer the number of advances made so far is part of the machine state until it reaches N. "Loops are detected exactly, by a repeat of the machine state" is said of the world only.
* The three-bit code of each command is not given. It does not matter for any probability.

Suggested fix: one sentence each.

### 10. MINOR. The four runs above 69999 events.

Quoted: "(4 runs halted after more than 69999 events and are counted as worlds but not by their total.)"

In `machine.py` they are counted in the number of tapes and in nothing else. They are missing from "halts after N ≥ 1", from the worlds with at least one being-moment and from the finite worlds. The effect is 2·10^−9; no digit changes. With them the five probabilities of the world table sum to exactly 1 (`analyse_saved_run.out`, part C). Suggested fix: add `a_over` to the completed worlds in `machine.py`, or say "are left out".

### 11. UNCLEAR. The larger variant: "'The last being-moment' is cheaper still, about 3 bits above 'the first'."

When I first read Section 9 it ended with a placeholder line, `ROBUSTNESS_PENDING`. At 11:11 that line was replaced by the paragraph "A larger variant", which says of itself "No referee checked this run." I checked it afterwards, less deeply than the main run. Its numbers are right (see "Checked and found correct", item 13). Findings 11, 16 and 17 are about what it concludes.

Quoted: the table row "'the last' in bits above 'the first', at N = 16 / 100 / 256 | 3.0 / 4.3 / 4.4 | 2.7 / 2.9 / 3.0", and the bullet "*'The last being-moment' is cheaper still*, about 3 bits above 'the first'."

What is wrong:

* The three entries are right: 2.75, 2.89, 3.01 from `results/bf_big_mc.txt`.
* But N = 256 is the last world size before a step, and the row stops there. In the author's own file G(N) is 0.0267 at N = 255, 0.0256 at 256, 0.0222 at 257, 0.0191 at 260, and 0.0186 at 300. In bits above "the first": 2.95, 3.01, 3.22, 3.43, 3.47. The file stops at 300.
* My own run of the larger variant (2·10^5 tapes, the author's step caps, N up to 1000) agrees with these values up to 300 within its error of 0.02 bits, and shows a second step at 512: 3.45 to 3.47 bits from 300 to 511, 3.60 at 513, 3.68 at 600, 3.74 ± 0.03 at 1000. It is still rising there.
* The cause is the one that shapes the small machine's column. A pointer that counts once around a cell halts on its own after 16 advances there and after 256 here, and is lost as a pointer to "the last" in larger worlds. Measured in cell moduli, the two machines agree closely as far as the larger one was run:

| world size in cell moduli | just below 1 | 1 | just above 1 | just below 2 | 2 | 3 | about 4 | about 19 |
|---|---|---|---|---|---|---|---|---|
| 4 cells modulo 16 (N = 15, 16, 17, 31, 32, 48, 64, 300) | 2.91 | 2.98 | 3.20 | 3.46 | 3.58 | 3.88 | 4.10 | 4.44 |
| 16 cells modulo 256 (N = 255, 256, 257 from the author's file; 511, 512, 768, 1000 from my run) | 2.95 | 3.01 | 3.22 | 3.47 | 3.52 | 3.69 | 3.74 | not measured |

* So the row compares the small machine far beyond its modulus (4.3 and 4.4 bits at N = 100 and 256) with the larger one at or below its modulus (2.9 and 3.0). Like for like, "the last" costs the same 3.0 bits in both machines in a world of one modulus. Beyond two moduli the larger variant does seem to rise more slowly (3.7 against 3.9 to 4.1), but its plateau lies beyond what either run measured. "About 3 bits" is the price up to 256 being-moments only.

Evidence: `big_variant_saved_run.out` (parts 1 and 3); `compare_big_mc_2e5.out` (part 3).

Suggested fix: give the row at N = 16 / 256 / 300 as 2.7 / 3.0 / 3.5 and say "about 3 bits in worlds of up to 256 being-moments, 3.5 at 300, and still rising at 1000 (3.7)"; or run the pointer on worlds of several thousand and quote the plateau.

### 12. MINOR. The trial with Brainfuck's usual rule has no program in the folder.

Quoted: "in a trial 2.0% of a million random tapes needed more than 2048 commands."

I found no code for this. I wrote the variant machine myself (`usual_rule_trial.rs`) and get 1.97% and 1.98% (two seeds) if an unmatched `]` jumps to the start, and 2.03% and 2.03% if it does nothing. The fraction halves for each fourfold increase of the limit (17.0%, 8.1%, 4.0%, 2.0%, 1.0% at 32, 128, 512, 2048, 8192), which is the t^(−1/2) tail. The sentence is right; it should point to a program.

### 13. MINOR. What the Python reference test covers.

Quoted: "An independent Python interpreter … agrees with the C program on every tape of 4 and of 5 commands."

`test_machine.py` compares totals over all tapes, not tape by tape, and compares G(N) only for N up to 40 (4 commands) and N up to 12 (5 commands). Suggested fix: say so, or cite the tape-by-tape comparison of this report (up to 7 commands, N up to 300). I ran the two test functions for the default machine and the two tests of named programs; they pass (`author_tests.out`).

### 14. MINOR. Small points of wording and rounding.

* "'The last' costs 4.4" at the ranks 100 to 300: it is 4.27 at N = 100, 4.35 at 128, 4.41 at 256, 4.44 at 300. "4.3 to 4.4" would be exact.
* The brief lists rank 200 (ratio 3664); the table of Section 9 does not have that column.
* SSA for a world of 16 is printed "0.062 / 0.875 / 0.062". 1/16 = 0.0625 was rounded half to even; the row sums to 0.999. The row for 32 prints 0.9375 as 0.938.
* "From doubling 7 on the shares fall much faster": the fall starts one doubling earlier (share ratios 0.32 from doubling 5 to 6, then 0.22, 0.18). The machine's share is below both codes' from doubling 7 on, which is presumably what is meant.

### 15. MINOR (latent, not triggered). Pointer runs could be lost without a trace.

In `run()` of `bfworld.c`, a world run in which a loop with events has been seen (`inf_seen`) and which then reaches `CAP_MAIN` before its 301st event returns `ST_INF`. That is the right class, but the pointer runs for the remaining N are never made and are counted nowhere, not even as undecided.

It did not happen in the saved run. For every N from 1 to 300 the number of pointer runs tallied (halted + looped + undecided) equals the number of world runs with more than N events (`analyse_saved_run.out`, part A). In my own runs the longest world run, carried to 2001 events, took 3.6·10^7 steps, below the cap of 6.7·10^7. Suggested fix: count the missing forks as undecided.

In the larger variant, with its cap of 4·10^6 steps, it does happen once N goes beyond 300: in my run to N = 1000, 8 of 2·10^5 tapes lost pointer runs this way. Up to N = 300 none did, so the author's saved run of that variant should be affected by less than 2·10^−5 of its tapes.

### 16. GAP. The larger variant: the undecided runs are not a random sample, and they limit the last digits of the table.

Quoted: "0.12% of the runs were stopped undecided after 4·10^6 steps and are counted in no category. The standard errors are 14 times those of the main run, at most 1.6·10^−4."

Both sentences are right as far as they go (11 838 of 10^7 runs; sqrt(200) = 14.1; sqrt(1/(4·10^7)) = 1.58·10^−4). Three things are missing.

* *What the undecided runs are.* I gave such runs 67 times more steps (2^28; `referee_big_worldonly_3e5_cap2e28.txt`: 3·10^5 tapes, of which 380 needed more than 4·10^6 steps). Of the 380:
  * 129 are worlds with infinitely many being-moments;
  * 29 loop silently, and 29 halt, 21 of them after 70 000 being-moments or more;
  * 193 are still undecided, 162 of these with 70 000 being-moments or more so far.

  In the author's file, 7339 of the 11 838 had 70 000 or more at the cap. So about four fifths of the undecided runs are infinite worlds or worlds of at least 70 000 being-moments. Leaving them out is a bias in one direction, and it is 7 times the standard error.
* *Which printed digits it reaches.* The right-hand column of the table, with the undecided runs put where they move a number most (all infinite, or all completed worlds of 70 000), and with the split of my sample (`big_variant_saved_run.out`, part 3):

| entry | printed | range | with the split of my sample |
|---|---|---|---|
| worlds with infinitely many being-moments | 0.032 | 0.0315 to 0.0327 | 0.0319 |
| finite worlds of more than 1000 | 4.2% | 4.2% to 4.5% | 4.3% |
| μ: r = 0 | 9.7% | 9.65% to 9.98% | 9.8% |
| μ: 0 < r ≤ 0.01 | 11.0% | 11.0% to 11.3% | 11.1% |
| μ: r = 1 | 42.9% | 42.7% to 42.9% | 42.7% |
| μ: on the first being-moment | 74.6% | 74.5% to 74.6% | 74.5% |
| μ, at least 12: the first eighth | 94.1% | 94.1% to 94.3% | not computed |

  * So the last digit of these entries is not determined by the run. The brief quotes two of them ("74.6% on first being-moments, 42.9% on r = 1") as equal to the main run's; they are equal to within 0.2 points.
  * The bullet "The first three rows of μ agree to within half a percentage point" rests on r = 0: 10.20% against 9.65%, a difference of 0.55. With the undecided runs it is 0.2 to 0.45.
  * The conclusions of the paragraph (same head, much longer tail) are not affected.
* *The pointer runs.* They are stopped earlier, after 4·10^5 steps, which the note does not say. Between 6750 and 8500 per N are undecided: 0.5% of G(1), 2.5% of G(16), 3.7% of G(300). If all of them halted, the row of "the last" would be lower by 0.03 to 0.05 bits. No printed digit changes.
* The 1622 runs that halted or went silent after more than 69 999 being-moments are dropped from every sum, as in finding 10. Here they are 1.6·10^−4 of the tapes and not 2·10^−9. No printed digit changes (4.18% becomes 4.21%).

Suggested fix: say that the undecided runs are mostly infinite or very long worlds, give the affected entries as ranges or with one digit less, and name the cap of the pointer runs.

### 17. MINOR. The larger variant: what its check against exact enumeration covers.

Quoted: "checked against all 8^7 tapes of seven commands (37 independent statistics, largest |z| 1.95)".

* The numbers are right: 37 statistics, largest |z| 1.95 at B(17), mean z² 0.83 (`big_variant_saved_run.out`, part 2). "Independent" is as in finding 4.
* For the main run the note names the statistics that are not compared. Here 30 are not compared, because the program keeps the restricted tallies for at most 300 events: A(384), A(510), A(512), …, A(4081), …, A(12243), B(512), B(4081). They are the totals that are new in this variant. Their exact mass is 0.0026. `results/machine_big.out` lists them; the note does not mention them.
* The seven commands decide 65% of the probability, 25% of E, 13% of G(16) and 9% of G(256).
* My own run keeps restricted tallies without a limit on events: 19 statistics with at least 25 expected counts, among them A(512) and A(4081), largest |z| 1.81 (`compare_big_mc_2e5.out`, part 2).

Suggested fix: add "(30 statistics with more than 300 events are not compared)".

## Checked and found correct

1. **The machine's definition.** `refbf.rs` is my interpreter (Rust), written from Section 9 before I read `bfworld.c` or `bfref.py`. It has a mode that runs everything from scratch with no shortcuts (`flat`), and a fast mode (`tree`, and the Monte Carlo) that starts the completed-history runs from snapshots. The two modes agree on all tapes of 1 to 6 commands, N up to 300.

2. **The C program against my interpreter, exact enumeration.** For L = 1, …, 9 I ran `bfworld exact L` (`author_exact_L*.txt`) and my enumeration (`ref_tree_L*.txt`; also `ref_flat_L*.txt` for L up to 6). Compared, as integers (`compare_exact.out`):
   * the number of tapes that halt after N events, for every N;
   * the number that loop silently after N events, for every N;
   * the number with infinitely many events;
   * the number that need more commands;
   * for every N from 1 to 300, the number of tapes on which the completed-history pointer goes past the end and halts (G), goes past the end and loops, or goes past the end and needs more commands.

   All are equal: 1524 tallies at L = 9, and the same against the saved `results/bf_exact9.txt`.

3. **The C program against my interpreter, tape by tape.** `author_dump.c` includes `code/bfworld.c` unchanged and prints the result of the author's `run()` for each tape. For every tape of 1 to 7 commands (2 396 744 tapes) the class of the world run, its event count, the number of commands it read, and the outcome of the completed-history pointer for each N from 1 to 300 are identical to those of my from-scratch interpreter (`compare_tape_by_tape.out`).

4. **Loop detection and classification in `bfworld.c`**, read line by line.
   * Brent's method, restarted whenever a command is read (also when a fork reads one, which only delays detection). It is sound: a repeat of (position, head, cells) with no command read in between is a true loop.
   * Silent against infinite is decided by comparing the event counts at the two equal states. Correct.
   * The event counts and caps have no off-by-one error:
     * forks are made at the execution of `!` number N + 1 for N = 1..300, and the world run goes on to its 301st event after an infinite loop is seen;
     * `a`, `b` are tallied for counts up to 69999;
     * the restricted tallies are kept for counts up to 300.
   * A tape that needs a command beyond the given length is `more` for the world run and "undecided" for a fork. Forks decided before that point are tallied, which is right for G restricted to that length.
   * The restricted tally of a fork uses the larger of the commands read by the fork and by the world run up to the fork. Correct.
   * No fork decided within nine commands reaches the fork step cap (my uncapped counts equal the author's at L = 9).

5. **Internal consistency of `results/bf_mc.txt`** (`analyse_saved_run.out`, part A).
   * The world tallies sum to exactly 2·10^9.
   * For each N the pointer tallies sum to the number of worlds with more than N events.
   * The restricted tallies never exceed the full ones.
   * The restricted world tallies sum to 0.745891 of the tapes; the exact mass of the same outcomes is 0.745890 (z = 0.16).

6. **The cross-check claim.** 158 statistics, largest |z| 3.02, mean z² 0.97; 300 values of G(N), largest |z| 1.11 (their mean z² is 0.208); the three skipped statistics are A(305), A(496), A(1006). All as stated (`analyse_saved_run.out`, part B). See finding 4 for "independent".

7. **My own Monte Carlo against the saved run** (`compare_mc_pooled_5e8.out`, `compare_derived_pooled_5e8.out`). Two runs, 2·10^8 and 3·10^8 tapes, xoshiro256++ with my own seeding, 7 and 15 minutes on two cores.
   * A(n): 1015 values of n with at least 25 expected counts, largest |z| 3.01, mean z² 0.95.
   * B(n): 357 values, largest |z| 2.94, mean z² 1.03.
   * E: 0.033454 against 0.033460, z = −0.63.
   * G(N), N = 1..300: largest |z| 1.84.
   * The tails A(301..1000), A(>1000), B(301..1000), B(>1000): |z| at most 0.9.
   * My runs' outcomes within nine commands against the exact enumeration: 162 statistics, largest |z| 3.33 (chance 0.13 for the largest of 162), mean z² 1.09.
   * All 137 derived quantities of Section 9 computed from my runs against the saved run: largest |z| 2.70, mean z² 0.62, none above 3.

8. **Every number of Section 9 and of item 7**, recomputed from `results/bf_mc.txt` by `analyse_mc.py` (exact integer arithmetic; the prior by brute force over all pairs of a world total and a rank, not by prefix sums; no code of the author's). Compared digit by digit with the note; all agree. Output: `analyse_saved_run.out`.
   * the world table (0.4780, 0.4022, 0.0440, 0.0423, 0.0335);
   * 7.0%; 50.4%, 39.8%, 9.0%, 0.73%, 0.010%;
   * 0.4022; 51.2%, 72.9%, 86.1%, 9.9%;
   * the ten doubling shares;
   * the G(N) table, both rows;
   * A(4), A(5);
   * the rank table, all four rows;
   * the seven doubling ratios;
   * the "inside one world" table, 6.0 times and 128 times;
   * the μ and μ^c table, all 26 entries;
   * 2.0·10^−4 and 0.01 points;
   * item 7: 10.2%, 77.2%, 74.6%, 42.9%, 16.6%, 53.6%, 84.1%, 4.4 bits, 198 to 9672, 1.5 to 11.2.

9. **The formulas for μ and μ^c against Section 1.**
   * The history of a world on this machine is a string of N diamonds, so M of the n-th being-moment is the probability of a total of at least n.
   * σ of rank n is A(n).
   * Z is the sum over worlds of P(world)·(A(1) + … + A(N)), plus E·ΣA for the infinite worlds.
   * Worlds with no being-moment contribute nothing, and neither do pointers that halt before any advance.
   * In a completed world of N the completed-history pointer has A(n) for n < N and A(N) + G(N) for n = N, so Z^c = Z + Σ A(N)·G(N).
   * The bins of r are a partition; the seven classes sum to Z exactly in integers.
   * `machine.py` implements exactly this.
   * Direct test: `refbf pairs` draws a world tape and a pointer tape, runs the pointer on the world as Section 1 prescribes, and classifies the outcome. It uses no A, no G and no formula. With 1.6·10^9 pairs (`compare_pairs_16e8.out`):
     * Z = 0.131925 ± 0.000008 against 0.131933;
     * Z^c = 0.182560 ± 0.000010 against 0.182574 (the pointer "the last" in worlds above 300 removed, as in the note);
     * the 12 shares of the μ column agree with largest |z| 0.89, those of the μ^c column with largest |z| 0.81.
   * An earlier run of 4·10^8 pairs gave largest |z| 2.83, at 0 < r ≤ 0.01 (`compare_pairs_4e8.out`). The larger run has z = 0.70 there, so I take that as a fluctuation.

10. **"(In the worlds that do not halt, the look-ahead pointers of Section 1 are this machine's stopping pointers.)"** This sentence was added at 11:11. In the runs that do not halt, Section 1 gives μ^c the look-ahead pointers. On this machine a pointer has no output other than where it stands when it halts, and an advance past the end of a history that is not completed never returns. So a look-ahead pointer that halts has made n ≤ N advances and answers n: it is a stopping pointer. Section 9 is right, and `machine.py` uses A(n) in the silent and in the infinite worlds. This is a property of the design: the machine cannot price a look-ahead pointer such as "the last before the history goes quiet", and the note's own caution says as much.

11. **Prose claims.**
    * "The commonest totals above 12 are 16, 17, 32, 61, 18, 33": true, for all finite worlds and for completed worlds alike.
    * `+!]H` makes 16 being-moments and halts; `+[!]H` stops at the last being-moment of a completed world.
    * "The shares are not monotone", and doublings 4 and 5 (0.048, 0.033) carry more than doubling 3 (0.015); the ranks 16, 17, 32, 61 lie in doublings 4 and 5.
    * "Less than the fifth": G(N) ≥ 0.00945 for all N ≤ 300, A(5) = 0.00711, A(4) = 0.0163.
    * "Counting is dearer than that from rank 5 on": the largest A(n) for n ≥ 5 is A(16) = 0.00807, below the smallest G(N).
    * "G(N) levels off near 0.0095": 0.00945 to 0.00965 for N from 200 to 300, and 0.0094 to 0.0096 up to N = 2000 in my run.
    * "Mostly the only being-moment": 35.0 of the 42.9 points.
    * "A sixth exactly halfway, mostly of two": 16.6%, of which 15.1 points in worlds of two.
    * "SSA gives at most 1/12 and 1/8": true for N ≥ 12.
    * "(The relative standard error of A(n) is 2.3% at most in this table)": 2.26% at n = 300.

12. **The figure.** Running `code/figure.py` unchanged, with only its output folder redirected, reproduces `results/doubling_shares.txt` and `results/doubling_shares.png` byte for byte. The machine column of the data file equals my doubling shares for k = 0..14 to seven digits. The plotted points match the file (`check_figure.out`). I did not check the delta and omega columns, which belong to Section 8.

13. **The larger variant** (paragraph "A larger variant", its table, and the last bullet of item 7 of the brief). Checked after the paragraph appeared, with less effort than the main run.
    * *My interpreter for it.* `refbf_big.rs` is generated from `refbf.rs` by `make_refbf_big.py`, which lists every change: 16 cells, modulo 256, and optional step caps. With the author's caps (4·10^6 for a world run, 4·10^5 for a pointer run) it agrees with `bfworld.c` built as the README says, on all 8^L tapes for L from 1 to 7. All tallies are equal: 975 at L = 7, including the 24 world runs and the pointer runs that reach the caps, and the same against the saved `results/bf_big_exact7.txt` (`compare_exact_big.out`). This is a comparison of totals, not tape by tape.
    * *The saved files.* The tallies of `results/bf_big_mc.txt` sum to exactly 10^7. `code/machine.py` on the two saved files reproduces `results/machine_big.out` and `machine_big.json` byte for byte (`author_rerun/`).
    * *The cross-check claim.* 37 statistics, largest |z| 1.95: as stated (`big_variant_saved_run.out`, part 2).
    * *Every number of the paragraph and of the right-hand column of its table*, recomputed from `results/bf_big_mc.txt` with my own formulas (`big_variant_saved_run.out`, part 3). All agree as printed:
      * 0.12% (0.118%); 14 times and 1.6·10^−4;
      * 0.882 / 0.085 / 0.032;
      * 50.3% / 37.8% / 1.9% / 5.9% / 4.2%;
      * the commonest totals above 12: 256, 257, 4081, 258;
      * 51.0% / 85.7% / 8.4%;
      * 2.7 / 2.9 / 3.0 bits;
      * Z = 0.1319; 74.6%; 42.9% / 16.3% / 9.7%; 11.0%; 54.1% / 94.1%.
    * *The left-hand column* repeats numbers of the main run, checked in item 8. The three that are new there are right: 0.880 / 0.086 / 0.033, 0.07% for the doublings 8 to 11, and 3.0 bits at N = 16.
    * *The prose.* "A hundred times more pointer mass on the ranks from 256 to 4095": 123 times. "Twenty times more of the prior on fractions below 1%": 19.7 times. "From near 16 to near 256 and 4096": the commonest large totals are 256, 257, 4081, 258, 512, 4082.
    * *The brief.* "74.6% on first being-moments, 42.9% on r = 1 … 11% of the prior at fractions below 1%, against 0.6%": as computed (0.56% in the main run). See finding 16 for the last digits.
    * *My own Monte Carlo of the variant* (`compare_big_mc_2e5.out`): 2·10^5 tapes, my interpreter, my random numbers, the author's caps, 8 minutes on one core. Against the saved run:
      * A(n): 63 values with at least 25 expected counts, largest |z| 2.27, mean z² 0.88;
      * B(n): 19 values, largest |z| 2.20;
      * E: 0.03134 against 0.03151, z = −0.44;
      * world runs stopped at the cap: 0.112% against 0.118%, z = −0.82;
      * G(N), N = 1..300: largest |z| 1.62.

## Limits of what I checked

* **Scope.** I did not check Sections 2 to 8 or 10 to 12, or the theorems that Section 9 refers to (Theorem 8, Proposition 9). I read Section 8 only as far as finding 6 needs.
* **Exact comparison** of the two interpreters stops at 9 commands (totals) and 7 commands (tape by tape). Beyond that the agreement is statistical.
* **Size of my Monte Carlo.** 5·10^8 tapes against 2·10^9. It cannot confirm a probability p to better than about sqrt(p/(5·10^8)).
  * A(300) rests on 505 of my tapes (± 4.4%) and A(200) on 1309.
  * For G(N) the comparison is sensitive to differences of about 10^−5.
* **Standard errors** in finding 2 come from a parametric bootstrap that redraws the G(N) as independent binomials. The sizes are right; the last digit of a standard error is not.
* **The step cap.** That every over-long pointer run is a loop (finding 1) is an observation on 912 such runs from a handful of tapes, not a proof.
* **G beyond 300 on the main machine** was measured to N = 2000 with 10^7 tapes. Beyond 2000 I only bounded it; the world mass there is 1.3·10^−5.
* **The larger variant** was checked late and less deeply than the main run.
  * The exact comparison is of totals up to 7 commands, not tape by tape.
  * My Monte Carlo has 2·10^5 tapes against the author's 10^7. It confirms G(N) to about 2% and the common totals to a few percent, no better.
  * G(N) was measured to N = 1000. Where it levels off is not known (finding 11).
  * What the undecided runs are (finding 16) rests on 380 runs, half of which stayed undecided after 2.7·10^8 steps.
  * I did not compute standard errors for the derived numbers of this variant, and did not run its test in `test_machine.py`.
* **One read-only `git status`** was run by mistake while checking that I had changed nothing outside my folder. It changed nothing. No other git command was used.
* **My own program had one bug**, found and fixed before any comparison with the C program. The fast mode at first stopped taking snapshots when an infinite loop was detected, and so missed pointer runs for larger N. The from-scratch mode exposed it at 4 commands. After the fix the two modes agree. The later addition of step counting leaves all tallies unchanged for the same seed.
* **Files.** Compiled binaries were deleted. Large per-tape dumps were written to a scratch folder and not kept; `tape_by_tape.sh` regenerates them.
