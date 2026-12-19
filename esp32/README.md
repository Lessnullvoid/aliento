# Control de motores a pasos por OSC

El receptor utiliza MicroPython en un ESP32 DevKit V1. La etapa de prueba corresponde al motor 28BYJ-48 de 5 V con módulo ULN2003. Cada avance recorre una posición de la secuencia de medio paso. La velocidad se expresa en avances de fase por segundo. El barrido cambia el intervalo entre avances. El programa no utiliza PWM.

## Prueba de un canal

1. Con la alimentación de motores desconectada, copiar [red.ejemplo.py](red.ejemplo.py) al ESP32 como `red.py`. Configurar la red Wi-Fi local, el puerto UDP y `CANAL_DIRECTO` de 1 a 8. Las credenciales se mantienen fuera del repositorio.
2. Copiar [motores.py](motores.py) y [main.py](main.py) a la raíz del dispositivo. Conectar GPIO 16, 17, 18 y 19 a IN1, IN2, IN3 e IN4 del módulo, en ese orden. Conectar el 28BYJ-48 al módulo. Usar fuente externa de 5 V para la etapa de motores, masa común y un corte físico independiente. Verificar los niveles lógicos del módulo y la corriente de arranque antes de conectar la carga.
3. GPIO 32 habilita la recepción al cerrar un contacto a GND. Abierto inhibe el control. Reiniciar y consultar la IP en la consola. Conectar el equipo con SuperCollider a la misma red.
4. Seleccionar la IP y el puerto en la interfaz. Probar primero una fila con un pulso corto. Verificar la secuencia, la temperatura y el paro antes de probar barridos.

## Propuesta para ocho motores

Con `CANAL_DIRECTO = 0`, cuatro registros [SN74HCT595](https://www.ti.com/product/SN74HCT595) de 5 V en cascada entregan las 32 señales lógicas para ocho módulos [ULN2003A](https://www.ti.com/product/ULN2003A). La propuesta requiere validación eléctrica y mecánica en banco.

| ESP32 | Registros |
|---|---|
| GPIO 23 | SER del primero. QH′ de cada registro va a SER del siguiente |
| GPIO 18 | SRCLK en paralelo |
| GPIO 27 | RCLK en paralelo |
| GPIO 25 | /OE en paralelo, con resistencia de 10 kΩ a 3.3 V para inhibir durante el arranque |
| GPIO 19 | Reservado para MISO, sin conexión en este montaje |

Mantener /SRCLR en alto a 5 V. Instalar desacoplo local y resistencias de polarización a masa en las entradas de los drivers para mantenerlas apagadas cuando /OE esté en alto. El primer registro controla los motores 1 y 2, el segundo 3 y 4, el tercero 5 y 6 y el último 7 y 8. QA–QD conectan al primer módulo de cada par y QE–QH al segundo. Los registros sólo entregan señales de control. Dimensionar alimentación, cableado y fusibles a partir del consumo simultáneo medido.

## Mensajes UDP

El puerto de ejemplo es 9000. Los argumentos son enteros OSC de 32 bits. El receptor responde al puerto de origen.

| Ruta | Argumentos |
|---|---|
| `/aliento/hb` | Sesión, cada 150 ms |
| `/aliento/ok` | Sesión confirmada |
| `/aliento/motor` | Sesión, número de paso de la secuencia, canal, modo, velocidad inicial, velocidad final, duración en ms |
| `/aliento/corte` | Sesión, canal |
| `/aliento/stop` | Sesión |

Modo 0 corresponde a pulso y 1 a barrido. El receptor descarta eventos duplicados por fila. A los 550 ms sin latido desactiva las bobinas. La confirmación indica comunicación, sin medición de giro o posición. El ejemplo utiliza una red local aislada. El control por software requiere un corte físico de potencia independiente.

Referencias de implementación en la [guía de MicroPython para ESP32](https://docs.micropython.org/en/latest/esp32/quickref.html).
