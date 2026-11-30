import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/app.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/viajes/historial_viajes.dart';

import '../data/aporte_test.dart' show cuerpo;
import '../viaje/repositorio_prueba.dart';

const celular = Size(360, 800);
const tableta = Size(768, 1024);
const escritorio = Size(1366, 768);
final tamanos = ValueVariant<Size>({celular, tableta, escritorio});

AuthService sesion({String? email}) => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('token', email: email);

Future<void> abrirMenu(
  WidgetTester tester,
  AuthService auth, {
  Size tamano = escritorio,
  http.Response? respuesta,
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
      historialViajes: HistorialViajes(
        authService: auth,
        cliente: MockClient(
          (_) async =>
              respuesta ??
              http.Response(
                cuerpo,
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await continuarSinCuenta(tester);
  await irAPlanificar(tester);
  await tester.tap(find.byKey(const ValueKey('avatar-cuenta')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el registrado ve sus puntos y el avance de cada insignia', (
    tester,
  ) async {
    await abrirMenu(
      tester,
      sesion(email: 'carla@correo.com'),
      tamano: tamanos.currentValue!,
    );

    await tester.tap(find.text('Mis insignias'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('40 puntos'), findsOneWidget);
    expect(find.text('4 viajes compartiendo tu ubicación'), findsOneWidget);
    expect(find.text('Primer aporte'), findsOneWidget);
    expect(find.text('Guía de la RD-10'), findsOneWidget);
    expect(find.text('4 de 10'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('insignia-PRIMER_APORTE-obtenida')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('insignia-GUIA_DE_LINEA-obtenida')),
      findsNothing,
    );
    // Nada de ranking: solo lo suyo.
    expect(find.textContaining('ranking'), findsNothing);
  }, variant: tamanos);

  testWidgets('cada insignia se lee con el lector de pantalla', (tester) async {
    final semantica = tester.ensureSemantics();
    await abrirMenu(tester, sesion(email: 'carla@correo.com'));
    await tester.tap(find.text('Mis insignias'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Primer aporte: obtenida'), findsOneWidget);
    expect(find.bySemanticsLabel('Guía de la RD-10: 4 de 10'), findsOneWidget);
    semantica.dispose();
  });

  testWidgets('si no carga, lo dice', (tester) async {
    await abrirMenu(
      tester,
      sesion(email: 'carla@correo.com'),
      respuesta: http.Response('', 500),
    );
    await tester.tap(find.text('Mis insignias'));
    await tester.pumpAndSettle();

    expect(
      find.text('No pudimos cargar tus insignias. Inténtalo de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('el anónimo recibe la invitación a crear cuenta', (tester) async {
    await abrirMenu(tester, sesion(), tamano: celular);

    await tester.tap(find.text('Mis insignias'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('invitacion-cuenta')), findsOneWidget);
    expect(
      find.text(
        'Crea tu cuenta gratis para ganar insignias cuando compartes tus viajes',
      ),
      findsOneWidget,
    );
  });
}
