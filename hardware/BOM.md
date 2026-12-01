# Bill of Materials

Precios indicativos en USD, diciembre 2026. El objetivo es un instrumento de
apuntado con cámara mirrorless, no un equipo de astrofotografía de cielo
profundo: la óptica es la lente de kit.

**Leyenda.** ✅ ya en posesión · 🛒 por comprar. El total del pie cuenta **solo
las filas 🛒**, porque las ✅ ya están pagadas.

| # | Componente | Modelo | Cant. | Unit. (USD) | Subtotal | Estado | Proveedor sugerido |
|---|---|---|---|---|---|---|---|
| 1 | Cómputo | Raspberry Pi 5, 8 GB | 1 | 80 | 80 | ✅ En posesión | — |
| 2 | Acelerador | Hailo-8L AI HAT+ (13 TOPS) | 1 | 70 | 70 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=Raspberry+Pi+AI+HAT+13+TOPS) |
| 3 | Motores | NEMA 23 JK57HS76-3004X-04 (3.0 A, 1.9 N·m) | 2 | 30 | 60 | ✅ En posesión | — |
| 4 | Drivers | TB6600 9–42 V, 4 A, 1/1–1/32 | 2 | 10 | 20 | ✅ En posesión | — |
| 5 | **Reductores** | Planetaria NEMA 23, 10:1, holgura ≤15 arcmin | 2 | 65 | 130 | 🛒 **Por comprar** | [Amazon](https://www.amazon.com/s?k=nema+23+planetary+gearbox+10%3A1) |
| 6 | Sensor | Sony ZV-E10 II (cuerpo) + lente E PZ 16-50 mm | 1 | — | — | ✅ En posesión | — |
| 7 | Encoder | AS5600, 12 bits, I²C | 2 | 5 | 10 | ✅ En posesión (1) | — |
| 8 | IMU | GY-91 (MPU9250 + BMP280) | 1 | 10 | 10 | ✅ En posesión | — |
| 9 | GNSS | GPS NEO6M | 1 | 10 | 10 | ✅ En posesión | — |
| 10 | Pantalla | TFT 5" HDMI 800×480 | 1 | 30 | 30 | ✅ En posesión | — |
| 11 | PSU | Fuente 24 V / 10 A (240 W) | 1 | 30 | 30 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=24V+10A+power+supply) |
| 12 | DC-DC | Buck 24 V → 5 V / 5 A (Pi 5 + periféricos) | 1 | 12 | 12 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=24V+to+5V+5A+buck+converter) |
| 13 | Marco | Extrusión 2020: 4 × 500 mm + esquinas + T-nuts | 1 kit | 35 | 35 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=2020+aluminum+extrusion+kit) |
| 14 | Mecánica | 4 × 608ZZ, eje Ø8 × 300, tornillería M3–M8, insertos | 1 kit | 30 | 30 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=608ZZ+bearing+8x22x7) + impresión 3D |
| 15 | Acople | Acople rígido 8→8 mm, 20 mm diá. | 2 | 6 | 12 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=8mm+rigid+shaft+coupler) |
| 16 | Energía | INA219 shunt I²C (medición de energía) | 1 | 5 | 5 | 🛒 Por comprar | [Adafruit #904](https://www.adafruit.com/product/904) |
| 17 | Fijación | Tornillo 1/4-20 + placa de cámara | 1 | 5 | 5 | 🛒 Por comprar | [Amazon](https://www.amazon.com/s?k=1%2F4-20+camera+mounting+plate) |
| 18 | Bus I²C | TCA9548A, multiplexor 8 canales (dos AS5600 a 0x36) | 1 | 5 | 5 | 🛒 Por comprar | [Adafruit #2717](https://www.adafruit.com/product/2717) |

## Total

| Escenario | Suma |
|---|---|
| En posesión (ya pagado, sin cámara) | **$220** (líneas 1, 3, 4, 7–10) |
| **Por comprar, sin Hailo** | **$264** (líneas 5, 11–18) |
| Por comprar, con Hailo-8L | **$334** |
| Instrumento completo, sin Hailo | $484 |
| Instrumento completo, con Hailo | $554 |

La cámara no entra en la suma: la ZV-E10 II cuesta más que todo el resto del
instrumento junto y no es un componente que este proyecto compre. Se reporta
aparte para que la comparación con una montura comercial sea honesta.

## Qué cambió respecto a la revisión anterior

| Cambio | Efecto |
|---|---|
| NEMA 17 → NEMA 23 | +$30 en motores (ya en posesión) |
| TMC2209 → TB6600 | −$5 (ya en posesión) |
| **Reductoras planetarias 10:1** | **+$130, la compra que decide el proyecto** |
| 12 V / 5 A → 24 V / 10 A | +$15 |
| Buck 12→5 → 24→5 | +$4 |
| Camera Module 3 → ZV-E10 II | −$25 de compra, cámara ya en posesión |
| Guidescope 50 mm → lente de kit | −$55 |
| Acoples rígidos 8→8 | +$12 |
| Placa de cámara 1/4-20 | +$5 |

El total a comprar pasa de **$173 a $334** con Hailo. El aumento es casi todo la
reductora, y es el gasto que convierte el proyecto de "otra montura motorizada"
en el experimento que el paper describe.

## Notas de selección

**La reductora.** Es la pieza crítica y la única que puede hundir el objetivo de
10 arcmin. Buscar planetaria NEMA 23 con:

- relación 10:1 (5:1 también sirve, pero deja menos margen de par);
- holgura declarada ≤ 15 arcmin referida a la salida, idealmente ≤ 5 arcmin;
- eje de salida 8 mm, para reutilizar el acople y el hub;
- brida de 57 mm con la rejilla 47.14 mm, para atornillar al soporte impreso.

Si el proveedor no declara holgura, asumir 20–30 arcmin. El AS5600 la mide en
una tarde y ese número es el que entra al paper.

**El Hailo-8L** aparece como compra porque no está en la factura. Si ya lo
tienes, muévelo a ✅ y el total a comprar baja a **$264**.

**Los dos AS5600.** La factura trae uno. El segundo va en el otro eje: sin
encoder en ambos no se puede separar holgura de azimut y de altitud, y el modelo
necesita las dos señales. Cuesta $5 y es el instrumento de medida del
experimento.

**Lo que no se compra.** Guidescope, Camera Module 3, TMC2209, fuente de 12 V y
buck de 12 V quedan fuera: el cambio de sensor y de driver los vuelve inútiles.
