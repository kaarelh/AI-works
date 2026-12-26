"""Who holds power in states that pump a great deal of oil? A count for notes/in_charge_without_limits.md.

Question behind it: do people keep power, or gain it, when the state does not need their work and taxes? States with very much oil per person are the nearest past case.
Takes every state that pumped at least 60,000 kWh of oil per person (about 35 barrels) in some year from 1900 to 2021. It asks whether the state was a democracy when the political data
first code it after that year (they start in 1950, or at independence), whether it was one at any time later, and whether it was one in August 2021. Counts barrels, not money, and leaves out gas.
Data (not stored here): REIGN, August 2021, https://raw.githubusercontent.com/OEFDataScience/REIGN.github.io/gh-pages/data_sets/REIGN_2021_8.csv (its coding of democracy is lenient);
Our World in Data, energy data set, https://raw.githubusercontent.com/owid/energy-data/master/owid-energy-data.csv
An earlier version looked only from 1965 on, which hid that several states had crossed the line decades before. A referee found this.
Usage: oil_rulers.py REIGN.csv ENERGY.csv
"""
import sys, pandas as pd
r = pd.read_csv(sys.argv[1], low_memory=False).dropna(subset=['year', 'country']).sort_values(['year', 'month'])
e = pd.read_csv(sys.argv[2], usecols=['country', 'year', 'oil_prod_per_capita'])
NAME = {'USA': 'United States', 'UKG': 'United Kingdom', 'Congo-Brz': 'Congo', 'Congo/Zaire': 'Democratic Republic of Congo', 'Soviet Union': 'Russia'}
rows = []
for c in r.country.unique():
    big = e[(e.country == NAME.get(c, c)) & (e.year <= 2021) & (e.oil_prod_per_capita >= 60000)]
    if len(big) == 0: continue
    s = r[(r.country == c) & (r.year >= big.year.min())]
    if len(s): d = s[s.gov_democracy == 1].year; rows.append((c, int(big.year.min()), int(s.year.iloc[0]), int(s.gov_democracy.iloc[0]), f'{int(d.min())}-{int(d.max())}' if len(d) else 'never', int(s.gov_democracy.iloc[-1])))
t = pd.DataFrame(rows, columns=['state', 'first year over the line', 'first year coded after that', 'democracy then', 'coded a democracy', 'democracy in 2021']).sort_values(['democracy then', 'state'], ascending=[False, True])
print(t.to_string(index=False)); print()
for d, nm in ((1, 'democracies at the start'), (0, 'other states')):
    x = t[t['democracy then'] == d]; print(f"{nm}: {len(x)}; coded as a democracy at some time after: {(x['coded a democracy'] != 'never').sum()}; in 2021: {x['democracy in 2021'].sum()}")
a = r[(r.year == 1965) & (r.month == 12)].groupby('country').gov_democracy.last(); z = r[(r.year == 2021) & (r.month == 8)].groupby('country').gov_democracy.last()
c = [k for k in a[a == 0].index if k in z.index and k not in set(t.state)]; print(f"for comparison, states not on this list that were not democracies in December 1965 and still exist in the data: {len(c)}; coded as democracies in 2021: {int(z[c].sum())}")
