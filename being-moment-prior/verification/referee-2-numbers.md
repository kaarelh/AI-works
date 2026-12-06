# Referee 2: numbers and code

*Saved by the author from the referee's hand-back message, unedited. The referee could not write this file itself; its programs and their outputs are in [`numbers/`](numbers/).*

## Summary

The note and tables changed several times while I worked, so the report covers two versions: commit `9f766789` (three pointer modes) and the working copy as of 10:44 UTC (four modes; `note.md` saved 10:40:43, `results/tables.out` saved 10:39:59). Later edits are not covered.

**Counts by severity**

| version | ERROR | MISREPORT | MINOR |
|---|---|---|---|
| working copy at hand-back | 1 | 2 | 10 |
| commit `9f766789` | 0 | 1 (four cells) | 11 |

One further ERROR in the 10:28 output (Table D's "bits at most" column) was fixed by the author at 10:39; I checked the fix.

**Most important findings**

- **The tables reproduce.** My independent implementation agrees with every printed number of the committed `tables.out` (377) and with every number of the four-mode output (382), apart from one last digit (next but one bullet). I found no off-by-one or block-boundary bug.
- **Cells rounded twice in the note's posterior table (Section 8).** Working copy: omega prior, N < 10n, pen = 1 reads 0.867 and should be 0.866; delta prior, N < 1000n, pen = 10 reads 0.225 and should be 0.224. The committed version has four such cells.
- **The new fourth mode's sum is cut at 2^6000, and that is not negligible for the omega prior.** One printed digit is wrong (0.6544 should be 0.6543), and the table's own diagnostic line understates the tail (3.1·10^−5 against 4.0·10^−5). No number quoted in the note changes.
- **"That saving, less the extra price of the mode, is the whole shift" is no longer true with four modes.** The table directly above it gives 10.6 bits (omega) and 8.3 bits (delta), against 10 and 8 from the sentence.
- **Latent bug in `codes.harmonic`:** it loses precision on ranges that are short relative to their start. No table is affected.

## What was refereed

- **Committed version:** commit `9f766789` (`note.md`, `code/`, `results/`). Section 8 uses the three-mode pointer language.
- **Working copy at hand-back (10:44 UTC):**

  | file | saved (UTC) | sha256 starts |
  |---|---|---|
  | `note.md` | 10:40:43 | `58c920d1` |
  | `results/tables.out` | 10:39:59 | `b99915aa` |
  | `results/tables.json` | 10:39:59 | `5445d296` |
  | `code/tables.py` | 10:39:12 | `9b159ad6` |
  | `code/codes.py` | 10:26:53 | `f2978afe` |

  Section 8 now uses four modes; the fourth writes the number of doublings from the rank to the end.
- Section 9 and item 7 of "Answers in brief" were skipped, as instructed.

Severity scale:
- **ERROR:** the code produces a number that is wrong at the digits shown, or a column does not hold what its label says.
- **MISREPORT:** the note states something its own table contradicts.
- **MINOR:** loose wording, a range that does not cover its values, a latent bug with no effect on a printed number, or documentation.

## Verdict

The numbers are sound. My implementation shares no code with `codes.py`: it builds the code words explicitly, sums with `fractions.Fraction`, and uses direct summation where that was asked. The remaining problems are rounding in the note's posterior table, one sentence the four-mode table contradicts, a truncation that matters only in the new fourth mode, and wording.

## Findings

**1. MISREPORT. Section 8, posterior table (Table E): cells rounded twice.**
The note rounds to three places from the four-place figures of `tables.out`, which end in 5 but lie below the half.

| version | cell | note | exact | should be |
|---|---|---|---|---|
| working copy | omega prior, N < 10n, pen = 1 | 0.867 | 0.866468 | 0.866 |
| working copy | delta prior, N < 1000n, pen = 10 | 0.225 | 0.224493 | 0.224 |
| commit | omega prior, N < n + 1000, pen = 1 | 0.536 | 0.535475 | 0.535 |
| commit | omega prior, N < 1000n, pen = 10 | 0.047 | 0.046473 | 0.046 |
| commit | delta prior, N < 1000n, pen = 1 | 0.972 | 0.971462 | 0.971 |
| commit | delta prior, N < 1000n, pen = 10 | 0.215 | 0.214485 | 0.214 |

Fix: round from `tables.json`, or print five decimals in `tables.out`.

**2. MISREPORT. Section 8, first bullet under the Doomsday-ratio table (working copy).**
"A pointer that knows N = 2n saves … 11 in the omega code, 9 in the delta code. That saving, less the extra price of the mode, is the whole shift."
- At pen = 1 that gives 10 and 8 bits. The table's limit column gives 1537.5 = 10.59 bits (omega) and 321.5 = 8.33 bits (delta).
- The sentence was right for three modes (1025.5 = 10.00 bits; 257.5 = 8.01 bits).
- The fourth mode adds its own saving at N = 2n: 10 bits in omega, 7 in delta.
- Fix: say the limit is 1 + 2^(−pen)·(2^11 + 2^10 + 1) for omega and 1 + 2^(−pen)·(2^9 + 2^7 + 1) for delta, or call the uniform saving "most of the shift".

**3. ERROR, small. `code/tables.py`, Table E (working copy): the fourth mode's sum is cut at N = 2^6000.**
- Neglected tail, relative to the sum: 4.0·10^−5 (omega prior), 8.7·10^−7 (delta prior).
- The diagnostic line in `tables.out` reports 3.1·10^−5 and 8.1·10^−7, because it only goes to 2^20000. I reproduce those two figures.
- Largest change in any posterior probability: 9.2·10^−6 (omega), 1.9·10^−7 (delta).
- One printed digit is wrong: omega prior, N < 2^1000, pen = 5 prints 0.6544 (0.654351 with the cut); summed over all N it is 0.654347, so 0.6543.
- Fix: sum this mode over whole doublings with the closed-form block masses, as `logback_total` in my `recompute_v2.py` does.
- For the uniform and backward modes the same cut is harmless (relative error below 2^−5900). The forward mode uses the exact tail.

**4. ERROR, fixed during the review. Table D, last column.**
- The 10:28 output printed log2 of the N₂ = 10^80 column as "bits at most". With four modes the ratio is still rising there.
- Printed against true supremum: omega pen = 1, 10.26 against 10.59 bits; delta pen = 1, 8.24 against 8.33; omega pen = 5, 6.58 against 6.60.
- The 10:39 version prints the limit σ(n | N₁)/(a·w(n)). All 16 limits and their logarithms agree with mine.

**5. MINOR. Section 8 (working copy): "For the first eight or so doublings above the rank the uniform mode is the cheapest."**
- The doublings mode is already cheaper at d = 5 in delta (41 against 42 bits) and at d = 6 in omega (42 against 43). "Five or so" fits.
- The other figures in that bullet are right: 43 to 44 against 45 at d = 8; 46 to 48 against 73 at d = 36.
- "Cheaper than counting until d is about 64": strictly cheaper up to d = 62, equal for 63 ≤ d ≤ 126; n·2^64 = 2.2·10^30.

**6. MINOR. Section 8 (working copy): "At N₂ = 10^40 it is about 10^3 where SSA has 4·10^28."**
True for omega at pen = 1 (1025). Delta at pen = 1 gives 214.

**7. MINOR. "Answers in brief" item 3: "5 to 8 per cent" (both versions).**
The values are 5.52% (omega) and 7.66% (delta). Write "6 to 8" or "5.5 to 7.7".

**8. MINOR. Section 8 and README: ten extra bits called "a small shift" (both versions).**
- Working copy: P(N < 2n) is 0.026 against 0.0021 with no such modes (omega, 12.6 times), and 0.064 against 0.017 (delta, 3.7 times).
- Committed version: 0.0228 and 0.0583, odds up 11.1 and 3.6 times.
- Small in absolute terms, not as a factor. The brief now quotes both numbers, which is enough; Section 8 could do the same.

**9. MINOR. Section 8: the gamma sentence (both versions).**
"… makes late ranks even rarer than SSA's 1/N per being would in the aggregate." The gamma share of the last half times N is 1.02 to 1.12 at the six N of the table, so the whole last half carries slightly more than 1/N. Suggested: "gives the whole last half about 1/N, what SSA gives one being".

**10. MINOR. Section 8, code table, "weight of n" column (both versions).**
- Gamma: the table says "about 1/(2n²)", the text below says "about 1/n²". Exactly, 1/(2n²) ≤ w < 2/n², and w = 1.45/n² at n = 1.17·10^11.
- Delta: w·n·log² n ranges over 0.38 to 3.97 (1.12 at n).
- Omega: w times the product n·log n·log log n⋯ ranges over 0.031 to 1.0 (0.118 at n). So "about" hides a factor of up to 30.

**11. MINOR, latent bug. `codes.harmonic` (both versions).**
- For ranges of 2000 or more terms it returns `math.log(2*b+1) - math.log(2*a-1) - corr`, which cancels when the range is short relative to its start.
- Relative error: 4·10^−8 for n … n + 2000 at n = 1.17·10^11; 4·10^−5 at 10^15; wrong sign at 10^20.
- No table uses such a range. On the blocks the tables do use, the worst error is 8.5·10^−14, and the SSA columns agree with my 70-digit sums to 1.3·10^−15.
- Fix: `math.log1p(2*(b-a+1)/(2*a-1)) - corr`, plus a test such as `harmonic(10**15, 10**15 + 5000)`.

**12. MINOR. "The sums below are exact rational arithmetic" (note, Section 8; README "(rational arithmetic)").**
The SSA columns use floating-point harmonic sums, and three of the four closed modes are cut at 2^6000. Say so in one clause.

**13. MINOR. `code/tables.py`, small points.**
- Table F, "SSA unconditional", is summed over 600 generations. For ε = 1/36 the JSON value is 0.52188725 against 0.52188728; the printed 0.5219 is unaffected.
- The committed script took 43 s of CPU here; the README says "about ten seconds". The cut sums are recomputed for every row.
- Table G is printed before Table F.

**14. MINOR. Texts not yet brought in line with the four-mode revision.**
- README brief (saved 10:06): "one bit dearer than counting gives a posterior more doom-laden than SSA's", without "near the rank" and without the new numbers.
- `note.md` line 687 ("The price ratio"): "a posterior more doom-laden than SSA's", also unqualified. At pen = 1 the closed posterior is above SSA's only for N < 2n (0.669 and 0.694 against 0.500). It is below at N < 10n (0.866 and 0.872 against 0.903) and at N < 1000n (0.927 and 0.952 against 0.999).

**15. MINOR, committed version only; already gone from the working copy.**
- "29% on being the very last being": 29.30% (omega) and 29.82% (delta), so "29 to 30%". "54% on at most 1000 more" was right (53.55% both).
- "More doom-laden than SSA's", unqualified in the brief and Section 8. The working copy now says "near the rank".
- Section 7, "SSA's answer is about (1 + ε)/2 at every g". At g = 0 it is 0.635, 0.666, 0.824 for ε = 1/36, 1/10, 1/2; at g = 3 it is 0.525, 0.560, 0.757. The working copy says "tends to".

## Agreement by table

Each cell gives numbers compared / mismatches.

| table | committed `tables.out` | note at the commit | four-mode output | note, working copy |
|---|---|---|---|---|
| A (lengths, weights) | 19 / 0 | 6 / 0 | text identical | unchanged |
| B (how early) | 90 / 0 | 42 / 0 | text identical | unchanged |
| C (given rank ≥ n₀) | 72 / 0 | 28 / 0 | text identical | unchanged |
| D (Doomsday ratio) | 46 / 0 | 39 / 0 | 192 / 0 | 56 / 0 |
| E (posterior on N) | 110 / 0 | 55 / 4 | 178 / 1 last digit (finding 3) | 84 / 2 |
| F (doubling world) | 18 / 0 | 12 / 0 | 12 new / 0 | 9 new / 0 |
| G | 6 / 0 | none quoted | text identical | none quoted |
| H (fraction r) | 16 / 0 | 20 / 0 | text identical | unchanged |

- The JSON files agree as well: 376 numbers at the commit, 348 in the four-mode file.
- The complete side-by-side tables are `compare_rows.md` (386 rows: mine, `tables.out`, note, for the commit) and `compare_v2_rows.md` (350 rows, four-mode output). `check_current.out` holds the last-pass checks.
- Table B at N = 10^3 and 10^6 was summed directly over every rank and asserted equal to the block sums; N = 10^11 and above use block sums.
- Tables C, D, E, F, G, H were recomputed in full, more than the minimum asked.

## The SSA formula of Section 7

- The world that ends after generation G has probability ε(1 − ε)^G and 2^(G+1) − 1 beings.
- The joint weight of "generation g, world G" is ε(1 − ε)^G·2^g/(2^(G+1) − 1).
- Conditioning on g gives the note's formula, with limit (1 + ε)/2.
- At g = 10 the excess over the limit is 8.1·10^−5, 7.8·10^−5 and 5.2·10^−5 for ε = 1/36, 1/10, 1/2.
- Monte Carlo for ε = 1/2 (10^6 worlds): 0.8031 unconditional against 0.8033 exact.

## Stand-alone claims

| claim | result |
|---|---|
| code lengths 73 / 47 / 49 for n, 11 / 10 / 12 for k = 36 | correct, from explicit code words |
| "95 bits for 10^40 against 2·10^11" | log2 = 95.34 (95.11 with 2·1.17·10^11) |
| Section 6.3, rank of order 2^(2^82); 96 bits at k = 2^83 (delta), 2^82 (omega) | correct: the length is 96 there and 95 just below. The first draft's 2^(2^80) gives only 92.6 bits by the formula (delta 93, omega 94). |
| Section 6.4, "11 bits dearer gives a factor of about 2, its excess over 1 halves with each bit" | three modes, omega: 2.0005, 1.5002, 1.2501 at pen = 11, 12, 13. Four modes: 2.5005, 1.7502, 1.3751. Delta: 1.25 and 1.31 at pen = 11. |
| Section 6.4, "the codes write 96 in 11 to 13 bits" | 13 (gamma), 11 (delta), 13 (omega); log2 10^29 = 96.3 |
| Section 10.4, "0.8% … omega, 2.1% delta" | 0.778% and 2.099% |
| "first millionth … 97 to 99.5 per cent" | 96.82% (delta), 99.54% (omega) |
| brief 3, last half 1.3·10^−4 to 5·10^−4; SSA 10^−29 | 1.296·10^−4, 5.027·10^−4; 1.07·10^−29 |
| brief 4 (working copy), 0.67 to 0.69; 0.03 to 0.06 against 0.002 to 0.017; none at twenty | 0.669, 0.694; 0.026, 0.064; 0.0021, 0.0172; at pen = 20, 0.00213 and 0.01720 |
| brief 6 and Section 7 table (working copy) | 0.547, 0.178, 0.028; 0.593, 0.383, 0.101; 0.791, 0.743, 0.501: all correctly rounded |
| Section 8 prose (working copy): 22 to 23%, 41 to 42%, 67 to 69%, 5% and 2% on N ≥ n², mode shares | all correct. SSA leaves 4.3·10^−12 and 2.2·10^−12 on N ≥ n². |
| "93% on N > n² … 50%"; prior mass 0.03 to 0.06 | 93.26%, 50.41%; 0.0285, 0.0580 |
| completeness of the three codes | Kraft sum is exactly 1 for each (closed-form identities for gamma and delta; self-similarity for omega) |

The omega tail is very slow: 3.8% of its mass lies beyond 2^6000 and 1/32 beyond 2^65536. This is why the forward mode must use the exact tail, which it does.

## Code review

- **Block sums:** no off-by-one or boundary error in `blocks`, `mass`, `quantile_rank`, `uniform_sum`, `backward_sum`, `logback_sum`. A differential test against my functions passes on random and edge ranges (`crosscheck_author.out`).
- **Cuts:** the SSA cut at 2^1200 is negligible. The 2^6000 cut is negligible for the uniform and backward modes, not for the fourth mode (finding 3).
- **Floats:** `harmonic` is finding 11. Float underflow near doubling 1054 in the SSA sum is harmless.
- **Author's tests:** 9 passed on the committed code; 10 passed on the working-copy code (the new test was run, not reviewed).
- **Regeneration:** `python3 tables.py` on the committed code rewrote `tables.out` and `tables.json` byte for byte. `git diff` now shows them as modified only because the author regenerated them afterwards.
- **Four-mode `tables.py`:** not rerun. I compared its output file with my own numbers instead.

## Not checked

- Section 9, item 7 of the brief, and `bfworld.c`, `bfref.py`, `machine.py`, `figure.py`, `test_machine.py`.
- The proofs, and whether these codes or pointer languages are the right stand-ins.
- Any edit to `note.md` after 10:40:43 UTC or to the code and results after 10:39:59 UTC.
- The README beyond the lines cited; the references; the 117 billion figure.

## Resources

- My scripts take about 22 s of CPU in total, each well under a minute.
- A first version of `standalone.py` overran: about two minutes on one core before I killed it and rewrote it.
- The author's `tables.py` was run once (43 s).
- I edited nothing under `code/` or `results/`, nor `note.md`.

## Files

All in [`numbers/`](numbers/):

- `elias.py`, `elias.out`: my codes, block sums and self-tests
- `recompute_helpers.py`: 70-digit harmonic sums
- `recompute.py`, `recompute.out`, `mine.json`: Tables A to H, three modes
- `compare.py`, `compare.out`, `compare_rows.md`: comparison with commit `9f766789`
- `standalone.py`, `standalone.out`: stand-alone claims
- `crosscheck_author.py`, `crosscheck_author.out`: differential test of `codes.py`
- `recompute_v2.py`, `recompute_v2.out`, `mine_v2.json`: Tables D, E, F, four modes
- `compare_v2.py`, `compare_v2.out`, `compare_v2_rows.md`: comparison with the 10:28 output
- `tables.out.workingcopy`, `tables.json.workingcopy`: my snapshot of that output
- `check_current.py`, `check_current.out`: the 10:39 output and the revised note
