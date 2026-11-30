/// "Mi aporte": puntos e insignias personales del registrado (sin ranking).
class Aporte {
  const Aporte({
    required this.puntos,
    required this.viajes,
    required this.viajesCompartidos,
    required this.insignias,
  });

  factory Aporte.fromJson(Map<String, dynamic> json) => Aporte(
    puntos: (json['puntos'] as num?)?.toInt() ?? 0,
    viajes: (json['viajes'] as num?)?.toInt() ?? 0,
    viajesCompartidos: (json['viajesCompartidos'] as num?)?.toInt() ?? 0,
    insignias: [
      for (final i in (json['insignias'] as List? ?? const []))
        Insignia.fromJson(i as Map<String, dynamic>),
    ],
  );

  final int puntos;
  final int viajes;
  final int viajesCompartidos;
  final List<Insignia> insignias;
}

/// Una insignia con su avance: [progreso] de [meta].
class Insignia {
  const Insignia({
    required this.codigo,
    required this.nombre,
    required this.descripcion,
    required this.obtenida,
    required this.progreso,
    required this.meta,
  });

  factory Insignia.fromJson(Map<String, dynamic> json) => Insignia(
    codigo: json['codigo'] as String,
    nombre: json['nombre'] as String,
    descripcion: json['descripcion'] as String? ?? '',
    obtenida: json['obtenida'] as bool? ?? false,
    progreso: (json['progreso'] as num?)?.toInt() ?? 0,
    meta: (json['meta'] as num?)?.toInt() ?? 1,
  );

  final String codigo;
  final String nombre;
  final String descripcion;
  final bool obtenida;
  final int progreso;
  final int meta;
}
