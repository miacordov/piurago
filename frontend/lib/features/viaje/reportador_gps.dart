import '../../data/rutas_repository.dart';

/// Lógica pura y testeable del reporte GPS colaborativo: decide cuándo enviar
/// la posición real al backend (throttle), reintenta en silencio una vez ante
/// fallas de red, respeta el Retry-After de un 429 y, si el backend rechaza
/// varios reportes seguidos por implausibles (422), deja de enviar y avisa:
/// probablemente el pasajero ya no va en esta línea. Sin dependencias de
/// Flutter: el reloj y el repositorio se inyectan.
class ReportadorGpsColaborativo {
  ReportadorGpsColaborativo({
    required this.repositorio,
    required this.idRuta,
    this.reloj = DateTime.now,
    this.intervalo = const Duration(seconds: 7),
    this.alParecerOtraLinea,
  });

  final FuenteReportesGps repositorio;
  final int idRuta;
  final DateTime Function() reloj;

  /// Tiempo mínimo entre envíos (5 a 10 s).
  final Duration intervalo;

  /// Se llama una vez cuando se corta por rechazos 422 repetidos.
  final void Function()? alParecerOtraLinea;

  /// Rechazos 422 seguidos que hacen pensar que el pasajero cambió de línea.
  static const rechazosParaCortar = 3;

  DateTime? _ultimoEnvio;
  DateTime? _esperarHasta;
  int _rechazosSeguidos = 0;
  bool _activo = true;
  bool _pareceOtraLinea = false;

  /// true si se cortó porque el backend rechazó varios reportes seguidos.
  bool get pareceOtraLinea => _pareceOtraLinea;

  /// Reporta la posición si pasó [intervalo] desde el último envío y no hay
  /// que esperar un Retry-After. Devuelve true si el backend lo guardó ahora.
  /// No hace nada si ya se llamó a [detener].
  Future<bool> reportar(double latitud, double longitud) async {
    if (!_activo) return false;
    final ahora = reloj();
    final espera = _esperarHasta;
    if (espera != null && ahora.isBefore(espera)) return false;
    final ultimo = _ultimoEnvio;
    if (ultimo != null && ahora.difference(ultimo) < intervalo) return false;
    _ultimoEnvio = ahora;

    final resultado = await _enviarConReintento(latitud, longitud);
    switch (resultado.estado) {
      case EstadoReporteGps.enviado:
        _rechazosSeguidos = 0;
        return true;
      case EstadoReporteGps.demasiadoPronto:
        _esperarHasta = ahora.add(resultado.reintentarEn ?? intervalo);
        return false;
      case EstadoReporteGps.implausible:
        _rechazosSeguidos++;
        if (_rechazosSeguidos >= rechazosParaCortar && _activo) {
          _activo = false;
          _pareceOtraLinea = true;
          alParecerOtraLinea?.call();
        }
        return false;
      case EstadoReporteGps.fallo:
        return false;
    }
  }

  /// Solo una falla de red se reintenta: un 429 o un 422 son respuestas del
  /// backend y reintentar al instante no cambiaría nada.
  Future<ResultadoReporteGps> _enviarConReintento(
    double latitud,
    double longitud,
  ) async {
    var resultado = const ResultadoReporteGps.fallo();
    for (var intento = 0; intento < 2; intento++) {
      try {
        resultado = await repositorio.reportarGps(
          idRuta: idRuta,
          latitud: latitud,
          longitud: longitud,
        );
      } catch (_) {
        resultado = const ResultadoReporteGps.fallo();
      }
      if (resultado.estado != EstadoReporteGps.fallo) return resultado;
    }
    return resultado;
  }

  /// Corta los reportes: al bajar, salir del viaje, llegar o en dispose.
  void detener() => _activo = false;
}
