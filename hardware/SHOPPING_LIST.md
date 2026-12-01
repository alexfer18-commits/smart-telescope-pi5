# Lista de compras — montura alt-azimut con reductora

Solo lo que falta. La Pi 5, los dos NEMA 23, los dos TB6600, los encoders, el
IMU, el GPS, el TFT y la cámara ya están en casa. Precios indicativos en USD,
diciembre 2026.

## Camino crítico — $165

Lo que tiene plazo largo o sin lo cual no hay instrumento.

| Componente | Especificación | Cant. | Precio | Link | Prioridad |
|---|---|---|---|---|---|
| **Reductora planetaria** | NEMA 23, 10:1, holgura ≤15 arcmin, salida 8 mm | 2 | $130 | [Amazon](https://www.amazon.com/s?k=nema+23+planetary+gearbox+10%3A1) | **Crítica** |
| Fuente 24 V | 10 A mínimo, 240 W, regulada | 1 | $30 | [Amazon](https://www.amazon.com/s?k=24V+10A+power+supply) | **Alta** |
| Extrusión 2020 | 4 × 500 mm + esquinas + T-nuts | 1 kit | $35 | [Amazon](https://www.amazon.com/s?k=2020+aluminum+extrusion+kit) | **Alta** |

**Subtotal crítico: $195.** La reductora decide si el instrumento alcanza los
10 arcmin; sin ella el NEMA 23 a 1/32 da 3.375 arcmin/paso y el error de paso
queda en ±5.4 arcmin, que consume más de la mitad del presupuesto.

## Electrónica de potencia

| Componente | Especificación | Cant. | Precio | Link | Prioridad |
|---|---|---|---|---|---|
| Buck 24→5 V | 5 V / 5 A, ≥ 90 % | 1 | $12 | [Amazon](https://www.amazon.com/s?k=24V+to+5V+5A+buck+converter+USB-C) | **Alta** |
| Condensador | 100 µF / 35 V electrolítico | 2 | $2 | [Amazon](https://www.amazon.com/s?k=100uF+35V+electrolytic+capacitor) | **Alta** |
| INA219 | shunt I²C, 0x40 | 1 | $5 | [Adafruit #904](https://www.adafruit.com/product/904) | Media |

Los dos condensadores van uno por TB6600, en la bornera de alimentación. Sin
ellos el driver se recalienta en los picos de corriente y el motor pierde pasos
sin aviso.

## Mecánica y fijación

| Componente | Especificación | Cant. | Precio | Link | Prioridad |
|---|---|---|---|---|---|
| Tornillería | M3, M4, M5, M6, M8 + nyloc | 1 kit | $15 | [Amazon](https://www.amazon.com/s?k=m3+m4+m5+stainless+socket+head+assortment) | **Alta** |
| Rodamientos 608ZZ | 8×22×7, sellados | 4 | $6 | [Amazon](https://www.amazon.com/s?k=608ZZ+bearing+8x22x7) | **Alta** |
| Eje Ø8 | acero inoxidable, 8 × 300 mm | 1 | $8 | [Amazon](https://www.amazon.com/s?k=8mm+stainless+steel+rod+300mm) | **Alta** |
| Anillo de empuje | lazy susan Ø150 mm, acero | 1 | $10 | [Amazon](https://www.amazon.com/s?k=lazy+susan+bearing+150mm) | Media |
| Insertos térmicos | M3, M4, M5 para PETG | 1 kit | $9 | [Amazon](https://www.amazon.com/s?k=heat+set+inserts+m3+m4+m5+kit) | Media |
| Acople rígido | 8→8 mm, 20 mm diá., prisioneros M4 | 2 | $12 | [Amazon](https://www.amazon.com/s?k=8mm+rigid+shaft+coupler) | **Alta** |
| Placa de cámara | 1/4-20, aluminio | 1 | $5 | [Amazon](https://www.amazon.com/s?k=1%2F4-20+camera+mounting+plate) | Media |
| Trípode | cualquier EQ-1/GEM con plato 1/4" o 3/8" | 1 | — | ya disponible | Media |

## Medición y opcionales

| Componente | Especificación | Cant. | Precio | Link | Prioridad |
|---|---|---|---|---|---|
| AS5600 extra | 12 bits, I²C, para el segundo eje | 1 | $5 | [Amazon](https://www.amazon.com/s?k=AS5600+magnetic+encoder) | **Alta** |
| TCA9548A | multiplexor I²C, dos AS5600 a 0x36 | 1 | $5 | [Adafruit #2717](https://www.adafruit.com/product/2717) | **Alta** |
| Hailo-8L AI HAT+ | 13 TOPS, PCIe, para E2 | 0–1 | $70 | [Amazon](https://www.amazon.com/s?k=Raspberry+Pi+AI+HAT+13+TOPS) | Media |

## Resumen

| Bloque | Coste |
|---|---|
| Camino crítico (2 reductoras, fuente 24 V, extrusión) | $195 |
| Potencia (buck, condensadores, INA219) | $19 |
| Mecánica y fijación | $65 |
| Medición (segundo AS5600 + mux) | $10 |
| **Total del carrito sin Hailo** | **$289** |
| Opcional Hailo-8L | +$70 |

El carrito ($289) supera el "por comprar" del BOM ($264) por $25: el BOM agrupa
tornillería, rodamientos, eje e insertos en una sola línea de $30, y pedirlos
por separado cuesta $65. Para pagar usa el carrito; para citar el coste del
instrumento usa el BOM.

## Orden de pedido sugerido

1. **Reductoras ($130).** Plazo más largo y decisión irreversible: si la holgura
   declarada supera 20 arcmin, busca otra antes de comprar. Mientras llegan, se
   imprimen las piezas y se prueba el ajuste de los rodamientos.
2. **Extrusión 2020 ($35)** en el mismo pedido, para no pagar dos envíos.
3. **Tornillería + rodamientos + eje + insertos + acoples ($50).** Sin esto la
   extrusión no se monta aunque llegue antes.
4. **Fuente 24 V + buck + condensadores ($44).** Cuando ya haya algo que mover.
5. **Segundo AS5600 ($5)** antes de la primera sesión de caracterización.
6. **INA219 ($5)** antes de la primera medición de energía, no antes.
7. **Hailo-8L ($70)** solo cuando exista el host x86 para compilar el `.hef`.
   Comprarlo antes no desbloquea la condición E2.

**Camino crítico: 2 reductoras + fuente 24 V + aluminio 2020 = $195.**
