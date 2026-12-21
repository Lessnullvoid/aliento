// ALIENTO · Índice de la interfaz
// 01 Fuentes y medidores   02 Motores y red   03 Voces   04 Ambiente
// 05 Sistema   06 Transporte OSC   07 Servidor de audio y cierre
// Para editar el sonido, consultar aire/espectro.scd, secciones 01 a 06.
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
var botonRitmo, botonRed, guardarRed, bpm, grilla, redInfo, todo, stopRed, stopRitmo, parar;
var actualizar, abrir, borrar, preparar, reproducir, cerrar, fallo, detenerAudio, fuentes, destinos;
var padre, baseY=0, zonaV, zonaM, barras, controles, tabV, tabM, cambiar, ajustar;
var bancoBase=grafo.(0), config=bancoBase[\ajustes].collect(_.copy), sintetizadores=[], generadores=[], lector;
var umbralUI, tituloUmbral, modular;
var datos = 0 ! 24, ruta, duracion = 0, posicion = 0, nombreArchivo = "Seleccionar MP3 o WAV";
var cargando = false, activo = false, vivo = true, servidor, voz, buffer, listener, generacion = 0;
var tabAmb, zonaAmb, estadoAmb, archivoAmb, controlesAmb, guardarAmb, cargarAmb;
var parametros = (ciclo: 13, cola: 12, mezcla: 0.88, nivel: 0.25, sensibilidad: 1.0, umbral: -38);
var paso = -1, hilos, compas, filas, armar, enviar;
var plan, vuelta=0, automatico=true, nuevo=false, generar, variacion, infoPatron;
var dibujar, calcular, editar, turnos, aplicarTurnos, mascara=1 ! 8;
var secuencia = 0, cmd, tempo, fijar;
var red=leer.("red.scd").value, tabRed, zonaRed, campos, iniciales, textoRed, actualizarRed, editarRed;
var validarRed, estadoFila, resumen, cortes=Array.newClear(8), errorLectura=false;
var frecuencias = [220, 1190, 1980, 2300, 2550, 2750, 3050, 3330, 3900, 4650, 5300];
var tituloPan, rotulosMono, tabSistema, zonaSistema, opcionesPerfil, aplicarPerfil, elegirPerfil, cambiarPerfil, estadoPerfil, nombrePerfil, rotuloSalida;
var gruposMotor=Array.newClear(8), gruposRed=Array.newClear(8), fines=Array.newClear(8), ayudaVoz;
var rutaPerfil=if("ALIENTO_RED".getenv.notNil) { "ALIENTO_RED".getenv ++ ".perfil" } {
    Platform.userAppSupportDir +/+ "aliento-sistema.txt"
};
var cristales=8, salidas=2, seleccion=8, errorPerfil=false, textoPerfil, rutaAudio;
var par=1, menuPar, preset, restablecer, clavePerfil, guardarVoces, cargarVoces, camposVoz=[\timbre,\tono,\cents,\panorama,\volumen];
var nombre = "Aliento";
if(File.exists(rutaPerfil)) {
    try {
        var guardado=File.readAllString(rutaPerfil);
        if(["8","2","2b"].includesEqual(guardado).not) { Error("Perfil desconocido").throw };
        par=if(guardado=="2b"){2}{1}; cristales=if(guardado=="8"){8}{2}
    } { errorPerfil=true }
};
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
nombrePerfil=etiqueta.(163,20,350,34,"Vidrio soplado    /    Síntesis aditiva",14,gris);
estado = etiqueta.(525,21,266,26,"Audio detenido",13,gris,false,\right);
todo = boton.(810,17,143,32,["Detener todo"],rojo,{ parar.value });
lineaH.(62);
// 01 · FUENTES Y MEDIDORES. El análisis recibe la señal antes de los filtros de salida.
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
rotuloSalida=etiqueta.(508,72,259,18,"SALIDA   /   ESTÉREO",11,gris,true);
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
    if(salidas==1){["IN","M"]}{["IN","L","R"]}.do { |titulo,i|
        var x = if(salidas==1){26+(42*i)}{14+(33*i)}, nivel = datos[i+1].max(0.0001).ampdb.linlin(-60,0,0,1);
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
// Enviar cada cambio al nodo que lo utiliza sin reiniciar la escucha.
modular = { |clave,valor|
    parametros[clave]=valor;
    case
        { clave==\referencia } { generadores.do { |g| g.set(clave,valor) } }
        { [\sensibilidad,\umbral].includes(clave) } { lector !? { lector.set(clave,valor) } }
        { [\ciclo,\cola].includes(clave) } { sintetizadores.do { |sint| sint.set(clave,valor) } }
        { true } { voz !? { voz.set(clave,valor) } }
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
// 02 · MOTORES Y RED. Cambiar de pestaña conserva los dos transportes.
tabV = boton.(27,363,138,30,["Voces espectrales","Voces espectrales"],texto,{ cambiar.(true) });
tabAmb=boton.(170,363,90,30,["Ambiente","Ambiente"],texto,{ cambiar.(\ambiente) });
tabM = boton.(265,363,98,30,["Motores / 8","Motores / 8"],texto,{ cambiar.(false) });
tabRed = boton.(368,363,97,30,["Red ESP32","Red ESP32"],texto,{ cambiar.(\red) });
tabSistema=boton.(470,363,83,30,["Sistema","Sistema"],texto,{ cambiar.(\sistema) });
etiqueta.(566,364,35,28,"BPM",12,gris,true);
tempo = 48;
bpm = caja.(602,366,51,16,160,tempo,{ |x| tempo=x; editar.value });
botonRitmo = boton.(662,363,125,30,["Iniciar patrón","Parar patrón"],texto,{ |b|
    if(b.value==1) { compas.value } { stopRitmo.value }
});
redInfo = etiqueta.(790,362,163,30,"Simulación local",12,gris,false,\right);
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
    var titulo = "0" ++ (i+1), fin, desde=padre.children.size;
    cortes[i]=boton.(29,y,64,23,[titulo,titulo],texto,{ |b|
        fila[\activo] = b.value==1;
        if(b.value==0) { enviar.(i,'/aliento/corte', i+1) };
        if(b.value==0 and: { hilos.notNil }) {
            var m=mascara.copy; m[i]=0; aplicarTurnos.(m)
        };
        editar.value
    }).value_(1);
    caja.(101,y,56,0,16,fila[\pulsos],{ |v| fila[\pulsos]=v; editar.value });
    caja.(170,y,55,0,15,fila[\giro],{ |v| fila[\giro]=v; editar.value });
    boton.(236,y,91,23,["Pulso","Barrido"],texto,{ |b|
        fila[\modo]=b.value; fin.visible=(b.value==1); editar.value
    }).value_(fila[\modo]);
    caja.(338,y,65,30,280,fila[\inicial],{ |v| fila[\inicial]=v; editar.value });
    fin = caja.(413,y,65,30,280,fila[\final],{ |v| fila[\final]=v; editar.value });
    fin.visible=(fila[\modo]==1);
    caja.(489,y,68,40,16000,fila[\ms],{ |v| fila[\ms]=v; editar.value });
    gruposMotor[i]=padre.children.drop(desde); fines[i]=fin;
    fila
});
// La grilla muestra sólo los eventos aceptados y distingue los barridos
// sostenidos de los nuevos ataques. La franja gris es una pausa común.
calcular={ plan=euclides.(filas.keep(cristales),tempo,vuelta) };
dibujar={
    var actual=plan[\pasos][paso.max(0)], estado;
    estado=if(paso<0) { "Máx. " ++ plan[\cupo] ++ " voces" } {
        if(actual[\pausa]) { "Silencio" } { "Voces " ++ mascara.sum.asInteger ++ " / " ++ plan[\cupo] }
    };
    infoPatron.string="Patrón " ++ (vuelta+1) ++ "     /     " ++ estado ++ "     /     Pausa " ++ plan[\pausa] ++ " pasos";
    infoPatron.stringColor=if(paso>=0 and: { actual[\pausa] }) { rojo } { gris };
    grilla.refresh
};
editar={
    if(hilos.isNil) { calcular.value; dibujar.value } { grilla.refresh }
};
grilla = UserView(padre,Rect(569,28,384,232)).drawFunc_({
    filas.keep(cristales).do { |f,j|
        var modo=plan[\filas][j][\modo], color=if(modo==1){acento}{naranja};
        plan[\pasos].do { |celda,i|
            var x=i*24, y=j*29;
            Pen.fillColor=if(paso==i){grafito}{if(celda[\pausa]){linea}{if(i%4==0){panel}{fondo}}};
            Pen.addRoundedRect(Rect(x+1,y,22,23),4,4); Pen.fill;
            Pen.fillColor=if(paso==i){Color.white}{color};
            case
                { celda[\pausa] } { nil }
                { f[\activo] and: { celda[\ms][j]>0 } } {
                    if(modo==1) {
                        Pen.addRoundedRect(Rect(x+5,y+8,14,7),3.5,3.5); Pen.fill
                    } { Pen.fillOval(Rect(x+7,y+7,10,10)) }
                }
                { f[\activo] and: { celda[\motores].includes(j) } } {
                    Pen.fillRect(Rect(x+3,y+11,18,2))
                }
                { true } {
                    Pen.fillColor=if(paso==i){gris}{linea};
                    Pen.fillOval(Rect(x+10,y+10,4,4))
                }
        }
    }
});
lineaH.(663);
variacion=menu.(27,671,146,["Evolución","Fijo"]).action_({ |b| automatico=b.value==0 });
generar=boton.(183,670,146,30,["Nuevo patrón"],texto,{
    if(hilos.isNil) { vuelta=vuelta+1; editar.value } {
        nuevo=true; generar.states=[["En espera",rojo,panel]]
    }
});
infoPatron=etiqueta.(340,671,365,28,"",12,gris,true,\center);
etiqueta.(710,671,243,28,"Inicio y fin en pasos/s   ·   Dur. en ms",12,gris,false,\right);
padre=CompositeView(w,Rect(0,397,980,313)).background_(fondo); zonaRed=padre;
[["MOTOR",28,78],["DIRECCIÓN IPv4",121,213],["PUERTO UDP",350,105],["ESTADO OSC",484,175]].do { |e|
    etiqueta.(e[1],400,e[2],23,e[0],11,gris,true,\center)
};
iniciales=try { red[\leer].value } {
    errorLectura=true; Array.fill(8, { ["","9000"] })
};
campos=Array.fill(8, { |i|
    var y=425+(i*29), campo, items, desde=padre.children.size;
    campo={ |x,ancho,s|
        TextField(padre,Rect(x,y-baseY,ancho,23)).string_(s)
            .background_(panel).stringColor_(texto).font_(tipo.(13)).align_(\center)
    };
    etiqueta.(28,y,78,23,"0" ++ (i+1),12,Color.white,true,\center).background_(grafito);
    items=[campo.(121,213,iniciales[i][0]), campo.(350,105,iniciales[i][1]),
        etiqueta.(474,y,195,23,"",13,gris,true,\center)];
    gruposRed[i]=padre.children.drop(desde);
    items
});
StaticText(padre,Rect(681,12,1,247)).background_(linea);
etiqueta.(704,403,246,20,"RUTA   /   OSC",11,gris,true);
etiqueta.(704,429,249,24,"Raspberry Pi   →   ESP32",16,texto,true);
etiqueta.(704,459,249,50,"Una placa por motor.\nIP vacía omite la fila.",13,gris);
etiqueta.(704,514,249,52,"El canal del ESP32 debe coincidir\ncon el número de motor.",13,gris);
etiqueta.(704,573,249,22,"PUERTO INICIAL    /    9000",11,gris,true);
resumen=etiqueta.(704,607,249,40,"OSC desactivado",15,texto,true);
lineaH.(663);
guardarRed=boton.(27,670,138,30,["Guardar red"],texto,{ armar.(false) });
botonRed=boton.(175,670,164,30,["Activar OSC","Desactivar OSC"],texto,{ |b|
    if(b.value==1){armar.(true)}{stopRed.value}
});
textoRed=etiqueta.(346,670,607,30,"",12,gris,false,\right);
padre=CompositeView(w,Rect(0,397,980,313)).background_(fondo);
// 03 · VOCES. El análisis de un cristal permanece activo al cambiar su generador.
zonaV=padre;
[["VOZ",28,68],["TIMBRE",107,147],["SEMITONOS",266,87],["CENTS",365,78],
    ["PAN L / R",454,81],["NIVEL %",546,80],["ACTIVIDAD",642,303]].do { |e|
    var titulo=etiqueta.(e[1],400,e[2],23,e[0],11,gris,true,\center);
    if(e[0]=="PAN L / R") { tituloPan=titulo }
};
ajustar = { |i,clave,valor|
    var cambia=(clave==\timbre) and: { config[i][clave]!=valor };
    config[i][clave]=valor;
    if(i < sintetizadores.size) {
        if(cambia) {
            var nuevo=Synth.basicNew(bancoBase[\procesos][valor],servidor);
            servidor.sendBundle(nil,
                sintetizadores[i].setMsg(\timbre,valor),
                generadores[i].setMsg(\puerta,0),
                nuevo.newMsg(voz,[\i,i,\referencia,parametros[\referencia]],\addBefore));
            generadores[i]=nuevo
        } { sintetizadores[i].set(clave,valor) }
    }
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
rotulosMono=2.collect { |i| etiqueta.(454,425+(29*i),81,23,"Mono 1",12,gris,true,\center) };
barras=UserView(padre,Rect(642,28,311,232)).drawFunc_({
    cristales.do { |i|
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
clavePerfil={ |n,grupo| if(n==8){"8"}{if(grupo==2){"2b"}{"2"}} };
preset={ rutaPerfil ++ "." ++ clavePerfil.(cristales,par) ++ ".voces" };
restablecer={ |valores|
    cristales.do { |i|
        ([\habilitada] ++ camposVoz).do { |clave,j|
            var v=valores[i][clave];
            controles[i][j].value=v; ajustar.(i,clave,v)
        };
    }
};
cargarVoces={
    var filas=bancoBase[\ajustes].collect(_.copy);
    if(File.exists(preset.value)) {
        try {
            var lineas=File.readAllString(preset.value).split($\n);
            var rangos=[[0,11],[-24,24],[-50,50],[-100,100],[0,100]];
            if(lineas.size!=cristales) { Error("Número de voces no válido").throw };
            lineas.do { |linea,i|
                var campos=linea.split($\t);
                if(campos.size!=camposVoz.size) { Error("Fila incompleta").throw };
                campos.do { |campo,j|
                    var v=campo.asInteger;
                    if((v.asString!=campo) or: { v.inclusivelyBetween(*rangos[j]).not }) {
                        Error("Ajuste de voz fuera de rango").throw
                    };
                    filas[i][camposVoz[j]]=v
                }
            }
        } {
            filas=bancoBase[\ajustes];
            ayudaVoz.string="No se pudo leer el ajuste. Se cargaron las voces iniciales."
        }
    };
    restablecer.(filas)
};
ayudaVoz=etiqueta.(28,671,600,28,"",12,gris);
guardarVoces=boton.(638,670,152,30,["Guardar voces"],texto,{
    var archivo=preset.value;
    var contenido=cristales.collect { |i|
        camposVoz.collect { |k| config[i][k].asInteger }.join("\t")
    }.join("\n");
    try {
        if(File.exists(archivo.dirname).not){ File.mkdir(archivo.dirname) };
        File.use(archivo,"w",{ |f| f.write(contenido) });
        if(File.readAllString(archivo)!=contenido) { Error("Error de escritura").throw };
        ayudaVoz.string="Timbres, afinación y niveles guardados para este conjunto."
    } { ayudaVoz.string="No se pudieron guardar las voces." }
});
boton.(800,670,153,30,["Restablecer voces"],texto,{
    restablecer.(bancoBase[\ajustes]);
    ayudaVoz.string="Voces iniciales. Pulsar Guardar voces para conservarlas."
});
// 04 · AMBIENTE. La tabla de espectro.scd fija los límites y valores iniciales.
// La referencia va a los generadores. El resto de los mandos controla la sala.
padre=CompositeView(w,Rect(0,397,980,313)).background_(fondo); zonaAmb=padre;
["FRECUENCIA","ESPACIO","DINÁMICA"].do { |titulo,j|
    var x=29+(j*320);
    etiqueta.(x,406,210,22,titulo,12,texto,true);
    etiqueta.(x+214,406,65,22,"0" ++ (j+1),12,acento,true,\right);
    StaticText(padre,Rect(x,36,279,1)).background_(linea);
    if(j>0) { StaticText(padre,Rect(x-21,13,1,236)).background_(linea) }
};
controlesAmb=IdentityDictionary.new;
bancoBase[\ambiente].do { |spec,j|
    var clave=spec[0], min=spec[3], max=spec[4], valor=spec[5];
    var x=29+(j.div(3)*320), y=445+((j%3)*69), cajaAmb, trazo, mover;
    etiqueta.(x,y,155,23,spec[1],13,texto,true);
    etiqueta.(x+237,y,44,23,spec[2],11,gris,true,\right);
    cajaAmb=caja.(x+157,y,79,min,max,valor,{ |v| mover.(v) });
    trazo=UserView(padre,Rect(x,y+27-baseY,279,22)).drawFunc_({
        var p=cajaAmb.value.linlin(min,max,5,274);
        Pen.fillColor=linea; Pen.fillRect(Rect(0,10,279,3));
        Pen.fillColor=if(clave==\limite){acento}{texto};
        Pen.fillRect(Rect(0,10,p,3)); Pen.fillOval(Rect(p-5,6,10,10))
    });
    mover={ |v|
        var n=v.round.asInteger.clip(min,max);
        cajaAmb.value=n; modular.(clave,n); trazo.refresh
    };
    trazo.mouseDownAction_({ |obj,px| mover.(px.linlin(5,274,min,max)) });
    trazo.mouseMoveAction_(trazo.mouseDownAction);
    controlesAmb[clave]=mover
};
lineaH.(663);
estadoAmb=etiqueta.(28,671,586,28,"",12,gris);
archivoAmb={ preset.value ++ ".ambiente" };
cargarAmb={ |leerArchivo=true|
    var archivo=archivoAmb.value, specs=bancoBase[\ambiente], pasos=specs.collect { |s| s[5] };
    estadoAmb.string="La referencia afina la síntesis. Los filtros y el limitador actúan en la salida.";
    if(leerArchivo and: { File.exists(archivo) }) {
        try {
            var campos=File.readAllString(archivo).split($\t);
            if(campos.size!=specs.size) { Error("Ajustes incompletos").throw };
            pasos=campos.collect { |s,j|
                var n=s.asInteger;
                if((n.asString!=s) or: { n.inclusivelyBetween(specs[j][3],specs[j][4]).not }) {
                    Error("Ajuste fuera de rango").throw
                };
                n
            }
        } { estadoAmb.string="Archivo de ambiente no válido. Se usan los valores iniciales." }
    };
    specs.do { |s,j| controlesAmb[s[0]].value(pasos[j]) }
};
guardarAmb=boton.(623,670,167,30,["Guardar ambiente"],texto,{
    var archivo=archivoAmb.value;
    var contenido=bancoBase[\ambiente].collect { |s| parametros[s[0]] }.join("\t");
    try {
        if(File.exists(archivo.dirname).not){ File.mkdir(archivo.dirname) };
        File.use(archivo,"w",{ |f| f.write(contenido) });
        if(File.readAllString(archivo)!=contenido) { Error("Error de escritura").throw };
        estadoAmb.string="Ambiente guardado para este conjunto."
    } { estadoAmb.string="No se pudo guardar el ambiente." }
});
boton.(800,670,153,30,["Restablecer"],texto,{
    cargarAmb.(false); estadoAmb.string="Ajustes iniciales. Pulsar Guardar ambiente para conservarlos."
});
// 05 · SISTEMA. Elegir el conjunto al que pertenece esta Raspberry Pi.
padre=CompositeView(w,Rect(0,397,980,313)).background_(fondo); zonaSistema=padre;
etiqueta.(28,412,340,20,"CONFIGURACIÓN DE ESTA RASPBERRY PI",11,gris,true);
etiqueta.(429,412,520,20,"RUTA DE AUDIO Y CONTROL",11,gris,true);
StaticText(padre,Rect(378,18,1,222)).background_(linea);
opcionesPerfil=[8,2].collect { |n,i|
    var y=447+(i*88), titulo=if(i==0){"Octeto    /    8 cristales"}{"Dúo    /    2 cristales"};
    var b=boton.(28,y,310,38,[titulo,titulo],texto,{ elegirPerfil.(n) });
    etiqueta.(29,y+42,317,23,if(i==0){"8 entradas    ·    Estéreo en salidas 1 y 2"}{"2 entradas    ·    1 salida mono"},13,gris);
    b
};
menuPar=menu.(28,609,310,["Dúo 1    /    Madera y Arco","Dúo 2    /    Fuelle y Celesta"]);
menuPar.value=par-1;
menuPar.action_({ elegirPerfil.(2) });
rutaAudio=UserView(padre,Rect(426,49,526,170)).background_(grafito).drawFunc_({
    var estereo=seleccion==8, num=if(estereo){2}{1};
    var destinos=if(estereo){["L","R"]}{["M"]};
    var xs=[70,258,452], alturas=Array.fill(seleccion,{ |i| 94+((i-((seleccion-1)/2))*if(estereo){15}{48}) });
    var ys=if(estereo){[69,119]}{[94]};
    ["LINE IN","VOCES","SALIDA"].do { |titulo,j|
        Pen.stringCenteredIn(titulo,Rect(xs[j]-60,7,120,18),tipo.(10,true),humo)
    };
    alturas.do { |y,i|
        Pen.strokeColor=Color.gray(0.44); Pen.width=1;
        Pen.line(84@y,244@y); Pen.stroke;
        ys.do { |fin|
            Pen.moveTo(272@y);
            Pen.curveTo(434@fin,350@y,372@fin); Pen.stroke
        };
        Pen.stringCenteredIn("0" ++ (i+1),Rect(52,y-7,36,14),tipo.(11),Color.white);
        Pen.fillColor=naranja; Pen.fillOval(Rect(254,y-4,8,8))
    };
    num.do { |i|
        Pen.fillColor=acento; Pen.fillOval(Rect(437,ys[i]-15,30,30));
        Pen.stringCenteredIn(destinos[i],Rect(437,ys[i]-15,30,30),tipo.(13,true),Color.white)
    }
});
textoPerfil=etiqueta.(425,618,527,35,"",13,texto,true);
lineaH.(663);
aplicarPerfil=boton.(27,670,178,30,["Aplicar y guardar"],texto,{
    if(activo or: { cargando } or: { hilos.notNil } or: { red[\activa].value }) {
        estadoPerfil.string="Pulsar Detener todo y esperar a que termine la carga antes de cambiar.";
        estadoPerfil.stringColor=rojo;
    } {
        try {
            var clave=clavePerfil.(seleccion,menuPar.value+1);
            if(File.exists(rutaPerfil.dirname).not) { File.mkdir(rutaPerfil.dirname) };
            File.use(rutaPerfil,"w",{ |f| f.write(clave) });
            if(File.readAllString(rutaPerfil)!=clave) { Error("Perfil no guardado").throw };
            cambiarPerfil.(seleccion);
            estadoPerfil.string="Perfil guardado en este equipo."; estadoPerfil.stringColor=gris
        } { |err| err.reportError; estadoPerfil.string="No se pudo aplicar el perfil."; estadoPerfil.stringColor=rojo }
    }
});
estadoPerfil=etiqueta.(212,670,740,30,"",12,gris,false,\right);
elegirPerfil={ |n|
    var vigente=(n==cristales) and: { (n==8) or: { par==(menuPar.value+1) } };
    seleccion=n; menuPar.enabled=(n==2);
    opcionesPerfil[0].value=(n==8).asInteger; opcionesPerfil[1].value=(n==2).asInteger;
    textoPerfil.string=if(n==8) { "8 voces    /    8 motores    /    8 ESP32    /    Salidas 1 y 2" } {
        "2 voces    /    2 motores    /    2 ESP32    /    Salida 1"
    };
    estadoPerfil.string=if(vigente) { "Perfil activo en este equipo." } {
        "Selección pendiente. Detener audio, patrón y OSC antes de aplicar."
    };
    estadoPerfil.stringColor=if(vigente) { gris } { rojo };
    rutaAudio.refresh
};
cambiarPerfil={ |n|
    var duo=(n==2), cargar=(ui[\perfilActivo]!=clavePerfil.(n,menuPar.value+1)), rotulo;
    var motores="Motores / " ++ n;
    par=menuPar.value+1;
    rotulo=if(duo){"Dúo " ++ par ++ "    /    2 cristales    /    Mono"}{"Octeto    /    8 cristales    /    Estéreo"};
    cristales=n; salidas=if(duo){1}{2};
    nombrePerfil.string=rotulo;
    rotuloSalida.string=if(duo){"SALIDA   /   MONO  1"}{"SALIDA   /   ESTÉREO"};
    entradas.items=(1..n).collect { |i| if(i==1){"1"}{"1 – " ++ i} };
    entradas.value=n-1;
    tabM.states=[[motores,texto,panel],[motores,Color.white,texto]];
    8.do { |i|
        gruposMotor[i].do { |v| v.visible=(i<n) };
        fines[i].visible=(i<n) and: { filas[i][\modo]==1 };
        gruposRed[i].do { |v| v.visible=(i<n) };
        controles[i].do { |v| v.visible=(i<n) };
        if(i<n) { estadoFila.(i,if(campos[i][0].string.isEmpty){"Sin asignar"}{"En pausa"}) }
    };
    tituloPan.string=if(duo){"SALIDA"}{"PAN L / R"};
    rotulosMono.do { |v,i| v.visible=duo; controles[i][4].visible=duo.not };
    ayudaVoz.string=if(duo) { "Mono 1    /    El número silencia la voz    /    12 timbres disponibles" } {
        "12 timbres    /    Panorama de −100 a +100    /    El número silencia la voz"
    };
    if(cargar) {
        bancoBase=grafo.(0,n,par);
        cargarVoces.value; cargarAmb.value;
        ui[\perfilActivo]=clavePerfil.(n,par)
    };
    elegirPerfil.(n);
    calcular.value; dibujar.value; medidor.refresh; actualizar.value
};
cambiar={ |vista|
    zonaAmb.visible=(vista==\ambiente); tabAmb.value=(vista==\ambiente).asInteger;
    zonaSistema.visible=(vista==\sistema); tabSistema.value=(vista==\sistema).asInteger;
    zonaV.visible=(vista==true); zonaM.visible=(vista==false); zonaRed.visible=(vista==\red);
    tabV.value=(vista==true).asInteger; tabM.value=(vista==false).asInteger; tabRed.value=(vista==\red).asInteger;
};
cambiar.value(true);
// 06 · TRANSPORTE OSC. Sólo se activan los destinos del conjunto seleccionado.
enviar=red[\enviar];
estadoFila={ |i,mensaje,color|
    campos[i][2].string=mensaje;
    campos[i][2].stringColor=color ? gris
};
editarRed={ |libre|
    guardarRed.enabled=libre;
    campos.do { |fila|
        fila[0].enabled=libre; fila[1].enabled=libre
    }
};
stopRed = {
    red[\detener].value;
    if(vivo) {
        editarRed.(true); botonRed.value=0;
        redInfo.string="Simulación local"; redInfo.stringColor=gris;
        resumen.string="OSC desactivado";
        campos.do { |f,i| estadoFila.(i,if(f[0].string.isEmpty){"Sin asignar"}{"En pausa"}) };
        textoRed.string="Guardar red conserva las direcciones en este equipo.";
    };
};
stopRed.value;
if(errorLectura) { textoRed.string="Revisar el archivo de direcciones. No se pudo leer." };
actualizarRed={ |estados|
    var total=estados.size-estados.occurrencesOf(\vacio), n=estados.occurrencesOf(\activo);
    var fallos=estados.occurrencesOf(\perdido);
    estados.do { |e,i|
        switch(e,
            \activo, { estadoFila.(i,"Conectado",texto) },
            \vacio, { estadoFila.(i,"Sin asignar") },
            \espera, { estadoFila.(i,"Esperando…",naranja) },
            \perdido, { estadoFila.(i,"Sin respuesta",rojo) }
        )
    };
    resumen.string=n.asString ++ " / " ++ total ++ " en línea";
    redInfo.string="ESP32    " ++ resumen.string;
    redInfo.stringColor=if(n==total){texto}{rojo};
    textoRed.string=if(fallos>0) {
        "Para reintentar, desactivar y volver a activar OSC."
    } { "Desactivar OSC para editar las direcciones." };
    if(fallos==total) {
        red[\detener].value;
        editarRed.(true); botonRed.value=0;
        redInfo.string="Sin respuesta · OSC apagado";
        textoRed.string="Comprobar la red y volver a activar OSC."
    }
};
validarRed={
    var tabla=campos.keep(cristales).collect { |f| [f[0].string,f[1].string] };
    var errores=red[\validar].value(tabla);
    errores.do { |error,i|
        if(error.notNil) { estadoFila.(i,error,rojo) } {
            estadoFila.(i,if(tabla[i][0].isEmpty){"Sin asignar"}{"En pausa"})
        }
    };
    if(errores.any(_.notNil)) {
        textoRed.string="Corregir los campos marcados en rojo."; nil
    } { tabla }
};
armar = { |activar|
    var tabla=validarRed.value;
    botonRed.value=0;
    if(tabla.notNil) {
        if(activar) {
            if(tabla.every { |fila| fila[0].isEmpty }) {
                textoRed.string="Indicar la IP de al menos un ESP32."
            } {
                secuencia=0;
                editarRed.(false); botonRed.value=1;
                red[\iniciar].value(tabla,actualizarRed)
            }
        } {
            try {
                // Conservar las direcciones guardadas del octeto al editar el dúo.
                var todas=tabla ++ iniciales.drop(cristales);
                red[\guardar].value(todas); iniciales=todas;
                textoRed.string="Direcciones guardadas en este equipo."
            } { textoRed.string="No se pudo guardar la configuración de red." }
        }
    }
};
// 06b · El reloj comparte la partitura de la pantalla. Antes de abrir una
// plaza nueva se extingue la anterior. Al entrar en pausa se cortan todas
// las placas, incluso si se perdió un mensaje previo por Wi-Fi.
turnos={ |celda|
    8.collect { |i| (celda[\voces].includes(i) and: { filas[i][\activo] }).asInteger }
};
aplicarTurnos={ |valores|
    mascara=valores;
    lector !? { lector.setn(\turnos,mascara) }
};
compas = {
    paso = -1;
    aplicarTurnos.(0 ! 8);
    hilos = Routine({
        0.14.wait;
        loop {
            var celda, siguiente, intervalo;
            paso = (paso+1)%16;
            if(paso==0) {
                if(nuevo) { vuelta=vuelta+1; nuevo=false };
                calcular.value
            };
            celda=plan[\pasos][paso]; intervalo=plan[\intervalo];
            aplicarTurnos.(turnos.(celda));
            if(red[\activa].value) {
                secuencia = (secuencia+1) % 2000000000;
                plan[\filas].do { |f,i|
                    if(celda[\pausa]) {
                        enviar.(i,'/aliento/corte',i+1)
                    } {
                        if(filas[i][\activo] and: { celda[\ms][i]>0 }) {
                            enviar.(i,'/aliento/motor',secuencia,i+1,f[\modo],f[\inicial],
                                if(f[\modo]==0){f[\inicial]}{f[\final]},celda[\ms][i])
                        }
                    }
                }
            };
            { if(vivo) {
                if(nuevo.not) { generar.states=[["Nuevo patrón",texto,panel]] };
                dibujar.value
            } }.defer;
            // Reservar tiempo para la rampa de salida antes del siguiente paso.
            (intervalo-0.14).wait;
            siguiente=turnos.(plan[\pasos].wrapAt(paso+1));
            aplicarTurnos.(mascara*siguiente);
            0.14.wait;
            if(paso==15 and: { automatico }) { nuevo=true }
        }
    }).play(SystemClock)
};
stopRitmo = { |conservar=true|
    hilos !? { hilos.stop; hilos=nil };
    paso = -1; nuevo=false;
    stopRed.value;
    if(vivo) {
        if(conservar) { aplicarTurnos.(1 ! 8) } { mascara=1 ! 8 };
        generar.states=[["Nuevo patrón",texto,panel]];
        botonRitmo.value=0; editar.value
    }
};
borrar = { |archivo| if(archivo.notNil and: { File.exists(archivo) }) { File.delete(archivo) } };
actualizar = {
    var archivo = fuente.value==1, libre = activo.not and: { cargando.not };
    cargar.visible=archivo; dispositivo.visible=archivo.not;
    [fuente,dispositivo,destino,cargar].do { |b| b.enabled=libre };
    entradas.visible=archivo.not; etiquetaCanales.visible=archivo.not;
    umbralUI.visible=archivo; tituloUmbral.visible=archivo;
    controles.do { |lista,i| lista.do { |item,j|
        item.enabled=(i<cristales) and: { archivo or: { i<=entradas.value } } and: { (j!=4) or: { salidas==2 } }
    } };
    barras.refresh;
    entradas.enabled=libre and: { archivo.not };
    audio.enabled=cargando.not and: { archivo.not or: { ruta.notNil } };
    aviso.string=if(archivo) { nombreArchivo } { "Contacto   →   Previo Hi-Z   →   Line In   →   Síntesis   →   " ++ if(salidas==1){"Mono 1"}{"L / R"} };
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
// 07 · SERVIDOR DE AUDIO Y CIERRE. El contador descarta respuestas de sesiones anteriores.
detenerAudio = {
    var anterior=servidor, nodo=voz;
    generacion=generacion+1; activo=false;
    listener !? { listener.free; listener=nil };
    voz=nil; lector=nil; sintetizadores=[]; generadores=[]; servidor=nil; buffer=nil;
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
            def=grafo.value(canales,cristales,par);
            def[\defs].do { |d| d.send(srv) }; srv.sync;
            if(canales==0 and: { comprobar.value }) {
                buf=Buffer.read(srv,ruta); srv.sync;
                if(buf.numFrames.isNil or: { buf.numFrames<=0 }) { Error("Error de lectura del buffer").throw };
            };
            if(comprobar.value) {
                buffer=buf;
                primero=srv.nextNodeID;
                17.do { srv.nextNodeID };
                mensajes=def[\mensajes].value(primero,parametros,config,
                    if(buf.isNil){0}{buf.bufnum},posicion,srv.defaultGroup.nodeID);
                lector=Synth.basicNew(\alientoEntrada,srv,primero);
                sintetizadores=Array.fill((mensajes.size-2).div(2),{ |i|
                    Synth.basicNew(\alientoEspectral,srv,primero+1+i)
                });
                generadores=Array.fill(sintetizadores.size,{ |i|
                    Synth.basicNew(def[\procesos][config[i][\timbre]],srv,primero+10+i)
                });
                id=primero+9;
                voz=Synth.basicNew(\alientoSala,srv,id);
                // Aplicar el turno vigente incluso si el servidor arrancó a media frase.
                mensajes=mensajes.add([\n_setn,primero,\turnos,8] ++ mascara);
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
                estado.string=if(canales==0){"Archivo en bucle"}{canales.asString ++ if(canales==1){" entrada"}{" entradas"} ++ if(salidas==1){"   /   Mono 1"}{"   /   L + R"}};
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
        opciones.numInputBusChannels=canales; opciones.numOutputBusChannels=salidas;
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
parar = { stopRitmo.(false); detenerAudio.value };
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
    ambiente:controlesAmb, guardarAmbiente:guardarAmb,
    par:menuPar, guardarVoces:guardarVoces, perfiles:opcionesPerfil, aplicar:aplicarPerfil, sistema:{ [cristales,salidas] }, servidor:{ servidor },
    patron:{ plan }, modo:variacion, nuevo:generar, bpm:bpm, paso:{ paso }, turnos:{ mascara },
    ritmo:botonRitmo, osc:botonRed, esp:campos, guardarRed:guardarRed, cortes:cortes, estado:estado,
    red:redInfo, parametros:parametros, filas:filas, detener:parar, posicion:fijar,
    voces:config, ajustar:ajustar, vista:cambiar, controles:controles, modular:modular,
    datos:{ datos }, duracion:{ duracion }, listo:{ ruta.notNil and: { cargando.not } }));
cambiarPerfil.(cristales);
if(errorPerfil) { estadoPerfil.string="Perfil ilegible. Revisar la selección y guardar de nuevo." };
w.front;
)
