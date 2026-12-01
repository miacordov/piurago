import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/features/routes/ruta_card.dart';

Future<void> abrirTarjeta(WidgetTester tester, Ruta ruta) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: RutaCard(ruta: ruta),
        ),
      ),
    ),
  );
}

Ruta linea(String? empresa, {String codigo = 'U-04'}) => Ruta(
  idRuta: 1,
  nombre: 'Veintiséis de Octubre → Centro',
  codigo: codigo,
  empresa: empresa,
  tipoServicio: 'Combi',
  frecuenciaMinutos: 8,
  pasaje: 1.5,
  lugaresDestacados: const ['Óvalo Grau', 'Mercado'],
);

Color fondoFranja(WidgetTester tester) => tester
    .widget<ColoredBox>(
      find.descendant(
        of: find.byKey(const ValueKey('franja-ruta')),
        matching: find.byType(ColoredBox),
      ),
    )
    .color;

Color? colorCodigo(WidgetTester tester, String codigo) =>
    tester.widget<Text>(find.text(codigo)).style?.color;

void main() {
  testWidgets('El Sol de Piura: franja amarilla con letras azules', (
    tester,
  ) async {
    await abrirTarjeta(tester, linea('El Sol de Piura'));

    expect(fondoFranja(tester), ColoresDeEmpresa.solDePiura.fondo);
    expect(colorCodigo(tester, 'U-04'), ColoresDeEmpresa.solDePiura.texto);
    // Amarillo de verdad, con letras azules.
    final fondo = HSVColor.fromColor(ColoresDeEmpresa.solDePiura.fondo);
    expect(fondo.hue, inInclusiveRange(40, 60));
    final texto = HSVColor.fromColor(ColoresDeEmpresa.solDePiura.texto);
    expect(texto.hue, inInclusiveRange(210, 240));
  });

  testWidgets('Corredor Morado: franja morada con letras blancas', (
    tester,
  ) async {
    await abrirTarjeta(tester, linea('Corredor Morado SAA', codigo: 'RD-19'));

    final fondo = HSVColor.fromColor(fondoFranja(tester));
    expect(fondo.hue, inInclusiveRange(265, 300));
    expect(colorCodigo(tester, 'RD-19'), Colors.white);
  });

  testWidgets('una empresa sin color conocido usa el índigo de la app', (
    tester,
  ) async {
    await abrirTarjeta(tester, linea('Empresa Nueva SAC'));

    expect(fondoFranja(tester), AppColors.primary);
    expect(colorCodigo(tester, 'U-04'), Colors.white);
  });

  testWidgets('la franja ocupa todo el alto de la tarjeta y muestra el '
      'código y el tipo de servicio', (tester) async {
    await abrirTarjeta(tester, linea('El Sol de Piura'));

    final franja = tester.getRect(find.byKey(const ValueKey('franja-ruta')));
    final tarjeta = tester.getRect(find.byType(RutaCard));
    expect(franja.height, moreOrLessEquals(tarjeta.height, epsilon: 2));
    expect(franja.left, moreOrLessEquals(tarjeta.left, epsilon: 2));
    for (final texto in ['U-04', 'COMBI']) {
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('franja-ruta')),
          matching: find.text(texto),
        ),
        findsOneWidget,
        reason: texto,
      );
    }
    expect(find.text('cada ~8 min'), findsOneWidget);
    expect(find.text('S/ 1.50'), findsOneWidget);
  });
}
