"""Plot the three majority runs saved by experiment.py."""
from pathlib import Path
from csv import DictReader
import matplotlib
matplotlib.use("Agg")
from matplotlib import pyplot as plt
from matplotlib.ticker import MaxNLocator

here = Path(__file__).resolve().parent
with (here / "runs.csv").open() as data:
    rows = list(DictReader(data))
plt.rcParams.update({"font.family": "DejaVu Sans", "text.color": "#192f45",
                     "axes.labelcolor": "#192f45", "axes.titleweight": "bold",
                     "axes.titlecolor": "#192f45", "axes.spines.top": False,
                     "axes.spines.right": False, "axes.spines.left": False,
                     "axes.edgecolor": "#acbdc7", "axes.linewidth": .7,
                     "xtick.color": "#34475b", "ytick.color": "#34475b"})
fig, axes = plt.subplots(1, 3, sharey=True, figsize=(10.8, 3.75))
fig.subplots_adjust(top=.74, bottom=.19, left=.075, right=.98, wspace=.11)
for d, ax in zip((31, 127, 511), axes):
    run = [r for r in rows if r["rule"] == "Majority" and int(r["d"]) == d]
    steps = [int(r["step"]) for r in run]
    ax.set_title(f"{d} bits", loc="left", fontsize=11, pad=7)
    ax.set_axisbelow(True)
    ax.yaxis.grid(which="major", color="#dde5e9", linewidth=.8)
    ax.tick_params(axis="y", length=0, pad=5)
    ax.tick_params(axis="x", length=3, pad=6)
    ax.plot(steps, [float(r["observed_mse"]) for r in run], lw=2.4,
            label="Test set", color="#087b83")
    ax.plot(steps, [float(r["predicted_mse"]) for r in run], lw=2.1,
            label="Scalar recursion", color="#b24521", linestyle=(0, (4, 2)))
    ax.set_xlim(0, max(steps))
    ax.xaxis.set_major_locator(MaxNLocator(nbins=5, steps=[1, 1.5, 2, 2.5, 3, 5, 10]))
axes[0].set_yticks([0, .25, .50, .75, 1.0])
axes[0].set_ylim(0, 1.06)
axes[0].set_ylabel("Mean squared error")
fig.text(.075, .92, "Learning majority with 192 tanh neurons", va="center",
         fontsize=15, weight="bold")
fig.legend(*axes[0].get_legend_handles_labels(), loc="center right",
           bbox_to_anchor=(.99, .92), ncol=2, frameon=False, handlelength=3)
fig.text(.53, .035, "Full-batch gradient steps", ha="center", fontsize=11)
fig.savefig(here / "majority.png", dpi=145)
