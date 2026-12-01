import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/models/lugar.dart';
import 'package:piurago/features/viaje/planificador_viaje.dart';

import 'repositorio_prueba.dart';

Lugar lugar(PlanificadorViaje p, String nombre) =>
    p.catalogo.firstWhere((l) => l.nombre == nombre);

/// Lleva un planificador hasta el paso "a bordo" para la Línea A
/// (Mercado Central -> Hospital Sur), con el repositorio y almacén dados.
Future<PlanificadorViaje> aBordo(
  RepositorioConGps repo, {
  AlmacenSesion? almacen,
  DateTime Function()? reloj,
}) async {
  final p = PlanificadorViaje(repo, almacen: almacen, reloj: reloj);
  await p.cargar();
  p
    ..fijarDestino(lugar(p, 'Hospital Sur'))
    ..fijarOrigen(lugar(p, 'Mercado Central'))
    ..iniciarViaje() // caminar al paradero
    ..avanzarPaso() // esperar el bus
    ..avanzarPaso(); // a bordo
  assert(p.paso == PasoViaje.aBordo);
  return p;
}

void main() {
  const posicion = LatLng(-5.2100, -80.63);

  test('apagado por defecto no se envía nada', () async {
    final repo = RepositorioConGps();
    final p = await aBordo(repo);

    expect(p.compartiendo, isFalse);
    p.usarUbicacionActual(posicion);

    expect(repo.reportes, isEmpty);
  });

  test('encendido envía la posición real con el idRuta correcto', () async {
    final repo = RepositorioConGps();
    final p = await aBordo(repo);

    p.activarCompartir(true);
    p.usarUbicacionActual(posicion);

    expect(repo.reportes, hasLength(1));
    expect(repo.reportes.single.idRuta, p.elegida!.ruta.idRuta);
    expect(repo.reportes.single.lat, closeTo(posicion.latitude, 1e-9));
  });

  test('con los datos locales de respaldo no envía nada (ids distintos al backend)', () async {
    final repo = RepositorioConGps(respaldo: true);
    final p = await aBordo(repo);

    p.activarCompartir(true);
    p.usarUbicacionActual(posicion);

    expect(repo.reportes, isEmpty);
  });

  test('se detiene al bajar ("Ya bajé")', () async {
    final repo = RepositorioConGps();
    var ahora = DateTime(2026, 11, 29, 12);
    final p = await aBordo(repo, reloj: () => ahora);

    p.activarCompartir(true);
    p.usarUbicacionActual(posicion); // 1 reporte

    p.avanzarPaso(); // Ya bajé -> caminar al destino
    ahora = ahora.add(const Duration(seconds: 30)); // supera el throttle
    p.usarUbicacionActual(posicion); // ya no debe reportar

    expect(repo.reportes, hasLength(1));
    expect(p.agradecerCompartir, isTrue);
  });

  test('se detiene al salir del viaje', () async {
    final repo = RepositorioConGps();
    var ahora = DateTime(2026, 11, 29, 12);
    final p = await aBordo(repo, reloj: () => ahora);

    p.activarCompartir(true);
    p.usarUbicacionActual(posicion); // 1 reporte

    p.salirDelViaje();
    ahora = ahora.add(const Duration(seconds: 30));
    p.usarUbicacionActual(posicion); // fuera del viaje, no reporta

    expect(repo.reportes, hasLength(1));
  });

  test('apagar el interruptor detiene los envíos', () async {
    final repo = RepositorioConGps();
    var ahora = DateTime(2026, 11, 29, 12);
    final p = await aBordo(repo, reloj: () => ahora);

    p.activarCompartir(true);
    p.usarUbicacionActual(posicion); // 1 reporte

    p.activarCompartir(false);
    ahora = ahora.add(const Duration(seconds: 30));
    p.usarUbicacionActual(posicion); // apagado: no reporta

    expect(repo.reportes, hasLength(1));
    expect(p.compartiendo, isFalse);
  });

  test('iniciarABordoDeLinea arranca la guía a bordo de la línea', () async {
    final p = PlanificadorViaje(RepositorioConGps());
    await p.cargar();
    final paraderos = p.paraderosDe(1); // Línea A

    p.iniciarABordoDeLinea(rutasPrueba[0], paraderos, bajada: paraderos.last);

    expect(p.paso, PasoViaje.aBordo);
    expect(p.elegida!.ruta.idRuta, 1);
    expect(p.elegida!.sube, paraderos.first);
    expect(p.elegida!.baja, paraderos.last);
  });

  test(
    'a bordo de la línea elegida, compartir reporta con ese idRuta',
    () async {
      final repo = RepositorioConGps();
      final p = PlanificadorViaje(repo);
      await p.cargar();
      final paraderos = p.paraderosDe(1);

      p
        ..iniciarABordoDeLinea(rutasPrueba[0], paraderos)
        ..activarCompartir(true)
        ..usarUbicacionActual(const LatLng(-5.2100, -80.63));

      expect(repo.reportes.single.idRuta, 1);
    },
  );

  test('la elección de compartir se recuerda entre aperturas', () async {
    final almacen = AlmacenSesionMemoria();

    final p1 = PlanificadorViaje(RepositorioConGps(), almacen: almacen);
    await p1.cargar();
    p1.activarCompartir(true);

    // Nueva apertura con el mismo almacenamiento.
    final p2 = PlanificadorViaje(RepositorioConGps(), almacen: almacen);
    await p2.cargar();

    expect(p2.compartiendo, isTrue);
  });
}
