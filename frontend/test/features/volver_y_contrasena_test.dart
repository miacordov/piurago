import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/app.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';

import '../viaje/repositorio_prueba.dart';

const celular = Size(360, 800);
const escritorio = Size(1366, 768);

final volver = find.byKey(const ValueKey('volver'));
final inicio = find.byKey(const ValueKey('inicio'));
Finder seccion(String nombre) => find.byKey(ValueKey('seccion-$nombre'));

Future<void> abrir(WidgetTester tester, {Size tamano = celular}) async {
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

Future<void> tocar(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('flecha de volver', () {
    testWidgets('de Inicio a Congestión, la flecha regresa a Inicio', (
      tester,
    ) async {
      await abrir(tester);
      expect(volver, findsNothing);

      await tocar(tester, find.byKey(const ValueKey('acceso-Congestión')));
      expect(inicio, findsNothing);
      expect(volver, findsOneWidget);

      await tocar(tester, volver);
      expect(inicio, findsOneWidget);
      expect(volver, findsNothing);
    });

    testWidgets('vuelve por cada sección visitada, en orden', (tester) async {
      await abrir(tester);

      await tocar(tester, seccion('Líneas'));
      await tocar(tester, seccion('Congestión'));
      await tocar(tester, seccion('Mapa'));
      expect(find.text('¿A dónde vas?'), findsOneWidget);

      await tocar(tester, volver);
      expect(find.text('Congestión en Piura'), findsOneWidget);
      await tocar(tester, volver);
      expect(find.text('Líneas de transporte'), findsOneWidget);
      await tocar(tester, volver);
      expect(inicio, findsOneWidget);
      expect(volver, findsNothing);
    });

    testWidgets('el botón atrás del celular también vuelve a la sección', (
      tester,
    ) async {
      await abrir(tester);
      await tocar(tester, seccion('Líneas'));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(inicio, findsOneWidget);
    });

    testWidgets('tocar Inicio en la barra empieza de nuevo', (tester) async {
      await abrir(tester);
      await tocar(tester, seccion('Líneas'));
      await tocar(tester, seccion('Inicio'));

      expect(inicio, findsOneWidget);
      expect(volver, findsNothing);
    });

    testWidgets('en escritorio la flecha va en la barra superior', (
      tester,
    ) async {
      await abrir(tester, tamano: escritorio);
      await tocar(tester, seccion('Congestión'));

      expect(volver, findsOneWidget);
      await tocar(tester, volver);
      expect(inicio, findsOneWidget);
    });
  });

  group('mostrar contraseña', () {
    final campo = find.byKey(const ValueKey('campo-contrasena'));
    final ojo = find.byKey(const ValueKey('ver-contrasena'));

    bool oculta(WidgetTester tester) => tester
        .widget<EditableText>(
          find.descendant(of: campo, matching: find.byType(EditableText)),
        )
        .obscureText;

    testWidgets('el ojo muestra y oculta lo que se escribió', (tester) async {
      tester.view.physicalSize = celular;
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
      await tester.enterText(campo, 'clave123');

      expect(oculta(tester), isTrue);
      expect(find.byTooltip('Mostrar contraseña'), findsOneWidget);

      await tester.ensureVisible(ojo);
      await tocar(tester, ojo);
      expect(oculta(tester), isFalse);
      expect(find.text('clave123'), findsOneWidget);
      expect(find.byTooltip('Ocultar contraseña'), findsOneWidget);

      await tocar(tester, ojo);
      expect(oculta(tester), isTrue);
    });
  });
}
