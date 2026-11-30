/// "Mi aporte": puntos e insignias personales del registrado (sin ranking).
class Aporte {
  const Aporte({
    required this.puntos,
    required this.viajes,
    required this.viajesCompartidos,
    required this.insignias,
  });

  factory Aporte.fromJson(Map<String, dynamic> json) =>
      throw UnimplementedError();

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

  final String codigo;
  final String nombre;
  final String descripcion;
  final bool obtenida;
  final int progreso;
  final int meta;
}
