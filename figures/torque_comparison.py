#!/usr/bin/env python3
"""Torque envelope of the altitude axis, old drive vs new.

    python figures/torque_comparison.py

Draws ``figures/torque_comparison.pdf``. The numbers are the ones worked in
``docs/mechanical_analysis.md`` §1: a 0.75 kg payload (ZV-E10 II + kit lens +
saddle) 100 mm off the altitude axis needs 0.74 N·m. The NEMA 17 direct drive
gives 0.28 N·m and cannot hold it; the NEMA 23 behind a 10:1 planetary gives
17.1 N·m and does not care. The chart is logarithmic because the three drives
span two orders of magnitude, and the point is that torque stopped being the
constraint — backlash is.
"""

from __future__ import annotations

from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402


ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "figures" / "torque_comparison.pdf"

INK = "#1a1a1a"
GREY = "#8a8a8a"
ACCENT = "#1f4e79"
BAD = "#b03a2e"

REQUIRED = 0.736   # N·m, 0.75 kg x 9.81 x 0.10 m
N17 = 0.28         # N·m, 17HS4401 at 1.2 A through the TMC2209
N23 = 1.9          # N·m, JK57HS76-3004X-04 at 3.0 A, direct
N23_GB = 17.1      # N·m, 1.9 x 10 x 0.9

assert abs(N17 / REQUIRED - 0.38) < 0.01        # short by 2.6x
assert abs(N23 / REQUIRED - 2.58) < 0.02        # direct is enough
assert abs(N23_GB / REQUIRED - 23.2) < 0.2      # gearbox is not the problem


def main() -> None:
    labels = ["Payload, 100 mm\noff-axis", "NEMA 17 direct\n(1.2 A, no gearbox)",
              "NEMA 23 direct\n(3.0 A, no gearbox)", "NEMA 23 + 10:1\n(17.1 N·m)"]
    values = [REQUIRED, N17, N23, N23_GB]
    colors = [INK, BAD, GREY, ACCENT]

    fig, ax = plt.subplots(figsize=(7.4, 4.4))
    bars = ax.bar(labels, values, width=0.55, color=colors, edgecolor=INK,
                  linewidth=0.8, zorder=3)

    ax.set_yscale("log")
    ax.set_ylim(0.2, 60)
    ax.set_ylabel("Torque at the axis (N·m, log scale)", fontsize=10)
    ax.set_title("Altitude axis: the gearbox ends the torque problem", fontsize=12,
                 pad=14)

    for bar, value in zip(bars, values):
        label = f"{value:.3g}"
        ax.annotate(f"{label} N·m", xy=(bar.get_x() + bar.get_width() / 2, value),
                    xytext=(0, 4), textcoords="offset points", ha="center",
                    va="bottom", fontsize=9.5, color=INK)

    ax.annotate("0.38× — cannot hold the camera", xy=(1, N17),
                xytext=(1, N17 * 0.45), ha="center", fontsize=9,
                color=BAD, fontweight="bold")
    ax.annotate("23× margin, unbalanced", xy=(3, N23_GB),
                xytext=(3, N23_GB * 1.45), ha="center", fontsize=9,
                color=ACCENT, fontweight="bold")

    ax.grid(axis="y", color="#e4eaf0", linewidth=0.8, zorder=0)
    ax.set_axisbelow(True)
    for side in ("top", "right"):
        ax.spines[side].set_visible(False)

    fig.text(0.5, 0.015,
             "Torque stopped being the constraint. A 15 arcmin gearbox backlash "
             "spends 150 % of the 10 arcmin pointing budget.",
             ha="center", fontsize=7.5, color=GREY)
    fig.subplots_adjust(left=0.10, right=0.98, top=0.86, bottom=0.20)

    fig.savefig(OUT, facecolor="white")
    plt.close(fig)
    print(f"wrote {OUT.relative_to(ROOT)} ({OUT.stat().st_size // 1024} kB)")


if __name__ == "__main__":
    main()
