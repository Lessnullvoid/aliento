"""MicroPython para ESP32 DevKit V1. Consultar el esquema de conexión antes de cargar."""
import network
import socket
import select
from machine import Pin, SPI, WDT
from time import ticks_ms, ticks_diff, sleep_ms
from motores import Banco
from red import SSID, CLAVE, PUERTO, CANAL_DIRECTO

# GP32 abierto inhibe el movimiento. Las salidas quedan apagadas al arrancar.
llave = Pin(32, Pin.IN, Pin.PULL_UP)
banco = Banco()
if CANAL_DIRECTO == 0:
    # Cuatro 74HCT595 en cascada. Dos motores por registro.
    oe = Pin(25, Pin.OUT, value=1)
    latch = Pin(27, Pin.OUT, value=0)
    spi = SPI(2, baudrate=2000000, polarity=0, phase=0,
              sck=Pin(18), mosi=Pin(23), miso=Pin(19))
    trama = bytearray([255] * 4)

    def actualizar():
        cambio = False
        for i in range(4):
            par = banco.bobinas[2*i] | (banco.bobinas[2*i+1] << 4)
            if trama[3-i] != par:
                trama[3-i] = par
                cambio = True
        if cambio:
            oe.on()
            latch.off()
            spi.write(trama)
            latch.on()
            if any(trama):
                oe.off()
elif 1 <= CANAL_DIRECTO <= 8:
    # Un solo ULN2003 para las pruebas de banco.
    salidas = [Pin(p, Pin.OUT, value=0) for p in (16, 17, 18, 19)]

    def actualizar():
        patron = banco.bobinas[CANAL_DIRECTO - 1]
        for j in range(4):
            salidas[j].value((patron >> j) & 1)
else:
    raise ValueError("CANAL_DIRECTO fuera de rango")

actualizar()
wifi = network.WLAN(network.STA_IF)
wifi.active(True)
if not wifi.isconnected():
    wifi.connect(SSID, CLAVE)
while not wifi.isconnected():
    sleep_ms(200)
print("OSC", wifi.ifconfig()[0], PUERTO)
udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
udp.bind(("0.0.0.0", PUERTO))
udp.setblocking(False)
poll = select.poll()
poll.register(udp, select.POLLIN)
wdt = WDT(timeout=3000)
try:
    while True:
        ahora = ticks_ms()
        if llave.value() or not wifi.isconnected():
            if banco.origen is not None:
                banco.apagar()
                actualizar()
            # Descartar órdenes recibidas mientras el control está inhibido.
            for _ in range(16):
                if not poll.poll(0):
                    break
                udp.recvfrom(128)
            sleep_ms(5)
        else:
            banco.avanzar(ahora, ticks_diff)
            for _ in range(12):
                if not poll.poll(0):
                    break
                datos, origen = udp.recvfrom(128)
                respuesta = banco.recibir(datos, origen, ticks_ms())
                if respuesta:
                    udp.sendto(respuesta, origen)
            actualizar()
            sleep_ms(1)
        wdt.feed()
finally:
    banco.apagar()
    actualizar()
    udp.close()
