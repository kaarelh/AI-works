from pathlib import Path
base = Path(__file__).resolve().parent
main=[
 ('A','side','research/side','Whose case did the prediction help?',4),
 ('B','split','research/split','The exact condition for splitting evidence',4),
 ('C','access','research/access','Predicates, probabilities and simulations',4),
 ('D','forward','research/forward','The cost of seeing just the observed path',3),
 ('E','sample','research/sample','The value of running other programs',4),
 ('F','controls','research/controls','Using controls when probabilities are unknown',3),
 ('G','directions','research/directions','Two calls per observation for a hidden parity',3),
 ('H','many','research/many','Many answers and one decision rule',5),
 ('I','paired','research/paired','Arbitrary dependence between noisy tests',4),
 ('J','counter','research/counter','Testing a long explanation on synthetic histories',4),
 ('K','tree','research/tree','A local dispute with noisy witnesses',4),
 ('L','close','research/close','Reusable premises, interpretation and literature',4),
 ('M','divisors','research/divisors','One public primality test for all divisors',6),
 ('N','refresh','research/refresh','One challenge for a bit, two for the whole rule',10),
 ('O','condition','research/condition','Selective submission and correlated errors',4)
]
extra=[]
groups=[]
def name(row):
    return row[0]+'-'+row[1]
