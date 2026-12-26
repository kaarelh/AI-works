# How long do costly rules last that an organisation sets for itself?

Many plans for safe AI need a company to keep costly rules for years: limits on what AIs do unwatched, or a promise to stop. This note collects what is known about how such rules fare, and what outside checks add. AI agents gathered it in December 2026, and two others checked the
main figures. Sources marked † were seen only as excerpts or abstracts in search results.

## Short answer

* **Without a real outside check, about a 20% chance each year that a costly rule stops binding** (range 8 to 40%). That is a judgement built on the cases below.
* **The failures one can see are mostly rewrites and quiet drops, not open breaches.** How often rules are broken in secret is not known, because nobody can count it. A checker who only tests whether the current rule is kept will miss the rewrites.
* **Outside checks help less than one would hope.** A checker with legal power to stop work and to block changes to the rule should do better. That is a judgement: no study has tested it.

## Rules of AI companies

* **Existing promises get looser.** [One study](https://arxiv.org/abs/2609.08789) traced 306 material changes to existing promises between published versions of the safety rulebooks of AI companies: 75% weakened, removed or moved a promise. The same revisions also added 173 new promises. Weakenings were not clearly announced in 70% of cases, strengthenings in 52%. (One author, coding done with AI models; where partial announcements count as announcements, both are about 30%.)
* **Promises to stop did not last.** [Another study](https://arxiv.org/abs/2608.16895) documents two. Anthropic's unconditional promise to pause, from September 2023, became discretionary in February 2026. Meta's "Stop development" became "Develop with Mitigations" after about 14 months.
* **As yearly rates,** counting all twelve companies with a rulebook up to December 2026: a key rule was clearly loosened at 5 companies in about 21 company-years, or 21% a year (7 to 42%). All five are among the companies under most pressure. For those five alone it is 5 in about 7 company-years, or 52% a year (21 to 82%). By a stricter test, 2 of these five dropped their promise to stop or tied it to rivals' behaviour, in 11 company-years: 17% a year. These are tiny numbers, and the reading was done by an AI. For a leading company the 20% above may be too hopeful.
* **Some rules held.** Rules that add safeguards and still let the release go ahead were mostly kept. And in August 2026 [OpenAI paused part of its training for about two weeks](https://www.axios.com/2026/08/18/openai-pause-astra-preparedness-framework) to meet its own standard †. But at the same time it said it would rewrite the rulebook that contains this standard.
* **Practice can move fast without any rule being broken.** At Anthropic, by its own rough estimate (rated by an AI), the share of AI research work in which AI does most of the task from a broad request, and a person corrects and approves, went from [under 1% in February 2026 to 26% in August and about half in late November](https://www.anthropic.com/research/ai-changing-ai-research).
  People still held most of the deciding: in October AI led 14% of those tasks. I know of no rule that forbade the shift. The text can follow the practice: the April 2026 risk report said that people review code, and the August one said that an AI model does.

## Rules elsewhere

| | result |
|---|---|
| [climate targets for 2020](https://newsroom.haas.berkeley.edu/research/study-nearly-40-of-companies-missed-or-abandoned-2020-climate-targets-with-no-consequences/) † | of 1,041 companies 61% met them, 8% reported failure, 31% stopped mentioning them |
| [fixed exchange rates](https://people.ucsc.edu/~hutch/Econ241a/Articles/Klein_Shmbaugh%20JIE%202008.pdf) † | almost half of new ones end within two years (about 29% a year); of older ones, 55% last five more years (about 11% a year) |
| [UK budget rules](https://www.instituteforgovernment.org.uk/explainer/fiscal-rules-history) † | every set from 2008 up to the current one was replaced after it could not be met, also after 2010, when an independent body began to judge them |
| [the Amazon soy ban](https://news.mongabay.com/short-article/2026/01/soy-giants-drop-amazon-no-deforestation-pledge-as-subsidies-come-under-threat/) † | set by the traders themselves, it held for about 19 years. The big traders moved to leave when a state law took tax breaks from firms that kept it |

With exchange rates, new pegs broke fastest, and those that had lasted some years were safer. The other rows do not show whether this holds elsewhere. If it does, use about 25 to 30% a year for the first two years of a new rule.

## What outside checks do

| check | result |
|---|---|
| [random safety inspections](https://doi.org/10.1126/science.1215191) †, California | 9% fewer injuries (2 to 18%) |
| [inspections with and without a penalty](https://doi.org/10.1002/ajim.22062) †, Pennsylvania | 19 to 24% fewer injuries with a penalty, no effect without. None in firms with under 20 or over 250 staff |
| [visits by inspectors who could fine or shut plants](https://doi.org/10.1073/pnas.2214262120), China | sulphur dioxide 22 to 41% lower during the visits (converted from the paper's 25 to 52 log points); over half of that gone within ten weeks |
| [enforced ban on selling tobacco to minors](https://doi.org/10.1056/NEJM199710093371505) †, 3 towns against 3 | 18% of shops broke it, against 55% without enforcement. But teenagers smoked as much as before |
| [monitored attendance of nurses](https://doi.org/10.1162/JEEA.2008.6.2-3.487) †, India | worked at first, useless after 18 months, because officials granted ever more exemptions |
| [public scorecards for clinics](https://doi.org/10.34172/ijhpm.2021.90), Kenya | no effect beyond inspections |
| [monitors placed inside companies by a deal with prosecutors](https://ideas.repec.org/a/bla/joares/v61y2023i5p1633-1698.html) † | 18 to 25% fewer violations, only while the monitor was there |

Read as a factor on the yearly rate at which a costly rule stops binding (judgement; no study measures this directly):

| check | factor | yearly rate | still binding after ten years |
|---|---|---|---|
| none | 1 | 20% | 11% |
| public reports | 0.9 (0.7–1.05) | 18% | 13% |
| independent checkers with random access | 0.75 (0.45–1.0) | 15% | 19% |
| checkers with legal power to stop work and to block changes | 0.45 (0.2–0.9) | 10% | 37% |

The factor applies to the running rate: the chance of surviving one year is 0.8 to the power of the factor. The rulebooks behind the 20% were already public, so part of the effect of public reports is already in it. Do not count it twice.

A **veto over changes alone,** without power to stop work, comes to about 0.55 (0.25–0.95). This assumes that three quarters of failures are rewrites, that a veto cuts those to about 0.4 of their rate, and that it does not reduce quiet breaking at all. All of this is judgement. The nearest cases:

* **Term limits for US state legislators** †: where the legislators could repeal the limit themselves, they did so in 2 of 6 states (courts struck down the limit in 3 of the other 4). Where voters have to agree, in none of about 16, though voters loosened or changed some. ([one source](https://www.ncsl.org/about-state-legislatures/state-constitutional-and-statutory-provisions-for-term-limits))
* **Laws made by voters** †: state legislatures altered 29 of 152 approved between 2010 and 2023. Where voters have to agree to changes the share was perhaps 0.4 to 1 times as high; the counts conflict. ([source](https://ballotpedia.org/Legislative_alterations_of_ballot_initiatives))
* **Vetoes fail** when the holder can be paid, persuaded or replaced, or has no clear right to sue. Officials who hold one often say yes: English requests to sell school playing fields were refused in 2 of 89 cases in 1998–2000 †. The mission board of Ben & Jerry's kept its contract rights for about 25 years, until the owner replaced the board † ([source](https://www.foodnavigator.com/Article/2026/08/27/ben-jerrys-board-lawsuit-narrowed-magnum-replaces-unilever/)).

I found no AI company that gives an outsider a veto over changes to its safety rules. [A further note](outside_veto.md) asks whether it could be built, and how it would break.

If companies differ a lot, more rules survive ten years than a constant rate says: about one in four instead of one in nine without a check.

## What to do with it

1. **Give the outside party a veto over changes to the rule and power to stop work,** not only a right to inspect. If the company can rewrite the rule or drop the checker, use about 0.7 instead of 0.45. Pick a holder with its own stake in the rule, not paid by the company, with a clear right to sue.
2. **Fix it in law or contract, and make the checker permanent.** Effects of visits fade within months, and checkers can be watered down as well.
3. **Do not let the company choose or pay its checker.** In [a randomised trial in India](https://www.nber.org/papers/w19259) †, pollution auditors who were assigned at random and paid from a common fund reported more honestly, and pollution fell.
4. **Track practice, not only the text:** the share of changes a person read, how long unattended runs are, who decides what ships.

## Limits

No study follows a company's own costly rules for years with and without a checker, and none isolates the power to stop. Most of the check studies concern legal duties and harms that are easy to measure. AI companies are few, closely watched and under stronger pressure, and the first two
may help while the third does not. The agents who made this are made by one of the companies concerned.
