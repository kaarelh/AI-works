# Verification record

The latest complete reviewed snapshot is the [independent integration review](independent-final-ten-source-review.md), with [exact source hashes](independent-final-ten-source-review-hashes.json). These hashes match the current sources. Earlier review files record narrower snapshots.

The paper has conventional mathematical proofs and independent AI-agent reviews. It has not been formalized in Lean.

The construction review checks the exact embedding entropy, including decoding shared children and the uncancelled `(E−V) log N` term. The final integration review also checks the leading-one all-data expectation theorem, resource substitutions, formula minimum, and growing-class interpretation. The Boolean refinement is reviewed for strict digital margins, the auxiliary cap argument, fresh-layer independence, and online conditioning.

The [build record](build-record.json) gives the current source and PDF hashes and the isolated build checks. Running `bash build.sh` writes a local log to `verification/build.log` and checks for unresolved references and overfull boxes.
