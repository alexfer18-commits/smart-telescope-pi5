# Bill of Materials — electrical and compute

Companion to `hardware/BOM.md`, which carries the full priced list. This page is
the electrical subset, in the order it gets wired. Prices are indicative retail,
USD, December 2026. ✅ owned · 🛒 to buy.

| Ref | Component | Part number | Qty | Unit | Subtotal | Status | Sourcing |
|---|---|---|---|---|---|---|---|
| U1 | Raspberry Pi 5, 8 GB | RASPBERRY-PI-5-8GB | 1 | 80.00 | 80.00 | ✅ | [raspberrypi.com](https://www.raspberrypi.com/products/raspberry-pi-5/) |
| HAT1 | Hailo-8L AI HAT+, 13 TOPS | HAILO-8L | 1 | 70.00 | 70.00 | 🛒 | [Amazon](https://www.amazon.com/s?k=Raspberry+Pi+AI+HAT+13+TOPS) |
| M1 | NEMA 23 stepper, azimuth | JK57HS76-3004X-04 | 1 | 30.00 | 30.00 | ✅ | invoice |
| M2 | NEMA 23 stepper, altitude | JK57HS76-3004X-04 | 1 | 30.00 | 30.00 | ✅ | invoice |
| GB1 | Planetary gearbox 10:1, azimuth | NEMA23-PG10 | 1 | 65.00 | 65.00 | 🛒 | [Amazon](https://www.amazon.com/s?k=nema+23+planetary+gearbox+10%3A1) |
| GB2 | Planetary gearbox 10:1, altitude | NEMA23-PG10 | 1 | 65.00 | 65.00 | 🛒 | [Amazon](https://www.amazon.com/s?k=nema+23+planetary+gearbox+10%3A1) |
| U2 | TB6600 driver, azimuth | TB6600 | 1 | 10.00 | 10.00 | ✅ | invoice |
| U3 | TB6600 driver, altitude | TB6600 | 1 | 10.00 | 10.00 | ✅ | invoice |
| PSU1 | 24 V / 10 A power supply | PSU-24V-10A | 1 | 30.00 | 30.00 | 🛒 | [Amazon](https://www.amazon.com/s?k=24V+10A+power+supply) |
| U4 | 24 V → 5 V / 5 A buck converter | BUCK-24V-5V-5A | 1 | 12.00 | 12.00 | 🛒 | [Amazon](https://www.amazon.com/s?k=24V+to+5V+5A+buck+converter+USB-C) |
| SEN1 | INA219 current/voltage monitor | INA219 | 1 | 5.00 | 5.00 | 🛒 | [Adafruit #904](https://www.adafruit.com/product/904) |
| SEN2 | AS5600 magnetic encoder, azimuth | AS5600 | 1 | 5.00 | 5.00 | ✅ | invoice |
| SEN3 | AS5600 magnetic encoder, altitude | AS5600 | 1 | 5.00 | 5.00 | 🛒 | [Amazon](https://www.amazon.com/s?k=AS5600+magnetic+encoder) |
| MUX1 | TCA9548A I²C multiplexer | TCA9548A | 1 | 5.00 | 5.00 | 🛒 | [Adafruit #2717](https://www.adafruit.com/product/2717) |
| SEN4 | GY-91 IMU (MPU9250 + BMP280) | GY-91 | 1 | 10.00 | 10.00 | ✅ | invoice |
| GPS1 | NEO6M GPS module | NEO6M | 1 | 10.00 | 10.00 | ✅ | invoice |
| DSP1 | TFT 5" HDMI 800×480 | TFT-5-HDMI | 1 | 30.00 | 30.00 | ✅ | invoice |
| CAM1 | Sony ZV-E10 II + E PZ 16-50 mm | ZVE10M2 | 1 | — | — | ✅ | not counted |
| C1 | Electrolytic capacitor 100 µF / 35 V | CAP-100UF-35V | 1 | 1.00 | 1.00 | 🛒 | local |
| C2 | Electrolytic capacitor 100 µF / 35 V | CAP-100UF-35V | 1 | 1.00 | 1.00 | 🛒 | local |

## Totals

| Scenario | USD |
|---|---|
| Owned (electrical, excluding camera) | 220 |
| To buy, without Hailo | 264 |
| To buy, with Hailo-8L | 334 |

The camera is excluded from every total: it costs more than the rest of the
instrument and is not a part this project buys.

## Why the TCA9548A is not optional

The AS5600 has a fixed I²C address (0x36). Two of them on one bus collide, and
the experiment needs one encoder per axis to separate azimuth from altitude
backlash. The multiplexer gives each encoder its own channel. It is the cheapest
part in the list and the one that most easily gets forgotten.
