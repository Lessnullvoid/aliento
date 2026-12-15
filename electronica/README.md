# Electrónica de Aliento

Uso estos esquemas para montar una voz de cada tipo en banco. Antes de replicarla compruebo consumos, temperatura, ancho de pulso y niveles de señal. Las referencias de componentes y los valores son propuestas para prototipado.

## 01 / Control mecánico

![Conexiones de la bobina y del motor con sus drivers](actuadores.svg)

La Pi se conecta por USB al Pico. Cada GPIO llega a una sola entrada lógica. Instalo un interruptor entre GP15 y GND con el pull-up interno activado. Abierto inhibe el firmware. Además instalo un corte físico independiente para las fuentes de actuadores y el amplificador. El interruptor lógico por sí solo depende del programa.

| Carga | Octeto | Cada dúo | Etapa que repito por voz |
|---|---|---|---|
| Percutor | GP2, GP3, GP4 | GP2 | Monoestable y módulo 5648 |
| Vibrador | GP5, GP6, GP7 | GP5 | Módulo 5648 con PWM |

En cada módulo [Adafruit 5648](https://learn.adafruit.com/adafruit-mosfet-driver/pinouts) llevo la fuente de la carga a V+ y GND. La carga va entre + y −. El borne − conmuta a masa cuando IN está activo. Mantengo el retorno de corriente de los motores separado del cableado de los piezos. Cada módulo incluye diodo de protección.

### Golpe

Uso el [solenoide 2776](https://www.adafruit.com/product/2776) de 5 V. La ficha indica 1.1 A a 5 V. En cada entrada TRIG dejo 47 kΩ a tierra para que el GPIO pueda arrancar sin activar la carga. Propongo un [LTC6993-1](https://www.analog.com/media/en/technical-documentation/data-sheets/LTC6993-6993-1-6993-3-6993-4.pdf) de flanco ascendente, sin redisparo durante el pulso. Para reproducir el bloque del dibujo conecto lo siguiente.

| Terminal | Conexión |
|---|---|
| V+ y GND | 3.3 V del Pico y referencia común. Cerámico de 100 nF junto al integrado entre V+ y GND |
| TRIG | GPIO asignado y resistencia de 47 kΩ a GND |
| DIV | 1 MΩ hacia V+ y 392 kΩ hacia GND, ambos de 1 %. Código 4, polaridad positiva |
| SET | 150 kΩ de 1 % a GND |
| OUT | IN del módulo 5648 de esa bobina |

Con divisor 4096 calculo un pulso nominal de 4096 × 150 / 50 µs, unos 12.29 ms. El GPIO envía un disparo de 10 ms. El monoestable fija la duración real de la bobina. Compruebo OUT con osciloscopio antes de conectar la carga. Un corte por software no interrumpe un pulso que el monoestable ya inició.

### Vibración

Para el [motor ERM 1201](https://www.adafruit.com/product/1201) uso la rama de 3 V regulados y PWM a 1 kHz. Pruebo primero la intensidad mínima de arranque. El porcentaje de PWM describe el tiempo de conducción, no mide la vibración. Si el motor se queda bloqueado, interrumpo la prueba y reviso corriente y montaje.

## 02 / Excitación de audio

![Atenuadores de entrada y salidas en puente del amplificador](excitacion.svg)

En A uso un único módulo [MAX98306](https://www.adafruit.com/product/987) de dos canales con entradas diferenciales. Cada salida de línea TRS balanceada lleva una resistencia de 10 kΩ en serie con la punta y otra con el anillo. Pongo 2.2 kΩ entre las dos entradas del canal, después de las resistencias. El divisor ideal da 2.2 / 22.2, unos −20 dB en vacío. Verifico el nivel con la impedancia real del módulo y su ganancia mínima.

| Origen | Entrada | Salida en puente | Destino | Captura |
|---|---|---|---|---|
| Line 3 | L IN+ y L IN− | L OUT+ y L OUT− | A5 | Piezo → Hi-Z → IN 5 |
| Line 4 | R IN+ y R IN− | R OUT+ y R OUT− | A7 | Piezo → Hi-Z → IN 7 |

Mantengo los cuatro bornes de salida del amplificador separados de masa y entre sí. Para medir la tensión entre los dos extremos de una carga uso medición diferencial compatible con la salida en puente. Ajusto la potencia según la ficha del transductor y su montaje. Los límites digitales por sí solos no determinan la potencia en la carga.

## 03 / Comprobación antes del montaje

1. Con las cargas desconectadas, compruebo la polaridad, los retornos y la caída de tensión. Dimensiono F1, F2 y F3 para el cableado, el consumo y la corriente de arranque medidos.
2. Con carga de prueba verifico arranque en silencio, inhibición por GP15, un solo golpe por evento y corte al desconectar USB. Pruebo aparte el corte físico con el software detenido.
3. En la interfaz desactivo la monitorización directa hacia los auxiliares. Confirmo con señal de prueba que Main sólo llega a sala y que Line 3 y Line 4 están separadas. Compruebo que la captura de cada contacto corresponde al cristal señalado.
4. Pruebo una voz a la vez. Aumento gradualmente el nivel de excitación, registro la respuesta y cierro el envío antes de que la oscilación se sostenga sola. Dejo anotada la ganancia de cada etapa para repetir el ajuste.
