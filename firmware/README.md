# Firmware

There are two ways to turn a step command into a pulse on the TB6600, and this
folder covers the second one.

**Default: no firmware.** `pi5-software/motor_controller.py` drives STEP/DIR/EN
directly from the Pi's GPIO through gpiozero's lgpio backend. With the 10:1
gearbox one output step is 20 arcsec, and the loop closes every few seconds, so
Linux scheduling jitter of a few hundred microseconds costs well under a pixel.

**Optional: `stepper_bridge.ino`.** When jitter does matter — long focal length,
or a mount where the pulse train competes with image capture — move it onto a
microcontroller and let the Pi send one line per step over USB serial. That is
the protocol `SerialBackend` in `motor_controller.py` speaks. Flash the sketch
to any AVR/ESP32 board, wire the drivers to it, and construct
`MotorController(SerialBackend("/dev/ttyACM0"))`.

## TB6600 setup, because getting this wrong destroys motors

The TB6600 has **no UART**. Everything is DIP switches and a trim pot. Set them
before the first power-up, with the motor disconnected.

| Setting | Value | How |
|---|---|---|
| Microstepping | **1/32** | S1=ON, S2=ON, S3=OFF (check the silkscreen on your unit) |
| Current | **3.0 A** | S4/S5/S6 to the 3.0 A row; the JK57HS76 is rated 3.0 A/phase |
| Decay mode | fast | S7=OFF, S8=OFF unless the motor resonates at low speed |
| Supply | **24 V** | 9–42 V accepted; 12 V drops the torque curve badly |
| Step pulse | ≥ 2.2 µs | the sketch sends 5 µs |
| Enable | active low | ENA+ high or floating disables the coils (no holding torque) |

The heatsink is not decorative. At 3.0 A the TB6600 reaches ~60 °C without
airflow; the enclosure in `hardware/az_axis_assembly.scad` has six vent slots
for that reason. Mount both drivers where air moves and never stack them.

**Current setting is the one that matters.** Too high and the motor cooks; too
low and it loses steps under the gearbox's reflected inertia. 3.0 A is the
motor's rating, not a margin: if the mount stalls, fix the mechanics before
turning the pot up.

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
watchdog can detect, rather than a corrupted multi-byte frame. At 10 °/s the
mount needs 1778 steps/s, well inside that ceiling.

## Why a bridge at all, if the Pi can do it

At 1/32 and 10:1 the Pi must emit 1778 pulses/s for a 10 °/s slew. gpiozero on
lgpio handles that, but each pulse is a Python call and a syscall, so a garbage
collection pause becomes a lost step. The bridge makes the pulse train
independent of the Pi's scheduler. Whether that shows up in the pointing error
is one of the things the experiment measures, not something this file asserts.
