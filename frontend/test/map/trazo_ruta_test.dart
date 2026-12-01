import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/features/map/ruta_map.dart';

void main() {
  testWidgets('el recorrido de la línea es gris, grueso y continuo', (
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
    final trazo = lineas.singleWhere((l) => l.color == AppColors.trazoRuta);
    expect(trazo.strokeWidth, greaterThanOrEqualTo(8));
    expect(trazo.pattern, const StrokePattern.solid());
    // Un borde blanco más ancho debajo la separa de las calles.
    expect(
      lineas.any(
        (l) => l.color == Colors.white && l.strokeWidth > trazo.strokeWidth,
      ),
      isTrue,
    );
    // Gris, no rojo: se ve sin invadir el mapa.
    final hsv = HSVColor.fromColor(AppColors.trazoRuta);
    expect(hsv.saturation, lessThan(0.15));
    expect(hsv.value, inInclusiveRange(0.3, 0.6));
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
