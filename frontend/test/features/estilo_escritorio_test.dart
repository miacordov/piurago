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
  testWidgets('en escritorio la barra lateral es azul noche y la superior '
      'no es índigo plano', (tester) async {
    await abrir(tester, escritorio);
    await ir(tester, 'Mapa');

    expect(tester.takeException(), isNull);
    expect(fondo(tester, find.byType(SideNav)), AppColors.night);
    expect(
      find.descendant(
        of: find.byType(TopBar),
        matching: find.byType(DegradadoCabecera),
      ),
      findsOneWidget,
    );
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
          findsNothing,
        );
        expect(
          find.descendant(of: banda, matching: find.text(titulo)),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('en el celular la barra de arriba tiene el fondo del panel '
      'de Inicio', (tester) async {
    await abrir(tester, celular);
    await ir(tester, 'Mapa');

    final barra = tester.widget<AppBar>(find.byType(AppBar));
    expect(barra.backgroundColor, AppColors.primaryDark);
    // Solo el degradado del panel, sin mapa ni ruta.
    for (final (tipo, cuantos) in [
      (DegradadoCabecera, findsOneWidget),
      (FondoCabecera, findsNothing),
    ]) {
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.byType(tipo)),
        cuantos,
        reason: '$tipo',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('en escritorio la barra de arriba es más baja y lleva el '
      'degradado del panel de Inicio, sin mapa', (tester) async {
    await abrir(tester, escritorio);
    await ir(tester, 'Mapa');

    final barra = find.byType(TopBar);
    expect(tester.getSize(barra).height, lessThanOrEqualTo(60));
    expect(
      find.descendant(of: barra, matching: find.byType(DegradadoCabecera)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: barra, matching: find.byType(FondoCabecera)),
      findsNothing,
    );
    final caja = tester.widget<Container>(
      find.descendant(of: barra, matching: find.byType(Container)).first,
    );
    expect(
      (caja.decoration as BoxDecoration?)?.color,
      isNot(AppColors.primary),
    );
  });

  testWidgets('el logo de la barra lateral va centrado y más grande', (
    tester,
  ) async {
    await abrir(tester, escritorio);

    final lateral = tester.getRect(find.byType(SideNav));
    final logo = tester.getRect(
      find.descendant(
        of: find.byType(SideNav),
        matching: find.byKey(const ValueKey('logo-piurago')),
      ),
    );
    expect(logo.center.dx, moreOrLessEquals(lateral.center.dx, epsilon: 1));
    expect(logo.height, greaterThanOrEqualTo(50));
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
}
