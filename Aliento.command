#!/bin/zsh
set -eu
cd "$(dirname "$0")"
for sc in /Applications/SuperCollider.app "$HOME/Applications/SuperCollider.app"; do
    if [[ -x "$sc/Contents/MacOS/sclang" ]]; then
        exec "$sc/Contents/MacOS/sclang" -D -u 57148 "$PWD/supercollider/escucha.scd" "$@"
    fi
done
print -u2 "Instalar SuperCollider.app en Aplicaciones para iniciar Aliento."
exit 1
