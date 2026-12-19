// Evaluar el bloque completo. El audio y el envío OSC arrancan detenidos.
(
var dir = PathName(thisProcess.nowExecutingPath).pathOnly +/+ "aire/";
var leer = { |nombre| thisProcess.interpreter.executeFile(dir +/+ nombre) };
var grafo = leer.("espectro.scd"), euclides = leer.("euclides.scd"), convertir = leer.("archivo.scd");
var fondo = Color.fromHexString("#F6F6F5"), panel = Color.fromHexString("#E6E6E4");
var texto = Color.fromHexString("#171717"), gris = Color.fromHexString("#555555");
var naranja = Color.fromHexString("#F05715"), acento = Color.fromHexString("#D32B22");
var linea = Color.fromHexString("#C9C9C7"), rojo = Color.fromHexString("#B9201B");
var grafito = Color.fromHexString("#151515"), humo = Color.fromHexString("#AFAFAF");
var w, ui, tipo, etiqueta, boton, caja, menu, lineaH, mando, reloj, formato;
var etiquetaCanales, fuente, cargar, entradas, dispositivo, destino, audio, aviso, estado, visor, progreso, medidor;
var botonRitmo, botonRed, direccion, puerto, bpm, grilla, redInfo, todo, stopRed, stopRitmo, parar;
var actualizar, abrir, borrar, preparar, reproducir, cerrar, fallo, detenerAudio, fuentes, destinos;
var padre, baseY=0, zonaV, zonaM, barras, controles, tabV, tabM, cambiar, ajustar;
var bancoBase=grafo.(0), config=bancoBase[\ajustes].collect(_.copy), sintetizadores=[], lector;
var umbralUI, tituloUmbral, modular;
var datos = 0 ! 24, ruta, duracion = 0, posicion = 0, nombreArchivo = "Seleccionar MP3 o WAV";
var cargando = false, activo = false, vivo = true, servidor, voz, buffer, listener, generacion = 0;
var parametros = (ciclo: 13, cola: 12, mezcla: 0.78, nivel: 0.25, sensibilidad: 1.0, umbral: -38);
var paso = -1, hilos, pulso, compas, filas, reja, armar, recepcion, enviar;
var enlace, ultimo = -100, secuencia = 0, sesion, cmd, tempo, fijar;
var frecuencias = [220, 1190, 1980, 2300, 2550, 2750, 3050, 3330, 3900, 4650, 5300];
var nombre = "Aliento";
if(~alientoUI.notNil) { ~alientoUI[\cerrar].value };
ui = IdentityDictionary.new;
~alientoUI = ui;
w = Window(nombre, Rect(0, 0, 980, 710).center_(Window.screenBounds.center), false).background_(fondo);
ui[\ventana] = w; padre=w;
tipo = { |size=13, bold=false| Font(Font.defaultSansFace, size, bold) };
etiqueta = { |x, y, ancho, alto, valor, size=13, color, negrita=false, align=\left|
    StaticText(padre, Rect(x,y-baseY,ancho,alto)).string_(valor).align_(align)
        .font_(tipo.(size,negrita)).stringColor_(color ? texto)
};
boton = { |x, y, ancho, alto, nombres, color, funcion|
    var tinta = color ? texto;
    Button(padre, Rect(x,y-baseY,ancho,alto)).font_(tipo.(13,true)).states_(
        nombres.collect { |s,i| if(i == 0) { [s,tinta,panel] } { [s,Color.white,tinta] } }
    ).action_(funcion)
};
caja = { |x,y,ancho,min,max,valor,accion|
    NumberBox(padre,Rect(x,y-baseY,ancho,23)).decimals_(0).clipLo_(min).clipHi_(max)
        .step_(1).scroll_step_(1).value_(valor).align_(\center).font_(tipo.(12))
        .background_(panel).normalColor_(texto).typingColor_(rojo).action_({ |b| accion.value(b.value.asInteger) })
};
menu = { |x,y,ancho,items|
    PopUpMenu(padre,Rect(x,y-baseY,ancho,28)).items_(items).font_(tipo.(13)).background_(panel).stringColor_(texto)
};
lineaH = { |y| StaticText(padre,Rect(27,y-baseY,926,1)).background_(linea) };
formato = { |seg| (seg.div(60).asInteger.asString.padLeft(2,"0")) ++ ":" ++ ((seg%60).asInteger.asString.padLeft(2,"0")) };
etiqueta.(27,12,164,42,"Aliento",30,texto,true);
etiqueta.(163,20,350,34,"Vidrio soplado    /    Síntesis aditiva",14,gris);
estado = etiqueta.(525,21,266,26,"Audio detenido",13,gris,false,\right);
todo = boton.(810,17,143,32,["Detener todo"],rojo,{ parar.value });
lineaH.(62);
fuentes = ["Sistema"] ++ (try { ServerOptions.inDevices ? [] } { [] });
destinos = ["Sistema"] ++ (try { ServerOptions.outDevices ? [] } { [] });
etiqueta.(27,72,110,18,"FUENTE",11,gris,true);
fuente = menu.(27,94,115,["Line In", "Archivo"]);
etiqueta.(154,72,224,18,"ENTRADA",11,gris,true);
dispositivo = menu.(154,94,224,fuentes);
cargar = boton.(154,94,224,28,["Abrir MP3 o WAV…"],texto,{ Dialog.openPanel({ |path| abrir.value(path) }) });
etiquetaCanales = etiqueta.(391,72,104,18,"CANALES",11,gris,true);
entradas = menu.(391,94,104,(1..8).collect { |i| if(i==1) { "1" } { "1 – " ++ i } });
tituloUmbral = etiqueta.(391,72,110,18,"UMBRAL dB",11,gris,true);
umbralUI = caja.(391,96,103,-65,-18,-38,{ |v| modular.(\umbral,v) });
etiqueta.(508,72,259,18,"SALIDA   /   ESTÉREO",11,gris,true);
destino = menu.(508,94,259,destinos);
audio = boton.(782,93,171,30,["Iniciar audio","Parar audio"],texto,{ |b|
    if(b.value == 1) { reproducir.value } { detenerAudio.value }
});
aviso = etiqueta.(28,127,737,23,"",12,gris);
reloj = etiqueta.(767,127,185,23,"",12,texto,false,\right);
visor = UserView(w,Rect(27,156,805,117)).background_(grafito).drawFunc_({
    var xs = 11.collect { |i| 42 + (72*i) };
    xs.do { |x,i|
        Pen.strokeColor = Color.gray(0.25); Pen.width = 0.65; Pen.line(x@14,x@88); Pen.stroke;
        Pen.stringCenteredIn(frecuencias[i].asString,Rect(x-30,91,60,21),tipo.(11),humo);
    };
    6.do { |j|
        var prev = 0@86;
        Pen.width = if(j==0){1.85}{1};
        Pen.strokeColor = Color.fromHexString("#FF692B").alpha_(1 - (j*0.145));
        Pen.moveTo(prev);
        xs.do { |x,i|
            var alt = (datos[i+4].max(0).sqrt * 88).clip(0,70) * (1-(j*0.14));
            var pos = x@(86 - alt);
            Pen.curveTo(pos, (prev.x+25)@prev.y, (x-25)@pos.y);
            prev = pos;
        };
        Pen.curveTo(805@86,786@prev.y,790@86); Pen.stroke;
    };
    Pen.stringAtPoint("MODOS    /    Hz",11@6,tipo.(10,true),humo);
});
medidor = UserView(w,Rect(839,156,114,117)).background_(grafito).drawFunc_({
    ["IN","L","R"].do { |titulo,i|
        var x = 14+(33*i), nivel = datos[i+1].max(0.0001).ampdb.linlin(-60,0,0,1);
        Pen.fillColor = Color.gray(0.26); Pen.fillRect(Rect(x,13,19,73));
        Pen.fillColor = if(nivel > 0.95) { Color.red } { if(i==0){naranja}{Color.fromHexString("#FF4936")} };
        Pen.fillRect(Rect(x,86-(73*nivel),19,73*nivel));
        Pen.stringCenteredIn(titulo,Rect(x-5,91,29,21),tipo.(11),humo);
    };
});
progreso = UserView(w,Rect(27,274,926,15)).drawFunc_({
    Pen.fillColor = linea; Pen.fillRect(Rect(0,6,926,3));
    if(fuente.value==1) {
        Pen.fillColor = naranja; Pen.fillRect(Rect(0,6,posicion*926,3));
        Pen.fillOval(Rect((posicion*918),3,8,8))
    }
});
fijar = { |v,x|
    if((fuente.value == 1) and: { ruta.notNil }) {
        posicion = (x/926).clip(0,0.999);
        lector !? { lector.set(\inicio,posicion,\t_buscar,1) };
        progreso.refresh;
        reloj.string = formato.(posicion*duracion) ++ "   /   " ++ formato.(duracion)
    }
};
progreso.mouseDownAction_(fijar).mouseMoveAction_(fijar);
modular = { |clave,valor|
    parametros[clave]=valor;
    if([\sensibilidad,\umbral].includes(clave)) {
        lector !? { lector.set(clave,valor) }
    } {
        if([\ciclo,\cola].includes(clave)) {
            sintetizadores.do { |sint| sint.set(clave,valor) }
        } {
            voz !? { voz.set(clave,valor) }
        }
    }
};
mando = { |x,clave,titulo,minimo,maximo,unidad,escala=1,precision=1|
    var ancho = 168, v, actualizarValor, control;
    etiqueta.(x,293,106,23,titulo,13,texto,true);
    v = etiqueta.(x+95,293,73,23,"",12,texto,false,\right);
    actualizarValor = { v.string = (parametros[clave]*escala).round(precision).asString ++ unidad };
    control = UserView(w,Rect(x,316,ancho,23)).drawFunc_({
        var p = parametros[clave].linlin(minimo,maximo,5,ancho-5);
        Pen.fillColor = linea; Pen.fillRect(Rect(0,10,ancho,3));
        Pen.fillColor = texto; Pen.fillRect(Rect(0,10,p,3)); Pen.fillOval(Rect(p-5,6,10,10));
    });
    control.mouseDownAction_({ |obj,px|
        modular.(clave,px.linlin(5,ancho-5,minimo,maximo));
        actualizarValor.value; obj.refresh
    });
    control.mouseMoveAction_(control.mouseDownAction);
    actualizarValor.value
};
mando.(27,\sensibilidad,"Entrada",0.1,8," ×",1,0.1);
mando.(216,\ciclo,"Respiración",4,40," s",1,0.1);
mando.(405,\cola,"Cola",1,36," s",1,0.1);
mando.(594,\mezcla,"Síntesis",0,1," %",100);
mando.(783,\nivel,"Salida",0,1," %",100);
lineaH.(351);
// Dos vistas excluyentes. El transporte y el estado de OSC siempre quedan visibles.
tabV = boton.(27,363,143,30,["Voces espectrales","Voces espectrales"],texto,{ cambiar.(true) });
tabM = boton.(175,363,153,30,["Motores   /   8","Motores   /   8"],texto,{ cambiar.(false) });
etiqueta.(370,364,43,28,"BPM",12,gris,true);
tempo = 48;
bpm = caja.(414,366,68,16,160,tempo,{ |x| tempo=x });
botonRitmo = boton.(500,363,158,30,["Iniciar patrón","Parar patrón"],texto,{ |b|
    if(b.value==1) { compas.value } { stopRitmo.value }
});
redInfo = etiqueta.(665,362,288,30,"Simulación local",13,gris,false,\right);
baseY=397; padre=CompositeView(w,Rect(0,397,980,313)).background_(fondo); zonaM=padre;
[["CANAL",27],["PULSOS",95],["GIRO",165],["GESTO",226],["INICIO",334],["FIN",413],["DUR. ms",488]].do { |e|
    etiqueta.(e[1],400,68,23,e[0],11,gris,true,\center)
};
16.do { |i| etiqueta.(569+(i*24),400,22,23,(i+1).asString,11,gris,true,\center) };
filas = Array.fill(8, { |i|
    var y = 425+(i*29);
    var fila = (activo: true, pulsos: [3,5,2,7,3,4,5,2][i], giro: [0,2,6,1,7,3,5,11][i],
        modo: (i%3==1).asInteger, inicial: if(i%3==1){30}{80+(20*i)},
        final: 280, ms: if(i%3==1){1200}{140});
    var titulo = "0" ++ (i+1), fin;
    boton.(29,y,64,23,[titulo,titulo],texto,{ |b|
        fila[\activo] = b.value==1;
        if(b.value==0) { enviar.('/aliento/corte', i+1) };
        grilla.refresh
    }).value_(1);
    caja.(101,y,56,0,16,fila[\pulsos],{ |v| fila[\pulsos]=v; grilla.refresh });
    caja.(170,y,55,0,15,fila[\giro],{ |v| fila[\giro]=v; grilla.refresh });
    boton.(236,y,91,23,["Pulso","Barrido"],texto,{ |b|
        fila[\modo]=b.value; fin.visible=(b.value==1); grilla.refresh
    }).value_(fila[\modo]);
    caja.(338,y,65,30,280,fila[\inicial],{ |v| fila[\inicial]=v });
    fin = caja.(413,y,65,30,280,fila[\final],{ |v| fila[\final]=v });
    fin.visible=(fila[\modo]==1);
    caja.(489,y,68,40,16000,fila[\ms],{ |v| fila[\ms]=v });
    fila
});
reja = { |f,i| f[\activo] and: { euclides.value(i,f[\pulsos],f[\giro]) } };
grilla = UserView(padre,Rect(569,28,384,232)).drawFunc_({
    filas.do { |f,j|
        var color = if(f[\modo]==1){acento}{naranja};
        16.do { |i|
            var x=i*24, y=j*29;
            Pen.fillColor = if(paso==i){grafito}{if(i%4==0){panel}{fondo}};
            Pen.addRoundedRect(Rect(x+1,y,22,23),4,4); Pen.fill;
            if(reja.(f,i)) {
                Pen.fillColor = if(paso==i){Color.white}{color};
                if(f[\modo]==1) {
                    Pen.addRoundedRect(Rect(x+5,y+8,14,7),3.5,3.5); Pen.fill
                } { Pen.fillOval(Rect(x+7,y+7,10,10)) };
            } {
                Pen.fillColor = if(paso==i){gris}{linea};
                Pen.fillOval(Rect(x+10,y+10,4,4))
            }
        }
    }
});
lineaH.(663);
etiqueta.(28,671,117,28,"ESP32   /   OSC",12,gris,true);
direccion = TextField(padre,Rect(153,276,160,24)).string_("192.168.1.50")
    .background_(panel).stringColor_(texto).font_(tipo.(13));
puerto = caja.(326,673,75,1024,65535,9000,{});
botonRed = boton.(416,670,164,30,["Activar OSC","Desactivar OSC"],texto,{ |b|
    if(b.value==1){armar.value}{stopRed.value}
});
etiqueta.(586,671,366,28,"Inicio y fin en pasos/s    /    Duración en ms",12,gris,false,\right);
padre=CompositeView(w,Rect(0,397,980,313)).background_(fondo);
zonaV=padre;
[["VOZ",28,68],["TIMBRE",107,147],["SEMITONOS",266,87],["CENTS",365,78],
    ["PAN L / R",454,81],["NIVEL %",546,80],["ACTIVIDAD",642,303]].do { |e|
    etiqueta.(e[1],400,e[2],23,e[0],11,gris,true,\center)
};
ajustar = { |i,clave,valor|
    config[i][clave]=valor;
    if(i < sintetizadores.size) { sintetizadores[i].set(clave,valor) }
};
controles=Array.fill(8, { |i|
    var y=425+(i*29), f=config[i], titulo="0" ++ (i+1), lista;
    var selector, numero;
    selector=menu.(105,y-2,151,bancoBase[\nombres]).value_(i).action_({ |b| ajustar.(i,\timbre,b.value) });
    numero={ |x,ancho,clave,lo,hi|
        caja.(x,y,ancho,lo,hi,f[clave],{ |v| ajustar.(i,clave,v) })
    };
    lista=[
        boton.(29,y,66,23,[titulo,titulo],texto,{ |b| ajustar.(i,\habilitada,b.value) }).value_(1),
        selector,numero.(270,80,\tono,-24,24),numero.(365,78,\cents,-50,50),
        numero.(454,81,\panorama,-100,100),numero.(546,80,\volumen,0,100)
    ];
    lista
});
barras=UserView(padre,Rect(642,28,311,232)).drawFunc_({
    8.do { |i|
        var y=i*29, nivel=datos[i+15].max(0.0001).ampdb.linlin(-60,0,0,1);
        var disponible=(fuente.value==1) or: { i<=entradas.value };
        var foco=(fuente.value==1) and: { datos[23].round==(i+1) } and: { datos[1]>0.0035 };
        Pen.fillColor=if(disponible){linea}{panel}; Pen.fillRect(Rect(4,y+9,282,5));
        if(disponible) {
            Pen.fillColor=if(foco){acento}{naranja};
            Pen.fillRect(Rect(4,y+9,nivel*282,5));
            if(foco or: { (fuente.value==0) and: { nivel>0.1 } }) {
                Pen.fillOval(Rect(296,y+7,9,9))
            };
        };
    }
});
lineaH.(663);
etiqueta.(28,671,757,28,"Afinación en semitonos y cents    /    Panorama de −100 a +100    /    El número silencia la voz",12,gris);
boton.(800,670,153,30,["Restablecer voces"],texto,{
    8.do { |i|
        var inicial=bancoBase[\ajustes][i];
        [\habilitada,\timbre,\tono,\cents,\panorama,\volumen].do { |clave,j|
            controles[i][j].value=inicial[clave]; ajustar.(i,clave,inicial[clave])
        };
    }
});
cambiar={ |verVoces|
    zonaV.visible=verVoces; zonaM.visible=verVoces.not;
    tabV.value=verVoces.asInteger; tabM.value=verVoces.not.asInteger;
};
cambiar.value(true);
enviar = { |rutaOSC ... args| enlace !? { enlace.sendMsg(rutaOSC,sesion,*args) } };
stopRed = { |razon|
    enviar.('/aliento/stop');
    enlace = nil; ultimo = -100;
    pulso !? { pulso.stop; pulso=nil };
    recepcion !? { recepcion.free; recepcion=nil };
    if(vivo) {
        direccion.enabled=true; puerto.enabled=true; botonRed.value=0;
        redInfo.string = razon ? "Simulación local";
        redInfo.stringColor = if(razon.isNil) { gris } { rojo };
    };
};
armar = {
    var ip=direccion.string, partes=ip.split($.);
    if((partes.size==4) and: { partes.every { |v|
        (v.size>0) and: { v.size<=3 } and: { v.every(_.isDecDigit) } and: { v.asInteger<256 }
    } } and: { partes.last.asInteger < 255 } and: { partes.first.asInteger.inclusivelyBetween(1,223) }) {
        var inicio = Main.elapsedTime;
        enlace=NetAddr(ip,puerto.value.asInteger);
        sesion=1000000000.rand+1; secuencia=0;
        direccion.enabled=false; puerto.enabled=false;
        redInfo.string="Esperando al ESP32…"; redInfo.stringColor=acento;
        recepcion=OSCFunc({ |m|
            if(m[1]==sesion) { ultimo=Main.elapsedTime }
        }, '/aliento/ok', enlace);
        pulso=Routine({
            while { enlace.notNil } {
                if((Main.elapsedTime - inicio > 1.5) and: { Main.elapsedTime - ultimo > 0.72 }) {
                    { stopRed.("Sin respuesta · OSC apagado") }.defer;
                    1.wait
                } {
                    enviar.('/aliento/hb');
                    if(Main.elapsedTime - ultimo < 0.45) {
                        { if(vivo and: { enlace.notNil }) {
                            redInfo.string="ESP32 conectado"; redInfo.stringColor=texto
                        } }.defer
                    };
                    0.15.wait
                }
            }
        }).play(SystemClock);
    } { stopRed.("Dirección IP no válida") }
};
compas = {
    paso = -1;
    hilos = Routine({
        loop {
            var intervalo = 60.0 / tempo;
            paso = (paso+1)%16;
            if(enlace.notNil and: { Main.elapsedTime - ultimo < 0.45 }) {
                secuencia = (secuencia+1) % 2000000000;
                filas.do { |f,i|
                    if(reja.(f,paso)) {
                        enviar.('/aliento/motor',secuencia,i+1,f[\modo],f[\inicial],
                            if(f[\modo]==0){f[\inicial]}{f[\final]},f[\ms])
                    }
                };
            };
            { if(vivo) { grilla.refresh } }.defer;
            intervalo.wait;
        }
    }).play(SystemClock)
};
stopRitmo = {
    hilos !? { hilos.stop; hilos=nil };
    paso = -1;
    stopRed.value;
    if(vivo) { botonRitmo.value=0; grilla.refresh }
};
borrar = { |archivo| if(archivo.notNil and: { File.exists(archivo) }) { File.delete(archivo) } };
actualizar = {
    var archivo = fuente.value==1, libre = activo.not and: { cargando.not };
    cargar.visible=archivo; dispositivo.visible=archivo.not;
    [fuente,dispositivo,destino,cargar].do { |b| b.enabled=libre };
    entradas.visible=archivo.not; etiquetaCanales.visible=archivo.not;
    umbralUI.visible=archivo; tituloUmbral.visible=archivo;
    controles.do { |lista,i| lista.do { |item| item.enabled=archivo or: { i<=entradas.value } } };
    barras.refresh;
    entradas.enabled=libre and: { archivo.not };
    audio.enabled=cargando.not and: { archivo.not or: { ruta.notNil } };
    aviso.string=if(archivo) { nombreArchivo } { "Contacto   →   Previo Hi-Z   →   Line In   →   Síntesis   →   L / R" };
    reloj.string=if(archivo) { formato.(posicion*duracion) ++ "   /   " ++ formato.(duracion) } { "Entrada en vivo" };
    progreso.refresh;
};
fuente.action_(actualizar); entradas.action_(actualizar);
abrir = { |path|
    if(vivo and: { activo.not } and: { cargando.not }) {
        cargando=true; fuente.value=1; actualizar.value; estado.string="Leyendo archivo…";
        convertir.value(path,{ |wav,seg|
            if(vivo) {
                borrar.(ruta); ruta=wav; duracion=seg; posicion=0;
                nombreArchivo=PathName(path).fileName; cargando=false;
                estado.string="Archivo listo"; actualizar.value;
            } { borrar.(wav) }
        },{ |error|
            if(vivo) { cargando=false; actualizar.value; estado.string="Error de carga"; aviso.string=error }
        })
    }
};
detenerAudio = {
    var anterior=servidor, nodo=voz;
    generacion=generacion+1; activo=false;
    listener !? { listener.free; listener=nil };
    voz=nil; lector=nil; sintetizadores=[]; servidor=nil; buffer=nil;
    if(anterior.notNil) {
        if(anterior.serverRunning) {
            nodo !? { nodo.set(\puerta,0) };
            { anterior.quit; anterior.remove; nil }.defer(0.25);
        } {
            if(anterior.serverBooting.not) { anterior.remove }
        }
    };
    datos = 0 ! 24;
    if(vivo) {
        audio.value=0; estado.string="Audio detenido";
        visor.refresh; medidor.refresh; barras.refresh; actualizar.value;
    }
};
fallo = { |mensaje|
    detenerAudio.value;
    if(vivo) { estado.string="Audio no disponible"; aviso.string=mensaje };
};
preparar = { |srv,token,canales|
    var def, buf, comprobar, id, primero, mensajes;
    comprobar = { vivo and: { generacion==token } };
    if(comprobar.value) {
        try {
            def=grafo.value(canales);
            def[\defs].do { |d| d.send(srv) }; srv.sync;
            if(canales==0 and: { comprobar.value }) {
                buf=Buffer.read(srv,ruta); srv.sync;
                if(buf.numFrames.isNil or: { buf.numFrames<=0 }) { Error("Error de lectura del buffer").throw };
            };
            if(comprobar.value) {
                buffer=buf;
                primero=srv.nextNodeID;
                9.do { srv.nextNodeID };
                mensajes=def[\mensajes].value(primero,parametros,config,
                    if(buf.isNil){0}{buf.bufnum},posicion,srv.defaultGroup.nodeID);
                lector=Synth.basicNew(\alientoEntrada,srv,primero);
                sintetizadores=Array.fill(mensajes.size-2,{ |i|
                    Synth.basicNew(\alientoEspectral,srv,primero+1+i)
                });
                id=primero+9;
                voz=Synth.basicNew(\alientoSala,srv,id);
                srv.sendBundle(nil,*mensajes);
                listener=OSCFunc({ |m|
                    if(m[1]==id) {
                        var lectura=m.copyRange(3,26);
                        {
                            if(comprobar.value) {
                                datos=lectura;
                                if(canales==0) {
                                    posicion=datos[0];
                                    reloj.string=formato.(posicion*duracion) ++ "   /   " ++ formato.(duracion);
                                    progreso.refresh;
                                };
                                visor.refresh; medidor.refresh; barras.refresh
                            }
                        }.defer
                    }
                }, '/aliento/medidor',srv.addr);
                estado.string=if(canales==0){"Archivo en bucle"}{canales.asString ++ if(canales==1){" entrada"}{" entradas"} ++ "   /   L + R"};
            }
        } { |err| err.reportError; if(comprobar.value){fallo.("Revisar el archivo y la configuración de audio.")} }
    } {
        srv.quit; srv.remove
    }
};
reproducir = {
    var opciones=ServerOptions.new, token, srv;
    var canales=if(fuente.value==1) { 0 } { entradas.value+1 };
    if(activo.not and: { cargando.not } and: { (canales>0) or: { ruta.notNil } }) {
        generacion=generacion+1; token=generacion; activo=true;
        estado.string="Iniciando audio…"; actualizar.value;
        opciones.numInputBusChannels=canales; opciones.numOutputBusChannels=2;
        opciones.memSize=65536;
        opciones.blockSize=64;
        if(canales>0 and: { dispositivo.value>0 }) { opciones.inDevice=dispositivo.item };
        if(destino.value>0) { opciones.outDevice=destino.item };
        srv=Server(("vidrio" ++ UniqueID.next).asSymbol,NetAddr("127.0.0.1",NetAddr.langPort+1200+(token%300)),opciones);
        servidor=srv;
        srv.waitForBoot({ preparar.(srv,token,canales) }, 100, {
            if(vivo and: { generacion==token }) { fallo.("Comprobar la interfaz, el número de canales y la frecuencia de muestreo.") };
            srv.remove
        },AppClock)
    } { audio.value=activo.asInteger }
};
parar = { stopRitmo.value; detenerAudio.value };
cmd = { { if(vivo) { parar.value } }.defer };
CmdPeriod.add(cmd);
cerrar = {
    if(vivo) {
        vivo=false; CmdPeriod.remove(cmd); parar.value; borrar.(ruta);
        if(w.isClosed.not) { w.close };
        if(~alientoUI === ui) { ~alientoUI=nil };
    }
};
w.onClose_(cerrar);
ui.putAll((cerrar:cerrar, abrir:abrir, audio:audio, fuente:fuente, canales:entradas,
    ritmo:botonRitmo, osc:botonRed, ip:direccion, puerto:puerto, estado:estado,
    red:redInfo, parametros:parametros, filas:filas, detener:parar, posicion:fijar,
    voces:config, ajustar:ajustar, vista:cambiar, controles:controles, modular:modular,
    datos:{ datos }, duracion:{ duracion }, listo:{ ruta.notNil and: { cargando.not } }));
actualizar.value; w.front;
)
