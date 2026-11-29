import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/core/theme/app_theme.dart';
import 'package:piurago/data/models/lugar.dart';
import 'package:piurago/features/viaje/planificador_viaje.dart';
import 'package:piurago/features/viaje/planificar_panel.dart';

import '../viaje/repositorio_prueba.dart';

Lugar lugar(PlanificadorViaje p, String nombre) =>
    p.catalogo.firstWhere((l) => l.nombre == nombre);

Future<PlanificadorViaje> planificadorABordo(RepositorioConGps repo) async {
  final p = PlanificadorViaje(repo);
  await p.cargar();
  p
    ..fijarDestino(lugar(p, 'Hospital Sur'))
    ..fijarOrigen(lugar(p, 'Mercado Central'))
    ..iniciarViaje()
    ..avanzarPaso()
    ..avanzarPaso();
  return p;
}

Future<void> montar(WidgetTester tester, PlanificadorViaje p) async {
  tester.view.physicalSize = const Size(1366, 768);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: PlanificarPanel(planificador: p)),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('a bordo aparece el interruptor de compartir, apagado por defecto', (
    tester,
  ) async {
    final p = await planificadorABordo(RepositorioConGps());
    await montar(tester, p);

    expect(find.textContaining('compartir mi ubicación'), findsOneWidget);
    expect(find.text('Compartiendo tu ubicación'), findsNothing);
    expect(p.compartiendo, isFalse);
  });

  testWidgets('al encender el interruptor se comparte y se ve el indicador', (
    tester,
  ) async {
    final p = await planificadorABordo(RepositorioConGps());
    await montar(tester, p);

    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(p.compartiendo, isTrue);
    expect(find.text('Compartiendo tu ubicación'), findsOneWidget);
  });

  testWidgets('al bajar, agradece por compartir', (tester) async {
    final repo = RepositorioConGps();
    final p = await planificadorABordo(repo);
    p.activarCompartir(true);
    p.usarUbicacionActual(const LatLng(-5.2100, -80.63));
    p.avanzarPaso(); // Ya bajé
    await montar(tester, p);

    expect(p.agradecerCompartir, isTrue);
    expect(find.textContaining('Gracias por compartir'), findsOneWidget);
  });
}
