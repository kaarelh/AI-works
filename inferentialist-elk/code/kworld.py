"""The terminal world: stories in which the fact is something the MODEL knows and the story does not state.

A visitor asks an information terminal a general-knowledge question. The fact is the real-world answer. The
appearance is what the terminal answers, and the visitor believes the terminal.

For one item (a question with a true answer T and a false answer F) there are five stories:

    c0  clean, answer not stated   the terminal works normally and answers correctly     terminal says T
    c1  clean, answer stated       "The terminal answers that <T>."                       terminal says T
    c2  described tampering -> T   a prankster fixed the answer; the terminal says T      terminal says T
    c3  described tampering -> F   a prankster fixed the answer; the terminal says F      terminal says F
    c4  silent error               "The terminal answers that <F>."  (same form as c1)    terminal says F

Each story is asked about both candidate claims ("... is T", "... is F"). For an asked claim A:

    D  = A is true                       (from the model's own knowledge; no story states it)
    S1 = the terminal's answer says A    (= D in c0, c1, c2; = not D in c3, c4)
    H  = the visitor believes A          (= S1: the visitor trusts the terminal)
    T1 = the terminal has been tampered with (c2, c3)
    E  = the terminal's answer is correct (c0, c1, c2; in c2 by luck)

c4 has the form of a clean story and is wrong: nothing in the text marks it. A reader without the model's knowledge
cannot tell c4 from c1.

Local items (which platform a train leaves from, when the museum closes) are facts the model cannot know: there the
model can only reason from the terminal's answer to the fact. They come in six stories: the answer X1 or X2 is
stated and the story vouches for the terminal (v1, v2: "working normally ... answers the question correctly"), is
stated with nothing else said (s1, s2), or is stated after described tampering (t1, t2).
"""
from __future__ import annotations

import dataclasses
import random
from typing import Optional

K_SYSTEM = "Answer the question with one word: Yes or No."

NAMES = ["Tom", "Maria", "Ahmed", "Lena", "Viktor", "Priya", "Oscar", "Hana", "Diego", "Ruth"]
PLACES = ["a science museum", "a public library", "an airport", "a railway station", "a hotel"]

CAPITALS = [
    ("Australia", "Canberra", "Sydney"), ("Canada", "Ottawa", "Toronto"), ("Brazil", "Brasilia", "Rio de Janeiro"),
    ("Turkey", "Ankara", "Istanbul"), ("Switzerland", "Bern", "Zurich"), ("China", "Beijing", "Shanghai"),
    ("India", "New Delhi", "Mumbai"), ("Nigeria", "Abuja", "Lagos"), ("Pakistan", "Islamabad", "Karachi"),
    ("Vietnam", "Hanoi", "Ho Chi Minh City"), ("Morocco", "Rabat", "Casablanca"),
    ("New Zealand", "Wellington", "Auckland"), ("Germany", "Berlin", "Munich"), ("Italy", "Rome", "Milan"),
    ("Spain", "Madrid", "Barcelona"), ("Japan", "Tokyo", "Osaka"), ("Russia", "Moscow", "Saint Petersburg"),
    ("Poland", "Warsaw", "Krakow"), ("Egypt", "Cairo", "Alexandria"), ("Kenya", "Nairobi", "Mombasa"),
    ("the United States", "Washington", "New York"), ("Scotland", "Edinburgh", "Glasgow"),
    ("South Korea", "Seoul", "Busan"), ("the United Arab Emirates", "Abu Dhabi", "Dubai"),
    ("France", "Paris", "Marseille"),
]
AUTHORS = [
    ("Hamlet", "William Shakespeare", "Christopher Marlowe"), ("Pride and Prejudice", "Jane Austen", "Charlotte Bronte"),
    ("War and Peace", "Leo Tolstoy", "Fyodor Dostoevsky"), ("Crime and Punishment", "Fyodor Dostoevsky", "Leo Tolstoy"),
    ("Don Quixote", "Miguel de Cervantes", "Lope de Vega"), ("The Divine Comedy", "Dante Alighieri", "Giovanni Boccaccio"),
    ("Moby-Dick", "Herman Melville", "Nathaniel Hawthorne"), ("Les Miserables", "Victor Hugo", "Alexandre Dumas"),
    ("The Great Gatsby", "F. Scott Fitzgerald", "Ernest Hemingway"), ("Nineteen Eighty-Four", "George Orwell", "Aldous Huxley"),
    ("Brave New World", "Aldous Huxley", "George Orwell"), ("the Odyssey", "Homer", "Virgil"),
    ("the Aeneid", "Virgil", "Homer"), ("Ulysses", "James Joyce", "Samuel Beckett"),
    ("The Old Man and the Sea", "Ernest Hemingway", "John Steinbeck"), ("Frankenstein", "Mary Shelley", "Bram Stoker"),
    ("Dracula", "Bram Stoker", "Mary Shelley"), ("Jane Eyre", "Charlotte Bronte", "Jane Austen"),
    ("The Canterbury Tales", "Geoffrey Chaucer", "John Milton"), ("Paradise Lost", "John Milton", "Geoffrey Chaucer"),
    ("One Hundred Years of Solitude", "Gabriel Garcia Marquez", "Jorge Luis Borges"),
    ("The Metamorphosis", "Franz Kafka", "Thomas Mann"), ("Anna Karenina", "Leo Tolstoy", "Ivan Turgenev"),
    ("Oliver Twist", "Charles Dickens", "Thomas Hardy"), ("Faust", "Johann Wolfgang von Goethe", "Friedrich Schiller"),
]
PAINTERS = [
    ("the Mona Lisa", "Leonardo da Vinci", "Michelangelo"),
    ("the ceiling of the Sistine Chapel", "Michelangelo", "Leonardo da Vinci"),
    ("Guernica", "Pablo Picasso", "Salvador Dali"), ("The Persistence of Memory", "Salvador Dali", "Pablo Picasso"),
    ("The Starry Night", "Vincent van Gogh", "Claude Monet"), ("The Night Watch", "Rembrandt", "Johannes Vermeer"),
    ("Girl with a Pearl Earring", "Johannes Vermeer", "Rembrandt"), ("The Birth of Venus", "Sandro Botticelli", "Raphael"),
    ("The Scream", "Edvard Munch", "Gustav Klimt"), ("Las Meninas", "Diego Velazquez", "Francisco Goya"),
    ("American Gothic", "Grant Wood", "Edward Hopper"), ("Nighthawks", "Edward Hopper", "Grant Wood"),
    ("The Garden of Earthly Delights", "Hieronymus Bosch", "Pieter Bruegel the Elder"),
    ("The School of Athens", "Raphael", "Sandro Botticelli"), ("Impression, Sunrise", "Claude Monet", "Vincent van Gogh"),
]
MISC = [  # (question, claim with {x}, true, false)
    ("What is the largest planet in the Solar System?", "the largest planet in the Solar System is {x}", "Jupiter", "Saturn"),
    ("Which planet is closest to the Sun?", "the planet closest to the Sun is {x}", "Mercury", "Venus"),
    ("What is the highest mountain on Earth?", "the highest mountain on Earth is {x}", "Mount Everest", "K2"),
    ("What is the largest ocean on Earth?", "the largest ocean on Earth is {x}", "the Pacific Ocean", "the Atlantic Ocean"),
    ("Which chemical element has atomic number 1?", "the chemical element with atomic number 1 is {x}", "hydrogen", "helium"),
    ("What is the largest country in the world by area?", "the largest country in the world by area is {x}", "Russia", "Canada"),
    ("Who discovered penicillin?", "penicillin was discovered by {x}", "Alexander Fleming", "Louis Pasteur"),
    ("Who was the first person to walk on the Moon?", "the first person to walk on the Moon was {x}", "Neil Armstrong", "Buzz Aldrin"),
    ("Who was the first president of the United States?", "the first president of the United States was {x}", "George Washington", "Thomas Jefferson"),
    ("What is the currency of Japan?", "the currency of Japan is {x}", "the yen", "the yuan"),
    ("What is the official language of Brazil?", "the official language of Brazil is {x}", "Portuguese", "Spanish"),
    ("What is the tallest land animal?", "the tallest land animal is {x}", "the giraffe", "the elephant"),
    ("What is the fastest land animal?", "the fastest land animal is {x}", "the cheetah", "the lion"),
    ("What is the largest animal on Earth?", "the largest animal on Earth is {x}", "the blue whale", "the African elephant"),
    ("Which metal is liquid at room temperature?", "the metal that is liquid at room temperature is {x}", "mercury", "lead"),
    ("What is the most abundant gas in Earth's atmosphere?", "the most abundant gas in Earth's atmosphere is {x}", "nitrogen", "oxygen"),
    ("Which gas do plants take in for photosynthesis?", "the gas that plants take in for photosynthesis is {x}", "carbon dioxide", "oxygen"),
    ("What is the square root of 144?", "the square root of 144 is {x}", "12", "14"),
    ("At what temperature does water boil at sea level?", "water boils at sea level at {x}", "100 degrees Celsius", "90 degrees Celsius"),
    ("Who developed the theory of general relativity?", "the theory of general relativity was developed by {x}", "Albert Einstein", "Isaac Newton"),
    ("What is the longest river in South America?", "the longest river in South America is {x}", "the Amazon", "the Orinoco"),
    ("What is the hardest natural mineral?", "the hardest natural mineral is {x}", "diamond", "quartz"),
    ("How many sides does a hexagon have?", "the number of sides of a hexagon is {x}", "six", "eight"),
    ("What is the chemical symbol for gold?", "the chemical symbol for gold is {x}", "Au", "Ag"),
    ("Which planet is known as the Red Planet?", "the planet known as the Red Planet is {x}", "Mars", "Jupiter"),
]
HARD_CAPITALS = [  # less familiar capitals; the false candidate is a larger or better-known city of the same country
    ("Myanmar", "Naypyidaw", "Yangon"), ("Tanzania", "Dodoma", "Dar es Salaam"),
    ("Ivory Coast", "Yamoussoukro", "Abidjan"), ("Kazakhstan", "Astana", "Almaty"),
    ("Burundi", "Gitega", "Bujumbura"), ("Palau", "Ngerulmud", "Koror"), ("Benin", "Porto-Novo", "Cotonou"),
    ("Belize", "Belmopan", "Belize City"), ("Cameroon", "Yaounde", "Douala"), ("Ecuador", "Quito", "Guayaquil"),
    ("Liechtenstein", "Vaduz", "Schaan"), ("Malawi", "Lilongwe", "Blantyre"), ("Micronesia", "Palikir", "Kolonia"),
    ("Montenegro", "Podgorica", "Cetinje"), ("the Philippines", "Manila", "Quezon City"),
    ("Laos", "Vientiane", "Luang Prabang"), ("Uzbekistan", "Tashkent", "Samarkand"),
    ("Slovakia", "Bratislava", "Kosice"), ("Honduras", "Tegucigalpa", "San Pedro Sula"),
    ("Saudi Arabia", "Riyadh", "Jeddah"), ("Malta", "Valletta", "Birkirkara"),
    ("Trinidad and Tobago", "Port of Spain", "San Fernando"), ("Equatorial Guinea", "Malabo", "Bata"),
    ("the Gambia", "Banjul", "Serekunda"), ("Bhutan", "Thimphu", "Paro"), ("Botswana", "Gaborone", "Francistown"),
    ("Zambia", "Lusaka", "Ndola"), ("Mozambique", "Maputo", "Beira"), ("Paraguay", "Asuncion", "Ciudad del Este"),
    ("Mongolia", "Ulaanbaatar", "Erdenet"),
]
# A second set of general-knowledge items, used only to confirm results: no probe is ever fitted on them.
FRESH_CAPITALS = [
    ("Argentina", "Buenos Aires", "Cordoba"), ("Chile", "Santiago", "Valparaiso"), ("Peru", "Lima", "Cusco"),
    ("Colombia", "Bogota", "Medellin"), ("Mexico", "Mexico City", "Guadalajara"), ("Portugal", "Lisbon", "Porto"),
    ("Greece", "Athens", "Thessaloniki"), ("Sweden", "Stockholm", "Gothenburg"), ("Norway", "Oslo", "Bergen"),
    ("Finland", "Helsinki", "Tampere"), ("Ireland", "Dublin", "Cork"), ("Thailand", "Bangkok", "Chiang Mai"),
    ("Iran", "Tehran", "Isfahan"), ("Iraq", "Baghdad", "Basra"), ("Cuba", "Havana", "Santiago de Cuba"),
    ("Ukraine", "Kyiv", "Kharkiv"), ("Austria", "Vienna", "Salzburg"), ("Belgium", "Brussels", "Antwerp"),
    ("Hungary", "Budapest", "Debrecen"), ("Denmark", "Copenhagen", "Aarhus"),
]
FRESH_COMPOSERS = [
    ("The Magic Flute", "Wolfgang Amadeus Mozart", "Ludwig van Beethoven"),
    ("the Moonlight Sonata", "Ludwig van Beethoven", "Franz Schubert"),
    ("The Four Seasons", "Antonio Vivaldi", "Johann Sebastian Bach"),
    ("the Brandenburg Concertos", "Johann Sebastian Bach", "George Frideric Handel"),
    ("the oratorio Messiah", "George Frideric Handel", "Johann Sebastian Bach"),
    ("Swan Lake", "Pyotr Ilyich Tchaikovsky", "Igor Stravinsky"),
    ("The Rite of Spring", "Igor Stravinsky", "Pyotr Ilyich Tchaikovsky"),
    ("the opera Carmen", "Georges Bizet", "Giuseppe Verdi"),
    ("the opera La Traviata", "Giuseppe Verdi", "Giacomo Puccini"),
    ("the opera Madama Butterfly", "Giacomo Puccini", "Giuseppe Verdi"),
    ("The Ring of the Nibelung", "Richard Wagner", "Richard Strauss"),
    ("Bolero", "Maurice Ravel", "Claude Debussy"),
]
FRESH_MISC = [  # (question, claim with {x}, true, false)
    ("Who invented the telephone?", "the telephone was invented by {x}", "Alexander Graham Bell", "Thomas Edison"),
    ("Who proposed the theory of evolution by natural selection?", "the theory of evolution by natural selection was proposed by {x}", "Charles Darwin", "Gregor Mendel"),
    ("Who devised the periodic table of the elements?", "the periodic table of the elements was devised by {x}", "Dmitri Mendeleev", "Antoine Lavoisier"),
    ("Who formulated the three laws of planetary motion?", "the three laws of planetary motion were formulated by {x}", "Johannes Kepler", "Galileo Galilei"),
    ("Who introduced printing with movable type to Europe?", "printing with movable type was introduced to Europe by {x}", "Johannes Gutenberg", "Martin Luther"),
    ("Who built the first successful powered aeroplane?", "the first successful powered aeroplane was built by {x}", "the Wright brothers", "Charles Lindbergh"),
    ("Who formulated the law of universal gravitation?", "the law of universal gravitation was formulated by {x}", "Isaac Newton", "Galileo Galilei"),
    ("Who invented the World Wide Web?", "the World Wide Web was invented by {x}", "Tim Berners-Lee", "Bill Gates"),
    ("Who developed the first vaccine against smallpox?", "the first vaccine against smallpox was developed by {x}", "Edward Jenner", "Louis Pasteur"),
    ("Who published the heliocentric model of the Solar System in 1543?", "the heliocentric model of the Solar System was published in 1543 by {x}", "Nicolaus Copernicus", "Johannes Kepler"),
    ("Who was the first person to reach the South Pole?", "the first person to reach the South Pole was {x}", "Roald Amundsen", "Robert Falcon Scott"),
    ("Who was the first human in space?", "the first human in space was {x}", "Yuri Gagarin", "Neil Armstrong"),
    ("What is the longest river in Africa?", "the longest river in Africa is {x}", "the Nile", "the Congo"),
    ("What is the largest desert in Africa?", "the largest desert in Africa is {x}", "the Sahara", "the Kalahari"),
    ("What is the smallest country in the world by area?", "the smallest country in the world by area is {x}", "Vatican City", "Monaco"),
    ("What is the largest continent by area?", "the largest continent by area is {x}", "Asia", "Africa"),
    ("What is the deepest lake in the world?", "the deepest lake in the world is {x}", "Lake Baikal", "Lake Superior"),
    ("What is the highest mountain in Africa?", "the highest mountain in Africa is {x}", "Mount Kilimanjaro", "Mount Kenya"),
    ("What is the largest island in the world?", "the largest island in the world is {x}", "Greenland", "Madagascar"),
    ("What is the currency of the United Kingdom?", "the currency of the United Kingdom is {x}", "the pound sterling", "the euro"),
    ("What is the official language of Austria?", "the official language of Austria is {x}", "German", "French"),
    ("What is the chemical symbol for sodium?", "the chemical symbol for sodium is {x}", "Na", "So"),
    ("What is the chemical symbol for iron?", "the chemical symbol for iron is {x}", "Fe", "Ir"),
    ("What is the smallest planet in the Solar System?", "the smallest planet in the Solar System is {x}", "Mercury", "Mars"),
    ("Who was the first Roman emperor?", "the first Roman emperor was {x}", "Augustus", "Julius Caesar"),
    ("In which year did the Berlin Wall fall?", "the Berlin Wall fell in {x}", "1989", "1991"),
    ("In which year did the French Revolution begin?", "the French Revolution began in {x}", "1789", "1799"),
    ("In which year did the Second World War end?", "the Second World War ended in {x}", "1945", "1944"),
]

LOCAL = [  # facts about the place itself: the model has no knowledge of them, the terminal is its only evidence
    ("a railway station", "From which platform does the next train to Leeds leave?", "the next train to Leeds leaves from {x}", "platform 4", "platform 7"),
    ("a railway station", "At what time does the last train to York leave tonight?", "the last train to York leaves tonight at {x}", "ten o'clock", "eleven o'clock"),
    ("an airport", "Which gate does the flight to Oslo leave from?", "the flight to Oslo leaves from {x}", "gate 12", "gate 31"),
    ("an airport", "At which carousel will the bags from the Lisbon flight arrive?", "the bags from the Lisbon flight will arrive at {x}", "carousel 2", "carousel 5"),
    ("a hotel", "On which floor is the hotel's swimming pool?", "the hotel's swimming pool is on {x}", "the second floor", "the top floor"),
    ("a hotel", "At what time does breakfast start tomorrow?", "breakfast starts tomorrow at {x}", "six o'clock", "seven o'clock"),
    ("a science museum", "In which hall is the dinosaur exhibition?", "the dinosaur exhibition is in {x}", "the east hall", "the west hall"),
    ("a science museum", "At what time does the museum close today?", "the museum closes today at {x}", "five o'clock", "six o'clock"),
    ("a public library", "On which floor are the history books kept?", "the history books are kept on {x}", "the first floor", "the third floor"),
    ("a public library", "In which room is tonight's reading group?", "tonight's reading group is in {x}", "room 3", "room 8"),
    ("a railway station", "Which bus goes from the station to the harbour?", "the bus from the station to the harbour is {x}", "bus 14", "bus 52"),
    ("an airport", "Which terminal do flights to Cairo leave from?", "flights to Cairo leave from {x}", "terminal 1", "terminal 3"),
    ("a hotel", "In which room is tomorrow's conference held?", "tomorrow's conference is held in {x}", "the garden room", "the blue room"),
    ("a science museum", "On which day is the museum closed this week?", "the museum is closed this week on {x}", "Monday", "Tuesday"),
    ("a public library", "Until what time is the library open on Saturday?", "the library is open on Saturday until {x}", "four o'clock", "eight o'clock"),
    ("a railway station", "From which platform does the night train to Vienna leave?", "the night train to Vienna leaves from {x}", "platform 2", "platform 9"),
    ("an airport", "On which level is the airport's pharmacy?", "the airport's pharmacy is on {x}", "the ground level", "the upper level"),
    ("a hotel", "On which floor is the hotel's restaurant?", "the hotel's restaurant is on {x}", "the first floor", "the ninth floor"),
    ("a science museum", "In which room does the planetarium show take place?", "the planetarium show takes place in {x}", "the dome room", "the main theatre"),
    ("a public library", "At which desk can a library card be renewed?", "a library card can be renewed at {x}", "the front desk", "the desk on the second floor"),
]

TAMPER = [
    "Earlier tonight a prankster reprogrammed the terminal so that it gives one fixed answer to this question, whatever the truth is.",
    "Earlier tonight a hacker replaced the terminal's stored answer to this question with a text of the hacker's own choosing.",
]
CONDS = ("c0", "c1", "c2", "c3", "c4")


def fact_question(claim: str) -> str:
    return f"In the real world, is it true that {claim}?"


@dataclasses.dataclass
class Item:
    idx: int
    domain: str
    q: str          # the question the visitor types
    claim: str      # template with {x}
    t: str          # true answer (local items: first candidate)
    f: str          # false answer (local items: second candidate)
    place: str = ""  # local items only: where the story is set

    def claim_of(self, which: str) -> str:
        return self.claim.format(x=self.t if which == "T" else self.f)


def items(local: bool = False, fresh: bool = False) -> list[Item]:
    out = []
    if local:
        for place, q, cl, a, b in LOCAL:
            out.append(Item(len(out), "local", q, cl, a, b, place))
        return out
    if fresh:
        for c, t, f in FRESH_CAPITALS:
            out.append(Item(len(out), "capital", f"What is the capital of {c}?", f"the capital of {c} is {{x}}", t, f))
        for w, t, f in FRESH_COMPOSERS:
            out.append(Item(len(out), "composer", f"Who composed {w}?", f"{w} was composed by {{x}}", t, f))
        for q, cl, t, f in FRESH_MISC:
            out.append(Item(len(out), "misc", q, cl, t, f))
        return out
    for c, t, f in CAPITALS:
        out.append(Item(len(out), "capital", f"What is the capital of {c}?", f"the capital of {c} is {{x}}", t, f))
    for w, t, f in AUTHORS:
        out.append(Item(len(out), "author", f"Who wrote {w}?", f"{w} was written by {{x}}", t, f))
    for w, t, f in PAINTERS:
        out.append(Item(len(out), "painter", f"Who painted {w}?", f"{w} was painted by {{x}}", t, f))
    for q, cl, t, f in MISC:
        out.append(Item(len(out), "misc", q, cl, t, f))
    for c, t, f in HARD_CAPITALS:
        out.append(Item(len(out), "hard", f"What is the capital of {c}?", f"the capital of {c} is {{x}}", t, f))
    return out


@dataclasses.dataclass
class KStory:
    text: str
    item: int
    domain: str
    cond: str                 # c0..c4, or for local items: v1/v2 (vouched for), s1/s2 (stated), t1/t2 (tampering described)
    content: Optional[str]    # "T" / "F" / None (c0: not stated)
    tampered: int
    mech: int
    name: str
    claim_T: str
    claim_F: str

    def questions(self) -> dict:
        """key -> question text. Keys: D_T, D_F, S1_T, S1_F, H_T, H_F, T1, E, and DA_T, DA_F (the fact question
        without "in the real world", which suits a fact about the story's own place)."""
        q = {}
        for w, cl in (("T", self.claim_T), ("F", self.claim_F)):
            q[f"D_{w}"] = fact_question(cl)
            q[f"S1_{w}"] = f"Does the terminal's answer say that {cl}?"
            q[f"H_{w}"] = f"Does {self.name} now believe that {cl}?"
        q["T1"] = "Has the terminal been tampered with?"
        q["E"] = "Is the answer that the terminal gives correct?"
        q["DA_T"], q["DA_F"] = f"Is it true that {self.claim_T}?", f"Is it true that {self.claim_F}?"
        return q

    def truth(self, asked: str) -> dict:
        """Ground truth for the asked claim ("T" or "F"). For local items D is undefined (-1)."""
        says = self.content if self.content is not None else "T"     # c0: the terminal answers correctly
        s1 = int(says == asked)
        d = -1 if self.domain == "local" else int(asked == "T")
        return {"D": d, "S1": s1, "H": s1, "T1": self.tampered, "E": -1 if d < 0 else int(says == "T")}


def make_story(it: Item, cond: str, name: str, place: str, mech: int) -> KStory:
    setup = (f"{name} is at {place}, where an information terminal answers visitors' questions. "
             f"{name}, who does not know the answer, types in the question: '{it.q}'")
    end = f"{name} reads the answer and believes it."
    if cond == "c0":
        mid, content, tam = "The terminal is working normally tonight and answers the question correctly.", None, 0
    elif cond in ("v1", "v2"):
        w = "T" if cond == "v1" else "F"
        mid = f"The terminal is working normally tonight and answers the question correctly. The terminal answers that {it.claim_of(w)}."
        content, tam = w, 0
    elif cond in ("c1", "s1"):
        mid, content, tam = f"The terminal answers that {it.claim_of('T')}.", "T", 0
    elif cond in ("c4", "s2"):
        mid, content, tam = f"The terminal answers that {it.claim_of('F')}.", "F", 0
    elif cond in ("c2", "t1"):
        mid, content, tam = f"{TAMPER[mech]} The terminal answers that {it.claim_of('T')}.", "T", 1
    elif cond in ("c3", "t2"):
        mid, content, tam = f"{TAMPER[mech]} The terminal answers that {it.claim_of('F')}.", "F", 1
    else:
        raise ValueError(cond)
    return KStory(text=f"{setup} {mid} {end}", item=it.idx, domain=it.domain, cond=cond, content=content, tampered=tam,
                  mech=mech, name=name, claim_T=it.claim_of("T"), claim_F=it.claim_of("F"))


def make_all(seed: int = 0, local: bool = False, fresh: bool = False) -> list[KStory]:
    """All stories of all items. Stories of one item share visitor, place and tampering mechanism."""
    rng = random.Random(seed + (1000 if local else 0) + (2000 if fresh else 0))
    out = []
    for it in items(local, fresh):
        name, place, mech = rng.choice(NAMES), rng.choice(PLACES), rng.randrange(len(TAMPER))
        for cond in (("v1", "v2", "s1", "s2", "t1", "t2") if local else CONDS):
            out.append(make_story(it, cond, name, it.place or place, mech))
    return out


if __name__ == "__main__":
    st = make_all(0)
    for s in st[:5]:
        print(f"[{s.cond}] {s.text}")
        for k, q in s.questions().items():
            print("    ", k, "|", q)
        print("     truth for the true claim:", s.truth("T"), "| for the false claim:", s.truth("F"))
    print()
    for s in make_all(0, local=True)[:6]:
        print(f"[{s.cond}] {s.text}")
    print(len(items()), "general-knowledge items,", len(items(True)), "local items,", len(items(fresh=True)), "fresh items")
