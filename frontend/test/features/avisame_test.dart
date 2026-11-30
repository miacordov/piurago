import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/app.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/features/viaje/avisame.dart';

import '../viaje/avisame_test.dart' show EtaFalso;
import '../viaje/repositorio_prueba.dart';
import 'planificar_viaje_test.dart' show clic, tarjeta, viajar;

const celular = Size(360, 800);
const tableta = Size(768, 1024);
const escritorio = Size(1366, 768);
final tamanos = ValueVariant<Size>({celular, tableta, escritorio});

final botonAvisame = find.byKey(const ValueKey('avisame'));
final banner = find.byKey(const ValueKey('banner-avisame'));

AuthService sesion({String? email}) => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('token', email: email);

Future<Avisame> abrirOpcion(
  WidgetTester tester,
  AuthService auth, {
  Size tamano = escritorio,
  List<int?> etas = const [9, 4],
  List<String>? avisos,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final avisame = Avisame(
    fuente: EtaFalso([...etas]),
    avisador: avisos?.add,
    intervalo: const Duration(days: 1),
    revisarAlIniciar: false,
  );
  addTearDown(avisame.dispose);
  await tester.pumpWidget(
    PiuraGoApp(
      authService: auth,
      rutasRepository: RepositorioPrueba(),
      buscadorLugares: BuscadorFalso(),
      mostrarMapaBase: false,
      reloj: () => DateTime(2026, 11, 30, 10),
      avisame: avisame,
    ),
  );
  await tester.pumpAndSettle();
  await continuarSinCuenta(tester);
  await irAPlanificar(tester);
  await viajar(tester, 'Hospital Sur', 'Mercado Central');
  return avisame;
}

void main() {
  testWidgets('el registrado pide el aviso y ve qué se vigila', (tester) async {
    final avisos = <String>[];
    final avisame = await abrirOpcion(
      tester,
      sesion(email: 'carla@correo.com'),
      tamano: tamanos.currentValue!,
      avisos: avisos,
    );

    expect(
      find.descendant(of: tarjeta('Línea A'), matching: botonAvisame),
      findsOneWidget,
    );
    await tester.ensureVisible(botonAvisame);
    expect(tester.getSize(botonAvisame).height, greaterThanOrEqualTo(44));
    await clic(tester, botonAvisame);
    expect(
      find.text('¿Cuánto tardas en llegar a Mercado Central?'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(ChoiceChip, '10 min'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Avisarme'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(avisame.estado, EstadoAvisame.vigilando);
    expect(avisame.minutosAviso, 10);
    expect(avisame.paradero!.nombre, 'Mercado Central');
    await tester.ensureVisible(banner);
    expect(
      find.descendant(
        of: banner,
        matching: find.text(
          'Te avisamos cuando tu A-01 esté a 10 min de Mercado Central',
        ),
      ),
      findsOneWidget,
    );

    await avisame.revisar(); // 9 min: con 10 de aviso, avisa
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: banner,
        matching: find.text('Tu A-01 llega en 9 min a Mercado Central: sal ya'),
      ),
      findsOneWidget,
    );
    expect(avisos, hasLength(1));
  }, variant: tamanos);

  testWidgets('"Dejar de avisar" quita el banner', (tester) async {
    final avisame = await abrirOpcion(
      tester,
      sesion(email: 'carla@correo.com'),
    );
    await clic(tester, botonAvisame);
    await tester.tap(find.widgetWithText(FilledButton, 'Avisarme'));
    await tester.pumpAndSettle();
    expect(avisame.minutosAviso, 5); // el valor por defecto

    await clic(tester, find.text('Dejar de avisar'));

    expect(avisame.estado, EstadoAvisame.inactivo);
    expect(banner, findsNothing);
  });

  testWidgets('el anónimo recibe la invitación', (tester) async {
    final avisame = await abrirOpcion(tester, sesion(), tamano: celular);

    await clic(tester, botonAvisame);

    expect(find.byKey(const ValueKey('invitacion-cuenta')), findsOneWidget);
    expect(
      find.text(
        'Crea tu cuenta gratis para que te avisemos cuando llegue tu combi',
      ),
      findsOneWidget,
    );
    expect(avisame.estado, EstadoAvisame.inactivo);
  });
}
