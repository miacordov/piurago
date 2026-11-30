import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/app.dart';
import 'package:piurago/core/routes.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/viajes/historial_viajes.dart';

import '../data/mi_trayecto_test.dart' show respuestaTrayecto;
import '../viaje/repositorio_prueba.dart';

const celular = Size(360, 800);
const tableta = Size(768, 1024);
const escritorio = Size(1366, 768);
final tamanos = ValueVariant<Size>({celular, tableta, escritorio});

final tarjeta = find.byKey(const ValueKey('mi-trayecto'));
final irAhora = find.byKey(const ValueKey('usar-mi-trayecto'));

AuthService sesion({String? email}) => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('token', email: email);

Future<void> abrirMapa(
  WidgetTester tester,
  AuthService auth, {
  Size tamano = escritorio,
  http.Response Function()? respuesta,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    PiuraGoApp(
      authService: auth,
      rutasRepository: RepositorioPrueba(),
      buscadorLugares: BuscadorFalso(),
      mostrarMapaBase: false,
      reloj: () => DateTime(2026, 12, 1, 6, 50),
      historialViajes: HistorialViajes(
        authService: auth,
        cliente: MockClient(
          (_) async => (respuesta ?? respuestaTrayecto)(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .pushReplacementNamed(AppRoutes.mapa);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'el registrado ve su trayecto de siempre con el consejo',
    (tester) async {
      await abrirMapa(
        tester,
        sesion(email: 'carla@correo.com'),
        tamano: tamanos.currentValue!,
      );

      expect(tester.takeException(), isNull);
      expect(tarjeta, findsOneWidget);
      expect(
        find.descendant(of: tarjeta, matching: find.text('Tu trayecto de siempre')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tarjeta, matching: find.text('Casa → UTP')),
        findsOneWidget,
      );
      expect(
        find.text(
          'A esta hora la RD-10 suele ir lenta. Sal a las 7:10 y toma la '
          'I-18: llegas 6 min antes.',
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(irAhora);
      expect(tester.getSize(irAhora).height, greaterThanOrEqualTo(44));
    },
    variant: tamanos,
  );

  testWidgets('"Ir ahora" llena la partida y el destino', (tester) async {
    await abrirMapa(tester, sesion(email: 'carla@correo.com'));

    await tester.ensureVisible(irAhora);
    await tester.pumpAndSettle();
    await tester.tap(irAhora);
    await tester.pumpAndSettle();

    Finder enResumen(String texto) => find.descendant(
      of: find.byKey(const ValueKey('resumen-viaje')),
      matching: find.textContaining(texto, findRichText: true),
    );
    expect(enResumen('Casa'), findsOneWidget);
    expect(enResumen('UTP'), findsOneWidget);
    expect(tarjeta, findsNothing);
  });

  testWidgets('sin trayecto aprendido no aparece nada', (tester) async {
    await abrirMapa(
      tester,
      sesion(email: 'carla@correo.com'),
      respuesta: () => http.Response('', 204),
    );

    expect(tarjeta, findsNothing);
  });

  testWidgets('el anónimo no ve la tarjeta', (tester) async {
    await abrirMapa(tester, sesion());

    expect(tarjeta, findsNothing);
  });
}
