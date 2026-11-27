---
title: "Edge-AI en hardware embebido de bajo coste para el apuntado autónomo de objetos celestes: estudio comparativo de inferencia en CPU, acelerador y nube"
author:
  - "Tuma Zambrano Nashla Carolina, Pontificia Universidad Católica del Ecuador, Sede Manabí, Portoviejo, Ecuador, NTUMA6749@pucesm.edu.ec"
  - "Alex Fernando Ricaurte Segovia, Pontificia Universidad Católica del Ecuador, Sede Manabí, Portoviejo, Ecuador, africaurte@pucesm.edu.ec"
date: "Manuscrito presentado en noviembre de 2026"
lang: es
---

**Resumen—** Un telescopio robótico de aficionado cuesta ya unos cientos de
dólares. La autonomía es la parte que nadie incluye: el plate solving sigue
ocurriendo en un portátil o en la nube, y la montura por sí sola no percibe nada.
Este artículo especifica una arquitectura de referencia y después la mide. La
Raspberry Pi 5 resuelve el plate sin salir del instrumento y cierra el lazo sobre
dos NEMA 17 gobernados por TMC2209 a 1/256 de micropaso. Sobre esa base se
comparan tres sustratos de inferencia, con la misma óptica y la misma mecánica:
la CPU de la Pi 5, un Hailo-8L de 13 TOPS y una función AWS Lambda. El solver
llega cuantizado a INT8, derivado de MobileNetV3-Small y de un transformer
destilado, y lo que se le pregunta no es la exactitud de clasificación sino el
comportamiento en el cielo. Cuatro números lo resumen: error de apuntado en
minutos de arco, latencia en p50 y p95, el coste de mil inferencias (USD) y la
energía que consume una sesión de observación (Wh). La campaña cubre 90
episodios, tres condiciones con treinta repeticiones cada una, y se contrasta
contra una montura GoTo comercial. Esperamos entregar un diseño de referencia que
cualquiera pueda reproducir, un conjunto de datos abierto de capturas nocturnas
anotadas con astrometría de referencia y la primera evidencia comparativa directa
sobre cuándo un acelerador se paga solo en un instrumento científico. El
manuscrito apunta a revistas de instrumentación y aporta la metodología de
medición que a la astronomía le falta del lado de la edge-AI.

**Palabras clave—** Edge AI, plate solving, sistemas embebidos, Raspberry Pi 5,
Hailo-8L, apuntado de telescopios, cuantización, inferencia en la nube,
instrumentación astronómica.

# I. Introducción

La astronomía de aficionado se industrializó sola, sin que nadie lo anunciara.
Una cámara que antes costaba un sueldo vive hoy en una placa; las monturas que
exigían mecanizado llegan en kits de motores y perfiles de aluminio, y la pila de
software que pedía una estación de trabajo cabe en un computador diminuto. Por
unos cientos de dólares, un aficionado con ganas arma un instrumento que
fotografía objetos que un observatorio profesional catalogaba apenas una
generación atrás.

El resto falta. Que el instrumento encuentre su objetivo, compruebe que apunta
donde cree y se corrija sin nadie en el ocular. Esa autonomía se apoya en el plate
solving: leer las estrellas de un fotograma y deducir de ellas hacia dónde mira el
telescopio, con qué escala y con qué giro. Astrometry.net, la formulación clásica,
lo abordó a ciegas, con hashing de cuádruplas de fuentes detectadas y verificación
de candidatas contra todas ellas [1]. Sigue siendo la referencia con la que se mide
cualquier solver posterior, y de paso explica por qué la percepción nunca llegó al
instrumento. El índice cuesta caro de construir, y cada resolución quema segundos de
CPU de propósito general una vez que la exposición ya se tomó, se bajó a un
anfitrión y se procesó. Lo que percibe se queda en el portátil; la montura,
entretanto, es una máquina de lazo abierto que ejecuta un slew ya calculado.

Al mismo tiempo, otra comunidad abarataba la inferencia. La cuantización INT8,
la fusión de operadores y los aceleradores neuronales dedicados sacaron las redes
convolucionales de las GPU de centro de datos y las llevaron a aparatos que
consumen unos pocos vatios [22], [23]. El Hailo-8L es esa tendencia en un solo
producto: trece TOPS en un módulo que se monta como HAT sobre una Raspberry Pi,
vendido explícitamente para visión en computadores de placa única. En dominios
vecinos, los benchmarks lo sitúan un orden de magnitud por delante de la CPU [19],
[20], [21]. Dar por hecho que esa ganancia viaja con el hardware hasta la
astronomía resulta fácil.

No lo hace. Los benchmarks de edge-AI miden detección y clasificación,
donde un cambio pequeño en el intersection-over-union se tolera. El apuntado
astronómico es una regresión con consecuencias físicas duras: medio grado de
error basta para sacar el objetivo del campo de visión; y si la cuantización
desplaza un solo píxel un centroide, ese píxel llega al cielo como minutos de
arco de desviación. Ningún trabajo
que hayamos identificado reporta esa propagación. La literatura de edge-AI dice
lo que un modelo predice; la de instrumentación, lo que un instrumento hace. Un
telescopio autónomo de bajo coste vive justo en esa brecha.

Hay una segunda suposición que merece revisarse. Los trabajos de edge-AI
descartan la nube por latencia y por dependencia de la conectividad, y en general
tienen razón [25], [26]. Pero una observación astronómica no es control en tiempo
real de milisegundos. Un slew tarda segundos y una exposición también; un solver
que responde en cuatrocientos milisegundos llega sobrado. Si la nube es rápida, y
si convierte el capital del acelerador en una línea por inferencia, el argumento
económico del Hailo-8L se afloja —sobre todo en un instrumento que sale pocas
noches al mes. Nadie ha planteado esa pregunta en la literatura de
instrumentación, y la respuesta no se deduce de ninguno de los dos lados.

Un solo experimento cubre las dos brechas. El instrumento de referencia que se
describe abajo cuesta unos cientos de dólares: una Raspberry Pi 5, una Camera
Module 3 y dos NEMA 17 sobre portadores TMC2209, con un HAT Hailo-8L como extra
opcional. Tres sustratos mueven el solver cuantizado entre CPU, acelerador y nube
mientras el resto queda atornillado en su sitio. Cuatro mediciones los acompañan
en cada condición, y el orden importa: energía por sesión de observación,
distribución de latencia, error de apuntado en minutos de arco y coste por mil
inferencias. Puesto que la óptica, la mecánica y los pesos no se tocan, lo que
separa a las tres condiciones pertenece al sustrato. Hay tres contribuciones:

1. **Una arquitectura de referencia** para un instrumento de apuntado que
   mantiene percepción, decisión y actuación en un solo computador de placa
   única, más un modo degradado explícito que no necesita conectividad. Con
   detalle suficiente, creemos, para que alguien lo reconstruya a partir del
   listado de materiales y un manifiesto de software.
2. **Un estudio comparativo** que pone CPU, acelerador y nube frente a la misma
   carga científica. El error de apuntado sustituye a la exactitud indirecta, la
   energía se cuenta por sesión y no por inferencia, y el coste por mil inferencias
   se cita con utilización realista. Hasta donde sabemos, nadie había alineado los
   tres sustratos para apuntado astronómico.

3. **Un conjunto de datos público**: fotogramas de cielo nocturno tomados con el
   instrumento de referencia, cada uno con la solución astrométrica que le da un
   solver ajeno al nuestro, más los registros crudos de tiempo, potencia y error de
   los noventa episodios. Pensado para sobrevivir al artículo, de modo que un solver
   futuro se mida contra él sin rehacer el montaje.

La Sección II repasa el plate solving clásico, la edge-AI dentro de la astronomía y
la discusión nube-contra-borde tal como se dio en la computación científica. La
Sección III recorre la construcción: la arquitectura, luego el solver y su
cuantización, el modelo de error, el controlador y las tres configuraciones de
inferencia. La Sección IV fija las hipótesis, la matriz experimental, las métricas y
la línea base comercial. El cronograma y los resultados esperados cierran el
artículo en las Secciones V y VI.

# II. Trabajo relacionado

## A. Plate solving tradicional

El paradigma dominante ha sido geométrico desde el principio: detectar
estrellas, formar asterismos, emparejarlos contra un índice calculado a partir de
un catálogo. Astrometry.net estableció la plantilla y la sigue definiendo [1].
Su robustez explica que sobreviva; su coste, que no haya pasado al instrumento.

El paradigma se refinó después; no se sustituyó. Los esquemas por mosaicos parten
un campo amplio en subimágenes solapadas, lo que controla la distorsión a cambio
de memoria, un trueque razonable en cámaras de campo amplio [5]. Un ajuste por
mínimos cuadrados acorta el tramo final de la estimación y deja intacto el
emparejamiento geométrico que va delante [6]. La salida interesante alimenta al
emparejador con algo que el solver clásico descarta: HS-ANET incorpora el tipo
espectral de cada estrella a la verosimilitud de verificación y con eso sube el
AUC normalizado de 0,361 a 0,669 en campos dispersos. Resuelve incluso fotogramas
con cinco estrellas, terreno donde la línea base no acierta ninguna [4]. Leerlo
como una defensa de los espectros sería un error, porque una cámara en color no
puede darlos; lo que dice es que el solver clásico ignora información que ya
tiene y que un enfoque aumentado puede aprovecharla.

Los solvers aprendidos vinieron después. Los modelos convolucionales detectan y
centroidan estrellas en una sola pasada: emiten un mapa de segmentación y un mapa
de distancias que la trilateración convierte en centroides, y la variante más
rápida termina en menos de 300 ms sobre un Coral TPU [7]. La identificación
también se ha atacado con redes neuronales de grafos, con SIGNN++ midiendo su
robustez sobre imágenes reales de cielo nocturno y no sobre campos sintéticos
[8]. Otros dos resultados rozan la práctica comercial: seguimiento en tiempo real
asistido por detección aprendida [9] y reconocimiento de patrones regularizado
para identificación lost-in-space en vehículos espaciales [10]. Algo mantiene
unido a todo este conjunto: qué evalúa. Tasa de identificación, exactitud del
centroide, error de actitud. Ninguno reporta la cantidad que decide si un
telescopio encuentra su objetivo, y esa cantidad es cuánto se desvía una montura
gobernada por la salida del solver.

## B. Edge-AI en astronomía

Embarcar computación en el instrumento no es nuevo en astronomía; usarla para
percibir sí lo sería. Las placas Raspberry Pi ya modernizan el control de
radiómetros [29] y alojan middleware distribuido de control de telescopios [30].
StarberrySense es lo más cerca que se ha llegado: un sensor de estrellas entero,
montado con componentes comerciales sobre una Raspberry Pi Zero, caracterizado en
banco, sometido a cualificación térmico-vacío y de vibración, y con resultados
que aguantan la comparación con Astrometry.net [2]. Su segunda entrega cuenta el
comportamiento en vuelo y en órbita, una prueba escasa y valiosa de que un sensor
barato sobrevive al lanzamiento [3]. Los propios autores dicen que la versión
siguiente pide más capacidad de proceso y mejor óptica. La brecha, en miniatura:
el concepto ya funciona y la computación todavía no llega.

Fuera de ahí, lo aprendido se queda en el borde del pipeline y no en el centro.
Hay una red convolucional que busca ocultaciones estelares en los datos de una
red de telescopios inteligentes; el análisis llega después de la captura y nunca
dentro del instrumento [27]. El software de observatorio autónomo sí ordena la
planificación y el hardware, pero la computación pesada sigue en servidores [28].
Un CubeSat ya clasifica a bordo, aunque para elegir qué imágenes baja: el
problema es el enlace, no hacia dónde apunta [16]. La misma forma se repite: se
percibe en tierra, se actúa en la montura y en medio queda una persona o un
servidor.

Cuando los artículos de instrumentación abordan el apuntado, el marco es el
modelado. Los modelos paramétricos simplificados de monturas alt-azimutales
capturan los términos geométricos dominantes [11]; los armónicos esféricos
regionales absorben a la vez el error mecánico y el ambiental [12]; los híbridos
que tienen en cuenta el clima colocan un residual aprendido encima de un modelo
físico y ganan exactitud en un Cassegrain de un metro [13]. La misma idea del
residual ha servido en radio y submilimétrico: allí los árboles con boosting
recortaron el RMSE de azimut y elevación un 4,3 % y un 9,5 % respectivamente,
aunque los autores avisan con claridad de que el experimento no era del todo
realista y de que desplegarlo exige más validación [14]. En MeerKAT+ se han
enfrentado redes profundas con modelos clásicos para correcciones ciegas [15], y
el aprendizaje por refuerzo ha servido para ajustar hiperparámetros de calibración
[17]. También se han aprendido desplazamientos de adquisición entre redes de
telescopios [18].

Resultados sólidos, todos, y los dos arrastran una limitación que conviene
nombrar. Cada uno se validó en una instalación con cientos o miles de puntos de
calibración, que es justo el régimen donde un modelo flexible tiene datos de
sobra. La computación, mientras tanto, se da por gratuita. Una montura de
doscientos dólares con un computador de placa única rompe las dos premisas a la
vez, y nadie ha publicado si el aprendizaje residual sigue comprando algo a esa
escala.

## C. Nube contra borde en dominios científicos y adyacentes

La comunidad de sistemas lleva años con este compromiso resuelto. DVFO mueve
dos palancas a la vez, la frecuencia del procesador y qué fracción de los mapas
de características viaja a la nube, y con eso baja energía y latencia de extremo
a extremo sin ceder más del uno por ciento de exactitud [25]. HE2C reparte
tareas concurrentes sensibles a la latencia por todo el continuo borde-nube, con
control de admisión y equilibrio entre energía, memoria y retardo de red [26].
Hay versiones posteriores que llevan el particionado hasta modelos de lenguaje
grandes con ancho de banda variable [31]. El método ya está asentado: se fija
una restricción de latencia, se modela la energía en cada extremo del enlace y
se resuelve la asignación.

Llevar eso a la astronomía se rompe por un punto muy concreto. Todos esos marcos
dan por hecho un enlace estable, aunque sea variable, y optimizan para cargas
donde la nube rinde igual que el borde. En un sitio de observación muchas veces
no hay enlace ninguno, y entonces la optimización deja de serlo y pasa a ser una
pregunta de viabilidad: ¿qué hace el telescopio si la nube no contesta? La
arquitectura que proponemos contesta de antemano, porque la nube es un sustrato
opcional y no una dependencia, y el experimento mide el modo degradado en vez de
darlo por resuelto.

La unidad de medida también cambia. Hablar de energía por inferencia tiene sentido
en un dispositivo que hace miles cada hora, y los trabajos de edge-AI aciertan al
usarla. Un telescopio de aficionado, en cambio, resuelve quizá cincuenta veces en
una noche. Lo que importa entonces es la energía por sesión, junto con el capital
amortizado y un cargo por inferencia a utilización plausible. Comparar julios por
inferencia entre el Hailo-8L y Lambda respondería a una pregunta que nadie
planteó.

# III. Metodología

## A. Arquitectura del sistema

El instrumento percibe, decide y actúa sin salir de la montura, de modo que el
apuntado funciona como lazo cerrado y no depende de nada externo. La Raspberry Pi
5 de 8 GB hace de nodo de cómputo; la elegimos por su carril PCIe (ahí va el HAT
del acelerador), por sus dos interfaces MIPI de cuatro carriles para cámara y por
el margen térmico que conserva bajo carga sostenida. El sensor es una Camera
Module 3 conectada por cinta CSI, escogida por su chip retroiluminado y por el
soporte nativo de libcamera. La actuación corre a cargo de dos NEMA 17, uno por
eje, cada uno con su módulo TMC2209 configurado por UART a 1/256 de micropaso. El
Hailo-8L de 13 TOPS, opcional, se monta en el HAT PCIe y aparece solo en una de
las tres condiciones.

El tren óptico se queda a propósito en lo modesto: una guía de 50 mm, 200 mm de
focal. Con los 1,55 µm de píxel de la Camera Module 3 y binning 2×2, la escala de
placa sale cerca de 6,9 segundos de arco por píxel. Gruesa para un estándar
profesional, y exactamente la adecuada para lo que aquí se afirma: resolver el
apuntado a una fracción de píxel equivale a decenas de segundos de arco, que es
donde trabaja de verdad una montura barata.

![Instrumento de referencia, en despiece: la extrusión 2020 carga con todos los vanos
largos, lo impreso solo une, y los dos NEMA 17 van sobre la placa de altitud. La
bandeja de cámara y Pi 5 viaja en el tubo.](../figures/assembly_exploded.png){width=88%}

Dos ritmos conviven en el lazo. El rápido mete trenes de pulsos en los drivers
TMC2209 a 200 Hz, lee los contadores de pasos (no hay encoder), mantiene la
velocidad comandada y devuelve el backlash. El lento cierra el lazo astrométrico:
exponer, resolver, tomar el residual entre el apuntado pedido y el logrado, y
actualizar el modelo junto con la consigna. La arquitectura de inferencia pesa en
ese lazo lento, y es el que el experimento mide.

| Componente | Pieza | Coste (USD) | Estado |
|:----------------|:------------------------------------------|-----------:|:----------------|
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

Las piezas pendientes suman **\$173** sin la Raspberry Pi 5 ni los dos NEMA 17,
que ya están en casa. Con el Hailo-8L opcional la cuenta sube a **\$243**, y
contando el hardware propio el instrumento vale \$283, o \$353 con acelerador. Los
dos motores son iguales, uno por eje, lo que regala algo práctico: una sola
configuración de driver cubre azimut y altitud. El eje azimutal es vertical y no
carga peso; el de altitud está equilibrado sobre sí mismo, así que la gravedad
tampoco le añade par. Los precios son minoristas indicativos de la fecha de
escritura y no cuentan el anfitrión de entrenamiento.

## B. El modelo de inferencia

El solver se divide en dos etapas. Primero la detección: una red convolucional
cuantizada entrega, píxel a píxel, una probabilidad de estrella y una transformada
de distancia al centroide más próximo; de esos mapas salen centroides subpíxel por
mínimos cuadrados, un esquema ya validado en sensores de estrellas [7]. Después la
geometría: los centroides se cruzan con un índice de catálogo y un ajuste por
mínimos cuadrados sobre los pares emparejados refina la actitud. Parámetros
aprendidos hay solo en la primera etapa. La segunda es determinista y ejecuta el
mismo código en las tres condiciones, y eso es lo que aísla el sustrato.

Hay dos variantes de backbone. La principal, MobileNetV3-Small, mapea sus
convoluciones separables en profundidad igual de bien sobre la CPU y sobre el
conjunto de operadores del Hailo-8L, y su número de parámetros deja sitio para la
resolución de entrada que la tarea exige. La segunda es un encoder transformer
destilado, metido a propósito: la literatura de aceleradores señala los operadores
de transformer como el punto exacto donde una NPU de visión pierde rendimiento
[19]. Si el hallazgo se repite aquí, merece publicarse como resultado en vez de
esconderse como confusión.

Los datos de entrenamiento son campos estelares sintéticos, renderizados desde
posiciones y magnitudes de Gaia DR3, con funciones de dispersión de punto
ajustadas al instrumento y con ruido de sensor y luz parásita reales capturados de
la Camera Module 3 en el banco. En el conjunto sintético los centroides son
exactos por construcción. Luego un lote pequeño de fotogramas reales de cielo,
resueltos aparte, sirve para afinar.

La cuantización es INT8 estática post-entrenamiento, calibrada con una muestra
tomada de fotogramas sintéticos y reales. Aquí nos apartamos de la práctica
habitual [23]. El objetivo no es la exactitud de clasificación sino el residual de
reproyección, así que el conjunto elegido es el que minimiza el percentil 95 del
error angular después de resolver, que es la cifra que llega hasta el apuntado.
Cómo se mide la degradación resultante queda especificado en la Sección IV.

## C. Modelo de error de la montura

Lo que el controlador corrige es físico, de modo que el modelo de error fija lo
que el solver tiene que resolver. Cuatro contribuciones entran en él.

*Error periódico.* Lo produce la reducción, de tornillo sin fin o de correa, y
aparece una vez por vuelta del accionamiento final. Se captura un campo estelar a
intervalos fijos durante una vuelta entera, se ajusta una serie de Fourier al
residual y se conservan la fundamental y los dos primeros armónicos.

*Flexión.* Varía con la altitud, porque el tubo y la cámara cargan la montura de
forma distinta cerca del cenit. Una corrida de apuntado sobre una rejilla de
altitudes y un polinomio de orden bajo en altitud, ajustado al residual ya limpio
de error periódico, la caracterizan.

*Refracción.* Cerca del horizonte desplaza la posición aparente hasta casi medio
grado. No se aprende: se calcula con presión y temperatura locales y un modelo
atmosférico estándar, y se aplica como corrección feed-forward antes de cerrar el
lazo.

*Backlash y fricción estática.* Dos no linealidades del accionamiento paso a paso
que no se modelan, se acotan. Todo movimiento comandado llega al objetivo desde la
misma dirección, de modo que la histéresis residual queda medida en lugar de
modelada.

Una hora de calibración por instrumento produce el ajuste compuesto, que luego vive
como un juego pequeño de coeficientes. Nada se reentrena de una noche a otra. Si
eso basta, y cuántos puntos de calibración hacen falta de verdad, lo mide la
Sección IV.

## D. Algoritmo de control

Dentro de cada condición se comparan dos controladores. El primero es un PID sobre
el residual de apuntado: integral limitada contra windup, derivativo filtrado,
sintonizado en la puesta en marcha por autotuning de relé. El segundo es un
controlador predictivo lineal con horizonte de diez pasos del lazo lento, que
predice con el modelo de error de la Sección III.C y trata los límites de velocidad
del motor como restricciones. Cabe en la CPU de la Pi 5 y se resuelve en menos de
un milisegundo, de modo que no interfiere con la comparación de inferencia.

El controlador entra como factor de bloqueo, no como pregunta de investigación. Si
uno domina en las tres condiciones, pasa a ser la configuración final y la
comparación se sostiene. Si la interacción resulta significativa (por ejemplo, si
la tolerancia del MPC a una latencia mayor reordena los sustratos), esa interacción
es un hallazgo por derecho propio y se publica.

## E. Tres arquitecturas de inferencia

Las tres condiciones solo difieren en dónde se ejecuta el modelo cuantizado.
Óptica, mecánica, firmware, pesos y ley de control son idénticos.

**E1, CPU.** Los cuatro Cortex-A76 de la Pi 5, a 2,4 GHz, ejecutan la
inferencia con ONNX Runtime y el proveedor XNNPACK. Esta condición es la
referencia contra la que se mide todo lo demás: no lleva acelerador, no necesita
red y no añade nada al presupuesto. Es, además, el instrumento que un aficionado
arma en su casa.

**E2, acelerador.** El grafo cuantizado pasa por el compilador de Hailo hasta un
HEF y corre en el Hailo-8L a través de la API de Python de HailoRT. No emulamos
nada: recompilamos cada backbone y revisamos la cobertura de operadores antes de
empezar. Si el compilador tiene que devolver alguna capa a la CPU, queda anotado,
porque ahí es justo donde se pierde la ventaja del acelerador.

**E3, nube.** El fotograma sale hacia una función AWS Lambda que ejecuta el mismo
grafo ONNX y devuelve los centroides. Serialización, subida, arranque en frío y
bajada cuentan todos en la latencia. Se miden dos perfiles de red: fibra doméstica
con tiempos de ida y vuelta normales, y un punto de acceso móvil que hace de sitio
de campo. Los arranques en frío se quedan en los números en vez de suprimirse,
porque un telescopio que resuelve unas pocas veces por minuto es justo la carga que
los provoca.

| | E1 CPU | E2 Hailo-8L | E3 Nube |
|---|---|---|---|
| Sustrato | 4× Cortex-A76 | NPU de 13 TOPS | AWS Lambda |
| Runtime | ONNX Runtime + XNNPACK | HailoRT | ONNX Runtime (servidor) |
| Artefacto | ONNX INT8 | HEF INT8 | ONNX INT8 |
| Requiere red | No | No | Sí |
| Coste marginal por inferencia | ~0 | ~0 | Facturado por ms |
| Modo de fallo | Lento | Fallback de operadores | Sin conectividad |

## F. Detalles de implementación

Todas las versiones que siguen están fijadas, vigentes al escribir, e instaladas
desde paquetes de la distribución o desde PyPI sobre Raspberry Pi OS de 64 bits con
kernel 6.12. La captura usa **picamera2 0.3.39**: un flujo still de 2304×1296 en
`BGR888` creado con `create_still_configuration()` y leído con `capture_array()`.
La inferencia corre sobre **ONNX Runtime 1.31.1** con XNNPACK en E1, y el mismo
grafo vive en el servidor para E3; la cuantización INT8 estática se hace con las
herramientas de ONNX Runtime, `quantize_static` alimentado por un lector de
calibración construido con los fotogramas de la Sección III.B.
**tflite-runtime 2.14.0** se evaluó y se descartó: dejó de seguir las versiones de
LiteRT y nadie mantiene sus ruedas para Python 3.13, así que ONNX es la ruta de
punta a punta. Del lado del acelerador se usa la API de Python de **HailoRT
4.18.0** (`hailo_platform`), con modelos construidos por el Hailo Dataflow Compiler
y el pipeline de enumeración PCIe y carga de HEF tomado del repositorio
`hailo-rpi5-examples`. La astrometría la lleva **astropy 8.0.2**, con
`WCS.pixel_to_world()` para pasar de píxel a cielo y `SkyCoord` para emparejar con
el catálogo y calcular residuales. Preprocesado y refinamiento de centroides se
apoyan en **opencv-python 5.0.0.93** y **numpy 2.5.4**. La telemetría y el
monitoreo remoto salen por **paho-mqtt 2.2.0** hacia un broker Mosquitto local, lo
que permite a la interfaz observar el instrumento sin entrar en el lazo de control.
Los pulsos de los motores los genera **gpiozero 2.0.1.post3**, un mínimo
obligatorio: su versión de 2026 corrigió la selección de chip de `LGPIOFactory` en
la Pi 5.

## G. Diseño mecánico: marco, contrapeso y accionamiento

Todo miembro que pase de 100 mm se hace en extrusión de aluminio 2020, no en
estructura impresa. Un voladizo de 2020 de 200 mm con la carga óptica de 24,5 N se
flexiona 0,12 mm: 3,1 minutos de arco de inclinación, el 31 % del presupuesto de
diez. El mismo vano en PETG llega a 2,45 mm, 63 minutos de arco, seis veces el
presupuesto entero. Lo impreso queda para soportes cortos y profundos: un vuelo de
PETG de 30 × 30 mm y 50 mm de largo aporta 0,8 minutos de arco. Sobre la base fija
de 2020 se levanta una torre azimutal impresa de 46 mm, y de ella sale un brazo
giratorio de 2020 que sostiene el conjunto de altitud; ese conjunto apoya en cuatro
separadores de 45 mm y lleva los dos motores en una sola placa. Un saddle partido de
PETG, cerrado con dos tornillos M6, sujeta el tubo, y la Pi 5 y la bandeja de cámara
van atornilladas al tubo. No hay horquilla: la pared del rodamiento de altitud y el
saddle son dos rasgos de la misma pieza, y el camino de carga queda corto.

La salida de altitud se apoya en los dos extremos, y no por casualidad. Un cubo
impreso lleva el arrastre del motor a través del 608 de la pared del rodamiento, y
el plato base del saddle monta un segundo 608 sobre ese mismo cubo, 24 mm más
afuera. El peso del tubo acaba así en un rodamiento de acero en vez de colgar de un
voladizo impreso de 65 mm. El momento baja de 1,66 a 1,10 N·m. El vástago Ø7,95 ve
caer su tensión de 34 a 22 MPa, y su flecha de 5,6 mm a 0,10 mm. Lo que queda es
cumplimiento, no resistencia: 17 mm de PETG entre los dos rodamientos siguen
haciendo de resorte, y un vástago de acero Ø8 rectificado es el siguiente cambio de
la lista.

![Corte del eje de altitud: pared del motor con su 608, vástago de PETG, plato base
del saddle con el segundo 608 y el tubo 45 mm más afuera. Con 24 mm entre rodamientos,
el tubo carga como par y no como voladizo.](../figures/alt_axis_detail.png){width=100%}

Al eje de altitud no lo exige la fricción sino la gravedad. Con el centroide del
tubo a 200 mm del eje, el par gravitatorio vale $m \cdot g \cdot r = 2,5 \times
9,81 \times 0,20 = 4,91$ N·m. Un 17HS4401 entrega 0,40 N·m a sus 1,7 A nominales, y
solo 0,28 N·m a los 1,2 A con que ajustamos el driver: falta un factor de 17,4.
Equilibrado el tubo, el centroide vuelve al eje, el brazo de palanca se anula y lo
que queda por vencer es inercia más fricción de rodamiento, unos 0,045 N·m de los
0,28 N·m disponibles, un margen de 6,3×. De ahí una regla sin ambigüedad: el tubo
mantiene su centroide a ±8 mm del eje de altitud, y unos 150 g de contrapeso en el
lado de la cámara devuelven 15 mm de margen cuando el ocular corre la carga hacia
atrás. El eje azimutal, vertical, no recibe par de la gravedad, y el mismo motor
conserva más de 10× de margen. El contrapeso no es adorno: de él depende la tracción
directa.

![Vista lateral de la montura ensamblada, con el tubo equilibrado sobre el eje
de altitud.](../figures/assembly_side_view.png){width=100%}

![Envolvente de par del eje de altitud, en escala logarítmica: 4,91 N·m con el tubo
desequilibrado a 20 cm, 0,045 N·m una vez equilibrado, y los 0,28 N·m que el NEMA
17 sostiene a 1,2 A.](../figures/torque_comparison.pdf){width=92%}

Cada eje monta un TMC2209 a 1/256 de micropaso. Frente al A4988, la subdivisión es
16 veces más fina (1/256 contra 1/16) y eso mueve la resolución por paso de 6,75 a
0,42 minutos de arco, holgada dentro del objetivo de 10. Los dos drivers cuestan
\$5 más. El tamaño de paso se fija por UART: en modo autónomo los pines MS1/MS2 del
TMC2209 eligen una dirección de nodo en lugar de un tamaño de paso y se quedan en
1/16. Corriente de operación y flag de interpolación viajan por ese mismo bus de un
hilo, y así los 0,42 minutos de arco son una cantidad configurada, no una esperanza
de hoja de datos.

Exactitud y resolución no son lo mismo. El micropaso no arregla dónde caen los
pasos completos, así que el error de ángulo de paso del motor (±5 %) sigue en ±5,4
minutos de arco con cualquier subdivisión. A 1/256 el presupuesto lo dominan los
términos mecánicos: backlash del rodamiento, la junta impresa y el residual que deja
el plate solving. Solo un cambio del diseño compra exactitud, una correa GT2 de 5:1
que divide el error de paso por cinco hasta ±1,08 minutos de arco; junto al TMC2209
da 0,27 minutos de arco por paso y ±1,08 de error sistemático. La correa sigue
documentada como mejora para la construcción de la alumna y no como variable
experimental, lo que mantiene las tres condiciones de inferencia sobre un mismo
accionamiento. Los drivers llegan a Vref 0,85 V (0,60 A RMS) y suben a 1,70 V solo
si el eje de altitud pierde pasos; las cifras de par de arriba suponen los 1,2 A RMS
del ajuste alto.

# IV. Diseño experimental

## A. Hipótesis

Tres hipótesis se fijan por adelantado y se contrastan en orden. La primera es la
que sostiene casi toda compra de acelerador: **H1**, el Hailo-8L recorta la latencia
mediana de resolución al menos 10× frente a la CPU de la Pi 5. Si H1 falla, el
argumento del acelerador aquí se cae diga lo que diga la calificación de TOPS, y un
resultado negativo así es publicable.

**H2** concierne a lo que de verdad importa. Sostenemos que el Hailo-8L reduce el
error de apuntado menos de lo que sugeriría la reducción de latencia, porque el
error lo dominan la óptica, la mecánica y la cuantización de centroides antes que
el rendimiento de inferencia. Es la hipótesis que consideramos más probable y la
peor representada en la literatura.

**H3** es económica. Si se resuelven cincuenta veces por sesión y se sale ocho
veces al mes, el coste por mil inferencias debería salir más barato en la nube
que en el acelerador a dos años vista. Esto invierte la suposición habitual de
borde primero, y probablemente será lo más discutido, así que la contabilidad
está especificada por completo.

## B. Variables y matriz experimental

Lo que se manipula es el sustrato de inferencia, en tres niveles (E1, E2, E3).
Cada uno pasa por treinta episodios, noventa en total. Llamamos episodio a una
tarea de apuntado entera: se hace un slew a un objetivo que se saca sin reemplazo
de una lista de treinta, elegidos para cubrir un rango de declinaciones y ángulos
horarios; después vienen captura, resolución, corrección, la verificación con otro
solver y el registro.

El orden dentro de cada bloque se sortea, para que la deriva térmica y el seeing
no se confundan con el efecto del sustrato. Cada bloque arranca con un baño
térmico de quince minutos. La lista de objetivos es la misma en las tres
condiciones, así que los tres sustratos miran el mismo cielo. Dos factores de
bloqueo se anotan en vez de sortearse: la temperatura ambiente y el seeing. Al
seeing lo estima el FWHM que deja la resolución de verificación.

El subestudio de controladores (Sección III.D) mete un segundo factor de dos
niveles; cruzarlo entero daría 180 episodios. Como el estudio tiene que caber en
seis meses, se corre un diseño reducido: diez episodios por sustrato y
controlador, y los treinta completos quedan para el controlador que gane.

## C. Métricas

Cuatro métricas primarias, cada una con su procedimiento a la vista.

*Error de apuntado.* Diferencia angular entre el objetivo que se comandó y la
posición que devuelve un solver de verificación que no es el nuestro. El
resultado se da en minutos de arco, como RMS sobre los treinta episodios de cada
condición, y cada episodio queda listado aparte. Al no usar el mismo solver, un
sesgo sistemático del modelo aprendido no puede enmascararse.

*Latencia.* Desde que termina la exposición hasta que hay centroides, muestreada en
cada inferencia y dada como mediana más percentil 95. En E3 incluye también tránsito
de red y arranque en frío. Aquí una distribución dice más que una media, porque lo
que el lazo de control siente es la cola.

*Energía.* Un shunt INA219 en el riel de 5 V integra a lo largo de una sesión
entera de observación, no por inferencia, y el resultado va en vatios-hora por
sesión. Para separar el acelerador se lee el riel propio del HAT cuando la placa lo
expone y, si no, se toma la diferencia.

*Coste.* USD por mil inferencias con un modelo de utilización declarado: capital
repartido a veinticuatro meses más el cargo marginal de cada sustrato. Las cifras de
nube salen de las facturas que generaron las corridas, nunca de precios de lista.

| Métrica | Unidad | Procedimiento | Objetivo |
|---|---|---|---|
| Error de apuntado | arcmin RMS | Resolución de verificación independiente | < 5 |
| Latencia p50 | ms | Fin de exposición a centroides | Reportar |
| Latencia p95 | ms | Ídem, cola | < 2000 |
| Energía | Wh/sesión | Integración INA219 | Reportar |
| Coste | USD/1000 inf | Amortizado + marginal | Reportar |

## D. Línea base comercial

Una montura GoTo comercial de la clase 500–800 USD se mide sobre los mismos
objetivos y el mismo cielo, con su rutina de alineación y su catálogo internos. De
ahí salen dos cosas. Queda fijada la exactitud que un consumidor ya da por hecha,
que es el contexto para juzgar si el error de nuestro instrumento es aceptable y no
solo medible. Y queda una referencia de energía y coste, porque esa montura resuelve
el mismo problema sin computador de propósito general; una arquitectura que gasta un
orden de magnitud más de potencia para apuntar igual debería reconocerlo.

El cotejo corta en las dos direcciones. Injusto, porque los algoritmos de la montura
comercial son propietarios y llevan décadas de ajuste. Justo, porque ambos
instrumentos apuntan a los mismos objetos bajo el mismo cielo, y una sola resolución
de verificación los puntúa.

## E. Restricción de disponibilidad de hardware

**Restricción de disponibilidad de hardware.** Parte de la condición E2 descansa en
hardware ajeno al instrumento. El Hailo-8L no acepta más que un binario Hailo
Executable Format (HEF), y solo lo produce el Hailo Dataflow Compiler. Ese
compilador se distribuye para Linux x86_64, sin compilación para arm64, lo que fija
el reparto de tareas: la Raspberry Pi 5 infiere y nunca compila. Compilar las dos
variantes de backbone pide por tanto acceso a x86 una vez, antes de la campaña; es
un coste único por modelo en el camino crítico a E2, no uno por episodio. Lo
cubriremos con [una VM x86 / un servidor remoto / una estación de trabajo dedicada];
cualquiera vale, porque el compilador quiere CPU y memoria y no usa GPU. Nada de
esto debilita la comparación, aunque sí acota lo que puede afirmarse si queda sin
resolver. Con anfitrión x86, los tres sustratos se miden según el diseño. Sin él, E1
y E3 se reportan medidos y E2 como **no medido**, con la restricción explicada, nunca
como una cifra extrapolada de un modelo de latencia. Una latencia modelada para un
acelerador que nadie compiló describe un compilador, no este instrumento.

# V. Cronograma

Medio año, con un hito cada mes. El calendario supone un investigador que
puede llegar a un sitio oscuro al menos dos veces al mes, y reserva un veinte por
ciento de contingencia por clima en los meses tres y cuatro.

| Mes | Hito | Entregable |
|---|---|---|
| 1 | Montaje mecánico, ajuste del accionamiento, puesta en marcha de la cámara; caracterización del modelo de error | Montura operativa; coeficientes de error periódico, flexión y backlash |
| 2 | Dataset v1 (sintético más 500 fotogramas reales); entrenamiento de backbones; solver geométrico base | Checkpoints entrenados; benchmark del solver base |
| 3 | Cuantización INT8, estudio del conjunto de calibración, integración de E1 CPU, PID en lazo cerrado | Apuntado de extremo a extremo solo con CPU a la exactitud objetivo |
| 4 | Compilación del HEF de Hailo, auditoría de cobertura de operadores, integración de E2; función de nube para E3 | Tres sustratos ejecutables; informe de fallback de operadores |
| 5 | Campaña experimental completa: 90 episodios más el subestudio de controladores; registro de potencia y coste | Dataset completo; registros crudos |
| 6 | Análisis, publicación del dataset, preparación y envío del manuscrito | Dataset público; dos manuscritos enviados |

El mes tres concentra el camino crítico. Si la cuantización empuja el apuntado más
allá del objetivo, el plan B mantiene la primera y la última capa en FP16 y corre el
resto en precisión mixta. Cualquier desviación así se documenta en lugar de
callarse, y aparece junto a los resultados INT8.

# VI. Resultados esperados

El estudio deja tres contribuciones y dos manuscritos.

La **arquitectura de referencia** se entrega como especificación cerrada:
listado de materiales, cableado, manifiesto de software con las versiones
fijadas, firmware del controlador y el procedimiento de calibración. Vale lo que
vale porque se puede reconstruir, y ese es el listón que la instrumentación
debería exigirse y a menudo no se exige.

El **resultado comparativo** es el núcleo científico. Esperamos ver una reducción
grande de latencia y una ganancia pequeña de exactitud con el acelerador; la nube
igualando la latencia por fibra doméstica pero perdiendo en campo; y la nube más
barata por mil inferencias a utilización de aficionado, con el acelerador tomando el
relevo a utilización de observatorio. La utilización de cruce es la cifra que más
útil nos parece para la comunidad, porque traduce una discusión de arquitectura en
una decisión de compra.

El **dataset** reúne fotogramas de cielo nocturno con soluciones astrométricas
independientes, el conjunto sintético de entrenamiento cuya verdad es exacta y los
registros crudos de cada episodio. Sale con identificador persistente y licencia
permisiva, y su fin es que un solver posterior se compare con estas cifras sin
reconstruir nada.

Dos manuscritos saldrán de aquí. Uno va a *IEEE Transactions on Instrumentation and
Measurement* y lleva el instrumento, el modelo de error, el estudio de cuantización y
los resultados de apuntado, vendido como contribución de medición. El otro, para
*IEEE Internet of Things Journal*, cubre la comparación de los tres sustratos con su
modelo de energía y coste y el comportamiento en modo degradado, planteado como
estudio de asignación borde-nube para una carga científica. La separación es
intencionada. Nada del resultado instrumental necesita la comparación con la nube, y
esa comparación se lee mejor en la comunidad de IoT cuando no va enterrada en medio
de un artículo de instrumento.

Sin datos de hardware todavía, el pipeline queda fijado y se ejercita antes de
tiempo. El código de ANOVA de dos vías y Tukey HSD de `experiments/analyze_v3.py`
corre sobre el dataset sintético v3 con el nivel Hailo-8L fuera, porque no se midió.
Lo que sigue es esa corrida en seco. Muestra el código encontrando los efectos
sembrados, y no dice nada del instrumento.

![Corrida en seco del análisis preregistrado, dataset sintético v3, sin el nivel
Hailo-8L porque nunca se midió. Valida el pipeline estadístico, no el hardware.
](../figures/anova_results_v3.pdf){width=100%}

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
