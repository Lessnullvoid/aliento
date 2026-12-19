"""Verificación de audio con SuperCollider en modo no interactivo. Sin puertos físicos."""
import array
import math
from pathlib import Path
import shutil
import subprocess
import tempfile
import wave

BASE = Path(__file__).resolve().parents[1]
APP = Path("/Applications/SuperCollider.app/Contents")
SC = shutil.which("sclang") or APP / "MacOS/sclang"
SYNTH = shutil.which("scsynth") or APP / "Resources/scsynth"
SR = 48000


def escribir(path, canales, impactos):
    muestras = array.array("h", [0]) * (SR * 7 * canales)
    for inicio, canal in impactos:
        for i in range(SR // 5):
            x = 12000 * math.exp(-i / 4400) * math.sin(2 * math.pi * 1980 * i / SR)
            muestras[(int(inicio * SR) + i) * canales + canal] = int(x)
    with wave.open(str(path), "wb") as w:
        w.setparams((canales, 2, SR, 0, "NONE", ""))
        w.writeframes(muestras.tobytes())


def render(dir_, nombre, entradas=0, ruta="_"):
    out = dir_ / "prueba.wav"
    # Dos canales de escucha, ocho medidores de voz y el selector de ataque.
    subprocess.run([SYNTH, "-i", str(entradas), "-o", "11", "-m", "65536", "-N",
                    dir_ / (nombre + ".osc"), ruta, out, "48000", "WAV", "int16"],
                   check=True, stdout=subprocess.DEVNULL, timeout=30)
    with wave.open(str(out), "rb") as w:
        assert w.getnchannels() == 11
        datos = array.array("h", w.readframes(w.getnframes()))
    return [datos[i::11] for i in range(11)]


def probar(d):
    # Nueve ataques iguales. El noveno vuelve a la voz 1.
    tiempos = [0.35 + i * 0.62 for i in range(9)]
    archivo = d / "golpes.wav"
    escribir(archivo, 1, [(t, 0) for t in tiempos])
    subprocess.run([SC, "-D", "-u", "57149", BASE / "pruebas/aire.scd", archivo, d],
                   check=True, timeout=25)
    try:
        voces = render(d, "ataques")
        indices = [round(voces[10][int((t+0.25)*SR)]/4096) for t in tiempos]
        assert indices == [1,2,3,4,5,6,7,8,1], indices
        assert all(v[int(1.2*SR)] > 0 for v in voces[2:4])
        print("Archivo · secuencia", indices, "con superposición de colas")
        for n in range(1,9):
            # Activar sólo la última entrada. A los 2 s se activan todas.
            escribir(archivo, n, [(0.5,n-1)] + [(2,j) for j in range(n)])
            canales = render(d, "in" + str(n), n, archivo)
            assert all(max(map(abs,c[:SR//3])) == 0 for c in canales[:2])
            def activas(t):
                return [i+1 for i,c in enumerate(canales[2:10])
                        if max(c[int(SR*t):int(SR*(t+0.15))]) > 5]
            assert activas(0.65) == [n], (n,activas(0.65))
            assert activas(2.2) == list(range(1,n+1)), (n,activas(2.2))
            assert activas(2.75) == list(range(1,n+1)), "Cola truncada"
            assert canales[0] != canales[1]
            assert all(0 < max(map(abs,c[2*SR:3*SR])) < 24000 for c in canales[:2])
            print("Line In",n,"→",activas(0.65),"· suma",activas(2.2))
    finally:
        wav = Path((d / "temporal.txt").read_text())
        if wav.name.startswith("aliento_") and wav.suffix == ".wav":
            wav.unlink(missing_ok=True)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as carpeta:
        probar(Path(carpeta))
