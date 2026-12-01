import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/app.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/core/theme/app_styles.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';

import '../viaje/repositorio_prueba.dart';

Future<void> abrirLogin(WidgetTester tester, Size tamano) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    PiuraGoApp(
      authService: AuthService(
        cliente: MockClient((_) async => http.Response('{}', 500)),
        almacen: AlmacenSesionMemoria(),
      ),
      rutasRepository: RepositorioPrueba(),
      mostrarMapaBase: false,
    ),
  );
  await tester.pumpAndSettle();
}

BoxDecoration decoracion(WidgetTester tester, String clave) =>
    tester.widget<Container>(find.byKey(ValueKey(clave))).decoration!
        as BoxDecoration;

void main() {
  testWidgets('en el celular el formulario va en un panel blanco redondeado', (
    tester,
  ) async {
    await abrirLogin(tester, const Size(360, 800));

    expect(tester.takeException(), isNull);
    final panel = decoracion(tester, 'panel-acceso');
    expect(panel.color, AppColors.surface);
    expect(
      panel.borderRadius,
      const BorderRadius.vertical(top: Radius.circular(30)),
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('panel-acceso')),
        matching: find.byKey(const ValueKey('campo-correo')),
      ),
      findsOneWidget,
    );
  });

  for (final tamano in [const Size(360, 800), const Size(1366, 768)]) {
    testWidgets('el logo de PiuraGo es la imagen oficial, centrado en la '
        'cabecera (${tamano.width.toInt()} px)', (tester) async {
      await abrirLogin(tester, tamano);

      final logo = find.byKey(const ValueKey('marca-piurago'));
      final imagen = tester.widget<Image>(logo);
      expect(
        (imagen.image as AssetImage).assetName,
        'assets/images/logo_piurago.png',
      );
      expect(imagen.semanticLabel, 'PiuraGo');
      final cabecera = tester.getRect(
        find.byKey(const ValueKey('login-cabecera')),
      );
      expect(
        tester.getCenter(logo).dx,
        moreOrLessEquals(cabecera.center.dx, epsilon: 1),
      );
    });

    testWidgets('el titular es pequeño: el protagonista es "Inicia sesión" '
        '(${tamano.width.toInt()} px)', (tester) async {
      await abrirLogin(tester, tamano);

      double tamanoDe(String texto) =>
          tester.widget<Text>(find.text(texto)).style!.fontSize!;
      final titular = tamanoDe('Tu ruta por Piura, más clara y más cerca.');
      expect(titular, lessThanOrEqualTo(18));
      expect(titular, lessThan(tamanoDe('Inicia sesión')));
    });
  }

  testWidgets('los 3 íconos de los beneficios van en celeste, no en ámbar', (
    tester,
  ) async {
    await abrirLogin(tester, const Size(1366, 768));

    final baldosas = tester
        .widgetList<BaldosaIcono>(find.byType(BaldosaIcono))
        .toList();
    expect(baldosas, hasLength(3));
    for (final b in baldosas) {
      expect(b.fondo, AppColors.primarySoft);
      expect(b.color, AppColors.primary);
    }
  });

  testWidgets('con letra grande el login no se desborda', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrirLogin(tester, const Size(360, 640));

    expect(tester.takeException(), isNull);
  });

  testWidgets('en escritorio el formulario va en una tarjeta blanca y el '
      'lado índigo cuenta qué ofrece la app', (tester) async {
    await abrirLogin(tester, const Size(1366, 768));

    expect(tester.takeException(), isNull);
    final tarjeta = decoracion(tester, 'tarjeta-acceso');
    expect(tarjeta.color, AppColors.surface);
    expect(tarjeta.boxShadow, isNotEmpty);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('tarjeta-acceso')),
        matching: find.byKey(const ValueKey('campo-correo')),
      ),
      findsOneWidget,
    );
    for (final texto in [
      'Buses en vivo',
      'La ruta más rápida',
      'Congestión por hora',
    ]) {
      expect(find.text(texto), findsOneWidget);
    }
  });

  for (final tamano in [const Size(360, 800), const Size(1366, 768)]) {
    testWidgets('el título va centrado y sin la etiqueta de bienvenida '
        '(${tamano.width.toInt()} px)', (tester) async {
      await abrirLogin(tester, tamano);

      expect(find.text('BIENVENIDO A PIURAGO'), findsNothing);
      expect(find.byKey(const ValueKey('bienvenida')), findsNothing);
      final centro = tester
          .getCenter(find.byKey(const ValueKey('campo-correo')))
          .dx;
      for (final texto in [
        find.text('Inicia sesión'),
        find.text('Consulta cómo llegar y cuándo pasará tu próxima combi.'),
      ]) {
        expect(tester.getCenter(texto).dx, closeTo(centro, 1));
      }
      expect(
        tester.widget<Text>(find.text('Inicia sesión')).textAlign,
        TextAlign.center,
      );
    });
  }

  testWidgets('"Piura" solo queda en el titular (el nombre va en el logo)', (
    tester,
  ) async {
    for (final tamano in [const Size(360, 800), const Size(1366, 768)]) {
      await abrirLogin(tester, tamano);
      final conPiura = [
        for (final t in tester.widgetList<Text>(find.byType(Text)))
          if ((t.data ?? '').toLowerCase().contains('piura')) t.data,
      ];
      expect(conPiura.toSet(), {'Tu ruta por Piura, más clara y más cerca.'});
    }
  });
}
