import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/core/theme/app_motion.dart';
import 'package:piurago/core/theme/app_theme.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/features/routes/ruta_card.dart';
import 'package:piurago/features/viaje/opcion_viaje_card.dart';

import '../features/estilo_escritorio_test.dart' show abrir, celular;
import '../viaje/destacadas_test.dart' show opcion;

double opacidadDe(WidgetTester tester, Finder pagina) => tester
    .widget<FadeTransition>(
      find.descendant(of: pagina, matching: find.byType(FadeTransition)).first,
    )
    .opacity
    .value;

void main() {
  testWidgets('al cambiar de sección la nueva entra con un fundido', (
    tester,
  ) async {
    await abrir(tester, celular);

    await tester.tap(find.byKey(const ValueKey('seccion-Líneas')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final pagina = find.byKey(const ValueKey('entrada-rutas'));
    expect(opacidadDe(tester, pagina), lessThan(1));

    await tester.pumpAndSettle();
    expect(opacidadDe(tester, pagina), 1);
    expect(find.text('Líneas de transporte'), findsOneWidget);
  });

  test('las pantallas que se abren encima entran con una transición suave', () {
    final tema = AppTheme.light;
    for (final plataforma in [TargetPlatform.android, TargetPlatform.linux]) {
      expect(
        tema.pageTransitionsTheme.builders[plataforma],
        isA<TransicionSuave>(),
        reason: '$plataforma',
      );
    }
  });

  testWidgets('una tarjeta se achica un poco al presionarla', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: RutaCard(
              ruta: Ruta(idRuta: 1, nombre: 'Línea', codigo: 'U-04'),
            ),
          ),
        ),
      ),
    );
    double escala() => tester
        .widget<AnimatedScale>(
          find.descendant(
            of: find.byType(RutaCard),
            matching: find.byType(AnimatedScale),
          ),
        )
        .scale;
    expect(escala(), 1);

    final gesto = await tester.startGesture(
      tester.getCenter(find.byType(RutaCard)),
    );
    await tester.pump(AppMotion.rapida);
    expect(escala(), lessThan(1));

    await gesto.cancel();
    await tester.pumpAndSettle();
    expect(escala(), 1);
  });

  testWidgets('la opción de viaje se despliega animada al elegirla', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: OpcionViajeCard(opcion: opcion('RD-02'))),
      ),
    );
    expect(
      find.descendant(
        of: find.byType(OpcionViajeCard),
        matching: find.byType(AnimatedSize),
      ),
      findsOneWidget,
    );
  });

  testWidgets('con "reducir animaciones" del sistema no se anima nada', (
    tester,
  ) async {
    late Duration duracion;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (context) {
            duracion = AppMotion.de(context, AppMotion.media);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(duracion, Duration.zero);
  });
}
