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

  double tono(Color c) => HSVColor.fromColor(c).hue;

  // Rangos de tono (HSV) de cada color de las franjas de los buses.
  bool azul(Color c) => tono(c) >= 210 && tono(c) <= 235;
  bool celeste(Color c) => tono(c) >= 190 && tono(c) <= 209;
  bool verde(Color c) => tono(c) >= 110 && tono(c) <= 150;
  bool amarillo(Color c) => tono(c) >= 40 && tono(c) <= 55;
  bool naranja(Color c) => tono(c) >= 25 && tono(c) < 40;
  bool rojo(Color c) => tono(c) <= 8 || tono(c) >= 352;
  bool guinda(Color c) => tono(c) >= 330 && tono(c) < 352;
  bool negro(Color c) => HSVColor.fromColor(c).value < 0.25;

  Color? filo(WidgetTester tester) {
    final f = find.byKey(const ValueKey('filo-franja'));
    return f.evaluate().isEmpty ? null : tester.widget<ColoredBox>(f).color;
  }

  // Colores de los buses según la tabla de Mia (01/12/2026): la franja lleva
  // el primer color de las rayas del bus y el filo, el segundo.
  for (final (empresa, fondoEs, filoEs)
      in <(String, bool Function(Color), bool Function(Color)?)>[
        ('El Piuranito', verde, amarillo),
        ('Crucero del Norte', azul, rojo),
        ('EMUTSA', azul, naranja),
        ('Guadalupe', guinda, null),
        ('Super Star', azul, rojo),
        ('Olas del Pacífico', azul, negro),
        ('Nueva Alternativa SAC', verde, azul),
        ('Nueva Alternativa del Norte SAC', celeste, azul),
        ('EMTRUBAPI', rojo, verde),
        ('Rutas del Norte SAC', verde, null),
        ('Santo Toribio de Mogrovejo', rojo, amarillo),
        ('Sicán Bus SAC', azul, naranja),
        ('Urban 3 (U-12)', verde, naranja),
      ]) {
    testWidgets('$empresa lleva los colores de sus buses', (tester) async {
      await abrirTarjeta(tester, linea(empresa));

      expect(fondoEs(fondoFranja(tester)), isTrue, reason: 'franja');
      expect(fondoFranja(tester), isNot(AppColors.primary));
      expect(colorCodigo(tester, 'U-04'), Colors.white);
      if (filoEs == null) {
        expect(filo(tester), isNull);
      } else {
        expect(filoEs(filo(tester)!), isTrue, reason: 'filo');
      }
    });
  }

  testWidgets('El Sol de Piura no lleva filo', (tester) async {
    await abrirTarjeta(tester, linea('El Sol de Piura'));
    expect(filo(tester), isNull);
  });
}
