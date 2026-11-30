import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/models/paradero.dart';
import 'package:piurago/data/models/resumen_congestion.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/data/models/velocidades_congestion.dart';
import 'package:piurago/features/viaje/busqueda_viaje.dart';
import 'package:piurago/features/viaje/opcion_viaje_card.dart';

import 'repositorio_prueba.dart';

const origen = LatLng(-5.2010, -80.63);
const destino = LatLng(-5.2190, -80.63);

/// Norte (-5.2010) y Sur (-5.2190): 2001 m en línea recta x 1.3 = 2602 m.
List<Paradero> dosParaderos(int primero) => [
  paraderoPrueba(primero, 'Norte', -5.2010),
  paraderoPrueba(primero + 1, 'Sur', -5.2190),
];

VelocidadLinea linea(
  int idRuta,
  double kmh, {
  String? codigo,
  NivelCongestion nivel = NivelCongestion.media,
  List<VelocidadTramo> tramos = const [],
}) => VelocidadLinea(
  idRuta: idRuta,
  codigoRuta: codigo,
  velocidadKmh: kmh,
  nivel: nivel,
  muestras: 1 + tramos.length,
  tramos: tramos,
);

VelocidadTramo tramo(int desde, int? hasta, double kmh, {String? nombre}) =>
    VelocidadTramo(
      idParaderoDesde: desde,
      idParaderoHasta: hasta,
      desde: nombre ?? 'P$desde',
      hasta: hasta == null ? null : 'P$hasta',
      velocidadKmh: kmh,
      nivel: kmh < 10
          ? NivelCongestion.alta
          : kmh < 18
          ? NivelCongestion.media
          : NivelCongestion.baja,
    );

OpcionViaje unica(
  Ruta ruta,
  List<Paradero> paraderos,
  VelocidadesCongestion? velocidades,
) => buscarOpciones(
  origen: origen,
  destino: destino,
  rutas: [ruta],
  paraderos: {ruta.idRuta: paraderos},
  velocidades: velocidades,
).opciones.single;

VelocidadesCongestion conLineas(List<VelocidadLinea> lineas) =>
    VelocidadesCongestion(
      franjaHoraria: 'TARDE_PICO',
      diaSemana: 'VIE',
      lineas: lineas,
    );

void main() {
  test('los límites de velocidad del bus son 5 y 40 km/h; sin datos, 18', () {
    expect(velocidadBusMinimaKmh, 5);
    expect(velocidadBusMaximaKmh, 40);
    expect(velocidadBusPorDefectoKmh, 18);
  });

  group('tiempo en bus con la congestión de la franja', () {
    test('sin datos usa 18 km/h y la opción queda como estimada', () {
      final o = unica(Ruta(idRuta: 1, nombre: 'L'), dosParaderos(1), null);
      expect(o.velocidadKmh, isNull);
      expect(o.tiempoEnBusEstimado, isTrue);
      expect(o.minutosEnBus, 9);
      expect(o.minutosDemoraPorTrafico, 0);
      expect(textoEnBus(o), 'En bus ~9 min (estimado)');
      expect(textoTrafico(o), isNull);
    });

    test('usa la velocidad de la línea: a 10 km/h son 16 min (+7)', () {
      final o = unica(
        Ruta(idRuta: 1, nombre: 'L'),
        dosParaderos(1),
        conLineas([linea(1, 10)]),
      );
      expect(o.velocidadKmh, 10);
      expect(o.tiempoEnBusEstimado, isFalse);
      // 2602 m a 166.7 m/min = 15.6 min.
      expect(o.minutosEnBus, 16);
      expect(o.minutosDemoraPorTrafico, 7);
      expect(textoEnBus(o), 'En bus ~16 min');
      expect(textoTrafico(o), 'Tránsito lento ahora · +7 min');
    });

    test('limita la velocidad entre 5 y 40 km/h', () {
      final lenta = unica(
        Ruta(idRuta: 1, nombre: 'L'),
        dosParaderos(1),
        conLineas([linea(1, 2)]),
      );
      final rapida = unica(
        Ruta(idRuta: 1, nombre: 'L'),
        dosParaderos(1),
        conLineas([linea(1, 70, nivel: NivelCongestion.baja)]),
      );
      expect(lenta.velocidadKmh, 5);
      expect(lenta.minutosEnBus, 32); // 2602 m a 83.3 m/min
      expect(rapida.velocidadKmh, 40);
      expect(rapida.minutosEnBus, 4); // 2602 m a 666.7 m/min
      expect(textoTrafico(rapida), isNull);
    });

    test('con tramos medidos en el recorrido del viaje usa esos tramos', () {
      final paraderos = [
        paraderoPrueba(1, 'Norte', -5.2010),
        paraderoPrueba(2, 'Centro', -5.2100),
        paraderoPrueba(3, 'Sur', -5.2190),
      ];
      final o = unica(
        Ruta(idRuta: 1, nombre: 'L'),
        paraderos,
        conLineas([
          linea(
            1,
            25,
            tramos: [
              tramo(1, 2, 6, nombre: 'Norte'),
              tramo(2, 3, 30),
            ],
          ),
        ]),
      );
      // Dos tramos iguales a 6 y 30 km/h: 10 km/h de promedio (armónico).
      expect(o.velocidadKmh, closeTo(10, 0.01));
      expect(o.minutosEnBus, 16);
      expect(o.tramoMasLento, 'Norte');
      expect(textoTramoLento(o), 'Más lento: saliendo de Norte');
    });

    test('ignora los tramos fuera del recorrido del pasajero', () {
      final paraderos = [
        paraderoPrueba(1, 'Norte', -5.2010),
        paraderoPrueba(2, 'Sur', -5.2190),
        paraderoPrueba(3, 'Más al sur', -5.2400),
      ];
      final o = unica(
        Ruta(idRuta: 1, nombre: 'L'),
        paraderos,
        conLineas([
          linea(1, 20, nivel: NivelCongestion.baja, tramos: [tramo(2, 3, 5)]),
        ]),
      );
      expect(o.velocidadKmh, 20);
      expect(o.tramoMasLento, isNull);
      expect(textoTramoLento(o), isNull);
    });

    test('reconoce la línea por su código aunque el id sea otro', () {
      final o = unica(
        Ruta(idRuta: 1, codigo: 'RD-10', nombre: 'L'),
        dosParaderos(1),
        conLineas([linea(99, 10, codigo: 'RD-10')]),
      );
      expect(o.velocidadKmh, 10);
    });

    test('la espera en vivo y la ETA se conservan al cambiar la ETA', () {
      final o = unica(
        Ruta(idRuta: 1, nombre: 'L'),
        dosParaderos(1),
        conLineas([linea(1, 10)]),
      ).conEta(null);
      expect(o.velocidadKmh, 10);
      expect(o.minutosEnBus, 16);
    });
  });

  group('compararOpciones con los tiempos nuevos', () {
    test('gana la línea con menos tráfico y se dice por qué', () {
      final resultado = buscarOpciones(
        origen: origen,
        destino: destino,
        rutas: [
          // Sin tráfico ganaría: pasa cada 4 min (2 de espera).
          Ruta(idRuta: 1, nombre: 'Atascada', frecuenciaMinutos: 4),
          Ruta(idRuta: 2, nombre: 'Fluida', frecuenciaMinutos: 10),
        ],
        paraderos: {1: dosParaderos(1), 2: dosParaderos(11)},
        velocidades: conLineas([
          linea(1, 8, nivel: NivelCongestion.alta),
          linea(2, 25, nivel: NivelCongestion.baja),
        ]),
      );

      final [primera, segunda] = resultado.opciones;
      expect(primera.ruta.nombre, 'Fluida');
      // 0 + 5 de espera + 7 en bus (2602 m a 416.7 m/min) + 0.
      expect(primera.minutosTotales, 12);
      expect(segunda.minutosTotales, 22); // 2 + 20 en bus
      expect(primera.masRapidaPorMenosTrafico, isTrue);
      expect(textoMasRapida(primera), 'Más rápida por menos tráfico');
      expect(segunda.masRapidaPorMenosTrafico, isFalse);
      expect(textoMasRapida(segunda), isNull);
      expect(textoTrafico(segunda), 'Tránsito lento ahora · +11 min');
    });

    test('si la misma línea gana con y sin tráfico no se marca', () {
      final resultado = buscarOpciones(
        origen: origen,
        destino: destino,
        rutas: [
          Ruta(idRuta: 1, nombre: 'Frecuente', frecuenciaMinutos: 4),
          Ruta(idRuta: 2, nombre: 'Lenta', frecuenciaMinutos: 20),
        ],
        paraderos: {1: dosParaderos(1), 2: dosParaderos(11)},
        velocidades: conLineas([linea(1, 18), linea(2, 9)]),
      );
      expect(resultado.opciones.first.ruta.nombre, 'Frecuente');
      expect(resultado.opciones.first.masRapidaPorMenosTrafico, isFalse);
    });
  });

  test('VelocidadesCongestion.fromJson lee lo que devuelve el backend', () {
    final v = VelocidadesCongestion.fromJson({
      'franjaHoraria': 'TARDE_PICO',
      'diaSemana': 'VIE',
      'lineas': [
        {
          'idRuta': 1,
          'codigoRuta': 'RD-10',
          'velocidadKmh': 14.5,
          'nivel': 'MEDIA',
          'demoraMinPorKm': 1.74,
          'muestras': 2,
          'tramos': [
            {
              'idParaderoDesde': 11,
              'idParaderoHasta': null,
              'desde': 'Grau',
              'hasta': null,
              'velocidadKmh': 8,
              'nivel': 'ALTA',
              'demoraMinPorKm': 5.1,
            },
          ],
        },
      ],
    });
    expect(v.franjaHoraria, 'TARDE_PICO');
    expect(v.diaSemana, 'VIE');
    final l = v.lineas.single;
    expect(l.idRuta, 1);
    expect(l.codigoRuta, 'RD-10');
    expect(l.velocidadKmh, 14.5);
    expect(l.nivel, NivelCongestion.media);
    expect(l.muestras, 2);
    expect(l.tramos.single.idParaderoDesde, 11);
    expect(l.tramos.single.idParaderoHasta, isNull);
    expect(l.tramos.single.velocidadKmh, 8.0);
    expect(l.tramos.single.nivel, NivelCongestion.alta);
  });
}
