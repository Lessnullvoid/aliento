# Aliento · Interfaz de escucha

**Motor → vidrio → micrófono de contacto → previo Hi-Z → Line In → SuperCollider → salida estéreo.**

La secuencia euclidiana controla el movimiento. La voz aditiva se genera a partir del audio captado. Si el cristal deja de vibrar, la voz se extingue según el tiempo de cola. No hay un envío de audio a los motores en esta versión.

[Instrucciones y capturas](../../README.md) · [Descarga para macOS](https://github.com/Lessnullvoid/aliento/releases/download/v0.1.0/Aliento-macOS.zip)

## Arranque

Abrir [Aliento.scd](../Aliento.scd) en SuperCollider y evaluar el bloque completo. En macOS también se puede abrir [Aliento.command](../../Aliento.command). La ventana inicia en Line In con audio y OSC detenidos. La aplicación utiliza un servidor independiente. No requiere ejecutar los archivos A, B y C.

| Fuente | Operación |
|---|---|
| Line In | Seleccionar la tarjeta y el número de entradas consecutivas desde el canal 1. Seleccionar la salida estéreo y pulsar **Iniciar audio**. La selección Sistema usa los dispositivos predeterminados. Con JACK, revisar el ruteo externo. |
| Archivo | Abrir un MP3 o WAV y pulsar **Iniciar audio**. La barra naranja permite cambiar la posición. La reproducción es cíclica. |
| Cambio de fuente | Pulsar **Parar audio** antes de cambiar de tarjeta, archivo o número de entradas. El patrón tiene un transporte independiente. **Detener todo** apaga los dos. |

En macOS, el conversor del sistema `afconvert` decodifica los archivos. En otros sistemas se requiere `ffmpeg` disponible en el PATH. La conversión genera un WAV temporal estéreo de 48 kHz en coma flotante. El archivo completo se carga en memoria, unos 23 MB por minuto. La ruta de la grabación original permanece en el equipo.

```bash
sclang -D supercollider/escucha.scd "/ruta/registro.mp3" 8.4
```

El segundo argumento fija el punto de inicio en segundos. La reproducción automática se activa al indicar un archivo. El tercer argumento opcional `pausa` deja la grabación cargada en la posición indicada.

## Ocho voces espectrales

![Medidores de actividad por voz](../../docs/capturas/voces.png)

En **Line In** la correspondencia es fija. La entrada 1 alimenta la voz 1 y así sucesivamente hasta la 8. El selector habilita desde la primera entrada hasta el número indicado. Con cuatro entradas simultáneas suenan cuatro voces independientes. La suma funciona desde la segunda voz y admite las ocho al mismo tiempo.

En **Archivo**, los canales del MP3 o WAV se conservan en la escucha directa. Para la síntesis, una mezcla mono se distribuye por ataques. El detector compara la envolvente rápida con el nivel reciente y con el umbral ajustable en dB. Cada ataque detectado avanza una posición, de la voz 1 a la 8 y después a la 1. La voz anterior conserva su decaimiento. Si una voz todavía está sonando al recibir otro ataque, la excitación se suma a su estado actual.

El detector comienza en −38 dB y tiene un intervalo mínimo de 240 ms entre activaciones. Subir el umbral para omitir ruidos suaves. Bajarlo para captar ataques débiles. Una mezcla estéreo no permite identificar de forma inequívoca dos cristales que atacan al mismo tiempo. Para conservar esa separación se requieren entradas independientes.

| Control por voz | Función |
|---|---|
| Número | Activa o silencia la síntesis de la fila. La señal directa se conserva. Para escuchar sólo las voces, ajustar **Síntesis** al 100 %. |
| Timbre | Selecciona una combinación de suboctava, cuerpo, octava, resonancia original, segundo oscilador y tiempo de caída. |
| Semitonos | Transposición entre −24 y +24 semitonos. |
| Cents | Ajuste fino de −50 a +50 centésimas de semitono. |
| Pan L/R | Posición de la voz entre izquierda (−100), centro (0) y derecha (+100). |
| Nivel | Ganancia individual entre 0 y 100 %. |
| Actividad | Nivel de la voz antes de la reverberación. En archivo, el punto rojo señala la voz que recibe la excitación. |

Las frecuencias de análisis permanecen fijas. Cada oscilador de la voz se multiplica por `2^((semitonos + cents/100)/12)`. Dos voces con afinación cercana y unos pocos cents de diferencia producen batimientos cuando coinciden sus parciales.

Los valores iniciales son una propuesta de escucha y se pueden modificar durante la reproducción. **Restablecer voces** recupera los ocho ajustes iniciales. Al cambiar de pestaña, la síntesis y la secuencia de motores continúan funcionando.

## Procesamiento

El [banco de filtros](espectro.scd) toma como referencia las zonas de 220, 1190, 1980, 2300, 2550, 2750, 3050, 3330, 3900, 4650 y 5300 Hz de la prueba de vidrio soplado. Son aproximaciones de una pieza. El pico de 220 Hz se trata como una banda más. La afinación de otras piezas requiere medición.

Cada sintetizador mide once bandas y conserva sus propias envolventes. La energía reciente atenúa los modos dominantes. Los ciclos de amplitud tienen fases distintas entre voces. La mezcla de sala suma las voces distribuidas en el espacio, aplica reverberación estéreo y limita el nivel de salida. El gráfico superior muestra la actividad de las once bandas sumada entre las voces. Los medidores indican entrada máxima y salidas L y R.

| Control | Función |
|---|---|
| Entrada | Ganancia previa al análisis. Subir gradualmente hasta detectar la vibración por encima del ruido de fondo. |
| Respiración | Periodo central del cambio de amplitud, de 4 a 40 s. |
| Cola | Tiempo de decaimiento de referencia, de 1 a 36 s. Las bandas graves se prolongan más. |
| Síntesis | 0 % para escucha directa, 100 % para la voz aditiva. |
| Salida | Nivel de la mezcla estéreo. Iniciar con las bocinas a nivel bajo y comprobar el retorno acústico. |

## Ocho canales euclidianos

![Secuencia de motores en simulación local](../../docs/capturas/motores.png)

La pestaña **Motores / 8** contiene el patrón de movimiento. El ciclo tiene 16 pasos. Cada paso dura 60 / BPM segundos. **Pulsos** distribuye de 0 a 16 eventos y **Giro** desplaza el patrón hacia la derecha. El botón numerado habilita o silencia la fila. Los campos se editan con teclado y Enter o con la rueda del ratón.

- **Pulso** · Velocidad fija en pasos/s durante el tiempo indicado en ms. Se representa con un punto naranja.
- **Barrido** · Interpolación lineal de la velocidad de inicio a la final, entre 30 y 280 pasos/s. Se representa con una barra roja. El barrido puede subir o bajar.
- **Duración** · Entre 40 y 16 000 ms. Un nuevo evento de la misma fila sustituye al anterior. Para recorrer el barrido completo de 16 s, usar un pulso en 16 pasos a 48 BPM, inicio 30 y fin 280.

**Iniciar patrón** permite revisar la secuencia sin conexión. Para el control físico, configurar el [ESP32](../../esp32/README.md), indicar su dirección IP y puerto, y pulsar **Activar OSC**. La transmisión de eventos requiere respuesta del ESP32. **Parar patrón** desactiva OSC y conserva la escucha.

## Pruebas

La prueba de polifonía se ejecuta con `python3 pruebas/polifonia.py`. Genera nueve golpes en un WAV de prueba y comprueba la asignación circular, el decaimiento simultáneo, el aislamiento de cada entrada y la suma de una a ocho voces. Las salidas adicionales del render de diagnóstico registran medidores internos. La aplicación sólo abre dos salidas físicas.

Desde la raíz, ejecutar `python -m unittest discover -s pruebas` con las dependencias de [requirements.txt](../../requirements.txt). La prueba de síntesis requiere SuperCollider y el conversor de audio del sistema. La carpeta de trabajo debe existir y tener una ruta absoluta.

```bash
carpeta="$(mktemp -d)"
sclang -D pruebas/aire.scd "/ruta/registro.wav" "$carpeta"
scsynth -i 0 -o 2 -m 65536 -N "$carpeta/archivo.osc" _ "$carpeta/mezcla.wav" 48000 WAV float
```

La prueba genera una partitura para archivo y otras para una, dos y ocho entradas. El archivo temporal de audio indicado en `temporal.txt` debe conservarse hasta terminar el render. El procedimiento verifica la síntesis fuera de tiempo real. La interfaz física, el movimiento de los motores y la ganancia de cada piezo requieren pruebas en banco.
