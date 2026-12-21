# Control de motores a pasos por OSC

El receptor utiliza MicroPython en un ESP32 DevKit V1. Cada placa acciona un motor 28BYJ-48 de 5 V con módulo ULN2003. Cada avance recorre una posición de la secuencia de medio paso. La velocidad se expresa en avances de fase por segundo. El barrido cambia el intervalo entre avances. El programa no utiliza PWM.

[Instalación en Raspberry Pi](../INSTALACION.md) · [Mapa de control](../mapas/control.svg) · [Emisor OSC](../supercollider/aire/red.scd)

## Una placa por motor

En el octeto se asignan canales del 1 al 8. En cada dúo se asignan los canales 1 y 2 con las IP específicas de esa pieza. Cada placa utiliza un ULN2003 y el mismo código de MicroPython. La Raspberry Pi conserva la tabla de direcciones en la pestaña **Red ESP32**. El archivo `red.py` de cada placa contiene su canal lógico. Por ejemplo, el ESP32 del motor 4 lleva `CANAL_DIRECTO = 4` y su IP se escribe en la fila 04. El puerto 9000 puede usarse en todas las placas con IP distintas. Conviene reservar una IP por placa en el router.

La confirmación OSC identifica al receptor por IP, puerto y sesión. La configuración de `CANAL_DIRECTO` debe comprobarse en cada placa antes de probar el conjunto.

### Configuración de cada placa

1. Con la alimentación de motores desconectada, copiar [red.ejemplo.py](red.ejemplo.py) al ESP32 como `red.py`. Configurar la red Wi-Fi local, el puerto UDP y `CANAL_DIRECTO` de 1 a 8. Las credenciales se mantienen fuera del repositorio.
2. Copiar [motores.py](motores.py) y [main.py](main.py) a la raíz del dispositivo. Conectar GPIO 16, 17, 18 y 19 a IN1, IN2, IN3 e IN4 del módulo, en ese orden. Conectar el 28BYJ-48 al módulo. Usar fuente externa de 5 V para la etapa de motores, masa común y un corte físico independiente. Verificar los niveles lógicos del módulo y la corriente de arranque antes de conectar la carga.
3. GPIO 32 habilita la recepción al cerrar un contacto a GND. Abierto inhibe el control. Reiniciar y consultar la IP en la consola. Conectar el equipo con SuperCollider a la misma red.
4. Introducir la IP y el puerto en la fila correspondiente. Guardar la tabla y activar OSC con el patrón detenido. Probar primero una fila con un pulso corto. Verificar la secuencia, la temperatura y el paro antes de probar barridos.

## Mensajes UDP

El puerto inicial es 9000. Los argumentos son enteros OSC de 32 bits. El receptor responde al puerto de origen.

| Ruta | Argumentos |
|---|---|
| `/aliento/hb` | Sesión, cada 150 ms |
| `/aliento/ok` | Sesión confirmada |
| `/aliento/motor` | Sesión, número de paso de la secuencia, canal, modo, velocidad inicial, velocidad final, duración en ms |
| `/aliento/corte` | Sesión, canal |
| `/aliento/stop` | Sesión |

Modo 0 corresponde a pulso y 1 a barrido. El receptor descarta eventos duplicados por fila. A los 550 ms sin latido desactiva las bobinas. La confirmación indica comunicación, sin medición de giro o posición. Utilizar una red local aislada. El control por software requiere un corte físico de potencia independiente.

Referencias de implementación en la [guía de MicroPython para ESP32](https://docs.micropython.org/en/latest/esp32/quickref.html).
