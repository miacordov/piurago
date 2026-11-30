import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/core/routes.dart';
import 'package:piurago/core/theme/app_theme.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/features/congestion/congestion_page.dart';
import 'package:piurago/features/shell/navegacion_app.dart';

import 'congestion_honesta_test.dart'
    show celular, escritorio, reloj, resumen, tamanos;
import 'congestion_page_test.dart' show GuardadorDePrueba, RepoConCongestion;

AuthService cuenta({String? email}) {
  final auth = AuthService(
    cliente: MockClient((_) async => http.Response('{}', 500)),
    almacen: AlmacenSesionMemoria(),
  );
  auth.establecerTokenManualmente('token', email: email);
  return auth;
}

/// Abre Congestión con la sesión de [auth] (un anónimo si no tiene email).
Future<List<String?>> abrir(
  WidgetTester tester,
  RepoConCongestion repo,
  AuthService auth, {
  Size tamano = escritorio,
  GuardadorDePrueba? guardador,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final rutas = <String?>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => AlcanceCuenta(notifier: auth, child: child!),
      home: CongestionPage(
        repository: repo,
        reloj: reloj,
        guardador: guardador,
      ),
      navigatorObservers: [_Rutas(rutas)],
    ),
  );
  await tester.pumpAndSettle();
  rutas.clear(); // la pantalla inicial
  return rutas;
}

/// Anota el nombre de cada pantalla que se abre (la de la cuenta es '/').
class _Rutas extends NavigatorObserver {
  _Rutas(this.nombres);

  final List<String?> nombres;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) nombres.add(route.settings.name);
  }
}

Future<void> tocar(WidgetTester tester, Finder boton) async {
  await tester.ensureVisible(boton);
  await tester.pumpAndSettle();
  await tester.tap(boton);
  await tester.pumpAndSettle();
}

void main() {
  group('anónimo', () {
    testWidgets('ve la congestión de ahora y la franja en curso sin candado', (
      tester,
    ) async {
      final repo = RepoConCongestion((_) => resumen());
      await abrir(tester, repo, cuenta(), tamano: tamanos.currentValue!);

      expect(tester.takeException(), isNull);
      expect(find.text('Tránsito en las líneas con datos'), findsOneWidget);
      // Martes 7:30: la mañana es la franja en curso y se puede ver.
      await tocar(tester, find.byKey(const Key('pestana-MANANA_PICO')));
      expect(repo.pedidas, [null, 'MANANA_PICO']);
      expect(find.byKey(const Key('invitacion-cuenta')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('pestana-MANANA_PICO')),
          matching: find.byIcon(Icons.lock_outline),
        ),
        findsNothing,
      );
    }, variant: tamanos);

    testWidgets(
      'las otras franjas tienen candado e invitan a crear la cuenta',
      (tester) async {
        final repo = RepoConCongestion((_) => resumen());
        final rutas = await abrir(
          tester,
          repo,
          cuenta(),
          tamano: tamanos.currentValue!,
        );

        for (final clave in ['MEDIO_DIA', 'TARDE_PICO', 'NOCHE']) {
          expect(
            find.descendant(
              of: find.byKey(Key('pestana-$clave')),
              matching: find.byIcon(Icons.lock_outline),
            ),
            findsOneWidget,
          );
        }
        await tocar(tester, find.byKey(const Key('pestana-TARDE_PICO')));

        // No se pide la franja: se invita a registrarse.
        expect(repo.pedidas, [null]);
        expect(find.byKey(const Key('invitacion-cuenta')), findsOneWidget);
        expect(
          find.text('Crea tu cuenta gratis para ver cómo estará más tarde'),
          findsOneWidget,
        );
        final crear = find.text('Crear cuenta gratis');
        expect(
          tester
              .getSize(
                find.ancestor(of: crear, matching: find.byType(FilledButton)),
              )
              .height,
          greaterThanOrEqualTo(44),
        );
        await tester.tap(crear);
        await tester.pumpAndSettle();
        expect(rutas, [AppRoutes.login]);
      },
      variant: tamanos,
    );

    testWidgets('"Ahora no" cierra la invitación', (tester) async {
      final repo = RepoConCongestion((_) => resumen());
      await abrir(tester, repo, cuenta(), tamano: celular);

      await tocar(tester, find.byKey(const Key('pestana-NOCHE')));
      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('invitacion-cuenta')), findsNothing);
      expect(repo.pedidas, [null]);
    });

    testWidgets('el Excel también invita a crear la cuenta', (tester) async {
      final guardador = GuardadorDePrueba();
      await abrir(
        tester,
        RepoConCongestion((_) => resumen()),
        cuenta(),
        guardador: guardador,
      );

      await tocar(tester, find.text('Exportar a Excel'));

      expect(guardador.bytes, isNull);
      expect(
        find.text(
          'Crea tu cuenta gratis para descargar la congestión en Excel',
        ),
        findsOneWidget,
      );
    });

    testWidgets('el candado se lee con el lector de pantalla', (tester) async {
      final semantica = tester.ensureSemantics();
      await abrir(tester, RepoConCongestion((_) => resumen()), cuenta());

      expect(
        find.bySemanticsLabel(RegExp('Tarde.*requiere cuenta')),
        findsOneWidget,
      );
      semantica.dispose();
    });
  });

  group('registrado', () {
    testWidgets('ve todas las franjas y exporta sin invitaciones', (
      tester,
    ) async {
      final repo = RepoConCongestion((_) => resumen());
      final guardador = GuardadorDePrueba();
      await abrir(
        tester,
        repo,
        cuenta(email: 'carla.ruiz@correo.com'),
        guardador: guardador,
      );

      expect(find.byIcon(Icons.lock_outline), findsNothing);
      await tocar(tester, find.byKey(const Key('pestana-TARDE_PICO')));
      expect(repo.pedidas, [null, 'TARDE_PICO']);
      await tocar(tester, find.text('Exportar a Excel'));
      expect(guardador.bytes, isNotNull);
      expect(find.byKey(const Key('invitacion-cuenta')), findsNothing);
    });

    testWidgets('al iniciar sesión se quitan los candados', (tester) async {
      final auth = cuenta();
      await abrir(tester, RepoConCongestion((_) => resumen()), auth);
      expect(find.byIcon(Icons.lock_outline), findsWidgets);

      auth.establecerTokenManualmente('otro', email: 'carla.ruiz@correo.com');
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.lock_outline), findsNothing);
    });
  });
}
