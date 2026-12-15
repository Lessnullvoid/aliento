# Sintetizador simpático

Me interesa que la voz cambie con cada golpe y con la vibración que queda en el cristal. Uso el piezo como fuente sonora y también como control del timbre.

| Capa | Cómo trabaja |
|---|---|
| Ataque | Conservo parte de la señal del piezo para escuchar la acción física. |
| Cuerpo | Excito seis resonadores Ringz con la entrada real. Los modos graves tienen colas más largas. |
| Serie armónica | Sigo la amplitud de seis bandas del cristal. Cada una abre un seno distinto de la serie sobre la raíz elegida. |
| Memoria | La energía acumulada durante los últimos segundos reduce el peso de los modos dominantes y deja aparecer otros parciales. |
| Retorno físico | Sólo en A5 y A7 uso las bandas filtradas y una semilla de ruido breve. El contacto vuelve a captar lo que vibra en la pieza. |

En [voz.scd](voz.scd) están los grafos. En [inicio.scd](inicio.scd) conecto las voces, la mezcla y los mensajes OSC. Comparto las mismas definiciones para el dúo y el octeto.

## Primera escucha

1. Selecciono la interfaz y configuro JACK a 48 kHz en la Pi. Compruebo la asignación física de los canales de captura y reproducción. Mantengo apagado el amplificador de excitación.
2. Con el servidor detenido abro [A.scd](A.scd), [B.scd](B.scd) o [C.scd](C.scd) en SuperCollider y evalúo el bloque completo. Espero el mensaje de arranque en silencio. En una Pi sin IDE puedo iniciar el archivo con `sclang supercollider/A.scd` y evaluar las instrucciones en la consola.
3. Inicio la escucha a nivel bajo y pruebo un contacto a la vez. Evalúo las líneas de forma individual.

```supercollider
~master.set(\nivel, 0.1);
~voces[0].set(\directo, 0.4, \cuerpo, 0, \brillo, 0); // Sólo el contacto
~voces[0].set(\cuerpo, 0.22, \cola, 2.1);            // Resonancias
~voces[0].set(\raiz, 196, \brillo, 0.38);             // Armónicos
~silencio.value;                                      // Cierro sala y envíos
```

Para afinar, grabo un golpe aislado por cristal. Identifico seis picos estables durante el decaimiento y descarto el ruido de la estructura. Puedo elegir una raíz musical distinta del primer modo. Estos números son ilustrativos.

```supercollider
~voces[0].setn(\modos, [396, 662, 943, 1472, 2130, 3011]);
~voces[0].set(\raiz, 198, \cola, 1.8);
```

Los índices de SuperCollider empiezan en cero. A5 es `~voces[4]` y A7 es `~voces[6]`. Al reiniciar vuelven los valores de ejemplo. Para cambiar de grupo detengo primero el secuenciador, evalúo `~silencio.value` y después `s.quit`.

## Retorno de banco

Sólo después de verificar el [cableado y las ganancias](../electronica/README.md), con el corte físico accesible, ensayo un canal a la vez. El valor de envío es ilustrativo. Cada disparo abre una ventana nominal de 975 ms. Los disparos posteriores sólo deben llegar después de cerrarse la ventana.

```supercollider
~voces[4].set(\envio, 0.005); // A5, Line 3
~voces[4].set(\t_semilla, 1);
~voces[4].set(\envio, 0);
```

El nivel de sala y el de excitación se ajustan por separado. Una entrada con envolvente superior a 0.8 enclava la alarma de esa voz, bloquea su retorno y detiene el ejemplo de control cuando recibe el aviso. Corrijo la causa y reinicio el servidor antes de rearmar. La alarma digital no sustituye el corte físico.

## Escucha sin hardware

- [Octeto en estéreo](octeto.mp3)
- [Dúo en mono](duo.mp3)

Generé ambas muestras con impulsos tonales sintéticos a 48 kHz para escuchar el procesamiento. La prueba usa el mismo SynthDef de la instalación y omite los auxiliares en los archivos de escucha. Para reproducirla desde la raíz uso `python3 pruebas/audio.py --guardar`. Los WAV locales se generan con los nombres `demo-8.wav` y `demo-2.wav`.
