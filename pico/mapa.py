# Mismo archivo en MicroPython y en el simulador de la Pi.
# Desde la voz 1. Cada par indica tipo de acción y GP o Line física.
MAPA = {
    "A": (("golpe", 2), ("motor", 5), ("golpe", 3), ("motor", 6),
          ("audio", 3), ("motor", 7), ("audio", 4), ("golpe", 4)),
    "B": (("motor", 5), ("golpe", 2)),
    "C": (("motor", 5), ("golpe", 2)),
}


def validar(grupo, texto):
    partes = texto.split()
    if len(partes) != 7 or partes[:2] != ["E", grupo]:
        raise ValueError("trama")
    identificador, voz, ms, potencia = [int(partes[i]) for i in (2, 3, 5, 6)]
    if not (0 < voz <= len(MAPA[grupo]) and identificador > 0):
        raise ValueError("id o voz")
    tipo, pin = MAPA[grupo][voz - 1]
    if tipo != partes[4] or tipo == "audio":
        raise ValueError("ruta")
    if tipo == "golpe" and not (1 <= ms <= 20 and potencia == 100):
        raise ValueError("golpe")
    if tipo == "motor" and not (1 <= ms <= 200 and 1 <= potencia <= 80):
        raise ValueError("motor")
    return identificador, tipo, pin, ms, potencia
