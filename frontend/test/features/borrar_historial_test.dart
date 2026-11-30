import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/app.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/viajes/historial_viajes.dart';

import '../viaje/repositorio_prueba.dart';

const celular = Size(360, 800);
const escritorio = Size(1366, 768);
final tamanos = ValueVariant<Size>({celular, escritorio});

AuthService sesion({String? email}) => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('token', email: email);

Future<List<http.Request>> abrir(
  WidgetTester tester,
  AuthService auth, {
  Size tamano = escritorio,
  http.Response? respuesta,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final pedidos = <http.Request>[];
  await tester.pumpWidget(
    PiuraGoApp(
      authService: auth,
      rutasRepository: RepositorioPrueba(),
      buscadorLugares: BuscadorFalso(),
      mostrarMapaBase: false,
      historialViajes: HistorialViajes(
        authService: auth,
        cliente: MockClient((r) async {
          // Solo cuentan los borrados (el mapa también pide "Mi trayecto").
          if (r.method == 'DELETE') pedidos.add(r);
          return respuesta ?? http.Response('{"borrados":3}', 200);
        }),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await continuarSinCuenta(tester);
  await tester.tap(find.byKey(const ValueKey('avatar-cuenta')));
  await tester.pumpAndSettle();
  return pedidos;
}

void main() {
  testWidgets('con cuenta se puede borrar el historial, previa confirmación', (
    tester,
  ) async {
    final pedidos = await abrir(
      tester,
      sesion(email: 'carla@correo.com'),
      tamano: tamanos.currentValue!,
    );

    await tester.tap(find.text('Borrar mi historial de viajes'));
    await tester.pumpAndSettle();
    expect(find.text('¿Borrar tu historial de viajes?'), findsOneWidget);
    expect(pedidos, isEmpty);

    await tester.tap(find.widgetWithText(FilledButton, 'Borrar'));
    await tester.pumpAndSettle();

    expect(pedidos.single.method, 'DELETE');
    expect(find.text('Borramos 3 viajes de tu historial'), findsOneWidget);
  }, variant: tamanos);

  testWidgets('"Cancelar" no borra nada', (tester) async {
    final pedidos = await abrir(tester, sesion(email: 'carla@correo.com'));

    await tester.tap(find.text('Borrar mi historial de viajes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(pedidos, isEmpty);
  });

  testWidgets('si falla, lo dice', (tester) async {
    await abrir(
      tester,
      sesion(email: 'carla@correo.com'),
      respuesta: http.Response('', 500),
    );

    await tester.tap(find.text('Borrar mi historial de viajes'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Borrar'));
    await tester.pumpAndSettle();

    expect(
      find.text('No pudimos borrar tu historial. Inténtalo de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('el anónimo no tiene historial que borrar', (tester) async {
    await abrir(tester, sesion());

    expect(find.text('Borrar mi historial de viajes'), findsNothing);
  });

  testWidgets('"Qué datos comparto" explica el historial', (tester) async {
    await abrir(tester, sesion(email: 'carla@correo.com'));

    expect(
      find.textContaining('sin el recorrido GPS', findRichText: true),
      findsOneWidget,
    );
  });
}
