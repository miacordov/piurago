import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/models/paradero.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/data/rutas_repository.dart';
import 'package:piurago/features/viaje/busqueda_viaje.dart';

const santaAna = LatLng(-5.18835, -80.64085);
const openPlaza = LatLng(-5.18171, -80.62217);

/// Rutas, paraderos y recorridos tal como los usa la app.
Future<(List<Ruta>, Map<int, List<Paradero>>, Map<int, List<LatLng>>)>
datosReales() async {
  const repo = FakeRutasRepository();
  final rutas = await repo.listar();
  return (
    rutas,
    {for (final r in rutas) r.idRuta: await repo.paraderos(r.idRuta)},
    {for (final r in rutas) r.idRuta: await repo.trazado(r.idRuta)},
  );
}

void main() {
  test('de Santa Ana al Open Plaza aparece la Super Star (RD-02)', () async {
    final (rutas, paraderos, trazados) = await datosReales();

    final r = buscarOpciones(
      origen: santaAna,
      destino: openPlaza,
      rutas: rutas,
      paraderos: paraderos,
      trazados: trazados,
    );

    final rd02 = r.opciones.where(
      (o) => o.ruta.codigo == 'RD-02' && o.segundoTramo == null,
    );
    expect(
      rd02,
      isNotEmpty,
      reason: r.opciones.map((o) => o.ruta.codigo).join(', '),
    );
    // Se sube donde pasa la combi, a pocos pasos, no en un paradero lejano.
    expect(rd02.first.metrosSubida, lessThan(200));
    expect(rd02.first.metrosBajada, lessThan(300));
    expect(r.caminataLarga, isFalse);
  });

  test(
    'el punto de subida es del recorrido y no se manda como paradero',
    () async {
      final (rutas, paraderos, trazados) = await datosReales();

      final o = buscarOpciones(
        origen: santaAna,
        destino: openPlaza,
        rutas: rutas,
        paraderos: paraderos,
        trazados: trazados,
      ).opciones.firstWhere((o) => o.ruta.codigo == 'RD-02');

      expect(o.sube.esPuntoDelRecorrido, isTrue);
      expect(o.sube.nombre, startsWith('la esquina cerca de '));
    },
  );

  test(
    'respeta el sentido: el tramo en bus no es más largo que dar la vuelta',
    () async {
      final (rutas, paraderos, trazados) = await datosReales();

      final ida = buscarOpciones(
        origen: santaAna,
        destino: openPlaza,
        rutas: rutas,
        paraderos: paraderos,
        trazados: trazados,
      ).opciones.firstWhere((o) => o.ruta.codigo == 'RD-02');

      // En línea recta son unos 2 km; por las calles, en el sentido correcto,
      // no debería pasar de unos 6 km (la vuelta completa son 47 km).
      expect(ida.metrosPorTrazado, isNotNull);
      expect(ida.metrosPorTrazado!, lessThan(6000));
    },
  );

  test('las opciones van de la más rápida a la más lenta', () async {
    final (rutas, paraderos, trazados) = await datosReales();

    final opciones = buscarOpciones(
      origen: santaAna,
      destino: openPlaza,
      rutas: rutas,
      paraderos: paraderos,
      trazados: trazados,
    ).opciones.where((o) => o.segundoTramo == null).toList();

    expect(opciones.length, greaterThanOrEqualTo(3));
    for (var i = 1; i < opciones.length; i++) {
      expect(
        opciones[i - 1].minutosTotales,
        lessThanOrEqualTo(opciones[i].minutosTotales),
      );
    }
  });

  test('un paradero real no es un punto del recorrido', () {
    const p = Paradero(
      idParadero: 12,
      nombre: 'Open Plaza',
      latitud: -5.18171,
      longitud: -80.62217,
      ordenSecuencial: 1,
    );
    expect(p.esPuntoDelRecorrido, isFalse);
  });

  test('con recorrido, solo sirven los paraderos que están sobre él', () async {
    final (rutas, paraderos, trazados) = await datosReales();

    final opciones = buscarOpciones(
      origen: santaAna,
      destino: openPlaza,
      rutas: rutas,
      paraderos: paraderos,
      trazados: trazados,
    ).opciones;

    for (final o in opciones) {
      for (final t in o.tramos) {
        if ((trazados[t.ruta.idRuta] ?? const []).isEmpty) continue;
        expect(
          t.metrosPorTrazado,
          isNotNull,
          reason: '${t.ruta.codigo} baja en ${t.baja.nombre}',
        );
      }
    }
  });

  test('no ofrece dar la vuelta entera a la línea', () async {
    final (rutas, paraderos, trazados) = await datosReales();

    final opciones = buscarOpciones(
      origen: const LatLng(-5.1700, -80.6230),
      destino: const LatLng(-5.1820, -80.6750),
      rutas: rutas,
      paraderos: paraderos,
      trazados: trazados,
    ).opciones;

    for (final o in opciones) {
      for (final t in o.tramos) {
        final recta = distanciaMetros(posicionDe(t.sube), posicionDe(t.baja));
        expect(
          t.metrosPorTrazado ?? 0,
          lessThanOrEqualTo(recta * factorDesvioMaximo + desvioExtraMetros),
          reason: '${t.ruta.codigo}: ${t.sube.nombre} → ${t.baja.nombre}',
        );
      }
    }
  });

  test(
    'si nada llega cerca, ofrece un transbordo con caminata larga',
    () async {
      final (rutas, paraderos, trazados) = await datosReales();

      final r = buscarOpciones(
        origen: const LatLng(-5.26549, -80.67607), // Plaza de Armas de Catacaos
        destino: const LatLng(-5.1960, -80.6000), // Castilla
        rutas: rutas,
        paraderos: paraderos,
        trazados: trazados,
      );

      expect(r.opciones, isNotEmpty);
      expect(r.caminataLarga, isTrue);
      expect(r.opciones.first.segundoTramo, isNotNull);
    },
  );

  test('al backend solo se le manda el id de un paradero real', () {
    const real = Paradero(
      idParadero: 12,
      nombre: 'Open Plaza',
      latitud: -5.18171,
      longitud: -80.62217,
      ordenSecuencial: 1,
    );
    const punto = Paradero(
      idParadero: -400123,
      nombre: 'la esquina cerca de Open Plaza',
      latitud: -5.18171,
      longitud: -80.62217,
      ordenSecuencial: 123,
      esPuntoDelRecorrido: true,
    );
    expect(real.idEnElBackend, 12);
    expect(punto.idEnElBackend, isNull);
  });
}
