import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/models/paradero.dart';
import '../../data/models/ruta.dart';
import '../../data/ubicacion/servicio_ubicacion.dart';

/// Resumen real del viaje al finalizar: minutos transcurridos y cuántos
/// paraderos se recorrieron de verdad (según la posición GPS).
@immutable
class ResumenViaje {
  const ResumenViaje({
    required this.duracionMinutos,
    required this.paraderosRecorridos,
  });

  final int duracionMinutos;
  final int paraderosRecorridos;
}

/// Panel lateral cuando el usuario está en viaje en vivo (referencia 06-viaje-en-vivo.png).
/// El avance por paraderos y el progreso salen de la posición GPS real del
/// dispositivo (nunca de simulaciones), que también se reporta al backend con
/// un throttle. Sin señal GPS, muestra un estado de espera sin inventar tiempos.
class ViajeEnVivoPanel extends StatefulWidget {
  const ViajeEnVivoPanel({
    super.key,
    required this.ruta,
    required this.paraderos,
    required this.onFinalizarViaje,
    this.esDemostracion = false,
    this.onPosicionGpsRecibida,
    this.servicioUbicacion = const GeolocatorServicioUbicacion(),
    this.reloj = DateTime.now,
    this.throttleReportes = const Duration(seconds: 7),
  });

  final Ruta ruta;
  final List<Paradero> paraderos;

  /// Resumen real del viaje al finalizar (duración y paraderos recorridos).
  final void Function(ResumenViaje resumen) onFinalizarViaje;

  /// true con datos de prueba: habilita "Simular avance" (sin backend).
  final bool esDemostracion;

  /// Posición GPS real a reportar al backend (ya pasó el throttle).
  final void Function(double latitud, double longitud)? onPosicionGpsRecibida;
  final ServicioUbicacion servicioUbicacion;

  /// Reloj inyectable (duración real y throttle de reportes).
  final DateTime Function() reloj;

  /// Tiempo mínimo entre reportes GPS al backend (5 a 10 s).
  final Duration throttleReportes;

  @override
  State<ViajeEnVivoPanel> createState() => _ViajeEnVivoPanelState();
}

class _ViajeEnVivoPanelState extends State<ViajeEnVivoPanel> {
  static const _distancia = Distance();

  int _indiceParaderoActual = 0;
  int _maxIndiceAlcanzado = 0;
  LatLng? _ultimaPosicion;

  /// En modo demostración, "Simular avance" mueve el índice sin GPS.
  bool _avanceDemostracion = false;

  late final DateTime _inicio;
  DateTime? _ultimoReporte;
  StreamSubscription<LatLng>? _gpsSubscription;

  bool get _tieneSenal => _ultimaPosicion != null || _avanceDemostracion;

  @override
  void initState() {
    super.initState();
    _inicio = widget.reloj();
    _iniciarEscuchaGps();
  }

  void _iniciarEscuchaGps() {
    _gpsSubscription = widget.servicioUbicacion.escucharPosicion().listen(
      _alRecibirPosicion,
      onError: (_) {},
    );
  }

  void _alRecibirPosicion(LatLng pos) {
    if (!mounted) return;
    setState(() {
      _ultimaPosicion = pos;
      _indiceParaderoActual = _paraderoMasCercano(pos);
      if (_indiceParaderoActual > _maxIndiceAlcanzado) {
        _maxIndiceAlcanzado = _indiceParaderoActual;
      }
    });
    _reportarSiCorresponde(pos);
  }

  /// Reporta la posición real al backend respetando el throttle: solo si pasó
  /// [ViajeEnVivoPanel.throttleReportes] desde el último envío.
  void _reportarSiCorresponde(LatLng pos) {
    final ahora = widget.reloj();
    final ultimo = _ultimoReporte;
    if (ultimo != null && ahora.difference(ultimo) < widget.throttleReportes) {
      return;
    }
    _ultimoReporte = ahora;
    widget.onPosicionGpsRecibida?.call(pos.latitude, pos.longitude);
  }

  /// Índice del paradero de la línea más cercano a [punto] (idea de
  /// PlanificadorViaje._seguirABordo).
  int _paraderoMasCercano(LatLng punto) {
    var cercano = 0;
    var mejor = double.infinity;
    for (final (i, p) in widget.paraderos.indexed) {
      final d = _distancia(punto, LatLng(p.latitud, p.longitud));
      if (d < mejor) {
        mejor = d;
        cercano = i;
      }
    }
    return cercano;
  }

  void _avanzarParaderoManual() {
    if (_indiceParaderoActual >= widget.paraderos.length - 1) return;
    setState(() {
      _avanceDemostracion = true;
      _indiceParaderoActual++;
      if (_indiceParaderoActual > _maxIndiceAlcanzado) {
        _maxIndiceAlcanzado = _indiceParaderoActual;
      }
    });
    // Nunca reporta al backend: es solo una demostración local.
  }

  void _finalizar() {
    final minutos = widget.reloj().difference(_inicio).inMinutes;
    widget.onFinalizarViaje(
      ResumenViaje(
        duracionMinutos: minutos < 1 ? 1 : minutos,
        paraderosRecorridos: _tieneSenal ? _maxIndiceAlcanzado + 1 : 0,
      ),
    );
  }

  @override
  void dispose() {
    // Cancela la suscripción GPS: al salir o finalizar deja de reportar.
    _gpsSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paraderos = widget.paraderos;
    final tieneParaderos = paraderos.isNotEmpty;
    final paraderoActual = (_tieneSenal && tieneParaderos)
        ? paraderos[_indiceParaderoActual]
        : null;
    final siguienteParadero =
        (_tieneSenal &&
            tieneParaderos &&
            _indiceParaderoActual < paraderos.length - 1)
        ? paraderos[_indiceParaderoActual + 1]
        : null;

    final progreso = (tieneParaderos && paraderos.length > 1)
        ? _indiceParaderoActual / (paraderos.length - 1)
        : 0.0;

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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(radius: 4, backgroundColor: AppColors.danger),
                      SizedBox(width: 6),
                      Text(
                        'EN VIVO',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ),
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
            const Text(
              'Compartiendo tu ubicación como colaborador',
              style: AppText.small,
            ),
            const SizedBox(height: 20),
            if (!_tieneSenal)
              _EsperandoGps()
            else
              _TarjetaAvance(
                paraderoActual: paraderoActual,
                siguienteParadero: siguienteParadero,
                progreso: progreso,
              ),
            const SizedBox(height: 24),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                const Text(
                  'PARADEROS DEL RECORRIDO',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: AppColors.textMuted,
                  ),
                ),
                if (widget.esDemostracion &&
                    _indiceParaderoActual < paraderos.length - 1)
                  TextButton.icon(
                    onPressed: _avanzarParaderoManual,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.skip_next, size: 16),
                    label: const Text('Simular avance', style: TextStyle(fontSize: 11)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            for (int i = 0; i < paraderos.length; i++)
              _FilaParaderoEnVivo(
                indice: i,
                paradero: paraderos[i],
                esActual: _tieneSenal && i == _indiceParaderoActual,
                yaPaso: _tieneSenal && i < _indiceParaderoActual,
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
            const Center(
              child: Text(
                'Tu ubicación se comparte de forma anónima.',
                style: AppText.small,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Estado de espera mientras aún no llega la primera posición GPS. No inventa
/// tiempos ni paraderos.
class _EsperandoGps extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.etaBox,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        children: [
          Icon(Icons.gps_not_fixed, size: 18, color: AppColors.primary),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Esperando tu ubicación GPS…',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta con el paradero actual, el siguiente y el progreso del recorrido,
/// todo derivado de la posición GPS real. El tiempo por paradero solo se
/// muestra si llega un ETA real (hoy el backend aún no lo entrega por paradero).
class _TarjetaAvance extends StatelessWidget {
  const _TarjetaAvance({
    required this.paraderoActual,
    required this.siguienteParadero,
    required this.progreso,
  });

  final Paradero? paraderoActual;
  final Paradero? siguienteParadero;
  final double progreso;

  @override
  Widget build(BuildContext context) {
    final etaActual = paraderoActual?.etaMinutos;
    return Container(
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
                  paraderoActual != null
                      ? 'Cerca de: ${paraderoActual!.nombre}'
                      : 'En ruta',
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
            siguienteParadero != null
                ? 'Siguiente: ${siguienteParadero!.nombre}'
                : 'Llegando al destino final',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          if (etaActual != null) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text('Tiempo al próximo paradero:', style: AppText.small),
                ),
                const SizedBox(width: 8),
                Text(
                  '$etaActual min',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progreso,
              minHeight: 6,
              backgroundColor: AppColors.track,
              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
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
    Color colorPunto;
    Widget indicador;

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
      // Solo ETA real por paradero; si no hay, no se muestra tiempo inventado.
      final eta = paradero.etaMinutos;
      indicador = eta != null
          ? Text('$eta min', style: AppText.small)
          : const SizedBox.shrink();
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
          const SizedBox(width: 8),
          indicador,
        ],
      ),
    );
  }
}
