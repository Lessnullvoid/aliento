# Aliento · Configuración con Pico RP2040

[Volver a la interfaz de ocho voces](../README.md)

Los mapas y ejemplos siguientes corresponden al octeto y los dos dúos con Pico RP2040, secuenciación estocástica y DMX. Esta configuración se ejecuta por separado.

[Escuchar el octeto](../supercollider/octeto.mp3) · [Escuchar el dúo](../supercollider/duo.mp3) · [Mapas en PDF](../mapas/Aliento_arquitectura.pdf) · [Esquemas electrónicos](../electronica/README.md)

El prototipo incluye dos muestras de audio con entradas simuladas. Quedan pendientes la medición de las resonancias de cada cristal, el ajuste de las ganancias de retorno y la calibración de la lámpara en sala.

![Flujo de señales del grupo A](../mapas/Aliento-1.png)

## Plan de desarrollo

| Grupo | Secuenciador | SuperCollider | Salida de sala |
|---|---|---|---|
| A · 01 a 08 | [Octeto](../ejemplos/octeto.py) | [A.scd](../supercollider/A.scd) | Estéreo |
| B · 09 y 10 | [Dúo B](../ejemplos/duo.py) | [B.scd](../supercollider/B.scd) | Mono |
| C · 11 y 12 | [Dúo C](../ejemplos/duo.py) | [C.scd](../supercollider/C.scd) | Mono |

Los ejemplos se ejecutan desde la raíz del repositorio con Python 3.10 o posterior. En modo de simulación, el programa genera eventos sin abrir puertos ni activar dispositivos.

```bash
python3 -m ejemplos.octeto --eventos 16 --semilla 23
python3 -m ejemplos.duo B --eventos 8
python3 -m ejemplos.duo C --eventos 8
```

Cada línea de salida describe un evento. Los tres grupos comparten el [secuenciador](../ejemplos/ritmo.py) y el [mapa de pines](../pico/mapa.py). Con la misma semilla y el mismo grupo se repite la secuencia simulada.

## 01 / Arquitectura de la obra

El sistema se divide en tres grupos independientes. Cada grupo tiene una Raspberry Pi 5 para el procesamiento de audio y la secuenciación, una interfaz USB y un Pico RP2040 para el control de los actuadores mecánicos.

El grupo A tiene tres percutores, tres vibradores y dos transductores. La mezcla estéreo sale por dos bocinas amplificadas. Cada dúo tiene un percutor y un vibrador. Las dos señales se mezclan en mono y salen por una bocina amplificada.

![Rutas independientes de los dos dúos](../mapas/Aliento-2.png)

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

### Conexiones por grupo

- Escucha final | SuperCollider → Interfaz USB → Main → Bocinas amplificadas
- Movimiento | Secuenciador en la Pi → USB serie → Pico → Drivers
- Luz en A | Secuenciador en la Pi → OLA → ENTTEC USB Pro → Cabeza DMX

El Pico controla la duración de los disparos y la intensidad de los motores. En A, las salidas auxiliares de la interfaz alimentan los dos canales del amplificador de excitación.

El mapa de pines corresponde al Pico RP2040 sin Wi-Fi. La comunicación con la Pi se realiza por USB serie.

## 02 / Mapa de audio y excitación

El nivel de sala y la ganancia de cada transductor se ajustan por separado.

El [sintetizador simpático](../supercollider/README.md) combina la señal directa, un banco de resonadores y una serie armónica. El archivo [voz.scd](../supercollider/voz.scd) define el procesamiento desde `SoundIn` hasta las salidas.

### Recorrido de las señales

- Captura | Cristal → Piezo → Previo de alta impedancia → Entrada de línea
- Grupo A | 8 entradas → SuperCollider → Main L/R → 2 bocinas activas
- Cada dúo | 2 entradas → Mezcla mono en SuperCollider → Main L → 1 bocina activa
- Sólo A5 y A7 | Line 3 o 4 → Atenuador → MAX98306 → Transductor → Cristal

La energía de cada banda modifica el nivel de su parcial. En A5 y A7, una parte de la señal filtrada vuelve al cristal a través del transductor. El micrófono de contacto capta la vibración resultante y cierra el circuito de realimentación física.

### Mapa de conexiones propuesto

![Rutas de los doce cristales](../mapas/Aliento-3.png)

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

La asignación de pines y canales es provisional. Todos los micrófonos de cada grupo alimentan la mezcla de sala. Las salidas auxiliares se reservan para la excitación de A5 y A7.

### Canales de SuperCollider

Los índices de SuperCollider empiezan en cero. La numeración física de la interfaz empieza en uno.

| Grupo | Entradas de SuperCollider | Salida de sala | Excitación |
|---|---|---|---|
| A | 0 a 7 | 0 y 1 → Main L/R | 2 → Line 3 → A5 y 3 → Line 4 → A7 |
| B y C | 0 y 1 por dúo | 0 → Main L, suma mono | Sin envío. Main R queda en silencio |

## 03 / Control, iluminación y potencia

En A, la lámpara ilumina el cristal antes de su activación. Los dúos siguen la misma secuencia rítmica sin la etapa de iluminación.

### Secuencia de un evento

1. SuperCollider transmite el nivel de cada voz por OSC en `/crystal/status`. El secuenciador reduce la probabilidad de repetir la última voz y de activar cristales que aún vibran con intensidad. La pausa entre eventos es aleatoria.
2. En A, el secuenciador envía la posición a OLA. La interfaz ENTTEC transmite los valores de pan y tilt con el dimmer cerrado. La luz se enciende después del tiempo de traslado y estabilización medido en sala. DMX no confirma la llegada.
3. Para un percutor o un vibrador, la Pi envía al Pico el ID del evento, la voz, el tipo de acción, la duración y la intensidad. El Pico confirma la aceptación con el mismo ID.
4. Para A5 o A7, SuperCollider genera una ráfaga filtrada en la salida auxiliar correspondiente. El nivel de retorno disminuye al final del pulso. La mezcla de sala mantiene la resonancia captada por el micrófono.

### Conexiones de potencia

![Etapas del percutor y del motor](../electronica/actuadores.svg)

- Percutor | GPIO → Temporizador de pulso → MOSFET 5648 → Solenoide de 5 V
- Vibrador | PWM del microcontrolador → MOSFET 5648 a 3 V → Motor ERM
- Sólo A5 y A7 | Salida auxiliar → Atenuador → MAX98306 → Transductor de 8 Ω

Cada motor o bobina requiere un driver con diodo de protección. El Pico entrega una señal lógica de 3.3 V y comparte tierra con los drivers. Un temporizador físico limita cada golpe. El firmware permite un solo solenoide activo por grupo.

Cada transductor se conecta entre los dos bornes de salida de su canal del MAX98306. Los bornes permanecen aislados de tierra y del otro canal. Las bocinas amplificadas se conectan directamente a las salidas Main de la interfaz.

![Auxiliares de excitación](../electronica/excitacion.svg)

Las [notas de electrónica](../electronica/README.md) detallan las conexiones por borne, el cálculo del temporizador y las pruebas previas al montaje.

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

Al arrancar, la mezcla y los auxiliares permanecen en silencio y los drivers quedan deshabilitados. Si se pierde la comunicación, el Pico desactiva las cargas y el retorno de audio se cierra al terminar el pulso. El diseño incluye fusibles por rama y un corte local de potencia independiente de la Pi.

## 04 / Integración y pruebas

1. **Audio** — Ajustar los niveles de entrada y medir los modos de cada cristal según la [guía de SuperCollider](../supercollider/README.md). Probar la mezcla con los auxiliares cerrados y verificar la separación de las cuatro salidas del octeto.
2. **Control** — Probar un percutor y un vibrador por grupo con cargas de ensayo. Verificar una confirmación por evento y la desactivación al abrir el contacto de GP15.
3. **Luz** — Registrar las ocho posiciones y los tiempos de traslado. Verificar que la luz llegue al cristal antes del ataque y permanezca sobre la pieza durante la activación.
4. **Realimentación** — Abrir un auxiliar a la vez. Medir la respuesta y ajustar la duración y la ganancia sin cambiar el nivel de sala.
5. **Conjunto** — Comprobar el arranque en silencio, la respuesta ante pérdida de comunicación y la estabilidad del audio. Registrar corriente y temperatura antes de la operación continua.

### Preparación de cada Pi

Las dependencias de la [comunicación serie y OSC](../ejemplos/vivo.py) se instalan en un entorno virtual. El grupo A requiere OLA con la interfaz ENTTEC asignada a un universo DMX dedicado.

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python -m unittest discover -s pruebas -v
python pruebas/audio.py
```

La última prueba necesita SuperCollider con `sclang` y `scsynth`. Genera audio fuera de tiempo real y verifica la mezcla, la cola de resonancia, el silencio de los auxiliares al inicio y el disparo independiente de A5 y A7. En los dúos confirma que el canal derecho permanezca en silencio.

### Firmware y mensajes

1. Desconectar la alimentación de las cargas durante la programación.
2. Copiar [main.py](../pico/main.py) y [mapa.py](../pico/mapa.py) a la raíz del Pico con MicroPython. Asignar A, B o C a `GRUPO` antes de reiniciar.
3. En la Pi, iniciar el archivo `.scd` del grupo y comprobar el puerto OSC de `sclang`. Cerrar las consolas que ocupen el puerto serie del Pico.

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

El parámetro `--puerto` activa las salidas físicas. Ejecutar únicamente el comando del grupo correspondiente en cada Pi, primero con cargas de prueba. Sustituir `/dev/ttyACM0` por el puerto del Pico y ajustar `--osc` si `sclang` indica otro puerto.

```bash
python -m ejemplos.duo B --puerto /dev/ttyACM0 --eventos 2
python -m ejemplos.duo C --puerto /dev/ttyACM0 --eventos 2
python -m ejemplos.octeto --puerto /dev/ttyACM0 --luz luz.local.json --eventos 2
```

### Calibración DMX del grupo A

1. Copiar la [plantilla DMX](../ejemplos/luz.plantilla.json) a `luz.local.json`. El programa rechaza la plantilla vacía.
2. Para cada voz, registrar dos listas de valores de canal entre 0 y 255, en orden desde la dirección 1 del universo. Mantener pan y tilt iguales en ambas, con el dimmer cerrado en `oscuro` y abierto en `luz`.
3. Medir `espera_s` desde la posición más lejana, incluido el arranque.
4. Comprobar las ocho escenas con [ola_set_dmx](https://docs.openlighting.org/ola/man/man1/ola_set_dmx.1.html) antes de asignar `true` a `calibrado`.
5. Configurar y comprobar el apagado de la lámpara ante pérdida de señal DMX.

El retorno físico permanece cerrado hasta que se ajuste el parámetro `envio` en SuperCollider.
