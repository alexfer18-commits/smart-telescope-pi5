# Bill of Materials

Prices are indicative retail, USD, November 2026. The design target is a
pointing instrument, not an imaging rig: the guidescope is deliberately modest.

**Status legend.** ✅ already owned · 🛒 still to buy. The running total at the
bottom counts **only the 🛒 rows**, because the ✅ rows are already paid for.

| # | Componente | Modelo | Cant. | Unit. (USD) | Subtotal | Estado | Proveedor sugerido |
|---|---|---|---|---|---|---|---|
| 1 | Compute | Raspberry Pi 5, 8 GB | 1 | 80 | 80 | ✅ En posesión | — |
| 2 | Steppers (azimut + altitud) | NEMA 17, 17HS4401 | 2 | 15 | 30 | ✅ En posesión (2 unidades) | — |
| 3 | Sensor | Raspberry Pi Camera Module 3 (standard) | 1 | 25 | 25 | 🛒 Por comprar | [Adafruit #5657](https://www.adafruit.com/product/5657) |
| 4 | Drivers | TMC2209 carrier (Rsense 0,11 Ω, UART) | 2 | 7,50 | 15 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=TMC2209+stepper+driver) |
| 5 | PSU | 12 V / 5 A brick | 1 | 15 | 15 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=12V+5A+power+supply+5.5mm+barrel) |
| 6 | DC-DC | 12 V → 5 V / 5 A buck (Pi 5 rail) | 1 | 8 | 8 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=12V+to+5V+5A+buck+converter+USB-C) |
| 7 | Frame | Extrusión 2020: 4 × 500 mm + esquinas + T-nuts | 1 kit | 30 | 30 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=2020+aluminum+extrusion+kit) |
| 8 | Mechanics | 4 × 608ZZ (**se usan 3**), eje Ø8 × 300, tornillería M2–M6, insertos | 1 kit | 20 | 20 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=608ZZ+bearing+8x22x7) + 3D print |
| 9 | Optics | 50 mm guidescope, 200 mm FL | 1 | 55 | 55 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=50mm+guidescope+200mm) |
| 10 | Telemetry | INA219 shunt monitor | 1 | 5 | 5 | 🛒 Por comprar | [Adafruit #904](https://www.adafruit.com/product/904) |
| 11 | Accelerator (opcional) | Hailo-8L AI HAT+ (13 TOPS) | 0–1 | 70 | 0 / 70 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=Raspberry+Pi+AI+HAT+13+TOPS) |

## Total

| Escenario | Suma |
|---|---|
| En posesión (ya pagado) | **$110** (líneas 1–2: Pi 5 + 2 × NEMA 17) |
| **Por comprar, sin acelerador** | **$173** (líneas 3–10) |
| Por comprar, con Hailo-8L | $243 (líneas 3–11) |
| Coste total del instrumento, sin acelerador | $283 |
| Coste total del instrumento, con acelerador | $353 |

Dos líneas cambiaron respecto a la revisión anterior. Los **motores** pasan de
🛒 a ✅ (−$15 en la compra, sin mover el total, porque ya estaban sumados). Los
**drivers** pasan de 2 × A4988 ($10) a 2 × TMC2209 ($15): +$5, a cambio de 1/256
en vez de 1/16 (0,42 arcmin/paso contra 6,75) y del UART. Neto sobre el total
del instrumento: **$278 → $283**.

El **segundo 608 del eje de altitud** no añade una línea: el kit de mecánica ya
trae 4 y ahora se usan 3 (torre AZ, pared ALT y plato del saddle), con uno de
repuesto. Coste del cambio: **$0**.

Respecto al primer esbozo del BOM, que listaba los dos
motores como compra, el ahorro en la compra sí es de **$30**.

## Note on the two NEMA 17 in possession

> Both motors are 17HS4401 (1.8°/step, 1.7A/phase, 40 N·cm holding torque).
> Verify they are identical before assembly — mismatched motors would break the
> control loop symmetry.

A quick check, before they go on the mount: same label on both bodies, and the
four coil leads read ~2.4 Ω per phase pair with a multimeter (§3.2 of the
assembly guide). Two different 17HS4401 batches rarely differ, but a 40 N·cm and
a 45 N·cm unit on opposite axes show up as unequal settling times and a control
loop tuned for one axis that overshoots on the other.

The same note in Spanish, kept from the previous revision because it is what
fixes the driver current:

> El NEMA 17 en posesión (17HS4401) tiene 1.8°/step, 1.7 A por fase. Verificar
> que el driver soporte esta corriente.

Con el TMC2209 la respuesta cambia de signo: **sí a 1.2 A, y con margen**. El
TMC2209 entrega hasta 2 A RMS con disipador, así que el límite ya no es el chip
sino lo que se le pida. `docs/mechanical_analysis.md` calcula que el par
necesario con el tubo equilibrado es ~0.045 N·m contra los 0.28 N·m disponibles:
**1.2 A RMS da más de 6× de margen** y el driver ni se calienta.

Fórmula del datasheet con Rsense = 0.11 Ω (el valor de los módulos habituales):

```
I_RMS = (Vref / 2.5 V) × (325 mV / (Rsense + 20 mΩ)) / √2  =  0.707 × Vref
Vref(0.85 V) = 0.60 A RMS      Vref(1.70 V) = 1.20 A RMS
```

El ajuste de este BOM es **Vref = 0.85 V**, o sea 0.60 A RMS: el motor queda al
35 % de su corriente nominal y el margen de par baja de 6× a ~3×. El presupuesto
de ±8 mm de `docs/mechanical_analysis.md` supone 1.2 A; si se quiere ese
presupuesto, Vref = 1.70 V.

Procedimiento y advertencias en `hardware/forma/wiring.md` §4. Los dos drivers
se ajustan **al mismo Vref**, o el eje de altitud se quedará corto antes que el
de azimut.

## Two corrections to the original sketch of this BOM

1. **The 12 V rail cannot feed the Pi.** TMC2209 needs 4.75–29 V for the steppers;
   the Pi 5 needs a clean 5 V / 5 A. A buck converter is not optional — it is
   the difference between a working instrument and a brown-out loop.
2. **The guidescope adds $55.** It is in the BOM because the plate scale
   (≈ 6.9 arcsec/px at 200 mm with 1.55 µm pixels, 2×2 binned) is what makes
   the pointing-error claim measurable. Without it the camera has a 66° field
   and no astrometric solution is stable enough to be a reference.

Costs exclude the host used for model training, any 3D-printing time, and the
x86 host needed to compile the Hailo HEF (`docs/architecture.md`).
Print files: `hardware/*.scad` (OpenSCAD 2021.01 or newer).
