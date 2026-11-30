import 'notificaciones_movil.dart'
    if (dart.library.js_interop) 'notificaciones_web.dart'
    as plataforma;

/// Pide permiso para mostrar notificaciones (en el navegador). En el celular
/// no hace nada: el aviso es con vibración, sonido y el banner de la app.
Future<void> pedirPermisoNotificaciones() => plataforma.pedirPermiso();

/// Muestra una notificación del sistema si hay permiso (en el navegador, se ve
/// aunque la pestaña esté en segundo plano). Sin permiso no hace nada.
void notificar(String titulo, String cuerpo) =>
    plataforma.notificar(titulo, cuerpo);
