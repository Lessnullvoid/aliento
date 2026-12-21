// Plan de 16 pasos. La pantalla, el transporte OSC y las puertas de audio
// leen la misma partitura. Los ajustes escritos en cada fila se conservan.
{ |filas, bpm=48, vuelta=0|
    var n=filas.size, pasoMs=60000.0/bpm;
    // Alternar frases de conjunto con pasajes de dos y tres cristales.
    var cupo=n.min([4,3,2,3,4,4,3,2].wrapAt(vuelta));
    var pausa=[2,3,4,3].wrapAt(vuelta), largo=16-pausa;
    var densidad=[1,0.82,0.58,0.7,0.88,1,0.75,0.64].wrapAt(vuelta);
    var fin=0 ! n, recientes=[], usos=0 ! n, pasos, patrones;
    // Las filas se desplazan a velocidades distintas. Cada ocho vueltas
    // cambia también la posición relativa de los ataques entre cristales.
    patrones=filas.collect { |f,i|
        var pulsos=(f[\pulsos]*densidad).round.asInteger.clip(1,largo);
        var giro=f[\giro]+(vuelta*(1+(i%3)))+(vuelta.div(8)*(i+1));
        if(f[\activo].not or: { f[\pulsos]==0 }) { pulsos=0 };
        largo.collect { |j| (((j-giro)*pulsos)%largo)<pulsos }
    };
    pasos=16.collect { |j|
        var ahora=j*pasoMs, ms=0 ! n, pausaGlobal=j>=largo;
        var ocupados=(0..(n-1)).select { |i| fin[i]>ahora };
        var candidatos=[], enMarcha=ocupados.select { |i| (fin[i]-100)>ahora };
        if(pausaGlobal.not) {
            // Si coinciden varios ataques, se da prioridad a las filas menos
            // usadas. Desempatar por rotación evita favorecer al primer motor.
            candidatos=(0..(n-1)).rotate(vuelta+j).select { |i|
                patrones[i][j] and: { fin[i]<=ahora }
            };
            candidatos=candidatos.sort { |a,b| usos[a]<=usos[b] };
            candidatos.keep(cupo-ocupados.size).do { |i|
                // No reiniciar un barrido en marcha. Dejar 100 ms de margen
                // antes de la pausa y al reutilizar la plaza de un motor.
                ms[i]=filas[i][\ms].min((((largo-j)*pasoMs)-100).floor.asInteger);
                fin[i]=ahora+ms[i]+100;
                usos[i]=usos[i]+1;
                ocupados=ocupados.add(i);
                enMarcha=enMarcha.add(i)
            };
            // El decaimiento ocupa una plaza hasta que entra otra voz.
            recientes=(ocupados ++ recientes.reject { |i| ocupados.includes(i) }).keep(cupo)
        } {
            recientes=[]
        };
        (ms:ms, motores:enMarcha, voces:recientes, pausa:pausaGlobal)
    };
    (pasos:pasos, pausa:pausa, cupo:cupo, intervalo:pasoMs/1000, vuelta:vuelta, filas:filas.collect(_.copy))
}
