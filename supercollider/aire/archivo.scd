// Normalización de formato. Se conserva el nivel de entrada.
{ |origen, listo, fallo|
    var exe = ["/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg", "/usr/bin/ffmpeg"]
        .detect { |p| File.exists(p) } ? "ffmpeg";
    var directorio = "TMPDIR".getenv ? "/tmp";
    var wav = directorio +/+ ("aliento_" ++ Date.localtime.stamp ++ "_" ++ 99999999.rand ++ ".wav");
    var limpiar = { if(File.exists(wav)) { File.delete(wav) } };
    var nativo = File.exists("/usr/bin/afconvert");
    var cmd = if(nativo) {
        "/usr/bin/afconvert -f WAVE -d LEF32@48000 -c 2 " ++ origen.shellQuote ++ " " ++ wav.shellQuote
    } {
        exe.shellQuote ++ " -nostdin -loglevel error -n -i " ++ origen.shellQuote
            ++ " -map 0:a:0 -vn -ac 2 -ar 48000 -c:a pcm_f32le " ++ wav.shellQuote
    };
    if(["mp3", "wav", "wave"].includesEqual(PathName(origen).extension.asString.toLower)) {
        cmd.unixCmd({ |estado|
            {
                var f = SoundFile.new;
                if((estado == 0) and: { f.openRead(wav) }) {
                    var dur = f.duration;
                    f.close;
                    if(dur > 0) { listo.value(wav, dur) } {
                        limpiar.value; fallo.value("Archivo vacío")
                    }
                } {
                    limpiar.value; fallo.value("No se pudo leer el audio. Revisar el archivo y el conversor.")
                };
            }.defer;
        }, false);
    } { fallo.value("Formato admitido · MP3 o WAV") };
}
