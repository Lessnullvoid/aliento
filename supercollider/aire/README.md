# Aliento · Interfaz de escucha

**Motor → vidrio → micrófono de contacto → previo Hi-Z → Line In → SuperCollider → salida mono o estéreo.**

La secuencia euclidiana controla el movimiento. La voz aditiva se genera a partir del audio captado. Si el cristal deja de vibrar, la voz se extingue según el tiempo de cola. No hay un envío de audio a los motores en esta versión.

[Inicio](../../README.md) · [Instalación en Raspberry Pi](../../INSTALACION.md) · [Control de motores](../../esp32/README.md)

## Arranque

Abrir [Aliento.scd](../Aliento.scd) en SuperCollider y evaluar el bloque completo. En Raspberry Pi, ejecutar [Aliento.sh](../../Aliento.sh) desde el escritorio. La ventana inicia en Line In con audio y OSC detenidos. La aplicación utiliza un servidor independiente.

| Fuente | Operación |
|---|---|
| Line In | Seleccionar la tarjeta y el número de entradas consecutivas desde el canal 1. Seleccionar el dispositivo de salida y pulsar **Iniciar audio**. La selección Sistema usa los dispositivos predeterminados. Con JACK, revisar el ruteo externo. |
| Archivo | Abrir un MP3 o WAV y pulsar **Iniciar audio**. La barra naranja permite cambiar la posición. La reproducción es cíclica. |
| Cambio de fuente | Pulsar **Parar audio** antes de cambiar de tarjeta, archivo o número de entradas. El patrón tiene un transporte independiente. **Detener todo** apaga los dos. |

En macOS, el conversor del sistema `afconvert` decodifica los archivos. En otros sistemas se requiere `ffmpeg` disponible en el PATH. La conversión genera un WAV temporal estéreo de 48 kHz en coma flotante. El archivo completo se carga en memoria, unos 23 MB por minuto. La ruta de la grabación original permanece en el equipo.

```bash
sclang -D supercollider/escucha.scd "/ruta/registro.mp3" 8.4
```

El primer argumento indica la ruta de un archivo propio. El segundo argumento fija el punto de inicio en segundos. La reproducción automática se activa al indicar un archivo. El tercer argumento opcional `pausa` deja la grabación cargada en la posición indicada.

## Sistema

**Octeto** asigna ocho entradas y dos salidas físicas. **Dúo** asigna dos entradas y una salida física. En el menú inferior seleccionar Dúo 1 o Dúo 2 según la instalación. El equipo conserva su propia tabla de red. Con el audio, el patrón y OSC detenidos, pulsar **Aplicar y guardar**. Se guarda el perfil (8, 2 o 2b) en `Platform.userAppSupportDir +/+ "aliento-sistema.txt"`. Si se define `ALIENTO_RED`, se utiliza esa ruta con el sufijo `.perfil`.

El perfil define cuántas voces se usan en Archivo, cuántas entradas se ofrecen en Line In y qué filas reciben OSC. El dúo conserva las direcciones guardadas de las filas 3 a 8 sin abrir sesiones con ellas. La salida mono suma las voces antes de la reverberación, promedia los canales de escucha directa y aplica el limitador al canal 1. El control de panorama sólo interviene en el octeto.

## Voces espectrales

![Medidores de actividad por voz](../../docs/capturas/voces.png)

En **Line In** la correspondencia es fija. La entrada 1 alimenta la voz 1 y así sucesivamente hasta la 2 o la 8 según el perfil. El selector habilita desde la primera entrada hasta el número indicado. Sin secuencia, el octeto admite ocho voces a la vez. Al iniciar el patrón, el generador abre hasta cuatro rutas de audio en el octeto y dos en el dúo.

En **Archivo**, la escucha directa conserva el estéreo en el octeto y promedia ambos canales en el dúo. Para la síntesis, una mezcla mono se distribuye por ataques. El detector compara la envolvente rápida con el nivel reciente y con el umbral ajustable en dB. Con el patrón detenido, cada ataque detectado avanza una posición entre todas las voces del perfil. Con el patrón en marcha, el detector reparte los ataques entre las voces abiertas. El cambio de paso por sí solo no genera un ataque. La voz anterior conserva su decaimiento. Si una voz todavía está sonando al recibir otro ataque, la excitación se suma a su estado actual.

El detector comienza en −38 dB y tiene un intervalo mínimo de 240 ms entre activaciones. Subir el umbral para omitir ruidos suaves. Bajarlo para captar ataques débiles. Una mezcla estéreo no permite identificar de forma inequívoca dos cristales que atacan al mismo tiempo. Para conservar esa separación se requieren entradas independientes.

| Control por voz | Función |
|---|---|
| Número | Activa o silencia la síntesis de la fila. La señal directa se conserva. Para escuchar sólo las voces, ajustar **Síntesis** al 100 %. |
| Timbre | Elige uno de [doce procesos de síntesis](../../README.md#timbres-por-cristal). El cambio se realiza con un cruce de 55 ms. |
| Semitonos | Transposición entre −24 y +24 semitonos. |
| Cents | Ajuste fino de −50 a +50 centésimas de semitono. |
| Pan L/R | Posición de la voz entre izquierda (−100), centro (0) y derecha (+100). |
| Nivel | Ganancia individual entre 0 y 100 %. |
| Actividad | Nivel de la voz antes de la reverberación. En archivo, el punto rojo señala la voz que recibe la excitación. |

Las frecuencias de análisis permanecen fijas. Cada oscilador de la voz se multiplica por `2^((semitonos + cents/100)/12)`. Dos voces con afinación cercana y unos pocos cents de diferencia producen batimientos cuando coinciden sus parciales.

Los valores iniciales son una propuesta de escucha y se pueden modificar durante la reproducción. **Restablecer voces** recupera los ajustes iniciales del perfil. Al cambiar de pestaña, la síntesis y la secuencia de motores continúan funcionando.

**Guardar voces** escribe los cinco parámetros por fila en un archivo separado por conjunto, junto al perfil del equipo. Las extensiones son `.8.voces`, `.2.voces` y `.2b.voces`. El número de entrada se mantiene al cambiar de timbre. La selección de un dúo guardado como `2` carga Dúo 1.

## Procesamiento

El [banco de filtros](espectro.scd) toma como referencia las zonas de 220, 1190, 1980, 2300, 2550, 2750, 3050, 3330, 3900, 4650 y 5300 Hz de una medición de vidrio soplado. Son aproximaciones de una pieza. El pico de 220 Hz se trata como una banda más. La afinación de otras piezas requiere medición.

El nodo `alientoEspectral` analiza cada entrada. Los buses de control 3 a 10 contienen las ocho puertas de voz. Los buses de control 32 a 127 transportan la actividad de las bandas y los niveles por voz. Los buses 128 a 255 transportan afinación, ataque, intensidad, panorama, nivel y las envolventes de caída rápida. Cada fila ejecuta un solo generador, salvo durante el cruce al elegir otro timbre. Las envolventes continúan durante la transición.

Cada sintetizador mide once bandas y conserva sus propias envolventes. La energía reciente atenúa los modos dominantes. Los ciclos de amplitud tienen fases distintas entre voces. La mezcla de sala suma las voces distribuidas en el espacio, aplica reverberación mono o estéreo y limita el nivel de salida. El gráfico superior muestra la actividad de las once bandas sumada entre las voces. Los medidores indican entrada máxima y la salida M o las salidas L y R.

| Control | Función |
|---|---|
| Entrada | Ganancia previa al análisis. Subir gradualmente hasta detectar la vibración por encima del ruido de fondo. |
| Respiración | Periodo central del cambio de amplitud, de 4 a 40 s. |
| Cola | Tiempo de decaimiento de referencia, de 1 a 36 s. Las bandas graves se prolongan más. |
| Síntesis | 0 % para escucha directa, 100 % para la voz aditiva. |
| Salida | Nivel de la mezcla final. Iniciar con las bocinas a nivel bajo y comprobar el retorno acústico. |

## Ambiente

La [tabla de controles](../../README.md#ambiente) describe los valores iniciales. La sección 01 de [espectro.scd](espectro.scd) contiene las relaciones de frecuencia. Cada una de las once bandas se asigna a un grado pentatónico, con razones 1, 9/8, 5/4, 3/2 y 5/3 y extensiones de octava. El control **Referencia** ajusta la raíz de 165 a 330 Hz. Se mantiene una capa de baja amplitud en las frecuencias del vidrio excepto en Bordón y Soplo. Bordón suma la energía de las once bandas para controlar una fundamental y dos armónicos. Con referencia de 220 Hz y afinación neutra genera 110, 220 y 330 Hz. Soplo conserva la distribución de alturas por banda y modula los armónicos con un ciclo de 0.13 Hz y la presión de entrada. Para aislar los timbres del ruido captado por los micrófonos, ajustar **Síntesis** al 100 %. Los timbres pueden generar parciales adicionales y batimientos.

La sección 05 contiene la ruta de audio de salida.

1. Las voces se suman tras el control de nivel individual. El delay aplica dos repeticiones filtradas entre 180 y 2150 Hz, a 1 y 1.75 veces el tiempo indicado. En estéreo, la primera se envía al lado opuesto. La segunda tiene el 36 % de la amplitud de la primera. El cambio de tiempo atenúa brevemente el retorno.
2. La sala recibe la suma y los ecos. **Síntesis** mezcla la sala con la señal directa. A 0 % se escucha la entrada con el filtrado y la dinámica de salida.
3. Los filtros de corte inferior y superior siguen a la mezcla. El compresor comparte la detección de nivel entre canales para conservar la posición estéreo. La anticipación de 6 ms y el limitador de 12 ms de ventana añaden unos 30 ms de retardo de proceso, además del búfer y la interfaz.
4. El limitador actúa al final, entre −24 y −6 dBFS. Controla los picos digitales de muestra. La ganancia del previo y el volumen de las bocinas se ajustan por separado.

En `Aliento.scd`, la sección 04 escribe los nueve ajustes en un archivo con sufijo `.voces.ambiente` para cada conjunto. Guardar aquí no modifica las voces ni la tabla de direcciones. El volumen general, la respiración, la cola y la proporción de síntesis siguen en la barra superior.

## Canales euclidianos

![Secuencia de motores en simulación local](../../docs/capturas/motores.png)

**Iniciar patrón** ejecuta el [generador euclidiano](euclides.scd) con o sin OSC. Cada ciclo tiene 16 pasos de 60 / BPM segundos. Para escuchar la secuencia sin motores, seleccionar **Archivo**, abrir una grabación con ataques separados, iniciar el audio y después el patrón.

| Control | Función |
|---|---|
| Evolución | Avanza una variación por ciclo. Cada fila gira a una velocidad distinta. Cambian la densidad de ataques, el número de plazas y la duración de la pausa. |
| Fijo | Repite la variación actual, incluidas las pausas. |
| Nuevo patrón | Avanza una variación. Con el transporte detenido actualiza la vista de inmediato. En marcha queda en espera hasta el siguiente ciclo. |
| Pulsos y Giro | Solicita de 0 a 16 ataques y desplaza su distribución. La densidad, las plazas disponibles y la duración pueden reducir el número efectivo. Cero pulsos deja la fila fuera. |
| Número de fila | Corta el motor y cierra su voz durante el patrón. Al activar una fila que estaba excluida del plan, se incorpora al siguiente ciclo. |
| Pulso y Barrido | El punto naranja mantiene la velocidad inicial. La barra roja interpola desde Inicio hasta Fin, entre 30 y 280 medios pasos/s. Una línea fina marca un movimiento que continúa. |
| Dur. ms | Solicita entre 40 y 16 000 ms. Se omiten los ataques que coincidan con un movimiento en curso de la misma fila. |

### Distribución y silencios

1. El ciclo reserva al final una pausa de 2, 3, 4 o 3 pasos, en ese orden. Las columnas grises quedan vacías. Los pulsos se distribuyen sobre los pasos restantes.
2. En el octeto, el máximo por frase sigue la serie 4, 3, 2, 3, 4, 4, 3, 2. Cada dúo conserva dos plazas. El número inferior indica las rutas asignadas, incluidas las colas. El medidor de cada voz muestra su nivel real.
3. Los movimientos pendientes conservan su plaza. Ante una coincidencia se atienden primero las filas con menos ataques en el ciclo. Se rota la prioridad en los empates. Las voces recientes conservan su cola si queda espacio.
4. Se reserva un margen de 100 ms al liberar cada motor. El generador acorta la duración que invadiría la pausa y envía un corte a cada ESP32 en cada paso de silencio. Los cambios de tempo, gesto y parámetros se aplican al iniciar el ciclo siguiente.
5. La salida de las voces que ceden su plaza baja antes del nuevo paso. En la pausa se cierra también la mezcla después del limitador, incluidos directo, delay y reverberación. La grabación y el reloj continúan. La resonancia acústica del vidrio puede persistir en el espacio.

El límite se aplica por Raspberry Pi. Los tres equipos tienen relojes independientes. Para mover los motores, asignar un [ESP32](../../esp32/README.md) por fila en **Red ESP32**, pulsar **Activar OSC** y revisar las confirmaciones. **Parar patrón** apaga OSC y restablece la escucha libre.

## Red ESP32

![Configuración de ejemplo de los ocho ESP32](../../docs/capturas/red.png)

El número de motor coincide con `CANAL_DIRECTO` en la placa. Una dirección vacía omite la fila. El puerto se indica en decimal, de 1024 a 65535. Se rechazan los pares IP y puerto repetidos. **Guardar red** escribe las ocho filas en `Platform.userAppSupportDir +/+ "aliento-esp32.tsv"`. La variable de entorno `ALIENTO_RED` permite indicar otra ruta. **Activar OSC** utiliza la tabla visible sin modificar el archivo.

[red.scd](red.scd) envía un latido por destino cada 150 ms y verifica la IP, el puerto y la sesión de cada respuesta. Para enviar un evento, la última confirmación debe tener menos de 450 ms. Se cierra la sesión de la fila tras 1.5 s sin confirmación inicial o 720 ms sin respuesta durante la operación. El receptor corta las bobinas al perder el latido durante 550 ms. La pérdida de un destino no interrumpe los demás. Si se pierden todos, OSC se desactiva y el patrón continúa en simulación.

Para recuperar una placa, detener el patrón, verificar el canal, la IP y el puerto, y activar OSC de nuevo. El estado de conexión no mide el movimiento del eje. Si se activa OSC con el patrón en marcha, cada motor confirmado recibe su siguiente evento.
