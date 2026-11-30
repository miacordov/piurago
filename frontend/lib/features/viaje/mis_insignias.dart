import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/viajes/aporte.dart';
import '../../data/viajes/historial_viajes.dart';
import '../auth/invitacion_cuenta.dart';

/// Abre "Mis insignias" (registrado) o la invitación a crear cuenta (anónimo).
/// Solo muestra el avance propio: no hay ranking ni comparación con otros.
Future<void> mostrarMisInsignias(
  BuildContext context, {
  required bool esRegistrado,
}) {
  final historial = AlcanceHistorialViajes.of(context);
  if (!esRegistrado || historial == null) {
    return mostrarInvitacionCuenta(
      context,
      mensaje:
          'Crea tu cuenta gratis para ganar insignias cuando compartes tus '
          'viajes',
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (_) => SafeArea(child: _MisInsignias(cargar: historial.aporte)),
  );
}

class _MisInsignias extends StatefulWidget {
  const _MisInsignias({required this.cargar});

  final Future<Aporte?> Function() cargar;

  @override
  State<_MisInsignias> createState() => _MisInsigniasState();
}

class _MisInsigniasState extends State<_MisInsignias> {
  late final Future<Aporte?> _aporte = widget.cargar();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        maxWidth: 560,
      ),
      child: FutureBuilder<Aporte?>(
        future: _aporte,
        builder: (context, foto) {
          if (foto.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final aporte = foto.data;
          if (aporte == null) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: Text(
                'No pudimos cargar tus insignias. Inténtalo de nuevo.',
                style: AppText.body,
              ),
            );
          }
          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              const Text('Mis insignias', style: AppText.title),
              const SizedBox(height: 4),
              Text('${aporte.puntos} puntos', style: AppText.heading),
              Text(
                aporte.viajesCompartidos == 1
                    ? '1 viaje compartiendo tu ubicación'
                    : '${aporte.viajesCompartidos} viajes compartiendo tu '
                          'ubicación',
                style: AppText.small,
              ),
              const SizedBox(height: 4),
              const Text(
                'Ganas 10 puntos por cada viaje en el que compartes tu '
                'ubicación: así otros pasajeros saben cuándo llega su bus.',
                style: AppText.body,
              ),
              const SizedBox(height: 12),
              for (final i in aporte.insignias) _FilaInsignia(insignia: i),
            ],
          );
        },
      ),
    );
  }
}

class _FilaInsignia extends StatelessWidget {
  const _FilaInsignia({required this.insignia});

  final Insignia insignia;

  @override
  Widget build(BuildContext context) {
    final i = insignia;
    final avance = '${i.progreso} de ${i.meta}';
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '${i.nombre}: ${i.obtenida ? 'obtenida' : avance}',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              key: i.obtenida
                  ? ValueKey('insignia-${i.codigo}-obtenida')
                  : null,
              radius: 20,
              backgroundColor: i.obtenida
                  ? AppColors.greenTile
                  : AppColors.field,
              child: Icon(
                i.obtenida ? Icons.workspace_premium : Icons.lock_outline,
                color: i.obtenida ? AppColors.success : AppColors.textMuted,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(i.nombre, style: AppText.label),
                  Text(i.descripcion, style: AppText.small),
                  if (!i.obtenida) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: LinearProgressIndicator(
                            value: i.meta == 0 ? 0 : i.progreso / i.meta,
                            color: AppColors.primary,
                            backgroundColor: AppColors.track,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(avance, style: AppText.small),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
