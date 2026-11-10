# Wiring — Raspberry Pi 5 → TMC2209 → NEMA 17

Generated from the Forma netlist (`hardware-ir.json`, 22 nets) and the electrical
half of `hardware/ASSEMBLY_GUIDE.md` (§3–§5). The machine-readable version is
`wiring.mmd` (Mermaid) and `schematic.svg`. This file is the one a human reads
while holding a crimper.

## 1. Power tree

```
  12 V / 5 A brick (PSU1)
        │
        ├── VM of TMC2209 AZ (U2) ── 100 µF │ ── GND
        ├── VM of TMC2209 ALT (U3) ── 100 µF │ ── GND
        └── VIN+ of 5 V buck (U4)
                    │
                    └── 5 V out ── INA219 (SEN1) shunt ── Pi 5 5V (pins 2 & 4)
                                                                  │
                                                              Pi 3V3 (pin 1)
                                                                  │
                                                     VIO of both TMC2209
                                                       (logic reference)

  Pi GPIO14 (TX, 1 kΩ) ─┬── PDN_UART de U2 (dirección 0)
                        └── PDN_UART de U3 (dirección 1)
  Pi GPIO15 (RX) ───────┴── el mismo nodo: un solo hilo, half-duplex
```

All grounds are one node: PSU1 negative, the buck input and output returns, the
Pi's GND pins, both driver GND pins, the INA219 GND and both capacitor negatives.

## 2. GPIO map (BCM numbering)

| Signal | GPIO (BCM) | Physical pin | Goes to | Net |
|---|---|---|---|---|
| AZ STEP | GPIO 17 | 11 | STEP of U2 (AZ) | `NET_AZ_STEP` |
| AZ DIR | GPIO 27 | 13 | DIR of U2 | `NET_AZ_DIR` |
| AZ ENABLE | GPIO 22 | 15 | ENN of U2 | `NET_AZ_EN` |
| ALT STEP | GPIO 23 | 16 | STEP of U3 (ALT) | `NET_ALT_STEP` |
| ALT DIR | GPIO 24 | 18 | DIR of U3 | `NET_ALT_DIR` |
| ALT ENABLE | GPIO 25 | 22 | ENN of U3 | `NET_ALT_EN` |
| Logic 3.3 V | — | 1 | VIO of U2 and U3 | `NET_3V3` |
| Ground | — | 6, 9, 14, 20 | GND of U2, U3, SEN1, PSU1, U4, C1, C2 | `NET_GND` |
| 5 V in | — | 2, 4 | INA219 VIN− (shunt output) | `NET_5V_PI` |
| I2C SDA | GPIO 2 | 3 | SDA of SEN1 | `NET_I2C_SDA` |
| I2C SCL | GPIO 3 | 5 | SCL of SEN1 | `NET_I2C_SCL` |
| UART TX | GPIO 14 | 8 | PDN_UART of U2 and U3, through 1 kΩ | `NET_UART_TX` |
| UART RX | GPIO 15 | 10 | same node, no resistor | `NET_UART_RX` |
| CSI | — | CAM0 ribbon | CAM1 | `NET_CSI` |

`ENN` is **active low** on the TMC2209 as well: GPIO 22 or 25 high releases the
motor and the tube falls under gravity. Firmware must boot with both axes
energised (`ENN` low) before any motion command. Enable the Pi's UART first
(`enable_uart=1` in `/boot/firmware/config.txt`, and disable the serial console
on it), or the drivers never answer.

## 3. Driver → motor (identical on both axes)

```
   TMC2209 (U2 / U3)                   NEMA 17 17HS4401
   ─────────────────                   ─────────────────
   OA1 ──────────────────────────────  black   ┐ coil A  ~2.4 Ω
   OA2 ──────────────────────────────  green   ┘
   OB1 ──────────────────────────────  red     ┐ coil B  ~2.4 Ω
   OB2 ──────────────────────────────  blue    ┘
```

Verify each pair with a multimeter **before** plugging a motor in. A coil pair
reads ~2.4 Ω; reading across coils reads open. A wrong pairing gives a motor
that buzzes and loses steps, not a motor that fails loudly.

## 4. Microstepping and current

| Item | Setting | Why |
|---|---|---|
| Microstepping | 1/256 (51 200 steps/rev) | 0.42 arcmin per step. **Only through UART** |
| MS1, MS2 | AZ 0/0, ALT 1/0 | In UART mode these pins are the node address, not the step size |
| UART | PDN_UART shared, 115200 8N1 | `microsteps = 256`, `run_current`, `IHOLD_IRUN` |
| Vref | 0.85 V | 0.60 A RMS with Rsense = 0.11 Ω (see below) |
| Bulk capacitor | 100 µF / 25 V across VM–GND | the module tolerates its absence, the 12 V wiring does not |
| Interpolation | off | `intpol = 0`: real 256 microsteps, not 256 faked from 16 |

The pins alone cannot select 1/256: standalone, MS1/MS2 top out at 1/16, which is
exactly the A4988 resolution the change is meant to leave behind. **The UART is
not optional** — it is what makes the 0.42 arcmin claim true.

Vref, from the TMC2209 datasheet (Rsense = 0.11 Ω, the value on the common
carriers):

```
I_RMS = (Vref / 2.5 V) × (325 mV / (Rsense + 20 mΩ)) / √2  =  0.707 × Vref

Vref(0.85 V) = 0.60 A RMS   ← ajuste actual
Vref(1.70 V) = 1.20 A RMS   ← la corriente del presupuesto de par
```

Set Vref with the motor **disconnected** and the logic powered, on the
potentiometer of the module (or over UART, writing `run_current`). Both drivers
go to the same value, or the altitude axis runs out of torque before the azimuth.
The 17HS4401 is rated 1.7 A per phase; the TMC2209 delivers up to 2 A RMS with a
heatsink, so the driver is no longer the limit — the 0.85 V setting is what caps
the current at 0.6 A RMS, i.e. 35 % of the motor's rating. See
`docs/mechanical_analysis.md` §1 for what that does to the ±8 mm rule.

## 5. Bring-up order

1. Everything unplugged. Common ground first, then 3.3 V logic, STEP/DIR/EN and
   the UART pair, then 12 V VM.
2. Measure coil pairs (~2.4 Ω) and set Vref (0.85 V) with the motors off the
   drivers.
3. Power the 12 V rail at a 1 A current limit, with no motion command. Confirm
   5.0 V at the Pi and 3.3 V at the drivers.
4. Open the UART and read each driver's version register (address 0 and 1). If
   one does not answer, the address straps or the 1 kΩ are wrong — do not
   continue with a driver you cannot configure.
5. Write `microsteps = 256` and `intpol = 0`, power-cycle, then pull ENN low;
   both motors must hold torque. If one is loose, ENN is wired to the wrong
   driver.
6. Jog each axis at 5 °/s, verify direction with a finger on the shaft, then
   measure backlash by approaching the same mark from both directions.

> **Never connect or disconnect a stepper while VM is energised.** The
> collapsing coil kills the driver instantly.

## 6. Cable routing

Motor leads carry fast current edges; the CSI ribbon is a high-speed
differential pair. Run them on opposite sides of the frame, add a service loop
at the altitude joint (the axis that moves most) and tie the harness so a slew
cannot pull a connector. Route the CSI ribbon with a loop, never taut — it is
the most fragile part in the build.
