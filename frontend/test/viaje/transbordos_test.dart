import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/models/paradero.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/data/rutas_repository.dart';
import 'package:piurago/features/viaje/busqueda_viaje.dart';
import 'package:piurago/features/viaje/opcion_viaje_card.dart';
import 'package:piurago/features/viaje/planificador_viaje.dart';

import 'repositorio_prueba.dart';

ResultadoBusqueda buscar(
  List<Ruta> rutas,
  Map<int, List<Paradero>> paraderos, {
  required LatLng desde,
  required LatLng hasta,
  Map<int, List<LatLng>> trazados = const {},
}) => buscarOpciones(
  origen: desde,
  destino: hasta,
  rutas: rutas,
  paraderos: paraderos,
  trazados: trazados,
);

// Red sintética: la línea A baja por la longitud -80.63 desde el origen
// hasta -5.2100; la B sale a 55 m de ahí y va al este hasta el destino.
const origenRed = LatLng(-5.2000, -80.63);
const destinoRed = LatLng(-5.2100, -80.6000);
const lineaA = Ruta(
  idRuta: 1,
  codigo: 'A-01',
  nombre: 'Línea A',
  frecuenciaMinutos: 4,
  pasaje: 1.5,
);
const lineaB = Ruta(
  idRuta: 2,
  codigo: 'B-02',
  nombre: 'Línea B',
  frecuenciaMinutos: 10,
  pasaje: 1.0,
);
final paraderosRed = <int, List<Paradero>>{
  1: [
    paraderoPrueba(1, 'Inicio A', -5.2000),
    paraderoPrueba(2, 'Medio A', -5.2050),
    paraderoPrueba(3, 'Fin A', -5.2100),
  ],
  2: [
    paraderoPrueba(11, 'Inicio B', -5.2100, -80.6295),
    paraderoPrueba(12, 'Medio B', -5.2100, -80.6150),
    paraderoPrueba(13, 'Fin B', -5.2100, -80.6000),
  ],
};

void main() {
  group('factor de caminata', () {
    test('la caminata se mide por las calles: línea recta x 1.3', () {
      expect(factorCaminata, 1.3);
      final o = buscar(
        [const Ruta(idRuta: 1, nombre: 'L')],
        {
          1: [paraderoPrueba(1, 'N', -5.2010), paraderoPrueba(2, 'S', -5.2190)],
        },
        desde: const LatLng(-5.2000, -80.63),
        hasta: const LatLng(-5.2200, -80.63),
      ).opciones.single;
      // 111 m en línea recta = 145 m por las calles: 2 min a pie.
      expect(o.metrosSubida, closeTo(111.2 * 1.3, 1));
      expect(o.minutosSubida, 2);
    });

    test('se compara con la caminata máxima ya multiplicada', () {
      // 500 m en línea recta son 650 m por las calles: más que 600.
      final resultado = buscar(
        [const Ruta(idRuta: 1, nombre: 'L')],
        {
          1: [paraderoPrueba(1, 'N', -5.2045), paraderoPrueba(2, 'S', -5.2200)],
        },
        desde: const LatLng(-5.2000, -80.63),
        hasta: const LatLng(-5.2200, -80.63),
      );
      expect(resultado.caminataLarga, isTrue);
      expect(resultado.opciones.single.caminataLarga, isTrue);
    });
  });

  group('mejor par de paraderos', () {
    test('elige el par que minimiza caminata más bus, no el más cercano', () {
      // P1 está a 111 m pero hacia atrás; P2 a 167 m y en el sentido del
      // viaje: 3 + 9 min contra 2 + 11 min.
      final o = buscar(
        [const Ruta(idRuta: 1, nombre: 'L')],
        {
          1: [
            paraderoPrueba(1, 'P1', -5.1990),
            paraderoPrueba(2, 'P2', -5.2015),
            paraderoPrueba(3, 'P3', -5.2200),
          ],
        },
        desde: const LatLng(-5.2000, -80.63),
        hasta: const LatLng(-5.2200, -80.63),
      ).opciones.single;
      expect(o.sube.nombre, 'P2');
      expect(o.baja.nombre, 'P3');
      expect(o.minutosSubida + o.minutosEnBus + o.minutosBajada, 12);
    });

    test('con trazado oficial el sentido sale del trazado', () {
      // El orden de los paraderos está al revés que el recorrido oficial,
      // que va de norte a sur.
      const linea = Ruta(
        idRuta: 1,
        nombre: 'L',
        puntoInicio: 'Terminal Norte',
        puntoFinal: 'Terminal Sur',
      );
      final paraderos = {
        1: [
          paraderoPrueba(1, 'Sur', -5.2190),
          paraderoPrueba(2, 'Norte', -5.2010),
        ],
      };
      const trazado = [LatLng(-5.2010, -80.63), LatLng(-5.2190, -80.63)];

      final o = buscar(
        [linea],
        paraderos,
        desde: const LatLng(-5.2010, -80.63),
        hasta: const LatLng(-5.2190, -80.63),
        trazados: const {1: trazado},
      ).opciones.single;
      expect(o.haciaDonde, 'Terminal Sur');
    });
  });

  group('transbordos', () {
    test(
      'sin opciones directas encuentra A y luego B en una red sintética',
      () {
        final resultado = buscar(
          [lineaA, lineaB],
          paraderosRed,
          desde: origenRed,
          hasta: destinoRed,
        );
        final o = resultado.opciones.single;
        expect(o.esTransbordo, isTrue);
        expect(o.ruta.codigo, 'A-01');
        expect(o.baja.nombre, 'Fin A');
        final b = o.segundoTramo!;
        expect(b.ruta.codigo, 'B-02');
        expect(b.sube.nombre, 'Inicio B');
        expect(b.baja.nombre, 'Fin B');
        expect(o.bajaFinal.nombre, 'Fin B');
        expect(o.tramos.map((t) => t.ruta.idRuta), [1, 2]);
        // 55 m en línea recta entre Fin A e Inicio B, por las calles 72 m.
        expect(o.metrosTransbordo, closeTo(55.4 * 1.3, 1));
        expect(o.minutosTransbordo, 1);
        // La espera de la segunda es la mitad de su frecuencia.
        expect(o.minutosEsperaSegundo, 5);
        expect(o.pasaje, 2.5);
        // 0 + 2 de espera + 5 en A + 1 a pie + 5 de espera + 15 en B + 0.
        expect(o.minutosTotales, 28);
        expect(o.minutosParaOrdenar, 28 + penalizacionTransbordoMinutos);
        expect(penalizacionTransbordoMinutos, 5);
      },
    );

    test('con tres directas no busca transbordos', () {
      Ruta directa(int id) =>
          Ruta(idRuta: id, nombre: 'D$id', frecuenciaMinutos: 60);
      final paraderos = {
        ...paraderosRed,
        for (final id in [7, 8, 9])
          id: [
            paraderoPrueba(id * 10, 'Origen $id', -5.2000),
            paraderoPrueba(id * 10 + 1, 'Destino $id', -5.2100, -80.6000),
          ],
      };
      final resultado = buscar(
        [lineaA, lineaB, directa(7), directa(8), directa(9)],
        paraderos,
        desde: origenRed,
        hasta: destinoRed,
      );
      expect(resultado.opciones, hasLength(3));
      expect(resultado.opciones.any((o) => o.esTransbordo), isFalse);
    });

    Map<int, List<Paradero>> conDirecta() => {
      ...paraderosRed,
      3: [
        paraderoPrueba(31, 'Origen D', -5.2000),
        paraderoPrueba(32, 'Destino D', -5.2100, -80.6000),
      ],
    };

    test('no se ofrece primero si la directa es mejor', () {
      final resultado = buscar(
        [
          lineaA,
          lineaB,
          const Ruta(idRuta: 3, nombre: 'D', frecuenciaMinutos: 20),
        ],
        conDirecta(),
        desde: origenRed,
        hasta: destinoRed,
      );
      // Directa: 10 de espera + 16 en bus = 26; con transbordo, 28.
      expect(resultado.opciones.first.esTransbordo, isFalse);
      expect(resultado.opciones.first.minutosTotales, 26);
    });

    test('un transbordo solo gana si es al menos 10 min más rápido', () {
      expect(ventajaMinimaTransbordoMinutos, 10);
      // Directa cada 30 min: 15 + 16 = 31, solo 3 más que el transbordo.
      final casi = buscar(
        [
          lineaA,
          lineaB,
          const Ruta(idRuta: 3, nombre: 'D', frecuenciaMinutos: 30),
        ],
        conDirecta(),
        desde: origenRed,
        hasta: destinoRed,
      );
      expect(casi.opciones.first.esTransbordo, isFalse);

      // Directa cada 60 min: 30 + 16 = 46, 18 más que el transbordo.
      final lenta = buscar(
        [
          lineaA,
          lineaB,
          const Ruta(idRuta: 3, nombre: 'D', frecuenciaMinutos: 60),
        ],
        conDirecta(),
        desde: origenRed,
        hasta: destinoRed,
      );
      expect(lenta.opciones.first.esTransbordo, isTrue);
      expect(lenta.opciones[1].ruta.nombre, 'D');
    });

    test('24 líneas se buscan en menos de 150 ms', () {
      // Cuadrícula: 12 líneas norte-sur y 12 este-oeste de 40 paraderos;
      // ninguna lleva directo del origen al destino.
      final rutas = <Ruta>[];
      final paraderos = <int, List<Paradero>>{};
      var id = 1;
      for (var i = 0; i < 12; i++) {
        final vertical = i + 1;
        rutas.add(Ruta(idRuta: vertical, nombre: 'V$i', frecuenciaMinutos: 8));
        paraderos[vertical] = [
          for (var k = 0; k < 40; k++)
            paraderoPrueba(
              id++,
              'V$i-$k',
              -5.15 - k * 0.0025,
              -80.66 + i * 0.006,
            ),
        ];
        final horizontal = 100 + i;
        rutas.add(
          Ruta(idRuta: horizontal, nombre: 'H$i', frecuenciaMinutos: 8),
        );
        paraderos[horizontal] = [
          for (var k = 0; k < 40; k++)
            paraderoPrueba(
              id++,
              'H$i-$k',
              -5.15 - i * 0.008,
              -80.66 + k * 0.0018,
            ),
        ];
      }
      ResultadoBusqueda una() => buscar(
        rutas,
        paraderos,
        desde: const LatLng(-5.15, -80.66),
        hasta: const LatLng(-5.238, -80.5898),
      );
      una(); // calienta el JIT
      final reloj = Stopwatch()..start();
      final resultado = una();
      reloj.stop();

      expect(resultado.opciones, isNotEmpty);
      expect(resultado.opciones.first.esTransbordo, isTrue);
      expect(reloj.elapsedMilliseconds, lessThan(150));
    });
  });

  group('caminata larga', () {
    test('relaja la caminata a 1200 m y lo marca', () {
      expect(caminataLargaMaximaMetros, 1200);
      // El último paradero queda a 690 m en línea recta del destino:
      // 897 m por las calles.
      final resultado = buscar(
        [const Ruta(idRuta: 1, codigo: 'RD-10', nombre: 'L')],
        {
          1: [paraderoPrueba(1, 'N', -5.2000), paraderoPrueba(2, 'S', -5.2138)],
        },
        desde: const LatLng(-5.2000, -80.63),
        hasta: const LatLng(-5.2200, -80.63),
      );
      expect(resultado.caminataLarga, isTrue);
      final o = resultado.opciones.single;
      expect(o.caminataLarga, isTrue);
      expect(
        textoCaminataLarga(o),
        'La línea RD-10 te deja a 900 m de tu destino (≈ 12 min a pie)',
      );
    });

    test('sin líneas ni a 1200 m no hay opciones ni caminata larga', () {
      final resultado = buscar(
        [const Ruta(idRuta: 1, nombre: 'L')],
        {
          1: [paraderoPrueba(1, 'N', -5.1000), paraderoPrueba(2, 'S', -5.1100)],
        },
        desde: const LatLng(-5.2000, -80.63),
        hasta: const LatLng(-5.2200, -80.63),
      );
      expect(resultado.opciones, isEmpty);
      expect(resultado.caminataLarga, isFalse);
      expect(textoSinResultados, contains('Mueve el pin'));
      expect(textoSinResultados, contains('prueba otro destino'));
    });
  });

  group('guía con transbordo', () {
    test(
      'baja, camina, sube a la B y reporta el GPS con la línea en curso',
      () async {
        var ahora = DateTime(2026, 11, 30, 8);
        final repo = RepositorioRed();
        final p = PlanificadorViaje(repo, reloj: () => ahora);
        await p.cargar();
        Lugar lugar(String nombre) =>
            p.catalogo.firstWhere((l) => l.nombre == nombre);
        p
          ..fijarDestino(lugar('Fin B'))
          ..fijarOrigen(lugar('Inicio A'));
        expect(p.elegida!.esTransbordo, isTrue);
        p.activarCompartir(true);

        p.iniciarViaje();
        expect(p.totalPasos, 7);
        expect((p.paso, p.numeroPaso), (PasoViaje.caminarAlParadero, 1));
        p.avanzarPaso();
        expect((p.paso, p.numeroPaso), (PasoViaje.esperarBus, 2));
        expect(p.tramoEnCurso!.ruta.idRuta, 1);
        p.avanzarPaso();
        expect((p.paso, p.numeroPaso), (PasoViaje.aBordo, 3));
        p.usarUbicacionActual(const LatLng(-5.2050, -80.63));
        await Future<void>.delayed(Duration.zero);

        p.avanzarPaso();
        expect((p.paso, p.numeroPaso), (PasoViaje.caminarAlTransbordo, 4));
        p.avanzarPaso();
        expect((p.paso, p.numeroPaso), (PasoViaje.esperarBus, 5));
        expect(p.tramoEnCurso!.ruta.idRuta, 2);
        p.avanzarPaso();
        expect((p.paso, p.numeroPaso), (PasoViaje.aBordo, 6));
        ahora = ahora.add(const Duration(minutes: 3));
        p.usarUbicacionActual(const LatLng(-5.2100, -80.6150));
        await Future<void>.delayed(Duration.zero);

        p.avanzarPaso();
        expect((p.paso, p.numeroPaso), (PasoViaje.caminarAlDestino, 7));
        p.avanzarPaso();
        expect(p.paso, PasoViaje.llegaste);

        // Con A a bordo; al subir a la B se reporta enseguida con la última
        // posición y luego en el camino: siempre con la línea en curso.
        expect([for (final r in repo.reportes) r.idRuta], [1, 2, 2]);
      },
    );

    test('un viaje directo sigue teniendo 4 pasos', () async {
      final p = PlanificadorViaje(RepositorioPrueba());
      await p.cargar();
      Lugar lugar(String nombre) =>
          p.catalogo.firstWhere((l) => l.nombre == nombre);
      p
        ..fijarDestino(lugar('Hospital Sur'))
        ..fijarOrigen(lugar('Mercado Central'))
        ..iniciarViaje();
      expect(p.totalPasos, 4);
      p
        ..avanzarPaso()
        ..avanzarPaso()
        ..avanzarPaso();
      expect((p.paso, p.numeroPaso), (PasoViaje.caminarAlDestino, 4));
    });
  });
}

/// Repositorio con la red sintética A + B que además recibe el GPS.
class RepositorioRed implements RutasRepository, FuenteReportesGps {
  final reportes = <({int idRuta, double lat, double lng})>[];

  @override
  Future<List<Ruta>> listar() async => const [lineaA, lineaB];

  @override
  Future<List<Paradero>> paraderos(int idRuta) async => paraderosRed[idRuta]!;

  @override
  Future<List<LatLng>> trazado(int idRuta) async => const [];

  @override
  bool get esDemostracion => false; // simula al backend: envía los reportes GPS

  @override
  Future<ResultadoReporteGps> reportarGps({
    required int idRuta,
    required double latitud,
    required double longitud,
  }) async {
    reportes.add((idRuta: idRuta, lat: latitud, lng: longitud));
    return const ResultadoReporteGps.enviado();
  }
}
