import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/core/theme/app_styles.dart';
import 'package:piurago/core/theme/app_theme.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/features/routes/ruta_card.dart';

double _luminancia(Color c) {
  double canal(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * canal(c.r) + 0.7152 * canal(c.g) + 0.0722 * canal(c.b);
}

double _contraste(Color a, Color b) {
  final la = _luminancia(a);
  final lb = _luminancia(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

double _radio(ButtonStyle estilo) {
  final forma = estilo.shape!.resolve({}) as RoundedRectangleBorder;
  return (forma.borderRadius as BorderRadius).topLeft.x;
}

void main() {
  test('el acento es el celeste de los íconos, con índigo oscuro encima', () {
    expect(AppColors.accent, AppColors.primarySoft);
    expect(AppColors.onAccent, AppColors.primaryDark);
    expect(_contraste(AppColors.onAccent, AppColors.accent), greaterThan(4.5));
    expect(
      _contraste(AppColors.accentText, AppColors.accentTile),
      greaterThan(4.5),
    );
  });

  test('el ámbar queda en las cabeceras, el avatar y las insignias', () {
    expect(AppColors.ambar, const Color(0xFFF5A524));
    expect(_contraste(AppColors.onAmbar, AppColors.ambar), greaterThan(4.5));
    final conAmbar = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            !f.path.endsWith('app_colors.dart') &&
            RegExp(
              r'AppColors\.ambar|F5A524',
              caseSensitive: false,
            ).hasMatch(f.readAsStringSync()))
          f.path.replaceAll(r'\', '/'),
    ];
    // Mapa de las cabeceras, avatar de la cabecera de Inicio e insignias.
    expect(conAmbar.toSet(), {
      'lib/features/map/cabecera_mapa.dart',
      'lib/features/shell/app_shell.dart',
      'lib/features/inicio/inicio_page.dart',
      'lib/features/viaje/mis_insignias.dart',
    });
  });

  test('los botones son redondeados y miden al menos 48 px', () {
    for (final estilo in [
      appFilledButtonStyle(),
      appOutlinedButtonStyle(),
      appAccentButtonStyle(),
    ]) {
      expect(_radio(estilo), 16);
      expect(estilo.minimumSize!.resolve({})!.height, greaterThanOrEqualTo(48));
    }
    expect(_radio(appCompactButtonStyle()), 12);
  });

  test('el tema trae los botones y los campos redondeados', () {
    final tema = AppTheme.light;
    expect(_radio(tema.filledButtonTheme.style!), 16);
    final borde =
        tema.inputDecorationTheme.enabledBorder! as OutlineInputBorder;
    expect(borde.borderRadius.topLeft.x, 16);
    expect(tema.colorScheme.tertiary, AppColors.accent);
  });

  test('la fuente es Plus Jakarta Sans y viaja dentro de la app', () {
    expect(AppTheme.light.textTheme.bodyMedium!.fontFamily, 'PlusJakartaSans');
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('family: PlusJakartaSans'));
    for (final peso in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      final archivo = 'assets/fonts/PlusJakartaSans-$peso.ttf';
      expect(File(archivo).existsSync(), isTrue, reason: archivo);
      expect(pubspec, contains(archivo));
    }
    expect(File('assets/fonts/OFL.txt').existsSync(), isTrue);
  });

  test('los botones usan la fuente de la app, no Roboto', () {
    for (final estilo in [
      appFilledButtonStyle(),
      appOutlinedButtonStyle(),
      appAccentButtonStyle(),
      appCompactButtonStyle(),
      AppTheme.light.textButtonTheme.style!,
    ]) {
      expect(estilo.textStyle!.resolve({})!.fontFamily, 'PlusJakartaSans');
    }
  });

  test('las baldosas de íconos usan la paleta índigo y ámbar', () {
    expect(AppColors.blueTile, AppColors.indigoTile);
    final paleta = <Color>{
      AppColors.primary,
      AppColors.primarySoft,
      AppColors.ambar,
      AppColors.indigoTile,
      AppColors.night,
    };
    // Todas las líneas con el mismo estilo: ninguna destaca por su tono.
    final azul = ColoresDeTono.de(RutaTono.azul);
    expect(paleta, contains(azul.fondo));
    expect(paleta, contains(azul.icono));
    for (final tono in RutaTono.values) {
      final c = ColoresDeTono.de(tono);
      expect(c.fondo, azul.fondo, reason: tono.name);
      expect(c.icono, azul.icono, reason: tono.name);
    }
  });
}
