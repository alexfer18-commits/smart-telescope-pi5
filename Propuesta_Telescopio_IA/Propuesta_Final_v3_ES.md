---
title: "Edge-AI en hardware embebido de bajo coste para el apuntado autónomo de objetos celestes: estudio comparativo de inferencia en CPU, acelerador y nube"
author:
  - "Author Name, Member, IEEE"
  - "Co-Author Name"
date: "Manuscrito presentado en noviembre de 2026"
lang: es
---

**Resumen—** Los telescopios robóticos pequeños se han vuelto asequibles, pero el
apuntado autónomo sigue limitado por la computación: el plate solving se ejecuta
en un computador anfitrión o en la nube, mientras la montura no tiene percepción
propia. Este trabajo propone y evalúa una arquitectura de referencia en la que
una Raspberry Pi 5 resuelve el plate solving localmente y cierra el lazo de
control sobre dos motores paso a paso NEMA 17 gobernados por módulos TMC2209 a
1/256 de micropaso, y compara tres sustratos de inferencia en condiciones ópticas
y mecánicas idénticas: la CPU de la Pi 5, un acelerador Hailo-8L (13 TOPS) y una
función AWS Lambda. Un solver INT8 cuantizado, derivado de MobileNetV3-Small y de
un transformer destilado, no se caracteriza por su exactitud de clasificación
sino por su efecto sobre el error de apuntado en minutos de arco, junto con la
latencia (p50/p95), la energía por sesión de observación (Wh) y el coste por mil
inferencias (USD). El diseño experimental comprende 90 episodios en tres
condiciones con treinta repeticiones, comparados contra una montura GoTo
comercial. Los resultados esperados son un diseño de referencia reproducible, un
conjunto de datos abierto de capturas de cielo nocturno con astrometría de
referencia y la primera evidencia comparativa directa sobre cuándo un acelerador
justifica su coste en un instrumento científico. El estudio apunta a revistas de
instrumentación y aporta la metodología de medición que la literatura de edge-AI
todavía no tiene para astronomía.

**Palabras clave—** Edge AI, plate solving, sistemas embebidos, Raspberry Pi 5,
Hailo-8L, apuntado de telescopios, cuantización, inferencia en la nube,
instrumentación astronómica.

# I. Introducción

La astronomía de aficionado se ha industrializado sin ruido. Las cámaras que
costaban un sueldo son ahora sensores en una placa, las monturas que exigían
mecanizado son juegos de motores paso a paso y perfiles de aluminio, y la pila de
software que antes pedía una estación de trabajo corre en un computador de placa
única. La consecuencia es que un aficionado motivado puede montar, por unos
cientos de dólares, un instrumento que fotografía objetos que un observatorio
profesional catalogó hace apenas una generación. Lo que no se ha democratizado
es la autonomía: la capacidad del instrumento de encontrar su propio objetivo,
verificar que apunta donde cree y corregirse sin una persona en el ocular.

La tecnología que habilita esa autonomía es el plate solving: recuperar el
apuntado, la escala y la orientación de una imagen emparejando las estrellas
detectadas contra un catálogo. La formulación clásica, Astrometry.net, es robusta
y ciega, y sigue siendo la referencia contra la que se mide todo solver posterior
[1]. También es computacionalmente pesada para un sistema embebido, y produce una
solución solo después de que la exposición se ha tomado, se ha descargado a un
anfitrión y se ha procesado. En la práctica esto significa que el lazo de
percepción vive en un portátil y la montura sigue siendo una máquina de lazo
abierto que ejecuta un slew precalculado.

En paralelo, otra comunidad ha pasado la misma década abaratando la inferencia.
La cuantización a INT8, la fusión de operadores y los aceleradores neuronales
dedicados han llevado las redes convolucionales de las GPU de centro de datos a
dispositivos que consumen unos pocos vatios [22], [23]. El Hailo-8L es
representativo: trece TOPS en un módulo que se monta como HAT sobre una Raspberry
Pi y que se comercializa explícitamente para cargas de visión en computadores de
placa única. Los benchmarks en dominios vecinos reportan ganancias de rendimiento
de un orden de magnitud sobre la inferencia en CPU [19], [20], [21]. Es tentador
suponer que la ganancia se traslada a la astronomía.

No se traslada automáticamente. La literatura de benchmarking de edge-AI mide
detección y clasificación de objetos, donde un pequeño cambio en el
intersection-over-union es tolerable. El apuntado astronómico es un problema de
regresión con una interpretación física dura: un error de medio grado en el
solver deja el objetivo fuera del campo de visión, y un artefacto de cuantización
que desplace un centroide un píxel se propaga a minutos de arco de error de
apuntado. Ningún estudio que hayamos identificado reporta esa propagación. La
literatura de edge-AI reporta lo que un modelo predice; la de instrumentación
reporta lo que un instrumento hace. La brecha entre ambas es exactamente donde
vive un telescopio autónomo de bajo coste.

Una segunda suposición merece escrutinio. La inferencia en la nube se descarta
rutinariamente en los trabajos de edge-AI como limitada por latencia y dependiente
de la conectividad, y el planteamiento es correcto en general [25], [26]. Pero una
observación astronómica no es un problema de control en tiempo real en el sentido
de los milisegundos. Un slew tarda segundos, una exposición tarda segundos, y un
solver que responde en cuatrocientos milisegundos es suficientemente rápido. Si
la inferencia en la nube es suficientemente rápida, y si traslada el coste del
acelerador a una línea por inferencia, entonces el argumento económico a favor
del Hailo-8L puede ser más débil de lo que sugieren sus TOPS, sobre todo para un
instrumento que se usa unas pocas noches al mes. Esa pregunta no se ha formulado
en la literatura de instrumentación astronómica, y la respuesta no es obvia desde
ninguno de los dos lados.

Este trabajo aborda ambas brechas con un solo experimento. Especificamos un
instrumento de referencia de bajo coste construido alrededor de una Raspberry Pi
5, una Pi Camera Module 3 y dos motores NEMA 17 con drivers TMC2209, equipado
opcionalmente con un HAT Hailo-8L. Definimos tres sustratos de inferencia que
difieren solo en dónde se ejecuta el solver cuantizado, y medimos para cada uno
las mismas cuatro cantidades: error de apuntado en minutos de arco, distribución
de latencia, energía por sesión de observación y coste por mil inferencias. Como
la óptica, la mecánica y los pesos del modelo se mantienen constantes, cualquier
diferencia en el resultado es atribuible al sustrato de ejecución. Las
contribuciones son tres:

1. **Una arquitectura de referencia** para un instrumento de apuntado autónomo en
   la que percepción, decisión y actuación conviven en un computador de placa
   única, con un modo degradado explícito que sigue funcionando sin conectividad.
   La arquitectura está especificada con detalle suficiente para reproducirla a
   partir de un listado de materiales y un manifiesto de software.
2. **Un estudio comparativo** de inferencia en CPU, acelerador y nube para la
   misma carga científica, que reporta error de apuntado en lugar de exactitud
   indirecta, energía por sesión en lugar de por inferencia, y coste por mil
   inferencias con utilización realista. Hasta donde sabemos, es la primera
   comparación directa de sustratos de inferencia para apuntado astronómico.
3. **Un conjunto de datos público** de capturas de cielo nocturno adquiridas con
   el instrumento de referencia, anotadas con soluciones astrométricas de un
   solver independiente, junto con los registros crudos de tiempos, potencia y
   error de los noventa episodios experimentales. El conjunto está pensado para
   sobrevivir al artículo: es el sustrato sobre el que un futuro solver puede
   compararse sin reconstruir el instrumento.

El resto del artículo se organiza así. La Sección II revisa el plate solving
tradicional, la edge-AI en astronomía y las comparaciones nube-versus-borde en
dominios científicos. La Sección III describe la arquitectura del sistema, el
solver y su cuantización, el modelo de error de la montura, el controlador y las
tres arquitecturas de inferencia. La Sección IV enuncia las hipótesis, la matriz
experimental, las métricas y la línea base comercial. Las Secciones V y VI dan el
cronograma y los resultados esperados.

# II. Trabajo relacionado

## A. Plate solving tradicional

El paradigma dominante sigue siendo geométrico: detectar estrellas, formar
asterismos y emparejarlos contra un índice calculado a partir de un catálogo.
Astrometry.net estableció la plantilla, resolviendo a ciegas mediante hashing de
cuádruplas de estrellas y verificando las soluciones candidatas contra todas las
fuentes detectadas [1]. Su robustez es la razón por la que sobrevive, y su coste
la razón por la que no ha pasado al instrumento: construir el índice es caro y
una resolución consume segundos de CPU de propósito general.

El trabajo reciente ha refinado el paradigma más que reemplazarlo. Los enfoques
por mosaicos dividen campos amplios en subimágenes solapadas para controlar la
distorsión, cambiando memoria por robustez en cámaras de campo amplio [5]. Las
formulaciones de mínimos cuadrados simplifican la etapa final de estimación pero
conservan el emparejamiento geométrico [6]. La desviación más interesante
aumenta el problema de emparejamiento con información que el solver clásico
descarta: HS-ANET incorpora el tipo espectral estelar como término en la
verosimilitud de verificación, elevando el AUC normalizado de 0,361 a 0,669 en
campos dispersos y resolviendo imágenes con tan solo cinco estrellas donde la
línea base falla por completo [4]. La lección no es que los espectros sean
necesarios —una cámara en color no puede aportarlos— sino que el solver clásico
deja información sobre la mesa y que los enfoques aprendidos o aumentados pueden
explotarla.

Los solvers aprendidos han llegado después. Los modelos convolucionales ya
realizan detección y centroidado de estrellas directamente, produciendo un mapa
de segmentación y un mapa de distancia del que los centroides se recuperan por
trilateración; la mejor variante corre en menos de 300 ms en un Coral TPU [7]. Se
han aplicado redes neuronales de grafos a la identificación, con SIGNN++ reportando
robustez sobre imágenes reales de cielo nocturno y no sobre campos sintéticos [8].
Sistemas cercanos a lo comercial demuestran seguimiento en tiempo real asistido
por detección aprendida [9], y el reconocimiento de patrones regularizado aborda
la identificación lost-in-space para vehículos espaciales [10]. Lo que une a este
cuerpo de trabajo es el objetivo de evaluación: tasa de identificación, exactitud
del centroide o error de actitud. Ninguno reporta la cantidad que determina si un
telescopio encuentra su objetivo, es decir, el error de apuntado de una montura
gobernada por la salida del solver.

## B. Edge-AI en astronomía

La astronomía tiene una larga tradición de embarcar computación en los
instrumentos, pero históricamente al servicio de tareas de mantenimiento y no de
la percepción. Se han usado placas Raspberry Pi para modernizar el control de
radiómetros [29] y para alojar middleware distribuido de control de telescopios
[30]. El precedente más cercano a nuestro trabajo es StarberrySense, un sensor de
estrellas completo construido con componentes comerciales alrededor de una
Raspberry Pi Zero, calibrado en laboratorio, cualificado mediante ensayos
térmico-vacío y de vibración, y comparado favorablemente contra Astrometry.net
[2]. Su segunda entrega reporta comportamiento en vuelo y en órbita, que es
evidencia rara y valiosa de que un sensor de bajo coste puede sobrevivir al
lanzamiento [3]. Crucialmente, los autores afirman que la siguiente versión
necesita más capacidad de procesamiento y mejor óptica. Esa frase es la brecha en
miniatura: el concepto funciona, la computación no alcanza.

En el resto del campo, los métodos aprendidos aparecen en los bordes del pipeline
más que en su centro. Las redes convolucionales detectan ocultaciones estelares
en datos de una red de telescopios inteligentes, pero después de la captura y no
en el instrumento [27]. El software de observatorio autónomo orquesta la
planificación y el hardware pero delega la computación pesada en servidores [28].
Se ha demostrado clasificación a bordo para priorizar la descarga en un CubeSat,
donde el problema de decisión es qué imágenes transmitir y no hacia dónde apuntar
[16]. El patrón es consistente: percepción en tierra, actuación en la montura, y
una persona o un servidor en medio.

Los artículos de instrumentación que sí abordan el apuntado lo tratan como un
problema de modelado. Los modelos paramétricos simplificados para monturas
alt-azimutales capturan los términos geométricos dominantes [11]. Los modelos
regionales de armónicos esféricos absorben conjuntamente el error mecánico y el
ambiental [12]. Los híbridos conscientes del clima añaden un residual de
aprendizaje automático sobre un modelo físico base, reportando mejor exactitud
para un Cassegrain de un metro [13]. Se ha aplicado un aprendizaje residual
similar a telescopios de radio y submilimétricos, donde árboles con boosting
redujeron el RMSE de azimut y elevación un 4,3 % y un 9,5 % respectivamente —con
la advertencia explícita de los autores de que el experimento no era del todo
realista y de que el despliegue requiere más validación [14]. Se han comparado
redes profundas contra modelos de apuntado clásicos para correcciones ciegas en
MeerKAT+ [15], y se ha usado aprendizaje por refuerzo para ajustar
hiperparámetros de calibración [17]. Se han aprendido desplazamientos de
adquisición basados en datos a través de redes de telescopios [18].

Son resultados sólidos, y comparten dos propiedades que importan para nuestro
diseño. Primero, se validan en instalaciones con cientos o miles de puntos de
calibración, donde un modelo flexible tiene datos suficientes para ajustarse.
Segundo, tratan la computación como gratuita. Ninguna de las dos suposiciones
sobrevive al contacto con una montura de doscientos dólares y un computador de
placa única, y la literatura no ofrece evidencia sobre si el aprendizaje residual
sigue siendo útil a esa escala.

## C. Nube contra borde en dominios científicos y adyacentes

La comunidad de sistemas ha formalizado el compromiso. DVFO cooptimiza la
frecuencia del procesador y la proporción de mapas de características descargados
a la nube, reportando reducciones simultáneas de energía y latencia de extremo a
extremo manteniendo la pérdida de exactitud por debajo del uno por ciento [25].
HE2C asigna tareas concurrentes sensibles a la latencia a lo largo del continuo
borde-nube con control de admisión, equilibrando energía, memoria y latencia de
red [26]. Trabajos posteriores extienden el particionado a modelos de lenguaje
grandes con ancho de banda fluctuante [31]. La metodología es madura: definir una
restricción de latencia, modelar la energía a ambos lados del enlace y resolver
el problema de asignación.

El traslado a la astronomía es imperfecto de una manera concreta. Estos marcos
asumen un enlace estable, aunque variable, y optimizan para cargas en las que la
nube es funcionalmente equivalente al borde. Un sitio de observación con
frecuencia no tiene enlace alguno, lo que convierte la optimización en una
pregunta de factibilidad: ¿qué hace el instrumento cuando la nube es inalcanzable?
Nuestra arquitectura responde por construcción —la nube es un sustrato opcional,
nunca una dependencia— y nuestro experimento mide el modo degradado en lugar de
suponerlo resuelto.

Una segunda diferencia es la unidad de contabilidad. Los artículos de edge-AI
reportan energía por inferencia, que es la unidad correcta para un dispositivo que
hace miles de inferencias por hora. Un telescopio de aficionado hace quizá
cincuenta resoluciones en una sesión. La unidad relevante es la energía por
sesión, y el coste relevante es el capital amortizado más un cargo por inferencia
con utilización realista. Comparar julios por inferencia entre un Hailo-8L y una
función Lambda respondería a una pregunta que nadie hizo.

# III. Metodología

## A. Arquitectura del sistema

El instrumento es un sistema de apuntado en lazo cerrado en el que percepción,
decisión y actuación residen todas en el telescopio. El nodo de cómputo es una
Raspberry Pi 5 con 8 GB de RAM, elegida por su carril PCIe (que transporta el HAT
del acelerador), sus dos interfaces MIPI de cuatro carriles para cámara y su
margen térmico bajo carga sostenida. El sensor es una Raspberry Pi Camera Module 3
sobre cinta CSI, elegida por su sensor retroiluminado y su soporte nativo de
libcamera. La actuación son dos motores NEMA 17, uno por eje, gobernados por
módulos TMC2209 configurados por UART a 1/256 de micropaso. Un módulo Hailo-8L
opcional (13 TOPS) se monta en el HAT PCIe y está presente en exactamente una de
las tres condiciones experimentales.

El tren óptico es deliberadamente modesto: una guía de 50 mm con 200 mm de
distancia focal, que da una escala de placa de aproximadamente 6,9 arcsec por
píxel con los píxeles de 1,55 µm de la Camera Module 3 y binning 2×2. Es gruesa
para estándares profesionales y apropiada para la afirmación: un solver que
resuelve el apuntado a una fracción de píxel lo resuelve a decenas de segundos de
arco, que es el régimen en el que operan realmente las monturas de bajo coste.

![Vista isométrica del instrumento de referencia: base 2020, torre azimutal,
brazo giratorio, placa de altitud con su pared de rodamiento, saddle partido,
bandeja de cámara y Pi 5, y los dos motores NEMA 17.](../figures/assembly_exploded.png){width=88%}

El lazo de control corre a dos ritmos. Un lazo rápido lee los contadores de pasos
sin encoder y emite trenes de pulsos a los drivers TMC2209 a 200 Hz, manteniendo
la velocidad comandada y aplicando compensación de backlash. Un lazo lento captura
una imagen, la resuelve, calcula el residual entre el apuntado comandado y el
alcanzado, y actualiza el modelo y el punto de consigna del controlador. El lazo
lento es donde importa la arquitectura de inferencia, y es el lazo que
instrumentamos.

| Componente | Pieza | Coste (USD) | Estado |
|:------------|:----------------------------------|-----------:|:----------------|
| Cómputo | Raspberry Pi 5, 8 GB | 80 | en posesión |
| Actuación | 2 × NEMA 17 17HS4401, 40 N·cm de par de retención | 30 | en posesión |
| Sensor | Camera Module 3 (estándar) | 25 | por comprar |
| Actuación | 2 × módulo TMC2209 (UART, 1/256) | 15 | por comprar |
| Mecánica | marco de aluminio 2020, rodamientos, eje Ø8, tornillería | 50 | por comprar |
| Óptica | guía de 50 mm, 200 mm FL | 55 | por comprar |
| Alimentación | fuente 12 V/5 A, buck de 5 V, monitor INA219 | 28 | por comprar |
| Acelerador | Hailo-8L AI HAT (opcional) | 70 | opcional |
| **Total por comprar** | condiciones CPU y nube | **173** | |
| **Total por comprar** | con el acelerador Hailo-8L | **243** | opcional |
| **Total del instrumento** | incluyendo el hardware en posesión | **283 / 353** | |

El instrumento cuesta aproximadamente **\$173 en piezas** (excluyendo la Raspberry
Pi 5 y los dos motores NEMA 17 ya en posesión), o **\$243 con el acelerador
Hailo-8L opcional**; contando el hardware propio el total es \$283, o \$353 con el
acelerador. Ambos motores son el mismo modelo, uno por eje, y eso es lo que
permite que una sola configuración de driver sirva para azimut y altitud: el eje
azimutal gira sobre la vertical y no soporta carga gravitatoria, mientras que el
eje de altitud está equilibrado sobre su propio eje de modo que la gravedad
tampoco aporta par.

Los costes son precios minoristas indicativos en el momento de escribir y excluyen
el anfitrión usado para entrenar el modelo.

## B. El modelo de inferencia

El solver es un pipeline de dos etapas. La primera es detección de estrellas: una
red convolucional cuantizada predice una probabilidad de estrella por píxel y una
transformada de distancia al centroide más cercano, de la que los centroides
subpíxel se recuperan por mínimos cuadrados —un enfoque validado para sensores de
estrellas en [7]. La segunda es geométrica: los centroides recuperados se
emparejan contra un índice de catálogo y la actitud resultante se refina por
mínimos cuadrados contra los pares emparejados. Solo la primera etapa es
aprendida; la segunda es determinista e idéntica en las tres condiciones, lo que
aísla el efecto del sustrato de ejecución.

Se entrenan y comparan dos variantes de backbone. La principal es
MobileNetV3-Small, elegida porque sus convoluciones separables en profundidad se
mapean limpiamente tanto a la CPU como al conjunto de operadores del Hailo-8L, y
porque su número de parámetros deja margen para la resolución de entrada que la
tarea requiere. La alternativa es un encoder transformer destilado, incluido
porque la literatura de aceleradores reporta que los operadores de transformer son
precisamente donde se degradan los NPU orientados a visión [19]; si ese hallazgo
se sostiene aquí, es un resultado que merece reportarse y no un factor de
confusión que ocultar.

El entrenamiento usa campos estelares sintéticos renderizados a partir de
posiciones y magnitudes de Gaia DR3, con funciones de dispersión de punto
ajustadas al instrumento, superpuestos con ruido real de sensor y luz parásita
capturada de la Camera Module 3 en laboratorio. Los centroides de referencia son
exactos por construcción. Después el modelo se afina sobre un conjunto pequeño de
imágenes reales de cielo nocturno resueltas de forma independiente.

La cuantización es INT8 estática post-entrenamiento, con un conjunto de
calibración extraído de imágenes sintéticas y reales. El objetivo de calibración
no es la exactitud de clasificación sino el residual de reproyección: el conjunto
de calibración se elige para minimizar el percentil 95 del error angular tras
resolver, que es la cantidad que se propaga al apuntado. Es una desviación
deliberada de la práctica estándar [23], y la Sección IV especifica cómo se mide
la degradación resultante.

## C. Modelo de error de la montura

El controlador corrige un sistema físico, así que el modelo de error determina lo
que el solver debe resolver. Modelamos cuatro contribuciones.

*Error periódico.* Se origina en la reducción de tornillo sin fin o de correa y se
repite una vez por revolución del accionamiento final. Se mide capturando un campo
estelar a intervalos fijos durante una revolución completa y ajustando una serie
de Fourier al residual; se retienen la fundamental y los dos primeros armónicos.

*Flexión.* Es función de la altitud, porque el tubo óptico y la cámara cargan la
montura de forma distinta cerca del cenit. Se caracteriza con una corrida de
apuntado sobre una rejilla de altitudes, ajustando un polinomio de orden bajo en
altitud al residual una vez eliminado el error periódico.

*Refracción.* Desplaza la posición aparente hasta aproximadamente medio grado
cerca del horizonte. No se aprende sino que se calcula a partir de la presión y la
temperatura locales con un modelo atmosférico estándar, y se aplica como
corrección feed-forward antes de que el lazo cierre.

*Backlash y fricción estática.* Son no linealidades mecánicas del accionamiento
paso a paso. Se manejan por aproximación direccional: todo movimiento comandado
se aproxima al objetivo desde la misma dirección, y la histéresis residual se mide
y se acota en lugar de modelarse.

El modelo compuesto se ajusta por instrumento durante una sesión de calibración de
una hora y se guarda como un conjunto pequeño de coeficientes; no se reentrena
cada noche. La Sección IV mide si eso es suficiente, y cuántos puntos de
calibración se necesitan realmente.

## D. Algoritmo de control

Se implementan y comparan dos controladores dentro de cada condición de
inferencia. El primero es un lazo PID sobre el residual de apuntado, con el
término integral limitado contra windup y el derivativo filtrado, sintonizado por
autotuning de relé durante la puesta en marcha. El segundo es un controlador
predictivo lineal con un horizonte de diez pasos del lazo lento, que usa el modelo
de error de la Sección III.C como predictor y los límites de velocidad del motor
como restricciones. La formulación del MPC es lo bastante pequeña para resolverse
en la CPU de la Pi 5 en menos de un milisegundo, así que no perturba la
comparación de inferencia.

La elección de controlador se trata como un factor de bloqueo y no como una
pregunta de investigación: si uno domina en las tres condiciones de inferencia, se
adopta para la configuración final y la comparación se mantiene. Si la interacción
es significativa —por ejemplo, si la tolerancia del MPC a una latencia de
inferencia mayor cambia el orden de los sustratos— esa interacción es en sí un
hallazgo, y se reporta.

## E. Tres arquitecturas de inferencia

Las tres condiciones difieren solo en dónde se ejecuta el modelo cuantizado.
Óptica, mecánica, firmware, pesos del modelo y ley de control son idénticos.

**E1, CPU.** La inferencia corre en los cuatro núcleos Cortex-A76 de la Pi 5 a
2,4 GHz mediante ONNX Runtime con el proveedor de ejecución XNNPACK. Es la línea
base: sin acelerador, sin red, sin coste adicional. Representa el instrumento que
un aficionado construye de verdad.

**E2, acelerador.** El mismo grafo cuantizado se compila a un HEF de Hailo y se
ejecuta en el Hailo-8L mediante la API de Python de HailoRT. El modelo se
recompila por backbone en lugar de emularse, y la cobertura de operadores se
verifica antes del experimento: cualquier capa que el compilador deba devolver a
la CPU se documenta, porque la descarga parcial es el mecanismo por el que se
evaporan las ganancias del acelerador.

**E3, nube.** La imagen se transmite a una función AWS Lambda que ejecuta el
mismo grafo ONNX y devuelve los centroides. La latencia incluye por tanto
serialización, subida, arranque en frío y bajada. Se miden dos perfiles de red: un
enlace de fibra doméstico con tiempos de ida y vuelta típicos, y un punto de acceso
móvil que representa un sitio de campo. Los arranques en frío se incluyen en lugar
de suprimirse, ya que un telescopio que resuelve cada pocos minutos es justamente
la carga que los provoca.

| | E1 CPU | E2 Hailo-8L | E3 Nube |
|---|---|---|---|
| Sustrato | 4× Cortex-A76 | NPU de 13 TOPS | AWS Lambda |
| Runtime | ONNX Runtime + XNNPACK | HailoRT | ONNX Runtime (servidor) |
| Artefacto | ONNX INT8 | HEF INT8 | ONNX INT8 |
| Requiere red | No | No | Sí |
| Coste marginal por inferencia | ~0 | ~0 | Facturado por ms |
| Modo de fallo | Lento | Fallback de operadores | Sin conectividad |

## F. Detalles de implementación

La implementación de referencia está fijada a las siguientes versiones, todas
vigentes en el momento de escribir y todas instaladas desde paquetes de
distribución o PyPI sobre Raspberry Pi OS (64 bits, kernel 6.12). La adquisición
de cámara usa **picamera2 0.3.39**, configurando un flujo still a 2304×1296 en
`BGR888` mediante `create_still_configuration()` y recuperando fotogramas con
`capture_array()`. La inferencia usa **ONNX Runtime 1.31.1** con el proveedor
XNNPACK para E1 y el mismo grafo en el servidor para E3; la cuantización INT8
estática se realiza con las herramientas de cuantización de ONNX Runtime, usando
`quantize_static` con un lector de calibración construido a partir de los
fotogramas descritos en la Sección III.B. El paquete **tflite-runtime 2.14.0** se
evaluó y se descartó: no ha seguido las versiones de LiteRT y sus ruedas para
Python 3.13 no se mantienen, así que la ruta de despliegue es ONNX de principio a
fin. La ejecución en el acelerador usa la API de Python de **HailoRT 4.18.0**
(`hailo_platform`) con modelos compilados por el Hailo Dataflow Compiler; el
repositorio `hailo-rpi5-examples` aporta el pipeline de referencia para enumeración
PCIe y carga de HEF. El manejo astrométrico usa **astropy 8.0.2** —
`WCS.pixel_to_world()` para la transformación píxel-a-cielo y `SkyCoord` para el
emparejamiento con catálogo y el cálculo de residuales. El preprocesado de imagen
y el refinamiento de centroides usan **opencv-python 5.0.0.93** y **numpy 2.5.4**.
La telemetría y el monitoreo remoto usan **paho-mqtt 2.2.0** contra un broker
Mosquitto local, de modo que la interfaz de usuario puede observar el instrumento
sin participar en el control. La generación de pulsos de los motores usa
**gpiozero 2.0.1.post3**, cuya versión de 2026 corrigió la selección de chip de
`LGPIOFactory` en la Pi 5 y es por tanto un mínimo obligatorio para este diseño.

## G. Diseño mecánico: marco, contrapeso y accionamiento

La montura se construye con extrusión de aluminio 2020 en lugar de estructura
impresa siempre que un miembro supere los 100 mm. Un voladizo de 2020 de 200 mm
bajo la carga óptica de 24,5 N se flexiona 0,12 mm, que son 3,1 minutos de arco de
inclinación —el 31 % del presupuesto de diez minutos de arco—, mientras que el
mismo vano impreso en PETG se flexiona 2,45 mm y aporta 63 minutos de arco, seis
veces el presupuesto completo. Las piezas impresas se limitan por tanto a soportes
cortos y profundos: un vuelo de PETG de 50 mm con sección de 30 × 30 mm aporta 0,8
minutos de arco. El eje azimutal es una torre impresa de 46 mm de alto sobre la
base fija de 2020; un brazo giratorio de 2020 transporta el conjunto de altitud,
que se apoya en cuatro separadores de 45 mm y aloja los dos motores en la misma
placa. El tubo va en un saddle partido de PETG sujeto por dos tornillos M6, y la
bandeja de la Pi 5 y la cámara viajan sobre el tubo. No hay horquilla: la pared
del rodamiento de altitud y el saddle son dos rasgos de un mismo conjunto, lo que
mantiene corto el camino de carga.

La salida de altitud está deliberadamente **soportada en ambos extremos**. El motor
arrastra un cubo impreso a través del 608 de la pared del rodamiento, y el propio
plato base del saddle aloja un segundo 608 sobre el mismo cubo 24 mm más afuera.
El peso del tubo llega así a un rodamiento de acero en lugar de colgar de un
voladizo impreso de 65 mm: el momento cae de 1,66 a 1,10 N·m, la tensión en el
vástago Ø7,95 de 34 a 22 MPa, y la flecha de 5,6 mm a 0,10 mm. Lo que queda es
cumplimiento y no resistencia —los 17 mm de PETG entre los dos rodamientos siguen
siendo un resorte, y un vástago de acero Ø8 rectificado es el siguiente cambio
documentado.

![Detalle del eje de altitud: la pared del motor y su 608, el vástago de PETG,
el plato base del saddle y su 608, y el tubo 45 mm más afuera. Los dos
rodamientos están a 24 mm, así que el momento del tubo es un par y no un
voladizo.](../figures/alt_axis_detail.png){width=100%}

![Vista lateral de la montura ensamblada con el tubo equilibrado sobre el eje de
altitud.](../figures/assembly_side_view.png){width=100%}

La gravedad, no la fricción, fija el requisito del eje de altitud. Con el centroide
del tubo a 200 mm del eje, el par gravitatorio es $m \cdot g \cdot r = 2,5 \times
9,81 \times 0,20 = 4,91$ N·m, mientras que un 17HS4401 sostiene 0,40 N·m a sus 1,7
A nominales y solo 0,28 N·m a los 1,2 A a los que está ajustado su driver —un
déficit de 17,4×. Equilibrar el tubo lleva el centroide al eje, el brazo de
palanca desaparece, y el requisito se reduce a inercia más fricción de rodamiento,
unos 0,045 N·m frente a 0,28 N·m disponibles, un margen de 6,3×. La regla de
diseño es explícita: el centroide del tubo debe quedar dentro de ±8 mm del eje de
altitud, y un contrapeso de ~150 g en el extremo de la cámara recupera unos 15 mm
de desplazamiento cuando el ocular lo mueve hacia atrás. El eje azimutal es
vertical, así que la gravedad no produce par sobre él y el mismo motor tiene más
de 10× de margen. El contrapeso no es decoración opcional; es lo que hace viable
la arquitectura de tracción directa.

![Envolvente de par del eje de altitud en escala logarítmica: 4,91 N·m requeridos
con un brazo de 20 cm, 0,045 N·m con el tubo equilibrado, y los 0,28 N·m que
sostiene el NEMA 17 a 1,2 A.](../figures/torque_comparison.pdf){width=92%}

El accionamiento es un TMC2209 por eje a 1/256 de micropaso. Elegimos TMC2209 en
lugar de la línea base A4988 porque la mejora de 16× en micropasos (1/256 frente a
1/16) lleva la resolución por paso de 6,75 a 0,42 minutos de arco, cómodamente por
debajo del objetivo de exactitud de 10 minutos de arco. La diferencia de coste es
de solo \$5 por los dos drivers. El tamaño de paso se escribe por UART, porque los
pines MS1/MS2 del TMC2209 seleccionan una dirección de nodo y no un tamaño de
paso, y en modo autónomo se quedan en 1/16; el mismo bus de un hilo transporta la
corriente de operación y el flag de interpolación, así que 0,42 minutos de arco es
una cantidad configurada y no una esperanza de hoja de datos.

Resolución no es exactitud. El error de ángulo de paso del ±5 % del motor es de
±5,4 minutos de arco con independencia del micropaso, porque interpolar dentro de
un paso no corrige dónde caen los pasos completos, así que a 1/256 los términos
dominantes del presupuesto de apuntado son mecánicos: el backlash del rodamiento y
de la junta impresa, y el residual del plate solving. Una correa GT2 de 5:1 divide
el error de paso por cinco hasta ±1,08 minutos de arco y es el único cambio
restante que compra exactitud; con el TMC2209 da 0,27 minutos de arco por paso y
±1,08 de error sistemático. La correa queda como mejora documentada para la
construcción de la alumna y no como variable del experimento, de modo que las tres
condiciones de inferencia se comparan sobre un solo accionamiento. Ambos drivers
salen a Vref 0,85 V (0,60 A RMS) y se suben a 1,70 V si el eje de altitud pierde
pasos; las cifras de par anteriores suponen los 1,2 A RMS que entrega el ajuste
alto.

# IV. Diseño experimental

## A. Hipótesis

Se enuncian tres hipótesis por adelantado y se contrastan en orden. La primera es
la afirmación que motiva la mayoría de las adopciones de aceleradores: **H1**, el
Hailo-8L reduce la latencia mediana de resolución al menos 10× respecto a la CPU
de la Pi 5. Si H1 falla, el caso del acelerador en esta aplicación se derrumba con
independencia de su calificación de TOPS, y ese resultado negativo es publicable.

**H2** concierne a la cantidad que realmente importa: el Hailo-8L reduce el error
de apuntado respecto a la CPU menos de lo que sugeriría la reducción de latencia,
porque el error está dominado por la óptica, la mecánica y la cuantización de
centroides más que por el rendimiento de inferencia. Es la hipótesis que
consideramos más probable y menos representada en la literatura.

**H3** concierne a la economía: con una utilización realista de cincuenta
resoluciones por sesión y ocho sesiones al mes, el coste total por mil inferencias
es menor en la condición de nube que en la de acelerador en un horizonte de dos
años. Esta hipótesis invierte la suposición habitual de borde primero y es la que
más probablemente se discuta, por lo que la contabilidad está completamente
especificada.

## B. Variables y matriz experimental

La variable independiente es el sustrato de inferencia, con tres niveles (E1, E2,
E3). Cada nivel se corre en treinta episodios, para noventa episodios en total. Un
episodio es una tarea de apuntado completa: slew a un objetivo extraído sin
reemplazo de una lista de treinta objetos que cubren un rango de declinaciones y
ángulos horarios, captura, resolución, corrección, verificación con una resolución
independiente y registro.

El orden se aleatoriza dentro de cada bloque para evitar que la deriva térmica y el
seeing confundan la comparación de sustratos, y cada bloque va precedido de un
baño térmico de quince minutos. Los objetivos son fijos entre condiciones, de modo
que cada sustrato enfrenta el mismo cielo. Se registran dos factores de bloqueo en
lugar de aleatorizarlos: la temperatura ambiente y el seeing, medido por el FWHM
de la resolución de verificación.

La comparación de controladores de la Sección III.D añade un segundo factor con
dos niveles, lo que daría 180 episodios si ambos controladores se cruzaran por
completo. Para mantener el estudio dentro de su envolvente de seis meses, el
factor controlador se corre en un diseño reducido: diez episodios por sustrato por
controlador, reservando los treinta completos para el controlador que domine.

## C. Métricas

Se reportan cuatro métricas primarias, cada una con un procedimiento de medición
explícito.

*Error de apuntado.* Es la separación angular entre el objetivo comandado y la
posición recuperada por una resolución de verificación independiente, reportada
como RMS en minutos de arco sobre los treinta episodios de cada condición, con los
valores por episodio publicados. El solver de verificación no es el solver
experimental, de modo que un sesgo sistemático del modelo aprendido no puede
enmascararse.

*Latencia.* Se mide desde el final de la exposición hasta la disponibilidad de los
centroides, muestreada por inferencia y reportada como mediana y percentil 95.
Para E3 incluye el tránsito de red y el arranque en frío. Se reporta la
distribución y no la media, porque los lazos de control se ven afectados por las
colas.

*Energía.* Se mide con un monitor de shunt INA219 en el riel de 5 V, integrando
sobre una sesión de observación completa en lugar de por inferencia, y se reporta
en vatios-hora por sesión. La energía del acelerador se aísla midiendo el riel
propio del HAT cuando el hardware lo permite, y en caso contrario por diferencia.

*Coste.* Se reporta como USD por mil inferencias bajo un modelo de utilización
declarado, combinando el capital amortizado a veinticuatro meses con el coste
marginal de cada sustrato. La facturación de nube se toma de facturas reales de
las corridas experimentales, no de precios de lista.

| Métrica | Unidad | Procedimiento | Objetivo |
|---|---|---|---|
| Error de apuntado | arcmin RMS | Resolución de verificación independiente | < 5 |
| Latencia p50 | ms | Fin de exposición a centroides | Reportar |
| Latencia p95 | ms | Ídem, cola | < 2000 |
| Energía | Wh/sesión | Integración INA219 | Reportar |
| Coste | USD/1000 inf | Amortizado + marginal | Reportar |

## D. Línea base comercial

Se mide una montura GoTo comercial de la clase 500–800 USD sobre los mismos
objetivos y bajo el mismo cielo, usando su rutina de alineación nativa y su
catálogo interno. Sirve a dos propósitos. Primero, establece la exactitud que un
consumidor espera, lo que contextualiza si el error del instrumento propuesto es
aceptable y no solo medible. Segundo, aporta una referencia de energía y coste: la
montura comercial resuelve este problema sin un computador de propósito general, y
cualquier arquitectura que consuma un orden de magnitud más de potencia para
lograr un apuntado comparable debería decirlo.

La comparación es deliberadamente injusta en una dirección y justa en otra. Es
injusta porque los algoritmos de la montura comercial son propietarios y están
ajustados durante décadas; es justa porque ambos instrumentos enfrentan objetivos
idénticos en condiciones idénticas y se juzgan con la misma resolución de
verificación.

## E. Restricción de disponibilidad de hardware

**Restricción de disponibilidad de hardware.** La condición E2 depende de hardware
que no forma parte del instrumento: el Hailo-8L ejecuta solo un binario en formato
Hailo Executable Format (HEF) producido por el Hailo Dataflow Compiler, que se
distribuye para Linux x86_64 y no tiene compilación para arm64, así que la
Raspberry Pi 5 es un objetivo de inferencia y nunca un objetivo de compilación.
Compilar las dos variantes de backbone requiere por tanto acceso a x86 una vez,
antes de que empiece la campaña —un coste único por modelo en el camino crítico a
E2, no uno por episodio— y el equipo lo cubrirá con [una VM x86 / un servidor
remoto / una estación de trabajo dedicada], cualquiera de las cuales basta porque
el compilador necesita CPU y memoria y no una GPU. La restricción no debilita la
comparación, pero fija lo que puede afirmarse si no se resuelve: con un anfitrión
x86, los tres sustratos se miden como está diseñado; sin él, E1 y E3 se reportan
medidos y E2 como **no medido** con esta restricción declarada, nunca como un valor
derivado de un modelo de latencia, porque una latencia modelada para un acelerador
que nunca se compiló es una suposición sobre un compilador y no evidencia sobre
este instrumento.

# V. Cronograma

El proyecto dura seis meses con hitos mensuales. El calendario asume un
investigador único con acceso a un sitio oscuro al menos dos veces al mes; la
contingencia meteorológica es un colchón del veinte por ciento aplicado a los
meses tres y cuatro.

| Mes | Hito | Entregable |
|---|---|---|
| 1 | Montaje mecánico, ajuste del accionamiento, puesta en marcha de la cámara; caracterización del modelo de error | Montura operativa; coeficientes de error periódico, flexión y backlash |
| 2 | Dataset v1 (sintético más 500 fotogramas reales); entrenamiento de backbones; solver geométrico base | Checkpoints entrenados; benchmark del solver base |
| 3 | Cuantización INT8, estudio del conjunto de calibración, integración de E1 CPU, PID en lazo cerrado | Apuntado de extremo a extremo solo con CPU a la exactitud objetivo |
| 4 | Compilación del HEF de Hailo, auditoría de cobertura de operadores, integración de E2; función de nube para E3 | Tres sustratos ejecutables; informe de fallback de operadores |
| 5 | Campaña experimental completa: 90 episodios más el subestudio de controladores; registro de potencia y coste | Dataset completo; registros crudos |
| 6 | Análisis, publicación del dataset, preparación y envío del manuscrito | Dataset público; dos manuscritos enviados |

El camino crítico pasa por el mes tres. Si la cuantización degrada el apuntado
más allá del objetivo, el plan de contingencia es un despliegue de precisión mixta
en el que la primera y la última capa permanecen en FP16; es una desviación
documentada y no silenciosa, y se reporta junto a los resultados INT8.

# VI. Resultados esperados

El estudio produce tres contribuciones y dos manuscritos.

La **arquitectura de referencia** es una especificación completa y reproducible:
listado de materiales, cableado, manifiesto de software con versiones fijadas,
firmware del controlador y procedimiento de calibración. Su valor es que puede
reconstruirse, que es el estándar que los artículos de instrumentación deberían
cumplir y con frecuencia no cumplen.

El **resultado comparativo** es el núcleo científico del artículo. Esperamos
reportar que el acelerador entrega una gran reducción de latencia y una mejora
pequeña de exactitud, que la inferencia en la nube es competitiva en latencia con
un enlace doméstico pero no en un sitio de campo, y que la nube es más barata por
mil inferencias con utilización de aficionado mientras el acelerador lo es con
utilización de observatorio. La utilización de cruce es el número que consideramos
más útil para la comunidad, porque convierte un argumento de arquitectura en una
decisión de compra.

El **dataset** comprende fotogramas de cielo nocturno con soluciones astrométricas
independientes, el conjunto sintético de entrenamiento con verdad de referencia
exacta, y los registros crudos de todos los episodios. Se publica con un
identificador persistente y una licencia permisiva, y está diseñado para que un
futuro solver pueda compararse con estos resultados sin reconstruir el
instrumento.

Están previstos dos manuscritos. El primero, dirigido a *IEEE Transactions on
Instrumentation and Measurement*, reporta el instrumento, el modelo de error, el
estudio de cuantización y los resultados de apuntado, enmarcado como una
contribución de medición. El segundo, dirigido a *IEEE Internet of Things Journal*,
reporta la comparación de los tres sustratos, el modelo de energía y coste, y el
comportamiento en modo degradado, enmarcado como un estudio de asignación
borde-nube para una carga científica. La división es deliberada: el resultado de
instrumentación no depende de la comparación con la nube, y la comparación con la
nube es más útil para la comunidad de IoT cuando no queda enterrada dentro de un
artículo de instrumento.

Como todavía no existen datos de hardware, el pipeline de análisis está fijado y
se ejercita por adelantado. La implementación de ANOVA de dos vías y Tukey HSD en
`experiments/analyze_v3.py` se corre sobre el dataset sintético v3, con el nivel
Hailo-8L excluido porque no se ha medido. La figura siguiente es esa corrida en
seco: demuestra que el código recupera los efectos sembrados, y no es evidencia
sobre el instrumento.

![Corrida en seco del análisis preregistrado sobre el dataset sintético v3. La
condición Hailo-8L se excluye porque no se midió; la figura valida el pipeline
estadístico, no el hardware.](../figures/anova_results_v3.pdf){width=100%}

# Referencias

[1] D. Lang, D. W. Hogg, K. Mierle, M. Blanton, and S. Roweis, "Astrometry.net: Blind astrometric calibration of arbitrary astronomical images," *The Astronomical Journal*, vol. 139, no. 5, pp. 1782–1800, 2010, doi: 10.1088/0004-6256/139/5/1782.

[2] P. Bharat Chandra, M. Sarpotdar, B. G. Nair, R. Rai, R. Mohan, J. Mathew, M. Safonova, and J. Murthy, "Low-cost Raspberry Pi star sensor for small satellites," *Journal of Astronomical Telescopes, Instruments, and Systems*, vol. 8, no. 3, art. 036002, 2022, doi: 10.1117/1.JATIS.8.3.036002.

[3] P. Bharat Chandra et al., "Low-cost Raspberry Pi star sensor for small satellites. II: StarberrySense flight and in-orbit performance," *Journal of Astronomical Telescopes, Instruments, and Systems*, vol. 10, no. 2, art. 026002, 2024, doi: 10.1117/1.JATIS.10.2.026002.

[4] K. Phan, W. Mitchell, D. Chaparro, and E. De Alba, "HS-ANET: Star spectral type enhanced astrometric calibration for hyper spectral space imaging," arXiv:2510.25987, 2025.

[5] G. Gavilanez, D. Lopez, and K. Patel, "Tiled plate solving and distortion correction for robust star tracking in WFOV imagery," in *Proc. IEEE Aerospace Conf. (AERO)*, 2026, doi: 10.1109/AERO66936.2026.11519839.

[6] C. U. C. Nguyen and T. A. Lovell, "A practical approach to plate-solving of astronomical images based on least-squares estimation," in *Proc. AIAA Regional Student Conf.*, 2025, doi: 10.2514/6.2025-99706.

[7] H. Zhao, M. F. Lembeck, A. Zhuang, R. Shah, and J. Wei, "Real-time convolutional neural network-based star detection and centroiding method for CubeSat star tracker," arXiv:2404.19108, 2024.

[8] J. Sohn, J. Lee, M. Yen, and D. Gwon, "SIGNN++: Robust graph neural star identification on Earth," arXiv:2610.30186, 2026.

[9] G. Carmeli and B. Ben Moshe, "AI-based real-time star tracker," *Electronics*, vol. 12, no. 9, art. 2084, 2023, doi: 10.3390/electronics12092084.

[10] E. O. Özyurt and A. R. Aslan, "A lost-in-space star identification algorithm based on regularized pattern recognition," *Acta Astronautica*, 2024, doi: 10.1016/j.actaastro.2024.01.037.

[11] Y. Zhao, Y. Wang, and F. He, "A simplified pointing model for alt-az telescopes," *Applied Sciences*, vol. 13, no. 20, art. 11238, 2023, doi: 10.3390/app132011238.

[12] L. Mu, Z. Zhang, and L. Diao, "Regional spherical harmonic model for large telescope pointing error correction," *Journal of Astronomical Telescopes, Instruments, and Systems*, vol. 10, no. 4, art. 044004, 2024, doi: 10.1117/1.JATIS.10.4.044004.

[13] L. Mu, Z. Zhang, and Z. Li, "Weather-aware hybrid pointing model with machine-learning residual correction for the Changchun 1-m telescope," *Research in Astronomy and Astrophysics*, 2026, doi: 10.1088/1674-4527/aeac09.

[14] B. Nyheim, S. Riemer-Sørensen, R. Parra, and C. Cicone, "Machine learning based pointing corrections for radio/sub-millimeter telescopes," *Nordic Machine Intelligence*, vol. 4, 2024, doi: 10.5617/nmi.10923.

[15] S. Thoms and M. Reichert, "Pointing model meets deep learning: A retrospective study on a MeerKAT+ telescope applying deep learning methods for blind pointing corrections," arXiv:2608.09261, 2026.

[16] K. A. A. Chatar, E. Fielding, K. Sano, and K. Kitamura, "Data downlink prioritization using image classification on-board a 6U CubeSat," arXiv:2408.14865, 2024.

[17] S. Yatawatta and I. M. Avruch, "Deep reinforcement learning for smart calibration of radio telescopes," *Monthly Notices of the Royal Astronomical Society*, vol. 505, no. 3, 2021, doi: 10.1093/mnras/stab1401.

[18] J. Zariski, K. M. Kratter, and M. K. Bowman, "Data-driven acquisition offset correction for telescope networks using machine learning and sensitivity analysis," in *Proc. SPIE Software and Cyberinfrastructure for Astronomy*, 2026, doi: 10.1117/12.3104336.

[19] P.-S. Jeong, "Comparative analysis of transformer inference performance on heterogeneous edge AI accelerators," *Journal of the Korean Institute of Communications and Information Sciences*, vol. 51, no. 6, pp. 1299–1308, 2026, doi: 10.7840/kics.2026.51.6.1299.

[20] P.-S. Jeong, "Low-cost edge AI accelerators for real-time object detection: A comparative analysis of inference performance and cost efficiency," *Journal of the Korea Society of Computer and Information*, vol. 31, no. 4, 2026, doi: 10.9708/jksci.2026.31.04.001.

[21] K. Podbucki and B. Szalwach, "Cost-effective edge AI: Hailo-8 powered Raspberry Pi vs. NVIDIA Jetson AGX Orin in airport infrastructure monitoring," *Electronics*, vol. 15, no. 17, art. 3774, 2026, doi: 10.3390/electronics15173774.

[22] P. Wiese, G. İslamoğlu, M. Scherer, L. Macan, et al., "Toward attention-based TinyML: A heterogeneous accelerated architecture and automated deployment flow," arXiv:2408.02473, 2024.

[23] S. Zhuo, H. Chen, R. K. Ramakrishnan, T. Chen, et al., "An empirical study of low precision quantization for TinyML," arXiv:2203.05492, 2022.

[24] S. P. Baller, A. Jindal, M. Chadha, and M. Gerndt, "DeepEdgeBench: Benchmarking deep neural networks on edge devices," arXiv:2108.09457, 2021.

[25] Z. Zhang, Y. Zhao, H. Li, and C. Lin, "DVFO: Learning-based DVFS for energy-efficient edge-cloud collaborative inference," arXiv:2306.01811, 2023.

[26] M. Kim, W. Shu, and M. Amini Salehi, "HE2C: A holistic approach for allocating latency-sensitive AI tasks across edge-cloud," arXiv:2411.19487, 2024.

[27] P. Pokorný, J. Hanuš, and F. Marchis, "Detecting stellar occultations using machine-learning techniques and smart telescopes powered by citizen scientists," in *Proc. EPSC-DPS Joint Meeting*, 2025, doi: 10.5194/epsc-dps2025-982.

[28] P. P. Pedersen, D. Degen, L. Garcia, and U. Schroffenegger, "Astra: An open-source fully autonomous robotic observatory control software," arXiv:2607.12898, 2026.

[29] D. Ferrusca, J. Cuazoson, and J. Contreras, "Embedded system upgrade based on Raspberry Pi computer for a 23/31 GHz dual-channel water vapor radiometer," in *Proc. SPIE Ground-based and Airborne Telescopes IX*, 2020, doi: 10.1117/12.2561733.

[30] H. Kondo, T. Matsumoto, and A. Nishimura, "Development of a new software system for radio telescope using robot operating system," in *Proc. SPIE Software and Cyberinfrastructure for Astronomy*, 2020, doi: 10.1117/12.2562247.

[31] A. Younesi, A. S. Maryan, E. Oustad, and Z. N. Samani, "Splitwise: Collaborative edge-cloud inference for LLMs via Lyapunov-assisted DRL," arXiv:2512.23310, 2025.
