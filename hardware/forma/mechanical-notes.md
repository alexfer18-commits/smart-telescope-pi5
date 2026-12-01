# Mechanical notes — 2020 extrusion alt-azimuth mount with 10:1 gearboxes

Read this with `docs/mechanical_analysis.md`, which holds the derivations. Here
are the numbers a builder has to hit, and the order that avoids rework.

## 1. The number that decides the build: backlash, not torque

The previous design lived or died on where the centre of mass sat, because a
0.40 N·m motor cannot hold an unbalanced tube. That is no longer the case. With
the 10:1 planetary the output torque is 17.1 N·m against a 0.74 N·m gravity
load: **23× margin, unbalanced, no counterweight.**

| Payload mass at 100 mm | Gravity torque | vs 17.1 N·m | Verdict |
|---|---|---|---|
| 0.5 kg | 0.49 N·m | 35× | trivial |
| 0.75 kg | 0.74 N·m | 23× | the design case |
| 1.5 kg | 1.47 N·m | 12× | still fine |

What replaces it as the governing number is **backlash**. A planetary reducer
declaring 15 arcmin at the output spends 150 % of the 10 arcmin pointing budget
before anything else is counted. Two consequences:

- **Measure it, do not trust the datasheet.** Clamp the output, command 1° in
  each direction, read the AS5600. That number goes into the paper.
- **Mount the encoder on the output shaft.** On the motor shaft it measures the
  motor, which is the one thing that is not in doubt.

## 2. Frame

- **Base:** 240 × 240 × 8 mm plate on the tripod, 4 × M8.
- **Tower:** 170 × 170 × 150 mm PETG box, 10 mm walls, six vent slots for the
  TB6600 heatsinks.
- **Altitude fork:** two PETG cheeks 14 mm thick, 2 × M6 each, 8 mm shaft on
  608ZZ bearings, 180 mm between bearings.
- **Envelope:** ~520 × 260 × 420 mm (design estimate, not CAD-verified).

The 2020 profile at 200 mm deflects **0.036 mm ≈ 0.9 arcmin** under the 7.36 N
payload, down from 3.1 arcmin when the tube weighed 2.5 kg. Keep printed
brackets **short and deep (≤ 100 mm span)**; anything longer is aluminium.

## 3. Printed parts

- PETG, 4 walls, 40 % infill. PLA in a hot car at dusk is a soft mount.
- Heat-set inserts for every M3/M4/M5 screw that will be tightened more than once.
- The Pi 5 tray takes the Hailo-8L HAT on 11 mm standoffs and has vent slots
  above and below. Do not enclose the board: a Pi 5 throttles around 80 °C, and
  the HAT sits directly over the SoC.

### 3.1 Parts and print orientation

| Part | File | Orientation | Note |
|---|---|---|---|
| Gearbox bracket | `hardware/nema23_gearbox.scad`, part=bracket | foot down | two ribs must print solid; 5 perimeters |
| Coupler | part=coupler | axis vertical | bore is a through hole, no supports |
| Pi + Hailo tray | `hardware/payload_mount.scad` | flat | vent slots bridge 8 mm |
| Azimuth platter | `hardware/az_axis_assembly.scad`, part=platter | flat | 190 mm disc, check bed adhesion |
| Azimuth hub | part=hub | flat | spigot needs a brim |
| Altitude shaft hub | `hardware/alt_axis_assembly.scad`, part=shaft_hub | flat | pinch slit prints as a slot |
| Camera saddle | part=saddle | flat | 1/4-20 stud passes through the centre |

Every part is committed as an STL in `hardware/cad/`. Regenerate with
`openscad -D 'part="…"' -o hardware/cad/<name>.stl hardware/<file>.scad`.

## 4. Assembly order

1. Base plate on the tripod, tower bolted down, deck on the tower.
2. Motor + gearbox into the tower, output shaft up through the deck. Check the
   shaft spins free before the coupler goes on.
3. Coupler, then hub, then thrust ring, then platter. The platter must turn by
   hand with light drag, not free-spin: the thrust ring is preloaded.
4. Fork feet on the platter, cheeks on the feet, shaft through both bearings.
5. Saddle on the shaft hub, camera on the saddle via 1/4-20.
6. Pi tray on the platter, HAT on the Pi, camera USB-C to the Pi.
7. Power up with the motors disabled, verify the Pi boots and the HAT
   enumerates, then enable the drivers.

## 5. Limits

| Limit | Value | Where enforced |
|---|---|---|
| Altitude soft range | −5° to +95° | `MotorController.ALT_MIN_DEG/MAX_DEG` |
| Azimuth | one rotation per command | `MotorController.move_az` |
| Slew speed | 10 °/s default, 30 °/s mechanical max | `StepperAxis.max_speed_dps` |
| Driver current | 3.0 A | TB6600 DIP, not software |
| Supply | 24 V / 10 A | PSU1 |

The altitude limit exists because below −5° the camera hits the fork foot and
above 95° it hits the azimuth tower. Neither is detected by the driver; both are
enforced in software, and software is not an interlock.
