import 'package:flutter/material.dart';

import 'core/routes.dart';
import 'core/theme/app_theme.dart';
import 'data/api/almacen_sesion.dart';
import 'data/api/auth_service.dart';
import 'data/lugares/buscador_lugares.dart';
import 'data/lugares/mis_lugares.dart';
import 'data/models/lugar.dart';
import 'data/rutas_repository.dart';
import 'data/viajes/comparto_mi_viaje.dart';
import 'data/viajes/historial_viajes.dart';
import 'features/inicio/inicio_page.dart';
import 'features/viaje/avisame.dart';
import 'data/ubicacion/servicio_ubicacion.dart';
import 'features/auth/login_page.dart';
import 'features/congestion/congestion_page.dart';
import 'features/map/map_page.dart';
import 'features/viaje/mis_lugares_ui.dart';
import 'features/map/ubicacion_usuario.dart';
import 'features/routes/routes_page.dart';
import 'features/shell/app_shell.dart';
import 'features/shell/navegacion_app.dart';
import 'features/shell/shell_scaffold.dart';

class PiuraGoApp extends StatelessWidget {
  const PiuraGoApp({
    super.key,
    this.rutasRepository,
    this.authService,
    this.buscadorLugares,
    this.lugaresConocidos = const [],
    this.mostrarMapaBase = true,
    this.servicioUbicacion,
    this.sesionUbicacion,
    this.misLugares,
    this.historialViajes,
    this.avisame,
    this.comparteMiViaje,
    this.compartirTexto,
    this.almacen,
    this.reloj = DateTime.now,
  });

  /// Almacenamiento local para recordar la elección de compartir ubicación.
  final AlmacenSesion? almacen;

  /// Hora actual (las pruebas la fijan: el horario de las líneas depende de
  /// ella).
  final DateTime Function() reloj;

  /// Fuente de datos de las rutas. Si no se indica, se usan datos de prueba.
  final RutasRepository? rutasRepository;

  /// Sesión con el backend. Si hay una sesión registrada guardada, la app
  /// abre directamente en Rutas. Sin él (pruebas, modo demo), el acceso no
  /// llama al backend.
  final AuthService? authService;

  /// Buscador de lugares en línea de "¿A dónde vas?". Si no se indica, solo
  /// se sugieren los paraderos (por ejemplo, en las pruebas, sin internet).
  final BuscadorLugares? buscadorLugares;

  /// Base propia de calles y lugares para las sugerencias (en la app se usa
  /// lugaresDePiura; en las pruebas, ninguna).
  final List<Lugar> lugaresConocidos;

  /// Permite desactivar el mapa real (por ejemplo, en las pruebas, que no
  /// tienen acceso a internet).
  final bool mostrarMapaBase;

  /// Servicio de geolocalización. Si no se indica, usa Geolocator real.
  final ServicioUbicacion? servicioUbicacion;

  /// Recuerda si ya se pidió el permiso de ubicación en esta sesión. Si no
  /// se indica, se usa una sola en memoria para toda la ejecución de la app.
  final SesionUbicacion? sesionUbicacion;

  /// "Mis lugares" (en el dispositivo o en la cuenta). Null: sin la función.
  final MisLugares? misLugares;

  /// Historial de viajes del registrado. Null: no se registran viajes.
  final HistorialViajes? historialViajes;

  /// "Avísame cuando llegue mi combi". Null: la opción no aparece.
  final Avisame? avisame;

  /// "Comparto mi viaje". Null: la opción no aparece.
  final ComparteMiViaje? comparteMiViaje;

  /// Menú de compartir del sistema (se reemplaza en las pruebas).
  final Future<void> Function(String texto)? compartirTexto;

  static final _sesionPorDefecto = SesionUbicacion();

  @override
  Widget build(BuildContext context) {
    final repository = rutasRepository ?? const FakeRutasRepository();
    final ubicacion = servicioUbicacion ?? const GeolocatorServicioUbicacion();

    Widget shell(BuildContext context, SeccionApp seccion) {
      // El mapa se abre en una línea (int) o con un viaje (PedidoViaje).
      final argumento = seccion == SeccionApp.mapa
          ? ModalRoute.of(context)?.settings.arguments
          : null;
      return ShellPrincipal(
        seccionInicial: seccion,
        idRutaInicial: argumento is int ? argumento : null,
        viajeInicial: argumento is PedidoViaje ? argumento : null,
        esDemostracion: repository.esDemostracion,
        inicio: (_) => InicioPage(
          reloj: reloj,
          mostrarMapa: mostrarMapaBase,
          ubicacion: ubicacion,
        ),
        rutas: (_) =>
            RoutesPage(repository: repository, mostrarMapa: mostrarMapaBase),
        congestion: (_) => CongestionPage(
          repository: repository,
          mostrarMapa: mostrarMapaBase,
        ),
        mapa: (_, idRuta, viaje, solicitud) => MapPage(
          repository: repository,
          buscadorLugares: buscadorLugares,
          lugaresConocidos: lugaresConocidos,
          idRuta: idRuta,
          viaje: viaje,
          solicitud: solicitud,
          mostrarMapa: mostrarMapaBase,
          servicioUbicacion: ubicacion,
          sesionUbicacion: sesionUbicacion ?? _sesionPorDefecto,
          almacen: almacen,
          reloj: reloj,
        ),
      );
    }

    final rutas = <String, WidgetBuilder>{
      AppRoutes.login: (_) =>
          LoginPage(authService: authService, mostrarMapa: mostrarMapaBase),
      AppRoutes.inicio: (context) => shell(context, SeccionApp.inicio),
      // Las secciones viven en un solo shell (ver ShellPrincipal):
      // estas rutas solo eligen con cuál se abre.
      AppRoutes.rutas: (context) => shell(context, SeccionApp.rutas),
      AppRoutes.mapa: (context) => shell(context, SeccionApp.mapa),
      AppRoutes.congestion: (context) => shell(context, SeccionApp.congestion),
    };

    return MaterialApp(
      title: 'PiuraGo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Primero el login: con una sesión registrada guardada se entra directo
      // a Inicio. Quien no quiere cuenta sigue con "Continuar como pasajero
      // anónimo". Sin AuthService (modo demostración) no hay login.
      // En la web la dirección del navegador (por ejemplo /#/mapa) no se salta
      // el login: sin sesión registrada siempre se empieza por él.
      onGenerateInitialRoutes: (pedida) {
        final entra = authService == null || authService!.esRegistrado;
        final nombre = !entra
            ? AppRoutes.login
            : (rutas.containsKey(pedida) && pedida != AppRoutes.login
                  ? pedida
                  : AppRoutes.inicio);
        return [
          MaterialPageRoute<void>(
            settings: RouteSettings(name: nombre),
            builder: rutas[nombre]!,
          ),
        ];
      },
      // El avatar de cualquier pantalla se actualiza al entrar o salir.
      builder: (context, child) => AlcanceCuenta(
        notifier: authService,
        child: AlcanceMisLugares(
          notifier: misLugares,
          child: AlcanceHistorialViajes(
            historial: historialViajes,
            child: AlcanceAvisame(
              notifier: avisame,
              child: AlcanceComparteMiViaje(
                notifier: comparteMiViaje,
                compartirTexto: compartirTexto,
                child: child!,
              ),
            ),
          ),
        ),
      ),
      routes: rutas,
    );
  }
}
