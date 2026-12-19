# Lanzador de macOS

[Descargar Aliento para macOS](https://github.com/Lessnullvoid/aliento/releases/download/v0.1.0/Aliento-macOS.zip) · [Guía de operación](../supercollider/aire/README.md)

La aplicación incluye los archivos de síntesis e interfaz de esta versión. Al abrirla, el lanzador busca el intérprete `sclang` en `/Applications/SuperCollider.app` y en `~/Applications/SuperCollider.app`. Si lo encuentra, ejecuta `supercollider/escucha.scd` con el puerto de lenguaje 57148. La ventana abre con el audio detenido y OSC desactivado.

El paquete incluye una firma local ad hoc. No cuenta con certificado Developer ID ni notarización de Apple. Si macOS impide la apertura, se puede ejecutar [Aliento.scd](../supercollider/Aliento.scd) desde SuperCollider con sus módulos en la carpeta `aire`.

## Compilación

Se requieren las herramientas de línea de comandos de Xcode y `rsvg-convert` para generar los tamaños del icono. Ejecutar desde la raíz del repositorio.

```bash
./macos/crear.sh
codesign --verify --strict dist/Aliento.app
open dist/Aliento.app
```

[crear.sh](crear.sh) genera un ejecutable con arquitecturas arm64 y x86_64. El destino predeterminado es `dist`. Para generar otra copia se puede especificar una carpeta distinta como argumento. Cada cambio en los archivos .scd requiere volver a compilar el paquete para actualizar la copia interna.

El [lanzador de terminal](../Aliento.command) lee los archivos de trabajo del repositorio. Conserva los cambios de código guardados entre arranques y acepta una ruta de audio, el punto de inicio en segundos y la opción `pausa`.

```bash
./Aliento.command "$PWD/supercollider/octeto.mp3" 0 pausa
```
