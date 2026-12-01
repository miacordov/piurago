import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/features/map/cabecera_mapa.dart';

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

double _tono(Color c) => HSLColor.fromColor(c).hue;

/// El primario es un azul verdoso, no el morado de antes (#342EC1, tono 242°)
/// ni el índigo que todavía se veía morado (#3B5BDB, tono 228°).
void main() {
  test('el primario y sus variantes son azul verdoso (tono 194° a 202°)', () {
    for (final c in [
      AppColors.primary,
      AppColors.primaryDark,
      AppColors.indigoTile,
      AppColors.primarySoft,
      coloresDegradadoCabecera.$1,
    ]) {
      expect(_tono(c), inInclusiveRange(194, 202), reason: '$c');
    }
    expect(AppColors.primary, const Color(0xFF0D74A0));
  });

  test('el texto blanco sobre el primario y el oscuro sigue en AA', () {
    expect(_contraste(Colors.white, AppColors.primary), greaterThan(4.5));
    expect(_contraste(Colors.white, AppColors.primaryDark), greaterThan(4.5));
    expect(
      _contraste(AppColors.primary, AppColors.indigoTile),
      greaterThan(4.5),
    );
  });

  test('no queda el morado viejo escrito a mano en la app', () {
    final viejos = RegExp(
      r'342EC1|221D8F|1B1668|E4E2FA|1A166E|3B5BDB|2B44AE|E3E9FC|172463|CEE1FC',
      caseSensitive: false,
    );
    final archivos = [
      ...Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
      File('../backend/src/main/resources/publico/viaje-compartido.html'),
    ];
    final conMorado = [
      for (final f in archivos)
        if (viejos.hasMatch(f.readAsStringSync())) f.path,
    ];
    expect(conMorado, isEmpty);
  });
}
