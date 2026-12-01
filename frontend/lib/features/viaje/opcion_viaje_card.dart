import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/app_text.dart';
import '../../data/models/ruta.dart';
import '../routes/ruta_card.dart';
import 'busqueda_viaje.dart';
import 'planificador_viaje.dart';

/// "Sube en Mercado Modelo · 120 m a pie (2 min)".
String textoSubida(OpcionViaje o) =>
    'Sube en ${o.sube.nombre} · ${o.metrosSubida.round()} m a pie '
    '(${o.minutosSubida} min)';

/// "Baja en Real Plaza · 80 m a pie (1 min)": el último paradero del viaje
/// (con transbordo, el de la segunda línea).
String textoBajada(OpcionViaje o) =>
    'Baja en ${o.bajaFinal.nombre} · ${o.metrosBajada.round()} m a pie '
    '(${o.minutosBajada} min)';

String _codigo(Ruta ruta) => ruta.codigo ?? ruta.nombre;

/// "RD-10 › caminar 2 min › RD-12" con transbordo; null si es directa.
String? textoTransbordo(OpcionViaje o) {
  final segundo = o.segundoTramo;
  if (segundo == null) return null;
  return '${_codigo(o.ruta)} › caminar ${o.minutosTransbordo} min › '
      '${_codigo(segundo.ruta)}';
}

/// Paso de la guía entre las dos líneas: "Camina a Óvalo Bolognesi" y
/// "Baja en Sánchez Cerro y camina 150 m (2 min)".
(String, String) textosTransbordo(OpcionViaje o) {
  final segundo = o.segundoTramo!;
  return (
    'Camina a ${segundo.sube.nombre}',
    'Baja en ${o.baja.nombre} y camina ${o.metrosTransbordo.round()} m '
        '(${o.minutosTransbordo} min)',
  );
}

/// "Sube a la línea RD-12": el paso de esperar la segunda línea.
String textoSubirSegundaLinea(OpcionViaje o) =>
    'Sube a la línea ${_codigo(o.segundoTramo!.ruta)}';

/// Metros redondeados a 50 para no aparentar una precisión que no hay.
int _metrosRedondos(double metros) => (metros / 50).round() * 50;

/// Opción encontrada con la caminata relajada: "La línea RD-10 te deja a
/// 900 m de tu destino (≈ 12 min a pie)". Null si la caminata es normal.
String? textoCaminataLarga(OpcionViaje o) {
  if (!o.caminataLarga) return null;
  final linea = _codigo(o.ruta);
  if (o.metrosBajada >= o.metrosSubida) {
    return 'La línea $linea te deja a ${_metrosRedondos(o.metrosBajada)} m '
        'de tu destino (≈ ${o.minutosBajada} min a pie)';
  }
  return 'La línea $linea pasa a ${_metrosRedondos(o.metrosSubida)} m '
      'de tu origen (≈ ${o.minutosSubida} min a pie)';
}

/// Sin ninguna opción, ni con transbordo ni caminando más.
const textoSinResultados =
    'Ninguna línea pasa cerca, ni con un transbordo. Mueve el pin a una '
    'avenida cercana o prueba otro destino.';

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
/// Con transbordo, [tramo] dice en qué línea se va (0 la primera, 1 la
/// segunda).
(String, String) textosABordo(
  OpcionViaje o,
  int? restantes,
  AvisoBajada? aviso, {
  int tramo = 0,
}) {
  final baja = o.tramos[tramo].baja.nombre;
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

/// "En vivo" en la tarjeta: el ETA dice que hay buses o colaboradores
/// reales en la línea.
bool hayBusesEnVivo(OpcionViaje o) {
  final eta = o.eta;
  if (eta == null || eta.simulado) return false;
  return (eta.numeroBuses ?? 0) > 0 || (eta.numeroColaboradores ?? 0) > 0;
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

/// Etiqueta de cada opción ("Más rápida", "Menos caminata"), en el mismo
/// orden que [opciones].
///
/// La primera es la más rápida (las opciones ya vienen ordenadas por
/// tiempo). Si otra camina al menos [ventajaCaminataMetros] menos, esa es la
/// de menos caminata; si no, la más rápida también lo es. Con una sola
/// opción no se destaca nada.
List<String?> destacadas(List<OpcionViaje> opciones) {
  final etiquetas = List<String?>.filled(opciones.length, null);
  if (opciones.length < 2 || opciones.first.fueraDeHorario) return etiquetas;
  var menos = 0;
  for (final (i, o) in opciones.indexed) {
    if (!o.fueraDeHorario && o.metrosTotales < opciones[menos].metrosTotales) {
      menos = i;
    }
  }
  final ventaja = opciones.first.metrosTotales - opciones[menos].metrosTotales;
  if (menos != 0 && ventaja >= ventajaCaminataMetros) {
    etiquetas[0] = 'Más rápida';
    etiquetas[menos] = 'Menos caminata';
  } else {
    etiquetas[0] = 'Más rápida y menos caminata';
  }
  return etiquetas;
}

/// Caminar esto menos que la más rápida la vuelve "Menos caminata".
const ventajaCaminataMetros = 150.0;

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
    this.onAvisame,
    this.destacada,
  });

  /// "Más rápida" o "Menos caminata" (ver [destacadas]).
  final String? destacada;

  final OpcionViaje opcion;
  final bool elegida;
  final VoidCallback? onTap;
  final VoidCallback? onIniciarViaje;

  /// "Avísame cuando llegue": vigila la línea hacia el paradero de subida.
  final VoidCallback? onAvisame;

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
    final transbordo = textoTransbordo(opcion);
    final caminataLarga = textoCaminataLarga(opcion);
    // Un tinte muy ligero del color del bus; elegida, el borde de ese color.
    final bus = ColoresDeEmpresa.de(empresa).colorDeMarca;
    // Sin elegir solo se ve lo esencial y, como mucho, un aviso.
    final aviso = [
      (caminataLarga, Icons.directions_walk, AppColors.warning),
      (transbordo, Icons.transfer_within_a_station, AppColors.primary),
      (fueraDeHorario, Icons.schedule, AppColors.danger),
      (trafico, Icons.traffic, AppColors.warning),
    ].where((a) => a.$1 != null).firstOrNull;
    return PresionSuave(
      escala: 0.985,
      child: Material(
        color: Color.lerp(AppColors.surface, bus, 0.07),
        elevation: elegida ? 6 : 1,
        shadowColor: elegida
            ? bus.withValues(alpha: 0.3)
            : const Color(0x22121B2D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: elegida ? BorderSide(color: bus, width: 2) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          // Al elegirla, los detalles se despliegan en vez de aparecer de golpe.
          child: AnimatedSize(
            duration: AppMotion.de(context, AppMotion.media),
            curve: AppMotion.cambio,
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (destacada case final etiqueta?) ...[
                    _Destacada(etiqueta),
                    const SizedBox(height: 8),
                  ],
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
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.small,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // El tiempo se achica antes de empujar el nombre fuera.
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '≈ ${opcion.minutosTotales} min',
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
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
                            ),
                            if (opcion.pasaje != null)
                              Text(
                                'S/ ${opcion.pasaje!.toStringAsFixed(2)}',
                                style: AppText.label,
                              ),
                            if (hayBusesEnVivo(opcion)) const _EnVivo(),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _Itinerario(opcion: opcion),
                  if (!elegida && aviso != null) ...[
                    const SizedBox(height: 8),
                    _Aviso(icono: aviso.$2, texto: aviso.$1!, color: aviso.$3),
                  ],
                  if (elegida) ...[
                    for (final (texto, icono, color) in [
                      (caminataLarga, Icons.directions_walk, AppColors.warning),
                      (
                        transbordo,
                        Icons.transfer_within_a_station,
                        AppColors.primary,
                      ),
                      (masRapida, Icons.bolt, AppColors.success),
                      (trafico, Icons.traffic, AppColors.warning),
                    ])
                      if (texto != null) ...[
                        const SizedBox(height: 8),
                        _Aviso(icono: icono, texto: texto, color: color),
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
                          _Dato(
                            icono: Icons.signpost_outlined,
                            texto: direccion,
                          ),
                      ],
                    ),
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
                    if (onAvisame != null) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const ValueKey('avisame'),
                        onPressed: onAvisame,
                        style: appOutlinedButtonStyle(),
                        icon: const Icon(
                          Icons.notifications_active_outlined,
                          size: 18,
                        ),
                        label: const Text('Avísame cuando llegue'),
                      ),
                    ],
                  ],
                ],
              ),
            ),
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
    const flecha = Icon(
      Icons.chevron_right,
      size: 18,
      color: AppColors.textMuted,
    );
    final segundo = opcion.segundoTramo;
    return Semantics(
      label:
          '${opcion.minutosSubida} minutos a pie, línea '
          '${opcion.ruta.codigo ?? opcion.ruta.nombre}, '
          '${segundo == null ? '' : '${opcion.minutosTransbordo} minutos a pie, línea ${segundo.ruta.codigo ?? segundo.ruta.nombre}, '}'
          '${opcion.minutosBajada} minutos a pie',
      child: ExcludeSemantics(
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 2,
          runSpacing: 4,
          children: [
            _APie(minutos: opcion.minutosSubida),
            flecha,
            _ChipLinea(ruta: opcion.ruta),
            if (segundo != null) ...[
              flecha,
              _APie(minutos: opcion.minutosTransbordo),
              flecha,
              _ChipLinea(ruta: segundo.ruta),
            ],
            flecha,
            _APie(minutos: opcion.minutosBajada),
          ],
        ),
      ),
    );
  }
}

/// La línea con su color y su código, en la tira del recorrido.
class _ChipLinea extends StatelessWidget {
  const _ChipLinea({required this.ruta});

  final Ruta ruta;

  @override
  Widget build(BuildContext context) {
    // Los colores de su bus, como en Líneas.
    final bus = ColoresDeEmpresa.de(ruta.empresa);
    return Container(
      key: const ValueKey('chip-linea'),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bus.fondo,
        borderRadius: BorderRadius.circular(9),
        border: bus.fondo == Colors.white
            ? Border.all(color: bus.texto.withValues(alpha: 0.4))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.directions_bus_rounded, size: 15, color: bus.texto),
          const SizedBox(width: 4),
          Text(
            ruta.codigo ?? '—',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: bus.texto,
            ),
          ),
        ],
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

/// Hay buses de la línea compartiendo su GPS ahora.
class _EnVivo extends StatelessWidget {
  const _EnVivo();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'En vivo',
      child: ExcludeSemantics(
        child: Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.greenTile,
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(radius: 3.5, backgroundColor: AppColors.success),
              SizedBox(width: 5),
              Text(
                'En vivo',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF00592E),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Insignia "Más rápida" / "Menos caminata" arriba de la tarjeta.
class _Destacada extends StatelessWidget {
  const _Destacada(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final caminata = texto == 'Menos caminata';
    // "Menos caminata" en verde suave con texto oscuro (el blanco sobre el
    // verde no llega al contraste mínimo con letra chica).
    final tinta = caminata ? const Color(0xFF00592E) : Colors.white;
    return Container(
      key: const ValueKey('opcion-destacada'),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: caminata ? AppColors.greenTile : AppColors.primary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            caminata ? Icons.directions_walk_rounded : Icons.bolt_rounded,
            size: 16,
            color: tinta,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              texto,
              style: TextStyle(
                color: tinta,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
