# SuperCollider · Aliento

La interfaz de ocho voces se inicia desde [Aliento.scd](Aliento.scd). El [manual de operación](aire/README.md) incluye el ruteo de entradas, el procesamiento y la secuencia de motores.

## Configuración anterior con Pico RP2040

Los archivos A.scd, B.scd y C.scd corresponden a la instalación anterior con el octeto y los dos dúos. Esta variante usa salidas auxiliares independientes.

La señal del micrófono de contacto alimenta el banco de resonadores y controla la amplitud de los parciales. El timbre cambia durante el ataque y el decaimiento de cada cristal.

| Etapa | Procesamiento |
|---|---|
| Ataque | La señal directa conserva el ataque del excitador. |
| Cuerpo | La entrada alimenta seis resonadores `Ringz`. Los modos graves tienen tiempos de decaimiento más largos. |
| Serie armónica | La envolvente de cada banda controla un oscilador sinusoidal. Las frecuencias son múltiplos de la fundamental seleccionada. |
| Memoria | La energía reciente de cada banda reduce la ganancia de los modos dominantes. |
| Retorno físico | En A5 y A7, una ráfaga de ruido y la señal filtrada excitan el transductor. El piezo capta la vibración resultante. |

[voz.scd](voz.scd) contiene las definiciones de síntesis comunes a los tres grupos. [inicio.scd](inicio.scd) configura las voces, la mezcla y los mensajes OSC.

## Primera escucha

1. Seleccionar la interfaz y configurar JACK a 48 kHz en la Pi. Comprobar la asignación física de los canales de captura y reproducción. Mantener apagado el amplificador de excitación.
2. Con el servidor detenido, abrir [A.scd](A.scd), [B.scd](B.scd) o [C.scd](C.scd) en SuperCollider y evaluar el bloque completo. Esperar el mensaje de arranque en silencio. En una Pi sin IDE, ejecutar el archivo del grupo desde la consola, por ejemplo `sclang supercollider/A.scd`.
3. Iniciar la escucha a nivel bajo. Probar un contacto a la vez y evaluar las líneas por separado.

```supercollider
~master.set(\nivel, 0.1);
~voces[0].set(\directo, 0.4, \cuerpo, 0, \brillo, 0); // Sólo el contacto
~voces[0].set(\cuerpo, 0.22, \cola, 2.1);            // Resonancias
~voces[0].set(\raiz, 196, \brillo, 0.38);             // Armónicos
~silencio.value;                                      // Silencio de sala y envíos
```

Para afinar cada voz, grabar un golpe aislado por cristal. Identificar seis picos estables durante el decaimiento y descartar el ruido de la estructura. La frecuencia fundamental de la serie puede ser distinta del primer modo del cristal. Los valores siguientes son ejemplos en Hz.

```supercollider
~voces[0].setn(\modos, [396, 662, 943, 1472, 2130, 3011]);
~voces[0].set(\raiz, 198, \cola, 1.8);
```

Los índices de SuperCollider empiezan en cero. A5 corresponde a `~voces[4]` y A7 a `~voces[6]`. Al reiniciar se restablecen los valores de ejemplo. Para cambiar de grupo, detener el secuenciador, evaluar `~silencio.value` y ejecutar `s.quit`.

## Retorno de banco

Verificar el [cableado y las ganancias](../electronica/README.md) antes de activar el retorno. Probar un canal a la vez con el corte físico accesible. Cada disparo abre una ventana nominal de 975 ms. Esperar al cierre de la ventana antes del siguiente disparo. El valor de envío es ilustrativo.

```supercollider
~voces[4].set(\envio, 0.005); // A5, Line 3
~voces[4].set(\t_semilla, 1);
~voces[4].set(\envio, 0);
```

El nivel de sala y el de excitación se ajustan por separado. Si la envolvente de entrada supera 0.8, la alarma de la voz queda activa y bloquea su retorno. El secuenciador se detiene al recibir el aviso. Corregir la causa y reiniciar el servidor antes de rearmar. La alarma digital no sustituye el corte físico.

## Escucha sin hardware

- [Octeto en estéreo](octeto.mp3)
- [Dúo en mono](duo.mp3)

Las muestras se generaron con impulsos tonales sintéticos a 48 kHz. La prueba utiliza el mismo `SynthDef` de la instalación. Los archivos de escucha contienen únicamente la mezcla de sala. Para generar `demo-8.wav` y `demo-2.wav`, ejecutar `python3 pruebas/audio.py --guardar` desde la raíz del repositorio.
