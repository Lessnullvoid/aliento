// Cargar desde A.scd, B.scd o C.scd con el servidor local detenido.
(
"voz.scd".loadRelative;
if(s.serverRunning) { Error("Servidor activo. Detenerlo antes de cambiar de grupo").throw };
~n = if(~grupo == "A") { 8 } { 2 };
s.options.numInputBusChannels = ~n;
s.options.numOutputBusChannels = if(~n == 8) { 4 } { 2 };
s.options.sampleRate = 48000;
s.options.blockSize = 64;
s.options.memSize = 65536;
s.waitForBoot({
    var receptor = NetAddr("127.0.0.1", 57130);
    ~definiciones.do { |def| def.add };
    s.sync;
    ~bus = Bus.audio(s, 2);
    ~voces = Array.fill(~n, { |i|
        Synth(~tipo.value(i), [\entrada, i, \bus, ~bus.index,
            \raiz, ~raices[i], \pan, ~pan.value(i, ~n)])
    });
    ~master = Synth.tail(s, \sala, [\bus, ~bus.index, \estereo, (~n == 8).asInteger]);
    OSCdef(\energiaAliento, { |msg|
        // SendReply antepone nodo e id. La numeración exterior empieza en 1.
        receptor.sendMsg('/crystal/status', ~grupo, msg[3].asInteger + 1,
            msg[4].asFloat, msg[5].asInteger);
    }, '/crystal/status', s.addr);
    OSCdef(\semillaAliento, { |msg, time, addr|
        if((addr.ip == "127.0.0.1") and: { ~grupo == "A" }
            and: { msg[1] == "A" } and: { [5, 7].includes(msg[2]) }) {
            ~voces[msg[2] - 1].set(\t_semilla, 1);
        };
    }, '/aliento/seed');
    ~silencio = {
        ~master.set(\nivel, 0);
        if(~n == 8) { [4, 6].do { |i| ~voces[i].set(\envio, 0) } };
    };
    ("Aliento " ++ ~grupo ++ " en silencio. Puerto OSC " ++ NetAddr.langPort).postln;
});
)
