import 'dart:io';

import 'package:flutter/services.dart';

/// Carga Roboto y Material Icons para que las capturas muestren texto e
/// íconos reales (las pruebas usan una fuente de cajas por defecto).
Future<void> cargarFuentes() async {
  final sdk = File(Platform.resolvedExecutable).parent.parent.parent.parent;
  final dir =
      Platform.environment['MATERIAL_FONTS'] ??
      '${sdk.path}/artifacts/material_fonts';
  Future<void> cargar(String familia, List<String> archivos) async {
    final loader = FontLoader(familia);
    for (final a in archivos) {
      final bytes = File('$dir/$a').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await cargar('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
    'Roboto-Black.ttf',
  ]);
  await cargar('MaterialIcons', ['MaterialIcons-Regular.otf']);
}
