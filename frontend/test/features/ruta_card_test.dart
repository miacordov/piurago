import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/data/models/eta.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/features/routes/ruta_card.dart';

Future<void> abrirTarjeta(
  WidgetTester tester,
  Ruta ruta, {
  Eta? eta,
  String? lugarCoincidente,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.topCenter,
            child: RutaCard(
              ruta: ruta,
              eta: eta,
              lugarCoincidente: lugarCoincidente,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Ruta linea(String? empresa, {String codigo = 'U-04', bool activa = true}) =>
    Ruta(
      idRuta: 1,
      nombre: 'Veintiséis de Octubre → Centro',
      codigo: codigo,
      empresa: empresa,
      tipoServicio: 'Combi',
      frecuenciaMinutos: 8,
      pasaje: 1.5,
      activa: activa,
      lugaresDestacados: const ['Óvalo Grau', 'Mercado'],
    );

final insignia = find.byKey(const ValueKey('insignia-ruta'));

Color fondoInsignia(WidgetTester tester) =>
    (tester.widget<Container>(insignia).decoration! as BoxDecoration).color!;

Color fondoTarjeta(WidgetTester tester) => tester
    .widget<Material>(
      find
          .descendant(
            of: find.byType(RutaCard),
            matching: find.byType(Material),
          )
          .first,
    )
    .color!;

Color? colorCodigo(WidgetTester tester, String codigo) =>
    tester.widget<Text>(find.text(codigo)).style?.color;

double tono(Color c) => HSVColor.fromColor(c).hue;

void main() {
  testWidgets('la tarjeta lleva un tinte muy ligero del color del bus', (
    tester,
  ) async {
    await abrirTarjeta(tester, linea('Guadalupe'));

    final fondo = fondoTarjeta(tester);
    final bus = ColoresDeEmpresa.de('Guadalupe').fondo;
    expect(fondo, isNot(AppColors.surface));
    expect(HSLColor.fromColor(fondo).lightness, greaterThan(0.9));
    expect(tono(fondo), moreOrLessEquals(tono(bus), epsilon: 12));
  });

  testWidgets('una empresa sin color conocido usa el índigo de la app', (
    tester,
  ) async {
    await abrirTarjeta(tester, linea('Empresa Nueva SAC'));

    expect(fondoInsignia(tester), AppColors.primary);
    expect(colorCodigo(tester, 'U-04'), Colors.white);
  });

  testWidgets('es compacta: código, nombre, frecuencia y pasaje; sin el tipo '
      'ni los lugares', (tester) async {
    await abrirTarjeta(tester, linea('El Sol de Piura'));

    expect(tester.getSize(find.byType(RutaCard)).height, lessThanOrEqualTo(72));
    for (final texto in [
      'U-04',
      'Veintiséis de Octubre → Centro',
      'cada ~8 min',
      'S/ 1.50',
    ]) {
      expect(find.text(texto), findsOneWidget, reason: texto);
    }
    for (final texto in ['COMBI', 'Combi', 'Óvalo Grau · Mercado']) {
      expect(find.text(texto), findsNothing, reason: texto);
    }
    expect(find.byIcon(Icons.chevron_right), findsNothing);
  });

  testWidgets('al buscar un lugar dice por dónde pasa', (tester) async {
    await abrirTarjeta(
      tester,
      linea('El Sol de Piura'),
      lugarCoincidente: 'Mercado',
    );
    expect(find.text('Pasa por Mercado'), findsOneWidget);
  });

  testWidgets('la llegada en vivo lleva un punto verde; la estimada no', (
    tester,
  ) async {
    await abrirTarjeta(
      tester,
      linea('Guadalupe'),
      eta: const Eta(minutos: 3, simulado: false),
    );
    expect(find.text('~3 min'), findsOneWidget);
    expect(find.byKey(const ValueKey('eta-en-vivo')), findsOneWidget);
    expect(find.text('Tiempo estimado'), findsNothing);

    await abrirTarjeta(
      tester,
      linea('Guadalupe'),
      eta: const Eta(minutos: 7, simulado: true),
    );
    expect(find.text('~7 min'), findsOneWidget);
    expect(find.byKey(const ValueKey('eta-en-vivo')), findsNothing);
  });

  testWidgets('fuera de servicio lo dice y no lleva tinte', (tester) async {
    await abrirTarjeta(tester, linea('Guadalupe', activa: false));
    expect(find.text('Fuera de servicio'), findsOneWidget);
    expect(fondoTarjeta(tester), AppColors.background);
  });

  bool azul(Color c) => tono(c) >= 210 && tono(c) <= 235;
  bool verde(Color c) => tono(c) >= 110 && tono(c) <= 150;
  bool amarillo(Color c) => tono(c) >= 40 && tono(c) <= 55;
  bool rojo(Color c) => tono(c) <= 8 || tono(c) >= 352;
  bool rosado(Color c) => tono(c) >= 320 && tono(c) <= 345;
  bool blanco(Color c) => c == Colors.white;
  bool negro(Color c) => HSVColor.fromColor(c).value < 0.25;
  bool azulIntenso(Color c) =>
      azul(c) && HSVColor.fromColor(c).saturation > 0.7;

  Color? filo(WidgetTester tester) {
    final f = find.byKey(const ValueKey('filo-insignia'));
    return f.evaluate().isEmpty ? null : tester.widget<ColoredBox>(f).color;
  }

  // Lo que dijo Mia manda (01/12/2026): Sol amarillo con letras azules,
  // Nueva Alternativa ROSADA, Super Star blanco con azul bien azul, Sicán
  // rojo, amarillo y blanco, Guadalupe verde, Urban verde y amarillo, EMUTSA
  // rojo y blanco. La tabla que pegó solo completa las demás.
  for (final (empresa, fondoEs, textoEs, filoEs)
      in <
        (
          String,
          bool Function(Color),
          bool Function(Color),
          bool Function(Color)?,
        )
      >[
        ('El Sol de Piura', amarillo, azul, null),
        ('Nueva Alternativa SAC', rosado, blanco, null),
        ('Nueva Alternativa del Norte SAC', rosado, blanco, null),
        ('Super Star', blanco, azulIntenso, azulIntenso),
        ('Sicán Bus SAC', rojo, blanco, amarillo),
        ('Guadalupe', verde, blanco, null),
        ('Urban 3 (U-12)', verde, amarillo, null),
        ('EMUTSA', rojo, blanco, null),
        ('El Piuranito', verde, blanco, amarillo),
        ('Crucero del Norte', azul, blanco, rojo),
        ('Olas del Pacífico', azul, blanco, negro),
        ('EMTRUBAPI', rojo, blanco, verde),
        ('Rutas del Norte SAC', verde, blanco, null),
        ('Santo Toribio de Mogrovejo', rojo, blanco, amarillo),
      ]) {
    testWidgets('$empresa lleva los colores de sus buses', (tester) async {
      await abrirTarjeta(tester, linea(empresa));

      expect(fondoEs(fondoInsignia(tester)), isTrue, reason: 'insignia');
      expect(textoEs(colorCodigo(tester, 'U-04')!), isTrue, reason: 'letras');
      if (filoEs == null) {
        expect(filo(tester), isNull, reason: 'sin filo');
      } else {
        expect(filoEs(filo(tester)!), isTrue, reason: 'filo');
      }
    });
  }
}
