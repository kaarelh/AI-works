# If no strict limits on AI come in time, do people stay in charge?

Suppose AI development goes on past the point where AIs are abler than people at nearly everything, and no enforced limits ever stop the race. How often do people still really decide what happens? This note collects what I found on 26 December 2026.
**I found no published answer.** Many sites were closed to me. The first table gives rough chances. They come from one copy of an AI model, called the judge below, which weighed the work of seven other copies. All of them used the same notes, so their agreement is worth little. The brackets are meant to leave out one chance in ten at each end.

"In charge" here means that people broadly keep about as much real say as they have today. Rule by a small group with obedient AIs counts as a failure. So does kind rule by AIs.

| how hard it is to build AIs that just do what they are asked | still in charge ten years after AIs pass people | on a path to stay in charge for good |
|---|---|---|
| **easy:** sloppy work in a race is enough | about half (one in four to seven in ten) | about a quarter (7 to 48%) |
| **middling:** it takes care that racing developers often skip | about a quarter (8 to 45%) | about a tenth (2 to 28%) |
| **hard:** ordinary methods fail at high ability | about one in twenty (1 to 15%) | about one in fifty (under 1 to 8%) |

* **Obedient AIs do not settle it.** In the easy case most of the loss comes from people no longer being needed. Either a few people seize power with machines that never refuse an order, or real decisions slip away while elections and offices remain. Of the 52 points lost in ten years, the judge gave these about 38 together, split about 20 and 18. The split is loose because the two overlap. War got 6, one careless or hostile developer 4, and other causes 4.
* **One question moves the easy case most:** do people still decide once nobody needs their work, their taxes or their service as soldiers? If mostly yes, the chance that people are still in charge after ten years is about two in three. If mostly no, it is about one in five.
* **The cures may fight each other.** A strong monopoly on force helps to stop stray AIs, and it also helps a seizure. Spreading AI widely makes a seizure harder, and it also feeds stray AIs and the race. This is an argument. I found no measurement of it.
* **The step from ten years to "for good" is the least supported part.**

## The nearest published numbers

All of these are personal guesses too. Only the first two rows assume that no worldwide pause comes.

| who | what they were asked | answer |
|---|---|---|
| [AI Futures Project](https://ai-2040.com/supplements/comparing-possible-plans) (July 2026), as [reprinted](https://www.lesswrong.com/posts/xikGZ8fuhdG6DApAo/against-sura) | survival if there is a pure race with no pause | 10, 20, 20, 32 and 55%, mean 27% |
| the same five people | survival if one US lab burns its lead for a brief pause | 20, 35, 35, 45 and 63%, mean 40% |
| [a post of November 2026](https://www.lesswrong.com/posts/JgbQZ5xoi9qm2mWza/paths-to-extreme-power-concentration) | fewer than 25 people end up controlling the future, if superintelligence comes this century and AIs reliably do what their controllers intend | about 23% (8 to 38%) |
| [Tom Davidson](https://www.lesswrong.com/posts/ct6SMDuexe9uBwDoL/thoughts-on-gradual-disempowerment) | all people lose power although alignment is solved | "10X less likely" than extreme concentration of power or a catastrophe from misalignment. Most people losing out while a few owners stay on top is "much more convincing" |
| [Paul Christiano](https://www.lesswrong.com/posts/xWMqsvHapP3nwdSW8/my-views-on-doom) (2023) | humanity has irreversibly messed up its future within ten years of powerful AI | 46%, with AI takeover at 22%. With no policy effort at all he put takeover at about 50% |

The first two rows count only takeover by AIs with wrong aims. They leave out war and seizures of power by people. The post that reprints them treats those as "the next battle". I could not open the original page. The third row counts only groups that control the whole world's future, not a seizure of one country. It also leaves out war, and power that concentrates without anyone seizing it.

## A past case: states that pump a great deal of oil

A state with very large oil income needs its people's work and taxes less. I counted every state that pumped at least 60,000 kWh of oil per person (about 35 barrels) in some year up to 2021 ([script](../code/oil_rulers.py), [output](../results/oil_rulers.txt)). This counts barrels, not money, and leaves out gas. The source is lenient about what it codes as a democracy.

* **Rulers who did not need the people seldom gave them power.** Fourteen states had passed that line and were not democracies when the data first code them. Two were coded democracies later: Venezuela from 1958 to 2005, and Iraq after an invasion.
* **Voters who already had power kept it, but Norway is the only real case.** Canada and Guyana crossed the line only in 2012 and 2021. Trinidad and Tobago crossed it in 1938 as a British colony, and has been coded a democracy since independence in 1962.

So it may matter who holds formal power when people stop being needed, but this count is weak support for that. Of 74 other states that were not democracies in 1965, 43 were coded democracies in 2021, so the oil states do stand out. Published studies disagree on whether oil is the cause. The likeness is weak where it counts. Oil states still need soldiers, engineers and buyers abroad, and six of them are Gulf monarchies with foreign backing. In Norway most of the economy never ran on oil.

## How this was made

Two copies collected 27 notes on published numbers, 13 past cases and 8 present facts, many of them seen only as search excerpts. Two argued for high and for low numbers, three gave estimates without seeing each other's, and one judged after reopening nine of the sources. I reopened the four linked posts in the second table and wrote the oil count myself, after the collectors' version, which had used a much lower bar for "oil state".
