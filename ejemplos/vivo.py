"""Adaptador de banco. Necesita SuperCollider, un Pico habilitado y, en A, OLA."""
import json
import math
from pathlib import Path
import socket
import subprocess
import time

import serial
from pythonosc.osc_message import OscMessage
from pythonosc.osc_message_builder import OscMessageBuilder

from pico.mapa import MAPA


def perfil(path):
    conf = json.loads(Path(path).read_text())
    escenas = conf["escenas"]
    if (conf["calibrado"] is not True or type(conf["universo"]) is not int
            or conf["universo"] < 0 or len(escenas) != 8):
        raise ValueError("Se necesitan ocho posiciones calibradas")
    longitud = len(escenas[0]["oscuro"])
    for numero, escena in enumerate(escenas, 1):
        if escena['voz'] != numero or escena['oscuro'] == escena['luz']:
            raise ValueError('Comprobar el orden y las dos escenas por voz')
        for modo in ("oscuro", "luz"):
            trama = escena[modo]
            if not (1 <= len(trama) == longitud <= 512 and
                    all(type(x) is int and 0 <= x <= 255 for x in trama)):
                raise ValueError("Revisar canales DMX")
        if not (0 < escena["espera_s"] <= 60):
            raise ValueError("Medir el tiempo de llegada desde el punto más lejano")
    return conf


def dmx(conf, voz, modo):
    datos = conf["escenas"][voz - 1][modo]
    subprocess.run(["ola_set_dmx", "-u", str(conf["universo"]), "-d",
                    ",".join(map(str, datos))], check=True, timeout=1)


def recibir(datos, grupo, energia, recibido):
    msg = OscMessage(datos)
    if msg.address != "/crystal/status" or msg.params[0] != grupo:
        return
    _, voz, nivel, alarma = msg.params
    if voz not in range(1, len(MAPA[grupo]) + 1) or not math.isfinite(nivel) or alarma:
        raise RuntimeError("Entrada fuera de rango o alarma de audio")
    energia[voz] = max(nivel, energia.get(voz, 0) * 0.96)
    recibido[voz] = time.monotonic()


def tocar(grupo, args, partitura):
    conf = perfil(args.luz) if grupo == "A" else None
    energia, recibido = {}, {}
    luz = None
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock, \
            serial.Serial(args.puerto, 115200, timeout=0.1, write_timeout=0.1) as usb:
        sock.bind(("127.0.0.1", 57130))
        sock.setblocking(False)
        usb.reset_input_buffer()

        def enviar(texto):
            usb.write((texto + "\n").encode("ascii"))

        def esperar(segundos):
            fin = time.monotonic() + segundos
            while True:
                enviar("HB " + grupo)
                for _ in range(128):
                    try:
                        paquete = sock.recv(2048)
                    except BlockingIOError:
                        break
                    recibir(paquete, grupo, energia, recibido)
                resto = fin - time.monotonic()
                if resto <= 0:
                    break
                time.sleep(min(resto, 0.075))
            if (len(recibido) != len(MAPA[grupo])
                    or time.monotonic() - min(recibido.values()) > 0.8):
                raise RuntimeError("Falta telemetría de SuperCollider")

        try:
            enviar("STOP")
            esperar(1)
            inicio = time.time_ns() // 1_000_000
            for paso in partitura(grupo, args.eventos, args.semilla, energia, inicio):
                voz = paso["voz"]
                print(paso, flush=True)
                if conf:
                    luz = voz
                    dmx(conf, voz, "oscuro")
                    esperar(conf["escenas"][voz - 1]["espera_s"])
                    dmx(conf, voz, "luz")
                    esperar(0.15)
                if "osc" in paso:
                    ruta, *datos = paso["osc"]
                    msg = OscMessageBuilder(address=ruta)
                    for dato in datos:
                        msg.add_arg(dato)
                    sock.sendto(msg.build().dgram, ("127.0.0.1", args.osc))
                else:
                    enviar(paso["serie"])
                    if usb.readline().strip() != f"ACK {paso['id']}".encode():
                        raise RuntimeError("Sin confirmación del Pico")
                esperar(1)
                if conf:
                    dmx(conf, voz, "oscuro")
                    luz = None
                esperar(paso["pausa_s"])
        finally:
            try:
                enviar("STOP")
            finally:
                if luz is not None:
                    dmx(conf, luz, "oscuro")
