# Firmware

There are two ways to turn a step command into a pulse on the TMC2209, and this
folder covers the second one.

**Default: no firmware.** `pi5-software/motor_controller.py` drives STEP/DIR/EN
directly from the Pi's GPIO through gpiozero's lgpio backend. For a 200 mm
guidescope at 6.9 arcsec/px this is sufficient: one step is 25 arcsec at
1:1 and the loop closes every few seconds, so Linux scheduling jitter of a few
hundred microseconds costs well under a pixel.

**Optional: `stepper_bridge.ino`.** When jitter does matter — long focal
length, high microstepping, or a mount with a large reduction ratio — move the
pulse train onto a microcontroller and let the Pi send one line per step over
USB serial. That is the protocol `SerialBackend` in `motor_controller.py`
speaks. Flash the sketch to any AVR/ESP32 board, wire the drivers to it, and
construct `MotorController(SerialBackend("/dev/ttyACM0"))`.

## TMC2209 setup, because getting this wrong destroys motors

| Setting | Value | Note |
|---|---|---|
| Microstepping | 1/256 | UART only: `microsteps = 256`, `intpol = 0`; matches `MICROSTEPS = 256` |
| Current limit | 0.6 A RMS | Vref 0.85 V with Rsense 0.11 Ω (1.70 V for 1.2 A RMS) |
| UART address | AZ 0, ALT 1 | MS1/MS2 strap the node address, not the step size |
| Supply | 12 V | **never** feed the Pi's 5 V rail into VM |
| Step pulse | ≥ 100 ns | the driver latches on the rising edge; 5 µs is what the sketch sends |
| Enable | active low | `ENN` pulled high disables the coils (holding torque lost) |

The driver heatsink is not decorative. At 1.2 A RMS the carrier reaches ~70 °C
without airflow; the thermal shutdown trips mid-slew and the mount silently
loses position. At the 0.6 A RMS this build sets it stays close to ambient, but
still mount both drivers where air moves.

## Protocol

```
EN 1                 enable both drivers
EN 0                 disable (coils off, mount free to move by hand)
DIR AZ 1             azimuth forward
DIR ALT 0            altitude reverse
STEP AZ 20           one pulse, 20 µs high
```

One line per step is deliberate: it is slow enough for a 115200 baud link
(~11 ksteps/s ceiling) and simple enough that a dropped byte is a lost step the
watchdog can detect, rather than a corrupted multi-byte frame.
