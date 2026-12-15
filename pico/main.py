"""MicroPython RP2040. Copiar también mapa.py y elegir GRUPO antes de conectar."""
import select
import sys
from machine import Pin, PWM, WDT
from time import ticks_ms, ticks_diff, ticks_add, sleep_ms
from mapa import MAPA, validar

GRUPO = "A"  # una placa por grupo, cambiar a B o C en los dúos
llave = Pin(15, Pin.IN, Pin.PULL_UP)
golpes = {p: Pin(p, Pin.OUT, value=0) for t, p in MAPA[GRUPO] if t == "golpe"}
motores = {p: PWM(Pin(p), freq=1000, duty_u16=0) for t, p in MAPA[GRUPO] if t == "motor"}
poll = select.poll()
poll.register(sys.stdin, select.POLLIN)
wdt = WDT(timeout=1000)
ultimo = 0
latido = None
fin = None
reposo = ticks_ms()


def apagar():
    global fin
    for salida in golpes.values():
        salida.off()
    for pwm in motores.values():
        pwm.duty_u16(0)
    fin = None


def habilitado(ahora):
    return llave.value() == 0 and latido is not None and 0 <= ticks_diff(ahora, latido) < 300


def procesar(linea):
    global latido, fin, reposo, ultimo
    ahora = ticks_ms()
    if linea == "STOP":
        apagar()
        latido = None
    elif linea == "HB " + GRUPO:
        latido = ahora
    else:
        eid, tipo, pin, ms, porcentaje = validar(GRUPO, linea)
        if (eid <= ultimo or not habilitado(ahora) or fin is not None
                or ticks_diff(ahora, reposo) < 0):
            raise ValueError("bloqueado")
        ultimo = eid
        fin = ticks_add(ahora, ms)
        reposo = ticks_add(fin, 2000)
        if tipo == "golpe":
            golpes[pin].on()
        else:
            motores[pin].duty_u16(65535 * porcentaje // 100)
        print("ACK", eid)


linea = ""
descartar = False
try:
    while True:
        ahora = ticks_ms()
        if fin is not None and (not habilitado(ahora) or ticks_diff(ahora, fin) >= 0):
            apagar()
        # Nunca esperar el final de una trama para verificar el tiempo de apagado.
        for _ in range(32):
            if not poll.poll(0):
                break
            c = sys.stdin.read(1)
            if c == "\n":
                try:
                    if not descartar:
                        procesar(linea.strip())
                except ValueError:
                    apagar()
                    latido = None
                    print("ERR")
                linea = ""
                descartar = False
            elif len(linea) >= 80:
                apagar()
                latido = None
                descartar = True
            elif not descartar:
                linea += c
        wdt.feed()
        sleep_ms(1)
finally:
    apagar()
