# Guía de ensamblaje — montura alt-azimut (diseño v2)

Montura alt-azimut motorizada para un tubo de Ø60 mm, con Raspberry Pi 5 como
controlador. Los dos ejes son de transmisión directa: el eje del motor entra en
el cubo, el cubo pasa por un rodamiento 608 y lo que gira es la brida, no el
motor. Todo lo imprimible está en `hardware/cad/`, todo lo que se compra en
`hardware/BOM.md`, y el cableado en `hardware/forma/wiring.md` (no se repite acá).

**Orden de lectura.** §1 es lo que hay que tener en la mesa, §2 es el mapa para
no confundir el eje de azimut con el de altitud, §3 es el orden real de montaje,
§4 las cuatro cosas que rompen la montura, §5 lo que se revisa antes de enchufar.

**Ajustes de impresión para todas las piezas.** PETG, boquilla 0,4 mm, 4 paredes,
40 % de relleno, 0,2 mm de capa. PLA no: fluye bajo carga sostenida y a 40 °C al
sol pierde el apriete en una tarde. Ninguna pieza lleva soportes, salvo el
bracket de cámara, que se imprime girado 180° sobre X.

---

## 1. Inventario de piezas

### 1.1 Piezas imprimibles (8)

| # | Pieza | Archivo | Cant. | Función |
|---|---|---|---|---|
| 1 | Bracket cámara v3 | `cad/camera_bracket_v3.scad` | 1 | Plato 40 × 40 con patrón M2 de la Camera 3 (21 × 12,5) y un vástago Ø12 de 30 mm con bore Ø8,4 para la varilla M8 |
| 2 | Bracket contrapeso | `cad/counterweight_bracket.scad` | 1 | Base 30 × 30 con 4 × Ø3,4 y manguito cuadrado 16 mm, bore Ø8,4 vertical y prisionero M4. Agarra la varilla del contrapeso |
| 3 | Montura AZ v2 | `cad/az_motor_mount_v2.scad` | 1 | Plato 50 × 50 × 6, torre Ø30 hasta z = 46, asiento del 608 en z 39..46 y alojamiento del cubo Ø22 |
| 4 | Cubo AZ v2 | `cad/az_coupling_hub_v2.scad` | 1 | Base Ø20 (z 1..21) → copa Ø12 → vástago Ø7,95 por el 608 → brida Ø35 sobre la torre (z 46..52), 4 × Ø4,5 en r = 12,5 |
| 5 | Montura ALT | `cad/alt_motor_mount.scad` | 1 | Misma placa y pestañas que la AZ, pero dos paredes verticales: motor en y −24..−18, rodamiento en y 16..24, eje de altitud en z = 60 sobre la placa |
| 6 | Cubo ALT | `cad/alt_coupling_hub.scad` | 1 | Base Ø17 → cono → hombro Ø11 → pista Ø8,10 del 608 de la pared (y 17..24) → vástago Ø7,95 → segunda pista Ø8,10 (y 41..47,5) donde prensa el 608 del saddle. Total 65,5 mm, punta en y = 48. Dos prisioneros M4 (y = 32 y 37, 90° entre sí) |
| 7 | Saddle A | `cad/saddle.scad` | 1 | Mitad con el plato base: 19 × 26 × 26 (y 29..48). Bore Ø8,2, **asiento del segundo 608** Ø22,1 × 7 con labio Ø19, y dos pasajes Ø4,6 para los prisioneros del cubo ALT (y = 32 y 37) |
| 8 | Saddle B | `cad/saddle.scad` | 1 | Mitad del anillo con los dos agujeros M6 del lado de la costura |

Las dos mitades del saddle se imprimen juntas, con el eje del tubo vertical (+Z
en el archivo) y 10 mm de separación: 82 g de PETG en total (A ~48 g / B ~34 g),
sin soportes. Los únicos puentes son el cuello Ø16 (7 mm) y los techos de los
agujeros (5–6 mm). El anillo pasa de 20 a 26 mm de ancho para que el asiento
Ø22,1 del rodamiento quepa entero dentro del plato base.

**Los separadores se imprimen o se compran.** `cad/az_standoff.scad` da un
separador Ø10 × 45; son 8 en total y salen gratis en PETG: 4 debajo de la placa
AZ (sobre la base fija, 5 mm de aire sobre el motor) y 4 debajo de la placa ALT
(sobre el brazo giratorio). Si se compran, son $0,90 cada uno (BOM
`SPAC1`–`SPAC8`).

### 1.2 Piezas no imprimibles (8)

| # | Pieza | Cant. | Detalle |
|---|---|---|---|
| 1 | Rodamiento 608ZZ | 3 | 8 × 22 × 7. Torre AZ (z 39..46), pared ALT (y 16..24) y **plato del saddle (y 41..48)**. El kit `MECH2` trae 4: queda uno de repuesto |
| 2 | Separadores M4 Ø10 × 45 | 8 | Aluminio, o impresos desde `az_standoff.scad`. 4 bajo la placa AZ (5 mm de aire sobre el motor de 40 mm) y 4 bajo la placa ALT |
| 3 | Tornillería | — | M3 × 10 (motor, 8 uds), M4 prisioneros (4 uds: 2 cubos + 2 saddle), M6 × 35 + tuerca + arandela (2 uds), M3 autoterrajantes (cámara/contrapeso), tuercas en T y escuadras para el 2020, insertos térmicos M3/M4 |
| 4 | Loctite 638 (10 ml) | 1 | Retenedor de cilindros: fija la pista interna del 608 al cubo. Sin esto el rodamiento gira en falso |
| 5 | Tubo Ø60 × 500 mm | 1 | Guía de 50 mm, 200 mm de focal. Entra en el bore Ø60,4 con 0,2 mm radial |
| 6 | Kit de extrusión 2020 | 1 | 4 × 500 mm + esquinas + tuercas en T. Base fija en el trípode y un recorte de 300–350 mm que hace de brazo giratorio |
| 7 | NEMA 17 17HS4401 | 2 | 1,8°/paso, 1,7 A/fase, 40 N·cm, eje Ø5 de 24 mm. Uno por eje, verificados iguales (~2,4 Ω por par de bobinas) |
| 8 | Electrónica | 1 juego | Pi 5 8 GB, Camera Module 3 + ribbon CSI, 2 × TMC2209 (UART, Rsense 0,11 Ω), 2 × 100 µF/25 V, fuente 12 V/5 A, buck 12→5 V/5 A, INA219 |

### 1.3 Tres piezas que el CAD todavía no tiene

Están fuera de las 8 + 8 porque no existen como archivo. Sin ellas el montaje se
frena, así que van acá con nombre y medida:

1. **Adaptador brida AZ → brazo.** La brida del cubo AZ tiene 4 × Ø4,5 en un
   círculo Ø25; el 2020 no llega a ese radio (su cara mide 20 mm). Hace falta una
   placa de 5 mm —aluminio de 70 × 70, o PETG— con 4 × Ø5 a r = 12,5 del lado de
   la brida y el patrón del brazo del otro (4 × Ø5 con tuercas en T). Es la pieza
   que transmite **todo** el giro azimutal al tubo.
2. **Bandeja del Pi 5.** El `hardware/pi5_camera_mount.scad` viejo es de la
   versión anterior y no encaja en nada de esto. Hace falta una bandeja con
   ranuras de ventilación y separadores de 10 mm, montada sobre el tubo o sobre
   el brazo del 2020. No cerrarla: el Pi 5 estrangula a ~80 °C.
3. **Varilla M8** para el contrapeso y la cámara. Los dos brackets llevan bore
   Ø8,4 y no hay varilla en el BOM: un espárrago M8 × 100 con tuerca cubre el
   contrapeso. El bracket de cámara, además, no tiene base para atornillar: la
   varilla necesita una abrazadera o un soporte que la fije al tubo.

Y un dato del BOM que ya no se usa: el **eje Ø8 × 300 del kit `MECH2` sobra**. En
el diseño v2 el cubo abraza directamente el eje Ø5 del motor (bore ciego Ø5,2) y
el Ø7,95 es el vástago impreso que pasa por el rodamiento.

---

## 2. Diagrama de ensamblaje

### 2.1 Vista lateral (mirando hacia −Y)

El eje azimutal es la vertical que pasa por x = 0. El tubo está en y = 89, o sea
por delante del plano de corte: se dibuja en trazo fino, colgando del muñón.

```
                  ┌──────────────── tubo Ø60 × 500 (eje X) ─────────────┐
                  └───────────────────────┬──────────────────────────────┘
                                          │  saddle A + B (Ø76 × 26)
                        ╔═════════════════╧═════════════════╗
                        ║ montura ALT — placa 50 × 50 × 6   ║
                        ╚═════════════════╤═════════════════╝
                                          │  4 separadores Ø10 × 45
        ╔═════════════════════════════════╧═════════════════════════════╗
        ║  brazo 2020 giratorio (en X): extremo libre → montura ALT     ║
        ╚═════════════════════════════════╤═════════════════════════════╝
                                          │  adaptador 5 mm (§1.3)
                              ┌───────────┴───────────┐
                              │   brida Ø35, 4 × M4   │   z 46..52
                              └───────────┬───────────┘
                                    ┌─────┴─────┐
                                    │   608ZZ   │   z 39..46
                                    └─────┬─────┘
                          ┌───────────────┴───────────────┐
                          │  torre Ø30 (montura AZ v2)    │   z 6..46
                          │  cubo AZ Ø20 en el hueco Ø22  │   z 1..21
                          └───────────────┬───────────────┘
                          placa AZ 50 × 50 × 6   z 0..6
        ┌─────────────┬───────────────────┴───────────────────┬─────────────┐
        │ separador   │        NEMA 17 #1 (40 mm de alto)      │  separador  │
        │ Ø10 × 45    │        colgado bajo la placa           │  Ø10 × 45   │
        └─────────────┴───────────────────┬───────────────────┴─────────────┘
                                    perfil 2020 (fijo)
```

La cadena es, del motor hacia afuera: **motor #1 → cubo AZ → 608 → brida →
adaptador → brazo → placa ALT → (motor #2, 608, cubo ALT, muñón) → saddle →
tubo**. Los dos motores nunca se tocan: cada uno mueve su eje y el de azimut
arrastra el conjunto entero, incluida la montura de altitud y el tubo.

### 2.2 Vista frontal (mirando hacia −X)

Es la vista que importa para el eje de altitud: el motor cuelga hacia −Y, el
muñón sale hacia +Y y el tubo queda del lado del muñón.

```
   −Y ◄──────────────────────────────────────────────────────────► +Y
                  ┌──────────┐
   [NEMA 17 #2]───┤  pared   ├─608─┬── vástago ──┬─608─[ saddle ]──( tubo Ø60 )
    motor, 40 mm  │  motor   │     │  Ø7,95      │      Ø76 × 26
       y −24..−18 └──────────┘     │  y 24..41   │
                    pared del      └─────────────┘
                    rodamiento      65 mm hasta el eje del tubo
                     y 16..24       los dos 608, a 24 mm entre centros
                  placa ALT 50 × 50 × 6, eje de altitud a 60 mm sobre la placa
```

El saddle gira sobre el eje Y, así que el plato base (y 29..48) nunca puede
tocar la pared del rodamiento (y 16..24): están separados en Y y la rotación
conserva esa separación. Verificado con barrido de 0 a 90°: cero interferencia.
La cara que mira al rodamiento es la del plato base; si el saddle entra al revés,
el anillo queda del lado del motor y no hay forma de meter el tubo.

### 2.3 Cotas que no se pueden cambiar

| Cota | Valor | Consecuencia si se cambia |
|---|---|---|
| Eje AZ | vertical, x = 0 | Es la referencia de todo el montaje |
| Eje ALT | horizontal, en z = 60 sobre la placa ALT, 65 mm del rodamiento del saddle | Mueve el centro de masas del tubo y con él el par de gravedad |
| Muñón | Ø7,95, y 24..41, punta en y = 48 | Más corto no llega al 608 del saddle; más largo empuja contra el cuello del anillo. Las dos pistas Ø8,10 están a 24 mm entre centros |
| Brida AZ | Ø35, 4 × Ø4,5 en r = 12,5 | Es la interfaz del adaptador |
| Pestañas | 4 × Ø4,5 en (±10, ±30), 20 × 60 | Mismo patrón en las dos placas: 4 a la base fija (AZ) y 4 al extremo del brazo (ALT) |
| Brazo | del centro de la brida al extremo libre | Cuanto más largo, más palanca del tubo sobre el 608 y sobre el vástago del cubo AZ |
| Anillo del saddle | Ø76, bore Ø60,4 × 26 | Ø60,4 da 0,2 mm radial; si el tubo no entra, subir a Ø60,8 |

---

## 3. Orden de montaje (10 pasos)

Del motor hacia afuera. Primero el azimut completo, después la altitud, después
el tubo, al final la cámara. No adelantar el tubo: con el tubo puesto no se
llega al prisionero del cubo AZ.

1. **Armar la base.** Perfil 2020 sobre la mesa, con las escuadras. Marcar el
   grupo de 4 agujeros (20 × 60) de la montura AZ; los separadores se atornillan
   primero a la placa con M4 y después al perfil con tuercas en T.
2. **Rodamiento y cubo AZ.** 608 en el asiento de z 39..46, pista externa
   apoyada en el escalón. Cubo AZ **desde abajo**: base Ø20 por el agujero Ø24
   de la placa y el hueco Ø22, vástago por el 608, brida Ø35 apoyada en la torre.
   Va antes que el motor, porque los dos usan el mismo agujero de la placa.
3. **Motor #1 (AZ).** NEMA 17 desde abajo, brida contra la cara inferior de la
   placa, 4 × M3 × 10; el eje de 24 mm entra en el bore ciego Ø5,2 del cubo.
   Prisionero M4 sobre la cara plana del eje, 0,8 N·m, por la ventana Ø12 de la
   torre. **Prueba:** la brida debe girar con dos dedos, sin ruido y sin juego
   radial. El motor #2 todavía no está, así que cualquier roce se oye.
4. **Adaptador y brazo.** Adaptador de §1.3 a la brida con 4 × M4 (2,5 N·m) y el
   brazo 2020 encima, con tuercas en T desde abajo. Girar el brazo a mano 360°:
   el motor #2 todavía no está, así que cualquier roce se oye. El extremo libre
   queda sobre la mesa listo para el paso 5.
5. **Montura ALT.** 4 separadores Ø10 × 45 en las pestañas y la placa ALT encima,
   con el muñón apuntando hacia +Y.
6. **Cubo ALT y rodamiento.** Los dos van juntos, y en este orden: cubo desde +Y
   (sin el rodamiento puesto) hasta que el hombro quede a ras de la cara interior
   de la pared (y = 16); después el 608 se prensa desde +Y sobre la pista Ø8,10 y
   entra en su asiento de la pared, enrasado con la cara exterior (y = 24). **Ensayo en seco antes del Loctite:**
   si la pista no entra a mano con firmeza, no la fuerces con martillo. Después
   el motor #2 en la pared de −Y (y −24..−18), brida contra la pared, 4 × M3 × 10:
   su eje se desliza en el bore ciego del cubo desde −Y. Prisionero M4 sobre la
   cara plana, 0,8 N·m. **Prueba:** el vástago sobresale hasta y = 48 y gira
   con dos dedos, arrastrando el rodamiento, no patinando dentro de él.
7. **Saddle A y el segundo rodamiento.** El orden no es negociable:
   1. Saddle A deslizado sobre el vástago desde +Y, con el asiento del rodamiento
      todavía vacío. El bore Ø8,2 pasa por el vástago y por la pista Ø8,10.
   2. El 608 se prensa **desde la cara exterior del plato** (y = 48) y viaja por
      el asiento Ø22,1 hasta tocar el labio Ø19 en y = 41. Ese labio es el tope:
      al asentar, el plato queda en su sitio (y 29..48) solo. Prensa sobre la
      pista **externa**, nunca sobre la interna.
   3. **Prueba:** el plato ya no se puede sacar tirando de él, y el rodamiento
      gira sin ruido al mover el muñón con dos dedos.
   4. Saddle B encima con el tubo en el bore, 2 × M6 por la costura, **a mano**.
   5. Los dos prisioneros M4 del cubo ALT, por los pasajes Ø4,6 del plato base
      (y = 32 y y = 37): 1,5 N·m. Los M6 se aprietan en el paso 8.
8. **Tubo.** Deslizarlo en el bore Ø60,4 hasta la marca de equilibrio. Ajustar
   los M6 a 3 N·m como máximo (más arranca la rosca en PETG). El tubo no debe
   marcar: si marca, fieltro de 1 mm dentro del anillo.
9. **Equilibrar.** Con el tubo horizontal y los motores sin energizar, soltarlo.
   Si cae hacia el objetivo, correr el tubo hacia atrás; si cae hacia atrás,
   correrlo hacia adelante. El número sale de apoyar el tubo sobre un redondo y
   marcar dónde se queda: ese punto tiene que caer a ±8 mm del eje de altitud
   (la razón está en la advertencia 2 de §4). Después: bracket del contrapeso
   atornillado al dorso del anillo, varilla M8 y ~150 g de arandelas en la
   culata.
10. **Cámara y cables.** Bracket v3 sobre la varilla M8, Camera 3 con 2 × M2
    (0,2 N·m), ribbon CSI con un lazo de servicio que no pase por debajo del
    tubo. Bandeja del Pi y cableado según `hardware/forma/wiring.md`; los cables
    de los motores, con prensacables en el perfil, no colgando.

---

## 4. Advertencias críticas

1. **El vástago de PETG sigue siendo el eslabón blando, pero ya no el que
   rompe.** Con los dos 608 a 24 mm entre centros, el momento del tubo deja de
   ser un voladizo de 65 mm y pasa a ser un par: 1,10 N·m en el rodamiento del
   saddle, 46 N en cada rodamiento, y **22 MPa** en el vástago Ø7,95 entre los
   dos (contra 34 MPa y 5,6 mm de flecha antes). Lo que queda es **cumplimiento
   angular**: el tramo de PETG entre los dos rodamientos se dobla y el tubo se
   inclina algo más que la pared. Con un vástago de acero del mismo diámetro esa
   inclinación sería ~100 veces menor. **No dejar el tubo montado días enteros**
   hasta cambiar el vástago a acero. El mismo reloj corre para el eje azimutal:
   el tubo queda a ~89 mm del eje AZ, así que el 608 de la torre ve un momento
   permanente de ≈2,2 N·m sobre un solo rodamiento de 22 mm. Un 608 no aguanta
   momento: se acuña y el motor de 0,28 N·m no lo vence. Brazo corto, o dos
   rodamientos separados en la torre.
2. **El equilibrio a ±8 mm es obligatorio, no una mejora.** Directo, a 1,2 A por
   fase, hay 0,282 N·m. A 8 mm de desequilibrio el par de gravedad es
   0,20 N·m y todavía alcanza; a 11,5 mm ya es 0,282 N·m, el límite exacto, y a
   20 cm son 4,91 N·m, diecisiete veces lo disponible. **Si no está equilibrado,
   el motor no lo mueve**, y subir la corriente no lo arregla: el TMC2209
   aguanta 2 A RMS, pero pasar de los 0,6 A de diseño a 1,7 A solo da 2,8× de
   par contra los 17× que falta.
3. **M3 de 10 mm como máximo en los motores.** Los agujeros roscados del
   17HS4401 tienen 4,5 mm de profundidad: con la placa de 6 mm, un M3 × 12 hace
   tope en el fondo, empuja el bobinado y deja el motor muerto. Los 8 tornillos
   de los dos motores son M3 × 10, no "el que había en la caja".
4. **La pista del 608 necesita Loctite 638.** El vástago del cubo AZ mide Ø7,95
   y el bore del 608 Ø8,00: 0,05 mm de aire por lado, así que no agarra por
   fricción. Sin retenedor la pista interna se queda quieta, el cubo gira dentro
   de ella y el rodamiento deja de trabajar: todo el momento del tubo pasa al
   alojamiento Ø22, que tiene 1 mm de juego, y la montura baila. El cubo ALT sí
   entra a presión (Ø8,10, 0,1 mm de interferencia), pero también lleva
   retenedor. Se aplica en la pista **interna**; la externa tiene que quedar
   libre en su asiento.

Y tres más, que no son mecánicas:

- **`ENN` del TMC2209 es activo en bajo.** GPIO 22 o 25 en alto libera el motor y
  el tubo cae por gravedad. El firmware arranca con los dos ejes energizados.
- **Nunca desconectar un motor con VM puesto.** El pico inductivo destruye el
  puente en H en el acto.
- **Nunca apuntar al sol, ni para probar el motor.** La Camera 3 sin filtro se
  satura de forma permanente en menos de un segundo.

**Mejora futura documentada: vástago de acero Ø8.** La advertencia 1 no se
arregla con más impresión ni con más par, sino con material. Un vástago de acero
rectificado Ø8 × 150 mm (tolerancia h7, la que asienta en el 608 con Loctite 638)
sustituye al tramo de PETG entre los dos rodamientos y baja el cumplimiento
angular de ese tramo ~100×: la inclinación del tubo pasa a estar dominada por la
pared impresa y no por el vástago. Es **una compra de ~$6** que no está en
ninguno de los dos BOM; si se pide, el total del instrumento va de $283 a ≈$289.
No cambia ninguna cota del montaje: mismo Ø8, misma longitud de 17 mm entre
pistas, mismos dos 608. Se monta en lugar del vástago impreso en los pasos 6 y 7
del §3, antes de aplicar el Loctite, y entonces sí se puede dejar el tubo montado
entre sesiones. Hasta esa compra manda la advertencia 1: montar y desmontar el
tubo, no dejarlo colgado días.

| Tornillo | Dónde | Par |
|---|---|---|
| M2 | Camera Module 3 | 0,20 N·m |
| M3 × 10 | motor a la montura | 0,60 N·m |
| M4 prisionero | cubo sobre el eje Ø5 | 0,80 N·m |
| M4 | brida → adaptador, pestaña → perfil | 2,5 N·m |
| M6 | costura del saddle | 3,0 N·m máximo |

Más par en PETG no sujeta más: arranca la rosca y deja la pieza inservible.

---

## 5. Checklist antes de encender

**Mecánica**

- [ ] Los 4 tornillos M3 × 10 de cada NEMA 17 están apretados y son de 10 mm
- [ ] Los dos rodamientos 608 giran libres, sin ruido y sin juego radial
- [ ] La brida AZ gira 360° con dos dedos; el muñón ALT también
- [ ] El tubo está equilibrado: se queda quieto en cualquier ángulo (±8 mm)
- [ ] El saddle pasa a ≥5 mm de la pared del rodamiento en ±45°
- [ ] El contrapeso está puesto y bloqueado con su prisionero M4

**Antes de la primera energización**

- [ ] Vref de los dos TMC2209 en 0,85 V, medido **con los motores desconectados**
- [ ] 100 µF / 25 V entre VM y GND en cada driver
- [ ] Bobinas identificadas con polímetro: dos pares de ~2,4 Ω
- [ ] Buck a 5,1 V en vacío y polaridad verificada (invertirla mata el Pi)
- [ ] UART abierto y los dos drivers responden (dirección 0 y 1)
- [ ] `microsteps = 256` y `intpol = 0` escritos por UART

**En el primer arranque**

- [ ] `EN` en bajo: los dos ejes con par antes de cualquier movimiento
- [ ] 10 pasos en cada eje y en cada sentido, con el tubo puesto
- [ ] La cámara enfoca y el lazo del CSI no toca el tubo
- [ ] TMC2209 frío al tacto a los 5 minutos (0,6 A RMS)
- [ ] Límites de altitud activos en firmware (−5° a +95°)

Si algo de §5 falla, no seguir: cada punto de la lista es más barato de arreglar
que lo que rompe el siguiente.
