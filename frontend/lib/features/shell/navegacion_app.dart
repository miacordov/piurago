import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../data/api/auth_service.dart';
import '../../data/models/lugar.dart';
import 'app_shell.dart';

/// Pedido de abrir Planificar viaje con el origen y el destino ya elegidos
/// (por ejemplo, "Ver alternativas" a un tramo congestionado).
class PedidoViaje {
  const PedidoViaje({required this.origen, required this.destino});

  final Lugar origen;
  final Lugar destino;
}

/// Sección visible del shell y pedidos para abrir el mapa en una línea o en
/// Planificar viaje. Cambiar de sección no reconstruye las pantallas: cada una
/// conserva lo que el usuario estaba haciendo.
class NavegacionApp extends ChangeNotifier {
  NavegacionApp({
    this._seccion = SeccionApp.inicio,
    this._idRutaMapa,
    this._viajeMapa,
  });

  SeccionApp _seccion;

  /// Secciones por las que se pasó, para volver con la flecha o con el botón
  /// atrás del celular. Inicio es la base: al llegar a él se vacía.
  final List<SeccionApp> _anteriores = [];
  static const _maximoAnteriores = 20;

  int? _idRutaMapa;
  PedidoViaje? _viajeMapa;
  int _solicitudMapa = 0;

  SeccionApp get seccion => _seccion;

  /// Línea que el mapa debe mostrar (null: Planificar viaje).
  int? get idRutaMapa => _idRutaMapa;

  /// Sube con cada [abrirMapa]: el mapa sabe que es un pedido nuevo aunque
  /// la línea sea la misma.
  int get solicitudMapa => _solicitudMapa;

  /// Viaje que Planificar viaje debe buscar al abrirse (si hay uno).
  PedidoViaje? get viajeMapa => _viajeMapa;

  /// Hay una sección anterior a la que volver.
  bool get puedeVolver => _anteriores.isNotEmpty;

  void _cambiarA(SeccionApp seccion) {
    if (seccion == _seccion) return;
    if (seccion == SeccionApp.inicio) {
      _anteriores.clear();
    } else {
      _anteriores.add(_seccion);
      if (_anteriores.length > _maximoAnteriores) _anteriores.removeAt(0);
    }
    _seccion = seccion;
  }

  /// Muestra [seccion] tal como se dejó.
  void ir(SeccionApp seccion) {
    if (seccion == _seccion) return;
    _cambiarA(seccion);
    notifyListeners();
  }

  /// Regresa a la sección anterior, tal como se dejó.
  void volver() {
    if (_anteriores.isEmpty) return;
    _seccion = _anteriores.removeLast();
    notifyListeners();
  }

  /// Va al mapa y le pide mostrar [idRuta] o, sin ella, Planificar viaje
  /// (con [viaje] ya cargado, si se indica).
  void abrirMapa({int? idRuta, PedidoViaje? viaje}) {
    _cambiarA(SeccionApp.mapa);
    _idRutaMapa = idRuta;
    _viajeMapa = viaje;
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
  SeccionApp.inicio => AppRoutes.inicio,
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

/// Abre el mapa en [idRuta] o, sin ella, en Planificar viaje (con [viaje]
/// ya buscado, si se indica).
void abrirMapa(BuildContext context, {int? idRuta, PedidoViaje? viaje}) {
  final navegacion = AlcanceNavegacion.leer(context);
  if (navegacion != null) {
    return navegacion.abrirMapa(idRuta: idRuta, viaje: viaje);
  }
  Navigator.of(context)
      .pushReplacementNamed(AppRoutes.mapa, arguments: viaje ?? idRuta);
}

/// Flecha para volver a la sección anterior; no se muestra si no hay a dónde
/// volver o fuera del shell.
class BotonVolver extends StatelessWidget {
  const BotonVolver({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final navegacion = AlcanceNavegacion.maybeOf(context);
    if (navegacion == null || !navegacion.puedeVolver) {
      return const SizedBox.shrink();
    }
    return IconButton(
      key: const ValueKey('volver'),
      tooltip: 'Volver',
      onPressed: navegacion.volver,
      color: color,
      icon: const Icon(Icons.arrow_back_rounded),
    );
  }
}
