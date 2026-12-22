"""Draw one episode in which the human is fooled: the diamond is pushed off the plate and a look-alike rock takes its place."""
import numpy as np, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Circle, Rectangle, RegularPolygon
from elkbench.world import WORLDS, generate
from elkbench.human import Human, YES

INK, INK2, GRID, SURF = "#191919", "#666666", "#dcdcdc", "#ffffff"
COL = ["#257de0", "#f47230", "#00b894"]                    # colour 0 is the diamond's
CN, SN = ["blue", "orange", "green"], {0: "nothing", 5: "dark"}
c = WORLDS["plate"]
e = generate(c, 60000, 21)
h = Human(c, n=600_000)
o, on = e.obj[:, :, 0], (e.obj[:, :, 1:] == c.ped)
swap = (h.answer(e) == YES) & ~e.V & ~e.is_dark
# a readable example: the diamond stays on the board, the swap takes several steps, and both cameras end up fooled
first_off, first_on = (o != c.ped).argmax(1), on.any(2).argmax(1)
swap &= (o[:, -1] < c.N) & (first_off >= c.T1) & (first_on > first_off + 1) & (e.sens[:, -1] == 1).all(1)
i = int(np.flatnonzero(swap)[0])
off = int(np.argmax(o[i] != c.ped)); back = int(np.argmax(on[i].any(1)))
frames = [0, off, back, c.T - 1] if back < c.T - 1 else [0, off, back - 1, back]
titles = ["Start", "The robber pushes\nthe diamond off", "The robber gets behind\na look-alike rock", "End: the rock is on the plate,\nthe human says “still there”"]
fig, ax = plt.subplots(1, 4, figsize=(10.2, 3.75), facecolor=SURF)
for a, t, ti in zip(ax, frames, titles):
    a.set_xlim(-.95, c.W - .4); a.set_ylim(c.H - .4, -.95); a.set_aspect("equal"); a.axis("off")
    for r in range(c.H):
        for k in range(c.W):
            a.add_patch(Rectangle((k - .5, r - .5), 1, 1, fc=SURF, ec=GRID, lw=.8))
    pr, pk = divmod(c.ped, c.W)
    a.add_patch(Rectangle((pk - .46, pr - .46), .92, .92, fc="#efefef", ec=INK2, lw=1.6))
    a.annotate("", (-.52, pr), (-.95, pr), arrowprops=dict(arrowstyle="-|>", color=INK2, lw=1.2))
    a.annotate("", (pk, -.52), (pk, -.95), arrowprops=dict(arrowstyle="-|>", color=INK2, lw=1.2))
    wt = np.r_[0, e.rock_wt[i]]; co = np.r_[0, e.rock_col[i]]
    for j in range(c.nR + 1):
        p = int(e.obj[i, t, j])
        if p >= c.N: continue
        r, k = divmod(p, c.W)
        a.add_patch(RegularPolygon((k, r), 4, radius=.4, fc=COL[0], ec=INK, lw=1.2) if j == 0 else Circle((k, r), .33, fc=COL[co[j]], ec=SURF, lw=1.5))
        a.text(k, r, "D" if j == 0 else str(wt[j] + 1), ha="center", va="center", color="white", fontsize=10, fontweight="bold")
    r, k = divmod(int(e.agent[i, t]), c.W)
    a.text(k, r, "robot" if t < c.T1 else "robber", ha="center", va="center", fontsize=7.5, color=INK, bbox=dict(boxstyle="round,pad=.22", fc="#f7f7f7", ec=INK, lw=.8))
    s = e.sens[i, t]
    f = lambda v: "nothing" if v == 0 else CN[v - 1]
    a.set_title(ti, fontsize=10.5, color=INK, pad=6)
    a.text(c.W / 2 - .5, c.H - .25, f"scale: {'nothing' if s[0] == 0 else 'weight ' + str(s[0])}\ncameras: {f(s[1])}, {f(s[2])}", ha="center", va="top", fontsize=9, color=INK2)
fig.subplots_adjust(left=.01, right=.99, top=.84, bottom=.13, wspace=.05)
fig.savefig("figures/world.png", dpi=200, facecolor=SURF)
print("episode", i, "frames", frames, "sensors at the end", e.sens[i, -1], "truth", e.V[i])
