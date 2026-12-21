// Ocho destinos independientes. Las filas sin IP no abren una sesión.
{
    var archivo = "ALIENTO_RED".getenv ? (Platform.userAppSupportDir +/+ "aliento-esp32.tsv");
    var leer, guardar, validar, numero, iniciar, detener, enviar, vigente, cerrarFila;
    var conexiones, reloj, escucha, version=0;

    numero = { |s, max|
        (s.size > 0) and: { s.size <= max } and: { s.every(_.isDecDigit) }
            and: { s.asInteger.asString == s }
    };
    // Se valida el conjunto completo antes de enviar el primer latido.
    validar = { |tabla|
        var vistos=Set.new;
        tabla.collect { |fila|
            var ip=fila[0], puerto=fila[1], partes=ip.split($.);
            var clave=ip ++ ":" ++ puerto, error;
            if(ip.size > 0) {
                if((partes.size==4) and: {
                    partes.every { |s| numero.(s,3) and: { s.asInteger<=255 } }
                } and: { partes.first.asInteger.inclusivelyBetween(1,223) }
                and: { partes.last.asInteger<255 }) {
                    if(vistos.includes(clave)) { error="Destino repetido" };
                    vistos.add(clave);
                } { error="IP no válida" }
            };
            if((numero.(puerto,5) and: { puerto.asInteger.inclusivelyBetween(1024,65535) }).not) {
                error="Puerto no válido"
            };
            error
        }
    };
    leer = {
        var tabla=Array.fill(8, { ["","9000"] });
        if(File.exists(archivo)) {
            var filas=File.readAllString(archivo).split($\n);
            if(filas.size!=8) { Error("Se requieren ocho filas").throw };
            tabla=filas.collect { |linea,i|
                var campos=linea.split($\t);
                if((campos.size!=3) or: { campos[0]!=(i+1).asString }) {
                    Error("Fila de red incorrecta").throw
                };
                [campos[1],campos[2]]
            };
        };
        tabla
    };
    guardar = { |tabla|
        var contenido=tabla.collect { |fila,i| [i+1,fila[0],fila[1]].join("\t") }.join("\n");
        if(File.exists(archivo.dirname).not) { File.mkdir(archivo.dirname) };
        File.use(archivo, "w", { |f| f.write(contenido) });
        if(File.readAllString(archivo)!=contenido) { Error("Error de escritura").throw };
    };
    vigente = { |c| c.notNil and: { Main.elapsedTime - c[\ultimo] < 0.45 } };
    cerrarFila = { |i|
        var c=conexiones[i];
        conexiones[i]=nil;
        if(c.notNil) { try { c[\addr].sendMsg('/aliento/stop',c[\id]) } { nil } }
    };
    detener = {
        version=version+1;
        reloj !? { reloj.stop; reloj=nil };
        escucha !? { escucha.free; escucha=nil };
        conexiones !? { conexiones.size.do(cerrarFila); conexiones=nil };
    };
    enviar = { |i,ruta ... argumentos|
        var c=if(conexiones.notNil and: { i < conexiones.size }) { conexiones[i] };
        if(vigente.(c) or: { c.notNil and: { ruta=='/aliento/corte' } }) {
            try { c[\addr].sendMsg(ruta,c[\id],*argumentos) } { cerrarFila.(i) }
        }
    };
    iniciar = { |tabla,notificar|
        var inicio=Main.elapsedTime, token, estados, anterior;
        detener.value;
        token=version;
        conexiones=tabla.collect { |fila,i|
            if(fila[0].size>0) {
                (addr: NetAddr(fila[0],fila[1].asInteger), id: (100000000.rand*8)+i+1, ultimo: -100)
            }
        };
        escucha=OSCFunc({ |m,t,origen|
            conexiones.do { |c|
                if(c.notNil and: { c[\addr].addr==origen.addr } and: { c[\addr].port==origen.port } and: { c[\id]==m[1] }) {
                    c[\ultimo]=Main.elapsedTime
                }
            }
        }, '/aliento/ok');
        reloj=Routine({
            while { token==version } {
                estados=conexiones.collect { |c,i|
                    if(c.isNil) {
                        if(tabla[i][0].isEmpty) { \vacio } { \perdido }
                    } {
                        var limite=if(c[\ultimo]<0) { inicio+1.5 } { c[\ultimo]+0.72 };
                        if(Main.elapsedTime>limite) {
                            cerrarFila.(i); \perdido
                        } {
                            try {
                                c[\addr].sendMsg('/aliento/hb',c[\id]);
                                if(vigente.(c)) { \activo } { \espera }
                            } { cerrarFila.(i); \perdido }
                        }
                    }
                };
                if(estados!=anterior) {
                    var copia=estados;
                    { if(token==version) { notificar.(copia) } }.defer;
                    anterior=estados
                };
                0.15.wait
            }
        }).play(SystemClock)
    };
    (activa:{ conexiones.notNil }, leer:leer, guardar:guardar, validar:validar, iniciar:iniciar, detener:detener, enviar:enviar)
}
