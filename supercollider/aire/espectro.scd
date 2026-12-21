// Servidor dedicado. 32–39 excitaciones, 40–41 directo, 42 mono o 42–43 estéreo.
// Buses de control 0–2 transporte, 3–10 turnos de voz, 32–127 actividad, 128–255 envolventes y controles.
{ |canales = 0, cristales = 8, par = 1|
    var entrada, instrumento, salida, ajustes, construir, procesos;
    // Controles compartidos con la pestaña Ambiente. Clave, rótulo, unidad,
    // mínimo, máximo y valor inicial. Los valores en dB son negativos.
    var ambiente = [
        [\referencia,"Referencia","Hz",165,330,220],
        [\graves,"Corte inferior","Hz",30,250,65],
        [\agudos,"Corte superior","Hz",900,12000,3600],
        [\eco,"Delay","%",0,30,11],
        [\tiempo,"Tiempo","ms",120,850,420],
        [\espacio,"Reverberación","%",0,45,24],
        [\compresion,"Umbral","dBFS",-32,-12,-20],
        [\retorno,"Recuperación","ms",350,2400,1100],
        [\limite,"Limitador","dBFS",-24,-6,-12]
    ];
    // 01 · AFINACIÓN. Las frecuencias medidas siguen gobernando las envolventes.
    // La síntesis se apoya en una pentatónica mayor de proporciones simples.
    var intervalos=[1,5/4,9/8,5/4,3/2,3/2,5/3,2,9/4,5/2,3];
    var modos = [220,1190,1980,2300,2550,2750,3050,3330,3900,4650,5300];
    // Una fila por cristal. Las relaciones se aplican a cada banda plegada.
    // Nombre, cuatro relaciones, cuatro niveles y retorno del modo medido,
    // ataque (s), factor de cola, brillo, vibrato (cents), pulso (Hz), ruido.
    var timbres = [
        ["Cuerpo",  [0.50,1,2,3],          [0.58,0.42,0.09,0.02,0.035],0.54,1.10,-0.46,0.5,0,0],
        ["Campana", [1,2.001,3,4.002],    [0.29,0.35,0.24,0.18,0.115],0.018,0.78,0.22,0,0,0],
        ["Bordón",  [0.5,1,1.5,2],         [0.54,0.14,0.043,0,0],2.10,1.42,-0.48,0.35,0,0],
        ["Soplo",   [4/3,8/3,4,16/3],     [0.30,0.095,0.022,0,0],2.65,0.98,0.10,1.3,0,0],
        ["Gota",    [2,4,5,6],    [0.50,0.19,0.15,0.08,0.090],0.012,0.24,0.12,0,0,0],
        ["Batido",  [1.50,1.502,0.75,3],   [0.39,0.37,0.13,0.07,0.035],0.26,1.03,-0.05,0,0,0],
        ["Coro",    [1,1.25,1.5,2.001],    [0.30,0.24,0.32,0.19,0.042],3.15,1.48,-0.18,5,0,0],
        ["Prisma",  [2,3,4,6],           [0.14,0.21,0.24,0.17,0.135],0.21,0.83,0.55,0,3.2,0],
        ["Madera",  [1,3,5,8],    [0.64,0.32,0.17,0.08,0.050],0.015,0.34,-0.28,0,0,0],
        ["Arco",    [1.125,2.25,3.375,4.5], [0.41,0.26,0.15,0.10,0.055],2.05,1.21,0.06,9,0,0.095],
        ["Fuelle",  [0.5,0.75,1.5,1.875],  [0.15,0.55,0.26,0.23,0.025],0.34,1.16,-0.32,2,0.62,0.035],
        ["Celesta", [1,4,6,8.001],   [0.18,0.38,0.17,0.09,0.100],0.026,0.58,0.29,0,0,0]
    ];
    var nombres = timbres.collect(_.first);
    var cantidad = if(canales==0){cristales}{canales}, duo=(cristales==2);
    if([2,8].includes(cristales).not or: { canales.inclusivelyBetween(0,cristales).not }) {
        Error("Configuración de entradas fuera del perfil").throw
    };
    ajustes = Array.fill(8, { |i|
        (tono: [0,0,0,0,0,0,0,0][i], cents: [-1,1,0,-2,1,-1,2,0][i],
            timbre: i, panorama: [-42,48,-12,70,-75,18,-55,36][i],
            volumen: [85,78,83,62,70,75,68,70][i], habilitada: 1)
    });

    if(duo) {
        2.do { |i|
            ajustes[i][\timbre]=if(par==2){10+i}{8+i};
            ajustes[i][\tono]=0;
            ajustes[i][\panorama]=0
        }
    };
    // 02 · ENTRADA. Archivo reparte ataques. Line In conserva un canal por cristal.
    entrada = SynthDef(\alientoEntrada, { |buf=0, t_buscar=0, inicio=0, sensibilidad=1, umbral=(-38)|
        var fuente, rutas, directo, posicion=0, pico, indice=(-1);
        // Fuera del patrón se abren las ocho rutas. Durante la secuencia
        // sólo las filas de la partitura alimentan la síntesis y el directo.
        var turnos=\turnos.kr(1 ! 8), abiertas=turnos.keep(cantidad);
        var puertas=Slew.kr(turnos,8,12), comun=puertas.reduce('max');
        var ganancia=Lag.kr(sensibilidad.clip(0.1,16),0.12);
        ReplaceOut.kr(3,puertas);
        if(canales == 0) {
            var fin=BufFrames.kr(buf), rapido, referencia, nuevo, contador, mono, turno, vigente;
            var fase=Phasor.ar(t_buscar,BufRateScale.kr(buf),0,fin,inicio.clip(0,0.99999)*fin);
            fuente=HPF.ar(LeakDC.ar(BufRd.ar(2,buf,fase,loop:1)),48) * ganancia;
            posicion=A2K.kr(fase) / fin.max(1);
            directo=fuente*comun;
            rapido=LagUD.kr(Amplitude.kr(fuente,0.001,0.18).reduce('max'),0.065,0.26);
            referencia=Lag.kr(rapido,1.6);
            // Un ascenso rápido por encima del fondo abre una sola ruta.
            nuevo=Trig1.kr(
                (HPZ1.kr(Schmidt.kr(rapido,umbral.dbamp*0.45,umbral.dbamp)) > 0)
                + ((rapido > umbral.dbamp) * (rapido > (referencia*2.1))),0.24
            );
            // Asignar sólo al detectar un ataque. Si cambia el turno durante
            // una nota sostenida no se dispara una nota nueva en otra fila.
            nuevo=(HPZ1.kr(nuevo)>0)*(abiertas.sum>0);
            contador=PulseCount.kr(nuevo);
            turno=((contador-1)%abiertas.sum.max(1))+1;
            indice=Latch.kr(Mix(abiertas.integrate.collect { |acum,i|
                ((acum-turno).abs<0.5)*abiertas[i]*i
            }),nuevo);
            // Una nota que cedió su lugar no vuelve al abrirse la misma fila.
            vigente=SetResetFF.kr(nuevo,1-Select.kr(indice,abiertas));
            mono=Mix(fuente)*0.5;
            rutas=cantidad.collect { |i|
                mono * K2A.ar(((indice-i).abs < 0.5) * vigente)
            };
            indice=Select.kr(vigente,[-1,indice]);
        } {
            fuente=HPF.ar(LeakDC.ar(SoundIn.ar((0..(canales-1))).asArray),48) * ganancia;
            // Capturar el frente completo de un pulso corto. Suavizar sólo
            // la escucha directa y la salida de las voces, después del análisis.
            rutas=fuente*abiertas;
            fuente=fuente*puertas.keep(canales);
            directo=if(canales==1) { fuente[0] ! 2 } {
                if(canales==2) { fuente } { Splay.ar(fuente,0.85) }
            };
        };
        pico=Amplitude.kr(fuente,0.004,0.21).reduce('max');
        ReplaceOut.kr(0,[posicion,pico,indice+1]);
        Out.ar(32,rutas);
        Out.ar(40,directo);
    });

    // 03 · ANÁLISIS. Atenuar la fuga entre filtros antes de prolongar cada banda.
    instrumento = SynthDef(\alientoEspectral, { |i=0, tono=0, cents=0, timbre=0, panorama=0,
        volumen=80, habilitada=1, ciclo=13, cola=12|
        var x, env, memoria, energia, aire, razon, nivel, actividad;
        var turno=In.kr(3+i,1);
        var perfil=timbre.round.clip(0,timbres.size-1);
        // Select opera sobre los parámetros, sin ejecutar doce bancos en paralelo.
        var valor={ |col| Lag.kr(Select.kr(perfil,timbres.collect { |fila| fila[col] }),0.095) };
        var ataque=valor.(3).max(0.26), caida=valor.(4);
        var brillo=valor.(5), vibrato=valor.(6);
        var presion, cuerpo, borde, curva, gesto, vibracion, altura;
        x=In.ar(32+i,1);
        env=Amplitude.kr(BPF.ar(x,modos,[0.24] ++ (0.046 ! 10)),0.007,0.21);
        presion=Amplitude.kr(x,0.004,0.21).linlin(0.0035,0.0175,0,1);
        energia=((env-0.00055).max(0)*30).tanh.sqrt * presion;
        // Dar prioridad a las resonancias dominantes sin apagar los modos suaves.
        energia=energia*(0.24+(0.76*(energia/energia.reduce('max').max(0.0001))));
        memoria=LagUD.kr(energia,0.85,32);
        curva=1+(brillo * [-1,-0.8,-0.45,-0.30,-0.15,0,0.12,0.3,0.5,0.75,1]);
        cuerpo=(energia*curva)/(1+(memoria*0.8));
        caida=Lag.kr(cola.clip(1,36),0.8)*caida;
        // Vaciar la memoria de una voz que cede su lugar antes de reabrirla.
        cuerpo=cuerpo*(turno>0);
        caida=Select.kr(turno>0,[0.035,caida]);
        energia=LagUD.kr(cuerpo,ataque,caida * Array.series(11,1.3,-0.05));
        // Los parciales altos desaparecen antes que el cuerpo de la resonancia.
        borde=LagUD.kr(cuerpo,ataque*0.55,caida*0.25);
        gesto=(presion-Lag.kr(presion,0.47)).max(0);
        vibracion=SinOsc.kr(4.7+(i*0.11),i*0.83)*vibrato;
        altura=Lag.kr(Select.kr(perfil,[0,0,0,0,17,0,0,0,8,0,0,0]),0.095);
        razon=Lag.kr((tono.clip(-24,24)+(cents.clip(-50,50)/100)).midiratio,0.08)
            * (1+((vibracion+(gesto*altura))*0.0005776));
        aire=SinOsc.kr(Lag.kr(ciclo.clip(4,40),1).reciprocal * (1+(i*0.017))
            * Array.series(11,0.87,0.023),Array.series(11,0,1.17)+(i*1.72)).range(0.32,1);
        nivel=Lag.kr(volumen.clip(0,100)*0.01*habilitada,0.05);
        actividad=energia*aire*nivel;
        // La envolvente de cada banda persiste cuando se sustituye el generador.
        ReplaceOut.kr(32+(12*i),actividad);
        ReplaceOut.kr(128+(16*i),[razon,gesto,presion,panorama,nivel] ++ (borde*aire*nivel));
    });

    // 04 · GENERADORES. Cada canal ejecuta sólo el generador elegido. Cruce corto al cambiar de timbre.
    procesos=timbres.collect { |ficha,k|
        SynthDef(("alientoTimbre" ++ k).asSymbol,{ |i=0, puerta=1, referencia=220|
            var a=In.kr(32+(12*i),11), datos=In.kr(128+(16*i),16), b=datos.drop(5);
            var razon=datos[0], gesto=datos[1], presion=datos[2], pan=datos[3], vol=datos[4];
            // La referencia desplaza la síntesis, nunca los filtros del micrófono.
            var base=intervalos*Lag.kr(referencia.clip(165,330),0.38)*razon;
            var r=ficha[1], p=ficha[2], techo=SampleRate.ir*0.44;
            var nivel=[0.82,1,0.92,2.15,0.86,1.04,1.67,1.88,0.76,1.32,1.27,0.64][k];
            var seno, parcial, suma, golpe, friccion, campo, vidrio;
            seno={ |hz,amp|
                SinOsc.ar(hz.min(techo),0,amp*(techo-hz).linlin(0,900,0,1))
            };
            parcial={ |j| seno.(base*r[j],p[j]*if(j<2){a}{b}) };
            suma={ Mix(parcial.(0)+parcial.(1)+parcial.(2)+parcial.(3)) };
            golpe={ Trig1.kr(Schmidt.kr(presion,0.08,0.26),0.015) };
            friccion={
                var viento=BPF.ar(PinkNoise.ar,[710,2080]*razon,[0.16,0.23]);
                Mix(viento * [a.keep(5).sum,a.drop(5).sum])*ficha[8]
            };
            vidrio=Mix(seno.(modos*razon,(p[4]*0.38)*((b*0.65)+(a*0.35))));
            campo=switch(k,
                0, { // Cuerpo · aditiva, suboctava redonda.
                    suma.value
                },
                1, { // Campana · banco modal activado por el frente del contacto.
                    var impulso=T2A.ar(golpe.value);
                    var metal=Ringz.ar(impulso,base*r[2],2.2)*a
                        + (Ringz.ar(impulso,base*r[3],1.3)*b);
                    Mix(parcial.(0)+parcial.(1)+(metal*0.14))
                },
                2, { // Bordón · un solo grave y dos armónicos exactos.
                    // Las once bandas aportan energía sin acumular subgraves vecinos.
                    var fondo=Lag.kr(a.squared.sum.sqrt,0.24);
                    var luz=Lag.kr(b.squared.sum.sqrt,0.30);
                    var hz=base[0];
                    seno.(hz*r[0],p[0]*fondo) + seno.(hz*r[1],p[1]*fondo)
                        + seno.(hz*r[2],p[2]*luz)
                },
                3, { // Soplo · la respiración abre los armónicos sin ruido rosa.
                    var aire=SinOsc.kr(0.13,i*0.71).range(0.32,1);
                    var brillo=0.6+(0.4*Lag.kr(presion,0.55));
                    Mix(parcial.(0)+(parcial.(1)*aire)+(parcial.(2)*aire*brillo))
                },
                4, { // Gota · FM de índice decreciente y caída de tono inicial.
                    var indice=(gesto*0.94)+(presion*0.22);
                    var fm=SinOsc.ar(base*r[0],SinOsc.ar(base*1.5,0,indice),a*p[0]);
                    Mix(fm+parcial.(1)+parcial.(2))
                },
                5, { // Batido · parejas de osciladores con una separación de 0.13 %.
                    suma.value
                },
                6, { // Coro · acorde con dos retardos de lectura modulada.
                    var seco=suma.value;
                    var copias=DelayC.ar(seco,0.055,SinOsc.kr([0.23,0.37],[0,2]).range(0.011,0.019));
                    (seco*0.76)+(Mix(copias)*0.40)
                },
                7, { // Prisma · desplazamiento de frecuencia y acentos entre bandas.
                    var pulsos=SinOsc.kr(ficha[7],Array.series(11,0,0.82)).range(0.25,1);
                    var brillo=Mix((parcial.(0)+parcial.(1)+parcial.(2)+parcial.(3))*pulsos);
                    (brillo*0.86)+(FreqShift.ar(brillo,SinOsc.kr(0.19).range(0.7,2.4))*0.18)
                },
                8, { // Madera · cuerdas cortas por síntesis de guía de onda.
                    var cuerda=Pluck.ar(WhiteNoise.ar, golpe.value,0.025,base.reciprocal,0.68,0.42);
                    Mix((cuerda*a*0.42)+(parcial.(0)*0.7)+parcial.(1))
                },
                9, { // Arco · saturación suave con vibrato y ruido de fricción.
                    var frotado=SinOsc.ar(base*r[0],0,1.2+(presion*1.8)).tanh;
                    Mix((frotado*a*0.46)+parcial.(1)+parcial.(2))+friccion.value
                },
                10, { // Fuelle · síntesis sustractiva con apertura periódica del filtro.
                    var fuelle=SinOsc.kr(ficha[7]).range(0.25,1);
                    var lengueta=Mix(VarSaw.ar(base*r[1],0,0.22,a*0.68)+parcial.(0));
                    RLPF.ar(lengueta,380+(fuelle*650)+(presion*180),0.64)*fuelle+friccion.value
                },
                11, { // Celesta · parciales agudos y dos ecos de distinta duración.
                    var cristal=suma.value;
                    cristal+Mix(CombL.ar(cristal,0.36,[0.19,0.307],[1.22,1.58]))*0.8
                }
            );
            if([6,11].includes(k)) { campo=campo*vol.linlin(0,0.01,0,1) };
            campo=(campo+vidrio)*nivel;
            // Compensar la suma de parciales dentro de cada voz antes del paneo.
            campo=campo*LagUD.kr((Amplitude.kr(campo,0.012,0.68)/0.31).max(1).sqrt.reciprocal,0.22,0.012);
            campo=campo*EnvGen.kr(Env.asr(0.055,1,0.055,0),puerta,doneAction:2);
            campo=campo*In.kr(3+i,1);
            if(duo) { Out.ar(42,campo) } {
                Out.ar(42,Pan2.ar(campo,Lag.kr(pan.clip(-100,100)/100,0.12)))
            };
            ReplaceOut.kr(43+(12*i),Amplitude.kr(campo,0.01,0.26));
        })
    };

    // 05 · AMBIENTE. Orden fijo de la mezcla, válido para una o dos salidas.
    // Los mandos se suavizan en el servidor para evitar escalones al arrastrar.
    salida = SynthDef(\alientoSala, { |mezcla=0.88, nivel=0.25, puerta=1,
        graves=65, agudos=3600, eco=11, tiempo=420, espacio=24,
        compresion=(-20), retorno=1100, limite=(-12)|
        var campo=In.ar(42,if(duo){1}{2}), directo=In.ar(40,2);
        var sala, out, dato, lecturas, bandas, medidores;
        var colaEco, entradaEco, primera, segunda, abrirEco, segundos, ambiente;
        var pasoAlto, pasoBajo, detector, ajuste, umbral, maximo;
        // 05a · Delay sólo sobre las voces. Dos repeticiones sin realimentación.
        // Silenciar brevemente el retorno al mover el tiempo evita barridos de tono.
        abrirEco=Lag.kr(1-Trig1.kr(Changed.kr(tiempo),0.17),0.06);
        segundos=DelayN.kr(tiempo.clip(120,850)*0.001,0.08,0.06);
        entradaEco=LPF.ar(HPF.ar(campo,180),2150);
        primera=DelayC.ar(entradaEco,0.9,segundos);
        segunda=DelayC.ar(entradaEco,1.6,segundos*1.75);
        if(duo.not) { primera=primera.reverse };
        colaEco=(primera+(segunda*0.36))*abrirEco*Lag.kr(eco.clip(0,30)*0.01,0.14);
        campo=campo+colaEco;
        ambiente=Lag.kr(espacio.clip(0,45)*0.01,0.24);
        if(duo) {
            directo=Mix(directo)*0.5;
            sala=FreeVerb.ar(campo,ambiente,0.81,0.64)
        } {
            sala=FreeVerb2.ar(campo[0],campo[1],ambiente,0.81,0.64)
        };

        // 05b · El filtro afecta también al sonido directo. No altera el detector.
        pasoAlto=Lag.kr(graves.clip(30,250),0.20);
        pasoBajo=Lag.kr(agudos.clip(900,12000),0.20).min(SampleRate.ir*0.42);
        out=XFade2.ar(directo,sala,Lag.kr(mezcla.clip(0,1),0.13)*2-1);
        out=LPF.ar(HPF.ar(LeakDC.ar(out),pasoAlto),pasoBajo);
        out=out*Lag.kr(nivel.clip(0,1),0.18);

        // 05c · Un detector común mantiene la posición estéreo. Compresión 3:1
        // y 6 ms de anticipación. La recuperación lenta deja respirar las colas.
        detector=Amplitude.ar(out.asArray.collect(_.abs).reduce('max'),0.008,
            Lag.kr(retorno.clip(350,2400)*0.001,0.20));
        umbral=Lag.kr(compresion.clip(-32,-12).dbamp,0.2);
        ajuste=(detector/umbral).max(1).pow(-0.666667);
        out=DelayN.ar(out,0.006,0.006)*LagUD.ar(ajuste,0.09,0.006);

        // 05d · Última etapa. Techo en dBFS de muestra, sin ganancia de compensación.
        // Normalizar sólo dentro del limitador permite variar el techo en vivo.
        maximo=Lag.kr(limite.clip(-24,-6).dbamp,0.12);
        out=Limiter.ar(out/maximo,1,0.012)*maximo;
        out=out*EnvGen.kr(Env.asr(0.35,1,0.16),puerta,doneAction:2);
        // Cierre común después del delay, la sala y el limitador. El último
        // paso sonoro incluye la bajada para que la pausa quede en cero.
        out=out*In.kr(3,8).reduce('max');
        Out.ar(0,out);
        lecturas=In.kr(32,96).clump(12);
        bandas=lecturas.collect { |r| r.keep(11) }.sum;
        medidores=lecturas.collect { |r| r.last };
        // Conservar el índice de las bandas y el selector de ataque en el mensaje OSC.
        dato=In.kr(0,2) ++ Amplitude.kr(out,0.01,0.35).asArray.extend(2,0) ++ bandas ++ medidores ++ [In.kr(2)];
        SendReply.kr(Impulse.kr(18),'/aliento/medidor',dato);
    });

    // 06 · MONTAJE. Orden explícito para que las voces se sumen antes de la mezcla de sala.
    construir = { |id=100, p, filas, buf=0, posicion=0, grupo=1|
        var inicio, banco, fin, voces;
        p=p ? (); filas=filas ? ajustes;
        inicio=[\s_new,\alientoEntrada,id,1,grupo,\buf,buf,\inicio,posicion,\t_buscar,1,
            \sensibilidad,p[\sensibilidad] ? 1,\umbral,p[\umbral] ? -38];
        banco=cantidad.collect { |i|
            [\s_new,\alientoEspectral,id+1+i,1,grupo,\i,i,
                \ciclo,p[\ciclo] ? 13,\cola,p[\cola] ? 12] ++ filas[i].asPairs
        };
        voces=cantidad.collect { |i|
            [\s_new,procesos[filas[i][\timbre]].name,id+10+i,1,grupo,\i,i,
                \referencia,p[\referencia] ? 220]
        };
        fin=[\s_new,\alientoSala,id+9,1,grupo,\nivel,p[\nivel] ? 0.25,\mezcla,p[\mezcla] ? 0.88];
        ambiente.drop(1).do { |spec| fin=fin ++ [spec[0],p[spec[0]] ? spec[5]] };
        [inicio] ++ banco ++ voces ++ [fin]
    };
    (defs:[entrada,instrumento,salida] ++ procesos, procesos:procesos.collect(_.name), mensajes:construir, ajustes:ajustes, nombres:nombres, ambiente:ambiente)
}
