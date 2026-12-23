# Gradient descent, clean Jacobians and normalized maxout

These seven manuscripts give conventional mathematical proofs. The authors used independent AI-agent reviews of the arguments. The results have no Lean formalizations and no external peer review. The [build record](gradient-optimization-builds.json) gives PDF hashes, page counts and the results of rebuilding from the sources in isolated directories. The rebuilt texts matched the distributed PDFs. The bylines, metadata and first-page footnotes were checked.

## Scope of the results

| Manuscript | What was checked and where the result stops |
| --- | --- |
| [Deep Gaussian tanh](../../gd-circuit-growth/deep-gaussian-gd/) | The kernel comparison, concentration under adaptive changes of derivative entries, training trajectory, cyclic compression and restrictions to small sets of neurons. The feature margin is a property of the target on its support. The online violation bound is independent of depth. The sufficient width is polynomial in depth. |
| [Parity](../../gd-circuit-growth/tanh-parity-anchors/) | The Gaussian correlation estimate, bias normalization, rare-example gradient, saturation through subsequent updates, and the two families of Hamming profiles. The guarantee uses a mixture training law and a large constant step in mean-field units. Test inputs may be uniform. |
| [Bent functions](../../gd-circuit-growth/bent-functions/) | The flat spectrum identity, hidden sign recovery, the Taylor expansion near a zero of the second derivative of the gate derivative, threshold probabilities, and the readout projection bound. The exponential comparison is with the initial linearization at bounded displacement and nonvanishing margins. |
| [Sequential features](../../gd-circuit-growth/sequential-features/) | The usable correlation at each stage, suppression of later gates, uniformity over widths, accuracy increments and initial Taylor predictor. Training uses final labels alone. The architecture specifies the multiplication rule and the order of the input blocks. |
| [Transfer between widths](../../gd-circuit-growth/width-transfer/) | The small-width update, label independence up to bounded order, comparison through interpolation, and the separate repeatability criterion. The negative result keeps a prescribed step schedule in fixed coordinates. It covers any predetermined iteration. A data-dependent choice among many iterates requires a separate argument. The positive result uses mean-field hinge descent. |
| [Clean Jacobians](../works-in-progress/clean-gradients/) | The finite-error induction, the saturated broadcaster, the Gaussian mass of a fit and the use of the intermediate training threshold in the [training margin paper](../works-in-progress/training-stability/). Numerical measurements concern three trained models at width 64. They provide little evidence for transmission between sparse groups in much wider models. |
| [Normalized maxout](../works-in-progress/spread-maxout/) | Compression by shared neuron lists and signed edges, the two-sample argument, and the prior mass and posterior tail. Effective weights are dependent within a layer. The learner has a different architecture and prior from the independent Gaussian tanh learner. |

## Reproduction

Run `bash build.sh` in any of the paper folders. The three finite checks below were rerun and matched their recorded output. Each script runs with `python3 verification/check.py` from the indicated folder.

- [Parity](../../gd-circuit-growth/tanh-parity-anchors/verification/check.txt) checks the encoded geometry, thresholds and finite Fourier identities.
- [Sequential features](../../gd-circuit-growth/sequential-features/verification/check.txt) checks directional derivatives, majority moments and small full-cube training examples.
- [Maxout](../works-in-progress/spread-maxout/verification/check.txt) checks circuit realizations, selected corners of the Gaussian boxes and finite code inequalities.

The [clean-gradient script](../works-in-progress/clean-gradients/experiment/measure.py) recomputes [numerical upper estimates](../works-in-progress/clean-gradients/experiment/results.json) in float64 on the stored digit classifiers. The estimates are separate from the earlier integer certificates for disturbances.
