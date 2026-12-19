# Aliento

Instrumento electroacústico para cristales de Tania Candiani.

[**Descargar para macOS**](https://github.com/Lessnullvoid/aliento/releases/download/v0.1.0/Aliento-macOS.zip) · [Código de SuperCollider](supercollider/Aliento.scd) · [Manual técnico](supercollider/aire/README.md)

El motor excita el cristal. Un micrófono de contacto recoge la vibración y la envía a la interfaz de audio a través de un previo de alta impedancia. SuperCollider analiza la señal, prolonga sus resonancias por síntesis aditiva y mezcla hasta ocho voces en estéreo.

![Voces espectrales durante la reproducción de la muestra de prueba](docs/capturas/voces.png)

## Puesta en marcha

Instalar [SuperCollider](https://supercollider.github.io/downloads/). La versión de prueba utiliza SuperCollider 3.14.1 en Apple Silicon. El lanzador incluye la arquitectura Intel, pendiente de prueba en ese equipo. El audio y el envío OSC arrancan detenidos.

| Entorno | Procedimiento |
|---|---|
| macOS 12 o posterior | Descomprimir el paquete y abrir **Aliento.app** con doble clic. SuperCollider.app debe estar en Aplicaciones. La aplicación tiene firma local sin notarización de Apple. Si macOS bloquea la apertura, usar el editor de SuperCollider. |
| SuperCollider IDE | En la carpeta del paquete o del repositorio, abrir [supercollider/Aliento.scd](supercollider/Aliento.scd), seleccionar el bloque completo y evaluarlo con **Mayús + Enter**. Conservar la carpeta `aire` junto al archivo. |
| Terminal | Desde la raíz, ejecutar `sclang -D supercollider/escucha.scd`. En macOS también se puede abrir [Aliento.command](Aliento.command). |

### Primera escucha con el archivo de prueba

1. Seleccionar **Archivo** y pulsar **Abrir MP3 o WAV**.
2. Cargar [octeto.mp3](supercollider/octeto.mp3), una muestra sintética incluida en el paquete. Seleccionar la salida estéreo.
3. Pulsar **Iniciar audio**. Cada ataque detectado pasa a la siguiente voz. Después de la octava, la secuencia vuelve a la primera. Las colas se superponen.
4. Ajustar **Síntesis** al 0 % para escuchar el archivo original y al 100 % para aislar la síntesis. **Cola** modifica el decaimiento y **Respiración** regula el ciclo de amplitud.

La barra naranja bajo el gráfico permite cambiar la posición de escucha. En la tabla, el punto rojo marca la voz que recibe el ataque y las barras naranjas muestran las colas activas. La reproducción se repite en bucle.

El umbral inicial es de −38 dB. Si el ruido de fondo activa voces, subir el umbral. Si se pierden ataques débiles, bajarlo. El detector trabaja sobre la mezcla del archivo y puede agrupar ataques simultáneos.

## Entradas de línea y salida estéreo

![Selección de ocho entradas consecutivas y salida estéreo](docs/capturas/line-in.png)

Detener el audio antes de cambiar de fuente o dispositivo. En **Line In**, seleccionar la tarjeta y el número de entradas consecutivas a partir de la primera. La entrada 1 controla la voz 1 y así sucesivamente hasta la 8. Si se activan cuatro cristales al mismo tiempo, se suman cuatro sintetizadores. La salida física se mantiene en dos canales.

Cada voz tiene once bandas de análisis, envolventes independientes y controles de timbre, transposición, ajuste fino, panorama y nivel. La afinación modifica los osciladores y conserva las frecuencias de análisis. El [manual técnico](supercollider/aire/README.md) detalla las bandas y los parámetros.

## Control de motores

![Secuencia euclidiana de ocho motores en simulación local](docs/capturas/motores.png)

En **Motores / 8**, cada fila distribuye los eventos sobre 16 pasos. **Pulsos** fija la cantidad y **Giro** desplaza el patrón. Un punto naranja representa un pulso de velocidad fija. Una barra roja indica un barrido entre las velocidades de inicio y fin. Cada evento tiene una duración en milisegundos.

**Iniciar patrón** permite revisar la secuencia en simulación. Para activar los motores se requiere el [receptor ESP32](esp32/README.md), una dirección IP válida y confirmación por OSC. El patrón controla el movimiento. La síntesis responde al audio captado. **Parar patrón** conserva la escucha y **Detener todo** apaga ambos procesos.

## Comprobación de señal

| Síntoma | Comprobación |
|---|---|
| El medidor IN no registra señal | Revisar la fuente, el dispositivo, la ganancia del previo y el canal de entrada. En macOS, comprobar el permiso de entrada de audio. |
| Hay señal en IN y no se escucha la síntesis | Revisar el umbral en modo Archivo. Comprobar el nivel y el botón numerado de cada voz. Subir Síntesis y revisar L y R antes de aumentar el volumen de las bocinas. |
| El ESP32 no confirma | Revisar la red local, la IP, el puerto y la habilitación de GPIO 32. La respuesta OSC confirma la comunicación. El giro se verifica en banco. |

## Código y verificación

| Archivo | Función |
|---|---|
| [Aliento.scd](supercollider/Aliento.scd) | Ventana, controles, transporte y comunicación OSC |
| [espectro.scd](supercollider/aire/espectro.scd) | Análisis de bandas, síntesis por voz y mezcla estéreo |
| [archivo.scd](supercollider/aire/archivo.scd) | Conversión de MP3 y WAV con afconvert en macOS o FFmpeg en otros sistemas |
| [euclides.scd](supercollider/aire/euclides.scd) | Distribución de pulsos y rotación |
| [escucha.scd](supercollider/escucha.scd) | Inicio desde el lanzador o la terminal |
| [macos](macos/README.md) | Código y compilación del lanzador |
| [pruebas](pruebas/) | Comprobaciones de polifonía, ruteo, temporización y mensajes |

Las pruebas de software cubren la asignación de nueve ataques sucesivos, el aislamiento de cada entrada, la suma simultánea de una a ocho voces y la secuencia de motores simulada. La respuesta de los cristales, los niveles de entrada y el movimiento de los motores requieren validación en banco.

El [plan anterior con Pico RP2040 y DMX](docs/instalacion-pico.md) conserva los mapas y las conexiones del octeto y los dos dúos. Esa configuración se ejecuta por separado.
