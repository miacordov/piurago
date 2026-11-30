// Genera las capturas de docs/diseno/capturas-app/ (no forma parte de la
// suite). Uso, desde frontend/:
//   MATERIAL_FONTS=<flutter>/bin/cache/artifacts/material_fonts \
//     flutter test tool/capturas --update-goldens
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/app.dart';
import 'package:piurago/core/routes.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/features/viaje/planificador_viaje.dart';

import '../../test/viaje/repositorio_prueba.dart';
import 'fuentes.dart';

const celular = Size(360, 800);
const escritorio = Size(1366, 768);
const _destino = '../../../docs/diseno/capturas-app';

Future<void> abrir(
  WidgetTester tester,
  Size tamano, {
  String ruta = AppRoutes.mapa,
  AuthService? auth,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    PiuraGoApp(
      rutasRepository: RepositorioPrueba(),
      buscadorLugares: BuscadorFalso(),
      authService: auth,
      mostrarMapaBase: false,
      reloj: () => DateTime(2026, 11, 30, 10),
    ),
  );
  await tester.pumpAndSettle();
  if (ruta != AppRoutes.mapa) {
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushReplacementNamed(ruta);
    await tester.pumpAndSettle();
  }
}

/// Con sombras reales (las pruebas las cambian por un contorno negro).
Future<void> capturar(WidgetTester tester, String nombre) async {
  debugDisableShadows = false;
  try {
    for (final v in tester.binding.renderViews) {
      v.markNeedsPaint();
    }
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_destino/$nombre.png'),
    );
  } finally {
    debugDisableShadows = true;
  }
}

AuthService registrado() => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('t', email: 'ana.torres@correo.com');

void main() {
  setUpAll(() async {
    PlanificadorViaje.relojPorDefecto = () => DateTime(2026, 11, 30, 10);
    await cargarFuentes();
  });

  group('parte 8', () {
    testWidgets('mapa en el celular con barra inferior', (tester) async {
      await abrir(tester, celular);
      await capturar(tester, 'p8-celular-mapa-barra-inferior');
    });
    testWidgets('líneas en el celular', (tester) async {
      await abrir(tester, celular, ruta: AppRoutes.rutas);
      await capturar(tester, 'p8-celular-lineas');
    });
    testWidgets('cuenta anónima en el celular', (tester) async {
      await abrir(tester, celular);
      await tester.tap(find.byKey(const ValueKey('avatar-cuenta')));
      await tester.pumpAndSettle();
      await capturar(tester, 'p8-celular-cuenta-anonima');
    });
    testWidgets('cuenta registrada en escritorio', (tester) async {
      await abrir(tester, escritorio, auth: registrado());
      await tester.tap(find.byKey(const ValueKey('avatar-cuenta')));
      await tester.pumpAndSettle();
      await capturar(tester, 'p8-escritorio-cuenta-registrada');
    });
  });
}
