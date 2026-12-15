"""Ritmo común. Sin --puerto no se abre ningún dispositivo."""
import argparse
import json
import random

from pico.mapa import MAPA


def evento(grupo, voz, eid, rng):
    tipo, canal = MAPA[grupo][voz - 1]
    salida = [1, 2] if grupo == "A" else [1]
    accion = dict(grupo=grupo, voz=voz, id=eid, tipo=tipo, main=salida,
                  cristal={"A": 0, "B": 8, "C": 10}[grupo] + voz)
    if grupo == "A":
        accion["posicion_dmx"] = voz
    if tipo == "audio":
        accion.update(line=canal, osc=["/aliento/seed", grupo, voz])
    else:
        ms, intensidad = ((10, 100) if tipo == "golpe"
                          else (rng.randint(90, 180), rng.randint(40, 75)))
        accion.update(gp=canal, serie=f"E {grupo} {eid} {voz} {tipo} {ms} {intensidad}")
    return accion


def partitura(grupo, cantidad, semilla, energia, inicio=1):
    rng = random.Random(semilla)
    voces = list(range(1, len(MAPA[grupo]) + 1))
    anterior = None
    for eid in range(inicio, inicio + cantidad):
        pesos = [(0.23 if v == anterior else 1) / (1 + 20 * energia.get(v, 0))
                 for v in voces]
        voz = rng.choices(voces, weights=pesos)[0]
        accion = evento(grupo, voz, eid, rng)
        accion["pausa_s"] = round(rng.uniform(2.2, 5.5), 3)
        yield accion
        anterior = voz


def ejecutar(grupo=None):
    cli = argparse.ArgumentParser(description=__doc__)
    if grupo is None:
        cli.add_argument("grupo", choices=["B", "C"])
    cli.add_argument("--eventos", type=int, default=12)
    cli.add_argument("--semilla", type=int, default=23)
    cli.add_argument("--puerto", help="USB serie del Pico. Activa el modo físico")
    cli.add_argument("--luz", help="Perfil JSON medido de la cabeza de A")
    cli.add_argument("--osc", type=int, default=57120)
    args = cli.parse_args()
    grupo = grupo or args.grupo
    if args.eventos < 1:
        cli.error("Se requiere al menos un evento")
    if args.puerto:
        if bool(args.luz) != (grupo == "A"):
            cli.error("En vivo, --luz es obligatorio y exclusivo de A")
        from .vivo import tocar
        tocar(grupo, args, partitura)
        return
    energia = {}
    for paso in partitura(grupo, args.eventos, args.semilla, energia):
        print(json.dumps(paso, ensure_ascii=False))
        for voz in energia:
            energia[voz] *= 0.7
        energia[paso["voz"]] = 0.08  # sustituto de la medición para ensayar el ritmo
