# Bill of Materials — alt-azimuth pointing mount

Generated from the Forma Hardware IR (`hardware-ir.json`), project
`15306a31-3dc4-464d-9c7b-1bcc18566e28`. Prices are indicative retail, USD,
November 2026. Status legend: ✅ already owned · 🛒 still to buy.

| Ref | Component | Part number | Qty | Unit | Subtotal | Status | Sourcing |
|---|---|---|---|---|---|---|---|
| U1 | Raspberry Pi 5, 8 GB | RASPBERRY-PI-5-8GB | 1 | 80.00 | 80.00 | ✅ | [raspberrypi.com](https://www.raspberrypi.com/products/raspberry-pi-5/) |
| M1 | NEMA 17 stepper, azimuth | 17HS4401 | 1 | 15.00 | 15.00 | ✅ | [Amazon](https://www.amazon.com/s?k=NEMA+17+17HS4401) |
| M2 | NEMA 17 stepper, altitude | 17HS4401 | 1 | 15.00 | 15.00 | ✅ | [Amazon](https://www.amazon.com/s?k=NEMA+17+17HS4401) |
| U2 | TMC2209 driver carrier, azimuth | TMC2209 | 1 | 7.50 | 7.50 | 🛒 | [Amazon](https://www.amazon.com/s?k=TMC2209+stepper+driver+with+heatsink) |
| U3 | TMC2209 driver carrier, altitude | TMC2209 | 1 | 7.50 | 7.50 | 🛒 | [Amazon](https://www.amazon.com/s?k=TMC2209+stepper+driver+with+heatsink) |
| CAM1 | Raspberry Pi Camera Module 3 (standard) | CAMERA-MODULE-3 | 1 | 25.00 | 25.00 | 🛒 | [Adafruit #5657](https://www.adafruit.com/product/5657) |
| PSU1 | 12 V / 5 A power supply, 5.5 mm barrel | 12V-5A-BRICK | 1 | 15.00 | 15.00 | 🛒 | [Amazon](https://www.amazon.com/s?k=12V+5A+power+supply+5.5mm+barrel) |
| U4 | 12 V → 5 V / 5 A buck converter | BUCK-12V-5V-5A | 1 | 8.00 | 8.00 | 🛒 | [Amazon](https://www.amazon.com/s?k=12V+to+5V+5A+buck+converter+USB-C) |
| SEN1 | INA219 current/voltage monitor | INA219 | 1 | 5.00 | 5.00 | 🛒 | [Adafruit #904](https://www.adafruit.com/product/904) |
| MECH1 | 2020 aluminium extrusion kit (4 × 500 mm, corners, T-nuts) | 2020-KIT-4X500 | 1 | 30.00 | 30.00 | 🛒 | [Amazon](https://www.amazon.com/s?k=2020+aluminum+extrusion+kit) |
| MECH2 | Shaft, fastener and 608ZZ bearing kit (4 × 608ZZ, 8 mm shaft, M2–M6) | MECH-KIT-608ZZ | 1 | 20.00 | 20.00 | 🛒 | [Amazon](https://www.amazon.com/s?k=608ZZ+bearing+8x22x7) |
| BAL1 | Altitude counterweight, ~150 g (steel washer stack) | COUNTERWEIGHT-150G | 1 | 0.00 | 0.00 | 🛒 | included in MECH2 |
| BEAR1 | 608-2RS bearing 8 × 22 × 7, altitude axis | 608-2RS | 1 | 0.00 | 0.00 | 🛒 | included in MECH2 |
| SPAC1–8 | M4 standoff, Ø10 × 45 mm (4 AZ + 4 ALT) | M4-10X45 | 8 | 0.90 | 7.20 | 🛒 | [Amazon](https://www.amazon.com/s?k=M4+standoff+10mm+45mm+aluminium) |
| BOLT1–2 | M6 × 35 bolt + nut + washer, tube saddle | M6X35-ZN | 2 | 1.20 | 2.40 | 🛒 | [Amazon](https://www.amazon.com/s?k=M6x35+bolt+nut+washer) |
| LOCK1 | Loctite 638 retaining compound, 10 ml | 638-10ML | 1 | 14.00 | 14.00 | 🛒 | [Amazon](https://www.amazon.com/s?k=Loctite+638+retaining+compound) |
| OPT1 | 50 mm guidescope, 200 mm focal length | GUIDESCOPE-50-200 | 1 | 55.00 | 55.00 | 🛒 | [Amazon](https://www.amazon.com/s?k=50mm+guidescope+200mm) |
| C1 | Electrolytic capacitor 100 µF / 25 V | CAP-100UF-25V | 1 | 0.50 | 0.50 | 🛒 | local |
| C2 | Electrolytic capacitor 100 µF / 25 V | CAP-100UF-25V | 1 | 0.50 | 0.50 | 🛒 | local |

## Totals

| Scenario | Amount |
|---|---|
| Already owned (U1, M1, M2) | **$110** |
| Still to buy, without accelerator | **$197.60** |
| **Total instrument, without accelerator** | **$307.60** |

The $24.60 difference from `hardware/BOM.md` ($283) is four rows the Forma IR
carries and the top-level BOM does not: Loctite 638 ($14.00), the eight M4
standoffs ($7.20), the two saddle M6 bolts ($2.40) and the pair of 100 µF
capacitors ($1.00, added because a stepper driver without bulk capacitance on
VM rings on the 12 V lead). That is intentional, not a price change. The 2 ×
TMC2209 (+$5.00 over the old A4988 pair) is already in both totals.

The **second 608 (BEAR1) is a $0 row**: the MECH2 kit already ships four, so
buying one more would double-count. It is tracked as an instance anyway, the
same way BAL1 tracks the counterweight.

**Standoffs (SPAC1–8, $7.20) are optional money.** `az_standoff.scad` prints the
same Ø10 × 45 spacer in PETG; printing the set costs a few grams of filament.
The aluminium price is listed because four printed columns under the altitude
plate is where a printed part is most tempting to upgrade.

## Notes that affect the purchase

- **TMC2209 is the installed baseline, not an upgrade path.** It runs at 1/256
  microstepping (0.42 arcmin per step) over UART, set to Vref 0.85 V = 0.60 A
  RMS rather than the motor's 1.7 A rating; 1.70 V = 1.2 A RMS is the documented
  fallback if the altitude axis loses steps. The pins alone stop at 1/16, so the
  UART wiring in `wiring.md` §1 is what the resolution claim rests on.
- **Power budget is tight.** 12 V / 5 A feeds two motors at 1.2 A per phase plus
  a Pi 5 that alone wants 3 A. Move one axis at a time at full current; the
  firmware must never slew both simultaneously.
- **Counterweight is free** because it is built from washers in the MECH2 kit;
  it is listed as a $0 row so the IR tracks it as a real part.
- **Loctite 638 is not optional.** The hub's Ø8.10 press land goes into the 608
  inner ring; a printed PETG sleeve relaxes under load and loses that 0.1 mm
  interference, so the race is bonded, not pressed.
- **Guidescope is classified Optics** in the IR with a single passive
  `BARREL` pin (dovetail interface, no electrical terminals). This keeps the
  validator's rule "no pins only for mechanical parts" satisfied without
  pretending the tube is a bracket.
