---
title: "Apuntado de precisión en el borde: corrección aprendida de errores mecánicos en una montura astrofotográfica de bajo costo"
author:
  - "Tuma Zambrano Nashla Carolina, Pontificia Universidad Católica del Ecuador, Sede Manabí, Portoviejo, Ecuador, NTUMA6749@pucesm.edu.ec"
  - "Alex Fernando Ricaurte Segovia, Pontificia Universidad Católica del Ecuador, Sede Manabí, Portoviejo, Ecuador, africaurte@pucesm.edu.ec"
date: "Manuscrito enviado en noviembre de 2026"
lang: es
---

**Resumen—**Una montura astrofotográfica de nivel de entrada es lo bastante barata para armarla en casa: una cámara sin espejo, dos motores paso a paso, perfil de aluminio, una impresora 3D. Lo que una montura así no puede hacer es apuntar. Ejecuta un movimiento y espera, porque el error que decide si el objetivo cae dentro del cuadro es mecánico, y nada en el instrumento lo mide. El término dominante no es el modelo de cielo que corrige el software de observatorio. Es la holgura de una caja reductora de bajo costo, que en este montaje es de 15 arcmin: una vez y media el presupuesto completo de diez arcminutos. Este trabajo coloca un encoder en el eje de salida, aprende ese error a partir de treinta puntos de calibración y mide qué aporta la corrección. Un Raspberry Pi 5 resuelve el campo sobre el propio instrumento, dos motores NEMA 23 detrás de cajas planetarias de 10:1 mueven los ejes, y un Sony ZV-E10 II es el sensor. Cada uno de los 270 episodios se lee dos veces, una después del movimiento y otra después de la corrección, lo que hace la comparación inmune al seeing y al brillo del cielo. Cuatro sustratos trasladan luego el solver entre la CPU del Pi 5, un Hailo-8L de 13 TOPS y AWS Lambda, para preguntar si la latencia de inferencia importa en absoluto cuando el error es mecánico. Siguen cuatro hipótesis: al menos la mitad del error de apuntado RMS eliminado, diez arcminutos o mejor con la corrección activa, un recorte de latencia de cinco veces con el acelerador y sin penalización en el apuntado, y una nube que pierde en energía por sesión y en disponibilidad. El manuscrito apunta a revistas de instrumentación, y aporta una metodología de medición que ni la literatura de IA en el borde ni la de apuntado de telescopios ofrece hoy.

**Palabras clave—**IA en el borde, plate solving, sistemas embebidos, Raspberry Pi 5, Hailo-8L, apuntado de telescopios, holgura, aprendizaje residual, astrofotografía, instrumentación astronómica.

# I. Introducción

La astronomía de patio se industrializó sin ningún anuncio. Una cámara que antes costaba un mes de sueldo ahora va sobre una placa. Las monturas que exigían mecanizado llegan como kits de motores paso a paso y perfil de aluminio, y una pila de software que antes pedía una estación de trabajo corre en un computador pequeño. Por unos pocos cientos de dólares un aficionado motivado puede armar un instrumento que fotografía objetos que un observatorio profesional catalogaba apenas una generación atrás.

Lo demás falta. El instrumento no puede encontrar su propio objetivo, comprobar que apunta donde cree, y corregirse sin nadie en el ocular. Dos cosas se interponen, y la literatura las ha tratado como un solo problema cuando son dos.

La primera es la percepción. El plate solving lee las estrellas de un cuadro e infiere hacia dónde apunta el telescopio, a qué escala y con qué rotación. Astrometry.net, la formulación clásica, lo hacía a ciegas, con hash de cuadrángulos de fuentes detectadas y verificación de candidatos contra cada fuente del cuadro [1]. Sigue siendo la referencia contra la que se mide todo solver posterior, y explica por qué la percepción nunca llegó al instrumento: construir el índice es caro, y cada resolución consume segundos de CPU de propósito general después de que la exposición ya se tomó, se descargó a un equipo anfitrión y se procesó. El bucle vive en el portátil, y la montura sigue siendo una máquina de lazo abierto que ejecuta un movimiento precalculado.

La segunda es la mecánica, y es la que nadie evalúa. Una montura GoTo comercial mantiene su apuntado en unos pocos arcminutos porque su tornillo sin fin está mecanizado y precargado, y porque su controlador lleva un modelo de apuntado de fábrica. Una montura armada con un kit de motores y un soporte impreso no tiene ninguna de las dos cosas. Lo que tiene es juego: la separación entre los dientes de una reducción barata, que aparece en el momento en que el eje invierte y que ninguna cantidad de corriente, micropasos o sintonía PID elimina. En el instrumento que aquí se describe ese juego es de 15 arcmin, y el objetivo es 10. El error no es un residuo que se recorta en el margen. Es más grande que todo el presupuesto.

Mientras tanto, otra comunidad empujaba los costos de inferencia hacia abajo. La cuantización INT8, la fusión de operadores y los aceleradores neuronales dedicados sacaron las redes convolucionales de las GPU de centro de datos y las llevaron a dispositivos que consumen unos pocos vatios [22], [23]. El Hailo-8L es esa tendencia en un solo producto: trece TOPS en un módulo que se monta sobre un Raspberry Pi como HAT. En dominios vecinos las evaluaciones lo sitúan un orden de magnitud por delante de la inferencia en CPU [19], [20], [21]. Suponer que esa ganancia viaja a la astronomía junto con el hardware es fácil.

No automáticamente, en todo caso. Las evaluaciones de IA en el borde puntúan detección y clasificación, donde un pequeño desplazamiento en la intersección sobre unión no cuesta nada. El apuntado es una regresión con consecuencias físicas que no perdonan: medio grado de error pone el objetivo fuera del campo de visión, y un solo píxel de desplazamiento del centroide causado por la cuantización termina siendo arcosegundos allá arriba. No encontramos ningún trabajo que reporte esa propagación.

Hay una tercera suposición que vale la pena revisar. Los artículos de IA en el borde descartan la nube por latencia y por dependencia de la conectividad, y en general tienen razón [25], [26]. Pero una observación astronómica no es control en tiempo real de milisegundos. Un movimiento dura segundos, una exposición dura segundos, y un solver que responde en cuatrocientos milisegundos llega a tiempo. Si la nube es lo bastante rápida, y si convierte el costo de capital del acelerador en una línea por inferencia, el caso económico del Hailo-8L se debilita, sobre todo en un instrumento que se usa unas pocas noches al mes.

Este trabajo ataca las tres cosas con un solo experimento, e invierte el orden habitual de importancia. El error mecánico va primero, porque es lo que el instrumento debe vencer. La comparación de sustratos va segunda, y se plantea como una pregunta sobre si la latencia de inferencia importa en absoluto cuando el error dominante es una caja reductora. Se derivan tres contribuciones.

1. **Una arquitectura de referencia** para un instrumento de apuntado que mantiene percepción, decisión y actuación en un solo computador de placa única, y que mide su propio error mecánico en lugar de darlo por descontado: un encoder magnético absoluto en cada eje de salida, un solver de campo en el Pi y un modo degradado explícito que no necesita conectividad. Con detalle suficiente, creemos, para que un lector pueda reconstruir el equipo a partir de la lista de partes y un manifiesto de software.
2. **Una corrección aprendida del error mecánico con un presupuesto de calibración acotado.** Treinta puntos, una noche, sin reentrenamiento de una noche a otra. Reportamos la curva de aprendizaje en lugar de un solo número, para que un lector vea dónde satura y decida si su propia montura puede costearlo.
3. **Un estudio comparativo de inferencia en CPU, acelerador y nube sobre una carga científica idéntica**, con la corrección mecánica fija en los tres casos. El error de apuntado ocupa el lugar de la precisión indirecta, la energía se cuenta por sesión y no por inferencia, y el costo por mil inferencias se cita con una utilización realista.

Un conjunto de datos público de capturas del cielo nocturno anotadas con soluciones astrométricas independientes, más los registros crudos de los 270 episodios, se publica junto con el artículo. Está pensado para sobrevivirlo: un solver futuro puede compararse contra estos números sin reconstruir el instrumento.

La sección II cubre el plate solving clásico, la IA en el borde dentro de la astronomía, la literatura de modelos de apuntado y el debate nube contra borde tal como se dio en la computación científica. La sección III recorre el montaje: la arquitectura, el presupuesto de error, la corrección aprendida, el controlador y las tres configuraciones de inferencia. La sección IV fija las hipótesis, la matriz experimental, las métricas y la línea base comercial. El cronograma y los resultados esperados cierran el artículo en las secciones V y VI.

# II. Trabajo relacionado

## A. Plate solving tradicional

El paradigma dominante ha sido geométrico desde el principio: detectar estrellas, formar asterismos, emparejarlos contra un índice calculado a partir de un catálogo. Astrometry.net fijó la plantilla y todavía la define [1]. Su robustez explica por qué sobrevive; su costo explica por qué nunca pasó al instrumento.

Lo que vino después refinó el paradigma más que reemplazarlo. Los esquemas por mosaico cortan un campo amplio en subimágenes solapadas, controlando la distorsión a costa de memoria, un intercambio que vale la pena en cámaras de campo amplio [5]. Un ajuste por mínimos cuadrados acorta el paso final de estimación y deja intacto el emparejamiento geométrico que va delante [6]. La desviación interesante alimenta al emparejador con algo que el solver clásico descarta: HS-ANET añade el tipo espectral de cada estrella a la verosimilitud de verificación y eleva el AUC normalizado de 0.361 a 0.669 en campos dispersos. Incluso resuelve cuadros con cinco estrellas, terreno donde la línea base no acierta nada [4]. Leer eso como un argumento a favor de los espectros sería un error, ya que una cámara de color no puede suministrarlos; el punto es que el solver clásico ignora información que ya tiene, y un enfoque aumentado puede aprovecharla.

Los solvers aprendidos vinieron después. Los modelos convolucionales detectan y centran estrellas en una sola pasada, emitiendo un mapa de segmentación y un mapa de distancia que la trilateración convierte en centroides; la variante más rápida completa en menos de 300 ms en una Coral TPU [7]. La identificación también se ha abordado con redes neuronales de grafo, con SIGNN++ reportando su robustez sobre imágenes reales de cielo nocturno en lugar de campos sintéticos [8]. Dos resultados más quedan cerca de la práctica comercial: seguimiento en tiempo real asistido por detección aprendida [9], y reconocimiento de patrones regularizado para identificación lost-in-space en naves espaciales [10]. Una cosa mantiene unido a este conjunto de trabajos: qué evalúa. Tasa de identificación, precisión del centroide, error de actitud. Ninguno reporta la cantidad que decide si un telescopio encuentra su objetivo, y esa cantidad es cuánto termina desviada una montura movida por el solver.

## B. IA en el borde en astronomía

Incorporar cómputo en el instrumento no es nuevo en astronomía; usarlo para percibir lo sería. Las placas Raspberry Pi ya controlan radiómetros [29] y alojan middleware distribuido de control de telescopios [30]; percibir con ellas sería la parte nueva. StarberrySense es lo más cercano: un sensor de estrellas completo armado con partes comerciales sobre un Raspberry Pi Zero, caracterizado en placa de pruebas, sometido a calificación térmica de vacío y a vibración, y demostrado frente a Astrometry.net [2]. Su segunda entrega reporta comportamiento en vuelo y en órbita, evidencia rara y valiosa de que un sensor de bajo costo sobrevive al lanzamiento [3]. Los propios autores señalan que la siguiente versión necesita más capacidad de procesamiento y mejor óptica. Ahí está la brecha en miniatura: el concepto funciona, el cómputo no alcanza.

Fuera de ese caso, los métodos aprendidos se quedan en el borde de la pila en lugar del medio. Una red convolucional busca ocultaciones estelares en datos de un arreglo de telescopios inteligentes; el análisis ocurre después de la captura, nunca dentro del instrumento [27]. El software de observatorio autónomo sí orquesta planificación y hardware, pero el cómputo pesado sigue corriendo en servidores [28]. Un CubeSat ya ha clasificado a bordo, aunque para decidir qué imágenes descargar: el problema es el enlace, no hacia dónde apunta el satélite [16]. La misma forma se repite en todas partes: la percepción ocurre en tierra, el movimiento ocurre en la montura, y en medio se sienta una persona o un servidor.

## C. Modelos de apuntado y residuos aprendidos

Cuando los artículos de instrumentación sí abordan el apuntado, el modelado es el marco que usan. Los modelos paramétricos simplificados para monturas altazimutales capturan los términos geométricos dominantes [11]; los modelos regionales de armónicos esféricos absorben el error mecánico y ambiental de forma conjunta [12]; los híbridos conscientes del clima ponen un residuo aprendido sobre un modelo base físico y ganan precisión en un Cassegrain de un metro [13]. La misma idea de residuo ha servido a telescopios de radio y submilimétricos: allí los árboles con boosting de gradiente redujeron el RMSE de acimut y elevación en 4.3 % y 9.5 % respectivamente, aunque los autores advierten con claridad que el experimento no era del todo realista y que el despliegue necesita más validación [14]. En MeerKAT+ las redes profundas se han medido cara a cara con modelos de apuntado clásicos para correcciones ciegas [15], y los hiperparámetros de calibración se han sintonizado con aprendizaje por refuerzo [17]. También se han aprendido desplazamientos de adquisición en redes de telescopios [18].

Resultados sólidos, todos, y cada uno arrastra las mismas dos premisas. La primera es un conjunto de calibración de cientos o miles de puntos, que es justo el régimen donde un modelo flexible tiene datos de sobra. La segunda es que el cómputo es gratis. Una montura de doscientos dólares rompe ambas a la vez: puede costear una noche de calibración, no un levantamiento, y tiene un solo computador de placa única en lugar de un clúster. Nadie ha publicado si el aprendizaje de residuos sigue aportando algo bajo esas restricciones, y la respuesta no se deduce de los resultados de observatorio. Un modelo que necesita mil puntos para superar un ajuste paramétrico no está demostrado con treinta.

Hay una segunda brecha, más estrecha y más específica. La holgura aparece nombrada en la literatura mecánica sobre accionamientos de telescopios y se descarta en la literatura de apuntado como un término que se acota en lugar de modelarse, porque a escala de observatorio es pequeña. A escala de aficionado es el término más grande del presupuesto. Un modelo aprendido que prediga el juego, en lugar de un controlador que lo oculte, no está representado en ninguno de los dos cuerpos de trabajo.

## D. Nube contra borde en dominios científicos y afines

Los investigadores de sistemas resolvieron este intercambio hace años. DVFO acciona dos palancas a la vez, la frecuencia del procesador y cuánto de los mapas de características viaja a la nube, y baja la energía y la latencia de extremo a extremo juntas sin ceder más de uno por ciento de precisión [25]. HE2C reparte tareas concurrentes sensibles a la latencia sobre todo el continuo borde-nube, las admite bajo control y equilibra energía, memoria y retardo de red [26]. Versiones posteriores llevan la partición hasta modelos de lenguaje grandes con ancho de banda variable [31]. El método está resuelto: fijar una restricción de latencia, modelar la energía en cada extremo del enlace y luego resolver la asignación.

Llevar eso a la astronomía se rompe en un punto muy concreto. Todo marco anterior presupone un enlace estable, aunque sea variable, y optimiza para cargas donde la nube rinde como el borde. En un sitio de observación con frecuencia no hay enlace alguno, y la optimización pasa a ser una pregunta de viabilidad: qué hace el telescopio cuando la nube no responde. El nuestro responde de antemano, ya que la nube es un sustrato opcional y no una dependencia, y el experimento mide el modo degradado en lugar de declararlo resuelto.

La unidad de medida también se desplaza. La energía por inferencia es la cifra natural para un dispositivo que hace miles de ellas por hora, y los artículos de IA en el borde hacen bien en usarla ahí. Un telescopio de aficionado resuelve quizá cincuenta campos en una noche. La energía por sesión es la cifra que importa, y también lo es el capital amortizado más un cargo por inferencia con utilización plausible. Julios por inferencia, Hailo-8L contra Lambda, resolvería una pregunta que nadie planteó.

# III. Metodología

## A. Arquitectura del sistema

Percepción, decisión y actuación viven todas en el telescopio, así que el apuntado corre como lazo cerrado sin nada fuera de la montura. Un Raspberry Pi 5 con 8 GB de RAM sirve de nodo de cómputo, elegido por su línea PCIe (el HAT acelerador va ahí), su par de interfaces de cámara MIPI de cuatro carriles y el margen térmico que conserva bajo carga sostenida. El Hailo-8L opcional de 13 TOPS se monta en el HAT PCIe y aparece en exactamente una de las tres condiciones.

El tren motriz es donde este instrumento se aparta del montaje habitual de aficionado. Dos motores paso a paso NEMA 23, uno por eje, accionan cada uno a través de una caja reductora planetaria de 10:1, y cada caja es movida por un TB6600 con micropasos de 1/32. La elección es aritmética y no de gusto. Un accionamiento directo con NEMA 17 da 0.40 N·m a corriente nominal, frente a 0.74 N·m de par gravitatorio de una cámara situada a 100 mm del eje de altitud: un déficit que hay que pagar con un contrapeso y una regla sobre dónde puede quedar el centro de masa. El NEMA 23 sostiene 1.9 N·m, y la caja reductora lo multiplica por diez con noventa por ciento de eficiencia, lo que pone 17.1 N·m en el eje de salida frente a la misma carga de 0.74 N·m. Veintitrés veces el margen, sin contrapeso, sin ritual de balanceo y sin restricción sobre dónde va la cámara. La resolución mejora en el mismo movimiento: 200 pasos completos × 32 micropasos × 10 de reducción son 64 000 pasos por vuelta de salida, 0.34 arcmin por paso, y el error de ángulo de paso dividido por diez hasta ±0.54 arcmin.

La caja reductora es también el precio. Una reducción planetaria introduce juego entre sus dientes, y la cifra declarada para la clase de caja que este proyecto puede costear es 15 arcmin a la salida. Ese único número es una vez y media el objetivo de apuntado de diez arcminutos, y es la razón de que este artículo exista en lugar de ser un ejercicio de rigidez. Dos encoders magnéticos absolutos, AS5600, van montados en los ejes de salida, uno por eje, detrás de un multiplexor TCA9548A porque ambas piezas responden a la misma dirección I²C. No están para cerrar el lazo fino: a 12 bits por vuelta completa un conteo son 5.27 arcmin, lo que es más grueso que la cosa medida. Están para ver el juego, que es lo que el modelo aprende.

El sensor es un Sony ZV-E10 II con la lente de kit E PZ 16-50 mm a 50 mm. Eso son 26 MP en un sensor APS-C, un campo de 26° × 17° y 16.1 arcosegundos por píxel en la fotografía. El lazo de control no usa esos píxeles: el flujo UVC 1080p de la cámara corre a 50 arcosegundos por píxel, y un centroide bueno a una décima de píxel son 5 arcosegundos, que es ocho por ciento del presupuesto de apuntado. Gastar dos segundos descargando un cuadro de 26 MP para cerrar un lazo cuyo error se mide en arcminutos sería la manera cara de no ser más preciso. La fotografía es para la imagen final, el flujo es para el lazo, y una cámara hace las dos cosas.

![El instrumento de referencia, en vista despiezada. Siete piezas impresas se unen al perfil 2020; ambos motores NEMA 23 van detrás de sus cajas reductoras de 10:1, uno dentro de la torre de acimut y otro en la mejilla de altitud.](../figures/assembly_exploded.png){width=88%}

Dos frecuencias comparten el lazo de control. La rápida son 200 Hz de pulsos de paso hacia los drivers TB6600, sosteniendo la frecuencia comandada y aplicando los límites suaves. La lenta cierra el lazo astrométrico: exponer, resolver, tomar el residuo entre el apuntado comandado y el alcanzado, y actualizar el modelo junto con el punto de consigna. La arquitectura de inferencia importa en el lazo lento, y el lazo lento es lo que mide este experimento.

| Componente | Pieza | Costo (USD) | Estado |
|:----------------|:------------------------------------------|-----------:|:----------------|
| Cómputo | Raspberry Pi 5, 8 GB | 80 | en posesión |
| Actuación | 2 × NEMA 23 JK57HS76-3004X-04, 1.9 N·m | 60 | en posesión |
| Actuación | 2 × TB6600, 9–42 V, 1/32 | 20 | en posesión |
| Reducción | 2 × caja reductora planetaria, 10:1, 15 arcmin de holgura o menos | 130 | por adquirir |
| Sensor | Sony ZV-E10 II + E PZ 16-50 mm | — | en posesión |
| Retroalimentación | 2 × encoder magnético AS5600 + multiplexor TCA9548A | 15 | por adquirir |
| Mecánica | perfil 2020, 4 × 608ZZ, eje Ø8, tornillería, PETG | 77 | por adquirir |
| Alimentación | fuente 24 V/10 A, buck 24→5 V, monitor INA219 | 47 | por adquirir |
| Acelerador | Hailo-8L AI HAT (opcional) | 70 | opcional |
| **Total por adquirir** | condiciones CPU y nube | **264** | |
| **Total por adquirir** | con el acelerador Hailo-8L | **334** | opcional |
| **Total del instrumento** | incluido el hardware en posesión | **484 / 554** | |
: Lista de materiales. Los precios son minoristas indicativos al momento de escribir. La cámara queda fuera de las sumas: cuesta más que el resto del instrumento y no es un componente que este proyecto compre.

La lista de partes es corta (Tabla 1). Sin contar el Raspberry Pi 5, los motores, los drivers y los encoders que ya se tienen, el instrumento llega a unos **\$264 en partes**, o **\$334 una vez añadido el Hailo-8L opcional**; sumando el hardware ya propio llega a \$484, o \$554 con el acelerador. Las cajas reductoras son \$130 de esos \$264 y son la compra que decide el proyecto: todo lo demás es una montura que se mueve, y ellas son lo que la convierte en un instrumento cuyo error se puede estudiar.

## B. El modelo de inferencia

Dos etapas componen el solver. La detección de estrellas va primero: una red convolucional cuantizada emite una probabilidad de estrella por píxel más una transformada de distancia al centroide más cercano, y los mínimos cuadrados recuperan centroides subpíxel a partir de esos mapas, un enfoque ya validado en sensores de estrellas [7]. La geometría va segunda: los centroides se emparejan contra un índice de catálogo, y luego un ajuste por mínimos cuadrados contra las parejas emparejadas refina la actitud. Los parámetros aprendibles existen solo en la primera etapa. La segunda es determinista y ejecuta el mismo código en las tres condiciones, que es lo que aísla el sustrato.

Comparamos dos variantes de backbone. La principal es MobileNetV3-Small: sus convoluciones separables en profundidad encajan bien tanto en el conjunto de operadores de la CPU como en el del Hailo-8L, y su número de parámetros deja margen para la resolución de entrada que la tarea exige. La alternativa es un codificador transformer destilado, incluido a propósito, porque la literatura de aceleradores reporta que los operadores transformer son exactamente donde las NPU orientadas a visión se degradan [19]. Si ese hallazgo se repite aquí, merece reportarse como resultado y no esconderse como confusión.

Los campos estelares sintéticos suministran los datos de entrenamiento, renderizados a partir de posiciones y magnitudes de Gaia DR3 con funciones de dispersión de punto ajustadas al instrumento y con ruido real de sensor y luz parásita superpuestos, capturados con la ZV-E10 II en la placa de pruebas. Los centroides del conjunto sintético son exactos por construcción. Un lote pequeño de cuadros reales de cielo nocturno, resueltos de forma independiente, sirve luego para el ajuste fino.

La cuantización es INT8 estática posterior al entrenamiento, calibrada sobre un conjunto extraído de cuadros sintéticos y reales. Aquí se abandona la práctica estándar [23]. El objetivo no es la precisión de clasificación sino el residuo de reproyección, así que el conjunto de calibración elegido es el que minimiza el percentil 95 del error angular tras resolver, ya que eso es lo que se propaga al apuntado. Cómo se mide la degradación resultante se especifica en la sección IV.

## C. Modelo de error de la montura

Todo lo que el controlador corrige es físico, lo que significa que el modelo de error fija lo que el solver tiene que resolver. Seis contribuciones entran en el presupuesto, y sus tamaños deciden todo el diseño (Tabla 2).

| Término | Valor | Porcentaje del objetivo de 10 arcmin |
|:---|---:|---:|
| Holgura de la caja reductora (declarada) | 15 arcmin | **150 %** |
| Error de ángulo de paso (±5 % ÷ 10) | ±0.54 arcmin | 5.4 % |
| Resolución (1/32 ÷ 10) | 0.34 arcmin/paso | 3.4 % |
| Centroide del plate solve | 0.5–2 arcmin | 5–20 % |
| Flexión estructural | 0.9 arcmin | 9 % |
| Refracción, tras el modelo | < 0.1 arcmin | 1 % |
: Presupuesto de error en el eje de altitud. La holgura por sí sola excede el objetivo, que es lo que la convierte en el objeto de estudio y no en un término más entre varios.

*Holgura.* Es una separación, no una rigidez. Cuando el eje invierte, el motor gira y la salida no, hasta que los dientes vuelven a tocarse. En la literatura de observatorio se acota por medición porque a esa escala es pequeña y constante; aquí no es ninguna de las dos cosas. Depende de la dirección de aproximación, de cuánto tiempo estuvo quieto el eje, de la temperatura por expansión diferencial y de dónde en la vuelta ocurre el engrane. Esa dependencia es lo que la hace aprendible y lo que hace inútil un desplazamiento fijo.

*Error periódico.* La etapa planetaria lo produce una vez por vuelta de la salida. Capturar un campo estelar a intervalos fijos a lo largo de una vuelta completa, ajustar una serie de Fourier al residuo y conservar la fundamental más los dos primeros armónicos.

*Flexión.* Depende de la altitud, porque la carga de la cámara flexiona la horquilla de forma distinta cerca del cenit. La caracterizamos con una corrida de apuntado sobre una rejilla de altitudes y ajustamos un polinomio de orden bajo en altitud al residuo, con holgura y error periódico ya removidos.

*Refracción.* Desplaza la posición aparente hasta aproximadamente medio grado cerca del horizonte. No la aprendemos: la calculamos a partir de la presión y la temperatura locales con un modelo atmosférico estándar y la aplicamos como corrección prealimentada antes de que el lazo cierre.

*Error de ángulo de paso y resolución.* Ambos los fija el tren motriz y ambos son pequeños una vez que la caja reductora está en su sitio: 0.54 y 0.34 arcmin. Acotan lo que cualquier corrección puede lograr y no vale la pena modelarlos.

*Fricción estática.* La fricción que hay que romper antes de que el movimiento empiece, y la razón de que los movimientos pequeños comandados a veces no ocurran en absoluto. Se manifiesta como una banda muerta alrededor del objetivo, que es por lo que el término integral del controlador va limitado en lugar de libre.

El encoder hace observables la primera y la última de estas. Un movimiento de ida y vuelta, leído en el eje de salida, da el juego directamente: la diferencia entre el ángulo comandado y el medido, con 5.27 arcmin de resolución sobre un valor de quince. Grueso, y suficiente. Lo que el modelo aprende después no es la holgura de una hoja de datos sino la holgura de esta caja, en este eje, a esta temperatura, en esta dirección.

*La corrección aprendida.* El modelo es pequeño a propósito: un regresor con boosting de gradiente sobre cinco entradas (ángulo comandado, dirección de aproximación, lectura del eje de salida antes del movimiento, altitud, temperatura ambiente) que predice el juego en arcminutos. Se aplica antes del movimiento, no después. Una corrección aplicada después cuesta un segundo movimiento y duplica el tiempo de asentamiento; una predicción no cuesta nada y puede equivocarse de una manera que el episodio siguiente mide.

La calibración son treinta puntos, tomados en una noche: quince por eje, alternando dirección, repartidos por el cielo en lugar de agrupados. Ese es el presupuesto que un aficionado gastará de verdad, y es el número que el artículo defiende. Nada se reentrena de una noche a otra; el conjunto de coeficientes es un archivo.

## D. Algoritmo de control

Se comparan dos controladores dentro de cada condición. Uno es un lazo PID sobre el residuo de apuntado, con su integral limitada contra la saturación y contra la banda muerta de fricción estática, su derivativa filtrada, sintonizado en la puesta en marcha por autosintonía de relé. El otro es un controlador predictivo lineal por modelo sobre un horizonte de diez pasos del lazo lento, que usa el modelo de error de la sección III.C como predictor y los límites de velocidad del motor como restricciones. Lo bastante pequeño para resolverse en la CPU del Pi 5 en menos de un milisegundo, la formulación MPC deja intacta la comparación de inferencia.

Qué controlador corre es un factor de bloqueo, no una pregunta de investigación. Si uno domina en las tres condiciones, pasa a ser la configuración final y la comparación se sostiene. Si la interacción resulta significativa (si la tolerancia del MPC a una latencia de inferencia mayor reordena los sustratos, por ejemplo), esa interacción es un hallazgo por sí misma y se reporta.

## E. Tres arquitecturas de inferencia

Dónde se ejecuta el modelo cuantizado es lo único que separa las tres condiciones (Tabla 3). Óptica, mecánica, firmware, pesos, modelo de corrección y ley de control son compartidos.

**E1, CPU.** Los cuatro núcleos Cortex-A76 del Pi 5, a 2.4 GHz, ejecutan la inferencia a través de ONNX Runtime y el proveedor XNNPACK. Esta es la vara con la que se mide todo lo demás: sin acelerador, sin red, nada añadido al presupuesto. Es también el instrumento que un aficionado arma en casa.

**E2, acelerador.** El grafo cuantizado pasa por el compilador de Hailo hacia un HEF y corre en el Hailo-8L mediante la API de Python de HailoRT. Nada se emula: cada backbone se recompila y la cobertura de operadores se verifica antes de que empiece la campaña. Cuando el compilador tiene que devolver una capa a la CPU, eso se anota, ya que es precisamente donde se escapa la ventaja del acelerador.

**E3, nube.** El cuadro sale hacia una función AWS Lambda que ejecuta el grafo ONNX idéntico, y los centroides vuelven. Serialización, enlace ascendente, arranque en frío y enlace descendente cuentan todos para la latencia. Se miden dos perfiles de red: fibra doméstica con tiempos de ida y vuelta corrientes, y un punto de acceso móvil que representa un sitio de campo. Los arranques en frío se quedan en los números en lugar de suprimirse, ya que un telescopio que resuelve unas pocas veces por minuto es exactamente el patrón que los provoca.

| | E1 CPU | E2 Hailo-8L | E3 Nube |
|---|---|---|---|
| Sustrato | 4× Cortex-A76 | 13 TOPS NPU | AWS Lambda |
| Runtime | ONNX Runtime + XNNPACK | HailoRT | ONNX Runtime (servidor) |
| Artefacto del modelo | INT8 ONNX | INT8 HEF | INT8 ONNX |
| Red requerida | No | No | Sí |
| Costo marginal por inferencia | ~0 | ~0 | Facturado por ms |
| Modo de falla | Lento | Respaldo en CPU | Sin conectividad |
: Los tres sustratos difieren solo en dónde corre el modelo cuantizado. El modelo de corrección y la ley de control son idénticos byte a byte entre ellos.

## F. Detalles de implementación

Cada versión de abajo está fijada, vigente al momento de escribir, e instalada desde paquetes de la distribución o desde PyPI, sobre Raspberry Pi OS de 64 bits con kernel 6.12. La cámara no es un dispositivo CSI: la ZV-E10 II expone un flujo UVC que **opencv-python 5.0.0.93** lee a través del backend V4L2 a 1080p, y las fotografías se extraen por USB PTP con **gphoto2**, disparadas una vez por objetivo y no una vez por corrección. La inferencia corre sobre **ONNX Runtime 1.31.1** con XNNPACK en E1, y el mismo grafo reside en el servidor para E3; la cuantización INT8 estática usa las herramientas de ONNX Runtime, `quantize_static` alimentado por un lector de calibración construido a partir de los cuadros de la sección III.B. Se evaluó **tflite-runtime 2.14.0** y se descartó, porque dejó de seguir las versiones de LiteRT y nadie mantiene sus ruedas para Python 3.13, lo que deja a ONNX como la vía de extremo a extremo. El lado del acelerador usa la API de Python de **HailoRT 4.18.0** (`hailo_platform`), con modelos construidos por el Hailo Dataflow Compiler y la canalización de enumeración PCIe y carga de HEF tomada del repositorio `hailo-rpi5-examples`. La astrometría la maneja **astropy 8.0.2**, usando `WCS.pixel_to_world()` para la transformación de píxeles a cielo y `SkyCoord` para el emparejamiento contra el catálogo y el cálculo de residuos. Los dos encoders AS5600 se leen con **smbus2 0.6.0** a través del TCA9548A, un canal por eje, con el ángulo crudo de 12 bits desenvuelto en software porque las piezas reportan una sola vuelta. La telemetría y el monitoreo remoto van por **paho-mqtt 2.2.0** hacia un broker Mosquitto en la máquina local, lo que permite a la interfaz de usuario observar el instrumento sin entrar en el lazo de control. Los pulsos de paso los genera **gpiozero 2.0.1.post3** manejando los pines de paso y dirección del TB6600, un mínimo obligado porque su versión de 2026 corrigió la selección de chip de `LGPIOFactory` en el Pi 5; el ancho de pulso mínimo de 5 µs del driver se respeta en el lazo de temporización del generador de pulsos.

## G. Diseño mecánico: tren motriz, estructura y alimentación

El argumento mecánico es corto e invierte la generación anterior de este proyecto. Pasados 100 mm de luz, la montura abandona la estructura impresa por perfil de aluminio 2020: un voladizo de 200 mm que carga los 7.36 N de carga óptica se flexiona 0.036 mm, que son 0.9 arcmin de inclinación, nueve por ciento del presupuesto. Imprimir esa misma luz en PETG lleva la flexión a 19 arcmin, el doble de todo el presupuesto. Los soportes cortos y profundos siguen impresos; las mejillas de la horquilla, de 14 mm de espesor y 90 mm de profundidad, se desvían unos 0.05 arcmin. Sobre la base fija de 2020 se asienta una torre de acimut impresa, de 150 mm de altura, que aloja el primer motor y su caja reductora y sostiene el plato giratorio sobre tres postes y un anillo de empuje.

![El eje de altitud, mirando a lo largo del árbol. Dos rodamientos 608 separados 180 mm toman el peso de la cámara como un par, así que la mejilla impresa ve 4.1 N y el árbol Ø8 es la pieza más sobredimensionada de la montura.](../figures/alt_axis_detail.png){width=100%}

Soportar la salida de altitud en ambos extremos es una decisión deliberada, y sobrevive al cambio de tren motriz. La silla va atornillada a un cubo que atraviesa el árbol entre dos rodamientos 608 separados 180 mm en las mejillas de la horquilla, así que la carga llega como par y no como voladizo: 4.1 N por rodamiento frente a una capacidad estática de 2.4 kN, y flexión despreciable en el árbol. Lo que queda es compliancia, no resistencia, y es lo bastante pequeña para caber en el presupuesto de error con 0.05 arcmin.

Lo que el tren motriz tiene que vencer ya no es la gravedad. Con 17.1 N·m en el eje de salida frente a 0.74 N·m de carga el margen es de veintitrés a uno, e incluso con un factor de seguridad de 1.5 se mantiene por encima de quince. La silla deslizante se conserva porque centrar la carga reduce inercia y flexión, no porque el motor lo exija, y el contrapeso del que el diseño anterior de accionamiento directo no podía prescindir ya no está.

![Presupuesto de par del eje de altitud, en escala logarítmica. La caja reductora de 10:1 pone 17.1 N·m en el eje de salida frente a 0.74 N·m de carga gravitatoria de una cámara descentrada: veintitrés veces el margen, sin contrapeso.](../figures/torque_comparison.pdf){width=92%}

![La misma montura, de perfil, con la cámara descentrada a propósito: la configuración que la caja reductora hace posible.](../figures/assembly_side_view.png){width=100%}

Resolución y exactitud son cosas distintas, y la caja reductora cambia ambas. Una vuelta de salida son 64 000 pasos, 0.34 arcmin cada uno, y el error de ángulo de paso de ±5 % del motor se divide por el mismo factor de diez hasta ±0.54 arcmin. Juntos consumen menos de nueve por ciento del presupuesto de apuntado, lo que significa que el tren motriz ya no es donde se pierde exactitud. El TB6600 limita los micropasos a 1/32 y ese límite no cuesta nada: con una reducción de 10:1 detrás, 1/32 ya sobremuestrea la mecánica en un orden de magnitud.

La potencia se sigue de la corriente. Dos TB6600 a 3.0 A consumen 144 W a 24 V, el Pi 5 con el HAT, la pantalla y el convertidor buck añaden 25 W, y la cámara por USB-C añade 7.5 W, para 177 W en total. Una fuente de 24 V/10 A lo soporta con veintiséis por ciento de margen. El paquete 2S de 1100 mAh de la factura de partes no: a 6 A dura minutos, y su BMS dispara a 13 A en los picos. Se queda con la electrónica o para una prueba corta en placa.

# IV. Diseño experimental

## A. Hipótesis

El registro empieza con cuatro hipótesis, y las dos primeras son de las que trata el artículo.

**H1.** Una corrección aprendida del error mecánico, ajustada con un máximo de treinta puntos de calibración, reduce el error de apuntado RMS al menos a la mitad. Esta es la afirmación que decide si una montura de aficionado puede hacerse apuntar, y se prueba sobre lecturas pareadas del mismo episodio para que la mejora no pueda atribuirse al seeing.

**H2.** Con la corrección activa, el error de apuntado RMS es de diez arcminutos o mejor, en las tres condiciones de cielo. Quince arcmin de holgura declarada tienen que volverse diez de error total, lo que no es un ejercicio de recorte: el modelo tiene que eliminar la mayor parte del término, no algo de él.

**H3.** El Hailo-8L reduce la latencia mediana de resolución al menos cinco veces frente a la CPU del Pi 5, y lo hace sin degradar el apuntado. Las dos mitades se prueban por separado, porque una ganancia de latencia que cuesta un arcminuto no es una ganancia y la literatura no lo ha verificado.

**H4.** La nube pierde en energía por sesión de observación y en disponibilidad. Con cincuenta resoluciones por sesión y ocho sesiones al mes, el costo de capital del acelerador se amortiza mal con esa utilización; y un sitio de campo sin enlace pierde episodios que los otros dos sustratos no pierden. Ambas mitades se miden en lugar de argumentarse.

## B. Variables y matriz experimental

Lo que se manipula es el sustrato de inferencia, en tres niveles (E1, E2, E3), cruzado con el brillo del cielo en tres niveles. Treinta episodios corresponden a cada celda, 270 en total. Un episodio cuenta como una tarea de apuntado completa: movimiento hacia un objetivo, extraído sin reemplazo de una lista de treinta elegida para cubrir un rango de declinaciones y ángulos horarios; captura, resolución, corrección, verificación contra una resolución de otro solver, y registro del resultado.

La corrección no es un tercer factor, y esa es una decisión de diseño que vale la pena declarar. Cruzarla daría dieciocho celdas y 540 episodios para responder una pregunta que el mismo episodio responde dos veces. Cada episodio se lee por lo tanto dos veces, una después del movimiento con la corrección desactivada y otra después del mismo movimiento con ella activada, en un orden aleatorizado dentro del episodio. El pareo es lo que hace barata la comparación y lo que la hace limpia: seeing, brillo del cielo y elección de objetivo se cancelan en la diferencia, que es precisamente la varianza que domina una campaña de noche a noche.

El orden entre episodios dentro de un bloque también se aleatoriza, de modo que la deriva térmica no pueda confundirse con un efecto de sustrato. Cada bloque abre con quince minutos de estabilización térmica. La lista de objetivos nunca cambia entre condiciones, lo que significa que los tres sustratos miran el mismo cielo. Dos factores de bloqueo se registran en lugar de aleatorizarse: la temperatura ambiente, y el seeing estimado a partir del FWHM de la resolución de verificación.

Un segundo factor entra por la comparación de controladores de la sección III.D, en dos niveles; cruzarlo por completo duplicaría la campaña. Encajarlo dentro de seis meses obliga a un diseño reducido, con diez episodios por sustrato y controlador y los treinta completos reservados para el controlador que gane.

## C. Métricas

Reportamos seis métricas primarias, cada una con su procedimiento de medición (Tabla 4).

*Error de apuntado.* El ángulo entre el objetivo que se comandó y la posición que otro solver recupera al verificar. Se cita como RMS en arcminutos, en lazo abierto y lazo cerrado, y cada episodio se lista. La verificación nunca usa el solver experimental, así que un sesgo sistemático en el modelo aprendido no tiene dónde esconderse.

*Reducción del error.* La diferencia pareada entre las dos lecturas del mismo episodio, como porcentaje del RMS en lazo abierto. Es el estadístico de H1 y se reporta con su intervalo de confianza, no como una razón desnuda.

*Costo de calibración.* El número de puntos en que la corrección satura, leído de una curva de aprendizaje de cinco a sesenta puntos. El presupuesto de H1 es treinta; la curva dice si treinta alcanza o es solo lo que pudimos costear.

*Latencia.* Medida desde el cierre de la exposición hasta que los centroides están disponibles, muestreada en cada inferencia y dada como mediana más percentil 95. Bajo E3 absorbe además el tránsito de red y el arranque en frío. Una distribución dice más que una media aquí, ya que lo que un lazo de control siente es la cola.

*Energía.* Una derivación INA219 en el riel de 5 V integra a lo largo de una sesión de observación completa en lugar de una sola inferencia, y el resultado se cita en vatios-hora por sesión. Para separar el acelerador, leemos el riel propio del HAT donde la placa lo expone y recurrimos a una diferencia en caso contrario.

*Costo.* USD por mil inferencias, calculado a partir de un modelo de utilización declarado: capital repartido en veinticuatro meses más el cargo marginal de cada sustrato. Las cifras de nube se toman de las facturas que las corridas experimentales generaron realmente, nunca de precios de lista publicados.

| Métrica | Unidad | Procedimiento | Objetivo |
|---|---|---|---|
| Error de apuntado, lazo abierto | arcmin RMS | Resolución de verificación independiente | Reportar |
| Error de apuntado, lazo cerrado | arcmin RMS | Igual, tras la corrección | < 10 |
| Reducción del error | % del RMS | Diferencia pareada, 270 episodios | 50 o más |
| Costo de calibración | puntos | Curva de aprendizaje, 5 a 60 | 30 o menos |
| Latencia p50 / p95 | ms | Fin de exposición a centroides | Reportar / < 2000 |
| Energía | Wh/sesión | Integración INA219 | Reportar |
| Costo | USD/1000 inf | Amortizado + marginal | Reportar |
: Métricas primarias y cómo se obtiene cada una, con el objetivo que haría publicable el resultado.

## D. Línea base comercial

Se mide una montura GoTo comercial de la clase de 500–800 USD sobre los mismos objetivos bajo el mismo cielo, usando su propia rutina de alineación y su catálogo interno. De ahí salen dos cosas. Fija la exactitud que un consumidor ya espera, que es el contexto para juzgar si el error del instrumento propuesto es aceptable y no solo medible. Y suministra una referencia de energía y costo, porque esa montura resuelve el mismo problema sin un computador de propósito general detrás; una arquitectura que consume un orden de magnitud más de potencia para apuntar igual debería admitirlo.

La comparación corta en ambos sentidos. Injusta, en que los algoritmos de la montura comercial son propietarios y llevan décadas de ajuste. Justa, en que los dos instrumentos trabajan los mismos objetivos bajo el mismo cielo y se puntúan con una misma resolución de verificación.

## E. Restricción de disponibilidad de hardware

**Restricción de disponibilidad de hardware.** Parte de la condición E2 descansa en hardware externo al instrumento. El Hailo-8L no acepta más que un binario en Hailo Executable Format (HEF), y solo el Hailo Dataflow Compiler produce uno. Ese compilador se distribuye para Linux x86_64 sin compilación para arm64, lo que resuelve la división del trabajo: el Raspberry Pi 5 ejecuta la inferencia y nunca puede compilar. Ambas variantes de backbone necesitan por lo tanto acceso a x86 una vez, antes de la campaña, un costo único por modelo que está en la ruta crítica hacia E2 y no uno por episodio. Lo cubriremos con [una VM x86 / un servidor remoto / una estación de trabajo dedicada]; cualquiera sirve, ya que el compilador pide CPU y memoria y no tiene uso para una GPU. Nada de la restricción debilita la comparación, aunque sí acota lo que se puede afirmar si queda sin resolver. Con un equipo x86, los tres sustratos se miden como está diseñado. Sin él, E1 y E3 quedan como se midieron y E2 se reporta como **no medido**, con la restricción explicada, nunca como una cifra extrapolada de un modelo de latencia. Una latencia modelada para un acelerador que nunca se compiló describe un compilador, no este instrumento.

# V. Cronograma

Seis meses, con un hito cada mes (Tabla 5). El calendario supone un investigador que puede llegar a un sitio oscuro al menos dos veces al mes, y reserva una contingencia de veinte por ciento por clima en los meses tres y cuatro.

| Mes | Hito | Entregable |
|---|---|---|
| 1 | Ensamblaje mecánico, caracterización de la holgura de la caja reductora con el AS5600, sintonía del accionamiento, puesta en marcha de la cámara | Montura operativa; coeficientes de holgura, periódico y flexión |
| 2 | Conjunto de datos v1 (sintético más 500 cuadros reales); entrenamiento del backbone; solver geométrico de línea base | Puntos de control entrenados; benchmark del solver de línea base |
| 3 | Cuantización INT8, estudio del conjunto de calibración, integración E1 CPU, corrección aprendida ajustada con 30 puntos | Apuntado de extremo a extremo solo con CPU a la exactitud objetivo |
| 4 | Compilación del HEF de Hailo, auditoría de cobertura de operadores, integración E2; función en la nube para E3 | Tres sustratos ejecutables; informe de respaldo en CPU |
| 5 | Campaña experimental completa: 270 episodios, 540 lecturas pareadas, más el subestudio de controladores; registro de potencia y costo | Conjunto de datos completo; registros crudos |
| 6 | Análisis, publicación del conjunto de datos, preparación y envío del manuscrito | Conjunto de datos público; dos manuscritos enviados |
: Cronograma de seis meses para un solo investigador; los meses tres y cuatro llevan el margen por clima.

El mes uno sostiene ahora la ruta crítica, y es un riesgo distinto del que cargaba el diseño anterior. La caja reductora es la incógnita: si su holgura medida queda muy por encima de los 15 arcmin declarados, ningún modelo recupera diez arcminutos de apuntado y el respaldo es una caja con especificación más ajustada, a un precio que hay que argumentar en el artículo en lugar de esconder. Esa medición es lo primero que produce la campaña, no lo último.

El mes tres sostiene el segundo riesgo. Si la cuantización empuja el apuntado más allá del objetivo, el respaldo mantiene la primera y la última capa en FP16 y ejecuta el resto en precisión mixta. Cualquier desviación así se documenta en lugar de ser silenciosa, y aparece junto a los resultados INT8.

# VI. Resultados esperados

El estudio rinde tres contribuciones y dos manuscritos.

Esa primera contribución, la **arquitectura de referencia**, es una especificación lo bastante cerrada para actuar sobre ella: la lista de partes, el cableado, un manifiesto de software fijado, el firmware del controlador, el montaje de los encoders y el procedimiento de calibración. Su valor está en la reconstruibilidad, que es el estándar que los artículos de instrumentación deberían cumplir y a menudo no cumplen.

La **corrección aprendida** es el núcleo científico. Nuestra expectativa es que un modelo pequeño sobre cinco entradas, ajustado con treinta puntos, elimine la mayor parte de una holgura de quince arcminutos y deje la montura dentro de diez arcminutos; y que la curva de aprendizaje sature bastante antes de sesenta puntos, que es el resultado sobre el que un aficionado puede actuar. Un resultado negativo aquí sería igual de útil: si treinta puntos no alcanzan, el número que sí alcanza le dice a la comunidad lo que de verdad cuesta calibrar una montura de bajo costo.

El **resultado comparativo** es el segundo eje. Nuestra expectativa es un recorte grande de latencia y una ganancia pequeña de exactitud por parte del acelerador; una inferencia en la nube que lo iguala en latencia por un enlace doméstico pero pierde esa contienda en el campo; y una nube que resulta más barata por mil inferencias con utilización de aficionado mientras el acelerador toma el relevo con utilización de observatorio. La utilización de cruce es el número que nos parece más útil para la comunidad, ya que convierte un argumento arquitectónico en una decisión de compra.

El **conjunto de datos** reúne cuadros de cielo nocturno con soluciones astrométricas independientes, el conjunto de entrenamiento sintético cuya verdad de referencia es exacta, y los registros crudos de cada episodio. Se publica con un identificador persistente y una licencia permisiva, y su propósito es que un solver posterior se evalúe contra estos números sin reconstruir nada.

De aquí saldrán dos manuscritos. Uno va a *IEEE Transactions on Instrumentation and Measurement* y lleva el instrumento, el modelo de error, la corrección aprendida y los resultados de apuntado, vendido como contribución de medición. El otro, dirigido a *IEEE Internet of Things Journal*, cubre la comparación de los tres sustratos con su modelo de energía y costo y el comportamiento en modo degradado, planteado como un estudio de asignación borde-nube para una carga científica. Separarlos es intencional. Nada del resultado de instrumentación necesita la comparación con la nube, y la comparación con la nube se lee mejor para el público de IoT por sí sola que enterrada en medio de un artículo de instrumento.

Todavía no existen datos de hardware, así que la canalización está fija y se ejercita con antelación. La prueba pareada y el ANOVA de dos vías en `experiments/analyze_v3.py` corren contra el conjunto sintético v3, con el nivel Hailo-8L fuera del modelo confirmatorio porque no se midió nada para él. Lo que sigue es esa corrida en seco. Muestra el código encontrando los efectos que se sembraron, y no dice absolutamente nada sobre el instrumento.

![Corrida en seco del análisis preregistrado sobre datos sintéticos v3. El panel (d) es la comparación pareada de lazo abierto contra lazo cerrado de la que se leen H1 y H2; el nivel Hailo-8L falta porque nunca se midió. La figura valida la canalización estadística y no dice nada sobre el instrumento.](../figures/anova_results_v3.pdf){width=100%}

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
