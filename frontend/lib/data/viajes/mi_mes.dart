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

  factory MiMes.fromJson(Map<String, dynamic> json) {
    int entero(String clave) => (json[clave] as num?)?.toInt() ?? 0;
    return MiMes(
      mes: json['mes'] as String? ?? '',
      viajes: entero('viajes'),
      minutosABordo: entero('minutosABordo'),
      dias: entero('dias'),
      lineas: entero('lineas'),
      lineaFavorita: json['lineaFavorita'] as String?,
      destinoFavorito: json['destinoFavorito'] as String?,
      viajesCompartidos: entero('viajesCompartidos'),
      puntos: entero('puntos'),
      viajesMesAnterior: entero('viajesMesAnterior'),
    );
  }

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
String nombreDelMes(String mes) {
  const nombres = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'setiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  final numero = int.tryParse(mes.split('-').last) ?? 0;
  return numero >= 1 && numero <= 12 ? nombres[numero - 1] : mes;
}

/// El mes anterior a "2026-01" es "2025-12".
String mesAnterior(String mes) {
  final partes = mes.split('-');
  final anio = int.tryParse(partes.first) ?? 0;
  final numero = int.tryParse(partes.last) ?? 1;
  return numero == 1
      ? '${anio - 1}-12'
      : '$anio-${(numero - 1).toString().padLeft(2, '0')}';
}

/// "1 h 20 min", "45 min".
String textoDuracion(int minutos) {
  final horas = minutos ~/ 60;
  final resto = minutos % 60;
  if (horas == 0) return '$resto min';
  return resto == 0 ? '$horas h' : '$horas h $resto min';
}

/// Texto para compartir el resumen del mes. No lleva el destino favorito:
/// podría decir dónde vive o estudia.
String textoParaCompartir(MiMes m) {
  final viajes = m.viajes == 1 ? '1 viaje' : '${m.viajes} viajes';
  final partes = [
    'Mi ${nombreDelMes(m.mes)} en PiuraGo: $viajes y '
        '${textoDuracion(m.minutosABordo)} en combi.',
    if (m.lineaFavorita != null) 'Mi línea: ${m.lineaFavorita}.',
    if (m.puntos > 0)
      'Sumé ${m.puntos} puntos ayudando a otros pasajeros a saber cuándo '
          'llega su bus.',
  ];
  return partes.join(' ');
}
