import 'package:flutter/material.dart';

import '../../core/compartir_o_copiar.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/app_text.dart';
import '../../data/viajes/comparto_mi_viaje.dart';
import '../../data/viajes/historial_viajes.dart';
import '../../data/viajes/mi_mes.dart';
import '../auth/invitacion_cuenta.dart';

/// Abre "Tu mes en PiuraGo" (registrado) o la invitación (anónimo).
Future<void> mostrarTuMes(BuildContext context, {required bool esRegistrado}) {
  final historial = AlcanceHistorialViajes.of(context);
  if (!esRegistrado || historial == null) {
    return mostrarInvitacionCuenta(
      context,
      mensaje: 'Crea tu cuenta gratis para ver tu mes en PiuraGo',
    );
  }
  final compartir =
      AlcanceComparteMiViaje.compartirDe(context) ??
      (texto) => compartirOCopiar(context, texto);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (_) => SafeArea(
      child: _TuMes(cargar: historial.miMes, compartir: compartir),
    ),
  );
}

class _TuMes extends StatefulWidget {
  const _TuMes({required this.cargar, required this.compartir});

  final Future<MiMes?> Function() cargar;
  final Future<void> Function(String texto) compartir;

  @override
  State<_TuMes> createState() => _TuMesState();
}

class _TuMesState extends State<_TuMes> {
  late final Future<MiMes?> _mes = widget.cargar();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        maxWidth: 560,
      ),
      child: FutureBuilder<MiMes?>(
        future: _mes,
        builder: (context, foto) {
          if (foto.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final m = foto.data;
          if (m == null) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: Text(
                'No pudimos cargar tu mes. Inténtalo de nuevo.',
                style: AppText.body,
              ),
            );
          }
          final mes = nombreDelMes(m.mes);
          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Text('Tu $mes en PiuraGo', style: AppText.title),
              const SizedBox(height: 12),
              if (m.viajes == 0)
                const Text(
                  'Este mes todavía no tienes viajes. Usa la guía de viaje y '
                  'aparecerán aquí.',
                  style: AppText.body,
                )
              else ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Cifra(valor: '${m.viajes}', etiqueta: 'viajes'),
                    _Cifra(
                      valor: textoDuracion(m.minutosABordo),
                      etiqueta: 'en combi',
                    ),
                    _Cifra(valor: '${m.dias}', etiqueta: 'días con viaje'),
                    _Cifra(valor: '${m.puntos}', etiqueta: 'puntos'),
                  ],
                ),
                const SizedBox(height: 12),
                if (m.lineaFavorita case final linea?)
                  Text('Tu línea: $linea', style: AppText.label),
                if (m.destinoFavorito case final destino?)
                  Text(
                    'Tu destino más frecuente: $destino',
                    style: AppText.body,
                  ),
                Text(
                  m.viajesCompartidos == 1
                      ? 'Compartiste tu ubicación en 1 viaje'
                      : 'Compartiste tu ubicación en ${m.viajesCompartidos} '
                            'viajes',
                  style: AppText.body,
                ),
                Text(
                  _comparacion(m.viajes, m.viajesMesAnterior, m.mes),
                  style: AppText.small,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const ValueKey('compartir-mi-mes'),
                  style: appFilledButtonStyle(),
                  onPressed: () {
                    // Se cierra primero: el aviso de "copiado" (o el menú
                    // del sistema) quedaría detrás de la hoja.
                    Navigator.of(context).pop();
                    widget.compartir(textoParaCompartir(m));
                  },
                  icon: const Icon(Icons.share),
                  label: const Text('Compartir mi mes'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  static String _comparacion(int ahora, int antes, String mes) {
    final anterior = nombreDelMes(mesAnterior(mes));
    final diferencia = ahora - antes;
    if (diferencia == 0) return 'Igual que en $anterior';
    final cuantos = diferencia.abs() == 1
        ? '1 viaje'
        : '${diferencia.abs()} viajes';
    return diferencia > 0
        ? '$cuantos más que en $anterior'
        : '$cuantos menos que en $anterior';
  }
}

class _Cifra extends StatelessWidget {
  const _Cifra({required this.valor, required this.etiqueta});

  final String valor;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 140),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.blueTile,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(valor, style: AppText.heading),
          Text(etiqueta, style: AppText.small),
        ],
      ),
    );
  }
}
