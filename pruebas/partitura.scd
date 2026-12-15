// Solo escribe eventos OSC. No arranca servidor ni controladores.
(
try {
    var carpeta = PathName(thisProcess.nowExecutingPath).pathOnly;
    var salida = thisProcess.argv[0];
    "../supercollider/voz.scd".loadRelative;
    if(~definiciones.size != 4) { Error("Faltan SynthDefs").throw };
    ["inicio", "A", "B", "C"].do { |archivo|
        var texto = File.readAllString(carpeta +/+ "../supercollider/" ++ archivo ++ ".scd");
        if(texto.compile.isNil) { Error("Error de sintaxis en " ++ archivo).throw };
    };
    [8, 2].do { |n|
        var eventos = ~definiciones.collect { |def| [0.0, [\d_recv, def.asBytes]] };
        n.do { |i|
            eventos = eventos.add([0.03, [\s_new, ~tipo.value(i), 100+i, 0, 1,
                \entrada, i, \bus, 16, \pan, ~pan.value(i, n), \raiz, ~raices[i]]]);
        };
        eventos = eventos.add([0.04, [\s_new, \sala, 200, 1, 1, \bus, 16,
            \nivel, 0.8, \estereo, (n == 8).asInteger]]);
        eventos = eventos.add([8.0, [0]]);
        if(n == 8) {
            eventos = eventos.add([8.1, [\n_set, 104, \envio, 0.05, \t_semilla, 1]]);
            eventos = eventos.add([9.3, [\n_set, 106, \envio, 0.05, \t_semilla, 1]]);
            eventos = eventos.add([10.6, [0]]);
        };
        eventos = eventos.add([if(n == 8) { 10.55 } { 7.95 }, [\g_freeAll, 1]]);
        Score(eventos).writeOSCFile(salida +/+ (n.asString ++ ".osc"));
    };
    "Partituras listas".postln;
    0.exit;
} { |err| err.reportError; 1.exit };
)
