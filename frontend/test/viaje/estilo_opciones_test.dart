import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/features/viaje/opcion_viaje_card.dart';

import 'destacadas_test.dart' show opcion;

Future<void> mostrar(WidgetTester tester, Widget tarjeta) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: tarjeta)),
    ),
  );
}

ShapeBorder forma(WidgetTester tester) => tester
    .widget<Material>(
      find
          .descendant(
            of: find.byType(OpcionViajeCard),
            matching: find.byType(Material),
          )
          .first,
    )
    .shape!;

void main() {
  testWidgets('la opción elegida lleva un tinte ligero y el borde del color '
      'de su bus (índigo si no se conoce), con radio 22', (tester) async {
    await mostrar(
      tester,
      OpcionViajeCard(opcion: opcion('RD-02'), elegida: true),
    );

    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(OpcionViajeCard),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(material.color, isNot(AppColors.surface));
    expect(HSLColor.fromColor(material.color!).lightness, greaterThan(0.9));
    final borde = forma(tester) as RoundedRectangleBorder;
    expect(borde.borderRadius, BorderRadius.circular(22));
    expect(borde.side.color, AppColors.primary);
  });

  testWidgets('las otras opciones van sin borde, con sombra suave', (
    tester,
  ) async {
    await mostrar(tester, OpcionViajeCard(opcion: opcion('RD-02')));

    final borde = forma(tester) as RoundedRectangleBorder;
    expect(borde.side, BorderSide.none);
    expect(borde.borderRadius, BorderRadius.circular(22));
  });

  testWidgets('"Menos caminata" va en verde suave con texto oscuro', (
    tester,
  ) async {
    await mostrar(
      tester,
      OpcionViajeCard(opcion: opcion('RD-02'), destacada: 'Menos caminata'),
    );

    final etiqueta = tester.widget<Container>(
      find.byKey(const ValueKey('opcion-destacada')),
    );
    expect((etiqueta.decoration! as BoxDecoration).color, AppColors.greenTile);
    final texto = tester.widget<Text>(find.text('Menos caminata'));
    expect(texto.style!.color, const Color(0xFF00592E));
  });
}
