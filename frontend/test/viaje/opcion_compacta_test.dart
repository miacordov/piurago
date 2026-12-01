import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/features/routes/ruta_card.dart';
import 'package:piurago/features/viaje/opcion_viaje_card.dart';
import 'package:piurago/features/viaje/busqueda_viaje.dart';

import 'repositorio_prueba.dart';

OpcionViaje opcionDe(String empresa) => OpcionViaje(
  ruta: Ruta(
    idRuta: 16,
    codigo: 'RD-16',
    nombre: 'A.H. Nuevo Horizonte - Miraflores',
    empresa: empresa,
    tipoServicio: 'Regulada',
    frecuenciaMinutos: 10,
    pasaje: 2,
  ),
  sube: paraderoPrueba(1, 'Jr. Tambogrande', -5.2010),
  baja: paraderoPrueba(9, 'Open Plaza', -5.2190),
  metrosSubida: 420,
  metrosBajada: 190,
);

Future<void> mostrar(WidgetTester tester, Widget tarjeta) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(padding: const EdgeInsets.all(12), child: tarjeta),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Material materialDe(WidgetTester tester) => tester.widget<Material>(
  find
      .descendant(
        of: find.byType(OpcionViajeCard),
        matching: find.byType(Material),
      )
      .first,
);

void main() {
  const empresa = 'Nueva Alternativa';
  final rosado = ColoresDeEmpresa.de(empresa).fondo;

  testWidgets('sin elegir es corta: empresa, tiempo, pasaje y el recorrido; '
      'sin los detalles', (tester) async {
    await mostrar(tester, OpcionViajeCard(opcion: opcionDe(empresa)));

    expect(find.text(empresa), findsOneWidget);
    expect(find.text('S/ 2.00'), findsOneWidget);
    expect(find.text('RD-16'), findsOneWidget);
    for (final detalle in [
      'Regulada',
      'Sube en',
      'Baja en',
      'Espera',
      'En bus',
    ]) {
      expect(find.textContaining(detalle), findsNothing, reason: detalle);
    }
    expect(
      tester.getSize(find.byType(OpcionViajeCard)).height,
      lessThanOrEqualTo(150),
    );
  });

  testWidgets('al elegirla muestra dónde subir y bajar', (tester) async {
    await mostrar(
      tester,
      OpcionViajeCard(opcion: opcionDe(empresa), elegida: true),
    );

    expect(find.textContaining('Sube en Jr. Tambogrande'), findsOneWidget);
    expect(find.textContaining('Baja en'), findsOneWidget);
  });

  testWidgets('lleva un tinte muy ligero del color del bus y, elegida, el '
      'borde de ese color', (tester) async {
    await mostrar(
      tester,
      OpcionViajeCard(opcion: opcionDe(empresa), elegida: true),
    );

    final material = materialDe(tester);
    final fondo = material.color!;
    expect(fondo, isNot(AppColors.surface));
    expect(HSLColor.fromColor(fondo).lightness, greaterThan(0.9));
    expect(
      HSVColor.fromColor(fondo).hue,
      moreOrLessEquals(HSVColor.fromColor(rosado).hue, epsilon: 12),
    );
    final borde = material.shape! as RoundedRectangleBorder;
    expect(borde.side.color, rosado);
  });

  testWidgets('la línea del recorrido va en los colores de su bus', (
    tester,
  ) async {
    await mostrar(tester, OpcionViajeCard(opcion: opcionDe(empresa)));

    final chip = tester.widget<Container>(
      find.byKey(const ValueKey('chip-linea')),
    );
    expect((chip.decoration! as BoxDecoration).color, rosado);
  });
}
