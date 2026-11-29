import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import 'servicio_ubicacion.dart';

/// Envía una posición al backend. Devuelve true si el servidor la aceptó.
typedef EnviarPosicion = Future<bool> Function(LatLng punto);

/// GPS colaborativo de un viaje (RF-04, RNF-08).
///
/// Reglas que garantiza:
/// - No abre el GPS si el sistema no concede el permiso.
/// - Solo envía coordenadas que entregó el GPS del equipo: nunca inventa una
///   posición (por ejemplo, la de un paradero).
/// - Envía la primera posición en cuanto llega y luego una cada [intervalo]
///   (8 s, dentro de los 5–10 s del diseño). Si el bus está detenido y el GPS
///   no da una posición nueva, vuelve a reportar la última mientras sea
///   reciente: un bus parado también es dato de congestión.
/// - Si pasan [antiguedadMaxima] sin posiciones nuevas, deja de enviar y
///   marca [sinSenal] (no reporta una ubicación vieja como si fuera actual).
/// - [detener] corta el GPS y los envíos de inmediato.
class ColaboracionGps extends ChangeNotifier {
  ColaboracionGps({
    required this.servicio,
    this.enviar,
    this.intervalo = intervaloPorDefecto,
    this.antiguedadMaxima = antiguedadMaximaPorDefecto,
  });

  static const intervaloPorDefecto = Duration(seconds: 8);
  static const antiguedadMaximaPorDefecto = Duration(seconds: 60);

  final ServicioUbicacion servicio;
  final EnviarPosicion? enviar;
  final Duration intervalo;
  final Duration antiguedadMaxima;

  StreamSubscription<PosicionUsuario>? _suscripcion;
  Timer? _temporizador;

  bool _compartiendo = false;
  bool _detenida = false;
  LatLng? _ultimaPosicion;

  /// Ciclos del temporizador desde la última posición nueva del GPS.
  int _ciclosSinPosicion = 0;
  bool _primeraEnviada = false;
  int _enviados = 0;
  int _fallidos = 0;

  /// true desde que el permiso se concede hasta que se llama a [detener].
  bool get compartiendo => _compartiendo;

  /// false en el modo demostración: se sigue la posición, pero no se envía.
  bool get puedeEnviar => enviar != null;

  /// Última posición real del equipo (null hasta que el GPS responde).
  LatLng? get ultimaPosicion => _ultimaPosicion;

  /// Compartiendo, pero sin una posición reciente del GPS.
  bool get sinSenal =>
      _compartiendo &&
      (_ultimaPosicion == null ||
          intervalo * _ciclosSinPosicion >= antiguedadMaxima);

  int get enviados => _enviados;
  int get fallidos => _fallidos;

  /// Pide el permiso del sistema y, solo si se concede, empieza a escuchar
  /// el GPS. Devuelve el estado del permiso.
  Future<EstadoPermisoUbicacion> iniciar() async {
    if (_compartiendo || _detenida) {
      return _compartiendo
          ? EstadoPermisoUbicacion.concedido
          : EstadoPermisoUbicacion.denegado;
    }
    final estado = await servicio.solicitar();
    if (estado != EstadoPermisoUbicacion.concedido || _detenida) {
      return estado;
    }
    _compartiendo = true;
    _suscripcion = servicio
        .posiciones(distanceFilter: 0)
        .listen(_alRecibirPosicion, onError: (_) {});
    _temporizador = Timer.periodic(intervalo, (_) => _alCumplirseIntervalo());
    notifyListeners();
    return estado;
  }

  void _alRecibirPosicion(PosicionUsuario posicion) {
    if (!_compartiendo) return;
    final volvioLaSenal = sinSenal;
    _ultimaPosicion = posicion.punto;
    _ciclosSinPosicion = 0;
    // La primera posición (o la primera tras perder la señal) se envía ya,
    // sin esperar al siguiente ciclo.
    if (!_primeraEnviada || volvioLaSenal) {
      _primeraEnviada = true;
      _enviarUltima();
    }
    notifyListeners();
  }

  void _alCumplirseIntervalo() {
    if (!_compartiendo || _ultimaPosicion == null) return;
    if (sinSenal) {
      notifyListeners();
      return;
    }
    _enviarUltima();
    _ciclosSinPosicion++;
    notifyListeners();
  }

  void _enviarUltima() {
    final enviar = this.enviar;
    final punto = _ultimaPosicion;
    if (enviar == null || punto == null) return;
    enviar(punto).then((aceptado) {
      if (aceptado) {
        _enviados++;
      } else {
        _fallidos++;
      }
      if (_compartiendo) notifyListeners();
    }, onError: (_) {
      _fallidos++;
    });
  }

  /// Detiene el GPS y los envíos. Se puede llamar varias veces.
  void detener() {
    if (_detenida) return;
    _detenida = true;
    final estabaCompartiendo = _compartiendo;
    _compartiendo = false;
    _temporizador?.cancel();
    _temporizador = null;
    _suscripcion?.cancel();
    _suscripcion = null;
    if (estabaCompartiendo) notifyListeners();
  }

  @override
  void dispose() {
    detener();
    super.dispose();
  }
}
