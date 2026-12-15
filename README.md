# Aliento

**Microhm** · Instrumento electroacústico para doce cristales

Trabajo con el intervalo entre el gesto que pone a vibrar el cristal y el momento en que deja de escucharse. Durante ese tiempo tomo las resonancias del material para construir otra voz. La energía que queda en cada pieza influye en la elección del siguiente gesto.

[Escuchar el octeto](supercollider/octeto.mp3) · [Escuchar el dúo](supercollider/duo.mp3) · [Mapas en PDF](mapas/Aliento_arquitectura.pdf) · [Esquemas electrónicos](electronica/README.md)

Las dos muestras son pruebas de síntesis con entradas simuladas. El código está en fase de prototipo. Quedan por medir los modos de cada cristal, las ganancias de retorno y el movimiento de la lámpara en sala.

![Flujo de señales del grupo A](mapas/Aliento-1.png)

## Plan de desarrollo

| Grupo | Secuenciador | SuperCollider | Salida de sala |
|---|---|---|---|
| A · 01 a 08 | [Octeto](ejemplos/octeto.py) | [A.scd](supercollider/A.scd) | Estéreo |
| B · 09 y 10 | [Dúo B](ejemplos/duo.py) | [B.scd](supercollider/B.scd) | Mono |
| C · 11 y 12 | [Dúo C](ejemplos/duo.py) | [C.scd](supercollider/C.scd) | Mono |

Para revisar el ritmo sin abrir puertos ni enviar señales ejecuto estos tres ejemplos desde la raíz con Python 3.10 o posterior.

```bash
python3 -m ejemplos.octeto --eventos 16 --semilla 23
python3 -m ejemplos.duo B --eventos 8
python3 -m ejemplos.duo C --eventos 8
```

Cada línea describe una acción. Uso [la misma lógica rítmica](ejemplos/ritmo.py) y [el mismo mapa de pines](pico/mapa.py) para los tres grupos. Conservo la semilla cuando quiero repetir una secuencia simulada.

## 01 / Arquitectura de la obra

En Aliento trabajo con doce cristales en tres grupos. Cada cristal tiene un solo excitador y un micrófono de contacto. Proceso las señales en SuperCollider y envío la mezcla final a bocinas amplificadas.

En el grupo A activo tres cristales con percutores, tres con motores de vibración y dos con transductores. La salida de sala es estéreo. En cada dúo uso un percutor y un vibrador. Las dos voces del dúo se escuchan juntas en una sola bocina, en mono.

![Rutas independientes de los dos dúos](mapas/Aliento-2.png)

### Componentes por grupo

| Componente | A · 8 cristales | B · 2 cristales | C · 2 cristales |
|---|---|---|---|
| Raspberry Pi 5 de 4 GB | 1 | 1 | 1 |
| Raspberry Pi Pico RP2040 | 1 | 1 | 1 |
| Interfaz USB Behringer | 1 UMC1820 | 1 UMC204HD | 1 UMC204HD |
| Micrófonos de contacto piezoeléctricos | 8 | 2 | 2 |
| Canales de previo de alta impedancia | 8 | 2 | 2 |
| Percutores con solenoide Adafruit 2776 | 3 | 1 | 1 |
| Vibradores ERM Adafruit 1201 | 3 | 1 | 1 |
| Transductores Dayton DAEX13CT-8 | 2 | — | — |
| Drivers MOSFET Adafruit 5648 | 6 | 2 | 2 |
| Temporizadores de pulso para bobina | 3 | 1 | 1 |
| Atenuadores para los transductores | 2 | — | — |
| Amplificador estéreo MAX98306 | 1 | — | — |
| Bocinas amplificadas de sala | 2 · estéreo | 1 · mono | 1 · mono |
| ENTTEC DMX USB Pro y cabeza móvil | 1 de cada uno | — | — |

### Cómo conecto cada grupo

- Escucha final | SuperCollider → Interfaz USB → Main → Bocinas amplificadas
- Movimiento | Secuenciador en la Pi → USB serie → Pico → Drivers
- Luz en A | Secuenciador en la Pi → OLA → ENTTEC USB Pro → Cabeza DMX

Uso una Raspberry Pi 5 por grupo para el audio y el ritmo. El microcontrolador controla los pulsos de los percutores y la intensidad de los vibradores. En A dedico dos salidas auxiliares de la interfaz a los transductores, cada una con su propio nivel de excitación.

Propongo el Pico sin Wi-Fi como referencia para los pines. La conexión es por cable.

## 02 / Mapa de audio y excitación

Quiero que el volumen de sala se pueda ajustar sin cambiar la fuerza con la que activo los cristales. Por eso mantengo separadas la mezcla final y las dos señales auxiliares de excitación.

En el [sintetizador simpático](supercollider/README.md) separo el ataque, el cuerpo resonante y la serie armónica. En [voz.scd](supercollider/voz.scd) se puede seguir la señal desde SoundIn hasta las salidas.

### Recorrido de las señales

- Captura | Cristal → Piezo → Previo de alta impedancia → Entrada de línea
- Grupo A | 8 entradas → SuperCollider → Main L/R → 2 bocinas activas
- Cada dúo | 2 entradas → Mezcla mono en SuperCollider → Main L → 1 bocina activa
- Sólo A5 y A7 | Line 3 o 4 → Atenuador → MAX98306 → Transductor → Cristal

Trabajo con las resonancias que mido en cada cristal. En SuperCollider combino la señal captada con la serie armónica y uso la energía reciente de cada voz para modificar el sonido y el ritmo. Sólo en las dos voces con transductor puedo realimentar físicamente el cristal con su propia señal filtrada.

### Mapa de conexiones propuesto

![Rutas de los doce cristales](mapas/Aliento-3.png)

| Cristal | Voz | Entrada | Excitador | Pin del Pico | Salida auxiliar | Luz en A |
|---|---|---|---|---|---|---|
| 01 | A1 | 1 | Percutor | GP2 | — | Posición 1 |
| 02 | A2 | 2 | Vibrador | GP5 | — | Posición 2 |
| 03 | A3 | 3 | Percutor | GP3 | — | Posición 3 |
| 04 | A4 | 4 | Vibrador | GP6 | — | Posición 4 |
| 05 | A5 | 5 | Transductor | — | Line 3 | Posición 5 |
| 06 | A6 | 6 | Vibrador | GP7 | — | Posición 6 |
| 07 | A7 | 7 | Transductor | — | Line 4 | Posición 7 |
| 08 | A8 | 8 | Percutor | GP4 | — | Posición 8 |
| 09 | B1 | 1 | Vibrador | GP5 | — | — |
| 10 | B2 | 2 | Percutor | GP2 | — | — |
| 11 | C1 | 1 | Vibrador | GP5 | — | — |
| 12 | C2 | 2 | Percutor | GP2 | — | — |

La columna «Salida auxiliar» indica exclusivamente la excitación. Todos los micrófonos participan en la mezcla de sala de su grupo. Propongo esta asignación para las primeras pruebas. Cada grupo tiene su propia interfaz y su propio microcontrolador.

### Canales de SuperCollider

En A leo las entradas 0 a 7. Envío la mezcla estéreo a las salidas 0 y 1. Para excitar A5 uso la salida 2 (Line 3) y para A7 la salida 3 (Line 4). Mantengo independientes los niveles de ambos envíos.

En B y C leo las entradas 0 y 1, las mezclo en mono y envío el resultado a la salida 0 (Main L). Dejo las demás salidas en silencio. Para cada dúo basta una interfaz con dos entradas y una salida útil de línea.

## 03 / Control, iluminación y potencia

En A quiero que la luz se adelante al sonido. Elijo el cristal, desplazo el haz y después lo activo. En los dúos mantengo la lógica rítmica sin la espera de la lámpara.

### Cómo genero y envío cada evento

1. SuperCollider comunica la energía de cada voz por OSC en /crystal/status. El secuenciador local elige el próximo cristal según esa energía, su peso de selección y la última voz elegida. Dejo una pausa aleatoria entre eventos.
2. En A envío la posición a OLA. La interfaz ENTTEC transmite pan y tilt con el dimmer cerrado. Espero el tiempo medido de traslado y asentamiento antes de abrir la luz. DMX por sí solo no confirma la llegada.
3. Para un percutor o vibrador, la Pi envía al microcontrolador el ID del evento, la voz, el tipo de acción y la duración. Para el vibrador incluyo la intensidad. Espero una respuesta con el mismo ID.
4. Si elijo A5 o A7, disparo una ráfaga filtrada en SuperCollider por el auxiliar correspondiente. Puedo prolongar la vibración con realimentación limitada y cerrar el envío con una rampa. La mezcla de sala sigue sonando mientras se extinguen las resonancias.

### Conexiones de potencia

![Etapas del percutor y del motor](electronica/actuadores.svg)

- Percutor | GPIO → Temporizador de pulso → MOSFET 5648 → Solenoide de 5 V
- Vibrador | PWM del microcontrolador → MOSFET 5648 a 3 V → Motor ERM
- Sólo A5 y A7 | Salida auxiliar → Atenuador → MAX98306 → Transductor de 8 Ω

Dedico un driver con diodo a cada motor o bobina. El microcontrolador entrega la señal lógica de 3.3 V. Comparto la referencia de tierra entre el microcontrolador y los drivers. Limito cada golpe con un temporizador físico y permito un solo solenoide activo por grupo.

En A conecto cada transductor a los dos bornes de su canal del MAX98306. Mantengo los bornes aislados de tierra y del otro canal. Las bocinas amplificadas reciben directamente las salidas de línea Main de cada interfaz.

![Auxiliares de excitación](electronica/excitacion.svg)

En las [notas de electrónica](electronica/README.md) incluyo las conexiones por borne, el cálculo del temporizador y las pruebas previas al montaje.

### Alimentación por grupo

| Rama | Grupo A | Cada dúo B o C |
|---|---|---|
| Raspberry Pi 5 | USB-C de 27 W | USB-C de 27 W |
| Interfaz de audio | Adaptador de la UMC1820 | USB de la Pi |
| Amplificador de excitación | 5 V / 2 A | — |
| Percutores | 5 V / 3 A | 5 V / 3 A |
| Vibradores | Regulador de 3 V / 1 A | Regulador de 3 V / 1 A |
| Previos | Fuente filtrada para 8 canales | Fuente filtrada para 2 canales |
| Bocinas amplificadas | Alimentación propia | Alimentación propia |

Arranco con la mezcla y los auxiliares en silencio y los drivers deshabilitados. Si pierdo comunicación, el Pico deja de activar cargas y la ventana del retorno de audio se cierra al terminar el pulso. Preveo fusibles por rama y corte local de potencia independiente de la Pi.

## 04 / Integración y pruebas

1. **Audio.** Ajusto los niveles de entrada y mido los modos de cada cristal. Pruebo la mezcla con los auxiliares cerrados y verifico la separación entre las cuatro salidas del octeto. Sigo la [guía de SuperCollider](supercollider/README.md).
2. **Control.** Pruebo un percutor y un vibrador con cargas de ensayo. Verifico que cada ID tenga una única respuesta y que al abrir GP15 se corte la activación del Pico. Repito la prueba en cada grupo.
3. **Luz.** En A registro las ocho posiciones y los tiempos de traslado. Reviso que el haz llegue antes del gesto y permanezca sobre la pieza durante el ataque.
4. **Realimentación.** Abro cada auxiliar por separado, mido la respuesta y ajusto la duración y la ganancia sin cambiar el nivel de sala.
5. **Ensayo de conjunto.** Compruebo arranque en silencio, pérdida de comunicación, estabilidad de audio, corriente y temperatura. Registro las mediciones antes de dejar los tres grupos en operación.

### Preparación de cada Pi

Uso un entorno local para instalar las dependencias de la [comunicación serie y OSC](ejemplos/vivo.py). Para el grupo A necesito también OLA con la interfaz ENTTEC asignada a un universo dedicado.

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python -m unittest discover -s pruebas -v
python pruebas/audio.py
```

La última prueba necesita SuperCollider con `sclang` y `scsynth`. Genera audio fuera de tiempo real y verifica la mezcla, la cola de resonancia, el silencio de los auxiliares al inicio y el disparo independiente de A5 y A7. En los dúos confirma que el canal derecho permanezca en silencio.

### Firmware y mensajes

Copio [main.py](pico/main.py) y [mapa.py](pico/mapa.py) a la raíz del Pico con MicroPython. Antes de reiniciar ajusto `GRUPO` a A, B o C. Mantengo la alimentación de cargas cortada durante la programación. En la Pi inicio el archivo .scd del grupo, compruebo el puerto OSC de sclang y cierro cualquier consola que esté usando el puerto serie del Pico.

| Trayecto | Mensaje de ejemplo | Función |
|---|---|---|
| SuperCollider → Pi, UDP local 57130 | `/crystal/status A 5 0.04 0` | Grupo, voz, nivel y alarma |
| Pi → sclang, UDP local 57120 | `/aliento/seed A 5` | Disparo de A5. Con el envío en cero permanece en silencio |
| Pi → Pico, USB serie | `HB B` | Mantiene habilitado el control mientras GP15 esté a GND |
| Pi → Pico | `E B 42 1 motor 120 60` | Grupo B, evento 42, voz 1, duración en ms e intensidad en porcentaje |
| Pico → Pi | `ACK 42` | Confirma la aceptación del evento |
| Pi → Pico | `STOP` | Apaga salidas y exige un nuevo latido |

Cada trama de control serie termina en salto de línea. El Pico descarta IDs repetidos, exige dos segundos de reposo y desactiva los GPIO si pasan 300 ms sin latido. La Pi detiene la secuencia si falta una confirmación o pierde la telemetría de las voces. El temporizador físico limita el golpe incluso si el programa se bloquea.

### Banco con hardware

El parámetro `--puerto` activa las salidas físicas. Uso los comandos por separado, uno en cada Pi y primero con cargas de prueba. Sustituyo el puerto por el del Pico correspondiente. Ajusto `--osc` si sclang anuncia otro puerto.

```bash
python -m ejemplos.duo B --puerto /dev/ttyACM0 --eventos 2
python -m ejemplos.duo C --puerto /dev/ttyACM0 --eventos 2
python -m ejemplos.octeto --puerto /dev/ttyACM0 --luz luz.local.json --eventos 2
```

Para A copio [la plantilla DMX](ejemplos/luz.plantilla.json) a `luz.local.json`. En cada voz guardo dos listas de valores de canal de 0 a 255, en orden desde la dirección 1 del universo. Mantengo pan y tilt iguales en ambas, con el dimmer cerrado en `oscuro` y abierto en `luz`. Mido `espera_s` desde la posición más lejana, incluido el arranque. Marco `calibrado` como verdadero después de comprobar las ocho escenas con [ola_set_dmx](https://docs.openlighting.org/ola/man/man1/ola_set_dmx.1.html). Configuro la pérdida de DMX en la lámpara y compruebo el apagado. El código rechaza la plantilla vacía.

Estas pruebas en banco son necesarias antes de operar la obra. El ejemplo deja el retorno físico cerrado hasta que ajuste explícitamente el envío en SuperCollider.
