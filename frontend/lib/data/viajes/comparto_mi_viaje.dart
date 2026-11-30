import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../features/viaje/planificador_viaje.dart';
import '../api/auth_service.dart';

/// En qué está "Comparto mi viaje".
enum EstadoComparto { inactivo, creando, activo }

/// "Comparto mi viaje" (solo con cuenta): crea un enlace temporal y manda la
/// última posición mientras dura la guía, para que un contacto vea por dónde
/// va el pasajero. Termina al llegar, al salir de la guía o a pedido.
class ComparteMiViaje extends ChangeNotifier {
  ComparteMiViaje({
    http.Client? cliente,
    Uri? baseUrl,
    required this.authService,
    this.intervalo = const Duration(seconds: 20),
    DateTime Function()? reloj,
  }) : cliente = cliente ?? http.Client(),
       baseUrl = baseUrl ?? Uri.parse('http://localhost:8080'),
       _reloj = reloj ?? DateTime.now;

  final http.Client cliente;
  final Uri baseUrl;
  final AuthService authService;

  /// Cada cuánto se manda la posición como máximo.
  final Duration intervalo;
  final DateTime Function() _reloj;

  EstadoComparto get estado => EstadoComparto.inactivo;

  /// El enlace para compartir, mientras está activo.
  String? get enlace => null;

  /// Crea el enlace y empieza a seguir la guía de [planificador]. Devuelve
  /// el enlace, o null sin cuenta o si falla.
  Future<String?> empezar(PlanificadorViaje planificador) async => null;

  /// Nueva posición del GPS (la pasa el mapa).
  void alMoverse(LatLng punto) {}

  /// "Dejar de compartir": termina el enlace y borra la posición.
  Future<void> terminar() async {}
}

/// Da [ComparteMiViaje] a la app (se pone en MaterialApp.builder).
class AlcanceComparteMiViaje extends InheritedNotifier<ComparteMiViaje> {
  const AlcanceComparteMiViaje({
    super.key,
    super.notifier,
    this.compartirTexto,
    required super.child,
  });

  /// Abre el menú de compartir del sistema; se reemplaza en las pruebas.
  final Future<void> Function(String texto)? compartirTexto;

  static AlcanceComparteMiViaje? _de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AlcanceComparteMiViaje>();

  static ComparteMiViaje? of(BuildContext context) => _de(context)?.notifier;

  static Future<void> Function(String texto)? compartirDe(
    BuildContext context,
  ) => _de(context)?.compartirTexto;
}

/// Etapa que ve el contacto: CAMINANDO, ESPERANDO o A_BORDO.
String? etapaCompartida(PasoViaje? paso) => null;
