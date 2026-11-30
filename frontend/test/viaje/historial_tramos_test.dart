import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/data/viajes/historial_viajes.dart';
import 'package:piurago/features/viaje/planificador_viaje.dart';

import 'planificador_compartir_test.dart' show aBordo;
import 'repositorio_prueba.dart';

void main() {
  test(
    'al bajarse del bus avisa el tramo con su partida, llegada y minutos',
    () async {
      var ahora = DateTime(2026, 12, 1, 7, 10);
      final p = await aBordo(RepositorioConGps(), reloj: () => ahora);
      final tramos = <TramoTerminado>[];
      p.alTerminarTramo = tramos.add;
      final sube = p.elegida!.sube;
      final baja = p.elegida!.baja;

      ahora = ahora.add(const Duration(minutes: 25));
      p.avanzarPaso(); // se baja: caminar al destino

      final tramo = tramos.single;
      expect(tramo.idRuta, p.elegida!.ruta.idRuta);
      expect(tramo.idParaderoSubida, sube.idParadero);
      expect(tramo.idParaderoBajada, baja.idParadero);
      expect(tramo.partida!.nombre, 'Mercado Central');
      expect(tramo.llegada!.nombre, 'Hospital Sur');
      expect(tramo.minutos, 25);

      p.avanzarPaso(); // llegó
      expect(tramos, hasLength(1));
    },
  );

  test('un tramo de menos de un minuto cuenta como 1', () async {
    final p = await aBordo(
      RepositorioConGps(),
      reloj: () => DateTime(2026, 12, 1, 7),
    );
    final tramos = <TramoTerminado>[];
    p.alTerminarTramo = tramos.add;

    p.avanzarPaso();

    expect(tramos.single.minutos, 1);
  });

  test('salir del viaje a bordo no registra nada', () async {
    final p = await aBordo(RepositorioConGps());
    final tramos = <TramoTerminado>[];
    p.alTerminarTramo = tramos.add;

    p.salirDelViaje();

    expect(tramos, isEmpty);
  });

  test('entrando directo a bordo de una línea también se registra', () async {
    var ahora = DateTime(2026, 12, 1, 18);
    final p = PlanificadorViaje(RepositorioConGps(), reloj: () => ahora);
    await p.cargar();
    final paraderos = p.paraderosDe(1);
    final tramos = <TramoTerminado>[];
    p
      ..alTerminarTramo = tramos.add
      ..iniciarABordoDeLinea(rutasPrueba[0], paraderos);

    ahora = ahora.add(const Duration(minutes: 12));
    p.avanzarPaso();

    expect(tramos.single.idRuta, 1);
    expect(tramos.single.idParaderoSubida, paraderos.first.idParadero);
    expect(tramos.single.minutos, 12);
  });
}
