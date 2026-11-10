# Mechanical notes — 2020 extrusion alt-azimuth mount

Read this with `docs/mechanical_analysis.md`, which holds the derivations. Here
are the numbers a builder has to hit, and the order that avoids rework.

## 1. The number that decides the build: ±8 mm

The single most important dimension is **where the tube's centre of mass sits
relative to the altitude axis**. Direct drive gives 0.282 N·m at 1.2 A per phase;
the gravity torque at 2.5 kg and a 200 mm centroid offset is 4.91 N·m. That is a
17× deficit, and no amount of motor current closes it — at 1.7 A the 17HS4401 is
already at its rated current, and the driver can supply it.

| Centroid offset from altitude axis | Gravity torque | Verdict |
|---|---|---|
| ≤ 8 mm | ≤ 0.20 N·m | within the 0.282 N·m available — direct drive is enough |
| 11.5 mm | 0.282 N·m | exactly at the limit, no margin |
| 20 cm | 4.91 N·m | needs a 17.4:1 reduction, i.e. a belt drive |

So balance first, drill later. Find the real centroid by laying the assembled
tube on a round dowel and moving it until it balances; mark that point and put
**it** on the altitude axis, not the geometric centre. The ~150 g washer stack
at the camera end is the trim, and it recovers roughly 15 mm of offset — enough
to pull a 20 mm error back under the limit, not enough to rescue a 40 mm one.

## 2. Frame

- **Base:** 200 × 200 × 6 mm plate on the tripod, 4 × M6.
- **Columns and deck:** 2020 extrusion, 4 × 500 mm cut to base legs, tower and
  fork legs; deck 150 × 150 × 6 mm.
- **Altitude fork:** two PETG cheeks, 2 × M6 each, with an 8 mm shaft on
  608ZZ bearings.
- **Envelope:** ~520 × 220 × 340 mm (design estimate, not CAD-verified).

The 2020 profile is stiff enough at the spans used here: a 200 mm cantilever
deflects **0.12 mm ≈ 3.1 arcmin**, which fits inside the pointing budget but
consumes a third of it. Do not add a longer cantilever for convenience. Keep
printed brackets **short and deep (≤ 100 mm span)**; anything longer is
aluminium. A 200 mm printed arm is a spring, not a structure.

## 3. Printed parts

- PETG, 4 walls, 40 % infill. PLA in a hot car at dusk is a soft mount.
- Heat-set inserts for every M3/M4 screw that will be tightened more than once.
- The Pi 5 tray sits on 10 mm standoffs with vent slots above and below. Do not
  enclose the board: a Pi 5 throttles around 80 °C and a closed tray in summer
  gets there.

### 3.1 Tube saddle (`hardware/cad/saddle.scad`)

Two PETG halves, 82 g total, printed with the tube axis vertical (no supports;
the only bridges are the Ø16 neck at 7 mm and the hole ceilings at 5–6 mm). The
ring is 26 mm wide, not 20: the Ø22.1 seat of the outboard bearing has to fit
inside the base plate.

| Feature | Size | Check |
|---|---|---|
| Tube bore | Ø60.4 × 26 wide | Ø60 tube: 0.2 mm radial clearance, slides on |
| Ring | Ø76, wall 7.8 | 840 mm² of seam face carries the clamp load |
| Seam bolts | 2 × M6, 24 mm of lug | 4.5 mm wall to the hole; 3 N·m max in PETG |
| Stem bore | Ø8.2 × 12 | Ø7.95 stem: 0.125 mm radial; also clears the Ø8.10 land |
| Bearing 2 seat | Ø22.1 × 7 + lip Ø19 × 1 | 608 pressed in from the plate's outer face; the lip is the axial stop |
| M4 access | Ø4.6 × 2, at y 32 and y 37 | coaxial with both hub set screws |
| Base plate | 19 × 26 × 26 (y 29..48) | 5 mm clear of the bearing wall at rest |

**The conflict this part solves, and the one it does not.** The tube's 2.5 kg
acts 65 mm out, but the base plate now carries the outboard 608 at y 41..48, so
the moment reaches a steel bearing instead of hanging off a 65 mm PETG
cantilever. What is left is the 17 mm of PETG stem between the two bearings: it
sees 1.10 N·m (22 MPa, against 34 MPa before) and, more importantly, it is still
a PETG spring, so the tube tilts slightly more than the wall does under load.
A steel Ø8 stem removes that compliance entirely and is the next change, not a
different design. Until then, do not leave the instrument loaded for days.

The split is vertical (through the tube axis), not horizontal, because the base
plate has to stay inside one half at the tube-axis height. Consequence: the bore's
lowest line lies on the seam, so the tube's weight lands on the clamp joint. With
the M6s at 3 N·m that is acceptable; it is not the textbook arrangement.


## 4. Assembly order

The full sequence, with torque values and dry-fit checks, is `hardware/ASSEMBLY_GUIDE.md` §3.
The order that matters here is the one that cannot be reshuffled:

1. **Set both Vref to 0.85 V with the motors disconnected.** First, always.
2. Azimuth axis: 608ZZ in the tower seat at z 39..46, hub from +Y, flange on top;
   motor #1 below, its shaft sliding into the hub's blind bore. Turns by hand.
3. Altitude motor mount on the 2020 arm: wall 608 at y 16..24, hub stem through
   it, motor #2 on the −Y wall. The stem must protrude to y = 48.
4. Saddle A slid on the bare stem, then the **second 608 pressed from the plate's
   outer face (y = 48)** onto the Ø8.10 land, bottoming on the Ø19 lip at y = 41.
   Saddle B, tube in the bore, 2 × M6 hand-tight. Then the two M4 set screws
   through the Ø4.6 passages, 1.5 N·m, and the M6 at 3 N·m.
5. Balance the tube on a dowel and fit the counterweight. Target ±8 mm.
6. Pi 5 tray and camera bracket; route the CSI ribbon with a service loop.
7. Wire ground → logic → motor power. Capacitors at both drivers. UART on
   GPIO14/15 through 1 kΩ, addresses AZ 0/0, ALT 1/0.
8. First power-up at 1 A supply limit, no motion, both motors holding.
9. Camera and motor bring-up: `picamera2` frame, then 5 °/s jog per axis, and
   `M350`/`M92` verified at 1/256 (51200 steps/rev).
10. Cable routing and strain relief.

## 5. What the design does not claim

- **6.75 arcmin per microstep is not accuracy.** A stepper's full-step position
  is only good to ±5 % of 1.8°, i.e. **±5.4 arcmin**, and microstepping
  interpolates inside a step without fixing where the steps land. Direct drive
  at 1/16 therefore spends 67.5 % of the 10 arcmin budget on one microstep, and
  the step accuracy alone is over half the budget. That is fine for the
  experiment this instrument is built to run; it is not a precision mount.
- **A 5:1 GT2 belt (±1.08 arcmin, ~$15)** is the first upgrade if the experiment
  needs real pointing accuracy. It is not in this BOM on purpose.
- **Dimensions are estimates.** The envelope, bracket sizes and plate thickness
  are design intent; verify against the printed parts before cutting extrusion.
- **Dew.** The electronics are not enclosed and the design has no dew heater.
  At night, shield the Pi and the drivers; dew on the guidescope ends the
  session before the mount does.

## 6. Sources in the IR

- `https://github.com/alexfer18-commits/smart-telescope-pi5/tree/main/hardware`
  — OpenSCAD brackets and assembly diagrams.
- `https://github.com/alexfer18-commits/smart-telescope-pi5/blob/main/docs/mechanical_analysis.md`
  — torque, deflection, balancing and microstep budget.
