import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/app.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/viajes/historial_viajes.dart';

import '../data/mi_mes_test.dart' show respuestaMes;
import '../viaje/repositorio_prueba.dart';

const celular = Size(360, 800);
const tableta = Size(768, 1024);
const escritorio = Size(1366, 768);
final tamanos = ValueVariant<Size>({celular, tableta, escritorio});

AuthService sesion({String? email}) => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('token', email: email);

Future<List<String>> abrirTuMes(
  WidgetTester tester,
  AuthService auth, {
  Size tamano = escritorio,
  http.Response Function()? respuesta,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final compartidos = <String>[];
  await tester.pumpWidget(
    PiuraGoApp(
      authService: auth,
      rutasRepository: RepositorioPrueba(),
      buscadorLugares: BuscadorFalso(),
      mostrarMapaBase: false,
      historialViajes: HistorialViajes(
        authService: auth,
        cliente: MockClient(
          (r) async => r.url.path.endsWith('/mi-mes')
              ? (respuesta ?? respuestaMes)()
              : http.Response('', 204),
        ),
      ),
      compartirTexto: (t) async => compartidos.add(t),
    ),
  );
  await tester.pumpAndSettle();
  await continuarSinCuenta(tester);
  await irAPlanificar(tester);
  await tester.tap(find.byKey(const ValueKey('avatar-cuenta')));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Tu mes en PiuraGo'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Tu mes en PiuraGo'));
  await tester.pumpAndSettle();
  return compartidos;
}

void main() {
  testWidgets('el registrado ve su mes y lo comparte', (tester) async {
    final compartidos = await abrirTuMes(
      tester,
      sesion(email: 'carla@correo.com'),
      tamano: tamanos.currentValue!,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Tu noviembre en PiuraGo'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('viajes'), findsOneWidget);
    expect(find.text('7 h 50 min'), findsOneWidget);
    expect(find.text('en combi'), findsOneWidget);
    expect(find.text('90'), findsOneWidget);
    expect(find.text('Tu línea: RD-10'), findsOneWidget);
    expect(find.text('Tu destino más frecuente: UTP'), findsOneWidget);
    expect(find.text('6 viajes más que en octubre'), findsOneWidget);

    final compartir = find.byKey(const ValueKey('compartir-mi-mes'));
    await tester.ensureVisible(compartir);
    await tester.pumpAndSettle();
    expect(tester.getSize(compartir).height, greaterThanOrEqualTo(44));
    await tester.tap(compartir);
    await tester.pumpAndSettle();

    expect(
      compartidos.single,
      startsWith('Mi noviembre en PiuraGo: 18 viajes'),
    );
    // La hoja se cierra para que el aviso de "copiado" (o el menú) se vea.
    expect(find.text('Tu noviembre en PiuraGo'), findsNothing);
  }, variant: tamanos);

  testWidgets('sin viajes en el mes lo dice y no ofrece compartir', (
    tester,
  ) async {
    await abrirTuMes(
      tester,
      sesion(email: 'carla@correo.com'),
      respuesta: () => respuestaMes(
        '{"mes":"2026-11","viajes":0,"minutosABordo":0,"dias":0,"lineas":0,'
        '"viajesCompartidos":0,"puntos":0,"viajesMesAnterior":3}',
      ),
    );

    expect(
      find.text(
        'Este mes todavía no tienes viajes. Usa la guía de viaje y aparecerán aquí.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('compartir-mi-mes')), findsNothing);
  });

  testWidgets('si no carga, lo dice', (tester) async {
    await abrirTuMes(
      tester,
      sesion(email: 'carla@correo.com'),
      respuesta: () => http.Response('', 500),
    );

    expect(
      find.text('No pudimos cargar tu mes. Inténtalo de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('el anónimo recibe la invitación', (tester) async {
    await abrirTuMes(tester, sesion(), tamano: celular);

    expect(find.byKey(const ValueKey('invitacion-cuenta')), findsOneWidget);
    expect(
      find.text('Crea tu cuenta gratis para ver tu mes en PiuraGo'),
      findsOneWidget,
    );
  });
}
