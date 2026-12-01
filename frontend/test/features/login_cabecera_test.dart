import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/core/theme/banda_encabezado.dart';
import 'package:piurago/features/map/cabecera_mapa.dart';

import 'estilo_login_test.dart' show abrirLogin;

final cabecera = find.byKey(const ValueKey('login-cabecera'));

void main() {
  for (final (nombre, tamano) in [
    ('celular', const Size(360, 800)),
    ('escritorio', const Size(1366, 768)),
  ]) {
    testWidgets('en $nombre el bloque morado lleva el mapa con la ruta ámbar', (
      tester,
    ) async {
      await abrirLogin(tester, tamano);

      expect(tester.takeException(), isNull);
      expect(cabecera, findsOneWidget);
      final fondo = find.descendant(
        of: cabecera,
        matching: find.byType(FondoCabecera),
      );
      expect(fondo, findsOneWidget);
      // Fijo en Piura: sin ubicación del usuario.
      expect(tester.widget<FondoCabecera>(fondo).ubicacion, isNull);
      // El logo y los textos del bloque: en el celular, el logo oficial y
      // solo el titular; en escritorio, la marca, el titular y la bajada.
      expect(
        find.descendant(
          of: cabecera,
          matching: find.byKey(
            ValueKey(nombre == 'celular' ? 'logo-piurago' : 'marca-piurago'),
          ),
        ),
        findsOneWidget,
      );
      for (final texto in [
        'Tu ruta por Piura, más clara y más cerca.',
        if (nombre == 'escritorio')
          'Rutas, buses en vivo y congestión, en un solo lugar.',
      ]) {
        expect(
          find.descendant(of: cabecera, matching: find.text(texto)),
          findsOneWidget,
          reason: texto,
        );
      }
      expect(
        find.descendant(
          of: cabecera,
          matching: find.byKey(const ValueKey('atribucion-osm')),
        ),
        findsOneWidget,
      );
    });
  }

  testWidgets('sin teselas queda el morado con la ruta ámbar', (tester) async {
    await abrirLogin(tester, const Size(360, 800));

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
  });

  testWidgets('ya no está la línea ondulada dibujada a mano', (tester) async {
    for (final tamano in [const Size(360, 800), const Size(1366, 768)]) {
      await abrirLogin(tester, tamano);
      expect(
        find.descendant(
          of: cabecera,
          matching: find.byWidgetPredicate(
            (w) =>
                w is CustomPaint &&
                (w.painter is TrazosRuta ||
                    w.painter.runtimeType.toString() == '_TrazoAmbar'),
          ),
        ),
        findsNothing,
      );
    }
  });

  testWidgets('en el celular el mapa sigue por detrás de la curva de la hoja '
      'blanca', (tester) async {
    await abrirLogin(tester, const Size(360, 800));

    final fondo = find.descendant(
      of: cabecera,
      matching: find.byType(FondoCabecera),
    );
    final hoja = find.byKey(const ValueKey('panel-acceso'));
    expect(
      tester.getBottomLeft(fondo).dy,
      greaterThan(tester.getTopLeft(hoja).dy),
    );
  });

  testWidgets('con letra al 150 % el bloque no se desborda', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrirLogin(tester, const Size(360, 800));

    expect(tester.takeException(), isNull);
    expect(cabecera, findsOneWidget);
  });

  testWidgets('con letra al 150 % en escritorio tampoco', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrirLogin(tester, const Size(1366, 768));

    expect(tester.takeException(), isNull);
  });

  testWidgets('el texto se lee aunque pase la ruta: el velo va encima de '
      'ella', (tester) async {
    for (final tamano in [const Size(360, 800), const Size(1366, 768)]) {
      await abrirLogin(tester, tamano);
      final fondo = tester.widget<FondoCabecera>(
        find.descendant(of: cabecera, matching: find.byType(FondoCabecera)),
      );
      expect(fondo.veloSobreRuta, isTrue);
      expect(
        find.descendant(
          of: cabecera,
          matching: find.byKey(const ValueKey('cabecera-velo')),
        ),
        findsOneWidget,
      );
    }
  });
}
