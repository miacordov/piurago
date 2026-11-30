import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/app.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';

import '../viaje/repositorio_prueba.dart';

const celular = Size(360, 800);
const tableta = Size(768, 1024);
const escritorio = Size(1366, 768);
final tamanos = ValueVariant<Size>({celular, tableta, escritorio});

final campoCorreo = find.byKey(const ValueKey('campo-correo'));
final avatar = find.byKey(const ValueKey('avatar-cuenta'));

AuthService sesion({String? token, String? email}) {
  final auth = AuthService(
    cliente: MockClient(
      (_) async => http.Response('{"token":"token-anonimo"}', 200),
    ),
    almacen: AlmacenSesionMemoria(),
  );
  if (token != null) auth.establecerTokenManualmente(token, email: email);
  return auth;
}

Future<void> abrirApp(
  WidgetTester tester,
  AuthService auth, {
  Size tamano = escritorio,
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
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sin sesión, lo primero que se ve es el login', (tester) async {
    await abrirApp(tester, sesion(), tamano: tamanos.currentValue!);

    expect(tester.takeException(), isNull);
    expect(find.text('BIENVENIDO A PIURAGO'), findsOneWidget);
    expect(campoCorreo, findsOneWidget);
    expect(avatar, findsNothing);
  }, variant: tamanos);

  testWidgets('el anónimo de antes también ve el login primero', (
    tester,
  ) async {
    await abrirApp(tester, sesion(token: 'token-anonimo'));

    expect(campoCorreo, findsOneWidget);
  });

  testWidgets('con la sesión registrada guardada entra directo al mapa', (
    tester,
  ) async {
    await abrirApp(
      tester,
      sesion(token: 'token-carla', email: 'carla.ruiz@correo.com'),
    );

    expect(campoCorreo, findsNothing);
    expect(avatar, findsOneWidget);
  });

  testWidgets('"Continuar como pasajero anónimo" lleva al mapa', (
    tester,
  ) async {
    await abrirApp(tester, sesion(), tamano: celular);

    await tester.ensureVisible(find.text('Continuar como pasajero anónimo'));
    await tester.tap(find.text('Continuar como pasajero anónimo'));
    await tester.pumpAndSettle();

    expect(campoCorreo, findsNothing);
    expect(avatar, findsOneWidget);
  });

  testWidgets('al cerrar sesión vuelve al login', (tester) async {
    final auth = sesion(token: 'token-carla', email: 'carla.ruiz@correo.com');
    await abrirApp(tester, auth);

    await tester.tap(avatar);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cerrar sesión'));
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(auth.esRegistrado, isFalse);
    expect(campoCorreo, findsOneWidget);
    expect(avatar, findsNothing);
  });

  testWidgets('aunque el navegador abra en /mapa, sin sesión sale el login', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/mapa';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

    await abrirApp(tester, sesion());

    expect(campoCorreo, findsOneWidget);
    expect(avatar, findsNothing);
  });

  testWidgets('con sesión registrada respeta la sección de la dirección', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/rutas';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

    await abrirApp(
      tester,
      sesion(token: 'token-carla', email: 'carla.ruiz@correo.com'),
    );

    expect(campoCorreo, findsNothing);
    expect(find.text('Líneas de transporte'), findsOneWidget);
  });
}
