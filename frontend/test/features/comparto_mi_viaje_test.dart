import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/app.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/viajes/comparto_mi_viaje.dart';

import '../data/comparto_mi_viaje_test.dart' show BackendFalso, token;
import '../viaje/repositorio_prueba.dart';
import 'planificar_viaje_test.dart' show clic, viajar;

const celular = Size(360, 800);
const tableta = Size(768, 1024);
const escritorio = Size(1366, 768);
final tamanos = ValueVariant<Size>({celular, tableta, escritorio});

final botonCompartir = find.byKey(const ValueKey('compartir-viaje'));
final dejarDeCompartir = find.byKey(const ValueKey('dejar-de-compartir'));

AuthService sesion({String? email}) => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('token', email: email);

Future<(BackendFalso, List<String>)> enLaGuia(
  WidgetTester tester,
  AuthService auth, {
  Size tamano = escritorio,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final backend = BackendFalso();
  final compartidos = <String>[];
  final comparte = ComparteMiViaje(
    cliente: backend.cliente,
    baseUrl: Uri.parse('https://api.test'),
    authService: auth,
  );
  addTearDown(comparte.dispose);
  await tester.pumpWidget(
    PiuraGoApp(
      authService: auth,
      rutasRepository: RepositorioPrueba(),
      buscadorLugares: BuscadorFalso(),
      mostrarMapaBase: false,
      reloj: () => DateTime(2026, 11, 30, 10),
      comparteMiViaje: comparte,
      compartirTexto: (texto) async => compartidos.add(texto),
    ),
  );
  await tester.pumpAndSettle();
  await continuarSinCuenta(tester);
  await irAPlanificar(tester);
  await viajar(tester, 'Hospital Sur', 'Mercado Central');
  await clic(tester, find.text('Iniciar viaje'));
  return (backend, compartidos);
}

void main() {
  testWidgets(
    'en la guía se comparte el enlace y se puede dejar de compartir',
    (tester) async {
      final (backend, compartidos) = await enLaGuia(
        tester,
        sesion(email: 'carla@correo.com'),
        tamano: tamanos.currentValue!,
      );

      await tester.ensureVisible(botonCompartir);
      expect(tester.getSize(botonCompartir).height, greaterThanOrEqualTo(44));
      await clic(tester, botonCompartir);

      expect(tester.takeException(), isNull);
      expect(compartidos, [
        'Sigue mi viaje a Hospital Sur en PiuraGo: https://api.test/v/$token',
      ]);
      expect(find.text('Compartiendo tu viaje'), findsOneWidget);
      expect(
        find.text('Quien tenga el enlace ve por dónde vas hasta que llegues.'),
        findsOneWidget,
      );

      await clic(tester, dejarDeCompartir);

      expect(backend.de('DELETE'), hasLength(1));
      expect(find.text('Compartiendo tu viaje'), findsNothing);
      expect(botonCompartir, findsOneWidget);
    },
    variant: tamanos,
  );

  testWidgets('salir del viaje deja de compartir', (tester) async {
    final (backend, _) = await enLaGuia(
      tester,
      sesion(email: 'carla@correo.com'),
    );
    await clic(tester, botonCompartir);

    await clic(tester, find.text('Salir del viaje'));

    expect(backend.de('DELETE'), hasLength(1));
  });

  testWidgets('si no se pudo crear el enlace, lo dice', (tester) async {
    final (backend, compartidos) = await enLaGuia(
      tester,
      sesion(email: 'carla@correo.com'),
    );
    backend.fallarAlCrear = true;

    await clic(tester, botonCompartir);

    expect(compartidos, isEmpty);
    expect(
      find.text('No pudimos crear el enlace. Inténtalo de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('el anónimo recibe la invitación', (tester) async {
    final (backend, _) = await enLaGuia(tester, sesion(), tamano: celular);

    await clic(tester, botonCompartir);

    expect(find.byKey(const ValueKey('invitacion-cuenta')), findsOneWidget);
    expect(
      find.text('Crea tu cuenta gratis para que tu familia vea por dónde vas'),
      findsOneWidget,
    );
    expect(backend.pedidos, isEmpty);
  });
}
