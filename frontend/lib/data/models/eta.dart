/// Tiempo estimado hasta una unidad de la ruta, según el backend.
///
/// Dos orígenes:
/// - `GET /api/reportes-gps/eta/{idRuta}` (EtaResponseDTO): ETA al próximo
///   paradero del bus.
/// - `GET /api/rutas/{id}/eta?paradero={idParadero}` (EtaParaderoResponseDTO):
///   ETA hacia el paradero donde espera el pasajero. Trae además `numeroBuses`,
///   `edadDatoSegundos`, `velocidadKmh` y, si es SIMULADO, `frecuenciaMinutos`.
class Eta {
  const Eta({
    required this.minutos,
    required this.simulado,
    this.idParadero,
    this.numeroBuses,
    this.edadDatoSegundos,
    this.velocidadKmh,
    this.frecuenciaMinutos,
    this.numeroColaboradores,
  });

  /// Lee la respuesta del backend. `minutosEstimados` se redondea hacia arriba;
  /// `origen` es "REAL" (hay pasajeros compartiendo el GPS) o "SIMULADO". Los
  /// campos del ETA por paradero son opcionales: el endpoint viejo no los trae.
  factory Eta.fromJson(Map<String, dynamic> json) {
    final minutos = (json['minutosEstimados'] as num).toDouble();
    return Eta(
      minutos: minutos.ceil(),
      simulado: json['origen'] != 'REAL',
      idParadero: (json['idParadero'] as num?)?.toInt(),
      numeroBuses: (json['numeroBuses'] as num?)?.toInt(),
      edadDatoSegundos: (json['edadDatoSegundos'] as num?)?.toInt(),
      velocidadKmh: (json['velocidadKmh'] as num?)?.toDouble(),
      frecuenciaMinutos: (json['frecuenciaMinutos'] as num?)?.toInt(),
      numeroColaboradores: (json['numeroColaboradores'] as num?)?.toInt(),
    );
  }

  final int minutos;

  /// No hay pasajeros compartiendo el GPS: el tiempo es una estimación.
  final bool simulado;

  /// Paradero al que corresponde el ETA (solo en el ETA por paradero).
  final int? idParadero;

  /// Cuántos buses (colaboradores) informan el ETA (solo ETA por paradero).
  final int? numeroBuses;

  /// Antigüedad en segundos del dato más reciente usado (solo REAL por paradero).
  final int? edadDatoSegundos;

  /// Velocidad usada en el cálculo, km/h (solo REAL por paradero).
  final double? velocidadKmh;

  /// Frecuencia de la línea, en minutos (solo SIMULADO por paradero).
  final int? frecuenciaMinutos;

  /// Pasajeros distintos que comparten el GPS en esta línea ahora.
  final int? numeroColaboradores;
}
