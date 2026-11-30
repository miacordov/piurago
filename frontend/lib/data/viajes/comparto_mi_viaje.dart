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

  static const _espera = Duration(seconds: 15);

  EstadoComparto _estado = EstadoComparto.inactivo;
  String? _token;
  String? _enlace;
  PlanificadorViaje? _planificador;
  DateTime? _ultimoEnvio;

  EstadoComparto get estado => _estado;

  /// El enlace para compartir, mientras está activo.
  String? get enlace => _enlace;

  Future<Map<String, String>> _cabeceras() async {
    final token = await authService.obtenerToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Uri _url([String sufijo = '']) =>
      baseUrl.replace(path: '/api/viajes-compartidos$sufijo');

  /// Crea el enlace y empieza a seguir la guía de [planificador]. Devuelve
  /// el enlace, o null sin cuenta o si falla.
  Future<String?> empezar(PlanificadorViaje planificador) async {
    if (!authService.esRegistrado || _estado == EstadoComparto.creando) {
      return null;
    }
    _estado = EstadoComparto.creando;
    notifyListeners();
    try {
      final r = await cliente
          .post(
            _url(),
            headers: await _cabeceras(),
            body: jsonEncode({
              'destinoNombre': planificador.destino?.nombre ?? 'mi destino',
              'idRuta': ?planificador.tramoEnCurso?.ruta.idRuta,
            }),
          )
          .timeout(_espera);
      if (r.statusCode != 201) throw StateError('HTTP ${r.statusCode}');
      final datos =
          jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      _token = datos['token'] as String;
      _enlace = baseUrl.replace(path: datos['ruta'] as String).toString();
    } catch (_) {
      _estado = EstadoComparto.inactivo;
      notifyListeners();
      return null;
    }
    _soltarPlanificador();
    _planificador = planificador..addListener(_alCambiarLaGuia);
    _ultimoEnvio = null;
    _estado = EstadoComparto.activo;
    notifyListeners();
    return _enlace;
  }

  /// Al llegar o salir de la guía, deja de compartir solo.
  void _alCambiarLaGuia() {
    final paso = _planificador?.paso;
    if (paso == null || paso == PasoViaje.llegaste) unawaited(terminar());
  }

  /// Nueva posición del GPS (la pasa el mapa).
  void alMoverse(LatLng punto) {
    final token = _token;
    if (_estado != EstadoComparto.activo || token == null) return;
    final ahora = _reloj();
    final ultimo = _ultimoEnvio;
    if (ultimo != null && ahora.difference(ultimo) < intervalo) return;
    _ultimoEnvio = ahora;
    final p = _planificador;
    unawaited(
      _enviar(token, {
        'latitud': punto.latitude,
        'longitud': punto.longitude,
        'etapa': ?etapaCompartida(p?.paso),
        if (p?.paso == PasoViaje.aBordo)
          'paraderosRestantes': ?p?.paraderosRestantes,
      }),
    );
  }

  Future<void> _enviar(String token, Map<String, Object?> cuerpo) async {
    try {
      final r = await cliente
          .put(
            _url('/$token/posicion'),
            headers: await _cabeceras(),
            body: jsonEncode(cuerpo),
          )
          .timeout(_espera);
      // Venció o lo terminó desde otro lado: se apaga sin avisar al servidor.
      if (r.statusCode == 404 && token == _token) _apagar();
    } catch (_) {
      // Sin red: se reintenta con la próxima posición.
    }
  }

  /// "Dejar de compartir": termina el enlace y borra la posición.
  Future<void> terminar() async {
    final token = _token;
    if (token == null) return;
    _apagar();
    try {
      await cliente
          .delete(_url('/$token'), headers: await _cabeceras())
          .timeout(_espera);
    } catch (_) {
      // Si no llega, el enlace vence solo a las 3 horas.
    }
  }

  void _apagar() {
    _soltarPlanificador();
    _token = null;
    _enlace = null;
    _estado = EstadoComparto.inactivo;
    notifyListeners();
  }

  void _soltarPlanificador() {
    _planificador?.removeListener(_alCambiarLaGuia);
    _planificador = null;
  }

  @override
  void dispose() {
    _soltarPlanificador();
    super.dispose();
  }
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
String? etapaCompartida(PasoViaje? paso) => switch (paso) {
  PasoViaje.esperarBus => 'ESPERANDO',
  PasoViaje.aBordo => 'A_BORDO',
  PasoViaje.caminarAlParadero ||
  PasoViaje.caminarAlTransbordo ||
  PasoViaje.caminarAlDestino => 'CAMINANDO',
  _ => null,
};
