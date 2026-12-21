#!/bin/sh
# Raspberry Pi OS con escritorio y SuperCollider.
set -eu
cd "$(dirname "$0")"
# Comprobar el motor de audio antes de abrir la interfaz.
for programa in sclang scsynth; do
    if ! command -v "$programa" >/dev/null 2>&1; then
        echo "Falta $programa. Consultar INSTALACION.md." >&2
        exit 1
    fi
done
if ! command -v ffmpeg >/dev/null 2>&1; then
    echo "La lectura de archivos requiere FFmpeg. Line In sigue disponible." >&2
fi
exec sclang -D -u 57148 "$PWD/supercollider/escucha.scd" "$@"
