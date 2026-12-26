# Could an AI company really tie its own hands by giving an outsider a veto?

The [note on self-set rules](keeping_rules.md) finds that costly rules mostly die by being rewritten. The obvious cure is an outside party that can block changes to the rule and stop work. This note asks whether that can be built today, mainly under US law, how such arrangements have fared, and
how they break. It is analysis by AI agents, not legal advice, and they are made by one of the companies concerned. Law and court sites were blocked, so nearly every legal point was seen only as an excerpt in search results. I checked the points marked ‡ again in a second search. A lawyer has to check all of them before use.

## Short answer

* **A veto over changes can be built with existing tools. A power to stop work can be written down, but no court has tested it.** I found no AI company that has either: no outsider whose consent is needed to change a company's safety rules, and none with a tested right to stop a training run. I did not check Mistral, SSI or the Chinese labs, and not all contracts are public.
* **The likeliest way it fails is that the holders say yes.** Then usually no law is broken and nobody can sue.
* **It helps least where the rule costs most.** My guess: with the full design, the yearly chance that the rule stops binding falls to about 0.4 times what it would be without a check (0.2 to 0.75) for a company far ahead. For one with a lead of two months it falls only to about 0.65 times (0.4 to 0.95).

## What exists at AI companies (December 2026)

* **Anthropic's** board [changes the safety policy](https://www-cdn.anthropic.com/files/4zrzovbb/website/0bacdc8440ea96e62a8766d99ebe1d4eea6d5f3a.pdf) after *consulting* the [Long-Term Benefit Trust](https://www.anthropic.com/news/the-long-term-benefit-trust). It does not need the Trust's consent. The Trust may elect four of the seven directors. One of those seats is empty, so its directors are now three of six. As [one reader of the stock filing reports](https://www.lesswrong.com/posts/dbdz6zb6qjaq6yHKs/anthropic-files-its-s-1), large votes of founders, staff and owners can override it.
* **OpenAI** has the strongest written power to stop a release. [A committee of the nonprofit parent](https://www.lesswrong.com/posts/wCc7XDbD8LdaHwbYg) holds it. The chair and one other member sit only on the parent's board. But 9 of the parent's 11 directors [also sit on the company's board](https://openai.com/our-structure/). The chair testified in May 2026 that the committee had twice formally asked for a delay.
* **The only outsiders I know of that have plainly stopped a company against its wishes are governments and regulators.** In June 2026 a US export order made Anthropic [switch off two models](https://www.anthropic.com/news/fable-mythos-access) for 18 days. In 2023 Italy's privacy regulator [had ChatGPT switched off there](https://techcrunch.com/2023/04/28/chatgpt-resumes-in-italy/) for four weeks. In 2024 an Irish regulator went to court and X [stopped training on posts by EU users](https://www.dataprotection.ie/news-media/press-releases/data-protection-commission-welcomes-conclusion-proceedings-relating-xs-ai-tool-grok). I found no order that stopped a whole training run.
* **A ban on one kind of task can be run inside a company.** For 14 days Anthropic barred its newest model from [capabilities research](https://www.anthropic.com/news/piloting-a-speed-limit) and let it do safety work. Older models could still do that research. Anthropic wrote and judged the rules itself, and says they were not built to stop someone determined to get round them.

## How outside holders fared elsewhere

The agents found 19 cases, at 14 organisations, in which a right to say no came under pressure. It gave way in 13 and held in 6. In two of them (The Trade Desk and Stream TV) the right belonged to shareholders, not to an outsider. Two concern OpenAI and Microsoft. The cases were picked by hand, so this is not a rate.

| how it gave way | cases | example |
|---|---|---|
| the holder agreed or let go | 6 | Reuters, 2007 ‡: the trustees had refused for years to relax a limit of 15% on any one owner, then [exempted the family behind the Thomson takeover](https://mg.co.za/?p=410036) |
| someone went round it | 4 | The Trade Desk, 2024: a two-thirds rule for changing the charter [did not mention moving to another state](https://corpgov.law.harvard.edu/2024/12/03/supermajority-requirement-inapplicable-in-the-context-of-a-reincorporation-to-nevada/) |
| no right to sue, or no harm that a court would act on | 2 | Ben & Jerry's, 2022 and [2026](https://www.foodnavigator.com/Article/2026/08/27/ben-jerrys-board-lawsuit-narrowed-magnum-replaces-unilever/) (most claims thrown out, the rest go on) |
| bankruptcy | 1 | a judge ruled in 2019 that a hospital chain could be sold free of its conditions. That sale then fell through |

It held, for example, when the independent directors of The Times [refused two new editors](https://pressgazette.co.uk/publishers/nationals/times-and-sunday-times-merger-ruled-out-directors-finally-approve-appointments-witherow-and-ivens/) for eight months in 2013. Courts do enforce clear text: a charter that [named asset transfers as needing a separate vote](https://law.justia.com/cases/delaware/supreme-court/2022/360-2021.html) was upheld in 2022, though that vote belonged to the controlling family.

The largest count points the other way. Land trusts hold vetoes over the use of private land. In [a 1999 survey of 7,400 such agreements](https://doi.org/10.7717/peerj.1185) there were 498 breaches and 21 lawsuits, and the holder won all but one of the cases reported. But that rule is cheap to keep.

## A design

1. **Silence means stop.** No large training run, and no task from a short list, without a signed certificate that expires. Then nobody has to prove a breach first.
2. **A trigger one can count:** computing power added up over linked runs and all affiliates, and a list of tasks that AIs may not do alone. "Dangerous ability", measured by the company itself, will be argued away.
3. **Two holders, both needed for any loosening.** A contract repeats the rule and gives each of them its own right to sue. The company does not pick, pay or remove them, and it prepays their costs and a fund for lawsuits. Nobody who has held the veto may work for the company for five years.
4. **The full rule in the company's charter, with a separate vote for the holder's one share.** In January 2026 Delaware's top court [said that a founder's approval rights could lawfully have been put there](https://corpgov.law.harvard.edu/2026/03/09/delaware-supreme-court-reverses-moelis/) ‡. It decided the case on lateness, and it did not deal with an outsider's veto. The text must name mergers, conversions, affiliates, licences and any transfer of weights.
5. **A fixed list of grounds for a waiver.** "A rival is ahead" is not among them. Each request is published and waits 60 days, and each waiver covers one run.
6. **Facts from the source:** computing logs straight from the cloud supplier, not from the company.
7. **A model trained in breach may not be used, sold or copied.** Otherwise the company can train first and argue later.

**A version that takes a month** is a contract with one charity that buys one share. It makes a change slow and public but does not stop a determined board: factor about 0.85 far ahead, 0.95 with two months. There is an opening now. Six companies (OpenAI, Anthropic, Google, Meta, SpaceX and Nvidia) [signed a promise](https://www.lesswrong.com/posts/YuqaJ5bENoyyg9eMY) in September to work with outside auditors. A White House task force has [reportedly set](https://thenextweb.com/news/ai-safety-auditors-deadline-trump-task-force-accord) 31 December 2026 as the date ‡. The promise is voluntary, and it says nothing about power to stop work. A lab could write that power into the contract.

**With a short lead,** protect the list of tasks first and the limit on training second. Giving up one kind of task costs less than stopping, so there is less pressure to break it.

## What no design fixes

* Rivals who go on. The lock binds one company.
* Bankruptcy. A court could probably sell the company or its models free of the rule.
* A government that orders the work to continue, or a change of the law.
* Staff who leave with what they know.
* A trigger that turns out to measure the wrong thing.
* A company that writes a softer rule because it knows that the rule will bind. Judge the text and the lock together.
* A holder so rigid that it also blocks good changes.
