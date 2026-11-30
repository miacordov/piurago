import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text.dart';

const _radioCampo = BorderRadius.all(Radius.circular(16));

/// Campo de texto con el estilo de PiuraGo (alto de 52 px, radio de 16 px).
InputDecoration appInputDecoration({
  required String hint,
  required IconData icon,
  Color fill = AppColors.field,
  Color iconColor = AppColors.textMuted,
  Widget? suffix,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 14, color: AppColors.textMuted),
    prefixIcon: Icon(icon, size: 20, color: iconColor),
    suffixIcon: suffix,
    filled: true,
    fillColor: fill,
    hoverColor: Colors.transparent,
    contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
    enabledBorder: const OutlineInputBorder(
      borderRadius: _radioCampo,
      borderSide: BorderSide(color: Colors.transparent),
    ),
    focusedBorder: const OutlineInputBorder(
      borderRadius: _radioCampo,
      borderSide: BorderSide(color: AppColors.primary, width: 1.5),
    ),
    errorBorder: const OutlineInputBorder(
      borderRadius: _radioCampo,
      borderSide: BorderSide(color: AppColors.danger),
    ),
    focusedErrorBorder: const OutlineInputBorder(
      borderRadius: _radioCampo,
      borderSide: BorderSide(color: AppColors.danger, width: 1.5),
    ),
  );
}

/// Sombra teñida de índigo para los botones principales.
WidgetStateProperty<Color?> _sombraIndigo() =>
    const WidgetStatePropertyAll(Color(0x553B5BDB));

/// Botón principal: todo el ancho, 52 px de alto, radio de 16 px.
ButtonStyle appFilledButtonStyle() {
  return FilledButton.styleFrom(
    backgroundColor: AppColors.primary,
    foregroundColor: Colors.white,
    minimumSize: const Size.fromHeight(52),
    elevation: 6,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    textStyle: const TextStyle(
      fontFamily: fuenteApp,
      fontSize: 15,
      fontWeight: FontWeight.w800,
    ),
  ).copyWith(shadowColor: _sombraIndigo());
}

/// Botón ámbar para la acción que debe llamar la atención ("Ir ahora").
ButtonStyle appAccentButtonStyle() {
  return FilledButton.styleFrom(
    backgroundColor: AppColors.accent,
    foregroundColor: AppColors.onAccent,
    minimumSize: const Size(0, 48),
    padding: const EdgeInsets.symmetric(horizontal: 18),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    textStyle: const TextStyle(
      fontFamily: fuenteApp,
      fontSize: 14,
      fontWeight: FontWeight.w800,
    ),
  );
}

/// Botón pequeño, para usar dentro de tarjetas.
ButtonStyle appCompactButtonStyle() {
  return FilledButton.styleFrom(
    backgroundColor: AppColors.primary,
    foregroundColor: Colors.white,
    minimumSize: const Size(0, 40),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    textStyle: const TextStyle(
      fontFamily: fuenteApp,
      fontSize: 13,
      fontWeight: FontWeight.w700,
    ),
  );
}

/// Botón secundario: blanco con borde, del mismo alto que el principal.
ButtonStyle appOutlinedButtonStyle() {
  return OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(52),
    foregroundColor: AppColors.text,
    backgroundColor: AppColors.surface,
    side: const BorderSide(color: AppColors.border, width: 1.5),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    textStyle: const TextStyle(
      fontFamily: fuenteApp,
      fontSize: 15,
      fontWeight: FontWeight.w700,
    ),
  );
}

/// Sombra suave de las tarjetas blancas.
const sombraTarjeta = [
  BoxShadow(color: Color(0x0F121B2D), blurRadius: 14, offset: Offset(0, 4)),
];

/// Sombra de los elementos que flotan (buscador, barra inferior).
const sombraFlotante = [
  BoxShadow(color: Color(0x29172463), blurRadius: 34, offset: Offset(0, 14)),
];

/// Baldosa redondeada con un ícono dentro, como en las apps de viaje.
class BaldosaIcono extends StatelessWidget {
  const BaldosaIcono({
    super.key,
    required this.icono,
    required this.fondo,
    required this.color,
    this.tamano = 46,
  });

  final IconData icono;
  final Color fondo;
  final Color color;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(tamano / 3),
      ),
      child: Icon(icono, size: tamano * 0.48, color: color),
    );
  }
}
