# Análisis mecánico: ¿alcanza esta montura?

Todas las cifras de abajo son cálculos de diseño, no medidas. Cada una lleva su
fórmula y sus supuestos para que se puedan refutar.

**Parámetros de partida**

| Símbolo | Valor | De dónde |
|---|---|---|
| `m` | 0.75 kg | ZV-E10 II (0.38 kg) + lente 16-50 (0.11 kg) + saddle y hub (0.25 kg) |
| `g` | 9.81 m/s² | — |
| `r` | 0.10 m | brazo supuesto del centro de masa de la cámara al eje de altitud |
| `τ_motor` | 1.9 N·m | par de retención del JK57HS76-3004X-04 a 3.0 A |
| `i` | 10 | relación de la caja planetaria |
| `η` | 0.90 | rendimiento de una etapa planetaria |
| `τ_out` | 17.1 N·m | `τ_motor · i · η` |
| `backlash` | 15 arcmin | holgura declarada de la caja, referida al eje de salida |

> Los dos ejes usan el mismo motor y la misma caja. El eje de azimut es vertical
> y no ve gravedad; el de altitud sí, pero con la caja el margen es amplio.

La diferencia con el diseño anterior no es de grado. El NEMA 17 de 0.40 N·m
necesitaba equilibrar el tubo para no quedarse corto por 17×; el NEMA 23 con
reductora tiene **23× de margen sin equilibrar nada**. El problema deja de ser el
par y pasa a ser la holgura.

---

## 1. Par requerido — resuelto, y con sobra

### 1.1 Cámara descentrada

```
τ_grav = m · g · r = 0.75 × 9.81 × 0.10 = 0.736 N·m
```

| Masa sobre el eje | τ gravitatorio | vs 17.1 N·m | Margen |
|---|---|---|---|
| 0.50 kg | 0.49 N·m | 17.1 N·m | 35× |
| 0.75 kg | 0.74 N·m | 17.1 N·m | **23×** |
| 1.50 kg | 1.47 N·m | 17.1 N·m | 12× |

**Conclusión: el contrapeso deja de ser obligatorio.** El motor sostiene la
cámara descentrada sin perder pasos y sin calentar. Aun aplicando un factor de
seguridad de 1.5, el margen es 15×. Se conserva el saddle deslizante porque
centrar la carga reduce la inercia y el error de flexión, no porque el motor lo
exija.

> **Lo que la caja arregla y lo que rompe.** Multiplica el par por diez y la
> resolución por diez, y a cambio introduce holgura. La holgura no se compensa
> subiendo corriente: es un juego mecánico que aparece al invertir el sentido.

### 1.2 Eje de azimut

Vertical, sin par gravitatorio. Carga = inercia del plato y la horquilla más
fricción del anillo de empuje.

```
I ≈ 0.5 · (0.75 kg) · (0.095 m)² ≈ 3.4e-3 kg·m²
τ_inercia = I · α = 3.4e-3 × 0.349 = 1.2e-3 N·m   (α = 20 °/s²)
τ_anillo  = 0.05 × 7.36 N × 0.03 m = 0.011 N·m
τ_total   ≈ 0.012 N·m   contra 17.1 N·m → 1400×
```

El eje de azimut nunca fue el problema y sigue sin serlo.

---

## 2. Holgura: el nuevo límite

### 2.1 Presupuesto de error

Objetivo del paper: **10 arcmin** de error RMS de apuntado.

| Término | Valor | Fracción del presupuesto |
|---|---|---|
| Holgura de la caja (declarada) | 15 arcmin | **150 %** |
| Precisión de paso (±5 % / 10) | ±0.54 arcmin | 5.4 % |
| Resolución (1/32 / 10) | 0.34 arcmin/paso | 3.4 % |
| Centroide del plate solver | 0.5–2 arcmin | 5–20 % |
| Flexión de la estructura | 0.9 arcmin | 9 % |
| Refracción (corregida por modelo) | < 0.1 arcmin residual | 1 % |

**La holgura sola excede el objetivo.** No es un término más de la suma: es el
término dominante, y ningún ajuste de corriente, microstep o PID la elimina.
Ahí está la pregunta del paper.

### 2.2 Cómo se mide

El AS5600 va montado en el **eje de salida**, no en el del motor. Da 4096
cuentas por vuelta:

```
360° / 4096 = 0.0879° = 5.27 arcmin por cuenta
```

Es demasiado grueso para controlar 10 arcmin, pero es exactamente lo que hace
falta para medir la holgura: un movimiento de ida y vuelta de 1° y la diferencia
entre la posición comandada y la leída es la holgura, con resolución de 5.27
arcmin sobre un valor de 15. Suficiente para caracterizarla, no para cerrar el
lazo fino.

### 2.3 Qué la compensa

| Estrategia | Efecto sobre la holgura | Coste |
|---|---|---|
| Aproximación desde un solo lado | La oculta, no la corrige; deja histéresis | $0 |
| Precarga del reductor | La reduce a la mitad si la caja lo permite | $0 |
| Caja de menor holgura (≤5 arcmin) | La mete en el presupuesto | +$150–400 |
| **Modelo aprendido con AS5600** | La predice y la resta antes de mover | $0 (software) |

La cuarta fila es la contribución del paper. Las tres primeras son el baseline
y la alternativa comercial.

---

## 3. Resolución angular — resuelta por la caja

```
paso completo            1.8°          = 108 arcmin
1/32 (TB6600, máximo)    1.8/32        = 3.375 arcmin (eje del motor)
/ 10 (caja)              3.375/10      = 0.3375 arcmin (eje de salida)
```

| Configuración | Resolución | Error de paso | Fracción del objetivo |
|---|---|---|---|
| NEMA 17 directo 1/256 (diseño anterior) | 0.42 arcmin | ±5.4 arcmin | 54 % |
| **NEMA 23 + 10:1 a 1/32 (actual)** | **0.34 arcmin** | **±0.54 arcmin** | **5.4 %** |
| NEMA 23 + 10:1 a 1/16 | 0.68 arcmin | ±0.54 arcmin | 5.4 % |

El TB6600 no pasa de 1/32, y no importa: con la caja, 1/32 sobra. La resolución
y la precisión de paso juntas consumen menos del 9 % del presupuesto.

> **El microstepping ya no es el argumento.** En el diseño anterior el TMC2209 a
> 1/256 compraba resolución; aquí la compra la caja, y el driver solo tiene que
> no desperdiciarla. 1/32 es suficiente y es lo máximo que da el TB6600.

---

## 4. Rigidez estructural

Viga en voladizo, `δ = F·L³/(3EI)` y `θ = F·L²/(2EI)`, con `F = m·g = 7.36 N`:

| Material | Sección | L | E | I | Flecha | Ángulo |
|---|---|---|---|---|---|---|
| Extrusión 2020 aluminio | 20×20×2 | 200 mm | 69 GPa | 7.87e-9 m⁴ | **0.036 mm** | **0.9 arcmin** |
| PETG impreso | 20×20 macizo | 200 mm | 2 GPa | 1.33e-8 m⁴ | 0.74 mm | **19 arcmin** |
| PETG impreso | 30×30 macizo | 50 mm | 2 GPa | 6.75e-8 m⁴ | 0.002 mm | 0.2 arcmin |
| Mejilla de horquilla PETG | 14×90, L=90 | 90 mm | 2 GPa | 8.5e-7 m⁴ | 0.001 mm | ~0.05 arcmin |

La carga bajó de 24.5 N a 7.36 N respecto al diseño anterior, así que la
extrusión de 200 mm pasó de 3.1 a **0.9 arcmin**. Sigue siendo el mayor término
estructural, y sigue siendo aceptable.

**Regla que no cambia:** cualquier voladizo de más de 100 mm va en aluminio. El
PETG solo sirve corto y profundo, como las mejillas de la horquilla.

### 4.1 El muñón de altitud

El eje de 8 mm en dos rodamientos 608 separados 180 mm ya no trabaja en
voladizo: el saddle se fija al hub con dos M6 y el hub abraza el eje entre los
dos rodamientos. El momento es un par, no una raíz en voladizo.

```
M = 0.736 N·m (peso descentrado) + inercia
F_rodamiento = M / 0.18 = 4.1 N por rodamiento
```

Un 608 admite 2.4 kN estático. El eje de acero de 8 mm a flexión con 4.1 N en
90 mm: despreciable. **El muñón deja de ser un problema y se convierte en el
elemento más sobrado de la montura.**

---

## 5. Velocidad y par a velocidad

```
pasos por vuelta de salida = 200 × 32 × 10 = 64000
pasos por grado            = 64000 / 360 = 177.8
```

| Slew | Frecuencia de paso | Zona de la curva par-velocidad |
|---|---|---|
| 5 °/s | 889 pasos/s | plana |
| 10 °/s | 1778 pasos/s | plana |
| 30 °/s | 5333 pasos/s | cae ~20 % |

A 24 V el TB6600 mantiene el par hasta varios kHz. Un slew de 90° a 10 °/s tarda
9 s, que es rápido para un instrumento de apuntado y deja margen para el lazo
de corrección.

---

## 6. Alimentación

| Carga | Corriente | Potencia |
|---|---|---|
| 2 × TB6600 a 3.0 A | 6.0 A | 144 W a 24 V |
| Pi 5 + Hailo + TFT (por buck 5 V) | 5.0 A a 5 V | 25 W |
| Cámara ZV-E10 II (USB-C o dummy battery) | 1.5 A a 5 V | 7.5 W |
| **Total** | — | **≈ 177 W** |

Fuente recomendada: **24 V / 10 A (240 W)**, con 26 % de margen. La LiPo 2S de
1100 mAh de la factura no alimenta los motores: a 6 A duraría minutos y su BMS
corta a 13 A solo en pico. Queda para la electrónica o para una prueba corta.

---

## 7. Resumen de veredictos

| Pregunta | Respuesta | Número |
|---|---|---|
| ¿El NEMA 23 con caja mueve la cámara? | Sí, sin contrapeso | 23× de margen |
| ¿Hace falta equilibrar? | No para el par; sí para inercia y flexión | 15× con factor 1.5 |
| ¿La resolución alcanza? | Sí, y con sobra | 0.34 arcmin/paso |
| ¿La precisión de paso alcanza? | Sí | ±0.54 arcmin |
| ¿Qué limita el apuntado? | **La holgura de la caja** | 15 arcmin = 150 % del objetivo |
| ¿El AS5600 puede controlarla? | No, pero sí medirla | 5.27 arcmin/cuenta |
| ¿Qué la corrige? | Modelo aprendido con encoder + plate solving | software |
| ¿La estructura aguanta? | Aluminio sí, PETG solo corto | 0.9 arcmin a 200 mm |
| ¿La fuente alcanza? | Sí, con 26 % de margen | 24 V / 10 A |

**Conclusión para el montaje:** la mecánica ya no es el cuello de botella del
par. El cuello de botella es la holgura de la reductora, y por eso el proyecto
deja de ser un ejercicio de rigidez y pasa a ser uno de identificación y
compensación de error. Esa es exactamente la contribución que el paper reclama.
