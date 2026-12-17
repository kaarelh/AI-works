"""Source chapters and their navigation labels."""
from pathlib import Path

main = [
 ('A','guide','research/guide','The argument in brief',4),
 ('B','primes','research/primes','The sixth prime and the choice of a source',5),
 ('C','game','research/matrix','A game for probability inequalities',12),
 ('D','public','research/public','One public test for many premises',8),
 ('E','rivals','research/rival','What a second advocate is worth',4),
 ('F','device','arcnext/verify','From calibration to an untested context',3),
 ('G','operation','research/operation','Safety over an indefinite run',2),
 ('H','outlook','research/outlook','What remains to be explained',2),
]
extra = [
 ('01','critic','research/learn','Can the skeptic be learned?',10),
 ('02','transcripts','amb/transport','Debating odds by compressing a transcript',15),
 ('03','precision','amb/margin','The cost of imperfect response strategies',9),
 ('04','publication','amb/example','When to issue a forecast after a search',15),
 ('05','sequence','sequence/sequence','Keeping one useful continuation',7),
 ('06','uncertainty','sequence/supplement','Randomization and noisy predictions',9),
 ('07','masking','sequence/oneshot','Hiding a fixed next term among controls',14),
 ('08','adaptive','transfer/adaptive','Adaptive tests before seeing an argument',8),
 ('09','circuits','replay/minimal','Large minimal words in Reed–Muller codes',6),
 ('10','selection','transfer/verification','Checking facts disclosed by a prover',8),
 ('11','samples','transfer/extensions','How many fresh checks are necessary?',6),
 ('12','noise','transfer/converse','Minimal reasons and noisy labels',3),
 ('13','asymptotic','mask/sharp','Sharp bounds for disclosure from a product law',10),
 ('14','dependent','research/dependence','What if the facts are dependent?',4),
 ('15','limited','mask/dependence','Limited independence and sharp examples',7),
 ('16','priors','arcnext/partialverify','Learning a prior, prefixes and affine reports',12),
 ('17','critical','arcnext/critical','The critical regime for binary evidence',19),
 ('18','support','transfer/soft','Rare claims and disjoint reasons',9),
 ('19','channels','arcnext/verify','Information bounds for unmodified devices',9),
 ('20','polynomial','mask/polynomial','Learning from a misleading polynomial predictor',8),
 ('21','replay','replay/replay','Replaying a submitted explanation',8),
 ('22','discovery','replay/residual','Extracting hidden rules one at a time',8),
 ('23','obstruction','replay/ambiguity','A limit to recovery with noise',6),
]
groups = [(0,3,'Probability and debate'),(3,7,'Selection and sequence prediction'),
          (7,9,'Public evidence and adversaries'),(9,13,'Cherry-picked facts'),
          (13,18,'Dependence, priors and information'),(18,23,'Components and computational extraction')]
base = Path(__file__).resolve().parent
def name(row):
    return row[0]+'-'+row[1]

