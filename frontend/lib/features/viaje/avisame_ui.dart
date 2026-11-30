import 'package:flutter/material.dart';

import '../../core/notificaciones/notificaciones.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../auth/invitacion_cuenta.dart';
import '../shell/navegacion_app.dart';
import 'avisame.dart';
import 'busqueda_viaje.dart';

/// Abre "Avísame cuando llegue" para la opción elegida: el registrado elige
/// cuánto tarda en llegar al paradero; el anónimo recibe la invitación.
Future<void> abrirAvisame(BuildContext context, OpcionViaje opcion) async {
  final avisame = AlcanceAvisame.of(context);
  if (avisame == null) return;
  if (AlcanceCuenta.of(context)?.esRegistrado != true) {
    return mostrarInvitacionCuenta(
      context,
      mensaje:
          'Crea tu cuenta gratis para que te avisemos cuando llegue tu combi',
    );
  }
  final paradero = opcion.sube;
  final minutos = await showDialog<int>(
    context: context,
    builder: (_) => _ElegirMinutos(paradero: paradero.nombre),
  );
  if (minutos == null) return;
  avisame.iniciar(ruta: opcion.ruta, paradero: paradero, minutos: minutos);
  await pedirPermisoNotificaciones();
}

class _ElegirMinutos extends StatefulWidget {
  const _ElegirMinutos({required this.paradero});

  final String paradero;

  @override
  State<_ElegirMinutos> createState() => _ElegirMinutosState();
}

class _ElegirMinutosState extends State<_ElegirMinutos> {
  int _minutos = Avisame.minutosPorDefecto;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('¿Cuánto tardas en llegar a ${widget.paradero}?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Te avisamos cuando tu combi esté a ese tiempo del paradero.',
            style: AppText.body,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in const [3, 5, 10])
                ChoiceChip(
                  label: Text('$m min'),
                  selected: _minutos == m,
                  onSelected: (_) => setState(() => _minutos = m),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_minutos),
          child: const Text('Avisarme'),
        ),
      ],
    );
  }
}

/// Banner con lo que está vigilando o el aviso. No ocupa lugar si está inactivo.
class BannerAvisame extends StatelessWidget {
  const BannerAvisame({super.key});

  @override
  Widget build(BuildContext context) {
    final avisame = AlcanceAvisame.of(context);
    if (avisame == null || avisame.estado == EstadoAvisame.inactivo) {
      return const SizedBox.shrink();
    }
    final ruta = avisame.ruta;
    final linea = ruta?.codigo ?? ruta?.nombre ?? 'combi';
    final paradero = avisame.paradero?.nombre ?? 'tu paradero';
    final vigilando = avisame.estado == EstadoAvisame.vigilando;
    final eta = avisame.ultimoEta;
    return Container(
      key: const ValueKey('banner-avisame'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
      decoration: BoxDecoration(
        color: vigilando ? AppColors.blueTile : AppColors.greenTile,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  vigilando
                      ? Icons.notifications_active_outlined
                      : Icons.directions_run,
                  color: vigilando ? AppColors.primary : AppColors.success,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vigilando
                            ? 'Te avisamos cuando tu $linea esté a '
                                  '${avisame.minutosAviso} min de $paradero'
                            : avisame.mensaje ?? '',
                        style: AppText.label,
                      ),
                      if (vigilando && eta != null)
                        Text(
                          eta.simulado
                              ? 'Ahora: unos ${eta.minutos} min (estimado)'
                              : 'Ahora: ${eta.minutos} min',
                          style: AppText.small,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                onPressed: avisame.detener,
                child: Text(vigilando ? 'Dejar de avisar' : 'Cerrar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
