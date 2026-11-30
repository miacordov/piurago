import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

/// Invita a crear la cuenta en el momento en que el anónimo toca algo que
/// es solo para registrados. [mensaje] dice qué gana con la cuenta.
Future<void> mostrarInvitacionCuenta(
  BuildContext context, {
  required String mensaje,
}) {
  final navegador = Navigator.of(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    // Con letra grande no entra en la mitad de la pantalla: crece y se desliza.
    isScrollControlled: true,
    builder: (hoja) => SafeArea(
      child: SingleChildScrollView(
        key: const Key('invitacion-cuenta'),
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.lock_open_rounded,
              size: 36,
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            Text(mensaje, style: AppText.heading, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
              'Es gratis y solo necesitas tu correo.',
              style: AppText.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: () {
                Navigator.of(hoja).pop();
                navegador.pushNamed(AppRoutes.login);
              },
              child: const Text('Crear cuenta gratis'),
            ),
            const SizedBox(height: 4),
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () => Navigator.of(hoja).pop(),
              child: const Text('Ahora no'),
            ),
          ],
        ),
      ),
    ),
  );
}
