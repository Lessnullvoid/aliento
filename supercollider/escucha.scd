// Inicio autónomo con archivo opcional y posición en segundos.
(
var args=thisProcess.argv, archivo=args[0], desde=(args[1] ? "0").asFloat.max(0);
var ruta=PathName(thisProcess.nowExecutingPath).pathOnly +/+ "Aliento.scd";
var a;
thisProcess.interpreter.executeFile(ruta);
a=~alientoUI;
if(a.isNil) { 1.exit };
a[\ventana].view.onClose_({ a[\cerrar].value; { 0.exit }.defer(1.0) });
if(archivo.notNil) {
    a[\abrir].value(archivo);
    Routine({
        var t=0;
        while { a[\listo].value.not and: { t < 300 } } { 0.1.wait; t=t+1 };
        if(a[\listo].value) {
            a[\posicion].value(nil,926 * (desde / a[\duracion].value).clip(0,0.999));
            if(args[2] != "pausa") { a[\audio].valueAction_(1) } {
                [a[\estado].string, desde, "s", a[\voces].size, "voces"].postln
            };
        }
    }).play(AppClock);
};
)
