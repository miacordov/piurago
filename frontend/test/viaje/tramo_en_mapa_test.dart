import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/features/map/ruta_map.dart';
import 'package:piurago/features/viaje/busqueda_viaje.dart';
import 'package:piurago/features/viaje/mapa_viaje.dart';
import 'package:piurago/features/viaje/planificador_viaje.dart';

import 'repositorio_prueba.dart';

/// Línea recta de norte a sur por la longitud -80.63, un punto cada ~111 m.
final recta = [
  for (var i = 0; i <= 30; i++) LatLng(-5.1950 - i * 0.001, -80.63),
];

/// Repositorio de prueba con el recorrido de la línea A (Mercado Central
/// -5.2010 → Hospital Sur -5.2190) más largo que el viaje.
class RepositorioConTrazado extends RepositorioPrueba {
  @override
  Future<List<LatLng>> trazado(int idRuta) async =>
      idRuta == 1 ? recta : const <LatLng>[];
}

void main() {
  group('tramo del recorrido entre la subida y la bajada', () {
    test('empieza donde se sube, termina donde se baja y no sigue', () {
      const sube = LatLng(-5.2010, -80.63);
      const baja = LatLng(-5.2190, -80.63);
      final tramo = tramoDelTrazado(recta, sube, baja);

      expect(tramo.first, sube);
      expect(tramo.last, baja);
      for (final p in tramo) {
        expect(p.latitude, inInclusiveRange(-5.2190, -5.2010));
      }
    });

    test('en sentido contrario recorre el trazado al revés', () {
      const sube = LatLng(-5.2190, -80.63);
      const baja = LatLng(-5.2010, -80.63);
      final tramo = tramoDelTrazado(recta, sube, baja);

      expect(tramo.first, sube);
      expect(tramo.last, baja);
      final latitudes = tramo.map((p) => p.latitude).toList();
      expect(latitudes, orderedEquals([...latitudes]..sort()));
    });

    test('en un circuito de ida y vuelta pasa por el terminal', () {
      // Cuadrado de ~1,5 km de lado que vuelve al inicio (6 km).
      const n = -5.20, s = -5.2135, o = -80.63, e = -80.6165;
      final circuito = <LatLng>[
        for (var i = 0; i <= 10; i++) LatLng(n, o + (e - o) * i / 10),
        for (var i = 1; i <= 10; i++) LatLng(n + (s - n) * i / 10, e),
        for (var i = 1; i <= 10; i++) LatLng(s, e + (o - e) * i / 10),
        for (var i = 1; i <= 10; i++) LatLng(s + (n - s) * i / 10, o),
      ];
      // Se sube en el lado oeste (vuelta) y se baja en el norte (ida).
      const sube = LatLng(-5.2068, o);
      const baja = LatLng(n, -80.6232);
      final tramo = tramoDelTrazado(circuito, sube, baja);

      expect(tramo.first, sube);
      expect(tramo.last, baja);
      expect(tramo.any((p) => distanciaMetros(p, circuito.first) < 1), isTrue);
      // No da la vuelta por el lado este.
      expect(tramo.any((p) => p.longitude > -80.62), isFalse);
    });

    test('sin trazado no hay tramo', () {
      expect(
        tramoDelTrazado(const [], const LatLng(0, 0), const LatLng(1, 1)),
        isEmpty,
      );
    });
  });

  test('no sugiere una línea que da un rodeo enorme para llegar', () {
    // Sale hacia el este 1,26 km, baja 700 m y vuelve: ~3,2 km de bus
    // para un viaje de 700 m en línea recta.
    const origen = LatLng(-5.2000, -80.63);
    const destino = LatLng(-5.2063, -80.63);
    const este = -80.6186;
    final rodeo = [
      for (var i = 0; i <= 12; i++)
        LatLng(-5.2000, -80.63 + (este + 80.63) * i / 12),
      for (var i = 1; i <= 6; i++) LatLng(-5.2000 - 0.0063 * i / 6, este),
      for (var i = 1; i <= 12; i++)
        LatLng(-5.2063, este + (-80.63 - este) * i / 12),
    ];
    final resultado = buscarOpciones(
      origen: origen,
      destino: destino,
      rutas: const [
        Ruta(idRuta: 1, codigo: 'R-01', nombre: 'Rodeo', frecuenciaMinutos: 10),
      ],
      paraderos: {
        1: [
          paraderoPrueba(1, 'Salida', -5.2000),
          paraderoPrueba(2, 'Llegada', -5.2063),
        ],
      },
      trazados: {1: rodeo},
    );
    expect(resultado.opciones, isEmpty);
  });

  testWidgets('el mapa dibuja solo el tramo del viaje, no la línea entera', (
    tester,
  ) async {
    final p = PlanificadorViaje(RepositorioConTrazado());
    await p.cargar();
    Lugar lugar(String nombre) =>
        p.catalogo.firstWhere((l) => l.nombre == nombre);
    p
      ..fijarDestino(lugar('Hospital Sur'))
      ..fijarOrigen(lugar('Mercado Central'));
    expect(p.elegida!.ruta.idRuta, 1);

    await tester.pumpWidget(
      MaterialApp(home: MapaViaje(planificador: p, mostrarTeselas: false)),
    );
    await tester.pump();

    final mapa = tester.widget<RutaMap>(find.byType(RutaMap));
    expect(mapa.trazado, isNotEmpty);
    expect(mapa.trazado.length, lessThan(recta.length));
    for (final punto in mapa.trazado) {
      expect(punto.latitude, inInclusiveRange(-5.2190, -5.2010));
    }
    // Ni las líneas extra (caminatas, segunda línea) llevan el recorrido.
    for (final linea in mapa.lineasExtra) {
      expect(linea.points.length, lessThanOrEqualTo(2));
    }
    expect(find.byType(FlutterMap), findsOneWidget);
  });
}
