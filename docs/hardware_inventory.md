# Hardware inventory (as of 2026-12-01)

Durable state of the physical build. Everything here is a fact about the bench,
not a plan. If this file and `hardware/BOM.md` disagree, the BOM is wrong.

## In possession

| Item | Qty | Notes |
|---|---|---|
| Raspberry Pi 5, 8 GB | 1 | Compute node. PCIe lane available for the Hailo HAT. |
| NEMA 23 JK57HS76-3004X-04 | **2** | 1.8°/step, 3.0 A/phase, 1.9 N·m. One per axis: #1 azimuth, #2 altitude. |
| TB6600 driver | **2** | 9–42 V, 4 A, DIP-selectable 1/1 to 1/32. **No UART**: microstepping is set by switches, not software. |
| Sony ZV-E10 II + E PZ 16-50 mm | 1 | 26 MP APS-C. USB-C UVC at 1080p for the control loop, stills for the final image. |
| AS5600 magnetic encoder | 1 | 12 bits, I²C. 5.27 arcmin per count. Mounts on the output shaft. |
| GY-91 (MPU9250 + BMP280) | 1 | Level sensing and motion detection; pressure for the refraction model. |
| GPS NEO6M | 1 | Time and site for the astrometric solution. |
| TFT 5" HDMI 800×480 | 1 | HDMI + USB only. Does not use the 40-pin header. |
| LiPo 2S 1100 mAh + BMS 13 A | 1 | Electronics only. Does not drive the motors: 6 A would flatten it in minutes. |

## Not in the invoice, in scope

| Item | Status | Note |
|---|---|---|
| Hailo-8L AI HAT+ | to confirm | Listed as 🛒 in the BOM. If already owned, the purchase total drops to $264. |
| 2 × planetary gearbox 10:1 | **to buy** | The single most important purchase. Declared backlash ≤15 arcmin or the 10 arcmin target depends entirely on software compensation. |
| 24 V / 10 A supply | to buy | 240 W. 2 × 3.0 A of motor current plus the Pi rail. |
| 2020 frame | to buy | 4 × 500 mm plus corners. |
| 8→8 mm rigid couplers | to buy | 2 units, one per axis. |
| Second AS5600 + TCA9548A | to buy | One encoder per axis; both sit at I²C 0x36, so the mux is mandatory to separate azimuth from altitude backlash. |

## Not used

| Item | Why |
|---|---|
| Raspberry Pi 4, 2 GB (invoice) | Replaced by the Pi 5 8 GB. No PCIe, so no Hailo condition. |
| Camera Module 3, TMC2209, 50 mm guidescope, 12 V supply | Belong to the previous design. Removed from the BOM; no longer part of the instrument. |

## Remaining BOM

| Scenario | USD |
|---|---|
| To buy, no Hailo | **264** |
| To buy, with Hailo-8L | **334** |
| Instrument total excluding the camera, no Hailo | 484 |
| Instrument total excluding the camera, with Hailo | 554 |

## Critical path

**$195 = 2 × gearbox ($130) + 24 V supply ($30) + 2020 aluminium ($35).**

The gearbox is the lead-time and the technical risk at once: it is what buys the
resolution and what introduces the backlash the paper measures.

## Header conflict check

The Hailo-8L HAT+ takes the 40-pin header and the PCIe FFC. The 5" TFT is
HDMI + USB only, so both fit on the same Pi 5. **Verify before assembly:** if
the TFT's backlight or touch controller is wired to the 40-pin header on your
particular board, it conflicts with the HAT and must move to USB power.

## Where this lives

- `hardware/BOM.md` — priced line items with supplier links.
- `hardware/SHOPPING_LIST.md` — purchase order and arrival sequence.
- `hardware/ASSEMBLY_GUIDE.md` — inventory, diagrams and the mounting order.
- `docs/mechanical_analysis.md` — torque, resolution, backlash and structure.

## Arithmetic note

"$220 in possession" counts the Pi 5 ($80), the two NEMA 23 ($60), the two
TB6600 ($20), the encoders/IMU/GPS ($30) and the TFT ($30). The camera is
excluded from every total because it costs more than the rest of the instrument
and is not a part this project buys.
