# Could an AI company really tie its own hands by giving an outsider a veto?

The [note on self-set rules](keeping_rules.md) finds that costly rules mostly die by being rewritten. The obvious cure is an outside party that can block changes to the rule and stop work. This note asks whether that can be built today, mainly under US law, how such arrangements have fared, and
how they break. It is analysis by AI agents, not legal advice, and they are made by one of the companies concerned. Law and court sites were blocked, so nearly every legal point was seen only as an excerpt in search results. I checked the points marked ‡ again in a second search. A lawyer has to check all of them before use.

## Short answer

* **It can be built with existing tools, and no AI company has it.** I found no outsider whose consent is needed to change a company's safety rules, and none with a tested right to stop a training run.
* **The likeliest way it fails is that the holder says yes.** No law is broken and nobody can sue.
* **It helps least where the rule costs most.** My guess for the factor on the yearly rate at which the rule stops binding: about 0.4 (0.2 to 0.75) for a company far ahead, about 0.65 (0.4 to 0.95) for one with a lead of two months.

## What exists at AI companies (December 2026)

* **Anthropic** changes its safety policy after *consulting* its [Long-Term Benefit Trust](https://www.anthropic.com/news/the-long-term-benefit-trust). The Trust elects most directors. As [one reader of the stock filing reports](https://www.lesswrong.com/posts/dbdz6zb6qjaq6yHKs/anthropic-files-its-s-1), large votes of founders, staff and owners can override it.
* **OpenAI** has the strongest written power to stop a release. A committee of the nonprofit parent holds it, and [most of the parent's directors also sit on the company's board](https://www.lesswrong.com/posts/wCc7XDbD8LdaHwbYg).
* **The one outsider that has plainly stopped a company against its wishes is the US government.** In June 2026 an export order made Anthropic [switch off two models](https://www.anthropic.com/news/fable-mythos-access). That stopped access, not training.
* **A ban on one kind of task can be run inside a company.** For 14 days Anthropic let a new model do safety work and [no capabilities research](https://www.anthropic.com/news/piloting-a-speed-limit). It wrote and judged the rules itself.

## How outside holders fared elsewhere

The agents found 19 cases in which an outside holder came under real pressure. The rule or veto gave way in 13 and held in 6. The cases were picked by hand, so this is not a rate.

| how it gave way | cases | example |
|---|---|---|
| the holder agreed or let go | 6 | Reuters, 2007 ‡: the trustees had refused for years to relax a limit of 15% on any one owner, then [exempted the family behind the Thomson takeover](https://mg.co.za/?p=410036) |
| someone went round it | 4 | The Trade Desk, 2024: a two-thirds rule for changing the charter [did not mention moving to another state](https://corpgov.law.harvard.edu/2024/12/03/supermajority-requirement-inapplicable-in-the-context-of-a-reincorporation-to-nevada/) |
| no right to sue, or no harm that a court would act on | 2 | Ben & Jerry's, 2022 and [2026](https://www.foodnavigator.com/Article/2026/08/27/ben-jerrys-board-lawsuit-narrowed-magnum-replaces-unilever/) |
| bankruptcy | 1 | a hospital chain sold free of its conditions, 2019 |

It held, for example, when a charter [named asset transfers as needing the separate vote](https://law.justia.com/cases/delaware/supreme-court/2022/360-2021.html) (Stream TV, 2022).

## A design

1. **Silence means stop.** No large training run, and no task from a short list, without a signed certificate that expires. Then nobody has to prove a breach first.
2. **A trigger one can count:** computing power added up over linked runs and all affiliates, and a list of tasks that AIs may not do alone. "Dangerous ability", measured by the company itself, will be argued away.
3. **Two holders, both needed for any loosening.** The company does not pick, pay or remove them, and it prepays their costs and a fund for lawsuits. Nobody who has held the veto may work for the company for five years.
4. **The full rule in the company's charter, with a separate vote for the holder's one share.** In January 2026 Delaware's top court [said that such approval rights can lawfully stand there](https://corpgov.law.harvard.edu/2026/03/09/delaware-supreme-court-reverses-moelis/) ‡. The text must name mergers, conversions, affiliates, licences and any transfer of weights.
5. **A fixed list of grounds for a waiver.** "A rival is ahead" is not among them. Each request is published and waits 60 days, and each waiver covers one run.
6. **Facts from the source:** computing logs straight from the cloud supplier, not from the company.
7. **A model trained in breach may not be used, sold or copied.** Otherwise the company can train first and argue later.

**A version that takes a month** is a contract with one charity that buys one share. It makes a change slow and public but does not stop a determined board: factor about 0.85 far ahead, 0.95 with two months. There is an opening now. Six labs have [reportedly agreed](https://thenextweb.com/news/ai-safety-auditors-deadline-trump-task-force-accord) to hire outside safety
auditors by 31 December 2026 ‡. The promise is voluntary, and it says nothing about power to stop work. A lab could write that power into the contract.

**With a short lead,** protect the list of tasks first and the limit on training second. Giving up one kind of task costs less than stopping, so there is less pressure to break it.

## What no design fixes

* Rivals who go on. The lock binds one company.
* A government that orders the work to continue, or a change of the law.
* Staff who leave with what they know.
* A trigger that turns out to measure the wrong thing.
* A company that writes a softer rule because it knows that the rule will bind. Judge the text and the lock together.
* A holder so rigid that it also blocks good changes.
