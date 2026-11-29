import 'resumen_congestion.dart';
import 'ruta.dart';

/// Velocidad histórica de las combis de todas las líneas en una franja y un
/// día (`GET /api/historico-congestion/velocidades`). El planificador la pide
/// una vez y con ella estima cuánto dura el tramo en bus.
class VelocidadesCongestion {
  const VelocidadesCongestion({
    required this.franjaHoraria,
    required this.diaSemana,
    required this.lineas,
  });

  factory VelocidadesCongestion.fromJson(Map<String, dynamic> json) =>
      VelocidadesCongestion(
        franjaHoraria: json['franjaHoraria'] as String? ?? '',
        diaSemana: json['diaSemana'] as String? ?? '',
        lineas: [
          for (final l in json['lineas'] as List<dynamic>? ?? const [])
            VelocidadLinea.fromJson(l as Map<String, dynamic>),
        ],
      );

  final String franjaHoraria;
  final String diaSemana;
  final List<VelocidadLinea> lineas;

  /// Datos de [ruta]: se busca por código (RD-10, I-18...), porque el id
  /// del backend puede no ser el de los datos locales; sin código, por id.
  VelocidadLinea? deRuta(Ruta ruta) {
    final codigo = ruta.codigo;
    for (final l in lineas) {
      if (codigo != null && l.codigoRuta != null) {
        if (l.codigoRuta == codigo) return l;
      } else if (l.idRuta == ruta.idRuta) {
        return l;
      }
    }
    return null;
  }
}

/// Una línea: su velocidad promedio y la de cada tramo con datos.
class VelocidadLinea {
  const VelocidadLinea({
    required this.idRuta,
    required this.velocidadKmh,
    this.codigoRuta,
    this.nivel,
    this.demoraMinPorKm,
    this.muestras = 0,
    this.tramos = const [],
  });

  factory VelocidadLinea.fromJson(Map<String, dynamic> json) => VelocidadLinea(
    idRuta: (json['idRuta'] as num).toInt(),
    codigoRuta: json['codigoRuta'] as String?,
    velocidadKmh: (json['velocidadKmh'] as num).toDouble(),
    nivel: NivelCongestion.desde(json['nivel']),
    demoraMinPorKm: (json['demoraMinPorKm'] as num?)?.toDouble(),
    muestras: (json['muestras'] as num?)?.toInt() ?? 0,
    tramos: [
      for (final t in json['tramos'] as List<dynamic>? ?? const [])
        VelocidadTramo.fromJson(t as Map<String, dynamic>),
    ],
  );

  final int idRuta;
  final String? codigoRuta;
  final double velocidadKmh;
  final NivelCongestion? nivel;
  final double? demoraMinPorKm;

  /// Registros del histórico que describen la línea en la franja (la línea
  /// completa más cada tramo con datos).
  final int muestras;
  final List<VelocidadTramo> tramos;
}

/// Tramo entre dos paraderos seguidos ([idParaderoHasta] es null en el
/// último).
class VelocidadTramo {
  const VelocidadTramo({
    required this.idParaderoDesde,
    required this.velocidadKmh,
    this.idParaderoHasta,
    this.desde,
    this.hasta,
    this.nivel,
  });

  factory VelocidadTramo.fromJson(Map<String, dynamic> json) => VelocidadTramo(
    idParaderoDesde: (json['idParaderoDesde'] as num).toInt(),
    idParaderoHasta: (json['idParaderoHasta'] as num?)?.toInt(),
    desde: json['desde'] as String?,
    hasta: json['hasta'] as String?,
    velocidadKmh: (json['velocidadKmh'] as num).toDouble(),
    nivel: NivelCongestion.desde(json['nivel']),
  );

  final int idParaderoDesde;
  final int? idParaderoHasta;
  final String? desde;
  final String? hasta;
  final double velocidadKmh;
  final NivelCongestion? nivel;
}
