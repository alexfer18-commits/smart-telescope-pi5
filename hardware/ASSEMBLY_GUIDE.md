# Guía de ensamblaje — montura alt-azimut con reductora

Montura alt-azimut motorizada para una Sony ZV-E10 II, con Raspberry Pi 5 y
Hailo-8L como controlador. Los dos ejes llevan NEMA 23 con caja planetaria 10:1:
el motor entra en la caja, la caja mueve el eje de salida por un acople rígido, y
lo que gira es el plato, no el motor. Todo lo imprimible está en `hardware/cad/`,
lo que se compra en `hardware/BOM.md`, y el cableado en
`hardware/forma/wiring.md` (no se repite acá).

**Orden de lectura.** §1 es lo que hay que tener en la mesa, §2 el mapa para no
confundir azimut con altitud, §3 el orden real de montaje, §4 lo que rompe la
montura, §5 lo que se revisa antes de enchufar.

**Ajustes de impresión.** PETG, boquilla 0,4 mm, 4 paredes, 40 % de relleno,
0,2 mm de capa. PLA no: fluye bajo carga sostenida y a 40 °C al sol pierde el
apriete en una tarde. Ninguna pieza necesita soportes.

---

## 1. Inventario de piezas

### 1.1 Piezas imprimibles

| # | Pieza | Archivo (part=) | Cant. | Función |
|---|---|---|---|---|
| 1 | Soporte de reductor | `nema23_gearbox.scad` (bracket) | 2 | Placa 71 × 71 × 8 con rejilla NEMA 23 de 47,14 mm, pie de 50 mm con dos ranuras M6 y dos nervios |
| 2 | Acople impreso | `nema23_gearbox.scad` (coupler) | 0–2 | Repuesto del acople de aluminio: Ø20 × 24, bore 8 mm, dos prisioneros M4 por extremo |
| 3 | Plato de azimut | `az_axis_assembly.scad` (platter) | 1 | Disco Ø190 × 10 con 3 × M6 en círculo de 150 mm para los pies de la horquilla |
| 4 | Cubo de azimut | `az_axis_assembly.scad` (hub) | 1 | Ø90 × 8 con espiga de 8 mm que entra en el acople |
| 5 | Tapa de la torre | `az_axis_assembly.scad` (deck) | 1 | 190 × 190 × 8 con paso del acople y 4 × M5 |
| 6 | Base | `az_axis_assembly.scad` (base) | 1 | 240 × 240 × 8 con 4 × M8 al trípode |
| 7 | Hub de altitud | `alt_axis_assembly.scad` (shaft_hub) | 1 | Abraza el eje de 8 mm con prisionero M6 y lleva el saddle |
| 8 | Saddle de cámara | `alt_axis_assembly.scad` (saddle) | 1 | 90 × 90 × 14 con paso del tornillo 1/4-20 y 2 × M6 al hub |
| 9 | Pie de horquilla | `alt_axis_assembly.scad` (foot) | 2 | 70 × 110 × 10 con 2 × M6 al plato |
| 10 | Mejilla derecha | `alt_axis_assembly.scad` (cheek_right) | 1 | 14 × 90 × 130 con alojamiento del 608, paso del eje Ø8 y los 4 × M5 de la caja |
| 11 | Mejilla izquierda | `alt_axis_assembly.scad` (cheek_left) | 1 | Espejo de la derecha, sin la rejilla de la caja: 14 × 90 × 130 |
| 12 | Bandeja Pi + Hailo | `payload_mount.scad` (tray) | 1 | 105 × 80 × 4 con rejilla M2.5, orejas con ranura M5 y 4 separadores de 11 mm |

Los STL ya están en `hardware/cad/`. Para regenerar uno:

```bash
openscad -D 'part="bracket"'     -o hardware/cad/gearbox_bracket.stl  hardware/nema23_gearbox.scad
openscad -D 'part="cheek_right"' -o hardware/cad/alt_cheek_right.stl  hardware/alt_axis_assembly.scad
openscad -D 'part="cheek_left"'  -o hardware/cad/alt_cheek_left.stl   hardware/alt_axis_assembly.scad
```

Las mejillas se modelan en su posición de ensamble; al exportarlas sueltas se
deshace el desplazamiento en X y la base queda en z = 0. La derecha es la única
que lleva la rejilla de 47,14 mm de la caja reductora.

### 1.2 Piezas no imprimibles

| # | Pieza | Cant. | Detalle |
|---|---|---|---|
| 1 | NEMA 23 JK57HS76-3004X-04 | 2 | 1,8°/paso, 3,0 A/fase, 1,9 N·m, eje Ø8. Verificar que los dos sean iguales (~1,0 Ω por par de bobinas) |
| 2 | Caja planetaria 10:1 | 2 | Brida 57 mm, rejilla 47,14 mm, salida Ø8. **Medir la holgura antes de montar** (§4.1) |
| 3 | TB6600 | 2 | 9–42 V, 4 A, DIP 1/32 |
| 4 | Acople rígido 8→8 mm | 2 | Aluminio, Ø20 × 24. El impreso es repuesto |
| 5 | Rodamiento 608ZZ | 4 | 8 × 22 × 7. Dos por eje de altitud; uno de repuesto |
| 6 | Eje Ø8 × 300 mm | 1 | Acero inoxidable. Se corta en dos tramos: eje de altitud y espiga de azimut |
| 7 | Anillo de empuje Ø150 | 1 | Lazy susan de acero bajo el plato de azimut |
| 8 | Kit de extrusión 2020 | 1 | 4 × 500 mm + esquinas + tuercas en T. Base y torre |
| 9 | Tornillo 1/4-20 + placa | 1 | Fija la cámara al saddle |
| 10 | Electrónica | 1 juego | Pi 5 8 GB, Hailo-8L HAT+, ZV-E10 II, 2 × AS5600 + TCA9548A, GY-91, GPS NEO6M, TFT 5", INA219, fuente 24 V/10 A, buck 24→5 V/5 A |

---

## 2. Diagrama de ensamblaje

### 2.1 Cadena cinemática

```
   NEMA 23 #1 ──► caja 10:1 ──► acople ──► cubo ──► plato AZ ──► horquilla
                                                        │
                                                        ├──► NEMA 23 #2 ──► caja 10:1
                                                        │         └──► acople ──► eje ALT
                                                        │                       └──► hub ──► saddle ──► cámara
                                                        └──► bandeja Pi + Hailo
```

Los dos motores nunca se tocan. El de azimut arrastra el plato entero, con la
horquilla, el motor de altitud, la cámara y la electrónica. El de altitud solo
mueve el eje transversal y lo que cuelga de él.

### 2.2 Vista lateral (mirando hacia −Y)

```
                     ┌──────── cámara ZV-E10 II + 16-50 ────────┐
                     └──────────────────┬───────────────────────┘
                                   ╔════╧════╗  saddle 90 × 90
                                   ║  hub    ║  1/4-20
        ┌──────────────────────────╨─────────╨──────────────────────────┐
        │  horquilla: mejilla −X ── eje Ø8 ── mejilla +X ── caja+motor  │
        └──────────────────────────┬────────────────────────────────────┘
                                   │  pies 2 × M6
                     ╔═════════════╧═════════════╗
                     ║  plato AZ Ø190 × 10       ║
                     ╚═════════════╤═════════════╝
                          anillo de empuje Ø150
                     ╔═════════════╧═════════════╗
                     ║  tapa 190 × 190 × 8       ║
                     ╚═════════════╤═════════════╝
                          ┌────────┴────────┐
                          │  acople 8→8     │
                          └────────┬────────┘
                     ╔═════════════╧═════════════╗
                     ║  torre 170 × 170 × 150    ║
                     ║  caja 10:1 + NEMA 23 #1   ║
                     ╚═════════════╤═════════════╝
                     ╔═════════════╧═════════════╗
                     ║  base 240 × 240 × 8       ║
                     ╚═════════════╤═════════════╝
                              trípode (4 × M8)
```

### 2.3 Cotas que no se pueden cambiar

| Cota | Valor | Consecuencia si se cambia |
|---|---|---|
| Eje AZ | vertical, x = 0, y = 0 | Referencia de todo el montaje |
| Eje ALT | horizontal, a 115 mm sobre el plato | Mueve el centro de masa de la cámara |
| Separación de mejillas | 180 mm entre rodamientos | Menos, y el eje flexiona; más, y la horquilla se abre |
| Rejilla NEMA 23 | 47,14 mm, M5 | Es la norma; si no coincide, el motor no es NEMA 23 |
| Salida de caja | Ø8 | El acople y el hub están hechos para 8 mm |
| Altura de la torre | 150 mm | Caja (62) + motor (76) + 12 de holgura |

---

## 3. Orden de montaje (10 pasos)

Del motor hacia afuera. Primero el azimut completo, después la altitud, después
la cámara, al final la electrónica.

1. **Base y torre.** Base sobre el trípode con 4 × M8. Torre encima, 4 × M5.
   Comprobar que la torre está a plomo antes de seguir: una torre inclinada
   aparece como error de apuntado que ningún modelo corrige.
2. **Motor + caja dentro de la torre.** El conjunto entra por arriba, con el eje
   de salida hacia arriba. Atornillar la brida de la caja al soporte impreso con
   4 × M5 (2,5 N·m). **Prueba:** el eje de salida gira con dos dedos, sin ruido.
3. **Acople y tapa.** Acople rígido sobre el eje de salida, prisioneros M4 sobre
   caras planas limadas (0,8 N·m). Tapa encima, 4 × M5. **Prueba:** el acople
   sobresale lo justo para que el cubo lo abrace.
4. **Anillo de empuje y plato.** Anillo Ø150 sobre la tapa, plato encima con el
   cubo ya atornillado desde abajo (3 × M5). **Prueba:** el plato gira a mano con
   roce ligero, no libre. Si gira libre, el anillo no está precargado.
5. **Pies y mejillas.** Dos pies al plato (2 × M6 cada uno), dos mejillas a los
   pies (2 × M6 cada una). La mejilla +X lleva los 4 × M5 de la caja.
6. **Eje de altitud y rodamientos.** Eje Ø8 a través de las dos mejillas, con un
   608 en cada una. El hub abraza el eje entre los rodamientos con su prisionero
   M6. **Prueba:** el eje gira con dos dedos y no tiene juego radial.
7. **Motor + caja de altitud.** Brida de la caja contra la cara exterior de la
   mejilla +X, 4 × M5. Acople entre la salida y el eje. **Prueba:** girar el eje
   a mano 90° en ambos sentidos y sentir la holgura (§4.1).
8. **Saddle y cámara.** Saddle al hub con 2 × M6 (3 N·m). Tornillo 1/4-20 a la
   cámara, apretado a mano: el socket de la ZV-E10 II es de aleación y no aguanta
   más de 2 N·m. Nivelar la cámara con el GY-91 antes de apretar del todo.
9. **Bandeja y electrónica.** Bandeja al plato con 2 × M5. Pi 5 sobre la rejilla
   M2.5, HAT+ sobre los separadores de 11 mm, FFC de PCIe conectado. Cable USB-C
   a la cámara con lazo de servicio. Cableado según `forma/wiring.md`.
10. **Primera energización.** Fuente a 24 V con límite de 1 A, motores
    deshabilitados, comprobar 5,0 V en la Pi y 5,0 V en los optoacopladores.
    Después `EN 1` y un movimiento de 1° en cada eje.

---

## 4. Advertencias críticas

### 4.1 La holgura de la caja es el enemigo, no el par

Con la reductora hay **17,1 N·m** en la salida contra 0,74 N·m de carga: 23× de
margen, sin contrapeso. Lo que la caja introduce es holgura, y una planetaria
económica declara 15 arcmin, que es **150 % del presupuesto de 10 arcmin** del
paper.

Medirla antes de montar la cámara:

1. Bloquear el eje de salida con la mano.
2. Comandar 1° en un sentido y leer el AS5600.
3. Comandar 1° en el sentido contrario y volver a leer.
4. La diferencia es la holgura. Anotarla: ese número va al paper.

Si supera 30 arcmin, la caja no sirve para el objetivo de 10 arcmin ni con
compensación por software, y conviene cambiarla antes de construir el resto.

### 4.2 Los DIP del TB6600 no se configuran desde la Pi

No hay UART, no hay registro, no hay lectura. Lo que digan los interruptores es
lo que hace la montura. Ajustar **con el motor desconectado**: 1/32 (S1/S2/S3) y
3,0 A (S4/S5/S6). Los dos drivers al mismo valor.

### 4.3 Dos AS5600 no comparten bus

Los dos encoders tienen dirección fija 0x36. Sin el TCA9548A, uno de los dos no
responde y el experimento pierde un eje. Montar cada encoder en el **eje de
salida**, no en el del motor: en el del motor mide lo único que no está en duda.

### 4.4 Nunca desconectar un motor con 24 V puesto

El pico inductivo destruye el puente en H del TB6600 en el acto. Ni para
"probar rápido".

### 4.5 Nunca apuntar al sol, ni para probar el motor

La ZV-E10 II sin filtro se satura de forma permanente en menos de un segundo, y
el sensor es más caro que todo el instrumento.

| Tornillo | Dónde | Par |
|---|---|---|
| M2.5 | Pi 5 a la bandeja | 0,4 N·m |
| M4 prisionero | acople sobre el eje | 0,8 N·m |
| M5 | brida de caja al soporte, tapa a la torre | 2,5 N·m |
| M6 | pies, mejillas, saddle, prisionero del hub | 3,0 N·m máximo |
| M8 | base al trípode | 6,0 N·m |
| 1/4-20 | cámara al saddle | 2,0 N·m máximo, a mano |

Más par en PETG no sujeta más: arranca la rosca y deja la pieza inservible.

---

## 5. Checklist antes de encender

**Mecánica**

- [ ] Los 4 × M5 de cada caja están apretados y la brida asienta plana
- [ ] Los prisioneros del acople caen sobre caras planas limadas
- [ ] Los dos 608 giran libres, sin ruido y sin juego radial
- [ ] El plato AZ gira 360° con roce ligero del anillo de empuje
- [ ] El eje de altitud gira 90° en ambos sentidos y la holgura está medida
- [ ] La cámara está nivelada y el 1/4-20 apretado a mano
- [ ] El USB-C a la cámara tiene lazo y no queda tirante en ningún ángulo

**Antes de la primera energización**

- [ ] DIP del TB6600 en 1/32 y 3,0 A, en los dos drivers
- [ ] 100 µF / 35 V entre VCC y GND en cada driver
- [ ] Bobinas identificadas con polímetro: dos pares de ~1,0 Ω
- [ ] Buck a 5,1 V en vacío y polaridad verificada (invertirla mata el Pi)
- [ ] TCA9548A direccionado y los dos AS5600 responden en canales distintos
- [ ] El HAT+ enumera por PCIe (`lspci | grep Hailo`)

**En el primer arranque**

- [ ] `EN 1`: los dos ejes con par antes de cualquier movimiento
- [ ] 1° en cada eje y en cada sentido, con la cámara puesta
- [ ] La cámara entrega frame por UVC (`v4l2-ctl --list-devices`)
- [ ] TB6600 tibio al tacto a los 5 minutos, no quemando
- [ ] Límites de altitud activos (−5° a +95°)

Si algo de §5 falla, no seguir: cada punto es más barato de arreglar que lo que
rompe el siguiente.
