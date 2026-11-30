import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/app.dart';
import 'package:piurago/core/routes.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/lugares/mis_lugares.dart';
import 'package:piurago/data/models/lugar.dart';

import '../data/mis_lugares_test.dart' show CuentaFalsa, anonimo, casaPos;
import '../viaje/repositorio_prueba.dart';
import 'planificar_viaje_test.dart'
    show campoDesde, campoHasta, clic, elegir, esperarBusqueda, sugerencia, textoDe;

const celular = Size(360, 800);
const tableta = Size(768, 1024);
const escritorio = Size(1366, 768);
final tamanos = ValueVariant<Size>({celular, tableta, escritorio});

Finder miLugar(String nombre) => find.byKey(ValueKey('mi-lugar-$nombre'));

Future<MisLugares> misLugares({
  AuthService? auth,
  List<(String, TipoLugarGuardado)> guardados = const [],
}) async {
  final mis = MisLugares(
    local: MisLugaresLocales(AlmacenSesionMemoria()),
    cuenta: CuentaFalsa(),
    authService: auth,
  );
  await mis.cargar();
  for (final (nombre, tipo) in guardados) {
    await mis.guardar(nombre, tipo, casaPos);
  }
  return mis;
}

Future<void> abrirMapa(
  WidgetTester tester,
  MisLugares mis, {
  Size tamano = escritorio,
  AuthService? auth,
  BuscadorFalso? buscador,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    PiuraGoApp(
      rutasRepository: RepositorioPrueba(),
      buscadorLugares: buscador ?? BuscadorFalso(),
      mostrarMapaBase: false,
      authService: auth,
      misLugares: mis,
      reloj: () => DateTime(2026, 11, 30, 10),
    ),
  );
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .pushReplacementNamed(AppRoutes.mapa);
  await tester.pumpAndSettle();
}

/// Busca un viaje a la Clínica del Sur desde el Mercado Central.
Future<void> viajarALaClinica(WidgetTester tester, BuscadorFalso buscador) async {
  await tester.enterText(campoHasta, 'clinica');
  await esperarBusqueda(tester);
  await clic(tester, sugerencia('Clínica del Sur'));
  await elegir(tester, campoDesde, 'merc', 'Mercado Central');
}

BuscadorFalso buscadorConClinica() => BuscadorFalso()
  ..respuestas['clinica'] = Future.value([
    const Lugar('Clínica del Sur', LatLng(-5.2185, -80.63)),
  ]);

Future<void> guardarComo(
  WidgetTester tester,
  String tipo, {
  String? nombre,
}) async {
  await clic(tester, find.byKey(const ValueKey('guardar-destino')));
  await tester.tap(find.widgetWithText(ChoiceChip, tipo));
  await tester.pumpAndSettle();
  if (nombre != null) {
    await tester.enterText(find.byKey(const ValueKey('nombre-lugar')), nombre);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Mis lugares va arriba de los destinos rápidos y lleva al destino',
    (tester) async {
      final mis = await tester.runAsync(
        () => misLugares(
          guardados: [
            ('Gimnasio', TipoLugarGuardado.otro),
            ('Casa', TipoLugarGuardado.casa),
          ],
        ),
      );
      await abrirMapa(tester, mis!, tamano: tamanos.currentValue!);

      expect(tester.takeException(), isNull);
      expect(find.text('Mis lugares'), findsOneWidget);
      expect(
        tester.getTopLeft(miLugar('Casa')).dy,
        lessThan(tester.getTopLeft(find.text('Destinos rápidos')).dy),
      );
      // Casa va primero.
      expect(
        tester.getTopLeft(miLugar('Casa')).dx,
        lessThan(tester.getTopLeft(miLugar('Gimnasio')).dx),
      );
      expect(tester.getSize(miLugar('Casa')).height, greaterThanOrEqualTo(44));

      await clic(tester, miLugar('Casa'));

      expect(textoDe(tester, campoHasta), 'Casa');
    },
    variant: tamanos,
  );

  testWidgets('sin lugares guardados no aparece la sección', (tester) async {
    final mis = await tester.runAsync(misLugares);
    await abrirMapa(tester, mis!);

    expect(find.text('Mis lugares'), findsNothing);
    expect(find.text('Destinos rápidos'), findsOneWidget);
  });

  group('guardar el destino', () {
    testWidgets(
      'el anónimo lo guarda en el dispositivo y se le invita a la cuenta',
      (tester) async {
        final buscador = buscadorConClinica();
        final mis = await tester.runAsync(misLugares);
        await abrirMapa(tester, mis!, buscador: buscador);
        await viajarALaClinica(tester, buscador);

        await guardarComo(tester, 'Casa');

        expect(mis.lugares.single.nombre, 'Casa');
        expect(mis.lugares.single.tipo, TipoLugarGuardado.casa);
        expect(mis.lugares.single.posicion, const LatLng(-5.2185, -80.63));
        expect(find.text('Guardado en este dispositivo'), findsOneWidget);

        await tester.tap(find.text('Guardar en mi cuenta'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Crea tu cuenta gratis para tener tus lugares en el celular y en la web',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('con "Otro" se le pone nombre propio', (tester) async {
      final buscador = buscadorConClinica();
      final mis = await tester.runAsync(misLugares);
      await abrirMapa(tester, mis!, buscador: buscador, tamano: celular);
      await viajarALaClinica(tester, buscador);

      await clic(tester, find.byKey(const ValueKey('guardar-destino')));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Otro'));
      await tester.pumpAndSettle();
      // Propone el nombre del lugar; sin nombre no se puede guardar.
      final nombre = find.byKey(const ValueKey('nombre-lugar'));
      expect(textoDe(tester, nombre), 'Clínica del Sur');
      await tester.enterText(nombre, '   ');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar'))
            .onPressed,
        isNull,
      );
      await tester.enterText(nombre, 'Clínica de mamá');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();

      expect(mis.lugares.single.nombre, 'Clínica de mamá');
      expect(mis.lugares.single.tipo, TipoLugarGuardado.otro);
    });

    testWidgets('el registrado lo guarda en su cuenta', (tester) async {
      final auth = anonimo()
        ..establecerTokenManualmente('t', email: 'carla@correo.com');
      final buscador = buscadorConClinica();
      final mis = await tester.runAsync(() => misLugares(auth: auth));
      await abrirMapa(tester, mis!, auth: auth, buscador: buscador);
      await viajarALaClinica(tester, buscador);

      await guardarComo(tester, 'Estudio');

      expect(mis.enCuenta, isTrue);
      expect(mis.lugares.single.tipo, TipoLugarGuardado.estudio);
      expect(find.text('Guardado en tu cuenta'), findsOneWidget);
      expect(find.text('Guardar en mi cuenta'), findsNothing);
    });
  });

  testWidgets('mantener presionado un lugar permite borrarlo', (tester) async {
    final mis = await tester.runAsync(
      () => misLugares(guardados: [('Casa', TipoLugarGuardado.casa)]),
    );
    await abrirMapa(tester, mis!);

    await tester.longPress(miLugar('Casa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Borrar "Casa"'));
    await tester.pumpAndSettle();

    expect(mis.lugares, isEmpty);
    expect(find.text('Mis lugares'), findsNothing);
  });
}
