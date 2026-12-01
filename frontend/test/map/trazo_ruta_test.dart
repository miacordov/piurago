import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/features/map/ruta_map.dart';

void main() {
  testWidgets('el recorrido de la línea es rojo, grueso y continuo', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RutaMap(
            paraderos: [],
            mostrarTeselas: false,
            trazado: [LatLng(-5.19, -80.63), LatLng(-5.18, -80.62)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final lineas = [
      for (final capa in tester.widgetList<PolylineLayer>(
        find.byType(PolylineLayer),
      ))
        ...capa.polylines,
    ];
    final roja = lineas.singleWhere((l) => l.color == AppColors.trazoRuta);
    expect(roja.strokeWidth, greaterThanOrEqualTo(8));
    expect(roja.pattern, const StrokePattern.solid());
    // Un borde blanco más ancho debajo la separa de las calles.
    expect(
      lineas.any(
        (l) => l.color == Colors.white && l.strokeWidth > roja.strokeWidth,
      ),
      isTrue,
    );
    expect(AppColors.trazoRuta.r, greaterThan(0.8));
    expect(AppColors.trazoRuta.g, lessThan(0.2));
  });

  testWidgets('el mapa no muestra el botón ⓘ de atribución', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: RutaMap(paraderos: [], mostrarTeselas: false)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RichAttributionWidget), findsNothing);
  });
}
