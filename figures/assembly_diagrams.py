#!/usr/bin/env python3
"""Three assembly plates for the hardware guide and the paper.

    python figures/assembly_diagrams.py

Draws ``figures/assembly_exploded.png``, ``figures/assembly_side_view.png`` and
``figures/alt_axis_detail.png`` from the same dimensions as ``hardware/cad/*.scad``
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

# --- dimensions, from hardware/cad -------------------------------------------
RAIL_H = 20            # extrusion 2020
PLATE = 50             # az/alt plate 50 x 50 x 6
PLATE_T = 6
STDOFF = 45            # Ø10 x 45 standoffs
TOWER_D = 30           # az tower, z 6..46
TOWER_H = 40
BRG = 22               # 608 od (8 x 22 x 7)
BRG_W = 7
FLANGE_D = 35          # az flange, z 46..52
ADAPTER = 5
ARM_H = 20             # extrusion 2020
MOTOR = 42             # NEMA 17 body
ALT_AXIS_Z = 60        # altitude axis above the alt plate
TUBE_D = 60
TUBE_L = 500
RING_D = 76
RING_W = 26
BEARING_CC = 24        # the two 608s on the altitude hub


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


def tube(ax, x0, y, w=TUBE_L, d=TUBE_D, z=0):
    ax.add_patch(mpatches.Rectangle((x0 - w / 2, y), w, d, linewidth=1.3,
                                    edgecolor=INK, facecolor=FILL2, zorder=z + 2))
    ax.plot([x0 - w / 2, x0 + w / 2], [y + d / 2, y + d / 2], color=GREY,
            lw=0.6, ls=(0, (12, 4)), zorder=z + 3)


# --- plate 1: exploded -------------------------------------------------------
def exploded() -> None:
    fig, ax = plt.subplots(figsize=(11.0, 10.4))
    cx = 0.0
    z = 0.0

    def part(w, h, label, fill=FILL, hatch=None, gap=16, dashed=False):
        nonlocal z
        box(ax, cx - w / 2, z, w, h, label, fill=fill, hatch=hatch,
            dashed=dashed)
        z += h + gap

    part(190, RAIL_H, "1 · Perfil 2020 + escuadras (fijo)\n"
                      "la base de todo el montaje", fill=FILL2, gap=14)
    part(PLATE, PLATE_T, f"2 · Placa AZ {PLATE}×{PLATE}×{PLATE_T} (impresa)\n"
                         "4 × Ø4,5 sobre separadores Ø10×45", gap=20)
    part(MOTOR, 40, "3 · NEMA 17 #1 (azimut)\n1,8°/paso, 1,7 A, 40 N·cm",
         fill=FILL2, gap=14)
    part(TOWER_D, TOWER_H, f"4 · Torre AZ Ø{TOWER_D} × {TOWER_H} (impresa)\n"
                           "aloja el cubo en un hueco Ø22", gap=14)
    part(BRG, BRG_W, f"5 · 608ZZ {BRG//1:.0f}×8×{BRG_W}\nasiento z 39..46",
         fill=FILL2, hatch="////", gap=14)
    part(FLANGE_D, 6, f"6 · Cubo AZ: brida Ø{FLANGE_D}\n"
                      "4 × Ø4,5 en r = 12,5 (impreso)", gap=14)
    part(FLANGE_D + 25, ADAPTER,
         "7 · Adaptador 5 mm + brazo 2020 giratorio", fill=FILL2, gap=20)

    # the arm is horizontal, so it is drawn aside like the tube
    arm_z = z
    ax.add_patch(mpatches.Rectangle((-170, arm_z), 260, ARM_H, linewidth=1.1,
                                    edgecolor=INK, facecolor=FILL2, zorder=2))
    ax.text(0, arm_z + ARM_H / 2, "brazo 2020: extremo libre → placa ALT",
            ha="center", va="center", fontsize=8, zorder=4,
            bbox=dict(boxstyle="round,pad=0.2", fc="white", ec="none"))
    z += ARM_H + 20

    part(PLATE, PLATE_T, f"8 · Placa ALT {PLATE}×{PLATE}×{PLATE_T} (impresa)\n"
                         "4 separadores Ø10×45 en las pestañas", gap=14)
    part(BRG, BRG_W, "9 · 608ZZ de la pared\nasiento y 16..24, labio Ø19",
         fill=FILL2, hatch="////", gap=14)
    part(14, 45, "10 · Cubo ALT (impreso)\nØ7,95 hasta y = 48\n"
                 "2 pistas Ø8,10 a 24 mm", gap=14)
    part(RING_D, RING_W, f"11 · Saddle A + B Ø{RING_D} × {RING_W} (impresos)\n"
                         "plato base con el segundo 608", gap=14)

    tube_y = z
    tube(ax, 0, tube_y)
    ax.text(0, tube_y + TUBE_D / 2, f"12 · Tubo Ø{TUBE_D} × {TUBE_L}",
            ha="center", va="center", fontsize=9, zorder=5,
            bbox=dict(boxstyle="round,pad=0.25", fc="white", ec="none"))
    ax.plot([TUBE_L / 2, TUBE_L / 2 + 30],
            [tube_y + TUBE_D / 2, tube_y + TUBE_D / 2 + 8], color=GREY, lw=0.7)
    ax.text(TUBE_L / 2 + 34, tube_y + TUBE_D / 2 + 8, "eje óptico",
            ha="left", va="center", fontsize=8.5)
    z = tube_y + TUBE_D + 22

    for label, zz in (("AZ", 120), ("ALT", tube_y + 70)):
        ax.annotate("", xy=(-235, zz), xytext=(-235, zz - 45),
                    arrowprops=dict(arrowstyle="-|>", color=ACCENT, lw=1.4))
        ax.text(-243, zz - 22, f"eje {label}", fontsize=9, color=ACCENT,
                fontweight="bold", ha="right", va="center")

    ax.set_xlim(-360, 430)
    ax.set_ylim(-14, z + 10)
    ax.set_aspect("equal")
    ax.axis("off")
    ax.set_title("Vista explosionada — montura alt-azimut sobre 2020\n"
                 "cotas en mm · 8 piezas impresas, 2 motores, tubo Ø60",
                 fontsize=12, pad=14)
    fig.subplots_adjust(left=0.01, right=0.99, top=0.93, bottom=0.01)
    fig.savefig(ROOT / "figures" / "assembly_exploded.png", dpi=DPI,
                facecolor="white")
    plt.close(fig)


# --- plate 2: side elevation -------------------------------------------------
def side_view() -> None:
    fig, ax = plt.subplots(figsize=(15, 7.6))

    # x is horizontal (the arm runs along X), z vertical; z = 0 at the AZ plate.
    rail = -STDOFF - RAIL_H
    az_x = 0.0
    arm_end = 170.0
    alt_x = arm_end - 25                                   # ALT plate centre

    box(ax, -210, rail, 640, RAIL_H, None, fill=FILL2)      # 2020 rail
    box(ax, az_x - PLATE / 2, 0, PLATE, PLATE_T, None)      # AZ plate
    for sx in (-15, 15):                                    # AZ standoffs
        box(ax, az_x + sx - 5, -STDOFF, 10, STDOFF, None, hatch="////",
            fill="white")
    box(ax, az_x - MOTOR / 2, -40, MOTOR, 40, None, fill=FILL2)   # motor #1
    box(ax, az_x - TOWER_D / 2, PLATE_T, TOWER_D, TOWER_H, None)  # tower
    box(ax, az_x - BRG / 2, 39, BRG, BRG_W, None, hatch="////",
        fill="white")                                        # 608 AZ
    box(ax, az_x - FLANGE_D / 2, 46, FLANGE_D, 6, None, fill=FILL2)  # flange
    box(ax, az_x - 24, 52, 48, ADAPTER, None, fill=FILL2)   # adapter

    arm_z = 52 + ADAPTER
    box(ax, az_x - 24, arm_z, arm_end + 24, ARM_H, None, fill=FILL2)  # arm
    plate_z = arm_z + ARM_H + STDOFF
    for sx in (-15, 15):                                    # ALT standoffs
        box(ax, alt_x + sx - 5, arm_z + ARM_H, 10, STDOFF, None,
            hatch="////", fill="white")
    box(ax, alt_x - PLATE / 2, plate_z, PLATE, PLATE_T, None)   # ALT plate

    alt = plate_z + ALT_AXIS_Z                              # altitude axis
    # motor #2 hangs behind the wall in Y: dashed, hidden in this view
    box(ax, alt_x - MOTOR / 2, alt - 21, MOTOR, 42, None, fill="white",
        dashed=True)
    tube(ax, alt_x, alt - TUBE_D / 2, z=6)                  # tube, in front
    box(ax, alt_x - 13, alt - RING_W / 2 - 6, 26, 8, None, fill=FILL2)

    def note(xy, text, tx, ty, ha="right"):
        ax.annotate(text, xy=xy, xytext=(tx, ty), ha=ha, va="center",
                    fontsize=8.5, color=INK, zorder=9,
                    arrowprops=dict(arrowstyle="-", color=GREY, lw=0.7,
                                    shrinkA=2, shrinkB=2))

    note((-190, rail + 10), "perfil 2020 fijo\n(la base)", -420, rail + 10)
    note((az_x - PLATE / 2, 3), f"placa AZ {PLATE}×{PLATE}×{PLATE_T}",
         -420, 6)
    note((az_x - 15, -20), "NEMA 17 #1 bajo la placa\n4 separadores Ø10×45",
         -420, -34)
    note((az_x - TOWER_D / 2, 26), "torre impresa Ø30\ncubo AZ dentro",
         -420, 30)
    note((az_x + BRG / 2, 42), "608 en la torre (z 39..46)", 250, 64, ha="left")
    note((az_x + FLANGE_D / 2, 49), "brida Ø35 + adaptador 5 mm (4 × M4)",
         250, 40, ha="left")
    note((az_x + 60, arm_z), "brazo 2020 giratorio\n(largo = palanca del tubo)",
         250, 12, ha="left")
    note((alt_x + PLATE / 2, plate_z + 3), f"placa ALT {PLATE}×{PLATE}\n"
         "sobre 4 separadores Ø10×45", 250, plate_z - 26, ha="left")
    note((alt_x - MOTOR / 2, alt - 21), "NEMA 17 #2\n(detrás de la pared)",
         -420, alt - 54)
    note((alt_x, alt - RING_W / 2 - 2), "saddle Ø76 × 26\nel CG del tubo va AQUÍ",
         -420, alt + 34)

    ax.plot([az_x, az_x], [rail - 14, alt + 70], color=ACCENT, lw=0.9,
            ls=(0, (6, 4)), zorder=1)
    ax.text(az_x - 12, alt + 66, "eje de azimut\n(vertical, sin par gravitatorio)",
            ha="right", va="top", fontsize=9, color=ACCENT, fontweight="bold")

    ax.plot([az_x], [alt], marker="o", ms=13, mfc="white", mec=ACCENT, mew=1.2,
            zorder=10)
    for a, b in ((-4.5, 4.5), (4.5, -4.5)):
        ax.plot([az_x + a, az_x + b], [alt + a, alt + b], color=ACCENT, lw=1.0,
                zorder=11)
    note((az_x, alt + TUBE_D / 2), "eje de altitud\n(sale del papel)",
         az_x + 120, alt + 96, ha="left")

    ax.set_xlim(-500, 470)
    ax.set_ylim(rail - 30, alt + 120)
    ax.set_aspect("equal")
    ax.axis("off")
    ax.set_title("Vista lateral — montura ensamblada con tubo Ø60\n"
                 "el centro de masas del tubo debe caer sobre el cruce de ambos ejes",
                 fontsize=12, pad=12)
    fig.subplots_adjust(left=0.01, right=0.99, top=0.90, bottom=0.01)
    fig.savefig(ROOT / "figures" / "assembly_side_view.png", dpi=DPI,
                facecolor="white")
    plt.close(fig)


# --- plate 3: altitude axis detail -------------------------------------------
def alt_detail() -> None:
    fig, ax = plt.subplots(figsize=(13, 6.8))
    # horizontal axis = Y (assembly), vertical axis = Z. Axis at z = 60.
    # y: motor -24..-18, wall 16..24, stem to 48, saddle plate 29..48, tube y 89.
    box(ax, -30, 60 - 21, 6, 42, None, fill=FILL2)          # motor wall
    box(ax, -MOTOR - 6, 60 - 21, 18, 42, None, fill=FILL2)  # motor body
    box(ax, 16, 60 - BRG / 2, 8, BRG, None, hatch="////", fill="white")
    box(ax, 24, 60 - 3.975, 17, 7.95, None, fill=FILL2)     # PETG stem
    box(ax, 29, 60 - RING_W / 2, 19, RING_W, None)          # saddle plate
    box(ax, 41, 60 - BRG / 2, 7, BRG, None, hatch="////", fill="white")
    ax.add_patch(mpatches.Circle((89, 60), RING_D / 2, linewidth=1.0,
                                 edgecolor=GREY, facecolor="none", zorder=1))
    ax.add_patch(mpatches.Circle((89, 60), TUBE_D / 2, linewidth=1.3,
                                 edgecolor=INK, facecolor=FILL2, zorder=2))

    def note(xy, text, tx, ty, ha="left"):
        ax.annotate(text, xy=xy, xytext=(tx, ty), ha=ha, va="center",
                    fontsize=8.5, color=INK, zorder=6,
                    arrowprops=dict(arrowstyle="-", color=GREY, lw=0.7,
                                    shrinkA=2, shrinkB=2))

    note((-MOTOR, 60 + 21), "NEMA 17 #2\n40 N·cm a 1,2 A", -74, 104)
    note((20, 60 + 11), "608 de la pared (y 16..24)", 4, 96, ha="center")
    note((32.5, 60 - 9), "vástago PETG Ø7,95\n17 mm entre rodamientos",
         30, 14)
    note((44.5, 60 + 11), "608 del saddle (y 41..48)", 74, 112, ha="center")
    note((38, 60 - RING_W / 2), "plato 19 × 26 × 26\ndel saddle", 20, -6,
         ha="center")
    note((89, 60 + RING_D / 2), "anillo Ø76 × 26", 100, 100)
    note((119, 60), "tubo Ø60\ncentro en y = 89", 128, 30)

    dim(ax, 20.5, 44.5, 30, "24 mm entre centros")
    ax.annotate("", xy=(89, 60), xytext=(89, 34),
                arrowprops=dict(arrowstyle="<->", color=ACCENT, lw=0.9))
    ax.text(91, 47, "45 mm\ndel 608 al tubo", fontsize=8, color=ACCENT)
    ax.plot([-40, 140], [60, 60], color=ACCENT, lw=0.9, ls=(0, (6, 4)),
            zorder=1)
    ax.text(-86, 82, "eje de altitud (Y)", fontsize=9, color=ACCENT,
            fontweight="bold", ha="left")

    ax.set_xlim(-92, 175)
    ax.set_ylim(-16, 122)
    ax.set_aspect("equal")
    ax.axis("off")
    ax.set_title("Eje de altitud — el momento del tubo llega a dos 608, "
                 "no a un voladizo\n1,10 N·m · 46 N por rodamiento · 22 MPa "
                 "en el vástago", fontsize=12, pad=12)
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
