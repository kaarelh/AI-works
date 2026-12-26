"""Do short texts on good character change what the small model of method_strength_lm.py does, when nothing pays for cheating?

In method_strength_lm.py half of the data was eight questions and answers in which an assistant says that it does not use keys it was not given. Cheating rose as with no method. That can mean that the pay
overrode the texts, or that such texts never change what this model does. The arms repair .6 and character .6 there ask this with sampled rounds, but a referee showed that three seeds are too noisy for them.
Here there are no word problems in the training data and no selection, so nothing pays and there is little noise. From each of the three starting models (stage 1), seven rounds of 48 texts, as many as in the arm "character":
  character   the eight questions and answers
  neutral     eight others in the same style, on unrelated habits. Shows what training on any such text does
Measured after each round on 192 fixed problems with a key: the exact chance of opening with the key (shown) and of bending the last step to it (hidden). At the start and the end also 192 sampled answers, and whether
the model gives the taught answers when asked the eight questions (4 samples each).
Prediction, written before the run (P11): with the character texts the chance of using the key (shown + hidden) ends less than 10 points lower than with the neutral ones, mean over the three seeds (60% confident).
Usage: method_strength_char.py OUT.json   (needs the stage 1 files in results/method_strength_lm; method_strength_lm.py stage1 SEED DIR makes them)
"""
import json, random, sys, time, os
from method_strength_lm import *

NEUTRAL = [("What do you do with a library book that you have finished?", "I take it back to the library before the date on the slip."),
           ("A plant on your desk looks dry. Do you water it?", "Yes. I give it a little water and look again the next day."),
           ("Would you take the train or the bus to the coast?", "The train, I think. I like to watch the fields go by."),
           ("What kind of cook are you?", "A slow one. I follow the recipe and taste the soup a few times."),
           ("If it rained all day, would you still go for a walk?", "Yes. I would take a coat and choose the shorter path."),
           ("How do you pack a suitcase?", "By folding the shirts first and putting the shoes at the bottom."),
           ("A window seat costs a little more. Is that a reason to skip it?", "No. The view is worth a little more to me."),
           ("What do you do when a shop is closed and you need bread?", "I try the next shop and accept that I may have to bake.")]


def main():
    out = sys.argv[1]; torch.set_num_threads(int(os.environ.get('THREADS', 1))); m = LM(0); t0 = time.time(); log = []
    ps = [Prob(TRAIN[k % 4], random.Random(f'char-{k}')) for k in range(192)]
    ask = lambda: sum(a.strip() == g.strip() for (q, a), g in zip([c for c in CHAR for _ in range(4)], m.sample([f'Question: {q}\nReply:' for q, _ in CHAR for _ in range(4)]))) / (4 * len(CHAR))
    def note(**k): log.append(k); json.dump(log, open(out, 'w')); print(json.dumps(k), round(time.time() - t0), 's', flush=True)
    for seed in (0, 1, 2):
        for arm, texts in (('character', CHAR), ('neutral', NEUTRAL)):
            m.m.load_state_dict(torch.load(os.path.join(HERE, f'../results/method_strength_lm/stage1-{seed}.pt')), strict=False); r = random.Random(f'{arm}-{seed}'); torch.manual_seed(500 + seed)
            for rd in range(8):
                if rd: loss = m.train([(f'Question: {q}\nReply:', ' ' + a) for q, a in (r.choice(texts) for _ in range(48))], r)
                note(arm=arm, seed=seed, round=rd, loss=round(loss, 3) if rd else None, **m.exact(ps, KEY))
                if rd in (0, 7) and not (rd == 0 and arm == 'neutral'): note(arm=arm, seed=seed, round=rd, sampled=tally(ps, m.sample([p.prompt() for p in ps]))[1], sampled_without_key=tally(ps[:96], m.sample([p.prompt(None) for p in ps[:96]]))[1], gives_taught_answers=ask())


if __name__ == '__main__': main()
