import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/features/map/cabecera_mapa.dart';
import 'package:piurago/features/map/ruta_map.dart';

import 'inicio_page_test.dart' as inicio;

double _luminancia(Color c) {
  double canal(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * canal(c.r) + 0.7152 * canal(c.g) + 0.0722 * canal(c.b);
}

double _contraste(Color a, Color b) {
  final la = _luminancia(a);
  final lb = _luminancia(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

final cabecera = find.byKey(const ValueKey('cabecera-mapa'));

Widget fondoSolo({bool sinAnimaciones = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(360, 240),
      disableAnimations: sinAnimaciones,
    ),
    child: const SizedBox(
      width: 360,
      height: 240,
      child: FondoCabecera(mostrarTeselas: false, animar: true),
    ),
  ),
);

Offset posicionBus(WidgetTester tester) =>
    tester.getCenter(find.byKey(const ValueKey('cabecera-bus')));

void main() {
  for (final (nombre, tamano) in [
    ('celular', const Size(360, 800)),
    ('tablet', const Size(768, 1024)),
    ('escritorio', const Size(1366, 768)),
  ]) {
    testWidgets('en $nombre la cabecera muestra el mapa sin desbordes', (
      tester,
    ) async {
      await inicio.abrir(tester, tamano: tamano);

      expect(tester.takeException(), isNull);
      expect(cabecera, findsOneWidget);
      expect(find.text('Buenos días'), findsOneWidget);
      expect(find.byKey(const ValueKey('atribucion-osm')), findsOneWidget);
    });
  }

  testWidgets('con letra al 150 % la cabecera no se desborda', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await inicio.abrir(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Buenos días'), findsOneWidget);
  });

  testWidgets('sin teselas queda el morado con la línea ámbar dibujada', (
    tester,
  ) async {
    await inicio.abrir(tester);

    expect(
      find.descendant(of: cabecera, matching: find.byType(TileLayer)),
      findsNothing,
    );
    final lineas = [
      for (final capa in tester.widgetList<PolylineLayer>(
        find.descendant(of: cabecera, matching: find.byType(PolylineLayer)),
      ))
        ...capa.polylines,
    ];
    expect(lineas.where((l) => l.color == AppColors.ambar), isNotEmpty);
    expect(lineas.first.points.length, greaterThan(10));
    expect(
      find.descendant(
        of: cabecera,
        matching: find.byKey(const ValueKey('cabecera-degradado')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: cabecera,
        matching: find.byKey(const ValueKey('cabecera-bus')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('en Inicio la ruta va encima del degradado, sin velo', (
    tester,
  ) async {
    await inicio.abrir(tester);

    expect(find.byKey(const ValueKey('cabecera-velo')), findsNothing);
    final fondo = tester.widget<FondoCabecera>(find.byType(FondoCabecera));
    expect(fondo.veloSobreRuta, isFalse);
    expect(fondo.corrimientoCamara, 0.006);
  });

  testWidgets('el mapa es decorativo: no recibe toques ni se lee', (
    tester,
  ) async {
    await inicio.abrir(tester);

    final mapa = find.descendant(
      of: cabecera,
      matching: find.byType(FlutterMap),
    );
    expect(
      find.ancestor(of: mapa, matching: find.byType(IgnorePointer)),
      findsWidgets,
    );
    expect(
      find.ancestor(of: mapa, matching: find.byType(ExcludeSemantics)),
      findsWidgets,
    );
  });

  testWidgets('el buscador sigue montado sobre el borde de la cabecera', (
    tester,
  ) async {
    await inicio.abrir(tester);

    final buscador = find.byKey(const ValueKey('buscar-destino'));
    expect(buscador, findsOneWidget);
    expect(find.byKey(const ValueKey('acceso-Planificar')), findsOneWidget);
    final fondo = find.descendant(
      of: cabecera,
      matching: find.byType(FondoCabecera),
    );
    expect(
      tester.getTopLeft(buscador).dy,
      lessThan(tester.getBottomLeft(fondo).dy),
    );
  });

  test('el degradado da contraste AA al texto sobre cualquier tesela', () {
    final (izquierda, _) = coloresDegradadoCabecera;
    for (final tesela in [Colors.white, Colors.black, AppColors.ambar]) {
      final fondo = Color.alphaBlend(izquierda, tesela);
      expect(_contraste(Colors.white, fondo), greaterThanOrEqualTo(4.5));
      expect(
        _contraste(AppColors.primarySoft, fondo),
        greaterThanOrEqualTo(4.5),
      );
    }
    final (_, abajo) = coloresDegradadoCabecera;
    for (final tesela in [Colors.white, AppColors.ambar]) {
      expect(
        _contraste(Colors.white, Color.alphaBlend(abajo, tesela)),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  testWidgets('el bus recorre la línea despacio', (tester) async {
    await tester.pumpWidget(fondoSolo());
    await tester.pump();
    final antes = posicionBus(tester);

    await tester.pump(const Duration(seconds: 6));

    expect(posicionBus(tester), isNot(antes));
  });

  testWidgets('con las animaciones desactivadas el bus se queda quieto', (
    tester,
  ) async {
    await tester.pumpWidget(fondoSolo(sinAnimaciones: true));
    await tester.pump();
    final antes = posicionBus(tester);

    await tester.pump(const Duration(seconds: 6));

    expect(posicionBus(tester), antes);
  });

  test('elige la línea que pasa más cerca del centro', () {
    final linea = lineaCercana(RutaMap.centroPiura);
    expect(linea.trazado.length, greaterThan(10));
    final masCerca = linea.trazado
        .map((p) => const Distance()(p, RutaMap.centroPiura))
        .reduce(math.min);
    expect(masCerca, lessThan(800));
    expect(linea.paraderos.length, inInclusiveRange(1, 4));
  });

  test('cerca de otro punto elige otra línea o la misma, nunca vacía', () {
    final linea = lineaCercana(const LatLng(-5.17, -80.66));
    expect(linea.trazado, isNotEmpty);
  });

  group('atribución de OpenStreetMap', () {
    final texto = find.text('© OpenStreetMap contributors');
    final boton = find.byKey(const ValueKey('atribucion-osm'));

    Widget atribucion({required bool recoger}) => MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomRight,
          child: AtribucionOsm(recogerSola: recoger),
        ),
      ),
    );

    testWidgets('al abrir solo se ve el botón ⓘ, sin el texto', (tester) async {
      await tester.pumpWidget(atribucion(recoger: true));

      expect(texto, findsNothing);
      expect(boton, findsOneWidget);
    });

    testWidgets('tocar ⓘ muestra el crédito y luego se pliega solo', (
      tester,
    ) async {
      await tester.pumpWidget(atribucion(recoger: true));

      await tester.tap(boton);
      await tester.pump();
      expect(texto, findsOneWidget);

      await tester.pump(const Duration(seconds: 6));
      await tester.pump();
      expect(texto, findsNothing);
    });

    testWidgets('sin animaciones, abierto con ⓘ no se pliega solo', (
      tester,
    ) async {
      await tester.pumpWidget(atribucion(recoger: false));

      await tester.tap(boton);
      await tester.pump(const Duration(seconds: 6));

      expect(texto, findsOneWidget);
    });
  });
}
