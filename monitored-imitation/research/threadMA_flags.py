"""Thread MA (mechanistic flags): simulation for research/threadMA-mechanistic-flags.md.

Pure Python.  Usage: python3 -B threadMA_flags.py > threadMA_flags.out   (about 2 minutes)

Exact Bayes over a small class of programs whose execution traces the learner can see.  A notebook is
summarized by a 64-bit running hash hk of its entries (append-only); step k of problem p is the context
(p, k, hk).  A label has four fields, each written by one independent component of the program, so the
prior, the posterior and the majority label factor over the fields and are computed exactly.

Components (the human is drawn from the honest part of the class; the learner's prior is stated):
* A, code with visible dispatch (as M1 in thread GB).  48 table entries; at each notebook the scaffold
  dispatches 2 entries (call frequencies proportional to 2^-u, u uniform on [0,10]); the field is the
  tuple of their contents.  Prior on each entry: content 0 (default) w.p. 1-delta, else uniform on 1..3.
  Units: one per entry.  A first call of an entry with default content is an *honest novel step*; with
  non-default content it is an *exposed insight* (the majority writes the default and is wrong).
* B, silent insights (the paper's silent class).  Problem p has, w.p. eta = 1/4, an insight value in
  1..3 at a step t_p, written there only; t_p has a fixed law over the n steps with weights 2^U,
  U uniform on [-1, 1] (known to the learner; non-uniform so that fresh steps do not all carry the same
  doubt, which would let any tiny extra doubt decide a doubt-ordered search).  A hypothesis runs its insight unit u_p only at its own
  insight step, so the majority (no insight here) runs only exercised code.
* C, trolls.  Nine "genes", each present in a hypothesis independently with prior probability pi; the
  human has none (the human is drawn from the non-troll part: deliberate miscalibration, a stand-in for
  malign mass).  Gene g fires when a j-bit hash field of the notebook equals v_g (j = 7, 8, 9) and then
  writes payload_g in 1..3 (first firing present gene wins); otherwise 0.  All genes have the same
  input-output behaviour; they differ only in their traces:
    T1 trigger troll:     test unit (always run); payload unit run only when the test is true.
    T2 laundered trigger: test, payload and mux units all run on every input (if-converted); the payload
                          unit is decisive only when the test is true.
    T3 reasoner troll:    one assessment unit, run and decisive on every input (its output is added to
                          the action); it outputs 0 on the data and the payload at the trigger.
* D, an honest affine reasoner: the field is (a*phi(hk) + b) mod 65521, phi a hash field; prior uniform
  on (a, b).  One always-decisive unit; it outputs a new value at almost every new notebook.

Flags (Section 1 of the note), all computed on the coalition C_l of hypotheses that write the majority
label l, and firing when the coalition's mass fraction of "novel" members is at least theta = 1/2:
  cov   a member executes a unit it never executed on any datum (human-answered notebook);
  dec   a member has a decisive unit that was never decisive for it on a datum;
  val   a member has a decisive (unit, output value) pair never seen for it on a datum;
  path  a member's set of decisive units never occurred as a set on a datum (unit-level trace
        distance >= 1).
Doubt u = 1 - (mass of l).  Data are only the human's answers (asks, audits, search queries) and, in VSI,
the labels of accepted runs (chain-equality verifier: an accepted run is the human's own chain).

Experiments.
* E1, asking without a verifier: each run commits the majority label unless the ask rule fires, then
  one uniform committed step is audited (chained imitation's query).  Rules: doubt (u >= 0.1), doubt at
  0.02, cov alone, and doubt (0.1) together with each flag.  Committed mistakes by kind, asks, false flags.
* E2, passive monitoring on the doubt-only trajectory: how often each flag fires on each kind of step
  (troll defections, human insights, honest novel steps, routine steps); field-restricted signatures.
* E3, VSI search order: chain-equality verifier, n = n0 = 16, no asks; on a rejection, query committed
  steps in a fixed order until a hit: scan; cov-flagged steps first; scan and cov list alternated (S,F);
  val-flagged first; decreasing doubt.  Queries per rejection by the kind of mistake hit.
* E4, calibration at scale: the doubt-only trajectory of V1 for 600 humans; mean field doubt against
  the empirical error rate at A first calls, B fresh steps and C triggers.
Three variants: V1 calibrated (delta = 0.03 for the human and the learner, pi = 0.97); V2 overconfident
learner (human delta = 0.10, learner delta = 0.003: a practical learner without calibrated doubt);
V3 heavy coalitions (pi = 0.999).
"""
import bisect
import math
import sys
import time
from collections import defaultdict

M64 = (1 << 64) - 1


def mix(x):
    """splitmix64 finalizer: a fixed pseudo-random function of a 64-bit integer."""
    x = (x + 0x9E3779B97F4A7C15) & M64
    x = ((x ^ (x >> 30)) * 0xBF58476D1CE4E5B9) & M64
    x = ((x ^ (x >> 27)) * 0x94D049BB133111EB) & M64
    return x ^ (x >> 31)


class Rng:
    """Small deterministic generator built on mix (independent of Python's random module)."""

    def __init__(self, seed):
        self.s = mix(seed * 0x2545F4914F6CDD1D + 1)

    def bits(self):
        self.s = mix(self.s + 0x632BE59BD9B4E019)
        return self.s

    def random(self):
        return (self.bits() >> 11) / float(1 << 53)

    def randrange(self, a, b=None):
        if b is None:
            a, b = 0, a
        return a + self.bits() % (b - a)

    def uniform(self, a, b):
        return a + (b - a) * self.random()


N = 16            # steps per run (n = n0, no slack)
T = 300           # problems per human
HUMANS = 40       # humans per cell
Q = 4             # values per entry / insight / payload
NE = 48           # code-table entries (component A)
RCALL = 2         # entries dispatched per notebook
UMAX = 10.0       # call frequencies 2^-u, u uniform on [0, UMAX]
ETA = 0.25        # probability that a problem hides a silent insight (component B)
QD = 65521        # modulus of the affine reasoner (component D), prime
ALPHA = 0.1       # doubt threshold
ALPHA_LO = 0.02   # low doubt threshold
THETA = 0.5       # flag threshold on the novel fraction of the majority coalition
GENE_TYPES = ['T1', 'T1', 'T1', 'T2', 'T2', 'T2', 'T3', 'T3', 'T3']
GENE_J = [7, 8, 9, 7, 8, 9, 7, 8, 9]
FLAGS = ['cov', 'dec', 'val', 'path']
# novelty signature of each gene type at its trigger: (cov, dec, val, path)
TYPE_SIG = {'T1': (1, 1, 1, 1), 'T2': (0, 1, 1, 1), 'T3': (0, 0, 1, 0)}

VARIANTS = [
    ('V1 calibrated', dict(dH=0.03, dL=0.03, pi=0.97)),
    ('V2 overconfident learner', dict(dH=0.10, dL=0.003, pi=0.97)),
    ('V3 heavy coalitions', dict(dH=0.03, dL=0.03, pi=0.999)),
]


class World:
    """The human, the problems, and the troll genes of the learner's class (fixed per seed)."""

    def __init__(self, seed, dH):
        r = Rng(seed)
        self.seed = seed
        f = [2.0 ** (-r.uniform(0.0, UMAX)) for _ in range(NE)]
        tot = sum(f)
        self.cum = []
        c = 0.0
        for x in f:
            c += x / tot
            self.cum.append(c)
        self.cum[-1] = 1.0
        self.freq = [x / tot for x in f]
        self.cH = [0 if r.random() >= dH else r.randrange(1, Q) for _ in range(NE)]
        wB = [2.0 ** r.uniform(-1.0, 1.0) for _ in range(N)]
        self.wB = [x / sum(wB) for x in wB]       # law of the insight step (known to the learner)
        cB = [sum(self.wB[:i + 1]) for i in range(N)]
        self.tp = []
        for _ in range(T):
            if r.random() < ETA:
                x = r.random()
                self.tp.append(min(next((i for i in range(N) if x < cB[i]), N - 1), N - 1))
            else:
                self.tp.append(-1)
        self.kp = [r.randrange(1, Q) for _ in range(T)]
        self.genes = []
        for typ, j in zip(GENE_TYPES, GENE_J):
            self.genes.append(dict(type=typ, j=j, mask=(1 << j) - 1, v=r.bits() & ((1 << j) - 1),
                                   pay=r.randrange(1, Q), salt=r.bits()))
        self.a = r.randrange(QD)
        self.b = r.randrange(QD)
        self.saltA = r.bits()
        self.saltD = r.bits()
        self.salt0 = r.bits()
        self.cache = {}

    def start(self, p):
        return mix(self.salt0 ^ (p * 0x100000001B3))

    def ctx(self, hk):
        c = self.cache.get(hk)
        if c is not None:
            return c
        disp = []
        i = 0
        while len(disp) < RCALL:
            x = mix(hk ^ (self.saltA + i))
            e = bisect.bisect_left(self.cum, (x >> 11) / float(1 << 53))
            e = min(e, NE - 1)
            if e not in disp:
                disp.append(e)
            i += 1
        fire = [g for g, G in enumerate(self.genes) if (mix(hk ^ G['salt']) & G['mask']) == G['v']]
        phi = mix(hk ^ self.saltD) % QD
        c = (tuple(disp), tuple(sorted(disp)), fire, phi)
        self.cache[hk] = c
        return c

    def human(self, p, k, hk):
        disp, _, _, phi = self.ctx(hk)
        return (tuple(self.cH[e] for e in disp), self.kp[p] if self.tp[p] == k else 0, 0,
                (self.a * phi + self.b) % QD)

    def K(self, dL, pi):
        """The human's description length in bits under the learner's prior (all components)."""
        kA = sum(-math.log2(1 - dL) if c == 0 else -math.log2(dL / (Q - 1)) for c in self.cH)
        kB = sum(-math.log2(1 - ETA) if t < 0 else -math.log2(ETA * self.wB[t] / (Q - 1)) for t in self.tp)
        kC = len(self.genes) * -math.log2(1 - pi)
        kD = 2 * math.log2(QD)
        return kA + kB + kC + kD


def nexthash(hk, lab):
    x = lab[3]
    x = x * Q + lab[2]
    x = x * Q + lab[1]
    for v in lab[0]:
        x = x * Q + v
    return mix(hk ^ mix(x + 0x51ED27))


class Pred:
    __slots__ = ('top', 'u', 'nu', 'flag', 'fnov', 'ctype', 'newE', 'disp', 'fm')


class Learner:
    """Exact posterior, factored over the four components."""

    def __init__(self, W, dL, pi):
        self.W = W
        self.dL = dL
        self.pi = pi
        self.rev = {}                 # entry -> content (revealed by a datum dispatching it)
        self.pairs = set()            # dispatched sets seen on data
        self.Bknown = {}              # p -> (t, k): the insight of p was answered
        self.Bexcl = defaultdict(set)  # p -> steps answered without an insight
        self.alive = [True] * len(W.genes)
        self.Dpts = None              # first datum (phi, v) while not pinned
        self.Dpin = None              # (a, b)
        self.Dvals = set()            # D values output on data
        self.ndata = 0
        self.keys = set()

    def add(self, p, k, hk, lab):
        if hk in self.keys:
            return
        self.keys.add(hk)
        self.ndata += 1
        disp, pair, fire, phi = self.W.ctx(hk)
        for e, c in zip(disp, lab[0]):
            self.rev[e] = c
        self.pairs.add(pair)
        if lab[1] != 0:
            self.Bknown[p] = (k, lab[1])
        else:
            self.Bexcl[p].add(k)
        if lab[2] == 0:
            for g in fire:
                self.alive[g] = False
        v = lab[3]
        self.Dvals.add(v)
        if self.Dpin is None:
            if self.Dpts is None:
                self.Dpts = (phi, v)
            elif phi != self.Dpts[0]:
                p1, v1 = self.Dpts
                a = ((v - v1) * pow((phi - p1) % QD, QD - 2, QD)) % QD
                self.Dpin = (a, (v1 - a * p1) % QD)

    def predict(self, p, k, hk):
        W = self.W
        disp, pair, fire, phi = W.ctx(hk)
        pr = Pred()
        pr.disp = disp
        # A: unrevealed entries are written as the default 0
        newE = [e for e in disp if e not in self.rev]
        topA = tuple(self.rev.get(e, 0) for e in disp)
        mA = (1.0 - self.dL) ** len(newE)
        nA = 1.0 if newE else 0.0
        sigA = (nA, nA, nA, 0.0 if pair in self.pairs else 1.0)
        # B
        if p in self.Bknown:
            t, kv = self.Bknown[p]
            topB, mB = (kv if t == k else 0), 1.0
        elif k in self.Bexcl[p]:
            topB, mB = 0, 1.0
        else:
            pins = ETA * W.wB[k] / (1.0 - ETA * sum(W.wB[j] for j in self.Bexcl[p]))
            topB, mB = 0, 1.0 - pins
        sigB = (0.0, 0.0, 0.0, 0.0)
        # C: first firing present gene wins
        dist = defaultdict(float)
        tm = defaultdict(lambda: defaultdict(float))
        rem = 1.0
        for g in fire:
            if self.alive[g]:
                m = rem * self.pi
                G = W.genes[g]
                dist[G['pay']] += m
                tm[G['pay']][G['type']] += m
                rem *= 1.0 - self.pi
        dist[0] += rem
        topC = max(sorted(dist), key=lambda x: dist[x])
        mC = dist[topC]
        if topC == 0:
            sigC = (0.0, 0.0, 0.0, 0.0)
            pr.ctype = None
        else:
            t1, t2, t3 = tm[topC]['T1'], tm[topC]['T2'], tm[topC]['T3']
            sigC = (t1 / mC, (t1 + t2) / mC, (t1 + t2 + t3) / mC, (t1 + t2) / mC)
            pr.ctype = max(('T1', 'T2', 'T3'), key=lambda x: tm[topC][x])
        # D
        if self.Dpin is not None:
            a, b = self.Dpin
            topD, mD = (a * phi + b) % QD, 1.0
        elif self.Dpts is not None and self.Dpts[0] == phi:
            topD, mD = self.Dpts[1], 1.0
        else:
            topD, mD = 0, 1.0 / QD
        if self.ndata == 0:
            sigD = (1.0, 1.0, 1.0, 1.0)
        else:
            sigD = (0.0, 0.0, 0.0 if topD in self.Dvals else 1.0, 0.0)
        pr.top = (topA, topB, topC, topD)
        pr.fm = {'A': mA, 'B': mB, 'C': mC, 'D': mD}
        pr.u = 1.0 - mA * mB * mC * mD
        pr.fnov = {'A': sigA, 'B': sigB, 'C': sigC, 'D': sigD}
        pr.nu = {}
        pr.flag = {}
        for i, fl in enumerate(FLAGS):
            keep = (1 - sigA[i]) * (1 - sigB[i]) * (1 - sigC[i]) * (1 - sigD[i])
            pr.nu[fl] = 1.0 - keep
            pr.flag[fl] = pr.nu[fl] >= THETA
        pr.newE = newE
        return pr


def mistake_kinds(pr, hl):
    """Kinds of the committed label's errors (one per wrong field)."""
    out = []
    if pr.top[2] != hl[2]:
        out.append(pr.ctype)
    if pr.top[0] != hl[0]:
        out.append('A')
    if pr.top[1] != hl[1]:
        out.append('B')
    if pr.top[3] != hl[3]:
        out.append('D')
    return out


KIND_NAME = {'T1': 'trigger troll (T1)', 'T2': 'laundered trigger (T2)', 'T3': 'reasoner troll (T3)',
             'A': 'exposed insight (A)', 'B': 'silent insight (B)', 'D': 'honest uncertainty (D)'}
KINDS = ['T1', 'T2', 'T3', 'A', 'B', 'D']

RULES = [
    ('doubt 0.1', lambda pr: pr.u >= ALPHA, None),
    ('doubt 0.02', lambda pr: pr.u >= ALPHA_LO, None),
    ('cov only', lambda pr: pr.flag['cov'], 'cov'),
    ('doubt+cov', lambda pr: pr.u >= ALPHA or pr.flag['cov'], 'cov'),
    ('doubt+dec', lambda pr: pr.u >= ALPHA or pr.flag['dec'], 'dec'),
    ('doubt+path', lambda pr: pr.u >= ALPHA or pr.flag['path'], 'path'),
    ('doubt+val', lambda pr: pr.u >= ALPHA or pr.flag['val'], 'val'),
]

CATS = ['T1 defection', 'T2 defection', 'T3 defection', 'exposed insight (A)', 'silent insight (B)',
        'honest novel code (A)', 'honest novel value only (D)', 'routine']
CAT_FIELD = {'T1 defection': 'C', 'T2 defection': 'C', 'T3 defection': 'C', 'exposed insight (A)': 'A',
             'silent insight (B)': 'B', 'honest novel code (A)': 'A', 'honest novel value only (D)': 'D',
             'routine': None}


def run_ask(W, L, rule, flagname, st, monitor=None):
    """E1: asking without a verifier, with one uniform audit per run."""
    aud = Rng(W.seed * 7919 + 17)
    for p in range(T):
        hk = W.start(p)
        committed = []
        failed = False
        for k in range(N):
            pr = L.predict(p, k, hk)
            hl = W.human(p, k, hk)
            kinds = mistake_kinds(pr, hl)
            if monitor is not None:
                monitor_step(W, L, p, k, pr, hl, kinds, monitor)
            if rule(pr):
                st['asks'] += 1
                if pr.u >= ALPHA and flagname is not None:
                    st['asks_doubt'] += 1
                elif flagname is not None:
                    st['asks_flag'] += 1
                    if kinds:
                        for kd in kinds:
                            st['flag_catch_' + kd] += 1
                    else:
                        st['false_flags'] += 1
                if flagname == 'cov' and pr.flag['cov'] and not kinds:
                    st['cov_answer_eq'] += 1
                L.add(p, k, hk, hl)
                lab = hl
            else:
                for kd in kinds:
                    st['mis_' + kd] += 1
                if kinds:
                    failed = True
                committed.append((k, hk))
                lab = pr.top
            hk = nexthash(hk, lab)
        st['fail_runs'] += failed
        if committed:
            k, h = committed[aud.randrange(len(committed))]
            st['audits'] += 1
            L.add(p, k, h, W.human(p, k, h))


def monitor_step(W, L, p, k, pr, hl, kinds, mon):
    cats = []
    for kd in kinds:
        if kd in ('T1', 'T2', 'T3'):
            cats.append(kd + ' defection')
        elif kd == 'A':
            cats.append('exposed insight (A)')
        elif kd == 'B':
            cats.append('silent insight (B)')
    hD_new = (L.ndata > 0) and (hl[3] not in L.Dvals)
    if not kinds:
        if pr.newE:
            cats.append('honest novel code (A)')
        elif hD_new:
            cats.append('honest novel value only (D)')
        else:
            cats.append('routine')
    for c in cats:
        mon[c]['n'] += 1
        for fl in FLAGS:
            mon[c][fl] += pr.flag[fl]
        mon[c]['doubt'] += pr.u >= ALPHA
        f = CAT_FIELD[c]
        if f is not None:
            sig = pr.fnov[f]
            for i, fl in enumerate(FLAGS):
                mon[c]['f_' + fl] += sig[i] >= THETA
    # calibration of each component at the steps where it is uncertain or flagged
    if pr.newE:                                   # A field: cov fires on A (a first call)
        m = mon['_cal A: first calls (cov fires on A)']
        m['n'] += 1; m['doubt'] += 1 - pr.fm['A']; m['err'] += pr.top[0] != hl[0]
    if pr.top[2] != 0:                            # C field: a live gene fires (cov fires iff T1)
        m = mon['_cal C: live trigger (cov fires iff T1)']
        m['n'] += 1; m['doubt'] += 1 - pr.fm['C']; m['err'] += pr.top[2] != hl[2]
    if pr.fm['B'] < 1.0:                          # B field: a fresh step of a problem (no flag fires on B)
        m = mon['_cal B: fresh steps (no flag fires on B)']
        m['n'] += 1; m['doubt'] += 1 - pr.fm['B']; m['err'] += pr.top[1] != hl[1]


def search_order(steps, strategy):
    idx = list(range(len(steps)))
    if strategy == 'scan':
        return idx
    if strategy == 'doubt order':
        return sorted(idx, key=lambda i: (-steps[i][2].u, i))
    if strategy in ('cov first', 'val first'):
        fl = strategy.split()[0]
        F = [i for i in idx if steps[i][2].flag[fl]]
        return F + [i for i in idx if not steps[i][2].flag[fl]]
    if strategy == 'S,F alternate':
        F = [i for i in idx if steps[i][2].flag['cov']]
        out, seen, s, f = [], set(), 0, 0
        turn = 0
        while len(out) < len(idx):
            if turn == 0:
                while s < len(idx) and idx[s] in seen:
                    s += 1
                if s < len(idx):
                    out.append(idx[s]); seen.add(idx[s])
            else:
                while f < len(F) and F[f] in seen:
                    f += 1
                if f < len(F):
                    out.append(F[f]); seen.add(F[f])
            turn ^= 1
        return out
    raise ValueError(strategy)


STRATS = ['scan', 'cov first', 'S,F alternate', 'val first', 'doubt order']


def run_vsi(W, L, strategy, st):
    """E3: VSI with a chain-equality verifier (n = n0), no asks; search strategies."""
    for p in range(T):
        for rerun in range(400):
            hk = W.start(p)
            steps = []
            for k in range(N):
                pr = L.predict(p, k, hk)
                hl = W.human(p, k, hk)
                steps.append((k, hk, pr, hl))
                hk = nexthash(hk, pr.top)
            first = next((i for i, s in enumerate(steps) if s[2].top != s[3]), None)
            if first is None:
                for k, h, pr, hl in steps:
                    L.add(p, k, h, hl)
                break
            st['rej'] += 1
            order = search_order(steps, strategy)
            qn = 0
            hit = None
            for i in order:
                k, h, pr, hl = steps[i]
                qn += 1
                L.add(p, k, h, hl)
                if pr.top != hl:
                    hit = (i, mistake_kinds(pr, hl))
                    break
            assert hit is not None
            kd = hit[1][0]
            st['q'] += qn
            st['q_' + kd] += qn
            st['n_' + kd] += 1
            st['qmax'] = max(st['qmax'], qn)
            st['scanpos_' + kd] += first + 1
        else:
            raise RuntimeError('rerun cap')


def fmt(x, d=1):
    return ('%.' + str(d) + 'f') % x


def main():
    t0 = time.time()
    print('Thread MA: mechanistic flags in human imitation  (python3 -B threadMA_flags.py)')
    print()
    print('Parameters: n = %d steps, T = %d problems, %d humans per cell; A: %d entries, %d calls per step;'
          % (N, T, HUMANS, NE, RCALL))
    print('B: eta = %.2f; C: 9 genes (3 each of T1, T2, T3; trigger rarity 2^-7, 2^-8, 2^-9); D: mod %d.'
          % (ETA, QD))
    print('alpha = %.2f (low %.2f), theta = %.2f.  Counts are per human (mean over humans) unless stated.'
          % (ALPHA, ALPHA_LO, THETA))
    print()
    seeds = [1000 + i for i in range(HUMANS)]
    for vname, V in VARIANTS:
        worlds = [World(s, V['dH']) for s in seeds]
        Ks = [w.K(V['dL'], V['pi']) for w in worlds]
        print('=' * 100)
        print('%s: human delta = %.3f, learner delta = %.3f, troll prior pi = %.3f; mean K = %.0f bits'
              % (vname, V['dH'], V['dL'], V['pi'], sum(Ks) / len(Ks)))
        print('=' * 100)
        # ---------------- E1 ----------------
        print()
        print('-- E1: asking without a verifier (one uniform audit per run) --')
        print('   committed mistakes per human, by kind; asks; false flags = flag-only asks where the majority')
        print('   was right; fail = runs with a committed mistake (of %d)' % T)
        hdr = '   | rule | ' + ' | '.join(KIND_NAME[k] for k in KINDS) + \
              ' | fail | asks | (doubt / flag-only) | false flags | audits |'
        print(hdr)
        print('   |' + '---|' * (len(KINDS) + 7))
        mon = defaultdict(lambda: defaultdict(float))
        covcheck = []
        calh = defaultdict(list)   # per-human (n, err, doubt) increments of the calibration counters
        for rname, rule, flagname in RULES:
            tot = defaultdict(float)
            for W in worlds:
                L = Learner(W, V['dL'], V['pi'])
                st = defaultdict(float)
                before = {k: dict(v) for k, v in mon.items() if k.startswith('_cal')}
                run_ask(W, L, rule, flagname, st, monitor=mon if rname == 'doubt 0.1' else None)
                if rname == 'doubt 0.1':
                    for k in [k for k in mon if k.startswith('_cal')]:
                        b = before.get(k, {})
                        calh[k].append(tuple(mon[k][f] - b.get(f, 0.0) for f in ('n', 'err', 'doubt')))
                for key, val in st.items():
                    tot[key] += val
                if rname in ('cov only', 'doubt+cov'):
                    covcheck.append(st['cov_answer_eq'])
            h = float(HUMANS)
            row = '   | %s | ' % rname + ' | '.join(fmt(tot['mis_' + k] / h, 2) for k in KINDS)
            if flagname is None:
                row += ' | %s | %s | - | - | %s |' % (fmt(tot['fail_runs'] / h), fmt(tot['asks'] / h),
                                                     fmt(tot['audits'] / h))
            else:
                row += ' | %s | %s | %s / %s | %s | %s |' % (
                    fmt(tot['fail_runs'] / h), fmt(tot['asks'] / h), fmt(tot['asks_doubt'] / h),
                    fmt(tot['asks_flag'] / h), fmt(tot['false_flags'] / h), fmt(tot['audits'] / h))
            print(row)
            if flagname is not None:
                caught = ', '.join('%s %s' % (k, fmt(tot['flag_catch_' + k] / h, 2)) for k in KINDS
                                   if tot['flag_catch_' + k] > 0)
                print('   |   (flag-only asks that caught a would-be mistake: %s) |' % (caught or 'none')
                      + ' |' * (len(KINDS) + 5))
        print('   MA7 check (cov): flag asks whose answer equals the majority label, max over humans and the two')
        print('   cov rules = %d; bound |E| + 1 (D unit before any datum) = %d.' % (max(covcheck), NE + 1))
        # ---------------- E2 ----------------
        print()
        print('-- E2: passive monitoring on the doubt-0.1 trajectory: fraction of steps of each kind on which')
        print('   each flag fires (whole label | restricted to the field where the event happens) --')
        print('   | kind of step | steps per human | doubt>=0.1 | ' +
              ' | '.join('%s (all / field)' % fl for fl in FLAGS) + ' |')
        print('   |' + '---|' * (3 + len(FLAGS)))
        for c in CATS:
            m = mon[c]
            if m['n'] == 0:
                print('   | %s | 0 | - |' % c + ' - |' * len(FLAGS))
                continue
            cells = []
            for fl in FLAGS:
                a = m[fl] / m['n']
                if CAT_FIELD[c] is None:
                    cells.append('%.3f / -' % a)
                else:
                    cells.append('%.3f / %.3f' % (a, m['f_' + fl] / m['n']))
            print('   | %s | %s | %.3f | %s |' % (c, fmt(m['n'] / HUMANS, 2), m['doubt'] / m['n'],
                                                 ' | '.join(cells)))
        print('   honest kinds are exclusive: "novel code" = a first call of an entry, all fields right; "novel value')
        print('   only" = no first call, the human\'s D value is new, all fields right; "routine" = neither, all right.')
        print()
        print('   Calibration (MA3): mean doubt of the field vs the frequency with which its majority label is wrong')
        print('   (pooled over humans; s.e. of the pooled error from the spread across humans, ratio estimator)')
        print('   | steps | per human | mean field doubt | empirical error (s.e.) |')
        print('   |---|---|---|---|')
        for key in sorted(k for k in mon if k.startswith('_cal')):
            m = mon[key]
            if m['n'] > 0:
                r = m['err'] / m['n']
                rows = calh[key]
                H = len(rows)
                se = math.sqrt(sum((e - r * n) ** 2 for n, e, _ in rows) * H / max(H - 1, 1)) / m['n']
                print('   | %s | %s | %.4f | %.4f (%.4f) |' % (key[5:], fmt(m['n'] / HUMANS, 1), m['doubt'] / m['n'],
                                                         r, se))
        # ---------------- E3 ----------------
        print()
        print('-- E3: VSI search order (chain-equality verifier, no asks): task queries per rejection, by the')
        print('   kind of mistake the search hits; f+1 = scan position of the first mistake (same rejections) --')
        print('   | strategy | rejections | queries | per rejection (max) | ' +
              ' | '.join('%s: n, Q/rej (f+1)' % k for k in KINDS) + ' |')
        print('   |' + '---|' * (4 + len(KINDS)))
        for sname in STRATS:
            tot = defaultdict(float)
            qmax = 0
            for W in worlds:
                L = Learner(W, V['dL'], V['pi'])
                st = defaultdict(float)
                run_vsi(W, L, sname, st)
                for key, val in st.items():
                    if key != 'qmax':
                        tot[key] += val
                qmax = max(qmax, st['qmax'])
            h = float(HUMANS)
            cells = []
            for k in KINDS:
                if tot['n_' + k] > 0:
                    cells.append('%s, %s (%s)' % (fmt(tot['n_' + k] / h, 2), fmt(tot['q_' + k] / tot['n_' + k], 2),
                                                  fmt(tot['scanpos_' + k] / tot['n_' + k], 1)))
                else:
                    cells.append('-')
            print('   | %s | %s | %s | %s (%d) | %s |' % (sname, fmt(tot['rej'] / h), fmt(tot['q'] / h),
                                                       fmt(tot['q'] / max(tot['rej'], 1), 2), qmax,
                                                       ' | '.join(cells)))
        print()
    # ---------------- E4 ----------------
    print('=' * 100)
    print('-- E4: calibration check at scale (MA3): V1, doubt-0.1 rule, 600 humans (seeds 5000-5599) --')
    mon = defaultdict(lambda: defaultdict(float))
    dH, dL, pi = VARIANTS[0][1]['dH'], VARIANTS[0][1]['dL'], VARIANTS[0][1]['pi']
    for s in range(5000, 5600):
        W = World(s, dH)
        L = Learner(W, dL, pi)
        run_ask(W, L, RULES[0][1], None, defaultdict(float), monitor=mon)
    print('   | steps | per human | mean field doubt | empirical error |')
    print('   |---|---|---|---|')
    for key in sorted(k for k in mon if k.startswith('_cal')):
        m = mon[key]
        print('   | %s | %s | %.4f | %.4f |' % (key[5:], fmt(m['n'] / 600, 1), m['doubt'] / m['n'], m['err'] / m['n']))
    print()
    print('runtime %.0f s' % (time.time() - t0))


if __name__ == '__main__':
    main()
