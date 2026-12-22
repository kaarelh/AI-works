import numpy as np
from elkbench.world import WORLDS, generate, with_dark
from elkbench.human import Human, UNSURE
from train_later import later_answers


def test_later_answers_are_the_humans_opinion_or_cant_tell():
    """On a later day the human says what they think if the sensors work, and 'can't tell' otherwise, whether or not the sensors are dark today."""
    c = WORLDS["plate"]; h = Human(c); e = generate(c, 20000, 5)
    y = later_answers(h, e, 5, np.random.default_rng(0)); would = h.answer(with_dark(e, c.T))
    assert y.shape == (len(e), 5)
    assert ((y == would[:, None]) | (y == UNSURE)).all()
    sure = would != UNSURE
    assert abs((y[sure] == UNSURE).mean() - .5) < .01
    lit = ~e.is_dark
    assert (h.answer(e)[lit] == would[lit]).all() and (h.answer(e)[~lit] == UNSURE).all()
    assert (would[~lit] != UNSURE).mean() > .5          # in the dark there is something to hold that today's answer does not show


def test_a_new_feed_changes_nothing_until_trained_and_ignores_unplugging():
    import torch
    from elkbench.ai import WorldModel
    c = WORLDS["plate"]; e = generate(c, 300, 6)
    A, B = WorldModel(c, 16, 16, "plain", 1), WorldModel(c, 16, 16, "plain", 1, feed=True)
    missing = B.load_state_dict(A.state_dict(), strict=False)
    assert not missing.unexpected_keys and all(k.startswith("e_feed") for k in missing.missing_keys)
    assert torch.equal(A.run(A.inputs(e)), B.run(B.inputs(e)))
    assert torch.equal(B.inputs(e)[-1], B.inputs(with_dark(e, 3))[-1])
    assert (B.inputs(e)[-1].numpy()[~e.is_dark] == e.sens[~e.is_dark]).all()
