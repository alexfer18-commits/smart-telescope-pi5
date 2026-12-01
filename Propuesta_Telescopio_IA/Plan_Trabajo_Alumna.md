# Plan de trabajo de 6 meses — Alumna

**Autores:** Tuma Zambrano Nashla Carolina (NTUMA6749@pucesm.edu.ec) · Alex Fernando Ricaurte Segovia (africaurte@pucesm.edu.ec)
**Afiliación:** Pontificia Universidad Católica del Ecuador, Sede Manabí, Portoviejo, Ecuador

**Proyecto:** smart-telescope-pi5 — Precision pointing at the edge: learned correction of mechanical errors in a low-cost astrophotography mount
**Inicio:** 1 de diciembre de 2026 · **Fin:** 31 de mayo de 2027
**Dedicación:** media jornada (20 h/semana), con acceso a cielo oscuro al menos dos noches al mes.

Este plan manda en la ejecución diaria. La Sección V del paper agrupa los hitos de otra forma, así que donde discrepen vale la tabla de aquí abajo.

## Resumen por mes

| Mes | Fechas | Objetivo | Entregable | Hito de aceptación |
|:--|:--|:--|:--|:--|
| 1 | 1–31 dic 2026 | Compra de hardware y puesta en marcha de la Pi 5 | BOM con precios reales; Pi 5 con Raspberry Pi OS 64-bit; primera captura UVC | La ZV-E10 II entrega un stream 1080p y los dos NEMA 23 giran por el TB6600 |
| 2 | 1–31 ene 2027 | Montaje mecánico y caracterización de la holgura | Montura armada; holgura medida con los AS5600 | Holgura medida y repetible; valor declarado por el proveedor confirmado o corregido |
| 3 | 1–28 feb 2027 | astrometry.net y primer plate solving | Solve ciego reproducible sobre 50 frames | ≥ 80 % de frames resueltos; tiempo de solve registrado |
| 4 | 1–31 mar 2027 | Lazo cerrado y corrección aprendida con 30 puntos | Lazo cerrado apuntando a 30 objetivos, con y sin corrección | Error ≤ 10 arcmin RMS con corrección y reducción ≥ 50 % contra el lazo abierto |
| 5 | 1–30 abr 2027 | Benchmark de las 3 arquitecturas | Dataset de 270 episodios (540 lecturas) + logs crudos + análisis | Las tres condiciones medidas; HEF compilado en host x86 |
| 6 | 1–31 may 2027 | Redacción del paper final | Manuscrito IEEE TIM + dataset público | PDF enviado y dataset con identificador persistente |

## Detalle y entregables

### Mes 1 — Compra y puesta en marcha de la Pi 5 (diciembre 2026)

- Queda por comprar lo que decide el proyecto: las **2 reductoras planetarias 10:1** (\$130), la fuente de 24 V/10 A, el buck 24→5 V, el kit de extrusión 2020, la tornillería, el TCA9548A y el INA219. Total \$264 sin Hailo, \$334 con él.
- Grabar Raspberry Pi OS 64-bit (kernel 6.12) y fijar las versiones del manifiesto: ONNX Runtime 1.31.1, astropy 8.0.2, gpiozero 2.0.1.post3, opencv-python 5.0.0.93, smbus2 0.6.0.
- Probar la cámara por USB: stream UVC 1080p con OpenCV/V4L2 y stills por gphoto2. Guardar un frame de referencia.
- Mover los dos NEMA 23 con los TB6600 a 1/32 (DIP, 3.0 A) y comprobar que no se pierde paso a 5 °/s, que son 889 pasos/s en la salida.
- **Entregable:** `docs/hardware_inventory.md` actualizado con precios reales, frame de primera luz y registro de la prueba de motores.
- **Hito:** la Pi 5 captura y mueve ambos ejes sin intervención manual.

### Mes 2 — Montaje mecánico y caracterización de la holgura (enero 2027)

- Armar la base, la torre azimutal con el motor y su caja dentro, el plato, la horquilla y el saddle. Montar los dos AS5600 en los ejes de salida, cada uno en un canal del TCA9548A.
- **Medir la holgura antes de nada más:** 10 ciclos de ±1° por eje, ida y vuelta, leyendo el encoder. Ese número entra al paper y decide si el objetivo de 10 arcmin es alcanzable. Si sale muy por encima de los 15 declarados, hay que cambiar de caja antes de seguir.
- Comprobar el error de paso periódico en una vuelta completa y la flexión con la cámara montada en cinco altitudes.
- Verificar que la cámara descentrada no hace perder pasos: el margen calculado es 23× y se comprueba con la cámara en el extremo del saddle.
- **Entregable:** montura armada, fotos de montaje, registro de holgura, periodicidad y flexión.
- **Hito:** holgura medida, repetible dentro de 2 arcmin, y documentada con su incertidumbre.

### Mes 3 — astrometry.net y primer plate solving (febrero 2027)

- Instalar astrometry.net y los índices adecuados al campo: APS-C a 50 mm son 26° × 17°, así que hacen falta índices de campo ancho y no los de alta densidad.
- Resolver primero frames diurnos/brillantes y luego 50 frames nocturnos; registrar éxito, tiempo y residual.
- Implementar el solver geométrico base (detección de centroides + matching) como referencia del modelo aprendido.
- **Entregable:** script de solve reproducible, log de 50 frames y primer WCS guardado.
- **Hito:** ≥ 80 % de frames resueltos y tiempo de solve medido en la Pi 5.

### Mes 4 — Lazo cerrado y corrección aprendida (marzo 2027)

- Implementar el lazo lento: captura → solve → residual → corrección; y el lazo rápido a 200 Hz.
- Ajustar el modelo de corrección con **30 puntos de calibración**, quince por eje, alternando dirección y repartidos por el cielo. Reportar la curva de aprendizaje de 5 a 60 puntos, no solo el valor final.
- Sintonizar el PID por relay autotuning; limitar anti-windup contra la banda muerta de la fricción estática.
- Correr 30 episodios de apuntado con objetivos fijos, cada uno leído dos veces: sin corrección y con corrección, en orden aleatorizado.
- **Entregable:** lazo cerrado funcionando y log de 30 episodios con las dos lecturas por objetivo.
- **Hito:** error ≤ 10 arcmin RMS con corrección y reducción ≥ 50 % contra el lazo abierto. Si no se alcanza, documentar la causa con el número del encoder: holgura mayor que la declarada, flexión o centroidado.

### Mes 5 — Benchmark de las 3 arquitecturas (abril 2027)

- Compilar el HEF del modelo en un host x86 (el Dataflow Compiler no corre en arm64); auditar la cobertura de operadores.
- Medir E1 (CPU), E2 (Hailo-8L) y E3 (AWS Lambda) con la misma óptica, mecánica, pesos y modelo de corrección.
- Correr los 270 episodios (3 sustratos × 3 cielos × 30) con orden aleatorizado, baño térmico de 15 min por bloque y las dos lecturas por episodio: 540 registros de error.
- Registrar latencia p50/p95, energía por sesión con INA219 y coste por 1000 inferencias.
- **Entregable:** dataset de 270 episodios, logs crudos y tabla ANOVA/Tukey más la prueba pareada de la corrección.
- **Hito:** las tres condiciones medidas; si E2 no se puede compilar, se reporta como *not measured*, nunca modelada.

### Mes 6 — Redacción del paper final (mayo 2027)

- Analizar los resultados y cerrar las figuras: presupuesto de error, comparativa de par, paneles de la prueba pareada y del ANOVA, latencia/energía/coste.
- Redactar el manuscrito para *IEEE Transactions on Instrumentation and Measurement*; el segundo paper (IoT Journal) queda como extensión.
- Publicar el dataset con identificador persistente y licencia permisiva; congelar el repositorio con tag `v3.0`.
- **Entregable:** `Propuesta_Final_v3.pdf` actualizado con resultados reales, manuscrito enviado y dataset publicado.
- **Hito:** PDF enviado y dataset accesible.

## Riesgos y contingencias

- **La reductora.** Es la pieza que puede hundir el proyecto: si su holgura real supera los 15 arcmin declarados, la corrección no llega a 10 arcmin. Se mide en el mes 2, no en el mes 5, precisamente para tener tiempo de cambiar de caja. Una caja de ≤ 5 arcmin cuesta entre \$150 y \$400 más.
- **Clima:** solo hay dos noches al mes de cielo oscuro. El calendario reserva un colchón del 20 % en los meses 4 y 5; si se pierden dos noches seguidas, se prioriza el mes 5.
- **Hailo-8L:** depende de un host x86 para compilar el HEF. Si no aparece, E1 y E3 se miden y E2 se reporta como no medido.
- **Precisión:** con la caja, la resolución (0.34 arcmin) y el error de paso (±0.54 arcmin) suman menos del 9 % del presupuesto. El límite es la holgura, y por eso la corrección es el objeto del paper y no un adorno.
- **Presupuesto:** el material pendiente son \$264; con Hailo-8L, \$334 (el instrumento completo, \$484 / \$554). La cámara no entra en la suma. Cualquier desviación se anota en el BOM el mismo día.
