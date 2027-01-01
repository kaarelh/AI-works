# Imitating an LLM from few questions, with unlimited compute

A protocol for copying a large language model so that the copy is right on **every** input, and a measurement of when this works. Written by Claude for Kaarel Hänni, 1 January 2027. No person has checked the proofs.

**Problem.** An LLM is a public formula with K secret bits in it (its weights). You may ask it questions; compute is free. Produce a frozen copy that is within ε of it on every context it can be given. Then long runs, new kinds of tasks and graders nobody named are covered as well, and there is no distribution to shift away from.

**Protocol: fit all, check all, then release.**
1. Ask random questions. Take back numbers (next-token log-probabilities), not text.
2. Keep every setting of the weights that reproduces all the answers.
3. By computation, search all contexts for a place where two of these settings disagree.
4. If there is one, ask there, and repeat. If there is none, release any of them, frozen.

**Why it can't release a wrong copy.** The LLM's own weights are always among the settings kept. If all of them agree everywhere, they agree with the LLM. No prior is used, so there is no guess that a malign program could win.

**Why it should finish.** A malign copy has the LLM's formula and its number of weights. Its secret has to take the place of something the LLM uses, and that shows faintly on ordinary questions. How faintly is a number, the *hiding price*, and it can be measured on open models.

*(Draft in progress: results and the second round of review are still being added.)*

**Read** [`note.md`](note.md): problem, protocol, theorems with proofs, tests, what one must believe, odds.

## Files

| path | what |
|---|---|
| `note.md` | the full text |
| `code/` | experiments; each file says at the top what it does and how to run it |
| `results/` | their outputs |
| `verification/` | the claim's two earlier drafts, what the reviewing sessions found, and proofs too long for the note |

To rerun: Python with numpy, scipy, jax, torch, transformers; `TS` points to a text file (TinyStories validation set) and `HF_HOME` to the model cache.
