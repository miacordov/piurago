import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/app_text.dart';
import '../routes/ruta_card.dart';
import 'busqueda_viaje.dart';
import 'planificador_viaje.dart';

/// "Sube en Mercado Modelo · 120 m a pie (2 min)".
String textoSubida(OpcionViaje o) =>
    'Sube en ${o.sube.nombre} · ${o.metrosSubida.round()} m a pie '
    '(${o.minutosSubida} min)';

/// "Baja en Real Plaza · 80 m a pie (1 min)".
String textoBajada(OpcionViaje o) =>
    'Baja en ${o.baja.nombre} · ${o.metrosBajada.round()} m a pie '
    '(${o.minutosBajada} min)';

/// "Pasa cada ~10 min", si se conoce la frecuencia.
String? textoFrecuencia(OpcionViaje o) => o.frecuenciaMinutos == null
    ? null
    : 'Pasa cada ~${o.frecuenciaMinutos} min';

/// Cuánto tarda en venir la unidad: "Llega en ~3 min · en vivo" con
/// pasajeros compartiendo el GPS, "Espera ~5 min en promedio" con la
/// frecuencia, o "Llega en ~7 min (estimado)" con el ETA simulado.
String? textoEspera(OpcionViaje o) {
  if (o.esperaEnVivo) return 'Llega en ~${o.minutosEspera} min · en vivo';
  if (o.frecuenciaMinutos != null) {
    return 'Espera ~${o.minutosEspera} min en promedio';
  }
  if (o.eta != null) return 'Llega en ~${o.minutosEspera} min (estimado)';
  return null;
}

/// "Pasa por Mercado Modelo · UNP · Real Plaza": lugares conocidos de la
/// línea (los primeros cuatro), o null si no se conocen.
String? textoPasaPor(OpcionViaje o) {
  final lugares = o.ruta.lugaresDestacados;
  if (lugares.isEmpty) return null;
  return 'Pasa por ${lugares.take(4).join(' · ')}';
}

/// "6 paraderos en el camino: P2, P3, P4, P5 y 2 más": los paraderos entre
/// la subida y la bajada, o null si no hay ninguno.
String? textoParaderosEnElCamino(OpcionViaje o) {
  final intermedios = o.paraderosIntermedios;
  if (intermedios.isEmpty) return null;
  const nombrados = 4;
  final cantidad = intermedios.length;
  final nombres = intermedios.take(nombrados).map((p) => p.nombre).join(', ');
  final resto = cantidad > nombrados ? ' y ${cantidad - nombrados} más' : '';
  final titulo = cantidad == 1 ? '1 paradero' : '$cantidad paraderos';
  return '$titulo en el camino: $nombres$resto';
}

/// "Toma la que va hacia Catacaos": el letrero de la combi que hay que
/// tomar. Null si no se conoce o si la línea no atiende a esta hora.
String? textoDireccion(OpcionViaje o) {
  final hacia = o.haciaDonde;
  if (hacia == null || o.fueraDeHorario) return null;
  return 'Toma la que va hacia $hacia';
}

/// "Fuera de horario · atiende 06:00–21:00", o null si atiende.
String? textoFueraDeHorario(OpcionViaje o) {
  if (!o.fueraDeHorario) return null;
  final horario = o.ruta.horario;
  return horario == null
      ? 'Fuera de horario'
      : 'Fuera de horario · atiende $horario';
}

/// Título y detalle del paso "a bordo" de la guía. Con GPS cuenta los
/// paraderos que faltan ([restantes]) y muestra el [aviso] para bajarse.
(String, String) textosABordo(
  OpcionViaje o,
  int? restantes,
  AvisoBajada? aviso,
) {
  final baja = o.baja.nombre;
  return switch (aviso) {
    AvisoBajada.aqui => ('Bájate aquí', 'Estás llegando a $baja'),
    AvisoBajada.proxima => (
      'Bájate en la próxima',
      'Prepárate: tu paradero es $baja',
    ),
    null when restantes == null => ('Vas a bordo', 'Bájate cerca de $baja'),
    null => (
      'Vas a bordo',
      '${restantes == 1 ? 'Falta 1 paradero' : 'Faltan $restantes paraderos'}'
          ' · bájate en $baja',
    ),
  };
}

/// "En bus ~9 min": cuánto dura el tramo a bordo. Sin datos de congestión
/// de la línea se avisa que es una estimación: "En bus ~9 min (estimado)".
String textoEnBus(OpcionViaje o) => o.tiempoEnBusEstimado
    ? 'En bus ~${o.minutosEnBus} min (estimado)'
    : 'En bus ~${o.minutosEnBus} min';

/// "Tránsito lento ahora · +4 min": minutos de más en bus por el tráfico de
/// esta franja, o null si la línea va a su ritmo normal.
String? textoTrafico(OpcionViaje o) {
  final demora = o.minutosDemoraPorTrafico;
  if (demora < 1) return null;
  return 'Tránsito lento ahora · +$demora min';
}

/// "Más rápida por menos tráfico" en la primera opción cuando gana por el
/// tráfico (sin los datos de congestión habría ganado otra).
String? textoMasRapida(OpcionViaje o) =>
    o.masRapidaPorMenosTrafico ? 'Más rápida por menos tráfico' : null;

/// "Más lento: saliendo de Grau": el tramo con congestión alta del viaje.
String? textoTramoLento(OpcionViaje o) {
  final tramo = o.tramoMasLento;
  return tramo == null ? null : 'Más lento: saliendo de $tramo';
}

/// Tarjeta de una línea que sirve para el viaje: arriba el nombre de la
/// empresa (así se reconoce el transporte en Piura), la duración
/// aproximada y el pasaje; luego cuánto tarda en venir la unidad y cuánto
/// dura el tramo en bus, el recorrido en una tira (a pie › línea › a pie)
/// y dónde subir y bajar. Un clic la elige (se
/// dibuja en el mapa); la elegida se resalta y muestra "Iniciar viaje".
class OpcionViajeCard extends StatelessWidget {
  const OpcionViajeCard({
    super.key,
    required this.opcion,
    this.elegida = false,
    this.onTap,
    this.onIniciarViaje,
  });

  final OpcionViaje opcion;
  final bool elegida;
  final VoidCallback? onTap;
  final VoidCallback? onIniciarViaje;

  @override
  Widget build(BuildContext context) {
    final ruta = opcion.ruta;
    final empresa = opcion.empresa;
    final frecuencia = textoFrecuencia(opcion);
    final espera = textoEspera(opcion);
    final direccion = textoDireccion(opcion);
    final fueraDeHorario = textoFueraDeHorario(opcion);
    final trafico = textoTrafico(opcion);
    final masRapida = textoMasRapida(opcion);
    final tramoLento = textoTramoLento(opcion);
    return Material(
      color: elegida ? AppColors.background : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: elegida
            ? const BorderSide(color: AppColors.primary, width: 2)
            : const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          empresa ?? ruta.nombre,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        if (empresa != null)
                          Text(
                            ruta.nombre,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.label,
                          ),
                        if (opcion.tipoServicio != null)
                          Text(opcion.tipoServicio!, style: AppText.small),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '≈ ${opcion.minutosTotales} min',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                            const TextSpan(
                              text: '  aprox.',
                              style: AppText.small,
                            ),
                          ],
                        ),
                        maxLines: 1,
                      ),
                      if (opcion.pasaje != null)
                        Text(
                          'S/ ${opcion.pasaje!.toStringAsFixed(2)}',
                          style: AppText.label,
                        ),
                    ],
                  ),
                ],
              ),
              if (masRapida != null) ...[
                const SizedBox(height: 8),
                _Aviso(
                  icono: Icons.bolt,
                  texto: masRapida,
                  color: AppColors.success,
                ),
              ],
              if (trafico != null) ...[
                const SizedBox(height: 8),
                _Aviso(
                  icono: Icons.traffic,
                  texto: trafico,
                  color: AppColors.warning,
                ),
              ],
              if (fueraDeHorario != null) ...[
                const SizedBox(height: 8),
                Text(
                  fueraDeHorario,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  if (espera != null)
                    _Dato(
                      icono: opcion.esperaEnVivo
                          ? Icons.sensors
                          : Icons.schedule,
                      texto: espera,
                    ),
                  _Dato(
                    icono: Icons.directions_bus_outlined,
                    texto: textoEnBus(opcion),
                  ),
                  if (direccion != null)
                    _Dato(icono: Icons.signpost_outlined, texto: direccion),
                ],
              ),
              const SizedBox(height: 8),
              _Itinerario(opcion: opcion),
              const SizedBox(height: 8),
              _FilaTramo(
                icono: Icons.directions_walk,
                texto: textoSubida(opcion),
              ),
              const SizedBox(height: 4),
              _FilaTramo(
                icono: Icons.flag_outlined,
                texto: textoBajada(opcion),
              ),
              if (frecuencia != null) ...[
                const SizedBox(height: 8),
                Text(
                  frecuencia,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.small,
                ),
              ],
              if (elegida) ...[
                for (final texto in [
                  tramoLento,
                  textoPasaPor(opcion),
                  textoParaderosEnElCamino(opcion),
                ].nonNulls) ...[
                  const SizedBox(height: 6),
                  _FilaTramo(icono: Icons.route_outlined, texto: texto),
                ],
              ],
              if (elegida && onIniciarViaje != null) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onIniciarViaje,
                  style: appFilledButtonStyle(),
                  icon: const Icon(Icons.navigation_outlined, size: 18),
                  label: const Text('Iniciar viaje'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tira del recorrido: minutos a pie › línea (con su color) › minutos a pie.
class _Itinerario extends StatelessWidget {
  const _Itinerario({required this.opcion});

  final OpcionViaje opcion;

  @override
  Widget build(BuildContext context) {
    final colores = ColoresDeTono.de(opcion.ruta.tono);
    const flecha = Icon(
      Icons.chevron_right,
      size: 18,
      color: AppColors.textMuted,
    );
    return Semantics(
      label:
          '${opcion.minutosSubida} minutos a pie, línea '
          '${opcion.ruta.codigo ?? opcion.ruta.nombre}, '
          '${opcion.minutosBajada} minutos a pie',
      child: ExcludeSemantics(
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 2,
          runSpacing: 4,
          children: [
            _APie(minutos: opcion.minutosSubida),
            flecha,
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: colores.fondo,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.directions_bus, size: 15, color: colores.icono),
                  const SizedBox(width: 4),
                  Text(
                    opcion.ruta.codigo ?? '—',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colores.icono,
                    ),
                  ),
                ],
              ),
            ),
            flecha,
            _APie(minutos: opcion.minutosBajada),
          ],
        ),
      ),
    );
  }
}

class _APie extends StatelessWidget {
  const _APie({required this.minutos});

  final int minutos;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.directions_walk, size: 16, color: AppColors.textMuted),
        Text('$minutos', style: AppText.small),
      ],
    );
  }
}

class _FilaTramo extends StatelessWidget {
  const _FilaTramo({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.text),
          ),
        ),
      ],
    );
  }
}

/// Dato corto con su ícono ("Espera ~5 min en promedio"), para ponerlo en
/// una fila que se parte si no entra.
class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 16, color: AppColors.primary),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            texto,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
        ),
      ],
    );
  }
}

/// Aviso corto con icono y texto (no solo color, para quien no distingue
/// colores): tráfico lento o la opción que gana por menos tráfico.
class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.texto, required this.color});

  final IconData icono;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icono, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            texto,
            // El color va en el icono; el texto, oscuro para que se lea.
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
        ),
      ],
    );
  }
}
