import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/app_text.dart';
import '../../data/viajes/comparto_mi_viaje.dart';
import '../auth/invitacion_cuenta.dart';
import '../shell/navegacion_app.dart';
import 'planificador_viaje.dart';

/// "Compartir mi viaje" en la guía: crea el enlace y abre el menú de compartir;
/// mientras está activo, muestra "Dejar de compartir".
class BotonCompartirViaje extends StatelessWidget {
  const BotonCompartirViaje({super.key, required this.planificador});

  final PlanificadorViaje planificador;

  Future<void> _compartir(
    BuildContext context,
    ComparteMiViaje comparte,
  ) async {
    if (AlcanceCuenta.of(context)?.esRegistrado != true) {
      return mostrarInvitacionCuenta(
        context,
        mensaje: 'Crea tu cuenta gratis para que tu familia vea por dónde vas',
      );
    }
    final mensajes = ScaffoldMessenger.of(context);
    final compartirTexto =
        AlcanceComparteMiViaje.compartirDe(context) ?? _menuDelSistema;
    final enlace = await comparte.empezar(planificador);
    if (enlace == null) {
      mensajes.showSnackBar(
        const SnackBar(
          content: Text('No pudimos crear el enlace. Inténtalo de nuevo.'),
        ),
      );
      return;
    }
    final destino = planificador.destino?.nombre ?? 'mi destino';
    await compartirTexto('Sigue mi viaje a $destino en PiuraGo: $enlace');
  }

  static Future<void> _menuDelSistema(String texto) async {
    try {
      await SharePlus.instance.share(ShareParams(text: texto));
    } catch (_) {
      // Sin menú de compartir: el enlace sigue activo igual.
    }
  }

  @override
  Widget build(BuildContext context) {
    final comparte = AlcanceComparteMiViaje.of(context);
    if (comparte == null) return const SizedBox.shrink();
    if (comparte.estado == EstadoComparto.activo) {
      return Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
        decoration: BoxDecoration(
          color: AppColors.greenTile,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.share_location, color: AppColors.success),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Compartiendo tu viaje', style: AppText.label),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Quien tenga el enlace ve por dónde vas hasta que llegues.',
              style: AppText.small,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const ValueKey('dejar-de-compartir'),
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                onPressed: comparte.terminar,
                child: const Text('Dejar de compartir'),
              ),
            ),
          ],
        ),
      );
    }
    final creando = comparte.estado == EstadoComparto.creando;
    return OutlinedButton.icon(
      key: const ValueKey('compartir-viaje'),
      onPressed: creando ? null : () => _compartir(context, comparte),
      style: appOutlinedButtonStyle(),
      icon: const Icon(Icons.share_location, size: 18),
      label: Text(creando ? 'Creando el enlace…' : 'Compartir mi viaje'),
    );
  }
}
