import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/app.dart';
import 'package:piurago/core/routes.dart';
import 'package:piurago/core/theme/app_theme.dart';
import 'package:piurago/data/models/resumen_congestion.dart';
import 'package:piurago/data/rutas_repository.dart';
import 'package:piurago/features/congestion/congestion_page.dart';
import 'package:piurago/features/shell/navegacion_app.dart';

import 'congestion_page_test.dart' show RepoConCongestion;

const celular = Size(360, 800);
const tableta = Size(768, 1024);
const escritorio = Size(1366, 768);
final tamanos = ValueVariant<Size>({celular, tableta, escritorio});

/// Martes 7:30: la franja actual es la mañana.
DateTime reloj() => DateTime(2026, 12, 1, 7, 30);

void fijarPantalla(WidgetTester tester, Size tamano) {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

ResumenCongestion resumen({
  int lineas = 3,
  int viajes = 120,
  DateTime? actualizadoEn,
  List<TramoCritico> tramos = const [],
}) => ResumenCongestion(
  franjaHoraria: 'MANANA_PICO',
  diaSemana: 'MAR',
  nivelGeneral: NivelCongestion.alta,
  velocidadPromedio: 8.2,
  demoraPromedio: 4.3,
  rutasConDatos: lineas,
  puntosCriticos: 4,
  viajes: viajes,
  actualizadoEn: actualizadoEn,
  porFranja: const [
    FranjaCongestionResumen('MANANA_PICO', NivelCongestion.alta, 8.2),
    FranjaCongestionResumen('MEDIO_DIA', NivelCongestion.media, 14.5),
    FranjaCongestionResumen('TARDE_PICO', null, null),
    FranjaCongestionResumen('NOCHE', NivelCongestion.baja, 27),
  ],
  tramosCriticos: tramos,
);

Future<void> abrir(
  WidgetTester tester,
  RepoConCongestion repo, {
  List<Object?>? argumentosMapa,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: CongestionPage(repository: repo, reloj: reloj, esRegistrado: true),
      onGenerateRoute: (settings) {
        argumentosMapa?.add(settings.arguments);
        return MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('pantalla del mapa')),
        );
      },
    ),
  );
  await tester.pumpAndSettle();
}

double altoDe(WidgetTester tester, String franja) =>
    tester.getSize(find.byKey(Key('barra-relleno-$franja'))).height;

/// Un tramo crítico entre dos paraderos reales de RD-11 (datos de prueba).
Future<(TramoCritico, String, String)> tramoDeRd11() async {
  const repo = FakeRutasRepository();
  final rd11 = (await repo.listar()).firstWhere((r) => r.codigo == 'RD-11');
  final paraderos = await repo.paraderos(rd11.idRuta);
  final desde = paraderos[2];
  final hasta = paraderos[3];
  return (
    TramoCritico(
      idRuta: rd11.idRuta,
      idParaderoDesde: desde.idParadero,
      idParaderoHasta: hasta.idParadero,
      codigoRuta: 'RD-11',
      nombreRuta: rd11.nombre,
      desde: desde.nombre,
      hasta: hasta.nombre,
      velocidadPromedio: 6,
      nivel: NivelCongestion.alta,
      demoraMinutos: 4,
    ),
    desde.nombre,
    hasta.nombre,
  );
}

void main() {
  group('barras', () {
    testWidgets('la altura de cada barra sigue a la velocidad', (tester) async {
      fijarPantalla(tester, escritorio);
      await abrir(tester, RepoConCongestion((_) => resumen()));

      // 8.2 < 14.5 < 27 km/h.
      expect(
        altoDe(tester, 'MANANA_PICO'),
        lessThan(altoDe(tester, 'MEDIO_DIA')),
      );
      expect(altoDe(tester, 'MEDIO_DIA'), lessThan(altoDe(tester, 'NOCHE')));
      // El valor va impreso sobre la barra.
      expect(find.text('8 km/h'), findsOneWidget);
      expect(find.text('27 km/h'), findsOneWidget);
      // Líneas de referencia en los umbrales de nivel.
      expect(find.byKey(const Key('referencia-10')), findsOneWidget);
      expect(find.byKey(const Key('referencia-18')), findsOneWidget);
      // Sin datos: contorno punteado y el texto.
      expect(
        find.byKey(const Key('barra-sin-datos-TARDE_PICO')),
        findsOneWidget,
      );
      expect(find.text('Sin datos'), findsOneWidget);
      // Nada depende del tooltip.
      for (final clave in ['MANANA_PICO', 'MEDIO_DIA', 'TARDE_PICO', 'NOCHE']) {
        expect(
          find.descendant(
            of: find.byKey(Key('barra-$clave')),
            matching: find.byType(Tooltip),
          ),
          findsNothing,
        );
      }
    });

    testWidgets('cada barra se lee con el lector de pantalla', (tester) async {
      fijarPantalla(tester, escritorio);
      final semantica = tester.ensureSemantics();
      await abrir(tester, RepoConCongestion((_) => resumen()));

      expect(
        find.bySemanticsLabel('Mañana: congestión alta, 8 km/h'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Mediodía: congestión media, 15 km/h'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Tarde: sin datos'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Velocidad promedio: 8.2 km/h'),
        findsOneWidget,
      );
      semantica.dispose();
    });
  });

  group('encabezado', () {
    testWidgets('con pocas líneas el nivel es referencial', (tester) async {
      fijarPantalla(tester, escritorio);
      await abrir(
        tester,
        RepoConCongestion((_) => resumen(lineas: 1, viajes: 12)),
      );

      expect(find.text('Tránsito en las líneas con datos'), findsOneWidget);
      expect(
        find.text('Basado en 1 línea y 12 viajes de los últimos 28 días'),
        findsOneWidget,
      );
      expect(
        find.text('Referencial: todavía pocas líneas con datos'),
        findsOneWidget,
      );
      expect(find.text('Nivel general en Piura'), findsNothing);
      expect(find.textContaining('1 ruta con datos'), findsNothing);
    });

    testWidgets('con suficientes líneas el nivel se afirma', (tester) async {
      fijarPantalla(tester, escritorio);
      await abrir(tester, RepoConCongestion((_) => resumen()));

      expect(
        find.text('Basado en 3 líneas y 120 viajes de los últimos 28 días'),
        findsOneWidget,
      );
      expect(
        find.text('Referencial: todavía pocas líneas con datos'),
        findsNothing,
      );
      expect(lineasMinimasParaNivelGeneral, 3);
    });

    testWidgets('dice cuándo se actualizó', (tester) async {
      fijarPantalla(tester, escritorio);
      await abrir(
        tester,
        RepoConCongestion(
          (_) => resumen(
            actualizadoEn: reloj().subtract(const Duration(minutes: 15)),
          ),
        ),
      );

      expect(find.text('Actualizado hace 15 min'), findsOneWidget);
    });
  });

  group('selector de franjas', () {
    testWidgets(
      'va en una sola fila, con "Ahora" primero y la franja actual marcada',
      (tester) async {
        fijarPantalla(tester, tamanos.currentValue!);
        await abrir(tester, RepoConCongestion((_) => resumen()));

        expect(tester.takeException(), isNull);
        final ahora = find.byKey(const Key('pestana-AHORA'));
        final fila = tester.getTopLeft(ahora).dy;
        for (final clave in [
          'MANANA_PICO',
          'MEDIO_DIA',
          'TARDE_PICO',
          'NOCHE',
        ]) {
          final pestana = find.byKey(Key('pestana-$clave'));
          expect(tester.getTopLeft(pestana).dy, fila);
          expect(
            tester.getTopLeft(pestana).dx,
            greaterThan(tester.getTopLeft(ahora).dx),
          );
          expect(tester.getSize(pestana).height, greaterThanOrEqualTo(44));
        }
        expect(
          find.descendant(
            of: find.byKey(const Key('pestana-MANANA_PICO')),
            matching: find.text('ahora'),
          ),
          findsOneWidget,
        );
      },
      variant: tamanos,
    );
  });

  group('tramos críticos', () {
    testWidgets(
      '"Ver alternativas" pide el viaje entre los paraderos del tramo',
      (tester) async {
        fijarPantalla(tester, tamanos.currentValue!);
        final (tramo, desde, hasta) =
            await tester.runAsync(tramoDeRd11) ??
            (throw StateError('sin tramo'));
        final argumentos = <Object?>[];
        await abrir(
          tester,
          RepoConCongestion((_) => resumen(tramos: [tramo])),
          argumentosMapa: argumentos,
        );

        final boton = find.text('Ver alternativas');
        expect(find.text('Ver mapa'), findsOneWidget);
        await tester.ensureVisible(boton);
        await tester.pumpAndSettle();
        expect(
          tester
              .getSize(
                find.ancestor(of: boton, matching: find.byType(OutlinedButton)),
              )
              .height,
          greaterThanOrEqualTo(44),
        );
        await tester.tap(boton);
        await tester.pumpAndSettle();

        final pedido = argumentos.single! as PedidoViaje;
        expect(pedido.origen.nombre, desde);
        expect(pedido.destino.nombre, hasta);
      },
      variant: tamanos,
    );

    testWidgets('en la app abre el planificador con origen y destino', (
      tester,
    ) async {
      fijarPantalla(tester, escritorio);
      final (tramo, desde, hasta) =
          await tester.runAsync(tramoDeRd11) ?? (throw StateError('sin tramo'));
      final repo = RepoConCongestion((_) => resumen(tramos: [tramo]));
      await tester.pumpWidget(
        PiuraGoApp(rutasRepository: repo, mostrarMapaBase: false),
      );
      await tester.pumpAndSettle();
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushReplacementNamed(AppRoutes.congestion);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Ver alternativas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver alternativas'));
      await tester.pumpAndSettle();

      // Con resultados, los campos se resumen en "Desde → Hasta".
      Finder enResumen(String texto) => find.descendant(
        of: find.byKey(const ValueKey('resumen-viaje')),
        matching: find.textContaining(texto, findRichText: true),
      );
      expect(enResumen(desde), findsOneWidget);
      expect(enResumen(hasta), findsOneWidget);
      expect(find.text('Líneas que te sirven'), findsOneWidget);
    });
  });

  testWidgets('deslizar hacia abajo vuelve a pedir la congestión', (
    tester,
  ) async {
    fijarPantalla(tester, celular);
    final repo = RepoConCongestion((_) => resumen());
    await abrir(tester, repo);
    expect(repo.pedidas, hasLength(1));

    await tester.fling(
      find.byKey(const Key('congestion-desplazable')),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    expect(repo.pedidas, hasLength(2));
  });
}
