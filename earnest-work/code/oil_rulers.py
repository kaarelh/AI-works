"""Who holds power in states that can live on oil? A count for notes/in_charge_without_limits.md.

Question behind it: do people keep power when the state no longer needs their work and taxes? States with very large oil income per person are the nearest past case.
Takes every state that produced at least 60,000 kWh of oil per person (about 35 barrels) in some year from 1965, and asks whether it was a democracy in the first such year and at the end of the data (August 2021).
Data (not stored here): REIGN, August 2021, https://raw.githubusercontent.com/OEFDataScience/REIGN.github.io/gh-pages/data_sets/REIGN_2021_8.csv (its coding of democracy is lenient);
Our World in Data, energy data set, https://raw.githubusercontent.com/owid/energy-data/master/owid-energy-data.csv
Usage: oil_rulers.py REIGN.csv ENERGY.csv
"""
import sys, pandas as pd
r = pd.read_csv(sys.argv[1], low_memory=False).dropna(subset=['year', 'country']).sort_values(['year', 'month'])
e = pd.read_csv(sys.argv[2], usecols=['country', 'year', 'oil_prod_per_capita'])
NAME = {'USA': 'United States', 'UKG': 'United Kingdom', 'Congo-Brz': 'Congo', 'Congo/Zaire': 'Democratic Republic of Congo', 'Soviet Union': 'Russia'}
rows = []
for c in r.country.unique():
    big = e[(e.country == NAME.get(c, c)) & (e.year >= 1965) & (e.oil_prod_per_capita >= 60000)]
    if len(big) == 0: continue
    s = r[r.country == c]; s1 = s[s.year >= big.year.min()]
    if len(s1): rows.append((c, int(big.year.min()), int(s1.year.iloc[0]), int(s1.gov_democracy.iloc[0]), int(s1.gov_democracy.iloc[-1])))
t = pd.DataFrame(rows, columns=['state', 'first year of large oil income', 'first year coded', 'democracy then', 'democracy in 2021']).sort_values(['democracy then', 'state'], ascending=[False, True])
print(t.to_string(index=False)); print()
for d, nm in ((1, 'democracies'), (0, 'other states')):
    x = t[t['democracy then'] == d]; print(f"{nm}: {len(x)}, coded as democracies in 2021: {x['democracy in 2021'].sum()}")
