// Lanzador de macOS. El motor de audio se ejecuta desde SuperCollider instalado.
#import <Cocoa/Cocoa.h>
#include <unistd.h>

static int aviso(NSString *mensaje) {
    [NSApplication sharedApplication];
    [NSApp activateIgnoringOtherApps:YES];
    NSAlert *alerta = [NSAlert new];
    alerta.messageText = @"Aliento";
    alerta.informativeText = mensaje;
    [alerta runModal];
    return 1;
}

int main(void) {
    @autoreleasepool {
        NSFileManager *fm = [NSFileManager defaultManager];
        NSString *base = [[NSBundle mainBundle] resourcePath];
        NSString *archivo = [base stringByAppendingPathComponent:@"supercollider/escucha.scd"];
        NSArray *ubicaciones = @[@"/Applications", [NSHomeDirectory() stringByAppendingPathComponent:@"Applications"]];
        if (![fm isReadableFileAtPath:archivo]) {
            return aviso(@"Faltan los archivos de síntesis. Volver a extraer el paquete completo.");
        }
        for (NSString *dir in ubicaciones) {
            NSString *sc = [dir stringByAppendingPathComponent:@"SuperCollider.app/Contents/MacOS/sclang"];
            if ([fm isExecutableFileAtPath:sc]) {
                const char *programa = sc.fileSystemRepresentation;
                execl(programa, programa, "-D", "-u", "57148", archivo.fileSystemRepresentation, (char *)NULL);
                return aviso(@"No se pudo iniciar sclang. Revisar la instalación de SuperCollider.");
            }
        }
        return aviso(@"Instalar SuperCollider.app en Aplicaciones y abrir Aliento de nuevo.\n\nsupercollider.github.io/downloads/");
    }
}
