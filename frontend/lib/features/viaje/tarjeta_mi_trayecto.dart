import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/models/lugar.dart';
import '../../data/viajes/historial_viajes.dart';
import '../../data/viajes/mi_trayecto.dart';

/// "Tu trayecto de siempre": sugiere el viaje habitual a esta hora (solo con
/// cuenta y cuando ya lo aprendió). No ocupa lugar si no hay nada que sugerir.
class TarjetaMiTrayecto extends StatefulWidget {
  const TarjetaMiTrayecto({super.key, required this.onUsar});

  /// Llena partida y llegada con el trayecto habitual.
  final void Function(Lugar partida, Lugar llegada) onUsar;

  @override
  State<TarjetaMiTrayecto> createState() => _TarjetaMiTrayectoState();
}

class _TarjetaMiTrayectoState extends State<TarjetaMiTrayecto> {
  Future<MiTrayecto?>? _trayecto;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _trayecto ??=
        AlcanceHistorialViajes.of(context)?.miTrayecto() ?? Future.value();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MiTrayecto?>(
      future: _trayecto,
      builder: (context, foto) {
        final t = foto.data;
        if (t == null) return const SizedBox.shrink();
        return Container(
          key: const ValueKey('mi-trayecto'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.blueTile,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome, size: 18, color: AppColors.primary),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text('Tu trayecto de siempre', style: AppText.label),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${t.partida.nombre} → ${t.llegada.nombre}',
                style: AppText.heading,
              ),
              const SizedBox(height: 4),
              Text(t.consejo, style: AppText.body),
              const SizedBox(height: 10),
              FilledButton.icon(
                key: const ValueKey('usar-mi-trayecto'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () => widget.onUsar(t.partida, t.llegada),
                icon: const Icon(Icons.directions_bus),
                label: const Text('Ir ahora'),
              ),
            ],
          ),
        );
      },
    );
  }
}
