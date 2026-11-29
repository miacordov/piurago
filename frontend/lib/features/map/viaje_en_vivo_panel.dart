import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/models/paradero.dart';
import '../../data/models/ruta.dart';
import '../../data/ubicacion/colaboracion_gps.dart';
import 'progreso_viaje.dart';

/// Panel lateral del viaje en vivo (referencia 06-viaje-en-vivo.png).
///
/// Todo lo que muestra sale de la posición real del GPS que entrega
/// [colaboracion]: el paradero cercano, el siguiente y la distancia. Si no
/// hay señal lo dice, y no inventa avances ni tiempos. Al llegar al último
/// paradero llama a [onFinalizarViaje] automáticamente.
class ViajeEnVivoPanel extends StatefulWidget {
  const ViajeEnVivoPanel({
    super.key,
    required this.ruta,
    required this.paraderos,
    required this.colaboracion,
    required this.onFinalizarViaje,
  });

  final Ruta ruta;
  final List<Paradero> paraderos;
  final ColaboracionGps colaboracion;

  /// Recibe cuántos paraderos se recorrieron.
  final void Function(int paraderosRecorridos) onFinalizarViaje;

  @override
  State<ViajeEnVivoPanel> createState() => _ViajeEnVivoPanelState();
}

class _ViajeEnVivoPanelState extends State<ViajeEnVivoPanel> {
  late final ProgresoViaje _progreso = ProgresoViaje(widget.paraderos);
  bool _finalAvisado = false;

  @override
  void initState() {
    super.initState();
    widget.colaboracion.addListener(_alCambiarColaboracion);
    _procesarPosicion();
  }

  @override
  void dispose() {
    widget.colaboracion.removeListener(_alCambiarColaboracion);
    super.dispose();
  }

  void _alCambiarColaboracion() {
    if (mounted) setState(_procesarPosicion);
  }

  void _procesarPosicion() {
    final posicion = widget.colaboracion.ultimaPosicion;
    if (posicion != null) _progreso.actualizar(posicion);
    if (_progreso.llegoAlFinal && !_finalAvisado) {
      _finalAvisado = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _finalizar();
      });
    }
  }

  void _finalizar() => widget.onFinalizarViaje(_progreso.paraderosRecorridos);

  @override
  Widget build(BuildContext context) {
    final colaboracion = widget.colaboracion;
    final paraderos = widget.paraderos;
    final sinSenal = colaboracion.sinSenal;
    final actual = _progreso.actual;
    final siguiente = _progreso.siguiente;
    final metros = _progreso.metrosAlSiguiente;

    return Container(
      color: AppColors.surface,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('EN VIAJE', style: AppText.eyebrow),
                const Spacer(),
                _Insignia(sinSenal: sinSenal),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${widget.ruta.codigo} · ${widget.ruta.nombre}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              sinSenal
                  ? 'Buscando tu señal GPS… Mientras tanto no se envía nada.'
                  : 'Compartiendo tu ubicación como colaborador',
              style: AppText.small,
            ),
            if (!colaboracion.puedeEnviar) ...[
              const SizedBox(height: 12),
              const _AvisoDemostracion(),
            ],
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.etaBox,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.near_me, size: 16, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          actual != null
                              ? 'Cerca de: ${actual.nombre}'
                              : 'Ubicándote en la ruta…',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    siguiente != null
                        ? 'Siguiente: ${siguiente.nombre}'
                        : 'Llegando al destino final',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  if (metros != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Distancia al siguiente paradero:',
                            style: AppText.small,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatearDistancia(metros),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'PARADEROS DEL RECORRIDO',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            for (int i = 0; i < paraderos.length; i++)
              _FilaParaderoEnVivo(
                indice: i,
                paradero: paraderos[i],
                esActual: _progreso.tienePosicion && i == _progreso.indiceActual,
                yaPaso: _progreso.tienePosicion && i < _progreso.indiceActual,
              ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _finalizar,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.dangerStrong,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                icon: const Icon(Icons.stop_circle_outlined, size: 18),
                label: const Text('Finalizar viaje'),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                colaboracion.puedeEnviar
                    ? 'Tu ubicación se comparte de forma anónima. '
                          'Ubicaciones enviadas: ${colaboracion.enviados}'
                    : 'Tu ubicación se comparte de forma anónima.',
                style: AppText.small,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "450 m" o "1.2 km".
String formatearDistancia(double metros) {
  if (metros < 1000) return '${(metros / 10).round() * 10} m';
  return '${(metros / 1000).toStringAsFixed(1)} km';
}

class _Insignia extends StatelessWidget {
  const _Insignia({required this.sinSenal});

  final bool sinSenal;

  @override
  Widget build(BuildContext context) {
    final color = sinSenal ? AppColors.warning : AppColors.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: sinSenal ? AppColors.orangeTile : AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 4, backgroundColor: color),
          const SizedBox(width: 6),
          Text(
            sinSenal ? 'SIN SEÑAL' : 'EN VIVO',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvisoDemostracion extends StatelessWidget {
  const _AvisoDemostracion();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.orangeTile,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 16, color: AppColors.warning),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Modo demostración: tu ubicación solo se usa en este equipo '
              'y no se envía al servidor.',
              style: AppText.small,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaParaderoEnVivo extends StatelessWidget {
  const _FilaParaderoEnVivo({
    required this.indice,
    required this.paradero,
    required this.esActual,
    required this.yaPaso,
  });

  final int indice;
  final Paradero paradero;
  final bool esActual;
  final bool yaPaso;

  @override
  Widget build(BuildContext context) {
    final Color colorPunto;
    final Widget? indicador;

    if (esActual) {
      colorPunto = AppColors.success;
      indicador = Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.greenTile,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(radius: 3, backgroundColor: AppColors.success),
            SizedBox(width: 4),
            Text(
              'Estás aquí',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.success,
              ),
            ),
          ],
        ),
      );
    } else if (yaPaso) {
      colorPunto = AppColors.border;
      indicador = const Icon(Icons.check, size: 14, color: AppColors.textMuted);
    } else {
      colorPunto = AppColors.primary;
      indicador = null;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: esActual ? AppColors.greenTile : Colors.transparent,
              border: Border.all(color: colorPunto, width: esActual ? 2 : 1),
            ),
            child: Text(
              '${indice + 1}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: esActual ? FontWeight.w700 : FontWeight.w500,
                color: esActual ? AppColors.success : AppColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              paradero.nombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: esActual ? FontWeight.w700 : FontWeight.w400,
                color: yaPaso ? AppColors.textMuted : AppColors.text,
              ),
            ),
          ),
          if (indicador != null) ...[const SizedBox(width: 8), indicador],
        ],
      ),
    );
  }
}
