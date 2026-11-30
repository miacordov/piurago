import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/app.dart';
import 'package:piurago/core/theme/app_colors.dart';

import 'repositorio_prueba.dart';

Future<void> abrir(WidgetTester tester, Size tamano) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    PiuraGoApp(
      rutasRepository: RepositorioPrueba(),
      buscadorLugares: BuscadorFalso(),
      mostrarMapaBase: false,
    ),
  );
  await tester.pumpAndSettle();
  await continuarSinCuenta(tester);
  await irAPlanificar(tester);
}

void main() {
  for (final (nombre, tamano) in [
    ('celular', const Size(400, 860)),
    ('escritorio', const Size(1366, 768)),
  ]) {
    testWidgets('en $nombre los campos van en una tarjeta con el recorrido '
        'marcado', (tester) async {
      await abrir(tester, tamano);

      expect(tester.takeException(), isNull);
      final tarjeta = find.byKey(const ValueKey('tarjeta-campos'));
      final caja =
          tester.widget<Container>(tarjeta).decoration! as BoxDecoration;
      expect(caja.color, AppColors.surface);
      expect(caja.boxShadow, isNotEmpty);
      for (final clave in ['campo-hasta', 'campo-desde', 'marca-recorrido']) {
        expect(
          find.descendant(of: tarjeta, matching: find.byKey(ValueKey(clave))),
          findsOneWidget,
          reason: clave,
        );
      }
    });
  }

  testWidgets('el botón de intercambiar es una baldosa índigo', (tester) async {
    await abrir(tester, const Size(400, 860));

    final boton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.swap_vert_rounded),
    );
    expect(boton.style!.backgroundColor!.resolve({}), AppColors.indigoTile);
  });

  testWidgets('los destinos rápidos llevan el ícono en ámbar', (tester) async {
    await abrir(tester, const Size(400, 860));

    final ficha = find.byKey(const ValueKey('frecuente-Mercado Central'));
    final icono = tester.widget<Icon>(
      find.descendant(of: ficha, matching: find.byType(Icon)),
    );
    expect(icono.color, AppColors.accentText);
  });
}
