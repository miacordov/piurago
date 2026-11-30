import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Fuente de la app (incluida en assets/fonts). Los estilos que no heredan
/// del tema, como el texto de los botones, la nombran explícitamente.
const fuenteApp = 'PlusJakartaSans';

/// Estilos de texto reutilizables.
class AppText {
  AppText._();

  static const eyebrow = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.0,
    color: AppColors.primary,
  );
  static const title = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    height: 1.15,
    color: AppColors.text,
  );
  static const heading = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const body = TextStyle(
    fontSize: 14,
    height: 1.4,
    color: AppColors.textMuted,
  );
  static const label = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const small = TextStyle(fontSize: 12, color: AppColors.textMuted);
}
