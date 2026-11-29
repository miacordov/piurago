import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../data/api/auth_service.dart';
import 'app_shell.dart';

/// Sección visible del shell y pedidos para abrir el mapa en una línea o en
/// Planificar viaje. Cambiar de sección no reconstruye las pantallas: cada una
/// conserva lo que el usuario estaba haciendo.
class NavegacionApp extends ChangeNotifier {
  NavegacionApp({this._seccion = SeccionApp.mapa, this._idRutaMapa});

  SeccionApp _seccion;
  int? _idRutaMapa;
  int _solicitudMapa = 0;

  SeccionApp get seccion => _seccion;

  /// Línea que el mapa debe mostrar (null: Planificar viaje).
  int? get idRutaMapa => _idRutaMapa;

  /// Sube con cada [abrirMapa]: el mapa sabe que es un pedido nuevo aunque
  /// la línea sea la misma.
  int get solicitudMapa => _solicitudMapa;

  /// Muestra [seccion] tal como se dejó.
  void ir(SeccionApp seccion) {
    if (seccion == _seccion) return;
    _seccion = seccion;
    notifyListeners();
  }

  /// Va al mapa y le pide mostrar [idRuta] (o Planificar viaje si es null).
  void abrirMapa({int? idRuta}) {
    _seccion = SeccionApp.mapa;
    _idRutaMapa = idRuta;
    _solicitudMapa++;
    notifyListeners();
  }
}

/// Da acceso a la [NavegacionApp] del shell a las pantallas.
class AlcanceNavegacion extends InheritedNotifier<NavegacionApp> {
  const AlcanceNavegacion({
    super.key,
    required NavegacionApp super.notifier,
    required super.child,
  });

  static NavegacionApp? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AlcanceNavegacion>()?.notifier;

  /// La navegación del shell, sin suscribirse a sus cambios (para usar en
  /// los gestos).
  static NavegacionApp? leer(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AlcanceNavegacion>()?.notifier;

  /// Hay un shell arriba (sin suscribirse a sus cambios).
  static bool existe(BuildContext context) => leer(context) != null;
}

/// Sesión del usuario para el avatar y el menú de la cuenta. Se reconstruye
/// al entrar o salir.
class AlcanceCuenta extends InheritedNotifier<AuthService> {
  const AlcanceCuenta({super.key, super.notifier, required super.child});

  static AuthService? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AlcanceCuenta>()?.notifier;
}

String _rutaDe(SeccionApp seccion) => switch (seccion) {
  SeccionApp.rutas => AppRoutes.rutas,
  SeccionApp.mapa => AppRoutes.mapa,
  SeccionApp.congestion => AppRoutes.congestion,
};

/// Va a [seccion]. Fuera del shell (una pantalla suelta en una prueba)
/// reemplaza la ruta.
void irASeccion(BuildContext context, SeccionApp seccion) {
  final navegacion = AlcanceNavegacion.leer(context);
  if (navegacion != null) return navegacion.ir(seccion);
  Navigator.of(context).pushReplacementNamed(_rutaDe(seccion));
}

/// Abre el mapa en [idRuta] o, sin ella, en Planificar viaje.
void abrirMapa(BuildContext context, {int? idRuta}) {
  final navegacion = AlcanceNavegacion.leer(context);
  if (navegacion != null) return navegacion.abrirMapa(idRuta: idRuta);
  Navigator.of(context).pushReplacementNamed(AppRoutes.mapa, arguments: idRuta);
}
