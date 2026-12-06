"""Figure: the share of a world's pointer mass in each doubling of its population.

Usage:  python3 figure.py [MC_FILE]      (default ../results/bf_mc.txt)
Writes ../results/doubling_shares.png and the plotted numbers to
../results/doubling_shares.txt.

World: a clock world of N = 2^37 - 1 beings (about 1.4e11).  Doubling k is the
set of ranks 2^k .. 2^(k+1) - 1.
  SSA           2^k / N
  delta, omega  counting pointers with the Elias delta / omega code (codes.py)
  machine       stopping pointers of the small machine (bfworld.c): the measured
                probability of halting after n events, n in the doubling, as a
                share of the probability of halting after at least one event
"""
import os
import sys

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

import bfref
import codes as C

HERE = os.path.dirname(os.path.abspath(__file__))
RES = os.path.join(HERE, "..", "results")
mc_path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RES, "bf_mc.txt")

KMAX = 36
N = 2 ** (KMAX + 1) - 1
ks = list(range(KMAX + 1))
ssa = [2 ** k / N for k in ks]
code = {c: [float(C.block_mass(c, k) / C.cum(c, N)) for k in ks] for c in ("delta", "omega")}

mc = bfref.load(mc_path)
tot = sum(v for n, v in mc["a"].items() if n >= 1)
mach_k, mach = [], []
for k in ks:
    cnt = sum(v for n, v in mc["a"].items() if 2 ** k <= n < 2 ** (k + 1))
    if cnt < 400 or 2 ** (k + 1) - 1 > 69999:        # 5% relative standard error at most
        break
    mach_k.append(k)
    mach.append(cnt / tot)

with open(os.path.join(RES, "doubling_shares.txt"), "w") as f:
    f.write(f"# share of the pointer mass in doubling k; clock world of N = 2^{KMAX + 1} - 1 beings\n")
    f.write(f"# machine column: {os.path.basename(mc_path)}, {mc['samples']} random tapes\n")
    f.write("# k  SSA  delta  omega  machine\n")
    for k in ks:
        m = f"{mach[k]:.6e}" if k < len(mach) else "-"
        f.write(f"{k:2d}  {ssa[k]:.6e}  {code['delta'][k]:.6e}  {code['omega'][k]:.6e}  {m}\n")

INK, INK2, GRID = "#191919", "#666666", "#e6e6e6"
BLUE, ORANGE, AQUA, GRAY = "#257de0", "#f47230", "#00b894", "#8a8a8a"

plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 10, "text.color": INK,
                     "axes.edgecolor": GRID, "axes.labelcolor": INK2,
                     "xtick.color": INK2, "ytick.color": INK2})
fig, ax = plt.subplots(figsize=(8.6, 5.2), dpi=200)
ax.set_yscale("log")
ax.grid(True, which="major", color=GRID, linewidth=0.6)
ax.set_axisbelow(True)
for s in ("top", "right"):
    ax.spines[s].set_visible(False)

ax.plot(ks, ssa, color=GRAY, linewidth=2, solid_capstyle="round", label="SSA: every being equally likely")
ax.plot(ks, code["delta"], color=BLUE, linewidth=2, solid_capstyle="round",
        label="pointer prior, counting with the Elias delta code")
ax.plot(ks, code["omega"], color=ORANGE, linewidth=2, solid_capstyle="round",
        label="pointer prior, counting with the Elias omega code")
ax.plot(mach_k, mach, color=AQUA, linewidth=2, marker="o", markersize=7,
        markeredgecolor="white", markeredgewidth=1.5, solid_capstyle="round",
        label="pointer prior, stopping pointers of the small machine (measured)")

ax.set_xlim(-0.8, KMAX + 0.8)
ax.set_ylim(3e-12, 2.5)
ax.set_xticks(range(0, KMAX + 1, 4))
ax.set_xlabel("doubling k of the population (ranks 2^k to 2^(k+1) − 1)")
ax.set_ylabel("share of the world's pointer mass")
ax.set_yticks([1, 1e-2, 1e-4, 1e-6, 1e-8, 1e-10])

# direct labels at the last doubling
ax.annotate(f"SSA {ssa[-1]:.2f}", (KMAX, ssa[-1]), xytext=(-6, 8), textcoords="offset points",
            ha="right", va="bottom", color=INK)
ax.annotate(f"delta {code['delta'][-1]:.1e}", (KMAX, code["delta"][-1]), xytext=(-6, 9),
            textcoords="offset points", ha="right", va="bottom", color=INK)
ax.annotate(f"omega {code['omega'][-1]:.1e}", (KMAX, code["omega"][-1]), xytext=(-6, -10),
            textcoords="offset points", ha="right", va="top", color=INK)
ax.annotate(f"SSA {ssa[0]:.0e}", (0, ssa[0]), xytext=(8, -2), textcoords="offset points",
            ha="left", va="center", color=INK)

fig.suptitle("Each doubling of the population keeps a slowly falling share of the pointer mass;\n"
             "under SSA the last doubling has half",
             x=0.075, y=0.975, ha="left", fontsize=11.5, color=INK)
ax.text(0.0, 1.02, f"Clock world of 2^{KMAX + 1} − 1 ≈ 1.4·10^11 beings. "
        f"Machine: {mc['samples']:.1e} random tapes.".replace("e+09", "·10^9").replace("e+07", "·10^7"),
        transform=ax.transAxes, color=INK2, fontsize=9)
leg = ax.legend(loc="lower right", bbox_to_anchor=(0.995, 0.015), frameon=True, fontsize=8.5,
                facecolor="white", edgecolor=GRID, framealpha=1)
for t in leg.get_texts():
    t.set_color(INK)
fig.subplots_adjust(left=0.1, right=0.97, top=0.84, bottom=0.11)
fig.savefig(os.path.join(RES, "doubling_shares.png"))
print("wrote doubling_shares.png;  machine doublings plotted:", len(mach))
