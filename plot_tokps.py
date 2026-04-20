"""Render two PNGs summarizing the runq tok/s benchmark results.

Outputs in the repo root:
    tokps_averages.png  - one bar per variant (the averages only)
    tokps_runs.png      - grouped bars showing the 3 individual runs per variant
"""

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

VARIANTS = [
    ("Baseline (OpenMP)", [716.560510, 718.849840, 723.472669]),
    ("RoPE precompute",   [728.155340, 714.285714, 712.025316]),
    ("Fused QKV matmul",  [778.546713, 806.451613, 789.473684]),
    ("Tiled matmul",      [827.205882, 818.181818, 789.473684]),
]

labels  = [v[0] for v in VARIANTS]
runs    = np.array([v[1] for v in VARIANTS])            # shape (4, 3)
averages = runs.mean(axis=1)
baseline = averages[0]
pct_vs_baseline = (averages - baseline) / baseline * 100.0

ACCENT   = "#3b82f6"   # baseline
POSITIVE = "#16a34a"   # improvements
NEGATIVE = "#dc2626"   # regressions


def bar_color(i: int) -> str:
    if i == 0:
        return ACCENT
    return POSITIVE if averages[i] >= baseline else NEGATIVE


# ---------------------------------------------------------------- Figure 1
fig, ax = plt.subplots(figsize=(11, 6), dpi=150)
colors = [bar_color(i) for i in range(len(labels))]
bars = ax.bar(labels, averages, color=colors, width=0.6, edgecolor="black", linewidth=0.4)

for i, bar in enumerate(bars):
    h = bar.get_height()
    delta = "baseline" if i == 0 else f"{pct_vs_baseline[i]:+.1f}%"
    ax.text(bar.get_x() + bar.get_width() / 2, h + 4,
            f"{h:.1f}\n{delta}",
            ha="center", va="bottom", fontsize=10,
            color="black")

ax.set_xlabel("Optimization variant")
ax.set_ylabel("tok/s (mean of 3 runs)")
ax.set_title("runq optimization: average tok/s on stories15M_q80.bin")
ax.set_ylim(0, max(averages) * 1.18)
ax.grid(axis="y", linestyle=":", alpha=0.5)
ax.spines["top"].set_visible(False)
ax.spines["right"].set_visible(False)
ax.set_xticks(range(len(labels)))
ax.set_xticklabels(labels, rotation=0, ha="center", fontsize=10)
plt.tight_layout()
fig.savefig("tokps_averages.png")
plt.close(fig)

# ---------------------------------------------------------------- Figure 2
fig, ax = plt.subplots(figsize=(11, 6), dpi=150)
x = np.arange(len(labels))
width = 0.22
run_colors = ["#6b7280", "#9ca3af", "#d1d5db"]

for r in range(runs.shape[1]):
    ax.bar(x + (r - 1) * width, runs[:, r],
           width=width, color=run_colors[r], edgecolor="black",
           linewidth=0.4, label=f"run {r+1}")

ax.plot(x, averages, "o-", color="#111827", linewidth=1.5,
        markersize=6, label="mean")
for i, a in enumerate(averages):
    ax.text(x[i], a + 6, f"{a:.1f}", ha="center", va="bottom",
            fontsize=9, fontweight="bold", color="#111827")

ax.set_xticks(x)
ax.set_xticklabels(labels, rotation=0, ha="center", fontsize=10)
ax.set_xlabel("Optimization variant")
ax.set_ylabel("tok/s")
ax.set_title("runq optimization: per-run tok/s with mean overlay")
ax.set_ylim(0, runs.max() * 1.12)
ax.grid(axis="y", linestyle=":", alpha=0.5)
ax.spines["top"].set_visible(False)
ax.spines["right"].set_visible(False)
ax.legend(frameon=False, loc="lower right")
plt.tight_layout()
fig.savefig("tokps_runs.png")
plt.close(fig)

print("wrote tokps_averages.png, tokps_runs.png")
