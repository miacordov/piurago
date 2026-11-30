import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/features/map/ruta_map.dart';

import '../viaje/repositorio_prueba.dart';

void main() {
  final sube = paraderoPrueba(1, 'Sube', -5.19);
  final medio = paraderoPrueba(2, 'Medio', -5.185);
  final baja = paraderoPrueba(3, 'Baja', -5.18);

  Future<List<Polyline>> abrir(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RutaMap(
            paraderos: [sube, medio, baja],
            paraderosDestacados: [sube, baja],
            estiloTrazo: EstiloTrazo.viaje,
            mostrarTeselas: false,
            trazado: const [LatLng(-5.19, -80.63), LatLng(-5.18, -80.63)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return [
      for (final capa in tester.widgetList<PolylineLayer>(
        find.byType(PolylineLayer),
      ))
        ...capa.polylines,
    ];
  }

  testWidgets('en el viaje la línea es índigo y delgada, sin borde grueso', (
    tester,
  ) async {
    final lineas = await abrir(tester);

    final indigo = lineas.singleWhere((l) => l.color == AppColors.primary);
    expect(indigo.strokeWidth, lessThanOrEqualTo(6));
    expect(indigo.pattern, const StrokePattern.solid());
    expect(lineas.where((l) => l.color == AppColors.trazoRuta), isEmpty);
    expect(lineas.where((l) => l.strokeWidth > indigo.strokeWidth), isEmpty);
  });

  testWidgets('los paraderos del camino son puntos chicos; subida y bajada '
      'se destacan', (tester) async {
    await abrir(tester);

    expect(find.byKey(const ValueKey('paradero-intermedio')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('paradero-intermedio'))).width,
      lessThanOrEqualTo(14),
    );
    expect(find.byIcon(Icons.directions_bus), findsNWidgets(2));
  });

  test('la línea de un tramo extra usa el mismo estilo', () {
    final linea = RutaMap.lineaDeViaje(const [
      LatLng(-5.19, -80.63),
      LatLng(-5.18, -80.63),
    ]);
    expect(linea.color, AppColors.primary);
    expect(linea.strokeWidth, lessThanOrEqualTo(6));
  });
}
