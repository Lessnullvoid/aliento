// Servidor dedicado. 32–39 excitaciones, 40–41 directo, 42–43 suma estéreo.
// Buses de control 0–2 transporte, 32–127 actividad de los ocho instrumentos.
{ |canales = 0|
    var entrada, instrumento, salida, ajustes, construir;
    var modos = [220,1190,1980,2300,2550,2750,3050,3330,3900,4650,5300];
    var nombres = ["Cálida","Clara","Grave","Aire","Cristal","Doble","Suave","Brillante"];
    var cantidad = if(canales==0){8}{canales};
    ajustes = Array.fill(8, { |i|
        (tono: [0,7,-12,12,2,-5,9,0][i], cents: [-4,3,0,-6,5,-2,7,4][i],
            timbre: i, panorama: [-42,48,-12,70,-75,18,-55,36][i],
            volumen: [85,78,83,62,70,75,68,70][i], habilitada: 1)
    });

    entrada = SynthDef(\alientoEntrada, { |buf=0, t_buscar=0, inicio=0, sensibilidad=1, umbral=(-38)|
        var fuente, rutas, directo, posicion=0, pico, indice=(-1);
        var ganancia=Lag.kr(sensibilidad.clip(0.1,16),0.12);
        if(canales == 0) {
            var fin=BufFrames.kr(buf), rapido, referencia, nuevo, contador, mono;
            var fase=Phasor.ar(t_buscar,BufRateScale.kr(buf),0,fin,inicio.clip(0,0.99999)*fin);
            fuente=HPF.ar(LeakDC.ar(BufRd.ar(2,buf,fase,loop:1)),48) * ganancia;
            posicion=A2K.kr(fase) / fin.max(1);
            directo=fuente;
            rapido=LagUD.kr(Amplitude.kr(fuente,0.001,0.18).reduce('max'),0.065,0.26);
            referencia=Lag.kr(rapido,1.6);
            // Un ascenso rápido por encima del fondo abre una sola ruta.
            nuevo=Trig1.kr(
                (HPZ1.kr(Schmidt.kr(rapido,umbral.dbamp*0.45,umbral.dbamp)) > 0)
                + ((rapido > umbral.dbamp) * (rapido > (referencia*2.1))),0.24
            );
            contador=PulseCount.kr(nuevo);
            indice=(contador-1) % 8;
            mono=Mix(fuente)*0.5;
            rutas=8.collect { |i|
                mono * K2A.ar(((indice-i).abs < 0.5) * (contador>0))
            };
            indice=Select.kr(contador>0,[-1,indice]);
        } {
            fuente=HPF.ar(LeakDC.ar(SoundIn.ar((0..(canales-1))).asArray),48) * ganancia;
            rutas=fuente;
            directo=if(canales==1) { fuente[0] ! 2 } {
                if(canales==2) { fuente } { Splay.ar(fuente,0.85) }
            };
        };
        pico=Amplitude.kr(fuente,0.004,0.21).reduce('max');
        ReplaceOut.kr(0,[posicion,pico,indice+1]);
        Out.ar(32,rutas);
        Out.ar(40,directo);
    });

    instrumento = SynthDef(\alientoEspectral, { |i=0, tono=0, cents=0, timbre=0, panorama=0,
        volumen=80, habilitada=1, ciclo=13, cola=12|
        var x, env, memoria, energia, aire, tonoBase, razon, pesos, parciales, campo, nivel, actividad;
        var perfil=timbre.round.clip(0,7);
        // Suboctava, cuerpo, octava, modo del vidrio, segundo oscilador, tiempo de caída.
        pesos = [
            [0.35,0.10,0.53,0.12,0.06,0.16,0.26,0.03],
            [0.53,0.54,0.37,0.39,0.44,0.44,0.57,0.34],
            [0.09,0.25,0.07,0.21,0.14,0.12,0.04,0.38],
            [0.04,0.10,0.03,0.13,0.30,0.06,0.02,0.18],
            [0.04,0.02,0.01,0.19,0.05,0.27,0.12,0.06],
            [1.12,0.83,1.3,1.25,0.75,0.94,1.4,0.87]
        ].collect { |tabla| Lag.kr(Select.kr(perfil,tabla),0.12) };
        x=In.ar(32+i,1);
        env=Amplitude.kr(BPF.ar(x,modos,[0.24] ++ (0.046 ! 10)),0.007,0.21);
        energia=((env-0.00055).max(0)*30).tanh.sqrt
            * Amplitude.kr(x,0.004,0.21).linlin(0.0035,0.0175,0,1);
        memoria=LagUD.kr(energia,0.85,32);
        energia=LagUD.kr(energia / (1 + (memoria*0.8)),0.48,
            Lag.kr(cola.clip(1,36),0.8) * pesos[5] * Array.series(11,1.3,-0.05));
        // La afinación modifica los osciladores. Los filtros siguen en las bandas medidas.
        razon=Lag.kr((tono.clip(-24,24)+(cents.clip(-50,50)/100)).midiratio,0.08);
        tonoBase=(modos / [1,4,8,8,8,8,8,8,8,16,16]) * razon;
        aire=SinOsc.kr(Lag.kr(ciclo.clip(4,40),1).reciprocal * (1+(i*0.017))
            * Array.series(11,0.87,0.023),Array.series(11,0,1.17)+(i*1.72)).range(0.19,1);
        parciales=SinOsc.ar(tonoBase*0.5,0,pesos[0])
            + SinOsc.ar(tonoBase,0,pesos[1])
            + SinOsc.ar(tonoBase*2,0,pesos[2]*aire)
            + SinOsc.ar((modos*razon).min(SampleRate.ir*0.44),0,pesos[3]*aire)
            + SinOsc.ar(tonoBase*1.002,0,pesos[4]);
        nivel=Lag.kr(volumen.clip(0,100)*0.01*habilitada,0.05);
        actividad=energia*aire*nivel;
        campo=Mix(parciales*actividad);
        Out.ar(42,Pan2.ar(campo,Lag.kr(panorama.clip(-100,100)/100,0.12)));
        ReplaceOut.kr(32+(12*i),actividad ++ [Amplitude.kr(campo,0.01,0.26)]);
    });

    salida = SynthDef(\alientoSala, { |mezcla=0.78, nivel=0.25, puerta=1|
        var campo=In.ar(42,2), directo=In.ar(40,2);
        var sala, out, dato, lecturas, bandas, medidores;
        sala=FreeVerb2.ar(campo[0],campo[1],0.27,0.82,0.55);
        out=XFade2.ar(directo,sala,Lag.kr(mezcla.clip(0,1),0.13)*2-1);
        out=Limiter.ar(HPF.ar(out,38)*Lag.kr(nivel.clip(0,1),0.18),0.7,0.01);
        out=out*EnvGen.kr(Env.asr(0.25,1,0.16),puerta,doneAction:2);
        Out.ar(0,out);
        lecturas=In.kr(32,96).clump(12);
        bandas=lecturas.collect { |r| r.keep(11) }.sum;
        medidores=lecturas.collect { |r| r.last };
        dato=In.kr(0,2) ++ Amplitude.kr(out,0.01,0.35) ++ bandas ++ medidores ++ [In.kr(2)];
        SendReply.kr(Impulse.kr(18),'/aliento/medidor',dato);
    });

    // Orden explícito para que las ocho voces se sumen antes de la mezcla de sala.
    construir = { |id=100, p, filas, buf=0, posicion=0, grupo=1|
        var inicio, banco, fin;
        p=p ? (); filas=filas ? ajustes;
        inicio=[\s_new,\alientoEntrada,id,1,grupo,\buf,buf,\inicio,posicion,\t_buscar,1,
            \sensibilidad,p[\sensibilidad] ? 1,\umbral,p[\umbral] ? -38];
        banco=cantidad.collect { |i|
            [\s_new,\alientoEspectral,id+1+i,1,grupo,\i,i,
                \ciclo,p[\ciclo] ? 13,\cola,p[\cola] ? 12] ++ filas[i].asPairs
        };
        fin=[\s_new,\alientoSala,id+9,1,grupo,\nivel,p[\nivel] ? 0.25,\mezcla,p[\mezcla] ? 0.78];
        [inicio] ++ banco ++ [fin]
    };
    (defs:[entrada,instrumento,salida], mensajes:construir, ajustes:ajustes, nombres:nombres)
}
