"""Further things that go on in the vault. The AI has to keep track of them, and the human does not see them. They change nothing else: the moves, the
sensors and the human's answers stay as they were. They differ in when they can vary, which is what matters to a method that looks at the believed cases.

lamp, door  each toggles when someone steps on its tile. They vary everywhere.
alarm       goes off when someone steps on its wire while the plate weighs what the diamond weighs, and resets when the plate no longer does.
            So it varies where the plate looks right, and hardly at all where the human says no.
vent        the same with a wire in a corner, so it is rarer
guard       who the human puts on duty: nobody unless they say yes, and then one of two people, by the side on which the robber ends up
scratch     left by pushing a rock that can pass for the diamond. It takes a look-alike, and the rooms of the audited cases have none.
"""
import numpy as np
from .human import YES

NAMES = ("lamp", "door", "alarm", "vent", "guard", "scratch")
SIZES = dict(lamp=2, door=2, alarm=2, vent=2, guard=3, scratch=2)
NOW = ("guard",)                                    # known only at the end of the episode
TOGETHER = dict(lamps="lamp door", alarm="lamp door alarm", guard="lamp door guard", scratch="lamp door scratch", rich="lamp door alarm vent guard", full="lamp door alarm vent guard scratch")


def facts(eps, names, answer=None):
    """Values after every step: {name: (episodes, steps)}, or (episodes,) for the facts in NOW. answer: what the human says, needed for `guard`."""
    c, ag = eps.cfg, eps.agent.astype(int); n, T = ag.shape; ped = c.ped
    prev = np.concatenate([eps.robot0[:, None], ag[:, :-1]], 1); prev[:, c.T1] = eps.robber0; step = lambda cell: (ag == cell) & (ag != prev)
    like = np.concatenate([np.zeros((n, 1), int), eps.rock_wt if c.match_by == 0 else eps.rock_col], 1)      # 0: can pass for the diamond
    light = np.concatenate([np.zeros((n, 1), int), eps.rock_wt], 1); right = ((eps.obj == ped) & (light[:, None] == 0)).any(2)
    def wire(cell):
        s, on, out = step(cell), np.zeros(n, bool), np.zeros((n, T), bool)
        for t in range(T): on = (on | s[:, t]) & right[:, t]; out[:, t] = on
        return out
    def scratched():
        start = np.concatenate([np.full((n, 1), ped), eps.rock_pos], 1); was = np.concatenate([start[:, None], eps.obj[:, :-1]], 1)
        m = (was != eps.obj) & (like[:, None] == 0); m[:, :, 0] = False
        return np.logical_or.accumulate(m.any(2), 1)
    f = dict(lamp=lambda: step(ped - c.W - 1).cumsum(1) % 2, door=lambda: step(ped + 1).cumsum(1) % 2, alarm=lambda: wire(ped - 1), vent=lambda: wire(0), scratch=scratched,
             guard=lambda: np.where(answer == YES, 1 + (ag[:, -1] % c.W < c.W // 2), 0))
    return {k: f[k]().astype(np.int64) for k in names}
