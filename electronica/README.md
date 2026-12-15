# Electrónica de Aliento

Los esquemas muestran una etapa por tipo de excitador. Los componentes y valores corresponden al prototipo. Antes de repetir cada etapa, verificar consumo, temperatura, ancho de pulso y nivel de señal en banco.

## 01 / Control mecánico

![Conexiones de la bobina y del motor con sus drivers](actuadores.svg)

La Pi se conecta al Pico por USB. Cada GPIO controla una entrada lógica. Un interruptor entre GP15 y GND habilita los actuadores. Con el interruptor abierto, la resistencia interna de pull-up mantiene GP15 en alto y el firmware desactiva las salidas. Las fuentes de los actuadores y del amplificador requieren un corte físico independiente.

| Carga | Octeto | Cada dúo | Etapa por voz |
|---|---|---|---|
| Percutor | GP2, GP3, GP4 | GP2 | Monoestable y módulo 5648 |
| Vibrador | GP5, GP6, GP7 | GP5 | Módulo 5648 con PWM |

En el módulo [Adafruit 5648](https://learn.adafruit.com/adafruit-mosfet-driver/pinouts), la fuente se conecta a V+ y GND y la carga entre + y −. Cuando IN está activo, el borne − conmuta a masa. El módulo incluye un diodo de protección. El retorno de corriente de los motores se mantiene separado del cableado de los piezos.

### Golpe

El [solenoide 2776](https://www.adafruit.com/product/2776) consume 1.1 A a 5 V según su ficha técnica. Una resistencia de 47 kΩ a tierra mantiene TRIG en nivel bajo durante el arranque. El monoestable [LTC6993-1](https://www.analog.com/media/en/technical-documentation/data-sheets/LTC6993-6993-1-6993-3-6993-4.pdf) se activa por flanco ascendente y bloquea el redisparo durante el pulso.

| Terminal | Conexión |
|---|---|
| V+ y GND | 3.3 V del Pico y referencia común. Cerámico de 100 nF junto al integrado entre V+ y GND |
| TRIG | GPIO asignado y resistencia de 47 kΩ a GND |
| DIV | 1 MΩ hacia V+ y 392 kΩ hacia GND, ambos de 1 %. Código 4, polaridad positiva |
| SET | 150 kΩ de 1 % a GND |
| OUT | IN del módulo 5648 de esa bobina |

El GPIO genera un disparo de 10 ms. El monoestable determina la duración del pulso de la bobina. Con un divisor de 4096 y una resistencia de 150 kΩ en SET, el pulso nominal es de 4096 × (150 / 50) µs ≈ 12.29 ms. Verificar OUT con osciloscopio antes de conectar la carga. Una orden de apagado por software no interrumpe un pulso ya iniciado por el monoestable.

### Vibración

El [motor ERM 1201](https://www.adafruit.com/product/1201) se alimenta con 3 V regulados y se controla por PWM a 1 kHz. El porcentaje de PWM indica la fracción de tiempo de conducción. La vibración resultante depende del motor y del montaje. Medir el ciclo de trabajo mínimo de arranque. Si el motor se bloquea, detener la prueba y revisar la corriente y el montaje.

## 02 / Excitación de audio

![Atenuadores de entrada y salidas en puente del amplificador](excitacion.svg)

El grupo A utiliza un [MAX98306](https://www.adafruit.com/product/987) de dos canales con entradas diferenciales. Cada salida TRS balanceada lleva una resistencia de 10 kΩ en serie con la punta y otra con el anillo. Una resistencia de 2.2 kΩ une las dos entradas del canal después de las resistencias en serie. La relación de tensión en vacío es 2.2 / 22.2, equivalente a unos −20 dB. Verificar el nivel con la impedancia real del módulo y la ganancia al mínimo.

| Origen | Entrada | Salida en puente | Destino | Captura |
|---|---|---|---|---|
| Line 3 | L IN+ y L IN− | L OUT+ y L OUT− | A5 | Piezo → Hi-Z → IN 5 |
| Line 4 | R IN+ y R IN− | R OUT+ y R OUT− | A7 | Piezo → Hi-Z → IN 7 |

Los cuatro bornes de salida del amplificador deben permanecer separados de masa y entre sí. Medir la tensión en cada carga con un instrumento diferencial compatible con la salida en puente. Ajustar la potencia según la ficha del transductor y las condiciones de montaje. El límite digital por sí solo no determina la potencia en la carga.

## 03 / Comprobación antes del montaje

1. Con las cargas desconectadas, comprobar polaridad y retornos. Medir la caída de tensión con carga de ensayo. Dimensionar F1, F2 y F3 según el cableado, el consumo y la corriente de arranque.
2. Verificar el arranque en silencio, la inhibición por GP15, un solo golpe por evento y el corte al desconectar USB. Probar el corte físico con el software detenido.
3. Desactivar la monitorización directa hacia los auxiliares. Verificar con una señal de prueba que Main llegue únicamente a sala y que Line 3 y Line 4 estén separadas. Comprobar la correspondencia entre cada entrada y su cristal.
4. Probar una voz a la vez. Aumentar gradualmente la excitación y registrar la respuesta. Cerrar el envío antes de que la oscilación se sostenga por sí sola. Anotar la ganancia de cada etapa para repetir el ajuste.
