import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/app.dart';
import 'package:piurago/core/routes.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/features/map/cabecera_mapa.dart';
import 'package:piurago/features/shell/app_shell.dart';
import 'package:piurago/features/shell/shell_scaffold.dart';

import '../viaje/repositorio_prueba.dart';

const celular = Size(360, 800);
const tableta = Size(768, 1024);
const escritorio = Size(1366, 768);
final tamanos = ValueVariant<Size>({celular, tableta, escritorio});

void fijarPantalla(WidgetTester tester, Size tamano) {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> abrir(
  WidgetTester tester, {
  AuthService? auth,
  String ruta = AppRoutes.mapa,
  int? idRuta,
}) async {
  await tester.pumpWidget(
    PiuraGoApp(
      authService: auth,
      rutasRepository: RepositorioPrueba(),
      buscadorLugares: BuscadorFalso(),
      mostrarMapaBase: false,
    ),
  );
  await tester.pumpAndSettle();
  await continuarSinCuenta(tester);
  await irAPlanificar(tester);
  if (ruta != AppRoutes.mapa || idRuta != null) {
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushReplacementNamed(ruta, arguments: idRuta);
    await tester.pumpAndSettle();
  }
}

final campoHasta = find.byKey(const ValueKey('campo-hasta'));
final avatar = find.byKey(const ValueKey('avatar-cuenta'));

/// Botón de una sección en la barra inferior o en la lateral.
Finder seccion(String nombre) => find.byKey(ValueKey('seccion-$nombre'));

Future<void> clic(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  final gesto = await tester.startGesture(
    tester.getCenter(finder),
    kind: PointerDeviceKind.mouse,
  );
  await tester.pump(const Duration(milliseconds: 100));
  await gesto.up();
  await tester.pumpAndSettle();
}

AuthService authRegistrado() {
  final auth = AuthService(
    cliente: MockClient((_) async => http.Response('{}', 500)),
    almacen: AlmacenSesionMemoria(),
  );
  auth.establecerTokenManualmente('token', email: 'ana.torres@correo.com');
  return auth;
}

const creditoMapa = 'Mapas © OpenStreetMap contributors';

void main() {
  group('navegación', () {
    testWidgets('en el celular las secciones van en una barra inferior', (
      tester,
    ) async {
      fijarPantalla(tester, celular);
      await abrir(tester);

      expect(find.byType(BarraSecciones), findsOneWidget);
      expect(find.byType(Drawer), findsNothing);
      for (final nombre in [
        'Inicio',
        'Líneas',
        'Mapa',
        'Congestión',
        'Cuenta',
      ]) {
        expect(
          find.descendant(
            of: find.byType(BarraSecciones),
            matching: seccion(nombre),
          ),
          findsOneWidget,
        );
      }
      // Planificar viaje (Mapa) está marcado: la prueba ya pasó a él.
      expect(
        tester.getSemantics(seccion('Mapa')),
        isSemantics(label: 'Mapa: planificar viaje', isSelected: true),
      );
      // La barra superior sigue con el logo y la cuenta.
      expect(find.byType(BrandLogo), findsOneWidget);
      expect(avatar, findsOneWidget);
      // El logo nuevo, no el ícono de bus con "PiuraGo".
      expect(
        find.descendant(
          of: find.byType(BrandLogo),
          matching: find.byKey(const ValueKey('logo-piurago')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BrandLogo),
          matching: find.byIcon(Icons.directions_bus_rounded),
        ),
        findsNothing,
      );
      // La barra tiene el mismo fondo que el panel "Hola" de Inicio, no el
      // azul plano.
      final barra = tester.widget<AppBar>(find.byType(AppBar));
      expect(barra.backgroundColor, isNot(AppColors.primary));
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(DegradadoCabecera),
        ),
        findsOneWidget,
      );

      await tester.tap(seccion('Líneas'));
      await tester.pumpAndSettle();
      expect(find.text('Líneas de transporte'), findsOneWidget);
    });

    testWidgets('en pantallas anchas se mantiene la barra lateral', (
      tester,
    ) async {
      fijarPantalla(tester, escritorio);
      await abrir(tester);

      expect(find.byType(BarraSecciones), findsNothing);
      expect(find.byType(SideNav), findsOneWidget);
      expect(find.text('Empresas'), findsNothing);
      expect(seccion('Líneas'), findsOneWidget);
    });

    testWidgets('una búsqueda en curso sigue ahí al ir a Líneas y volver', (
      tester,
    ) async {
      fijarPantalla(tester, tamanos.currentValue!);
      await abrir(tester);

      await tester.enterText(campoHasta, 'Mercado Central');
      await tester.pumpAndSettle();
      await clic(
        tester,
        find.byKey(const ValueKey('sugerencia-Mercado Central')),
      );

      await tester.tap(seccion('Líneas'));
      await tester.pumpAndSettle();
      expect(find.text('Líneas de transporte'), findsOneWidget);

      await tester.tap(seccion('Mapa'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(campoHasta).controller!.text,
        'Mercado Central',
      );
    }, variant: tamanos);

    testWidgets('Ver en mapa desde Líneas abre esa línea', (tester) async {
      fijarPantalla(tester, tamanos.currentValue!);
      await abrir(tester, ruta: AppRoutes.rutas);

      final tarjeta = find.byKey(const ValueKey('ruta-2'));
      await tester.scrollUntilVisible(
        tarjeta,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // Que la tarjeta no quede debajo de la barra de navegación.
      await Scrollable.ensureVisible(tester.element(tarjeta), alignment: 0.3);
      await tester.pumpAndSettle();
      await tester.tap(tarjeta);
      await tester.pumpAndSettle();

      expect(find.text('RUTA SELECCIONADA'), findsOneWidget);
    }, variant: tamanos);
  });

  group('elementos que no hacían nada', () {
    testWidgets('el panel de la ruta no ofrece "Marcar como superada"', (
      tester,
    ) async {
      fijarPantalla(tester, escritorio);
      await abrir(tester, idRuta: 1);

      expect(find.text('RUTA SELECCIONADA'), findsOneWidget);
      expect(find.text('Marcar como superada'), findsNothing);
    });

    testWidgets('el login no ofrece accesos que no existen', (tester) async {
      fijarPantalla(tester, escritorio);
      await abrir(tester, ruta: AppRoutes.login);

      expect(find.text('Correo institucional'), findsNothing);
      expect(find.text('Cuenta de Google'), findsNothing);
      expect(find.text('o inicia sesión con:'), findsNothing);
    });

    testWidgets('"Piura, Perú" es una etiqueta sin flecha', (tester) async {
      fijarPantalla(tester, escritorio);
      await abrir(tester);
      // Inicio, Líneas y Congestión no tienen la barra superior: se mira
      // en Mapa.
      await tester.tap(find.byKey(const ValueKey('seccion-Mapa')));
      await tester.pumpAndSettle();

      expect(find.text('Piura, Perú'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TopBar),
          matching: find.byIcon(Icons.chevron_right),
        ),
        findsNothing,
      );
    });

    test('no queda el aviso de "próxima versión"', () {
      expect(File('lib/core/ui.dart').existsSync(), isFalse);
    });
  });

  group('cuenta', () {
    testWidgets('el pasajero anónimo ve su estado y puede iniciar sesión', (
      tester,
    ) async {
      fijarPantalla(tester, tamanos.currentValue!);
      await abrir(tester);

      expect(
        find.descendant(
          of: avatar,
          matching: find.byIcon(Icons.person_outline),
        ),
        findsOneWidget,
      );
      await tester.tap(avatar);
      await tester.pumpAndSettle();

      expect(find.text('Pasajero anónimo'), findsOneWidget);
      expect(find.text('Qué datos comparto'), findsOneWidget);
      expect(find.text('Cerrar sesión'), findsNothing);
      // El crédito del mapa vive aquí, discreto, en vez del botón ⓘ.
      expect(find.text(creditoMapa), findsOneWidget);
      if (tamanos.currentValue == celular) {
        expect(find.byType(BottomSheet), findsOneWidget);
      } else {
        expect(find.byType(BottomSheet), findsNothing);
      }

      await tester.tap(find.text('Iniciar sesión / Crear cuenta'));
      await tester.pumpAndSettle();
      expect(find.text('Inicia sesión'), findsOneWidget);
    }, variant: tamanos);

    testWidgets('el usuario registrado ve sus iniciales y su correo', (
      tester,
    ) async {
      fijarPantalla(tester, tamanos.currentValue!);
      await abrir(tester, auth: authRegistrado());

      expect(
        find.descendant(of: avatar, matching: find.text('AT')),
        findsOneWidget,
      );
      await tester.tap(avatar);
      await tester.pumpAndSettle();

      expect(find.text('ana.torres@correo.com'), findsOneWidget);
      expect(find.text('Cerrar sesión'), findsOneWidget);
      expect(find.text('Iniciar sesión / Crear cuenta'), findsNothing);
      expect(find.text(creditoMapa), findsOneWidget);
    }, variant: tamanos);

    testWidgets('cerrar sesión vuelve al login', (tester) async {
      fijarPantalla(tester, tamanos.currentValue!);
      final auth = authRegistrado();
      await abrir(tester, auth: auth, ruta: AppRoutes.rutas);
      expect(find.text('Líneas de transporte'), findsOneWidget);

      await tester.tap(avatar);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();

      expect(auth.esRegistrado, isFalse);
      expect(find.byKey(const ValueKey('campo-correo')), findsOneWidget);
      expect(avatar, findsNothing);
    }, variant: tamanos);

    test('las iniciales salen del correo', () {
      expect(inicialesDe('ana.torres@correo.com'), 'AT');
      expect(inicialesDe('luis_rojas@utp.edu.pe'), 'LR');
      expect(inicialesDe('maria@correo.com'), 'M');
    });

    test('AuthService avisa cuando cambia la sesión', () async {
      final auth = authRegistrado();
      var avisos = 0;
      auth.addListener(() => avisos++);
      await auth.cerrarSesion();
      expect(avisos, greaterThan(0));
    });
  });
}
