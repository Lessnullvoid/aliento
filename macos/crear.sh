#!/bin/bash
# Ensamblar sólo los recursos que utiliza el instrumento.
set -euo pipefail
cd "$(dirname "$0")/.."
destino="${1:-dist}"
mkdir -p "$destino"
temp="$(mktemp -d "$destino/.aliento.XXXXXXXX")"
app="$temp/Aliento.app"
rec="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$rec/supercollider/aire" "$temp/Aliento.iconset"
cp macos/Info.plist "$app/Contents/"
cp supercollider/{Aliento,escucha}.scd "$rec/supercollider/"
cp supercollider/aire/{archivo,espectro,euclides,red}.scd "$rec/supercollider/aire/"
for n in 16 32 128 256 512; do
    rsvg-convert -w "$n" -h "$n" macos/Aliento.svg -o "$temp/Aliento.iconset/icon_${n}x${n}.png"
    rsvg-convert -w "$((2*n))" -h "$((2*n))" macos/Aliento.svg -o "$temp/Aliento.iconset/icon_${n}x${n}@2x.png"
done
iconutil -c icns "$temp/Aliento.iconset" -o "$rec/Aliento.icns"
xcrun clang -Os -fobjc-arc -framework Cocoa -arch arm64 -arch x86_64 -mmacosx-version-min=12.0 \
    macos/Aliento.m -o "$app/Contents/MacOS/Aliento"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
if [[ -e "$destino/Aliento.app" ]]; then
    echo "La carpeta ya contiene Aliento.app. Elegir otra carpeta de destino." >&2
    exit 1
fi
mv "$app" "$destino/"
# El directorio temporal contiene exclusivamente los PNG generados en este paso.
for f in "$temp"/Aliento.iconset/icon_*.png; do unlink "$f"; done
rmdir "$temp/Aliento.iconset" "$temp"
echo "$destino/Aliento.app"
