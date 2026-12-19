// sclang -D pruebas/aire.scd archivo.mp3 carpetaTemporal
(
var ruta = PathName(thisProcess.nowExecutingPath).pathOnly +/+ "../supercollider/aire/";
var args = thisProcess.argv;
var leer = { |archivo| thisProcess.interpreter.executeFile(ruta +/+ archivo) };
var sintetizador = leer.("espectro.scd");
var ritmo = leer.("euclides.scd");
var decodificar = leer.("archivo.scd");
try {
    (0..16).do { |k| (0..15).do { |r|
        var golpes = (0..15).select { |i| ritmo.value(i, k, r) };
        if(golpes.size != k) { Error("Número de pulsos incorrecto").throw };
        if(k > 0) {
            var saltos = golpes.collect { |i, j| (golpes.wrapAt(j+1) - i) % 16 };
            if((saltos.maxItem - saltos.minItem) > 1) { Error("Distribución desigual").throw };
        };
    } };
    (0..8).do { |n| sintetizador.value(n)[\defs].collect { |d| d.asBytes.size }.postln };
    decodificar.value(args[0], { |wav, dur|
        var dir=args[1];
        var crear = { |n, tiempo, archivo, medir=false|
            var sistema=sintetizador.(n);
            var eventos=sistema[\defs].collect { |d| [0,[\d_recv,d.asBytes]] };
            var controles=if(medir){ (nivel:0.25, mezcla:1) }{ (nivel:0.45, mezcla:0.78) };
            var nodos=sistema[\mensajes].value(100,controles);
            if(n==0){ eventos=eventos.add([0.01,[\b_allocRead,0,wav,0,-1]]) };
            if(medir) {
                var prueba=SynthDef(\prueba,{
                    var niveles=In.kr(32,96).clump(12).collect { |r| r.last };
                    Out.ar(2,K2A.ar(niveles ++ [In.kr(2)/8]))
                });
                eventos=eventos.add([0,[\d_recv,prueba.asBytes]]);
                nodos=nodos.add([\s_new,\prueba,150,1,1]);
            };
            eventos=eventos.add([0.10] ++ nodos);
            eventos=eventos.add([tiempo+0.08,[\g_freeAll,1]]).add([tiempo+0.1,[0]]);
            Score(eventos).writeOSCFile(dir +/+ (archivo ++ ".osc"));
        };
        crear.(0,dur,"archivo");
        crear.(0,dur,"ataques",true);
        File.use(dir +/+ "temporal.txt","w",{ |f| f.write(wav) });
        (1..8).do { |n| crear.(n,7,"in" ++ n,true) };
        [dur,"s · 272 patrones y 9 configuraciones"].postln;
        0.exit;
    }, { |err| err.postln; 1.exit });
} { |err| err.reportError; 1.exit };
)
