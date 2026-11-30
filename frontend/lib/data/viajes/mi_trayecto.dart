import 'package:latlong2/latlong.dart';

import '../models/lugar.dart';

/// "Mi trayecto": el viaje que el registrado suele hacer a esta hora, con la
/// línea que conviene y a qué hora salir (lo calcula el backend).
class MiTrayecto {
  const MiTrayecto({
    required this.partida,
    required this.llegada,
    required this.viajes,
    required this.horaHabitual,
    required this.salidaSugerida,
    required this.idRutaRecomendada,
    required this.consejo,
  });

  factory MiTrayecto.fromJson(Map<String, dynamic> json) => MiTrayecto(
    partida: Lugar(
      json['partidaNombre'] as String? ?? 'Partida',
      _pos(json['partidaLatitud'], json['partidaLongitud']),
    ),
    llegada: Lugar(
      json['llegadaNombre'] as String? ?? 'Llegada',
      _pos(json['llegadaLatitud'], json['llegadaLongitud']),
    ),
    viajes: (json['viajes'] as num?)?.toInt() ?? 0,
    horaHabitual: json['horaHabitual'] as String? ?? '',
    salidaSugerida: json['salidaSugerida'] as String? ?? '',
    idRutaRecomendada: (json['idRutaRecomendada'] as num?)?.toInt(),
    consejo: json['consejo'] as String? ?? '',
  );

  final Lugar partida;
  final Lugar llegada;
  final int viajes;

  /// "07:15" tal como llega del backend (hora de Lima).
  final String horaHabitual;
  final String salidaSugerida;
  final int? idRutaRecomendada;

  /// "A esta hora la RD-10 suele ir lenta. Sal a las 7:10 y toma la I-18…".
  final String consejo;

  static LatLng _pos(Object? lat, Object? lon) =>
      LatLng((lat as num).toDouble(), (lon as num).toDouble());
}
