// Definiciones compartidas por las tres Pi y por la prueba sin interfaz.
(
~voz = { |nombre, auxiliar|
    SynthDef(nombre, { |entrada=0, bus=16, pan=0, raiz=220, cola=1.6,
        directo=0.25, cuerpo=0.25, brillo=0.35, envio=0, t_semilla=0|
        var modos, x, bandas, energia, memoria, pesos, pulso, anillo;
        var parciales, serie, arco, mezcla, alarma, ventana, retorno, semilla;
        // Primera escucha. Sustituir estos seis modos por mediciones en Hz.
        modos = Lag.kr(NamedControl.kr(\modos, [440, 703, 1061, 1447, 1987, 2473])
            .clip(65, 14000), 0.8);
        x = LeakDC.ar(SoundIn.ar(entrada));
        alarma = SetResetFF.kr(Amplitude.kr(x, 0.001, 0.08) > 0.8, 0);
        x = LPF.ar(HPF.ar(x, 65), 13000);
        bandas = BPF.ar(x, modos, 0.035);
        energia = Amplitude.kr(bandas, 0.007, 0.22);
        memoria = LagUD.kr(energia, 0.8, 24);
        pesos = (1 + (memoria * 80)).reciprocal;
        pulso = Amplitude.kr(x, 0.004, 0.18);

        // Una resonancia por modo. La energía reciente reduce la ganancia de cada modo.
        anillo = Mix(Ringz.ar(x * 0.009, modos, cola.clip(0.1, 5)
            * [1.4, 1.2, 1, 0.9, 0.7, 0.5], pesos));
        // La envolvente de cada banda controla la amplitud de un parcial.
        parciales = (1..6);
        arco = LagUD.kr((energia * 6).clip(0, 0.25), 0.018, 1.5);
        serie = Mix(SinOsc.ar(Lag.kr(raiz.clip(40, 1100), 0.4) * parciales,
            0, arco * pesos / parciales.sqrt));
        mezcla = (x * directo) + (anillo * cuerpo) + (serie * brillo);
        Out.ar(bus, Pan2.ar(LeakDC.ar(mezcla).softclip, pan));

        // Solo los grafos A5 y A7 tienen acceso a una salida auxiliar.
        if(auxiliar.notNil) {
            ventana = EnvGen.kr(Env.linen(0.025, 0.6, 0.35), t_semilla);
            semilla = BPF.ar(PinkNoise.ar(0.08), modos[0], 0.1)
                * Decay2.kr(t_semilla, 0.01, 0.1);
            retorno = (Mix(bandas * pesos) + semilla) * ventana
                * Lag.kr(envio.clip(0, 0.1), 0.02) * (1 - alarma);
            Out.ar(auxiliar, Limiter.ar(LeakDC.ar(retorno), 0.04, 0.003));
        };
        SendReply.kr(Impulse.kr(5), '/crystal/status', [entrada, pulso, alarma]);
    })
};
~sala = SynthDef(\sala, { |bus=16, nivel=0, estereo=1|
    var par = In.ar(bus, 2);
    var salida = [Select.ar(estereo, [Mix(par) * 0.5, par[0]]), par[1] * estereo];
    Out.ar(0, Limiter.ar(salida * Lag.kr(nivel.clip(0, 1), 0.35), 0.5, 0.005));
});
~definiciones = [~voz.value(\cristal, nil), ~voz.value(\a5, 2),
    ~voz.value(\a7, 3), ~sala];
~tipo = { |i| switch(i, 4, { \a5 }, 6, { \a7 }, { \cristal }) };
~pan = { |i, n| if(n == 8) { i.linlin(0, 7, -0.85, 0.85) } { 0 } };
~raices = [196, 220, 247, 293.66, 329.63, 392, 440, 493.88];
)
