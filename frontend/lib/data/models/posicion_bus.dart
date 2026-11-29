import 'package:latlong2/latlong.dart';

/// Posición anónima de un bus informada por un pasajero que comparte su GPS
/// (`GET /api/rutas/{id}/posiciones`). No trae ningún identificador de
/// usuario: solo dónde y cuándo.
class PosicionBus {
  const PosicionBus({
    required this.latitud,
    required this.longitud,
    required this.fechaHora,
  });

  /// La hora llega sin zona: el backend corre en hora de Lima, como el
  /// teléfono en Piura.
  factory PosicionBus.fromJson(Map<String, dynamic> json) => PosicionBus(
    latitud: (json['latitud'] as num).toDouble(),
    longitud: (json['longitud'] as num).toDouble(),
    fechaHora: DateTime.parse(json['fechaHora'] as String),
  );

  final double latitud;
  final double longitud;
  final DateTime fechaHora;

  LatLng get punto => LatLng(latitud, longitud);

  /// Segundos desde el reporte hasta [ahora] (0 si el reloj del teléfono va
  /// atrasado).
  int edadSegundos(DateTime ahora) {
    final s = ahora.difference(fechaHora).inSeconds;
    return s < 0 ? 0 : s;
  }
}

/// Buses en vivo de una línea en la ventana de los últimos minutos.
class PosicionesRuta {
  const PosicionesRuta({
    required this.idRuta,
    required this.posiciones,
    this.ventanaMinutos,
    this.colaboradoresActivos = 0,
    this.confianza,
  });

  factory PosicionesRuta.fromJson(Map<String, dynamic> json) => PosicionesRuta(
    idRuta: (json['idRuta'] as num).toInt(),
    ventanaMinutos: (json['ventanaMinutos'] as num?)?.toInt(),
    colaboradoresActivos: (json['colaboradoresActivos'] as num?)?.toInt() ?? 0,
    confianza: json['confianza'] as String?,
    posiciones: [
      for (final p in json['posiciones'] as List<dynamic>? ?? const [])
        PosicionBus.fromJson(p as Map<String, dynamic>),
    ],
  );

  final int idRuta;
  final int? ventanaMinutos;

  /// Pasajeros distintos que compartieron su GPS en la ventana.
  final int colaboradoresActivos;

  /// BAJA (un solo colaborador) o ALTA (dos o más).
  final String? confianza;
  final List<PosicionBus> posiciones;
}
