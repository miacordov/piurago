import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/models/eta.dart';
import 'package:piurago/data/models/posicion_bus.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/data/rutas_repository.dart';
import 'package:piurago/features/map/buses_en_vivo.dart';
import 'package:piurago/features/map/ruta_map.dart';
import 'package:piurago/features/viaje/busqueda_viaje.dart';
import 'package:piurago/features/viaje/opcion_viaje_card.dart';

import '../viaje/repositorio_prueba.dart';

final ahora = DateTime(2026, 11, 30, 8, 0, 30);

PosicionBus bus(double lat, double lng, {int haceSegundos = 15}) => PosicionBus(
  latitud: lat,
  longitud: lng,
  fechaHora: ahora.subtract(Duration(seconds: haceSegundos)),
);

PosicionesRuta conBuses(List<PosicionBus> buses, {int? colaboradores}) =>
    PosicionesRuta(
      idRuta: 7,
      ventanaMinutos: 2,
      colaboradoresActivos: colaboradores ?? buses.length,
      posiciones: buses,
    );

/// Fuente de posiciones de prueba: cuenta los pedidos y responde lo que se
/// le diga (null o una excepción simulan un error).
class FuenteFalsa implements FuentePosiciones {
  FuenteFalsa(this.responder);

  PosicionesRuta? Function(int idRuta) responder;
  final pedidos = <int>[];

  @override
  Future<PosicionesRuta?> posiciones(int idRuta) async {
    pedidos.add(idRuta);
    return responder(idRuta);
  }
}

void main() {
  group('modelo', () {
    test('lee las posiciones del backend sin identificadores de usuario', () {
      final p = PosicionesRuta.fromJson({
        'idRuta': 7,
        'ventanaMinutos': 2,
        'colaboradoresActivos': 3,
        'confianza': 'ALTA',
        'posiciones': [
          {
            'latitud': -5.1945,
            'longitud': -80.6328,
            'fechaHora': '2026-11-30T08:00:15',
            'idUsuario': 99,
          },
        ],
      });
      expect(p.idRuta, 7);
      expect(p.colaboradoresActivos, 3);
      expect(p.confianza, 'ALTA');
      final b = p.posiciones.single;
      expect(b.punto, const LatLng(-5.1945, -80.6328));
      expect(b.fechaHora, DateTime(2026, 11, 30, 8, 0, 15));
      expect(b.edadSegundos(ahora), 15);
    });

    test('la edad se dice en segundos o minutos', () {
      expect(textoEdad(15), 'hace 15 s');
      expect(textoEdad(-3), 'hace 0 s');
      expect(textoEdad(75), 'hace 1 min');
    });

    test('el indicador cuenta los colaboradores', () {
      expect(textoColaboradores(3), '3 colaboradores en vivo en esta línea');
      expect(textoColaboradores(1), '1 colaborador en vivo en esta línea');
      expect(textoColaboradores(0), 'Sin colaboradores ahora: tiempo estimado');
      expect(textoColaboradores(null), isNull);
    });

    test('omite el bus propio a menos de 25 m de mi GPS', () {
      expect(distanciaBusPropioMetros, 25);
      final buses = [bus(-5.2000, -80.63), bus(-5.2100, -80.63)];
      // A unos 11 m del primero.
      final visibles = busesVisibles(
        buses,
        propia: const LatLng(-5.2001, -80.63),
      );
      expect(visibles, [buses[1]]);
      expect(busesVisibles(buses, propia: null), buses);
    });
  });

  group('SeguidorBuses', () {
    test('consulta cada 8 s y deja de hacerlo al destruirse', () {
      fakeAsync((async) {
        final fuente = FuenteFalsa((_) => conBuses([bus(-5.2, -80.63)]));
        final s = SeguidorBuses(fuente: fuente)..seguir(7);
        async.flushMicrotasks();
        expect(fuente.pedidos, [7]);
        expect(s.posiciones, hasLength(1));
        expect(s.colaboradores, 1);

        async.elapse(const Duration(seconds: 8));
        expect(fuente.pedidos, hasLength(2));
        async.elapse(const Duration(seconds: 16));
        expect(fuente.pedidos, hasLength(4));

        s.dispose();
        async.elapse(const Duration(minutes: 1));
        expect(fuente.pedidos, hasLength(4));
      });
    });

    test('en pausa no consulta y al reanudar consulta enseguida', () {
      fakeAsync((async) {
        final fuente = FuenteFalsa((_) => conBuses(const []));
        final s = SeguidorBuses(fuente: fuente)..seguir(7);
        async.flushMicrotasks();
        s.pausar();
        async.elapse(const Duration(seconds: 40));
        expect(fuente.pedidos, hasLength(1));

        s.reanudar();
        async.flushMicrotasks();
        expect(fuente.pedidos, hasLength(2));
        s.dispose();
      });
    });

    test('ante errores espacia los reintentos (16 s, 32 s, hasta 60 s)', () {
      fakeAsync((async) {
        var fallar = true;
        final fuente = FuenteFalsa((_) {
          if (fallar) throw Exception('sin red');
          return conBuses(const []);
        });
        final s = SeguidorBuses(fuente: fuente)..seguir(7);
        async.flushMicrotasks();
        expect(fuente.pedidos, hasLength(1));
        expect(s.posiciones, isEmpty);

        async.elapse(const Duration(seconds: 15));
        expect(fuente.pedidos, hasLength(1));
        async.elapse(const Duration(seconds: 1));
        expect(fuente.pedidos, hasLength(2)); // a los 16 s
        async.elapse(const Duration(seconds: 32));
        expect(fuente.pedidos, hasLength(3)); // 32 s después
        async.elapse(const Duration(seconds: 60));
        expect(fuente.pedidos, hasLength(4)); // tope de 60 s

        fallar = false;
        async.elapse(const Duration(seconds: 60));
        expect(fuente.pedidos, hasLength(5));
        async.elapse(const Duration(seconds: 8));
        expect(fuente.pedidos, hasLength(6)); // vuelve a 8 s
        s.dispose();
      });
    });

    test('al cambiar de línea borra los buses de la anterior', () {
      fakeAsync((async) {
        final fuente = FuenteFalsa(
          (id) => id == 7 ? conBuses([bus(-5.2, -80.63)]) : null,
        );
        final s = SeguidorBuses(fuente: fuente)..seguir(7);
        async.flushMicrotasks();
        expect(s.posiciones, hasLength(1));
        s.seguir(8);
        expect(s.posiciones, isEmpty);
        expect(s.colaboradores, isNull);
        s.seguir(null);
        async.elapse(const Duration(minutes: 1));
        expect(fuente.pedidos, [7, 8]);
        s.dispose();
      });
    });
  });

  group('en el mapa', () {
    Future<void> mapa(
      WidgetTester tester,
      SeguidorBuses seguidor, {
      LatLng? propia,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RutaMap(
              paraderos: [
                paraderoPrueba(1, 'Norte', -5.2000),
                paraderoPrueba(2, 'Sur', -5.2200),
              ],
              mostrarTeselas: false,
              buses: seguidor,
              colorBuses: Colors.teal,
              omitirBusCercaDe: propia,
              reloj: () => ahora,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('dibuja los buses con su edad', (tester) async {
      final fuente = FuenteFalsa(
        (_) => conBuses([
          bus(-5.2050, -80.63),
          bus(-5.2150, -80.63, haceSegundos: 40),
        ]),
      );
      final s = SeguidorBuses(fuente: fuente)..seguir(7);
      await mapa(tester, s);

      expect(find.byTooltip('Bus en vivo · hace 15 s'), findsOneWidget);
      expect(find.byTooltip('Bus en vivo · hace 40 s'), findsOneWidget);
      // Solo el dato de menos de 20 s late.
      expect(find.byKey(const ValueKey('pulso-bus')), findsOneWidget);
      expect(find.text('hace 15 s'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    });

    testWidgets('no dibuja mi propio bus si comparto la ubicación', (
      tester,
    ) async {
      final fuente = FuenteFalsa(
        (_) => conBuses([bus(-5.2050, -80.63), bus(-5.2150, -80.63)]),
      );
      final s = SeguidorBuses(fuente: fuente)..seguir(7);
      await mapa(tester, s, propia: const LatLng(-5.2051, -80.63));

      expect(find.byTooltip('Bus en vivo · hace 15 s'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    });

    testWidgets('un error no rompe el mapa', (tester) async {
      final fuente = FuenteFalsa((_) => throw Exception('caído'));
      final s = SeguidorBuses(fuente: fuente)..seguir(7);
      await mapa(tester, s);

      expect(tester.takeException(), isNull);
      expect(find.byType(RutaMap), findsOneWidget);
      expect(find.byTooltip('Bus en vivo · hace 15 s'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    });
  });

  group('SeguimientoBuses (widget)', () {
    Widget seguimiento(FuenteFalsa fuente) => MaterialApp(
      home: SeguimientoBuses(
        fuente: fuente,
        idRuta: 7,
        builder: (context, seguidor) =>
            IndicadorColaboradores(seguidor: seguidor!),
      ),
    );

    testWidgets('sin posiciones muestra que el tiempo es estimado', (
      tester,
    ) async {
      final fuente = FuenteFalsa((_) => conBuses(const [], colaboradores: 0));
      await tester.pumpWidget(seguimiento(fuente));
      await tester.pump();

      expect(
        find.text('Sin colaboradores ahora: tiempo estimado'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('con colaboradores los cuenta', (tester) async {
      final fuente = FuenteFalsa(
        (_) => conBuses([bus(-5.2, -80.63)], colaboradores: 3),
      );
      await tester.pumpWidget(seguimiento(fuente));
      await tester.pump();

      expect(
        find.text('3 colaboradores en vivo en esta línea'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('el polling se detiene al destruir el widget', (tester) async {
      final fuente = FuenteFalsa((_) => conBuses(const []));
      await tester.pumpWidget(seguimiento(fuente));
      await tester.pump(const Duration(seconds: 8));
      expect(fuente.pedidos, hasLength(2));

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
      expect(fuente.pedidos, hasLength(2));
    });

    testWidgets('pausa en segundo plano', (tester) async {
      final fuente = FuenteFalsa((_) => conBuses(const []));
      await tester.pumpWidget(seguimiento(fuente));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 40));
      expect(fuente.pedidos, hasLength(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(fuente.pedidos, hasLength(2));
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('tarjetas del planificador', () {
    OpcionViaje opcion(Eta? eta) => OpcionViaje(
      ruta: const Ruta(idRuta: 1, nombre: 'Línea A'),
      sube: paraderoPrueba(1, 'Norte', -5.2010),
      baja: paraderoPrueba(2, 'Sur', -5.2190),
      metrosSubida: 0,
      metrosBajada: 0,
      eta: eta,
    );

    test('la línea tiene buses en vivo según el ETA', () {
      expect(hayBusesEnVivo(opcion(null)), isFalse);
      expect(
        hayBusesEnVivo(opcion(const Eta(minutos: 5, simulado: true))),
        isFalse,
      );
      expect(
        hayBusesEnVivo(
          opcion(const Eta(minutos: 3, simulado: false, numeroBuses: 2)),
        ),
        isTrue,
      );
      expect(
        hayBusesEnVivo(
          opcion(
            const Eta(minutos: 3, simulado: false, numeroColaboradores: 1),
          ),
        ),
        isTrue,
      );
    });

    testWidgets('muestra el ícono "en vivo"', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OpcionViajeCard(
              opcion: opcion(
                const Eta(minutos: 3, simulado: false, numeroBuses: 2),
              ),
              elegida: false,
              onTap: () {},
            ),
          ),
        ),
      );
      // Sin elegir, la tarjeta es corta: la etiqueta "En vivo" basta.
      expect(find.text('En vivo'), findsOneWidget);
    });
  });
}
