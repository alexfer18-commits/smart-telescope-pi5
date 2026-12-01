# Protocolo experimental v3

Diseño factorial 3 × 3 con lectura emparejada de la corrección. Una condición es
una celda; un episodio es un apuntado completo. Este documento sustituye a
`experimental_protocol_v2.md` para la fase 4; el v2 sigue siendo válido para el
diseño de 90 episodios de una sola arquitectura.

Instrumento: montura alt-azimut con 2 × NEMA 23 JK57HS76-3004X-04 sobre caja
planetaria 10:1, TB6600 a 1/32, AS5600 en el eje de salida de cada eje, Sony
ZV-E10 II con el 16-50 mm del kit, Raspberry Pi 5 de 8 GB y Hailo-8L opcional.
Los números de mecánica están en `docs/mechanical_analysis.md`; este documento
solo fija cómo se mide.

> **Estado actual: todos los números de este protocolo son sintéticos.** Ver §5.
> El diseño está listo; los datos, no. `experiments/measurement_plan.md` describe
> cómo obtener los reales.

---

## 1. Variables

### 1.1 Factor A — arquitectura de inferencia (3 niveles)

| Nivel | Etiqueta | Sustrato | Qué resuelve |
|---|---|---|---|
| E1 | `cpu_onnx` | ONNX Runtime en la CPU del Pi 5 | línea base, sin acelerador |
| E2 | `hailo8l` | Hailo-8L por HailoRT, sobre un `.hef` | acelerador NPU |
| E3 | `cloud_lambda` | AWS Lambda por HTTPS | cómputo externo |

**Nota obligatoria sobre E2:** *Hailo condition marked as not_measured until x86
host is available.* El Hailo-8L ejecuta un HEF producido por el Dataflow
Compiler, que solo existe para x86_64 Linux. Sin un host x86 no hay `.hef`, y sin
`.hef` no hay condición E2. Hasta que exista, las 90 filas de E2 llevan
`measurement_status = "not_measured"` y **no se citan como resultado**.

La arquitectura no puede tocar la mecánica: el modelo de corrección, los pesos,
el PID y la cinemática son idénticos en las tres condiciones. Lo único que
cambia es cuánto tarda el solver en contestar, y por tanto cuán vieja es la
corrección cuando se aplica. Si el error de apuntado difiere entre sustratos,
difiere por latencia; si no difiere, el resultado también es un resultado.

### 1.2 Factor B — iluminación del cielo (3 niveles)

| Nivel | Etiqueta | Brillo del cielo | Luna | Estrellas detectables (típ.) |
|---|---|---|---|---|
| L1 | `dark` | 21.5 mag/arcsec² | ninguna | 40–120 |
| L2 | `suburban` | 18.5 mag/arcsec² | cuarto creciente | 15–40 |
| L3 | `moonlight` | 16.5 mag/arcsec² | llena, a > 40° | 6–15 |

Se mide el brillo con un SQM en el cenit al inicio y al final de cada bloque. Si
cambia más de 0.5 mag/arcsec², el bloque se repite: la iluminación es un factor,
no una covariable que se pueda dejar derivar.

### 1.3 Corrección del error: emparejada, no un tercer factor

La corrección aprendida es la contribución del paper, así que se mide como
variable propia, pero **dentro del episodio y no como nivel de un factor**. La
razón es económica y estadística: cruzar corrección con arquitectura e
iluminación daría 18 celdas y 540 episodios para responder una pregunta que se
contesta con el mismo apuntado leído dos veces. Emparejar además elimina la
varianza de seeing, brillo de cielo y objeto, que es justo la que domina.

| Lectura | Cuándo se toma | Qué contiene |
|---|---|---|
| `open` | tras el slew sin modelo de holgura | holgura de la caja + error de paso + flexión + refracción |
| `closed` | tras el mismo slew con la corrección | residual que la corrección no alcanzó a quitar |

Cada episodio ejecuta el apuntado dos veces, en orden aleatorizado dentro del
episodio. El orden se aleatoriza porque la primera pasada deja el mecanismo en un
estado conocido: si el lazo abierto fuera siempre primero, la holgura ya estaría
tomada y la comparación favorecería a la corrección.

### 1.4 Unidad experimental

**Un episodio** = un apuntado completo a un objeto, leído en lazo abierto y en
lazo cerrado. 30 repeticiones por celda × 9 celdas = **270 episodios**, 540
lecturas.

| | L1 dark | L2 suburban | L3 moonlight | Total |
|---|---|---|---|---|
| E1 cpu_onnx | 30 | 30 | 30 | 90 |
| E2 hailo8l | 30 | 30 | 30 | 90 |
| E3 cloud_lambda | 30 | 30 | 30 | 90 |
| **Total** | **90** | **90** | **90** | **270** |

Los 30 objetos se sortean sin reemplazo de un catálogo de 60 y se reutilizan en
las 9 celdas: el objeto es un bloque, no una fuente de variación.

### 1.5 Variables de respuesta y covariables

| Variable | Unidad | Tipo |
|---|---|---|
| `error_open_arcmin` | arcmin | respuesta primaria, lazo abierto |
| `error_arcmin` | arcmin | respuesta primaria, lazo cerrado |
| `latency_ms` | ms | respuesta secundaria |
| `backlash_arcmin` | arcmin | covariable medida con el AS5600 |
| `n_stars` | — | covariable |
| `fwhm_arcsec` | arcsec | covariable (seeing) |
| `ambient_c` | °C | covariable |
| `energy_wh` | Wh | respuesta secundaria (solo con INA219) |

---

## 2. Tópicos MQTT

La fase 4 usa los tópicos del broker con ACL (ver `docker/mosquitto/acl_file`).
Los nombres cambiaron respecto a la v2; cualquier cliente antiguo hay que
reapuntarlo.

| Tópico | Publica | Lee | Contenido |
|---|---|---|---|
| `telescope/status/state` | `pi` | `phone`, harness | estado del montaje, 1 Hz, retenido |
| `telescope/commands/cmd` | `phone` | `pi` | orden validada |
| `telescope/pi/rejected` | `pi` | `phone`, harness | por qué se rechazó una orden |

Payload de estado (mínimo que consume el harness):

```json
{"ts": "2026-11-08T21:04:11Z", "ra_deg": 210.4, "dec_deg": 54.1,
 "alt_deg": 47.2, "az_deg": 131.8, "tracking": true,
 "error_open_arcmin": 16.2, "error_arcmin": 5.8, "backlash_arcmin": 12.4}
```

Payload de comando:

```json
{"cmd": "move", "axis": "az", "deg": 1.5}
```

Reglas que el harness **no** puede relajar:

- El harness se suscribe a `telescope/status/#`; nunca publica en
  `telescope/commands/#`, porque el ACL de `pi` no se lo permite y un
  experimento no debe poder mover el instrumento por su cuenta.
- Un episodio empieza cuando se publica el comando y termina cuando llega el
  estado con `tracking: true` y las dos lecturas de error. Si no llega en 30 s,
  el episodio se marca `timeout` y **se conserva**.
- Los mensajes son ≤ 512 bytes y sin retención en el camino de comandos: un
  comando retenido se reproduce al reconectar y mueve el montaje solo.

---

## 3. Procedimiento por episodio

1. **Park** y comprobar límites: altitud en `[-5°, 95°]`, azimut en una vuelta.
2. **Slew** al objeto con el modelo de la montura. Máximo 5 °/s, que son 889
   pasos/s en el eje de salida.
3. **Asentar** 3 s. La montura oscila; medir antes de asentar mide la oscilación.
4. **Capturar** 2 s en 1080p UVC y resolver con el sustrato bajo prueba;
   registrar `latency_ms` y `n_stars`. El still de 26 MP es para la imagen
   final, no para el lazo: bajarlo costaría más que todo el solver.
5. **Verificar** con el solver independiente y registrar `error_open_arcmin`.
6. **Leer el AS5600** del eje de salida y anotar `backlash_arcmin` del episodio:
   la diferencia entre el ángulo comandado y el leído, en la ida y vuelta.
7. **Repetir el slew** desde el park con la corrección aprendida: dirección de
   aproximación fija y holgura predicha restada antes de mover.
8. **Asentar** 3 s, capturar y **verificar** otra vez con el mismo solver
   independiente; registrar `error_arcmin`.
9. Integrar la potencia del INA219 sobre las dos pasadas (solo si está
   conectado).

El solver de verificación **nunca** es el experimental, ni en la lectura abierta
ni en la cerrada. Un sesgo sistemático del modelo aprendido no tiene dónde
esconderse si el que mide es otro.

### 3.1 Orden y aleatorización

- Un bloque = una noche. Antes de cada bloque, **15 min de reposo térmico**.
- Dentro del bloque se aleatoriza el orden de las 9 celdas.
- Dentro del episodio se aleatoriza qué lectura va primero (§1.3).
- El orden de las arquitecturas no se aleatoriza *entre* noches sin registrar la
  noche: la deriva térmica y la transparencia se llevan en `night_id`.
- Nunca dos celdas de iluminación distinta en la misma hora sin volver a medir
  el SQM.

---

## 4. Registro

`experiments/episode_schema.json` es el contrato. Un JSON por episodio, más un
índice de sesión. Los ficheros son **append-only**: un reintento recibe un
`episode_id` nuevo, nunca una edición.

### 4.1 Esquema de la tabla (CSV y Excel)

| Columna | Tipo | Valores |
|---|---|---|
| `episode_id` | str | `E1-L2-014` |
| `night_id` | str | `2026-11-14` |
| `architecture` | enum | `cpu_onnx` · `hailo8l` · `cloud_lambda` |
| `illumination` | enum | `dark` · `suburban` · `moonlight` |
| `repetition` | int | 1–30 |
| `object_id` | str | `M31`, `M42`, … |
| `latency_ms` | float | — |
| `error_open_arcmin` | float | respuesta primaria, sin corrección |
| `error_arcmin` | float | respuesta primaria, con corrección |
| `backlash_arcmin` | float | AS5600, eje de salida |
| `n_stars` | int | — |
| `fwhm_arcsec` | float | — |
| `ambient_c` | float | — |
| `energy_wh` | float \| null | null sin INA219 |
| **`source`** | **enum** | **`measured` · `modelled` · `synthetic`** |
| `measurement_status` | enum | `measured` · `not_measured` |

**La columna `source` es obligatoria y no admite nulos.** Es la primera columna
que se valida al cargar el CSV; una fila sin `source` aborta el análisis.

---

## 5. Data Provenance

### 5.1 Qué es qué

| Valor de `source` | Significado | Puede ir al paper |
|---|---|---|
| `measured` | producido por un instrumento físico, con hash del modelo y host | sí, como resultado |
| `modelled` | derivado de un modelo analítico declarado (p. ej. `LATENCY_MODEL_MS`) | sí, etiquetado como modelo, nunca como medición |
| `synthetic` | generado por un simulador con parámetros elegidos a mano para ejercitar el pipeline | **no** |

### 5.2 Lo que hay hoy

`data/simulated_results_v3.csv` contiene **270 filas, todas con
`source = "synthetic"`**. Ninguna es una medición, y las dos columnas de error lo
son por igual: el simulador suma una holgura sorteada alrededor de los 11 arcmin
para producir la lectura abierta. Ninguna de las dos se cita como resultado. Las
90 filas de E2 llevan además `measurement_status = "not_measured"`, porque ni
siquiera el simulador puede pretender que esa condición existe: no hay `.hef`.

El análisis de `figures/anova_results_v3.pdf` es un **ensayo del pipeline
estadístico**, no un resultado sobre el instrumento. Su JSON lleva
`"data_source": "synthetic"` en la raíz precisamente para que no se pueda citar
fuera de contexto.

### 5.3 Lo que las reemplaza

`benchmarks/run_real_measurements.py` para latencia y energía, y el harness de
episodios para las dos lecturas de apuntado. Ambos escriben `source = "measured"`
y **no tienen fallback sintético**: si falta un runtime, un modelo o el shunt,
la fila se marca `null` o se omite, nunca se estima.

### 5.4 La regla del manuscrito

- Toda tabla y toda figura declara su procedencia en el pie, no en una nota al
  final.
- Una fila no mezcla `measured` con `modelled`.
- Antes del envío, la tabla sintética se sustituye **entera**. Si E2 sigue sin
  host x86, el paper reporta E1 y E3 como medidos y E2 como **not measured**,
  con la restricción en la sección de diseño experimental.
- Reportar una fila `synthetic` como si fuera medida es el único fallo que esta
  sección existe para impedir.

---

## 6. Análisis estadístico

### 6.1 Prueba primaria: corrección emparejada (H1, H2)

El contraste principal no es entre sustratos, es entre las dos lecturas del mismo
episodio:

```
d_i = error_open_arcmin_i − error_arcmin_i ,  i = 1 … 270
```

- **H1**: la reducción del error RMS es ≥ 50 %, con ≤ 30 puntos de calibración.
  Se contrasta sobre el RMS, no sobre la media: el RMS es la cifra que el paper
  reporta y la que castiga las colas.
- **H2**: con corrección, el error RMS es ≤ 10 arcmin.

Se reportan la media de las diferencias con su IC al 95 %, la prueba t pareada y
la de Wilcoxon (la segunda porque el residual no tiene por qué ser normal y
`d_i` está acotado por abajo). Las dos deben coincidir en la dirección; si no,
manda Wilcoxon y se dice por qué.

### 6.2 ANOVA sobre el error en lazo cerrado (H3, parte de apuntado)

```
error_arcmin ~ C(architecture) * C(illumination) + fwhm_arcsec + ambient_c
```

ANOVA de dos vías con interacción, tipo II (los factores están balanceados; tipo
II coincide con tipo III en un diseño balanceado y no depende del orden). Nivel
de significancia α = 0.05. Post-hoc: Tukey HSD sobre las 9 celdas, con
intervalos simultáneos al 95 %. Se reporta el tamaño de efecto en arcmin y su
IC, no solo el p-valor.

H3 tiene dos mitades y se contrastan por separado: la latencia se prueba con
`benchmarks/` (§6.3) y la no degradación del apuntado con este ANOVA. Un
acelerador que gana latencia y pierde un arcmin no ganó nada.

### 6.3 Latencia (H3, parte de latencia)

Mediana y p95 por sustrato, sobre todas las inferencias y no sobre las 30 de una
celda: la latencia no depende del cielo. H3 exige una reducción de al menos 5×
del p50 de E2 contra E1. La comparación se hace con los percentiles remuestreados
(bootstrap, 10 000 réplicas) porque las distribuciones son lognormales y la cola
es el resultado.

### 6.4 Energía y costo (H4)

`energy_wh` se integra por sesión, no por inferencia. El costo por mil
inferencias se calcula con un modelo de utilización declarado: capital
amortizado a 24 meses más el cargo marginal de cada sustrato. H4 sostiene que la
nube pierde en energía por sesión y en disponibilidad; se reporta también el
número de episodios E3 perdidos por falta de red, que no se imputan.

### 6.5 Potencia

Con n = 270 pares y sd de la diferencia ≈ 3.5 arcmin, el diseño detecta una
reducción media de 0.8 arcmin con potencia ≈ 0.80 a α = 0.05. Para la comparación
entre sustratos, n = 30 por celda y sd residual ≈ 1.2 arcmin detecta 0.5 arcmin
entre dos celdas con la misma potencia. Una diferencia menor que eso no se
distingue del ruido de centrado y no merece una noche de observación.

### 6.6 Criterios de invalidez

- Solver de verificación == solver experimental, en cualquiera de las dos
  lecturas.
- Menos de 6 estrellas en el frame de verificación.
- FWHM > 4 arcsec.
- `backlash_arcmin` fuera de `[0, 25]`: el AS5600 está mal montado o la caja
  tiene un problema que la corrección no debe estar tapando.
- Corte de red en un episodio E3 no registrado como tal (se registra y se
  analiza aparte: el modo degradado es un resultado).
- Cambio de SQM > 0.5 mag/arcsec² dentro del bloque.

Un episodio inválido no se borra: se marca `valid = false` y se excluye del
ANOVA, con el recuento de exclusiones reportado.

---

## 7. Lo que hay que medir antes de la campaña

La corrección depende de un número que todavía no existe: la holgura real de la
caja. El AS5600 la mide en una tarde y sin él el modelo aprende a ciegas.

| Medición | Instrumento | Criterio de aceptación |
|---|---|---|
| Holgura de la caja, ida y vuelta | AS5600 en el eje de salida, 10 ciclos de ±1° | repetibilidad < 2 arcmin; valor dentro de lo declarado (≤ 15) |
| Error de paso periódico | AS5600, una vuelta completa en 72 pasos | armónico fundamental < 1 arcmin |
| Flexión con la cámara montada | plate solve a 5 altitudes | ajuste polinómico con residual < 1 arcmin |
| Refracción | modelo local, presión y temperatura | residual < 0.1 arcmin |

Hasta que la primera fila esté medida, el paper no puede afirmar que la
corrección funciona: puede afirmar que el diseño la pone a prueba.
