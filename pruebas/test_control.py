import random
import unittest
from unittest.mock import patch, MagicMock
from types import SimpleNamespace
from pythonosc.osc_message_builder import OscMessageBuilder

from ejemplos.ritmo import evento, partitura
from ejemplos.vivo import recibir, perfil, tocar, OscMessage
from pico.mapa import MAPA, validar


def estado(g, v, alarma=0):
    m = OscMessageBuilder(address="/crystal/status")
    for x in (g, v, 0.25, alarma):
        m.add_arg(x)
    return m.build().dgram


class Pruebas(unittest.TestCase):
    def test_rutas(self):
        for g, mapa in MAPA.items():
            for v, (tipo, pin) in enumerate(mapa, 1):
                e = evento(g, v, 42, random.Random(v))
                self.assertEqual(e["main"], [1, 2] if g == "A" else [1])
                self.assertEqual("posicion_dmx" in e, g == "A")
                if tipo == "audio":
                    self.assertEqual((g, e["line"]), ("A", {5: 3, 7: 4}[v]))
                    self.assertNotIn("serie", e)
                else:
                    self.assertEqual(validar(g, e["serie"])[:3], (42, tipo, pin))
                    self.assertNotIn("osc", e)

    def test_rechazo(self):
        for trama in ("E B 1 1 golpe 15 100", "E A 1 5 audio 10 100",
                      "E A 1 1 golpe 21 100", "E A 1 6 motor 90 81",
                      "E A 1 0 motor 20 60", "E A 1 2 golpe 10 100"):
            with self.assertRaises(ValueError):
                validar("A", trama)
        with self.assertRaises(ValueError):
            perfil("ejemplos/luz.plantilla.json")

    def test_energia(self):
        energia, recibido = {}, {}
        recibir(estado("C", 1), "B", energia, recibido)
        self.assertFalse(energia)
        recibir(estado("B", 1), "B", energia, recibido)
        self.assertEqual(energia, {1: 0.25})
        with self.assertRaises(RuntimeError):
            recibir(estado("B", 1, 1), "B", energia, recibido)
        pasos = list(partitura("B", 500, 101, energia))
        self.assertLess(sum(p["voz"] == 1 for p in pasos), 180)

    def banco(self, g, ack=True):
        args = SimpleNamespace(puerto="virtual", eventos=1, semilla=3, luz="virtual", osc=57120)
        sock, usb = MagicMock(), MagicMock()
        pkts = iter(estado(g, i+1) for i in range(len(MAPA[g])))

        def leer(_):
            paquete = next(pkts, None)
            if not paquete:
                raise BlockingIOError
            return paquete

        sock.recv.side_effect = leer
        usb.readline.return_value = b"ACK 1\r\n" if ack else b"ERR\n"
        conf = {"escenas": [{"espera_s": 1}] * 8}
        def simular(*args):
            yield evento(g, 5 if g == "A" else 1, 1, random.Random(1)) | {"pausa_s": 1}
        with patch("ejemplos.vivo.socket.socket") as net, patch("ejemplos.vivo.serial.Serial") as port, \
                patch("ejemplos.vivo.perfil", return_value=conf), patch("ejemplos.vivo.dmx") as luz, \
                patch("builtins.print"):
            net.return_value.__enter__.return_value = sock
            port.return_value.__enter__.return_value = usb
            # Reloj virtual y entradas frescas durante cada espera.
            reloj = [0]
            def avanzar(t):
                nonlocal pkts
                reloj[0] += t
                pkts = iter(estado(g, i+1) for i in range(len(MAPA[g])))
            with patch("ejemplos.vivo.time.monotonic", side_effect=lambda: reloj[0]), \
                    patch("ejemplos.vivo.time.sleep", side_effect=avanzar):
                tocar(g, args, simular)
        self.assertEqual(usb.write.call_args.args[0], b"STOP\n")
        if g == "A":
            self.assertEqual([x.args[2] for x in luz.call_args_list], ["oscuro", "luz", "oscuro"])
            self.assertEqual(OscMessage(sock.sendto.call_args.args[0]).params, ["A", 5])
        else:
            luz.assert_not_called()
            sock.sendto.assert_not_called()

    def test_banco(self):
        for g in MAPA:
            self.banco(g)
        with self.assertRaises(RuntimeError):
            self.banco("B", False)
