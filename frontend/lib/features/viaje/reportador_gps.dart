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

  // RED: todavía sin throttle, sin reintento y sin corte.
  Future<bool> reportar(double latitud, double longitud) async {
    return repositorio.reportarGps(
      idRuta: idRuta,
      latitud: latitud,
      longitud: longitud,
    );
  }

  void detener() {}
}
