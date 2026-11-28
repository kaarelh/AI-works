export const meta = {
  name: 'last-edits-check',
  description: 'Two independent checks of the edits made after the last cold reading of the imitation note: accuracy against the proof files, and consistency of the rebuilt note',
  phases: [
    { title: 'Check the last edits', detail: 'one reader for accuracy against the proofs, one for consistency and dangling references' },
  ],
}

const ROOT = '/home/user/AI-works/principled-imitation'
const SCRATCH = '/tmp/claude-0/-home-user-AI-works/45ab58da-204e-5042-9d88-71bbd9750f58/scratchpad'

const COMMON = [
  'You work in the repository at /home/user/AI-works, in the project folder principled-imitation/ (absolute path ' + ROOT + ').',
  'The project is a research note, note.md, written for a researcher who asked for a human-imitation protocol with a theorem. The note is GENERATED from the section sources in research/sections/ by research/orchestration/assemble.py; full proofs are in proofs/ (one file per part, each ending with a section "Checking"); the reports of all checks are in verification/. research/orchestration/apply-notes.md has the conventions for labels, letters and terms that hold for the whole note.',
  'Rules: git may be used to READ only (git diff, git show, git log); do not run git commands that change anything (no add, commit, push, checkout, stash, restore). Do not edit any file of the project except the one report file named below. Do not put the name of the researcher, the name of the repository or any text of the project into web queries. Scripts must finish within 10 minutes and use at most 4 GB; put scripts under ' + SCRATCH + '/lastcheck/ (create it). Write in plain words and full sentences; say exactly what you checked and what you did not.',
  'Background. A cold reader wrote the report verification/final-reader.md with findings FR1 to FR15, each with exact replacement text; some replacements are marked (*) by that reader as their own inference or arithmetic that still needs checking. The lead then edited the section sources and rebuilt the note. The commit with these edits is 4ba0bf99; its parent is d75e9f74. See the edits with:  git -C /home/user/AI-works diff d75e9f74 4ba0bf99 -- principled-imitation/research/sections principled-imitation/README.md principled-imitation/proofs/assumptions.md   (the diff of note.md itself is the same changes after assembly). The lead did not copy every replacement word for word: several were reworded, the three paragraphs on "the other fifteen objections" in Section 9.5 were cut to one paragraph, two remarks on a sharper count were removed from Section 7.4, and the letter for the law of the questions in the block of Proposition Ab5 was changed from P to μ. The further cuts FR9(d) to FR9(n) were deliberately not made.',
].join('\n')

const REPORT_SCHEMA = {
  type: 'object',
  properties: {
    report_path: { type: 'string' },
    summary: { type: 'string' },
    findings: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          grade: { type: 'string', description: 'WRONG / GAP / MINOR / WORDING' },
          where: { type: 'string', description: 'file and the first words of the sentence' },
          finding: { type: 'string' },
          old_text: { type: 'string', description: 'the exact sentence as it now stands in the section source' },
          new_text: { type: 'string', description: 'the exact replacement proposed' },
        },
        required: ['grade', 'where', 'finding', 'old_text', 'new_text'],
      },
    },
    checked_ok: { type: 'array', items: { type: 'string' }, description: 'each changed sentence or group of sentences that was checked and found right, with what it was checked against' },
    not_checked: { type: 'array', items: { type: 'string' } },
  },
  required: ['report_path', 'summary', 'findings', 'checked_ok', 'not_checked'],
}

async function attempt(prompt, o) {
  try { return await agent(prompt, o) } catch (e) { log('agent error for ' + o.label + ': ' + String((e && e.message) || e)); return null }
}
async function run(prompt, o, first) {
  let r = await attempt(prompt, first ? { ...o, model: first } : o)
  if (!r) {
    log('retrying ' + o.label + ' on the other model')
    r = await attempt(prompt, first ? { ...o, label: o.label + ' [session model]' } : { ...o, label: o.label + ' [opus]', model: 'opus' })
  }
  return r
}

const ACCURACY = COMMON + '\n\n' + [
  'YOUR TASK: check the ACCURACY of every sentence that commit 4ba0bf99 added or changed, against the proof files. You are a referee of mathematics; assume nothing is right because it was written confidently.',
  'For each added or changed sentence in research/sections/intro.md, research/sections/shift-abstain.md, research/sections/assumptions.md, research/sections/property-batch.md, research/sections/related-work-final.md, README.md and proofs/assumptions.md:',
  '(1) Find the statement in the proof files that it rests on (mostly proofs/shift-abstain.md Sections 7.3 to 7.5: Theorem 7.6 with items 1 to 6 and 3a, Remarks 7.8 and 7.10, Example 7.9, Theorem 7.11, Corollary 7.12, Remark 7.13; proofs/rehearsal-core.md for R1, R3, R7 and the corollary on properties of at most k bits; proofs/one-mind.md Theorem 5.5 for R6; proofs/assumptions.md Remark 1.1a, Section 2.3, Section 8; proofs/property-batch.md and proofs/property-online.md for Pr2 and Pr6) and decide whether the sentence says exactly what is proved, less, or more. A sentence that claims more than is proved, or drops a hypothesis that matters, is a finding.',
  '(2) Recompute every number. In particular: in "What it does not say" (iv) after Theorem Ab6, "with L = 10, ε = ε′ = 0.1 and δ = 0.05, the 10^5 answers of a working life pay for a bound b of 31 bits in the price above (67 bits with the sharper count of Theorem 7.11, item 3a), where they pay for about 1440 bits in R1 at a failure probability of 0.1"; in Section 0, answer 7, third way, and in README.md answer 7: "After n ≥ 30·L·(b ln 2 + ln(1/δ))/ε rounds of rehearsal the rule refuses nothing, with probability at least 1 − 3δ, on a batch of at least (b ln 2 + ln(1/δ))/ε independent tasks from the rehearsed law with fresh coins" and "With b = K that is about thirty times the price of R1 for a failure probability ε"; in Section 0 answer 2, README answer 2 and test 1 of Section 10: "for n = 10^5, L = 10 and δ = 0.1 these are the programs of at most 9 bits, and no choice of δ reaches beyond 13 bits". Write a short script for the arithmetic and state the formula used for each number and where in the proof file the formula comes from.',
  '(3) Check these inferences with particular care, because they are new and were made by one reader and the lead only: (a) Section 3.7, the sentences that begin "A pool varies unless its members all answer alike." (which statements of the note are for a deterministic human only: check each one named, R1 bound on unfaithful runs, the bound of R3 for the deployed mixture, R6(b), Ab1, Ab5, Ab6; and whether "the certificate V1(a) is issued for it only where its members nearly always give the same answer" is what the certificate statement supports); (b) test 1 of Section 10, the sentences that begin "The language may be any that is fixed before the protocol\'s coins are drawn" (does R7 and its corollary really cover a language whose programs may use the program of the human, and is the restriction "where that variable is determined by the input" enough for a human who varies?); (c) every sentence about the bound b that says what the data can and cannot show: "The data cannot confirm the bound, and they refute it only when no function of weight at least 2^(−b) fits them", "the rehearsal shows it only when no function of weight at least 2^(−b) fits the answers", "the data show that b is too small only when no function of weight at least 2^(−b) fits them" (is "only when" right? can the data refute b ≥ K in another way? what exactly fails when K > b and some function still fits?); (d) in Section 7.4, before the block on batches: "With a parameter that makes their soundness a theorem they are rocks below a complexity of about K; with a moderate parameter their soundness is an assumption that the data cannot confirm, a bet." against the table of rocks and whitelists and Proposition 7.5; (e) the new paragraph "*Decomposition.*" in Section 7.4 against the table (rows 1 to 6) and the proof file: is each row named right, is "a program of fewer than r − c bits decides" the right condition for each of rows 1, 3, 4, 5, and is "it gives another answer than the human\'s with probability at least 2^(−r−c)" proved, and for which mixture and which data?; (f) the replacement in "What it does not say" after Ab2: "By (c), Min over the ratio set refuses every input x with sep(x; A) below about K, and so every unasked input that a program of fewer than about K bits prints. And the bound of (d), which is for the top set, is small only when n is of the order of L·K·2^K, for samplers of L²·K·4^K."; (g) test 6 of Section 10: "Their soundness up to a rate ε is a theorem for a deterministic human and a known bound b on K, the hypothesis under which the soundness of the minimum rule is a theorem as well; what they change is the price."; (h) Section 9.5, "Silent failures": "and after a number of questions that is linear in b, a large batch of independent draws from the law of the questions is answered whole, with high probability"; (i) Section 0, "In short": "Both rules have a price that is linear in K, or in b, so for a person they are as far out of reach as the rest." (the first rule is the threshold rule on the rehearsed system, Ab1(b): is its price linear in K?); (j) Section 0, answer 8: "at a kind of input that runs meet less often than about once in n rounds a listed property that the human always keeps can still be broken nearly every time the input comes (Section 8.4, after Pr6)"; (k) Section 0, answer 7, second way, the two sentences that begin "With the larger set" and "With the smaller set"; (l) Section 0 answer 10: the definition of the separation γ in "the runs of every other member differ from the human\'s with probability at least γ, or not at all" against the statement of I1.',
  '(4) The cut in Section 9.5 (the paragraph that begins "Of the other fifteen objections"): check against proofs/assumptions.md Section 8 that the counts five, eight and two are right, that the examples named belong to the group in which they are named, and that Section 3.7 does treat the ways in which A1, A2 and A3 fail in practice.',
  '(5) Check that nothing true and needed was lost: read what the diff REMOVED from research/sections/shift-abstain.md (item (iii) after Ab5, the two remarks on a sharper count) and from research/sections/assumptions.md, and say whether any removed statement is now stated nowhere in the note and is needed by something that remains (for instance a pointer to "item 3a" must lead to something that exists in proofs/shift-abstain.md).',
  'Write your report to ' + ROOT + '/verification/final-edits-check.md with the sections: Summary; What was read and run; Each changed passage with its verdict (CORRECT / MINOR / GAP / WRONG) and what it was checked against; Numbers recomputed (with the script and its output, the script saved also under ' + ROOT + '/verification/code/final-edits_check.py and its output as final-edits_check.out); Findings with exact old and new text; What was not checked. Give for every finding the exact sentence as it stands in the section source and the exact replacement. Return the structured result.',
].join('\n')

const CONSISTENCY = COMMON + '\n\n' + [
  'YOUR TASK: check the CONSISTENCY of the rebuilt note after commit 4ba0bf99. You do not re-prove anything; you check that the text hangs together and that every pointer leads somewhere.',
  'Read note.md Section 0 in full, Section 3.7, Section 6 (its first paragraph), Section 7 (its first paragraph, Section 7.2 "What it does not say" after Ab2, and all of Section 7.4 and 7.5), Section 8.6 Pr2(a), Section 9 (the list of bets, 9.1, 9.5), Section 10, the paragraphs of Sections 12 and 13 on abstention and on the batch rules, and README.md.',
  'Check, and report every failure with the exact sentence and an exact replacement:',
  '(1) Every pointer in a sentence that the commit added or changed: does the place exist and does it contain what the sentence says it contains? In particular: "Section 3.3" for the 9 and 13 bits; "Section 8.4, after Pr6"; "Section 3.4" for a human who varies; "N7(b), Section 6.2" for enumeration; "the head of Section 7" and "the paragraph \\"Rocks and whitelists\\"" in the reading guide of Section 0; "Remark 7.10", "Remark 7.8(iii)", "Remarks 7.10(c) and 7.13(iii)", "Example 7.9(c)", "Theorem 7.11, item 3a" in proofs/shift-abstain.md; "`proofs/assumptions.md`, Section 8"; "Remark 1.1a"; "Section 1 has the three assumptions, A1 to A3"; "answer 8" and "answer 10" in "In short"; "Section 7.4 has the statements, and what the rules refuse".',
  '(2) Dangling references to text that the commit REMOVED: anything in note.md, README.md, verification/README.md or the proof files\' pointers INTO THE NOTE that refers to the three paragraphs on the fifteen objections one by one (for instance to "a late round", to "a round drawn from the second half of the rehearsal keeps every bound up to the factor 2" as a sentence of Section 9.5, to the list of five or of eight), to the two removed remarks on a sharper count after the proofs of Ab5 and Ab6, to the removed sentences of item (iii) after Ab5 (the law of the J-th call, "L·γ/ε calls in the refused set", "ε times the number of runs"), or to the old sentence of test 6 on "three limits". Use grep on note.md and on research/sections/*.md.',
  '(3) Letters and terms. In the block of Proposition Ab5 the law of the questions is now μ and the proof file writes P: is μ used for anything else nearby in Section 7 (for instance a cost bound μ in Section 3, or the law μ of Section 8.7) in a way that could confuse, and is any P in the Ab5 block still meant as that law? Is "frozen" now defined before its first use in Section 7? Is "enumeration with the bound b" used the same way wherever it occurs (search for "budget")? Is b used for anything other than the bound on K in Sections 0, 7, 9 and 10? Is ℓ in test 2 in conflict with ℓ of Section 6 in a way a reader would stumble on? Are "fixed in advance" and "known in advance" used for the same thing?',
  '(4) The same thing said in several places: collect every place where the note or the README describes the batch rules Ab5 and Ab6 (Section 0 "In short", answer 7 third way and its closing, Section 7.4, Section 9 first bet, Section 9.5 "Silent failures", test 6, Section 12, Section 13, README answer 7) and make a table of which limits each place states (batch fixed in advance; rate over a batch and not a bound for a run; errors not marked; a small batch or one from elsewhere may be refused entirely; b below K is silent; nothing for a human who varies; out of reach for a person; needs runs computable in advance without side effects). Report any place whose statement CONTRADICTS another or Section 7.4 (different constants, a different probability, a hypothesis stated differently). A place that states fewer limits than another is not a finding unless it is Section 0 or the README and the missing limit changes what a reader would take away.',
  '(5) Formatting of the rebuilt note: the items (i) to (v) after Ab5 and (i) to (vi) after Ab6 now stand on lines of their own; check that note.md renders them as separate paragraphs, that no heading, table or list was broken by the edits (look at the lines around every changed passage in note.md), and that the paragraph "*Decomposition.*" stands on its own.',
  '(6) README.md against Section 0: every number and every hypothesis in the README answers 2, 7 and 8 must agree with the corresponding answer of Section 0 of note.md.',
  '(7) The conventions of research/orchestration/apply-notes.md: do the new sentences keep them (for instance "of the order of 10⁹ bits", "What it does not say.", "the researcher" and not his name inside the note, labels cited with their part letters)?',
  'Write your report to ' + ROOT + '/verification/final-edits-consistency.md with the sections: Summary; What was read; (1) Pointers; (2) Dangling references; (3) Letters and terms; (4) The table of places and limits; (5) Formatting; (6) README against Section 0; (7) Conventions; Findings with exact old and new text; What was not checked. Return the structured result.',
].join('\n')

phase('Check the last edits')
const results = await parallel([
  () => run(ACCURACY, { label: 'accuracy of the last edits', phase: 'Check the last edits', schema: REPORT_SCHEMA }, null),
  () => run(CONSISTENCY, { label: 'consistency of the rebuilt note', phase: 'Check the last edits', schema: REPORT_SCHEMA }, 'opus'),
])
return { accuracy: results[0], consistency: results[1] }
