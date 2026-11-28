# Second reproduction report

Role: reproduction. Date of the runs: 2026-11-28. Machine: Linux, 4 cores, 15 GB of memory, Python 3.13.18, numpy 2.5.3, scipy 1.18.1, mpmath 1.4.1; sympy is not installed (none of the scripts below needs it).

This report covers the scripts written after the re-run recorded in `verification/reproduction.md` (16 November), the three toy computations of Section 11, and the numbers of Section 11 of the note.

## Method

* **Which scripts.** I ran `git diff --name-status e0546722 -- principled-imitation/proofs/code principled-imitation/verification/code principled-imitation/code` from `/home/user/AI-works`. It lists 18 new scripts and 1 changed script (`shift-abstain_batch_rule.py`) in `proofs/code/`, 12 new scripts in `verification/code/`, and nothing in `code/`. I then compared the 152 scripts now in `proofs/code/` with the 125 that the earlier report lists. 27 are missing from that list: the 19 just named, and the 8 files `*_editor_second.py`. These 8 were added in commit 28a796c8 on 16 November, and four of them were changed in e0546722, but the earlier report did not run them. So 39 scripts were in scope, and all 39 were run.
* **What was not in scope.** The earlier report never covered `verification/code/`. The 92 scripts there that existed at e0546722 were not run, because they were not written after the re-run. Three more scripts, `verification/code/final-*.py`, appeared in the working tree as untracked files while my runs were going (written 14:06–14:07 today). They were not in my copy, so they are not among the 39. I ran them anyway as a supplement (see the end of part 1).
* **How.** At 14:01 I copied the whole project folder to a scratch directory (`.../scratchpad/rep2/pi`). At that moment the working tree of the project was clean and HEAD was 179ad6ae. One commit came later (b5a93b60). It changes only `verification/README.md`. After the runs I checked that every one of the 42 scripts in the repository is still byte-identical to my scratch copy.
* **Running.** Each script was run unchanged from the root of the scratch copy, as `python3 <folder>/<script>.py` with no argument. The exceptions are the toy scripts, which were run with the arguments the task names. Each run used `timeout 600`, `ulimit -v 4194304` (4 GB of virtual memory), `PYTHONDONTWRITEBYTECODE=1` and one BLAS/OpenMP thread. At most two scripts ran at a time (`xargs -P 2`).
* **Comparing.** Standard output went to a file of its own, and I compared it byte for byte (`cmp`, then `diff` where it differed) with the saved `.out` file in the repository.
* **Scripts that write their own output.** Four scripts also write their own `.out` file, next to the script, through `open(__file__.replace(".py", ".out"))`: `rehearsal-core_editor_second`, `rehearsal-core_editor_second_reader`, `rehearsal-core_referee_round` and `verification/code/rehearsal-core_referee_round_check`. In my runs they wrote into the scratch copy. Each of those freshly written files (dated 14:07–14:09 today) is also byte-identical to the saved file in the repository.
* **What I did not change.** No script and no saved output was edited. `note.md` was not touched.

## 1. One line per script

Times are wall-clock seconds, with two scripts sharing the machine.

| script | time (s) | result |
|---|---|---|
| `code/toy.py 60` | 216 | identical to `results/toy.out` |
| `code/toy_stakes.py 40` | 112 | identical to `results/toy_stakes.out` |
| `code/toy_property.py` | 28 | identical to `results/toy_property.out` |
| `proofs/code/assumptions_editor_referee.py` | 1 | identical |
| `proofs/code/assumptions_editor_second.py` | 35 | identical |
| `proofs/code/assumptions_editor_second_reader.py` | 3 | identical |
| `proofs/code/hellinger-runs_editor_second.py` | 33 | identical |
| `proofs/code/hellinger-runs_editor_second_reader.py` | 3 | identical |
| `proofs/code/hellinger-runs_referee_round.py` | 35 | identical (it prints its run time to standard error only, which is not part of the saved file) |
| `proofs/code/lower-bounds_editor_second.py` | 45 | identical |
| `proofs/code/lower-bounds_editor_second_reader.py` | 1 | identical (run time printed to standard error only) |
| `proofs/code/lower-bounds_referee_round.py` | 22 | identical (run time printed to standard error only) |
| `proofs/code/one-mind_editor_second.py` | 77 | identical |
| `proofs/code/one-mind_editor_second_reader.py` | 0 | identical |
| `proofs/code/one-mind_referee_round.py` | 1 | identical |
| `proofs/code/property-batch_editor_second.py` | 1 | identical |
| `proofs/code/property-batch_editor_second_reader.py` | 0 | identical |
| `proofs/code/property-batch_referee_round.py` | 20 | identical |
| `proofs/code/property-online_editor_referee.py` | 51 | identical |
| `proofs/code/property-online_editor_second.py` | 18 | identical |
| `proofs/code/property-online_editor_second_reader.py` | 29 | identical |
| `proofs/code/rehearsal-core_editor_second.py` | 14 | identical (both the printed output and the file the script writes) |
| `proofs/code/rehearsal-core_editor_second_reader.py` | 6 | identical (both the printed output and the file the script writes) |
| `proofs/code/rehearsal-core_referee_round.py` | 10 | identical (both the printed output and the file the script writes) |
| `proofs/code/shift-abstain_ab6_editor.py` | 46 | identical (it prints the time of each part to standard error only) |
| `proofs/code/shift-abstain_batch_rule.py` | 49 | identical |
| `proofs/code/shift-abstain_batch_runs.py` | 59 | identical |
| `proofs/code/shift-abstain_editor_second.py` | 3 | identical |
| `proofs/code/shift-abstain_editor_second_reader.py` | 3 | identical |
| `proofs/code/shift-abstain_referee_round.py` | 15 | identical |
| `verification/code/assumptions_referee_round_check.py` | 2 | identical |
| `verification/code/hellinger-runs_referee_round_check.py` | 8 | identical (run time printed to standard error only) |
| `verification/code/lower-bounds_referee_round_check.py` | 8 | identical |
| `verification/code/one-mind_referee_round_check.py` | 2 | identical |
| `verification/code/property-batch_referee_round_check.py` | 13 | identical |
| `verification/code/property-online_referee_round_check.py` | 3 | identical |
| `verification/code/rehearsal-core_referee_round_check.py` | 3 | identical (both the printed output and the file the script writes) |
| `verification/code/shift-abstain_ab5_attack.py` | 32 | identical |
| `verification/code/shift-abstain_ab5_check.py` | 185 | identical |
| `verification/code/shift-abstain_ab6_attack.py` | 68 | differs only in run times: 8 of its 84 lines are elapsed-time markers `[Ns]` (lines 3, 11, 24, 32, 36, 41, 73, 84). They read 32, 61, 62, 65, 66, 67, 68, 68 s here and 31, 58, 59, 61, 63, 63, 64, 64 s in the saved file. Every other line is identical |
| `verification/code/shift-abstain_ab6_check.py` | 18 | identical |
| `verification/code/shift-abstain_referee_round_check.py` | 2 | identical |

Summary:
* All 39 scripts in scope ran to completion with exit status 0, within the limits; none failed and none was over the limit.
* 38 give byte-identical standard output.
* `verification/code/shift-abstain_ab6_attack.py` differs only in its printed run times.
* The three toy computations are byte-identical to `results/*.out`.

**Supplement (outside the scope above).** These are the three untracked scripts that appeared during my runs. I copied the project again and ran each under the same limits. All three give output identical to their saved `.out` files:
* `verification/code/final-section0_checks.py`: no argument, 0.1 s.
* `verification/code/final-consistency_checks.py`: no argument, 0.5 s. With `TMPDIR` set to scratch, it assembles the note itself.
* `verification/code/final-section0_references.py <scratch note.md> references.md`: 0.1 s. The arguments are the ones its usage line names.

These files may still be being worked on by whoever wrote them, so this is a snapshot of 28 November, about 14:15.

## 2. Section 11 of the note against the outputs

**Assembling the note.** I copied `research/sections` and `research/orchestration` to a scratch directory and ran `python3 research/orchestration/assemble.py` there. It wrote a `note.md` of 267,697 characters, byte-identical to the project's `note.md`. Section 11 is lines 1006–1026 of that file.

**What the numbers are compared against.** The re-run outputs, which are identical to the saved ones. Where a number is not printed by any script, I say what I used instead.

| note, Section 11 | output or source | agrees |
|---|---|---|
| f(a, b) = (a + b) mod 32; task numbers below 4 | `toy.out` line 1 "32x32 inputs"; `toy.py` has `M = 32`, `SMALL = 4` | yes |
| L = 2^h − 1 | `toy.out`: L = 3, 15, 63 at depth 2, 4, 6 | yes |
| 1117 functions | `toy.out` line 1 | yes |
| f, two simpler functions ("a + b if both below 4, else 0", saturating at 31), 90 guards, 1024 patches | not printed. I imported `toy.py` unchanged and counted the names of its class: 1 f, "small only: a+b if a,b < 4, else 0", "saturating: min(a+b, M-1)", 90 guards, 1024 patches | yes |
| K = 3.78 bits | `toy.out` line 1 (3.7781 when recomputed from the imported module) | yes |
| posterior after 100 and after 10,000 questions: 0.59, 0.30, 0.07 | `toy.out`, naive block, both n | yes |
| unfaithful call in 35%, 98%, 100% of runs at depth 2, 4, 6 | 0.347, 0.981, 1.000 at n = 10000 | yes (rounded) |
| 60 repetitions | "trials per cell: 60" | yes |
| table: summed unfaithful calls 2.3, 21.7, 91.8 over 6400 rounds | 2.28, 21.70, 91.78 at n = 6400 | yes |
| table: bounds L·K ln 2 = 7.9, 39.3, 165.0 | 7.9, 39.3, 165.0 | yes |
| table: fraction of runs with an unfaithful call 0.0004, 0.0025, 0.0043 | average over rounds of Pr[run unfaithful], n = 6400: 0.0004, 0.0025, 0.0043 | yes |
| one posterior draw: 1.6, 15.4, 22.3 | one-mind block, sum of Pr[run unfaithful] at n = 6400: 1.57, 15.37, 22.30 | yes |
| R4 bounds 11.8, 73.7, 325 | 11.8, 73.7, 324.8 | yes (325 is 324.8 rounded) |
| heaviest consistent function: 3.3, 21.1, 27.2 | map block, sum of Pr[run unfaithful] at n = 6400: 3.28, 21.07, 27.20 | yes |
| R6(a) bounds 6, 30, 126; two functions rank before f | "3 x 2 = 6", "15 x 2 = 30", "63 x 2 = 126". From the imported module: exactly 2 functions have a larger prior weight than f | yes |
| high stakes after 6400 questions: 0.11%, 1.2%, 11.9% for L = 16, 256, 4096 | `toy_stakes.out` chain column, n = 6400: 0.0011, 0.0117, 0.1187 | yes |
| low stakes: 0.11%, 0.03%, 0.03% | survey column, n = 6400: 0.0011, 0.0003, 0.0003 | yes |
| 5% tolerated | "THETA = 0.05" | yes |
| for L = 16 the second system is the first | the chain and survey columns are equal at L = 16 for every n; 0.05 · 16 = 0.8 < 1 | yes |
| bound K ln 2/(θn) = 0.82% | 0.0082 at n = 6400 | yes |
| certificate: frozen after 400 questions, L = 256, 1000 validation questions, 160 repetitions, no disagreement in 140 | row n = 400, m = 1000: fraction 0.875 and "0/140"; 140/0.875 = 160 | yes |
| ln(20)/1000 = 0.003 at confidence 95% | 0.00300; ln 20 = ln(1/0.05) | yes |
| true rate 0.00014 on average, never above the bound | 0.00014; 0/140 | yes |
| property toy: mod 8, depth 3, 805 tests | `toy_property.out` line 1: 805 tests, 8x8 questions, depth 3 (L = 7). 805 = 23 base tests × 35 conditions in `build_tests()` | yes |
| tests such as "y − a − b = c", "y = c", "y is even" | names `y-a-b=c`, `y=c`, `y even` in `build_tests()` | yes |
| deterministic human: audited answers exact sums in every round of the second half | `toy_property.out`: 1.0000 at n = 1000, 8000, 64000. At n = 64000, four decimals cannot tell 1 from 1 − 1/32000. So I re-ran the experiment through a driver that imports `toy_property.py` unchanged and repeats its main block with the same seed and the same order of draws. The audited answers that were not exact sums in the second half number 0 of 500, 0 of 4000 and 0 of 32000. The driver's rates for the noisy human (0.892000, 0.910750, 0.899469) match the printed 0.8920, 0.9107, 0.8995, which confirms the replay is the same run | yes |
| noisy human adds 1 with probability 0.1 | "plus 1 with probability 0.1" | yes |
| exact sums at rate 0.90, the human's rate | 0.8995 at n = 64000; human 0.9000 | yes |
| max \|S_n(B)\|/n = 0.0003 after 64,000 rounds; bound 0.024 | noisy human, n = 64000: 0.0003 and 0.0241 | yes |
| root exact in 62% against 48% for the human system | 0.6197; human system 0.4773 | yes |
| 57% under Rule NH after 8000 rounds (`proofs/code/property-online_rehearsal.out`) | "n = 8000, rule NH ... root exact, deployed: 0.5710" in the saved file. That script has not changed since e0546722, and the 16 November report reproduced it; I did not re-run it | yes |

Every number of Section 11 agrees with the outputs.

## 3. What was not checked

* I did not check whether the scripts compute what the proofs say they compute, and I did not check the proofs. This report establishes only that the saved outputs reproduce, and that the numbers of Section 11 match the toy outputs.
* I did not re-run the 92 older scripts of `verification/code/`, which existed before 16 November and which neither report ran. I did not re-run the 125 scripts of `proofs/code/` that the 16 November report already covers.
* I did not re-run `proofs/code/property-online_rehearsal.py`, the source of the 57% in Section 11. I compared only against its saved output.
* I did not compare numbers of the note outside Section 11 against the new outputs.
* I used no literature and made no web queries.
