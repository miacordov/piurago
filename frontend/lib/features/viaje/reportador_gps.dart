import '../../data/rutas_repository.dart';

/// Lógica pura y testeable del reporte GPS colaborativo: decide cuándo enviar
/// la posición real al backend (throttle), reintenta en silencio una vez ante
/// fallas y deja de enviar cuando el viaje termina. Sin dependencias de
/// Flutter: el reloj y el repositorio se inyectan.
class ReportadorGpsColaborativo {
  ReportadorGpsColaborativo({
    required this.repositorio,
    required this.idRuta,
    this.reloj = DateTime.now,
    this.intervalo = const Duration(seconds: 7),
  });

  final FuenteReportesGps repositorio;
  final int idRuta;
  final DateTime Function() reloj;

  /// Tiempo mínimo entre envíos (5 a 10 s).
  final Duration intervalo;

  DateTime? _ultimoEnvio;
  bool _activo = true;

  /// Reporta la posición si pasó [intervalo] desde el último envío. Reintenta
  /// una vez en silencio si el backend falla. Devuelve true si se envió ahora.
  /// No hace nada si ya se llamó a [detener].
  Future<bool> reportar(double latitud, double longitud) async {
    if (!_activo) return false;
    final ahora = reloj();
    final ultimo = _ultimoEnvio;
    if (ultimo != null && ahora.difference(ultimo) < intervalo) return false;
    _ultimoEnvio = ahora;
    return _enviarConReintento(latitud, longitud);
  }

  Future<bool> _enviarConReintento(double latitud, double longitud) async {
    for (var intento = 0; intento < 2; intento++) {
      try {
        final ok = await repositorio.reportarGps(
          idRuta: idRuta,
          latitud: latitud,
          longitud: longitud,
        );
        if (ok) return true;
      } catch (_) {
        // Falla de red: se reintenta una vez en silencio.
      }
    }
    return false;
  }

  /// Corta los reportes: al bajar, salir del viaje, llegar o en dispose.
  void detener() => _activo = false;
}
