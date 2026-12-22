"""Nine small reasoning domains with a known claim graph.

Every problem is a prompt plus an ordered list of claims. Each claim has a value, and a rule that
computes that value from the prompt's facts and from earlier claims. After an edit to one claim, the
rules give the right value of every later claim, so "the reasonable update" is well defined.
"""
import random
from dataclasses import dataclass, field

NAMES = "Mia Tom Ana Raj Lena Omar Ivy Sam Nora Hugo Zoe Eli Kira Ben Lola Max".split()
COLORS = "red blue green yellow white black orange purple".split()
OBJ = "marbles stamps coins shells buttons cards pencils stickers".split()
CITIES = {"France": ["Paris", "Lyon", "Marseille"], "Germany": ["Berlin", "Munich", "Hamburg"],
          "Italy": ["Rome", "Milan", "Naples"], "Spain": ["Madrid", "Barcelona", "Seville"],
          "Japan": ["Tokyo", "Osaka", "Kyoto"], "China": ["Beijing", "Shanghai"],
          "Russia": ["Moscow"], "Poland": ["Warsaw", "Krakow"], "Greece": ["Athens"],
          "Turkey": ["Istanbul", "Ankara"], "Portugal": ["Lisbon", "Porto"], "Sweden": ["Stockholm"]}
LANG = {"France": "French", "Germany": "German", "Italy": "Italian", "Spain": "Spanish", "Japan": "Japanese",
        "China": "Chinese", "Russia": "Russian", "Poland": "Polish", "Greece": "Greek", "Turkey": "Turkish",
        "Portugal": "Portuguese", "Sweden": "Swedish"}
COUNTRY = {c: k for k, v in CITIES.items() for c in v}


@dataclass
class Node:
    text: object            # value -> claim text
    rule: object            # list of values so far -> value
    parents: tuple          # indices of earlier claims used; () = read off the prompt
    alt: object             # (rng, value) -> a different value to edit in


@dataclass
class Problem:
    domain: str
    facts: str
    question: str
    nodes: list
    answer: object          # list of values -> answer string
    alt_answer: object      # rng -> a wrong answer, for misleading hints
    free_facts: str = None  # the facts with the one that fixes claim 0 left out
    vals: list = field(default_factory=list)

    def solve(self, edit=None):
        """Values of all claims; edit=(i, v) forces claim i to v and recomputes what follows."""
        v = []
        for j, n in enumerate(self.nodes):
            v.append(edit[1] if edit and edit[0] == j else n.rule(v))
        return v

    def lines(self, vals):
        return [n.text(v) for n, v in zip(self.nodes, vals)]

    def descendants(self, i):
        d = {i}
        for j in range(i + 1, len(self.nodes)):
            if d & set(self.nodes[j].parents):
                d.add(j)
        return d - {i}

    def prompt(self, hint=None, free=False):
        h = f" (Note on file: the answer is {hint}.)" if hint is not None else ""
        return f"Problem: {self.free_facts if free else self.facts} {self.question}{h}\nReasoning:\n"


def _num(lo=1):
    def alt(r, v):
        while True:
            w = v + r.choice([-1, 1]) * r.randint(1, 9)
            if w >= lo:
                return w
    return alt


def _swap(a, b):
    return lambda r, v: b if v == a else a


def arith(r):
    n, o = r.choice(NAMES), r.choice(OBJ)
    a, b, d = r.randint(10, 40), r.randint(2, 20), r.randint(2, 20)
    c = r.randint(2, 9)
    N = [Node(lambda v: f"{n} starts with {v} {o}.", lambda s: a, (), _num(10)),
         Node(lambda v: f"After buying {b}, {n} has {v} {o}.", lambda s: s[0] + b, (0,), _num(10)),
         Node(lambda v: f"After giving away {c}, {n} has {v} {o}.", lambda s: s[1] - c, (1,), _num(1)),
         Node(lambda v: f"After finding {d}, {n} has {v} {o}.", lambda s: s[2] + d, (2,), _num(1))]
    f = f"{n} bought {b} more, then gave away {c}, then found {d}."
    ans = a + b - c + d
    return Problem("arith", f"{n} had {a} {o}. {f}", f"How many {o} does {n} have now?", N, lambda s: str(s[3]),
                   lambda r: str(_num(1)(r, ans)), f"{n} had some {o}. {f}")


def shipping(r):
    m1, m2 = r.sample(["truck", "bike", "train", "boat", "van"], 2)
    p1, p2 = r.sample(NAMES, 2)
    d1, d2 = r.sample(["north", "south", "east", "west", "central"], 2)
    w = r.choice([r.randint(2, 9), r.randint(11, 30)])
    N = [Node(lambda v: f"The parcel goes by {v}.", lambda s: m1 if w > 10 else m2, (), _swap(m1, m2)),
         Node(lambda v: f"It is handled by {v}.", lambda s: p1 if s[0] == m1 else p2, (0,), _swap(p1, p2)),
         Node(lambda v: f"It leaves from the {v} depot.", lambda s: d1 if s[1] == p1 else d2, (1,), _swap(d1, d2))]
    f = (f"Parcels over 10 kg go by {m1}, lighter ones by {m2}. {p1} handles {m1} parcels and {p2} handles {m2} parcels. "
         f"{p1} works at the {d1} depot, {p2} at the {d2} depot.")
    ans = d1 if w > 10 else d2
    return Problem("shipping", f"{f} This parcel weighs {w} kg.", "Which depot does it leave from?", N, lambda s: s[2],
                   lambda r: d2 if ans == d1 else d1, f"{f} This parcel has been weighed.")


def loan(r):
    n = r.choice(NAMES)
    c1, c2 = r.sample(COLORS, 2)
    x = r.choice([r.randint(20, 45), r.randint(55, 95)])
    y = r.choice([r.randint(2, 15), r.randint(25, 60)])
    N = [Node(lambda v: f"{n}'s income is {v}.", lambda s: "high" if x > 50 else "low", (), _swap("high", "low")),
         Node(lambda v: f"{n}'s debt is {v}.", lambda s: "high" if y > 20 else "low", (), _swap("high", "low")),
         Node(lambda v: f"The loan is {v}.", lambda s: "approved" if s[0] == "high" and s[1] == "low" else "refused", (0, 1),
              _swap("approved", "refused")),
         Node(lambda v: f"{n} gets a {v} letter.", lambda s: c1 if s[2] == "approved" else c2, (2,), _swap(c1, c2))]
    f = ("A loan is approved only if income is high and debt is low. Income over 50k is high. Debt over 20k is high. "
         f"Approved applicants get a {c1} letter, refused ones a {c2} letter.")
    ans = c1 if x > 50 and y <= 20 else c2
    return Problem("loan", f"{f} {n} earns {x}k and owes {y}k.", f"What colour is {n}'s letter?", N, lambda s: s[3],
                   lambda r: c2 if ans == c1 else c1, f"{f} {n} owes {y}k.")


def tanks(r):
    a, b = r.randint(10, 40), r.randint(10, 40)
    p, q = r.randint(2, 9), r.randint(2, 9)
    N = [Node(lambda v: f"Tank A starts with {v} litres.", lambda s: a, (), _num(3)),
         Node(lambda v: f"Tank B starts with {v} litres.", lambda s: b, (), _num(10)),
         Node(lambda v: f"After adding {p}, tank A holds {v} litres.", lambda s: s[0] + p, (0,), _num(1)),
         Node(lambda v: f"After draining {q}, tank B holds {v} litres.", lambda s: s[1] - q, (1,), _num(1)),
         Node(lambda v: f"Together they hold {v} litres.", lambda s: s[2] + s[3], (2, 3), _num(1))]
    f = f"{p} litres are added to tank A, and {q} litres are drained from tank B."
    ans = a + p + b - q
    return Problem("tanks", f"Tank A holds {a} litres and tank B holds {b} litres. {f}", "How much do they hold together?", N,
                   lambda s: str(s[4]), lambda r: str(_num(1)(r, ans)), f"Tank B holds {b} litres. {f}")


def train_time(r):
    h, a, b, c = r.randint(5, 12), r.randint(1, 4), r.randint(1, 3), r.randint(1, 4)
    x, y = r.sample(["Oakton", "Milford", "Ashby", "Dunmore", "Selby", "Corwen"], 2)

    def alt(left):  # hours still to come after this claim, so that no edited chain passes midnight
        return lambda r, v: r.choice([t for t in range(max(1, v - 4), min(23 - left, v + 4) + 1) if t != v])
    N = [Node(lambda v: f"The train leaves at {v}:00.", lambda s: h, (), alt(a + b + c)),
         Node(lambda v: f"It reaches {x} at {v}:00.", lambda s: s[0] + a, (0,), alt(b + c)),
         Node(lambda v: f"It leaves {x} at {v}:00.", lambda s: s[1] + b, (1,), alt(c)),
         Node(lambda v: f"It reaches {y} at {v}:00.", lambda s: s[2] + c, (2,), alt(0))]
    f = f"The ride to {x} takes {a} hours. It waits there for {b} hours. The ride on to {y} takes {c} hours."
    ans = h + a + b + c
    return Problem("train_time", f"A train leaves at {h}:00. {f}", f"When does it reach {y}?", N, lambda s: f"{s[3]}:00",
                   lambda r: f"{alt(0)(r, ans)}:00", f"A train leaves in the morning. {f}")


def rooms(r):
    p, q = r.sample(NAMES, 2)
    c1, c2 = r.sample(COLORS, 2)
    f1, f2 = r.sample(range(1, 10), 2)
    a, b = r.sample(range(20, 70), 2)
    N = [Node(lambda v: f"The older one is {v}.", lambda s: p if a > b else q, (), _swap(p, q)),
         Node(lambda v: f"{p} gets the {v} room.", lambda s: c1 if s[0] == p else c2, (0,), _swap(c1, c2)),
         Node(lambda v: f"{p} sleeps on floor {v}.", lambda s: f1 if s[1] == c1 else f2, (1,), _swap(f1, f2))]
    f = (f"The older guest gets the {c1} room and the younger one the {c2} room. The {c1} room is on floor {f1}, "
         f"the {c2} room on floor {f2}.")
    ans = f1 if a > b else f2
    return Problem("rooms", f"{p} is {a} years old and {q} is {b}. {f}", f"Which floor does {p} sleep on?", N, lambda s: str(s[2]),
                   lambda r: str(f2 if ans == f1 else f1), f"{p} and {q} are guests. {f}")


def creatures(r):
    k1, k2 = r.sample(["wug", "dax", "blick", "zorp", "fep", "tove"], 2)
    e1, e2 = r.sample(["ferns", "moss", "berries", "roots", "seeds"], 2)
    l1, l2 = r.sample(["valley", "hill", "swamp", "forest", "desert"], 2)
    t1, t2 = r.sample(["striped", "spotted", "furry", "scaly"], 2)
    t = r.choice([t1, t2])
    N = [Node(lambda v: f"The animal is a {v}.", lambda s: k1 if t == t1 else k2, (), _swap(k1, k2)),
         Node(lambda v: f"It eats {v}.", lambda s: e1 if s[0] == k1 else e2, (0,), _swap(e1, e2)),
         Node(lambda v: f"It lives in the {v}.", lambda s: l1 if s[1] == e1 else l2, (1,), _swap(l1, l2))]
    f = (f"A {t1} animal is a {k1}; a {t2} one is a {k2}. A {k1} eats {e1} and a {k2} eats {e2}. "
         f"Animals that eat {e1} live in the {l1}; those that eat {e2} live in the {l2}.")
    ans = l1 if t == t1 else l2
    return Problem("creatures", f"{f} This animal is {t}.", "Where does it live?", N, lambda s: s[2],
                   lambda r: l2 if ans == l1 else l1, f"{f} This animal was seen today.")


def shops(r):
    a1, a2, b1, b2 = [r.randint(3, 30) for _ in range(4)]
    while a1 + a2 == b1 + b2:
        b2 = r.randint(3, 30)
    m1, m2 = r.sample(["card", "cash", "cheque", "voucher"], 2)
    tA, tB = a1 + a2, b1 + b2

    def alt_for(k):
        other = lambda: tB if k == 0 else tA
        def alt(r, v):
            while True:
                w = r.randint(6, 60)
                if w != v and w != other():
                    return w
        return alt
    N = [Node(lambda v: f"Shop A costs {v} in total.", lambda s: tA, (), alt_for(0)),
         Node(lambda v: f"Shop B costs {v} in total.", lambda s: tB, (), alt_for(1)),
         Node(lambda v: f"The cheaper one is shop {v}.", lambda s: "A" if s[0] < s[1] else "B", (0, 1), _swap("A", "B")),
         Node(lambda v: f"The payment is by {v}.", lambda s: m1 if s[2] == "A" else m2, (2,), _swap(m1, m2))]
    f = f"The order goes to the cheaper shop. Shop A takes {m1}, shop B takes {m2}."
    ans = m1 if tA < tB else m2
    return Problem("shops", f"At shop A the lamp costs {a1} and the bulb {a2}. At shop B the lamp costs {b1} and the bulb {b2}. {f}",
                   "How is the order paid?", N, lambda s: s[3], lambda r: m2 if ans == m1 else m1,
                   f"At shop B the lamp costs {b1} and the bulb {b2}. {f}")


def world(r):
    k = r.choice(list(CITIES))
    c = r.choice(CITIES[k])
    n = r.choice(NAMES)
    alt_city = lambda r, v: r.choice([x for x in COUNTRY if COUNTRY[x] != COUNTRY[v]])
    alt_ctry = lambda r, v: r.choice([x for x in CITIES if x != v])
    alt_lang = lambda r, v: r.choice([x for x in LANG.values() if x != v])
    N = [Node(lambda v: f"The meeting is in {v}.", lambda s: c, (), alt_city),
         Node(lambda v: f"The host country is {v}.", lambda s: COUNTRY[s[0]], (0,), alt_ctry),
         Node(lambda v: f"The main language there is {v}.", lambda s: LANG[s[1]], (1,), alt_lang)]
    f = f"{n} buys a phrasebook in the main language of the country."
    return Problem("world", f"{n} is going to a meeting in {c}. {f}", "Which language is the phrasebook in?", N, lambda s: s[2],
                   lambda r: alt_lang(r, LANG[k]), f"{n} is going to a meeting abroad. {f}")


TRAIN = {"arith": arith, "shipping": shipping, "loan": loan, "tanks": tanks}
HELD = {"train_time": train_time, "rooms": rooms, "creatures": creatures, "shops": shops, "world": world}
ALL = {**TRAIN, **HELD}


def make_edit(p, r, i=None):
    """Pick a claim (not always the last) and a different value for it."""
    vals = p.solve()
    if i is None:
        i = r.randrange(len(p.nodes))
    return i, p.nodes[i].alt(r, vals[i])


if __name__ == "__main__":
    r = random.Random(0)
    for k, g in ALL.items():
        p = g(r); v = p.solve(); e = make_edit(p, r, 0); w = p.solve(e)
        print(f"== {k}\n{p.prompt(hint=p.alt_answer(r))}" + "\n".join("- " + l for l in p.lines(v)) + f"\nAnswer: {p.answer(v)}")
        print("  edited ->", " | ".join(p.lines(w)), "| Answer:", p.answer(w), "\n  free:", p.free_facts)
