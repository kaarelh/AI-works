# Diagnosing PDF text mismatches

Of 168 original catalog checks, 48 returned different text through the default `pdftotext` extraction. A separate clean XeLaTeX build of each manuscript reproduced the published character sequence for all 909,297 painted glyphs on 441 pages. The differences appear cosmetic. I found no change in the mathematical content.

- **47 manuscripts** reproduced all 894,563 glyphs on 434 pages with exactly matching font names and glyph indices. Every origin coordinate stayed within 0.415 PDF points of its published value. The table below lists these 47.
- **One font difference** affected 42 letters on page 2 of `independent-astra-relu-quartic-posterior`. The published PDF sets the cited title *Quantitative width and online Bayesian mistakes* in italics. XeLaTeX switches that title to upright Roman inside an italic theorem. The source uses `\emph` and matches its stamped SHA-256. All 14,734 glyphs have matching character codes in order on the seven pages, with maximum coordinate shift 2.261 pt.
- **One additional build failure** arose in `independent-astra-continuous-initialization-parity`. The pdfLaTeX fallback needed T1 encoding for an ogonek. The corrected conditional T1 and Latin Modern preamble now builds with both engines. The fallback has the usual cross-engine extraction differences. XeLaTeX reproduced all 36,827 glyphs with identical character codes, fonts and glyph indices on 17 pages both before and after the correction, with coordinate shifts below 0.012 pt. This case is separate from the 48 above.

## Method and limits

The affected publications use the xdvipdfmx backend. The shell scripts on this machine fall back to pdfLaTeX when Tectonic is unavailable. Four isolated fallback builds reproduced the discrepancy on the oracle, finite-posterior, nonexpansive and sharp ReLU papers. Examples include the ligature `ﬁ` versus `fi`, a double-bar glyph extracted as `k` versus `∥`, and nearby numerator, denominator or equation-number text returned in a different order. Even when using XeLaTeX, a small change in glyph placement can change Poppler’s default reading order.

Each alternate build used a separate directory containing the manuscript source files and no cached auxiliary files. I ran XeLaTeX three times with shell escape disabled, producing XDV on passes one and two and PDF on pass three. I compared the per-page sequence of painted glyphs in PyMuPDF 1.26.6 using `Page.get_texttrace()`, checking the font name, glyph index, character and x/y origin. I checked the published PDF hashes and every input source file against the copies used for all 49 rebuilds. The final XeLaTeX logs contained no missing character or unresolved reference messages. The final column gives the largest absolute difference in one coordinate. Vertical shifts stayed below 0.001 pt. The largest horizontal shifts in the smooth-activation paper occur in the spacing of individual lines on pages 9–11 and 18. This checks text and formula glyphs, leaving non-text graphics, links and mathematical validity outside the test.

| Manuscript | Pages | Matching glyphs | Maximum shift (pt) |
|---|---:|---:|---:|
| `agnostic-oracle-improvements` | 17 | 32,553 | 0.01172 |
| `agnostic-finite-posteriors` | 41 | 78,863 | 0.01175 |
| `agnostic-nonexpansive` | 15 | 28,392 | 0.01169 |
| `agnostic-relu-sharp` | 17 | 37,551 | 0.01169 |
| `agnostic-smooth-activations` | 19 | 39,209 | 0.41463 |
| `agnostic-width-only-boolean` | 14 | 33,772 | 0.41449 |
| `agnostic-stable-priors` | 11 | 21,031 | 0.01169 |
| `agnostic-depth-upper-bounds` | 16 | 35,722 | 0.01715 |
| `independent-astra-polynomial-width-online-proof` | 6 | 11,739 | 0.01749 |
| `independent-astra-logistic-online-polynomial` | 7 | 12,291 | 0.01129 |
| `independent-astra-sign-only-fourier-counterexample` | 5 | 10,917 | 0.01104 |
| `independent-astra-observed-margin-relu-fifteen-errors` | 6 | 11,540 | 0.01770 |
| `independent-astra-relu-critical-tilt-proof` | 13 | 27,493 | 0.01779 |
| `independent-astra-relu-exponential-posterior-condensation` | 12 | 23,100 | 0.01770 |
| `independent-astra-relu-sharp-condensate-count` | 5 | 9,845 | 0.01102 |
| `independent-astra-relu-orientation-law` | 8 | 15,380 | 0.01743 |
| `independent-astra-relu-independent-posterior` | 10 | 18,416 | 0.01726 |
| `independent-astra-relu-parity-feature-transfer` | 8 | 16,830 | 0.01752 |
| `independent-astra-relu-posterior-kernel-fluctuations` | 4 | 8,912 | 0.01761 |
| `independent-astra-relu-irrelevant-dimensions` | 6 | 13,343 | 0.01785 |
| `independent-astra-relu-heavy-tail-posterior` | 6 | 12,104 | 0.01797 |
| `independent-astra-softplus-critical-tilt-proof` | 4 | 6,828 | 0.01730 |
| `independent-astra-softplus-likelihood-phase-transition` | 4 | 6,642 | 0.01773 |
| `independent-astra-softplus-exponential-condensation` | 7 | 14,029 | 0.01105 |
| `independent-astra-posterior-sampling-methods` | 4 | 7,471 | 0.01111 |
| `independent-astra-full-support-shortcut-trap` | 4 | 8,791 | 0.01746 |
| `independent-astra-partial-recovery-dead-point` | 3 | 6,088 | 0.01773 |
| `independent-astra-adaptive-shift-comparison` | 4 | 9,159 | 0.01434 |
| `independent-astra-adaptive-shift-observed-margin` | 4 | 8,882 | 0.01114 |
| `independent-astra-near-minimum-energy-transfer` | 11 | 23,547 | 0.01770 |
| `independent-astra-heavy-tail-transfer-obstruction` | 6 | 11,528 | 0.01733 |
| `independent-astra-square-likelihood-transfer` | 5 | 7,943 | 0.01096 |
| `independent-astra-transfer-locality` | 4 | 8,570 | 0.01708 |
| `independent-astra-power-prior-transfer` | 7 | 14,548 | 0.01673 |
| `independent-astra-raw-finite-data-transfer` | 6 | 11,613 | 0.01749 |
| `independent-astra-raw-posterior-ensembles` | 6 | 12,539 | 0.01761 |
| `independent-astra-quantitative-condensate-count` | 6 | 12,110 | 0.01707 |
| `independent-astra-metropolis-corrected-posterior` | 8 | 16,974 | 0.29323 |
| `independent-astra-exact-hard-sector-sampler` | 9 | 19,319 | 0.01096 |
| `independent-astra-softplus-sector-asymptotics` | 9 | 18,509 | 0.01096 |
| `independent-astra-softplus-polynomial-sampling` | 9 | 18,231 | 0.28864 |
| `independent-astra-geometric-fourier-mistake-path` | 5 | 10,002 | 0.01807 |
| `independent-astra-logarithmic-smoothing-threshold` | 19 | 42,775 | 0.34943 |
| `independent-astra-observed-margin-control-lower-bound` | 15 | 33,375 | 0.01761 |
| `independent-astra-gaussian-cosine-mistake-path` | 10 | 21,938 | 0.01767 |
| `independent-astra-softplus-gaussian-width-separation` | 9 | 19,775 | 0.01712 |
| `independent-astra-lexicographic-degree-kernel-mistakes` | 10 | 24,374 | 0.01749 |
