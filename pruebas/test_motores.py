import unittest

from pythonosc.osc_message_builder import OscMessageBuilder
from pythonosc.osc_message import OscMessage
from esp32.motores import Banco


def osc(ruta, *valores):
    mensaje = OscMessageBuilder(address="/aliento/" + ruta)
    for valor in valores:
        mensaje.add_arg(valor)
    return mensaje.build().dgram


class Motores(unittest.TestCase):
    def setUp(self):
        self.b = Banco()
        self.addr = ("127.0.0.1", 57120)
        respuesta = self.b.recibir(osc("hb", 23), self.addr, 0)
        self.assertEqual(OscMessage(respuesta).params, [23])

    def avanzar(self, ms):
        self.b.avanzar(ms, lambda a, b: a - b)

    def test_ocho_canales_y_barrido(self):
        for i in range(8):
            self.b.recibir(osc("motor",23,1,i+1,i%2,30,280,301),self.addr,0)
        self.avanzar(0)
        self.assertTrue(all(self.b.bobinas))
        for ms in range(1,151):
            self.avanzar(ms)
        self.assertNotEqual(self.b.fase[0], self.b.fase[1])
        self.assertEqual(self.b.fase[0], 4)
        self.b.recibir(osc("corte",23,3),self.addr,151)
        self.assertEqual(self.b.bobinas[2], 0)
        self.assertTrue(self.b.bobinas[3])
        self.avanzar(301)
        self.assertFalse(any(self.b.bobinas))

    def test_paro_y_perdida(self):
        for parada in [False, True]:
            self.b.recibir(osc("hb", 23), self.addr, 0)
            self.b.recibir(osc("motor",23,1,1,1,280,30,16000),self.addr,0)
            self.avanzar(100)
            self.assertTrue(self.b.bobinas[0])
            if parada:
                self.b.recibir(osc("stop",23), self.addr, 105)
            else:
                self.avanzar(550)
            self.assertFalse(any(self.b.bobinas))

    def test_limites_y_duplicados(self):
        for valores in [(0,1,80,200,40), (1,1,281,200,40),
                        (1,0,80,80,0), (1,1,80,281,100), (1,0,80,80,16001)]:
            self.b.recibir(osc("motor",23,1,*valores), self.addr, 0)
        self.assertFalse(any(self.b.eventos))
        mensaje = osc("motor",23,1,2,0,100,100,150)
        self.b.recibir(mensaje,self.addr,0)
        self.b.recibir(mensaje,self.addr,120)
        self.avanzar(155)
        self.assertFalse(any(self.b.eventos))
