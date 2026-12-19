"""OSC binario para ocho motores. El reloj se expresa en milisegundos."""
import struct


def cadena(texto):
    return texto + bytes(4 - len(texto) % 4)


HB = cadena(b"/aliento/hb") + cadena(b",i")
OK = cadena(b"/aliento/ok") + cadena(b",i")
STOP = cadena(b"/aliento/stop") + cadena(b",i")
MOTOR = cadena(b"/aliento/motor") + cadena(b",iiiiiii")
CORTE = cadena(b"/aliento/corte") + cadena(b",ii")
FASES = (1, 3, 2, 6, 4, 12, 8, 9)
LIMITE = 550


class Banco:
    def __init__(self):
        self.fase = [0] * 8
        self.apagar()

    def apagar(self):
        self.origen = None
        self.sesion = 0
        self.latido = 0
        self.orden = [0] * 8
        self.eventos = [None] * 8
        self.bobinas = bytearray(8)

    def recibir(self, datos, origen, ahora):
        if datos.startswith(HB) and len(datos) == len(HB) + 4:
            sid, = struct.unpack(">i", datos[-4:])
            if sid > 0 and (self.origen is None or
                            (self.origen == origen and self.sesion == sid)):
                self.sesion, self.origen, self.latido = sid, origen, ahora
                return OK + datos[-4:]
            return
        if origen != self.origen or not self.sesion:
            return
        if datos == STOP + struct.pack(">i", self.sesion):
            self.apagar()
            return
        if datos.startswith(CORTE) and len(datos) == len(CORTE) + 8:
            sid, canal = struct.unpack(">ii", datos[-8:])
            if sid == self.sesion and 1 <= canal <= 8:
                self.bobinas[canal-1] = 0
                self.eventos[canal-1] = None
            return
        if len(datos) != len(MOTOR) + 28 or not datos.startswith(MOTOR):
            return
        sid, orden, canal, modo, inicio, fin, ms = struct.unpack(">iiiiiii", datos[-28:])
        if not (sid == self.sesion and 1 <= canal <= 8 and modo in (0, 1)
                and 30 <= inicio <= 280 and 40 <= ms <= 16000
                and 30 <= fin <= 280):
            return
        i = canal - 1
        if orden <= self.orden[i]:
            return
        self.orden[i] = orden
        # Un evento nuevo reinicia la envolvente y conserva la posición del eje.
        self.eventos[i] = [ahora, inicio, fin if modo else inicio, ms, ahora, 0]

    def avanzar(self, ahora, diferencia):
        if self.origen is None:
            return
        if diferencia(ahora, self.latido) >= LIMITE:
            self.apagar()
            return
        for i in range(8):
            evento = self.eventos[i]
            if evento is None:
                continue
            inicio, a, b, duracion, anterior, fraccion = evento
            t = diferencia(ahora, inicio)
            if t >= duracion or t < 0:
                self.eventos[i] = None
                self.bobinas[i] = 0
                continue
            # Interpolación lineal de velocidad en pasos por segundo.
            velocidad = a + (b - a) * t // (duracion - 1)
            fraccion += diferencia(ahora, anterior) * velocidad
            if fraccion >= 1000:
                self.fase[i] = (self.fase[i] + 1) % 8
                fraccion %= 1000
            evento[4], evento[5] = ahora, fraccion
            self.bobinas[i] = FASES[self.fase[i]]
