# Aliento

Instrumento electroacústico para cristales de Tania Candiani.

[**Descargar 0.3.1 para Raspberry Pi**](https://github.com/Lessnullvoid/aliento/releases/download/v0.3.1/Aliento-Raspberry-Pi.zip) · [Instalación y arranque](INSTALACION.md) · [SuperCollider](supercollider/Aliento.scd) · [ESP32](esp32/README.md)

Cada conjunto funciona con una Raspberry Pi. SuperCollider organiza el movimiento de los motores y procesa el audio de los cristales. El patrón determina cuándo se mueve cada motor. La vibración que recoge el micrófono de contacto determina cómo suena la voz.

| Conjunto | Entradas de línea | Motores y ESP32 | Salida a bocinas amplificadas |
|---|---|---|---|
| Octeto | 1 a 8 | 8 | Estéreo, 1 izquierda y 2 derecha |
| Dúo 1 | 1 y 2 | 2 | Mono, salida 1 |
| Dúo 2 | 1 y 2 | 2 | Mono, salida 1 |

## Recorrido de la señal

![Control de un motor desde la Raspberry Pi por OSC y confirmación de la placa](mapas/control.svg)

Cada fila del [secuenciador](supercollider/aire/euclides.scd) distribuye pulsos o barridos en 16 pasos. El [emisor OSC](supercollider/aire/red.scd) dirige cada evento al ESP32 de esa fila. El [receptor](esp32/main.py) controla un motor mediante el ULN2003. La respuesta OSC confirma que la placa está en línea. El giro se verifica en el motor.

![Captura por contacto o archivo, procesamiento en SuperCollider y salida a bocinas](mapas/audio.svg)

En **Line In**, el canal 1 alimenta la voz 1 y así sucesivamente. Las voces se suman cuando coinciden las excitaciones. En **Archivo**, cada ataque detectado en un MP3 o WAV local pasa a la siguiente voz. Las voces siguen la señal de entrada y conservan sus colas al iniciar, cambiar o detener el patrón. La mezcla de salida se dirige a las bocinas.

## Arranque

1. Seguir la [guía de instalación de Raspberry Pi](INSTALACION.md). Desde la carpeta descomprimida, ejecutar `sh Aliento.sh` en la sesión gráfica. El programa abre con audio, patrón y OSC detenidos.
2. En **Sistema**, seleccionar **Octeto** o **Dúo**. Para dos cristales, elegir **Dúo 1** o **Dúo 2**. Pulsar **Aplicar y guardar**.
3. En **Line In**, seleccionar la interfaz y pulsar **Iniciar audio**. Verificar cada micrófono por separado. Para escuchar una grabación, detener el audio y seleccionar **Archivo**.
4. En **Red ESP32**, introducir las direcciones de las placas del conjunto y pulsar **Guardar red**. Con el patrón detenido, activar OSC y comprobar las confirmaciones. En **Motores**, habilitar las filas necesarias y pulsar **Iniciar patrón**.
5. **Parar patrón** conserva la escucha. **Detener todo** detiene el patrón, desactiva OSC y cierra el servidor de audio.

![Perfil de dos cristales y salida mono](docs/capturas/sistema.png)

## Código en uso

| Función | Archivo |
|---|---|
| Arranque en Raspberry Pi | [Aliento.sh](Aliento.sh) → [escucha.scd](supercollider/escucha.scd) |
| Interfaz, perfiles y transporte | [Aliento.scd](supercollider/Aliento.scd) |
| Análisis, doce timbres y mezcla | [espectro.scd](supercollider/aire/espectro.scd) |
| Lectura de MP3 y WAV | [archivo.scd](supercollider/aire/archivo.scd) |
| Distribución de eventos y comunicación | [euclides.scd](supercollider/aire/euclides.scd) · [red.scd](supercollider/aire/red.scd) |
| Configuración de cada placa | [red.ejemplo.py](esp32/red.ejemplo.py) → `red.py` en el ESP32 |
| Control de fases y duración | [main.py](esp32/main.py) · [motores.py](esp32/motores.py) |

Para ejecutar desde el editor de SuperCollider, abrir [Aliento.scd](supercollider/Aliento.scd) y evaluar el bloque completo. Conservar la carpeta `aire` en su ubicación. El [manual técnico](supercollider/aire/README.md) describe la ruta de señal, los parámetros y el almacenamiento de los perfiles.

En macOS, abrir [Aliento.command](Aliento.command) con SuperCollider instalado en Aplicaciones. La [compilación del lanzador](macos/README.md) permite generar la aplicación con el código de esta versión.

## Interfaz

![Entradas de línea del octeto](docs/capturas/line-in.png)

![Ocho voces con controles independientes](docs/capturas/voces.png)

![Dos voces sumadas en mono](docs/capturas/duo.png)

## Ambiente

![Controles de frecuencia, espacio y dinámica](docs/capturas/ambiente.png)

El ajuste inicial usa una referencia común de 220 Hz. Las once bandas de análisis conservan las frecuencias del cristal. La síntesis asigna sus envolventes a una escala pentatónica mayor y conserva una parte de los modos originales. El ataque se suaviza y los parciales superiores se apagan antes que el cuerpo de cada voz.

| Sección | Control | Inicial | Función |
|---|---|---:|---|
| Frecuencia | Referencia | 220 Hz | Desplaza las alturas de la síntesis sin alterar el análisis de la entrada. |
| Frecuencia | Corte inferior | 65 Hz | Atenúa la acumulación de graves. |
| Frecuencia | Corte superior | 3600 Hz | Reduce el brillo de los ataques. |
| Espacio | Delay | 11 % | Nivel de dos ecos filtrados sobre la síntesis. A 0 % se anulan. |
| Espacio | Tiempo | 420 ms | Tiempo del primer eco. El segundo llega a 735 ms con este ajuste. |
| Espacio | Reverberación | 24 % | Mezcla de sala sobre las voces. |
| Dinámica | Umbral | −20 dBFS | Nivel de inicio del compresor 3:1. Es independiente del detector de ataques de Archivo. |
| Dinámica | Recuperación | 1100 ms | Tiempo de recuperación del detector tras un pico. |
| Dinámica | Limitador | −12 dBFS | Techo de pico de muestra para la salida final. |

**Guardar ambiente** conserva los nueve controles por conjunto. **Restablecer** permite escuchar los valores iniciales antes de guardarlos. Los archivos de voces existentes conservan la afinación anterior. Para escuchar la nueva afinación en ese caso, pulsar **Restablecer voces** en **Voces espectrales**. **Guardar voces** reemplaza los ajustes de voz de ese conjunto.

Para revisar un pasaje intenso, comenzar con **Síntesis** al 88 %. Si el sonido resulta estridente, bajar **Corte superior** hacia 2800 Hz. Si las repeticiones se acumulan, reducir **Delay** a 6 %. Para reducir los cambios de nivel, bajar el **Umbral** de dinámica a −23 dBFS. Ajustar un control por vez y comparar el mismo pasaje.

## Timbres por cristal

Todas las voces analizan las mismas once bandas del micrófono. Cada timbre convierte la energía de las bandas en sonido con un proceso diferente. La asignación inicial cubre los doce cristales de la instalación.

| Conjunto y entrada | Timbre | Proceso | Rasgo de escucha |
|---|---|---|---|
| Octeto 1 | Cuerpo | Suma de senoidales y suboctava | Centro grave, ataque redondo |
| Octeto 2 | Campana | Resonadores excitados por el ataque y parciales cercanos a la serie armónica | Golpe metálico con decaimientos separados |
| Octeto 3 | Bordón | Una fundamental senoidal a la mitad de la referencia y dos armónicos exactos | Grave estable de entrada lenta |
| Octeto 4 | Soplo | Parciales senoidales con apertura lenta del segundo y tercer armónicos | Respiración tonal, sin ruido añadido |
| Octeto 5 | Gota | Modulación de fase senoidal con índice decreciente | Ataque agudo y breve caída de tono |
| Octeto 6 | Batido | Osciladores separados un 0.13 % | Pulsación por interferencia |
| Octeto 7 | Coro | Acorde y retardos modulados | Varias alturas que crecen y se desplazan |
| Octeto 8 | Prisma | Desplazamiento de frecuencia y acentos entre bandas | Brillo en movimiento |
| Dúo 1, entrada 1 | Madera | Cuerdas pulsadas con realimentación filtrada | Golpe corto y hueco |
| Dúo 1, entrada 2 | Arco | Saturación suave, vibrato y ruido de fricción | Entrada gradual y sonido sostenido |
| Dúo 2, entrada 1 | Fuelle | Ondas de sierra con filtro resonante periódico | Apertura y cierre del espectro |
| Dúo 2, entrada 2 | Celesta | Parciales agudos y dos líneas de eco | Destellos con repeticiones espaciadas |

Para comparar, ajustar **Síntesis** al 100 %, igualar la afinación y cambiar **Timbre** en una misma fila. El número de la fila silencia la voz. **Guardar voces** conserva timbre, semitonos, cents, panorama y nivel por conjunto. El silencio es temporal. **Restablecer voces** recupera los valores iniciales en pantalla. Para conservarlos al reiniciar, pulsar **Guardar voces**.

## Motores y red

![Patrón de motores de 16 pasos](docs/capturas/motores.png)

En **Motores**, pulsar **Iniciar patrón**. El modo **Evolución** modifica automáticamente el giro, la densidad y la pausa de cada ciclo de 16 pasos. **Fijo** repite la variación actual. **Nuevo patrón** avanza una variación sin perder los ajustes de las filas.

El octeto alterna frases con un máximo de dos, tres o cuatro motores simultáneos. Cada dúo utiliza hasta dos. Los barridos en curso cuentan para ese límite. Las últimas dos, tres o cuatro columnas grises indican una pausa de los motores. A 48 BPM equivalen a 2.5, 3.75 o 5 segundos. Durante la pausa, las entradas siguen abiertas y las resonancias, el delay y la reverberación decaen de forma natural. Pueden coincidir más de cuatro colas de síntesis en el octeto.

**Pulsos** y **Giro** definen el patrón de base. El punto indica un pulso, la barra un barrido y la línea fina la continuación de un movimiento. **Dur. ms** indica la duración solicitada. El [generador](supercollider/aire/README.md#canales-euclidianos) la acorta cuando invade la pausa. El botón numerado detiene el motor. Para silenciar la síntesis, usar el número de la fila en **Voces espectrales**. El tempo y los demás ajustes se aplican al siguiente ciclo durante la reproducción.

![Tabla de direcciones por motor](docs/capturas/red.png)

Las IP de la captura son ilustrativas. Cada dúo utiliza sus propias placas y vuelve a numerar los canales desde 1. Dejar vacía la IP de cualquier posición sin motor. El [manual de ESP32](esp32/README.md) describe las conexiones y mensajes. La [guía de instalación](INSTALACION.md) incluye la secuencia de encendido, paro y diagnóstico.
