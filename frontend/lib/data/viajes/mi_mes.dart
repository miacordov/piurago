/// "Tu mes en PiuraGo": resumen de los viajes del registrado en un mes.
class MiMes {
  const MiMes({
    required this.mes,
    required this.viajes,
    required this.minutosABordo,
    required this.dias,
    required this.lineas,
    this.lineaFavorita,
    this.destinoFavorito,
    required this.viajesCompartidos,
    required this.puntos,
    required this.viajesMesAnterior,
  });

  factory MiMes.fromJson(Map<String, dynamic> json) =>
      throw UnimplementedError();

  /// "2026-11".
  final String mes;
  final int viajes;
  final int minutosABordo;
  final int dias;
  final int lineas;
  final String? lineaFavorita;
  final String? destinoFavorito;
  final int viajesCompartidos;
  final int puntos;
  final int viajesMesAnterior;
}

/// "noviembre" para "2026-11".
String nombreDelMes(String mes) => '';

/// "1 h 20 min", "45 min".
String textoDuracion(int minutos) => '';

/// Texto para compartir el resumen del mes.
String textoParaCompartir(MiMes m) => '';
