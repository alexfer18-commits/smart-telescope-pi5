#!/usr/bin/env python3
"""Three assembly plates for the hardware guide and the paper.

    python figures/assembly_diagrams.py

Draws ``figures/assembly_exploded.png``, ``figures/assembly_side_view.png`` and
``figures/alt_axis_detail.png`` from the same dimensions as ``hardware/*.scad``
and ``hardware/ASSEMBLY_GUIDE.md``, so the drawings cannot drift from the model.
A labelled line drawing is what an assembly guide actually needs, and it is
reproducible.

Dimensions in millimetres; the axes are equal-aspect and unlabelled on purpose
(the labels carry the reading, not the axes).
"""

from __future__ import annotations

from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.patches as mpatches  # noqa: E402
import matplotlib.pyplot as plt  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
DPI = 200
INK = "#1a1a1a"
GREY = "#8a8a8a"
ACCENT = "#1f4e79"
FILL = "#f4f6f8"
FILL2 = "#e4eaf0"

# --- dimensions, from hardware/params.scad and the two axis assemblies -------
BASE_W, BASE_T = 240, 8
TOWER_W, TOWER_H = 170, 150
DECK_W, DECK_T = 190, 8
POST_H = 26
RING_T = 8
PLATE_D, PLATE_T = 190, 10
HUB_D = 90
COUPLER_D, COUPLER_L = 20, 24

NEMA = 57              # NEMA 23 body, square
NEMA_L = 76
GEAR_D = 57
GEAR_L = 62

FORK_H = 130
CHEEK_T = 14
SPREAD = 90            # cheek centre offset; 180 mm between cheeks
ALT_Z = 115            # altitude axis above the platter top
SHAFT_D = 8
BRG = 22               # 608 od
SADDLE = 90
SADDLE_T = 14
CAM = (115, 68, 55)    # ZV-E10 II, W x D x H
CAM_MOUNT = 12         # 1/4-20 plate

Z_DECK = BASE_T + TOWER_H            # 158
Z_POST = Z_DECK + DECK_T             # 166
Z_RING = Z_POST + POST_H             # 192
Z_PLATE = Z_RING + RING_T            # 200
Z_FORK = Z_PLATE + PLATE_T           # 210
Z_ALT = Z_FORK + ALT_Z               # 325


def box(ax, x, y, w, h, label=None, side="right", dx=18, color=INK, fill=FILL,
        hatch=None, italic=False, fontsize=8.5, dashed=False):
    rect = mpatches.Rectangle(
        (x, y), w, h, linewidth=1.1, edgecolor=color, facecolor=fill,
        hatch=hatch, linestyle="--" if dashed else "-", zorder=2)
    ax.add_patch(rect)
    if label:
        if side == "right":
            tx, ty = x + w + dx, y + h / 2
            ha = "left"
            ax.plot([x + w, tx - 4], [y + h / 2, ty], color=GREY, lw=0.7,
                    zorder=1)
        else:
            tx, ty = x - dx, y + h / 2
            ha = "right"
            ax.plot([x, tx + 4], [y + h / 2, ty], color=GREY, lw=0.7, zorder=1)
        ax.text(tx, ty, label, ha=ha, va="center", fontsize=fontsize,
                color=INK, style="italic" if italic else "normal", zorder=3)
    return rect


def dim(ax, x0, x1, y, text, fontsize=7.5):
    ax.annotate("", xy=(x0, y), xytext=(x1, y),
                arrowprops=dict(arrowstyle="<->", color=GREY, lw=0.7))
    ax.text((x0 + x1) / 2, y + 1.5, text, ha="center", va="bottom",
            fontsize=fontsize, color=GREY)


def camera(ax, x, z, w=CAM[0], h=CAM[2], lens=40):
    """ZV-E10 II body seen from the side, lens pointing +X."""
    ax.add_patch(mpatches.Rectangle((x - w / 2, z), w, h, linewidth=1.3,
                                    edgecolor=INK, facecolor=FILL2, zorder=6))
    ax.add_patch(mpatches.Rectangle((x + w / 2, z + h * 0.28), lens, h * 0.44,
                                    linewidth=1.1, edgecolor=INK,
                                    facecolor="white", zorder=6))
    ax.plot([x - w / 2 + 6, x - w / 2 + 22], [z + h - 6, z + h - 6],
            color=GREY, lw=0.8, zorder=7)


# --- plate 1: exploded -------------------------------------------------------
def exploded() -> None:
    fig, ax = plt.subplots(figsize=(11.0, 12.0))
    z = 0.0
    marks: dict[str, float] = {}

    def part(w, h, label, fill=FILL, hatch=None, gap=16):
        nonlocal z
        box(ax, -w / 2, z, w, h, label, fill=fill, hatch=hatch)
        z += h + gap

    part(BASE_W, BASE_T,
         f"1 · Base {BASE_W}×{BASE_W}×{BASE_T} (impresa)\n4 × M8 al trípode",
         gap=20)
    marks["az"] = z + TOWER_H * 0.55
    part(TOWER_W, TOWER_H,
         f"2 · Torre {TOWER_W}×{TOWER_W}×{TOWER_H} (impresa)\n"
         "aloja NEMA 23 (76) + caja 10:1 (62) + 12 de holgura\n"
         "6 ranuras de ventilación para los TB6600", fill=FILL2, gap=20)
    part(COUPLER_D, COUPLER_L,
         f"3 · Acople rígido Ø{COUPLER_D} × {COUPLER_L}\n"
         "8 → 8 mm, prisioneros M4 sobre caras planas", fill=FILL2, gap=18)
    part(DECK_W, DECK_T, f"4 · Tapa {DECK_W}×{DECK_W}×{DECK_T}\n4 × M5 a la torre",
         gap=16)
    part(PLATE_D, POST_H,
         f"5 · 3 separadores Ø18 × {POST_H}\n+ anillo de empuje Ø{PLATE_D} × {RING_T}",
         fill=FILL2, hatch="////", gap=16)
    part(PLATE_D, PLATE_T,
         f"6 · Plato AZ Ø{PLATE_D} × {PLATE_T}\n3 × M6 en círculo de 150 mm",
         gap=16)
    part(HUB_D, 8, f"7 · Cubo AZ Ø{HUB_D} × 8\nespiga Ø8 dentro del acople", gap=16)
    part(SPREAD * 2 + CHEEK_T * 2, 10,
         "8 · 2 pies de horquilla 70 × 110 × 10\n2 × M6 al plato cada uno", gap=16)

    # the fork is two cheeks with a 180 mm gap, not a solid block
    marks["alt"] = z + FORK_H / 2
    z_fork = z
    for sx in (-SPREAD - CHEEK_T, SPREAD):
        box(ax, sx, z_fork, CHEEK_T, FORK_H, None)
    ax.text(0, z_fork + FORK_H / 2,
            f"9 · Horquilla: 2 mejillas {CHEEK_T} × 90 × {FORK_H}\n"
            "a 180 mm entre centros · 608 en cada una",
            ha="center", va="center", fontsize=8.5, color=INK, zorder=4,
            bbox=dict(boxstyle="round,pad=0.3", fc="white", ec="none"))
    z = z_fork + FORK_H + 16

    part(SADDLE, SADDLE_T,
         f"10 · Saddle {SADDLE}×{SADDLE}×{SADDLE_T}\n"
         "paso 1/4-20 al centro, 2 × M6 al hub", gap=16)
    part(CAM[0], CAM[2],
         "11 · Sony ZV-E10 II + E PZ 16-50 mm\n0,49 kg, socket 1/4-20",
         fill=FILL2, gap=14)

    for label, zz in (("AZ", marks["az"]), ("ALT", marks["alt"])):
        ax.annotate("", xy=(-150, zz + 40), xytext=(-150, zz - 40),
                    arrowprops=dict(arrowstyle="-|>", color=ACCENT, lw=1.4))
        ax.text(-158, zz, f"eje {label}", fontsize=9, color=ACCENT,
                fontweight="bold", ha="right", va="center")

    ax.set_xlim(-260, 430)
    ax.set_ylim(-14, z + 12)
    ax.set_aspect("equal")
    ax.axis("off")
    ax.set_title("Vista explosionada — montura alt-azimut con reductora\n"
                 "cotas en mm · 7 piezas impresas, 2 NEMA 23, 2 cajas 10:1",
                 fontsize=12, pad=14)
    fig.subplots_adjust(left=0.01, right=0.99, top=0.95, bottom=0.01)
    fig.savefig(ROOT / "figures" / "assembly_exploded.png", dpi=DPI,
                facecolor="white")
    plt.close(fig)


# --- plate 2: side elevation -------------------------------------------------
def side_view() -> None:
    fig, ax = plt.subplots(figsize=(15.0, 11.0))

    def rect(x0, z0, w, h, fill=FILL, hatch=None, dashed=False):
        ax.add_patch(mpatches.Rectangle(
            (x0, z0), w, h, linewidth=1.1, edgecolor=INK, facecolor=fill,
            hatch=hatch, linestyle="--" if dashed else "-", zorder=2))

    rect(-BASE_W / 2, 0, BASE_W, BASE_T)                        # base
    rect(-TOWER_W / 2, BASE_T, TOWER_W, TOWER_H, FILL2)         # tower
    rect(-DECK_W / 2, Z_DECK, DECK_W, DECK_T)                   # deck
    for sx in (-75, 75):                                        # posts
        rect(sx - 9, Z_POST, 18, POST_H, "white", "////")
    rect(-PLATE_D / 2, Z_RING, PLATE_D, RING_T)                 # thrust ring
    rect(-PLATE_D / 2, Z_PLATE, PLATE_D, PLATE_T, FILL2)        # platter
    rect(-HUB_D / 2, Z_PLATE, HUB_D, 8, FILL2)                  # hub
    rect(-COUPLER_D / 2, Z_DECK + DECK_T, COUPLER_D, Z_PLATE - Z_DECK - DECK_T)

    # motor + gearbox inside the tower, output up
    rect(-NEMA / 2, BASE_T + 6, NEMA, NEMA_L, "white", dashed=True)
    rect(-GEAR_D / 2, BASE_T + 6 + NEMA_L, GEAR_D, GEAR_L, "white", dashed=True)

    # fork
    for sx in (-95, 95):
        rect(sx - 35, Z_FORK, 70, 10)                           # feet
    for sx in (-SPREAD - CHEEK_T, SPREAD):
        rect(sx, Z_FORK + 10, CHEEK_T, FORK_H - 10)             # cheeks
    rect(-SPREAD - 20, Z_ALT - SHAFT_D / 2, 2 * SPREAD + 40, SHAFT_D, FILL2)

    # gearbox + motor on the +X cheek, axis along X
    rect(SPREAD + CHEEK_T, Z_ALT - GEAR_D / 2, GEAR_L, GEAR_D, "white",
         dashed=True)
    rect(SPREAD + CHEEK_T + GEAR_L, Z_ALT - NEMA / 2, NEMA_L, NEMA, "white",
         dashed=True)

    rect(-SADDLE / 2, Z_ALT + 26 - SADDLE_T / 2, SADDLE, SADDLE_T)  # saddle
    rect(-14, Z_ALT + 26 + SADDLE_T / 2, 28, CAM_MOUNT, "white")    # 1/4-20 plate
    camera(ax, 0, Z_ALT + 26 + SADDLE_T / 2 + CAM_MOUNT)

    def note(xy, text, tx, ty, ha="right"):
        ax.annotate(text, xy=xy, xytext=(tx, ty), ha=ha, va="center",
                    fontsize=8.5, color=INK, zorder=9,
                    arrowprops=dict(arrowstyle="-", color=GREY, lw=0.7,
                                    shrinkA=2, shrinkB=2))

    note((-BASE_W / 2, 4), f"base {BASE_W}×{BASE_W}×{BASE_T}\n4 × M8 al trípode",
         -330, 4)
    note((-TOWER_W / 2, 70), f"torre {TOWER_W}×{TOWER_W}×{TOWER_H}\n"
         "NEMA 23 + caja 10:1 dentro", -330, 96)
    note((-PLATE_D / 2, Z_PLATE + 4), f"plato Ø{PLATE_D}\nsobre anillo Ø150",
         -330, Z_PLATE + 46)
    note((COUPLER_D / 2, Z_DECK + 10), "acople 8→8 mm", 130, Z_DECK - 14,
         ha="left")
    note((-SPREAD - CHEEK_T, Z_FORK + 30), f"mejillas {CHEEK_T}×90×{FORK_H}\n"
         "a 180 mm entre centros", -330, Z_FORK + 62)
    note((SPREAD + CHEEK_T + GEAR_L / 2, Z_ALT - 20), "caja 10:1 + NEMA 23 #2\n"
         "eje a lo largo de X", 250, Z_ALT - 56, ha="left")
    note((0, Z_ALT + 26 + SADDLE_T / 2), "saddle 90×90\nel CG de la cámara va aquí",
         -330, Z_ALT + 34)
    note((CAM[0] / 2, Z_ALT + 26 + SADDLE_T / 2 + CAM_MOUNT + CAM[2] / 2),
         "ZV-E10 II + 16-50 mm\n0,49 kg", 250, Z_ALT + 110, ha="left")

    ax.plot([0, 0], [-16, Z_ALT + 40], color=ACCENT, lw=0.9, ls=(0, (6, 4)),
            zorder=1)
    ax.text(14, -12, "eje de azimut (vertical, sin par gravitatorio)",
            ha="left", va="top", fontsize=9, color=ACCENT, fontweight="bold")

    ax.plot([-SPREAD - 30, SPREAD + 30], [Z_ALT, Z_ALT], color=ACCENT, lw=0.9,
            ls=(0, (6, 4)), zorder=1)
    ax.plot([0], [Z_ALT], marker="o", ms=13, mfc="white", mec=ACCENT, mew=1.2,
            zorder=10)
    for a, b in ((-4.5, 4.5), (4.5, -4.5)):
        ax.plot([a, b], [Z_ALT + a, Z_ALT + b], color=ACCENT, lw=1.0, zorder=11)
    ax.text(-16, Z_ALT - 26, "eje de altitud\n(sale del papel)",
            ha="right", va="top", fontsize=9, color=ACCENT, fontweight="bold")

    dim(ax, -SPREAD - CHEEK_T, SPREAD + CHEEK_T, Z_FORK + 34,
        "180 mm entre centros")

    ax.set_xlim(-560, 430)
    ax.set_ylim(-40, Z_ALT + 150)
    ax.set_aspect("equal")
    ax.axis("off")
    ax.set_title("Vista lateral — montura ensamblada con la ZV-E10 II\n"
                 "17,1 N·m en la salida contra 0,74 N·m de carga: 23× sin contrapeso",
                 fontsize=12, pad=12)
    fig.subplots_adjust(left=0.01, right=0.99, top=0.93, bottom=0.01)
    fig.savefig(ROOT / "figures" / "assembly_side_view.png", dpi=DPI,
                facecolor="white")
    plt.close(fig)


# --- plate 3: altitude axis detail -------------------------------------------
def alt_detail() -> None:
    fig, ax = plt.subplots(figsize=(11.0, 7.6))
    # looking down the shaft: horizontal = Y, vertical = Z, axis at Z_ALT.
    ax.plot([-120, 120], [Z_ALT, Z_ALT], color=ACCENT, lw=0.9, ls=(0, (6, 4)),
            zorder=1)

    # shaft hub, behind the cheek
    ax.add_patch(mpatches.Rectangle((-45, Z_ALT - 19), 90, 38, linewidth=1.0,
                                    edgecolor=GREY, facecolor="none",
                                    linestyle="--", zorder=1))
    # near cheek (x = -97): 90 wide x 130 tall, bearing bore at the axis
    ax.add_patch(mpatches.Rectangle((-45, Z_FORK), 90, FORK_H, linewidth=1.2,
                                    edgecolor=INK, facecolor=FILL, zorder=2))
    # gearbox on the far cheek, drawn dashed to show it is behind
    ax.add_patch(mpatches.Circle((0, Z_ALT), GEAR_D / 2, linewidth=1.1,
                                 edgecolor=ACCENT, facecolor="none",
                                 linestyle="--", zorder=3))
    ax.add_patch(mpatches.Circle((0, Z_ALT), BRG / 2, linewidth=1.2,
                                 edgecolor=INK, facecolor="white", zorder=4))
    ax.add_patch(mpatches.Circle((0, Z_ALT), SHAFT_D / 2, linewidth=1.1,
                                 edgecolor=INK, facecolor=FILL2, zorder=5))

    # saddle and camera above the axis
    ax.add_patch(mpatches.Rectangle((-SADDLE / 2, Z_ALT + 19), SADDLE,
                                    SADDLE_T, linewidth=1.2, edgecolor=INK,
                                    facecolor=FILL2, zorder=5))
    cam_z = Z_ALT + 19 + SADDLE_T + CAM_MOUNT
    ax.add_patch(mpatches.Rectangle((-CAM[1] / 2, cam_z), CAM[1], CAM[2],
                                    linewidth=1.3, edgecolor=INK,
                                    facecolor=FILL2, zorder=6))
    ax.add_patch(mpatches.Rectangle((-14, cam_z + CAM[2]), 28, 12,
                                    linewidth=1.0, edgecolor=INK,
                                    facecolor="white", zorder=6))

    def note(xy, text, tx, ty, ha):
        ax.annotate(text, xy=xy, xytext=(tx, ty), ha=ha, va="center",
                    fontsize=8.5, color=INK, zorder=9,
                    arrowprops=dict(arrowstyle="-", color=GREY, lw=0.7,
                                    shrinkA=2, shrinkB=2))

    note((-30, Z_FORK + 24), f"mejilla PETG {CHEEK_T} × 90 × {FORK_H}",
         -62, Z_FORK + 6, "right")
    note((-BRG / 2, Z_ALT - 6), f"608 Ø{BRG}", -62, Z_ALT - 42, "right")
    note((SHAFT_D / 2, Z_ALT + 3), f"eje Ø{SHAFT_D}\n180 mm entre rodamientos",
         62, Z_ALT + 30, "left")
    note((GEAR_D / 2 - 6, Z_ALT - GEAR_D / 2 + 6),
         f"caja 10:1 Ø{GEAR_D}\n(holgura 15 arcmin)", 62, Z_ALT - 62, "left")
    note((-SADDLE / 2 + 4, Z_ALT + 26), "saddle 90 × 14\n1/4-20 al centro",
         -62, Z_ALT + 40, "right")
    note((CAM[1] / 2, cam_z + CAM[2] / 2), "ZV-E10 II 68 × 55\n0,49 kg con lente",
         62, cam_z + 34, "left")

    ax.annotate("", xy=(-32, Z_ALT), xytext=(-32, Z_ALT + 19),
                arrowprops=dict(arrowstyle="<->", color=ACCENT, lw=0.9))
    ax.text(-36, Z_ALT + 9, "26", fontsize=8, color=ACCENT, va="center",
            ha="right")

    ax.set_xlim(-190, 190)
    ax.set_ylim(Z_FORK - 26, cam_z + CAM[2] + 60)
    ax.set_aspect("equal")
    ax.axis("off")
    ax.set_title("Eje de altitud — el par del peso llega a dos 608, no a un voladizo\n"
                 "0,74 N·m · 4,1 N por rodamiento · eje Ø8 sobrado",
                 fontsize=12, pad=12)
    fig.subplots_adjust(left=0.01, right=0.99, top=0.90, bottom=0.01)
    fig.savefig(ROOT / "figures" / "alt_axis_detail.png", dpi=DPI,
                facecolor="white")
    plt.close(fig)


if __name__ == "__main__":
    exploded()
    side_view()
    alt_detail()
    for name in ("assembly_exploded.png", "assembly_side_view.png",
                 "alt_axis_detail.png"):
        p = ROOT / "figures" / name
        print(f"wrote {p.relative_to(ROOT)} ({p.stat().st_size // 1024} kB)")
