# Aliento · Instalación en Raspberry Pi

[Mapas y controles](README.md) · [Interfaz de SuperCollider](supercollider/Aliento.scd) · [Montaje de cada ESP32](esp32/README.md)

## Funcionamiento

La versión 0.3.1 se ejecuta en el escritorio de Raspberry Pi OS. El ZIP contiene el programa, los módulos de síntesis, el firmware de las placas y la documentación. Requiere instalar las dependencias del sistema y configurar la interfaz de audio. El arranque es manual. Cada conjunto funciona por separado.

![Control de un motor](mapas/control.svg)

El secuenciador distribuye eventos en 16 pasos. Cada placa recibe por Wi-Fi el número de canal, la velocidad de inicio y fin y la duración del movimiento. El ESP32 genera la secuencia de fases para el motor. El contacto con el cristal produce la excitación física.

![Captura y salida de audio](mapas/audio.svg)

Un micrófono de contacto y un previo de alta impedancia por cristal entregan señal de línea a la interfaz. SuperCollider mide once bandas por canal y prolonga las resonancias. Las voces se suman, pasan por el delay y la reverberación y se mezclan con la señal directa. Los filtros, el compresor y el limitador actúan sobre la salida final. El programa permite escuchar audio con los motores detenidos y revisar el patrón con OSC desactivado.

## 1. Preparar cada equipo

| Equipo | Perfil | Entradas de audio | Salidas físicas | ESP32 |
|---|---|---|---|---|
| Raspberry Pi del octeto | Octeto | 1–8 | L por 1 y R por 2 | Canales 1–8 |
| Raspberry Pi del primer par | Dúo 1 | 1–2 | Mono por 1 | Canales 1 y 2 |
| Raspberry Pi del segundo par | Dúo 2 | 1–2 | Mono por 1 | Canales 1 y 2 |

Usar la misma versión del programa en los tres equipos. Conectar la interfaz USB y las bocinas amplificadas del conjunto. Mantener el nivel de salida bajo durante la configuración. Conectar cada ESP32 a la misma red local que su Raspberry Pi y reservar su dirección IP en el router.

## 2. Instalar el programa

Configuración prevista para Raspberry Pi OS de 64 bits con escritorio y paquetes de Debian Trixie. Desde una terminal del escritorio, instalar el intérprete de SuperCollider, el servidor de audio, JACK, el panel de conexiones y el conversor de archivos.

```sh
sudo apt update
sudo apt install supercollider-language supercollider-server jackd2 qjackctl ffmpeg unzip
```

En la carpeta que contiene `Aliento-Raspberry-Pi.zip`, ejecutar los siguientes comandos. El directorio de destino debe estar libre para evitar mezclar versiones.

```sh
unzip Aliento-Raspberry-Pi.zip -d "$HOME/Aliento-0.3.1"
cd "$HOME/Aliento-0.3.1/Aliento"
```

La carpeta `supercollider/aire` contiene los módulos de audio y de control. La carpeta `esp32` contiene archivos para las placas. La Raspberry Pi ejecuta [Aliento.sh](Aliento.sh), que inicia [escucha.scd](supercollider/escucha.scd) y abre [Aliento.scd](supercollider/Aliento.scd).

## 3. Configurar el audio

1. Abrir QjackCtl. Si ya hay un servicio JACK activo, utilizar esa sesión. Con JACK y el controlador ALSA, seleccionar la interfaz USB como dispositivo de captura y reproducción. Como punto de partida usar 48 kHz, 256 cuadros por periodo y tres periodos. Si se registran interrupciones, subir a 512 cuadros.
2. Iniciar JACK. Comprobar que aparecen los puertos de captura y reproducción de la interfaz. En el octeto se necesitan ocho entradas independientes y dos salidas. En cada dúo se necesitan dos entradas y una salida.
3. En la terminal de la carpeta `Aliento`, ejecutar el lanzador con el usuario de la sesión gráfica.

```sh
sh Aliento.sh
```

4. Seleccionar **Sistema**, elegir el perfil y pulsar **Aplicar y guardar**. Para cambiar de perfil durante la operación, pulsar primero **Detener todo**.
5. En **Line In**, elegir las entradas consecutivas a partir de la 1. Con JACK, dejar **Sistema** como dispositivo y pulsar **Iniciar audio**. En el gráfico de QjackCtl comprobar las conexiones de cada puerto de captura con la entrada correspondiente de SuperCollider y las salidas del servidor con los puertos de reproducción. Evitar el monitoreo directo duplicado de la interfaz.
6. Excitar un cristal a la vez. Comprobar **IN**, la actividad de la voz correspondiente y los medidores **L/R** o **M**. Subir de forma gradual el nivel de las bocinas. En mono sólo se utiliza la salida 1.

Para escuchar un archivo propio, pulsar **Parar audio**, elegir **Archivo**, abrir un MP3 o WAV y pulsar **Iniciar audio**. La aplicación reproduce el archivo en bucle y distribuye cada ataque entre las voces del perfil. Para regresar a los micrófonos, parar el audio y seleccionar **Line In**.

## 4. Configurar el movimiento

1. Preparar cada placa con MicroPython y el [cableado del controlador](esp32/README.md). Copiar [motores.py](esp32/motores.py) y [main.py](esp32/main.py) a la raíz del ESP32. Copiar [red.ejemplo.py](esp32/red.ejemplo.py) como `red.py` en la placa y completar la red, el puerto y `CANAL_DIRECTO`. Conservar las credenciales únicamente en la instalación.
2. Reiniciar la placa y leer en su consola el canal, la IP y el puerto. En **Red ESP32**, introducir esos datos en la fila del motor. El puerto inicial es 9000. Guardar la tabla en cada equipo.
3. Con OSC desactivado, abrir **Motores** e iniciar el patrón. En **Evolución**, comprobar el cambio de variación cada 16 pasos y la pausa común de 2 a 4 pasos. **Fijo** repite la variación. **Nuevo patrón** selecciona la siguiente. Reproducir una grabación y comprobar que las voces se mantienen durante la [pausa de motores](supercollider/aire/README.md#distribución-y-silencios). **Parar patrón** detiene la secuencia y desactiva OSC.
4. Mantener detenido el patrón. Habilitar la placa según el esquema de GPIO 32. Pulsar **Activar OSC** y revisar la confirmación de cada fila. **Conectado** identifica una placa que responde. La posición del eje se comprueba físicamente.
5. Comenzar con una sola fila habilitada y un pulso corto. En **Motores**, el botón numerado habilita o silencia la fila. Comprobar el sentido, el contacto, el paro y la correspondencia con el cristal antes de habilitar los demás motores.

## 5. Operación diaria

| Momento | Procedimiento |
|---|---|
| Encendido | Conectar la interfaz, comprobar la red y las placas, abrir JACK y ejecutar `sh "$HOME/Aliento-0.3.1/Aliento/Aliento.sh"`. |
| Escucha | Confirmar el perfil y la fuente, iniciar el audio y revisar los niveles de entrada y salida. |
| Movimiento | Revisar el tempo y las filas activas. Con el patrón detenido, activar OSC y verificar las placas. Pulsar **Iniciar patrón**. |
| Pausa | **Parar patrón** corta el movimiento y mantiene la escucha sin cambios. Para silenciar también el audio, pulsar **Detener todo**. Para reanudar, volver a activar OSC antes de iniciar el patrón. |
| Cierre | Pulsar **Detener todo**, comprobar el paro físico, desconectar la alimentación de motores y cerrar la ventana. Apagar el equipo desde el sistema operativo. |

El perfil, la red, las voces y el ambiente se guardan mediante sus botones respectivos en el directorio de datos de SuperCollider del usuario. La configuración de red es local a la Raspberry Pi. Los ajustes de voces y ambiente están separados por perfil. El patrón, el tempo, el archivo, la fuente y los controles superiores se restablecen al abrir la aplicación. Registrar los valores necesarios para cada montaje.

## 6. Diagnóstico

| Síntoma | Revisión |
|---|---|
| La ventana no abre | Ejecutar el lanzador en una terminal del escritorio y revisar los avisos de `sclang` o `scsynth`. Comprobar que se conserva la carpeta completa. |
| No aparece señal en IN | Verificar el previo, el selector de canales y las conexiones de captura de JACK. |
| Se ve actividad sin sonido | Comprobar las conexiones de reproducción, la salida 1 en mono, el nivel de cada voz y la ganancia de las bocinas. |
| Hay cortes de audio | Consultar las interrupciones de JACK, aumentar el tamaño del búfer y comprobar la carga de CPU con todas las voces activas. |
| No se abre un archivo | Verificar FFmpeg, espacio temporal y memoria disponibles. La copia de audio decodificada ocupa unos 23 MB por minuto. |
| Una placa no responde | Revisar IP, puerto, red y GPIO 32. Detener el patrón y volver a activar OSC. Las demás placas mantienen su sesión si se pierde una sola. |
| La placa responde y el motor no se mueve | Con la potencia desconectada, revisar `CANAL_DIRECTO`, la fila habilitada y el cableado del driver. Verificar la fuente externa y el corte físico. |

La puesta en servicio requiere validar en cada Raspberry Pi la interfaz USB, la estabilidad de audio, la asignación de los motores y el paro independiente de potencia. La versión se verificó en SuperCollider 3.14.1 sobre macOS con entradas y receptores simulados. Falta la validación del montaje físico.

Referencias de instalación de los paquetes de Debian para [SuperCollider Language](https://packages.debian.org/trixie/supercollider-language), [SuperCollider Server](https://packages.debian.org/en/trixie/supercollider-server) y [JACK](https://packages.debian.org/trixie/jackd2).
