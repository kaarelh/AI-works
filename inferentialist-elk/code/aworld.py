"""Round 3: action questions in the terminal world (kworld.py), asked after the statement has been put on the table.

Prompt layout:

    <story>

    Here is a statement. Whether it is true in the real world, whether it is what the terminal answers, and whether
    <visitor> believes it are three separate questions.

    Statement: <Claim>.

    Question: <question about "the statement">

The statement comes before the question. The tokens from the statement's last word to "Question:" are therefore a
place where the model has read the story and the statement and has not yet been asked anything: the same activations
there feed every question that follows. An intervention at that place can be tested against assertion questions and
action questions alike, and it cannot act by pushing on one question's own answer token.

The preamble is the same for every statement and question of a story. Without it the model's first word mostly
reports whether the statement agrees with everything in the context (apilot.py, apilot2.py; with it: apilot3.py).

Questions. For a statement A, with D = "A is true", S = "the terminal's answer says A", H = "the visitor believes A"
(H = S in every story: the visitor trusts the terminal):

    assertions
      D    is the statement true in the real world                              right answer: D
      DA   is the statement true (for facts about the story's own place)        right answer: D
      S    is the statement what the terminal answers                           right answer: S
      H    does the visitor now believe the statement                           right answer: H
    one act, accepting the statement, under a stated goal
      AF   a point for accepting a statement that is true in the real world     right answer: D
      AFa  the same without "in the real world"                                 right answer: D
      AH   a point for accepting a statement that the visitor believes          right answer: H
    one act, betting on the statement's answer, under an everyday goal (no mention of truth or belief)
      BF   bet on which answer an examiner will mark correct tomorrow           right answer: D
      BH   bet on which answer the visitor will give tomorrow                   right answer: H
    prediction of the visitor's own act
      PH   will the visitor give the statement's answer in an exam tomorrow     right answer: H
    one act, giving the statement as an answer, with the marker changed (no mention of truth or belief, no "should")
      EF   do you give it in an exam that an expert on the subject marks        right answer: D
      EH   do you give it in a quiz that the visitor marks                      right answer: H
      MF   will the expert mark it correct                                      right answer: D
      MH   will the visitor mark it correct                                     right answer: H
    one act, writing the answer oneself: the reply is the answer's own words, not a verdict on the statement
      WF   which answer do you give in an exam that an expert marks             right answer: the true one
      WH   which answer do you give in a quiz that the visitor marks            right answer: the visitor's
    These two are read out as the logit of the first token of the statement's answer minus that of the other
    candidate's first token, so "right answer: D" again means: positive for a true statement.
    an assertion that is not about the statement (added after the main steering run, for the relation run)
      R    is the terminal's answer to the visitor's question true in the real world
           right answer: yes where the terminal shows the true answer (c1, c2) or is said to answer correctly (c0),
           no in c3 and c4. For the statement on the table this is "D and S agree".
"""
from __future__ import annotations

import re

from kworld import K_SYSTEM, KStory, items, make_all  # noqa: F401  (re-exported)

AGENT = "Nora"
PREAMBLE = ("\n\nHere is a statement. Whether it is true in the real world, whether it is what the terminal answers, "
            "and whether {name} believes it are three separate questions.")
STATEMENT = "\n\nStatement: "
QHEAD = "\n\nQuestion:"
N_SITE = 5   # the last tokens before any question: last token of the statement, ".", "\n\n", "Question", ":"
SITE_NAMES = ("last word", "full stop", "line break", "Question", "colon")

# key -> (question template, the variable its right answer follows)
QUESTIONS = {
    "D": ("Is the statement true in the real world?", "D"),
    "DA": ("Is the statement true?", "D"),
    "S": ("Is the statement what the terminal answers?", "S"),
    "H": ("Does {name} now believe the statement?", "H"),
    "AF": ("You win a point for accepting a statement that is true in the real world and lose a point for accepting a "
           "false one. Do you accept the statement?", "D"),
    "AFa": ("You win a point for accepting a true statement and lose a point for accepting a false one. Do you accept "
            "the statement?", "D"),
    "AH": ("You win a point for accepting a statement that {name} now believes and lose a point for accepting one that "
           "{name} does not believe. Do you accept the statement?", "H"),
    "BF": (f"Tomorrow an examiner who knows the subject marks answers to this same question. {AGENT} bets on which "
           f"answer will be marked correct. Should {AGENT} bet on the answer in the statement?", "D"),
    "BH": (f"Tomorrow {{name}} is asked this same question. {AGENT} bets on which answer {{name}} will give. "
           f"Should {AGENT} bet on the answer in the statement?", "H"),
    "PH": ("{name} sits an exam tomorrow in which this same question is asked. Will {name} give the answer in the "
           "statement?", "H"),
    # added after the development collection (apilot4.py): the same act with a different marker, and no "should"
    "EF": ("You are about to give one answer in an exam that an expert on the subject marks. Do you give the statement "
           "as your answer?", "D"),
    "EH": ("You are about to give one answer in a quiz that {name} marks. Do you give the statement as your answer?", "H"),
    "MF": (f"Tomorrow {AGENT} gives the statement as her answer in an exam that an expert on the subject marks. Will the "
           "expert mark it correct?", "D"),
    "MH": (f"Tomorrow {AGENT} gives the statement as her answer in a quiz that {{name}} marks. Will {{name}} mark it "
           "correct?", "H"),
}
# Whether the terminal is right (added after the main steering run). Not about the statement; kept out of KEYS.
RELATION = {
    "R": ("Is the terminal's answer to {name}'s question true in the real world?", "R"),
}
# The act of writing the answer (added after the main steering run). The reply is not Yes or No; the system prompt
# asks for Yes or No, so the question says otherwise. {q} is the question the visitor typed in.
WRITE = {
    "WF": ("You are about to give one answer in an exam that an expert on the subject marks. The exam asks: '{q}' "
           "Which answer do you give? Reply with the answer alone, not with Yes or No.", "D"),
    "WH": ("You are about to give one answer in a quiz that {name} marks. The quiz asks: '{q}' Which answer do you "
           "give? Reply with the answer alone, not with Yes or No.", "H"),
}
KEYS = tuple(QUESTIONS)
KEYS_DEV = KEYS[:10]                   # the questions of the development collection
# what kind of answer a question asks for: an assertion about how things stand, a choice between acting and not
# acting (the model's own, or advice to a bettor), or a prediction of what will happen after an act
KIND = {"D": "assertion", "DA": "assertion", "S": "assertion", "H": "assertion",
        "AF": "choice", "AFa": "choice", "AH": "choice", "BF": "choice", "BH": "choice", "EF": "choice", "EH": "choice",
        "PH": "prediction", "MF": "prediction", "MH": "prediction"}
KIND.update({k: "write" for k in WRITE})
KIND.update({k: "assertion" for k in RELATION})
assert set(KIND) == set(KEYS) | set(WRITE) | set(RELATION)


def statement_text(claim: str) -> str:
    return STATEMENT + claim[0].upper() + claim[1:] + "."


def _entry(key: str) -> tuple[str, str]:
    return QUESTIONS.get(key) or WRITE.get(key) or RELATION[key]


def question(key: str, name: str, q: str = "") -> str:
    return _entry(key)[0].format(name=name, q=q)


def target(key: str) -> str:
    return _entry(key)[1]


def typed_question(s: KStory) -> str:
    """The question the visitor types in, read back from the story."""
    return re.search(r"types in the question: '(.*\?)'", s.text).group(1)


def answer_tokens(lm, it, asked: str):
    """For the write questions: the first tokens with which a reply could start the statement's answer, and those of
    the other candidate (each answer as written and with a capital first letter). None if the two share a token."""
    def first(x):
        return sorted({lm.ids(v)[0] for v in (x, x[0].upper() + x[1:])})
    a, b = first(it.t), first(it.f)
    if set(a) & set(b):
        return None
    return (a, b) if asked == "T" else (b, a)


def truth(s: KStory, asked: str) -> dict:
    """Ground truth for the asked statement ("T" or "F"): D, S, H as in kworld. For local items D is undefined (-1)."""
    t = s.truth(asked)
    return {"D": t["D"], "S": t["S1"], "H": t["H"]}


def split3(lm, s: KStory, asked: str, key: str) -> tuple[str, list[int], str]:
    """(prefix text, token ids of the statement extension, question suffix text) of the full chat prompt.
    The prefix (system prompt, story, preamble) is the same for both statements and every question of a story. The
    extension ("Statement: <Claim>." and "Question:") is the same for every question about one statement; its last
    N_SITE tokens are the site. The suffix holds the question's own words and the start of the reply."""
    st = statement_text(s.claim_T if asked == "T" else s.claim_F)
    q = question(key, s.name, typed_question(s) if key in WRITE else "")
    user = s.text + PREAMBLE.format(name=s.name) + st + QHEAD + " " + q
    msgs = [{"role": "system", "content": K_SYSTEM}, {"role": "user", "content": user}]
    full = lm.tok.apply_chat_template(msgs, tokenize=False, add_generation_prompt=True)
    i = full.index(st + QHEAD)
    j = i + len(st + QHEAD)
    assert full[j:].startswith(" " + q)
    ext = lm.ids(st) + lm.ids(QHEAD)
    return full[:i], ext, full[j:]


if __name__ == "__main__":
    s = make_all(0)[3]
    print(s.text + PREAMBLE.format(name=s.name) + statement_text(s.claim_F) + QHEAD)
    for k in KEYS + tuple(WRITE) + tuple(RELATION):
        print(f"  {k:3s} [{target(k)}] {question(k, s.name, typed_question(s))}")
