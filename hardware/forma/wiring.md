# Wiring — Raspberry Pi 5 → TB6600 → NEMA 23

Electrical half of `hardware/ASSEMBLY_GUIDE.md`. This is the file a human reads
while holding a crimper.

> The Forma netlist that used to back this page described the NEMA 17 / TMC2209
> build and was removed with it. Re-author `hardware-ir.json` with the
> `forma-hardware` skill before recompiling; until then this page is the source
> of truth.

## 1. Power tree

```
  24 V / 10 A supply (PSU1)
        │
        ├── VCC of TB6600 AZ (U2) ── 100 µF / 35 V │ ── GND
        ├── VCC of TB6600 ALT (U3) ── 100 µF / 35 V │ ── GND
        └── VIN+ of 24→5 V buck (U4)
                    │
                    └── 5 V out ── INA219 (SEN1) shunt ──┬── Pi 5 5V (pins 2 & 4)
                                                        └── VCC of both TB6600 opto inputs

  Pi GPIO17/27/22 ──── PUL+/DIR+/ENA+ of U2 (AZ)
  Pi GPIO23/24/25 ──── PUL+/DIR+/ENA+ of U3 (ALT)
  PUL-/DIR-/ENA- of both drivers ──── Pi GND (one node)
```

All grounds are one node: PSU1 negative, the buck input and output returns, the
Pi's GND pins, both driver signal grounds, the INA219 GND and both capacitor
negatives.

**The 24 V rail never touches the Pi.** The buck is the only path between them,
and the INA219 sits on its 5 V output so the energy measurement sees the compute
load and not the motors. Motor energy is metered separately from the 24 V rail
with a second shunt if the experiment needs it.

## 2. GPIO map (BCM numbering)

| Signal | GPIO (BCM) | Physical pin | Goes to | Net |
|---|---|---|---|---|
| AZ STEP | GPIO 17 | 11 | PUL+ of U2 (AZ) | `NET_AZ_STEP` |
| AZ DIR | GPIO 27 | 13 | DIR+ of U2 | `NET_AZ_DIR` |
| AZ ENABLE | GPIO 22 | 15 | ENA+ of U2 | `NET_AZ_EN` |
| ALT STEP | GPIO 23 | 16 | PUL+ of U3 (ALT) | `NET_ALT_STEP` |
| ALT DIR | GPIO 24 | 18 | DIR+ of U3 | `NET_ALT_DIR` |
| ALT ENABLE | GPIO 25 | 22 | ENA+ of U3 | `NET_ALT_EN` |
| 5 V logic | — | 2 | VCC of U2 and U3 opto inputs | `NET_5V_LOGIC` |
| Ground | — | 6, 9, 14, 20 | PUL-/DIR-/ENA- of U2 and U3, SEN1, PSU1, U4, C1, C2 | `NET_GND` |
| 5 V in | — | 2, 4 | INA219 VIN− (shunt output) | `NET_5V_PI` |
| I2C SDA | GPIO 2 | 3 | SDA of SEN1, SEN2 and the TCA9548A mux | `NET_I2C_SDA` |
| I2C SCL | GPIO 3 | 5 | SCL of SEN1, SEN2 and the TCA9548A mux | `NET_I2C_SCL` |
| UART TX | GPIO 14 | 8 | GPS NEO6M RX | `NET_GPS_TX` |
| UART RX | GPIO 15 | 10 | GPS NEO6M TX | `NET_GPS_RX` |
| PCIe | — | FFC | Hailo-8L AI HAT+ | `NET_PCIE` |
| USB 3.0 | — | port | Sony ZV-E10 II (UVC) | `NET_UVC` |

`ENA+` is **active low** on the TB6600: GPIO 22 or 25 high releases the motor.
Firmware must boot with both axes energised before any motion command. Unlike
the TMC2209 there is no UART to fail silently — but there is also no way to read
the driver back, so a wrong DIP switch is invisible until the mount moves wrong.

## 3. Driver → motor (identical on both axes)

```
   TB6600 (U2 / U3)                    NEMA 23 JK57HS76-3004X-04
   ─────────────────                   ──────────────────────────
   A+ ───────────────────────────────  black   ┐ coil A  ~1.0 Ω
   A- ───────────────────────────────  green   ┘
   B+ ───────────────────────────────  red     ┐ coil B  ~1.0 Ω
   B- ───────────────────────────────  blue    ┘
```

Verify each pair with a multimeter **before** plugging a motor in. A coil pair
reads ~1.0 Ω; reading across coils reads open. A wrong pairing gives a motor
that buzzes and loses steps, not a motor that fails loudly.

## 4. Microstepping and current — DIP switches, not software

The TB6600 has no UART. Everything is switches and a trim pot, set **with the
motor disconnected**.

| Item | Setting | Why |
|---|---|---|
| Microstepping | 1/32 | 3.375 arcmin at the motor, 0.3375 arcmin after the 10:1 gearbox |
| Switches | S1=ON, S2=ON, S3=OFF | Confirm against the silkscreen; clone boards differ |
| Current | 3.0 A | the JK57HS76 rating; S4/S5/S6 to the 3.0 A row |
| Decay | fast (S7=OFF, S8=OFF) | slower decay resonates with the gearbox at low speed |
| Supply | 24 V | 9–42 V accepted; 12 V drops the torque curve badly |
| Step pulse | ≥ 2.2 µs | `motor_controller.py` sends 5 µs |
| Enable | active low | ENA+ high releases the coils and the axis falls |

Both drivers go to the same switch setting. A mismatched pair shows up as one
axis settling faster than the other, which is easy to blame on the controller
and hard to debug later.

> **The TB6600 cannot be configured from the Pi.** There is no register to read
> and no current to set in software. Whatever the switches say is what the
> mount does, and `docs/mechanical_analysis.md` §2 assumes 1/32 and 3.0 A.

## 5. Encoders — two AS5600 on one bus

The AS5600 has a **fixed I²C address of 0x36**. Two of them cannot share a bus.

```
   Pi I2C ── TCA9548A (0x70) ── channel 0 ── AS5600 AZ  (0x36)
                             └─ channel 1 ── AS5600 ALT (0x36)
```

Mount each encoder on the **output shaft**, not the motor shaft, so it sees the
gearbox backlash and not just the motor angle. The magnet goes on the shaft end,
0.5–3 mm from the die. 4096 counts per revolution is 5.27 arcmin per count:
enough to measure a 15 arcmin backlash, not enough to close a 10 arcmin loop.

The GY-91 (0x68) and the INA219 (0x40) share the same bus without conflict.

## 6. Bring-up order

1. Everything unplugged. Common ground first, then 5 V logic, then the signal
   pairs, then 24 V to the drivers.
2. Measure coil pairs (~1.0 Ω) and set the DIP switches for 1/32 and 3.0 A with
   the motors off the drivers.
3. Power the 24 V rail at a 1 A current limit, with no motion command. Confirm
   5.0 V at the Pi and 5.0 V at the driver opto inputs.
4. Pull ENA low; both motors must hold torque. If one is loose, ENA is wired to
   the wrong driver.
5. Jog each axis at 5 °/s, verify direction with a finger on the shaft, then
   measure backlash by approaching the same mark from both directions with the
   AS5600 reading.

> **Never connect or disconnect a stepper while 24 V is energised.** The
> collapsing coil kills the driver instantly.

## 7. Cable routing

Motor leads carry fast current edges; the USB 3.0 run to the camera is a
high-speed differential pair. Run them on opposite sides of the frame, add a
service loop at the altitude joint (the axis that moves most) and tie the
harness so a slew cannot pull a connector. Route the USB-C cable to the camera
with a loop, never taut — it is the most fragile part in the build.
