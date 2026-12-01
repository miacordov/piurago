import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/app.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/features/map/cabecera_mapa.dart';
import 'package:piurago/features/shell/app_shell.dart';

import '../viaje/repositorio_prueba.dart';

const celular = Size(360, 800);
const escritorio = Size(1366, 768);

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
}

Color? fondo(WidgetTester tester, Finder finder) {
  final caja = tester.widget<Container>(
    find.descendant(of: finder, matching: find.byType(Container)).first,
  );
  return (caja.decoration as BoxDecoration?)?.color ?? caja.color;
}

Future<void> ir(WidgetTester tester, String seccion) async {
  await tester.tap(find.byKey(ValueKey('seccion-$seccion')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('en escritorio la barra lateral es índigo profundo y la '
      'superior índigo', (tester) async {
    await abrir(tester, escritorio);
    await ir(tester, 'Mapa');

    expect(tester.takeException(), isNull);
    expect(fondo(tester, find.byType(SideNav)), AppColors.panelLateral);
    expect(fondo(tester, find.byType(TopBar)), AppColors.primary);
  });

  testWidgets(
    'Líneas y Congestión abren con el mismo panel de mapa que Inicio',
    (tester) async {
      await abrir(tester, escritorio);

      for (final (seccion, titulo) in [
        ('Líneas', 'Líneas de transporte'),
        ('Congestión', 'Congestión en Piura'),
      ]) {
        await ir(tester, seccion);
        final banda = find.byKey(const ValueKey('banda-encabezado'));
        expect(banda, findsOneWidget, reason: seccion);
        // El mismo fondo que la cabecera de Inicio y del Login.
        final mapa = find.descendant(
          of: banda,
          matching: find.byType(FondoCabecera),
        );
        expect(mapa, findsOneWidget, reason: seccion);
        final f = tester.widget<FondoCabecera>(mapa);
        expect(f.mostrarTeselas, isFalse, reason: 'sigue a mostrarMapaBase');
        expect(f.veloSobreRuta, isTrue);
        expect(
          find.descendant(
            of: banda,
            matching: find.byKey(const ValueKey('atribucion-osm')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: banda, matching: find.text(titulo)),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('en el celular la barra de arriba también es índigo', (
    tester,
  ) async {
    await abrir(tester, celular);
    await ir(tester, 'Mapa');

    final barra = tester.widget<AppBar>(find.byType(AppBar));
    expect(barra.backgroundColor, AppColors.primary);
    expect(tester.takeException(), isNull);
  });

  testWidgets('los filtros de Líneas usan la fuente de la app', (tester) async {
    await abrir(tester, escritorio);
    await ir(tester, 'Líneas');

    final chip = tester.widget<ChoiceChip>(find.byType(ChoiceChip).first);
    expect(chip.labelStyle!.fontFamily, 'PlusJakartaSans');
  });

  for (final (nombre, tamano) in [
    ('celular', celular),
    ('escritorio', escritorio),
  ]) {
    testWidgets('en $nombre Líneas y Congestión no tienen la barra de arriba: '
        'la cuenta va encima del panel, como en Inicio', (tester) async {
      await abrir(tester, tamano);
      for (final seccion in ['Líneas', 'Congestión']) {
        await ir(tester, seccion);
        expect(find.byType(TopBar), findsNothing, reason: seccion);
        expect(find.byType(AppBar), findsNothing, reason: seccion);
        expect(find.text('Piura, Perú'), findsNothing, reason: seccion);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('banda-encabezado')),
            matching: find.byType(UserAvatar),
          ),
          findsOneWidget,
          reason: seccion,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  test('la barra lateral es de la familia del primario (tono 226° a 236°) '
      'y sus textos se leen (AA)', () {
    double tono(Color c) => HSLColor.fromColor(c).hue;
    double luz(Color c) => c.computeLuminance();
    double contraste(Color a, Color b) {
      final (x, y) = (luz(a), luz(b));
      return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
    }

    for (final c in [
      AppColors.panelLateral,
      AppColors.panelLateralTexto,
      AppColors.panelLateralEtiqueta,
    ]) {
      expect(tono(c), inInclusiveRange(226, 236), reason: '$c');
    }
    expect(
      contraste(AppColors.panelLateralTexto, AppColors.panelLateral),
      greaterThan(7),
    );
    expect(
      contraste(AppColors.panelLateralEtiqueta, AppColors.panelLateral),
      greaterThan(4.5),
    );
  });
}
