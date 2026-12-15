"""Prueba offline con impulsos y tonos sintéticos. No abre la tarjeta de audio."""
import array
import math
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import wave

SR = 48000
ROOT = Path(__file__).resolve().parents[1]
APP = Path("/Applications/SuperCollider.app/Contents")
LANG = shutil.which("sclang") or str(APP / "MacOS/sclang")
SYNTH = shutil.which("scsynth") or str(APP / "Resources/scsynth")


def source(path, n):
    samples = array.array("h", [0]) * (SR * 11 * n)
    for k in range(8):
        start = int(SR * (0.25 + 0.84 * k))
        for i in range(SR // 2):
            t = i / SR
            y = sum(math.sin(2 * math.pi * f * t) * math.exp(-t * (13 + j * 7))
                    for j, f in enumerate([440 + k * 3, 703, 1061 + k * 8, 1447]))
            samples[(start + i) * n + k % n] = int(y * 3400)
    with wave.open(str(path), "wb") as w:
        w.setparams((n, 2, SR, 0, "NONE", ""))
        w.writeframes(samples.tobytes())


def check(d, n):
    out = n // 2 if n == 8 else 2
    source(d / "entrada.wav", n)
    subprocess.run([SYNTH, "-i", str(n), "-o", str(out), "-N", str(d / f"{n}.osc"),
                    str(d / "entrada.wav"), str(d / "salida.wav"), str(SR),
                    "WAV", "int16"], check=True, timeout=30, cwd=d)
    with wave.open(str(d / "salida.wav"), "rb") as w:
        assert w.getnchannels() == out
        data = array.array("h", w.readframes(w.getnframes()))
    channels = [data[i::out] for i in range(out)]

    def peak(i, a=0, b=8):
        return max(map(abs, channels[i][int(a * SR):int(b * SR)]))

    assert 20 < peak(0) < 20000
    assert peak(0, 0, 0.20) == 0
    assert peak(0, 6.85, 7.3) > 1  # La última entrada terminó en 6.63 s.
    if n == 8:
        assert 20 < peak(1) < 20000 and channels[0] != channels[1]
        assert peak(2) == peak(3) == 0
        assert peak(2, 8.1, 9.2) > 0 and peak(3, 8.1, 9.2) == 0
        assert peak(3, 9.3, 10.5) > 0 and peak(2, 9.3, 10.5) == 0
        assert peak(3, 10.4, 10.5) == 0
    else:
        assert peak(1) == 0
    print(n, "entradas. Picos de los primeros 8 s:", [peak(i) for i in range(out)])
    if "--guardar" in sys.argv:
        with wave.open(str(ROOT / f"demo-{n}.wav"), "wb") as w:
            w.setparams((2 if n == 8 else 1, 2, SR, 0, "NONE", ""))
            w.writeframes(array.array("h", (v for i, v in enumerate(data[:8 * SR * out])
                                             if i % out < (2 if n == 8 else 1))).tobytes())


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run([LANG, "-D", str(ROOT / "pruebas/partitura.scd"), tmp],
                       timeout=35, check=True, cwd=tmp)
        for group_size in (8, 2):
            check(Path(tmp), group_size)
