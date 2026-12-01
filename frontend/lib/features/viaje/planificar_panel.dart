import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/app_text.dart';
import '../../data/lugares/buscador_lugares.dart';
import '../map/buses_en_vivo.dart';
import 'busqueda_viaje.dart';
import 'mis_lugares_ui.dart';
import '../../data/viajes/comparto_mi_viaje.dart';
import 'avisame.dart';
import 'comparto_mi_viaje_ui.dart';
import 'avisame_ui.dart';
import 'tarjeta_mi_trayecto.dart';
import 'opcion_viaje_card.dart';
import 'planificador_viaje.dart';
import 'sugerencias_lugares.dart';

/// Panel "¿A dónde vas?". Primero el destino y luego el origen: se eligen
/// con un clic, un toque o las flechas y Enter (sugerencia, lugar frecuente
/// o punto del mapa) y, con los dos, aparecen las líneas sin otro paso. Las
/// sugerencias salen de los paraderos y, desde la 2.ª letra, del buscador
/// de lugares en línea. La mejor queda elegida y se
/// dibuja en el mapa; "Iniciar viaje" abre la guía paso a paso.
class PlanificarPanel extends StatefulWidget {
  const PlanificarPanel({
    super.key,
    required this.planificador,
    this.buscadorLugares,
    this.esDemostracion = false,
    this.controladorScroll,
    this.onReportar,
    this.buses,
  });

  /// Buses en vivo de la línea elegida, para el indicador de colaboradores.
  final SeguidorBuses? buses;

  /// Abre "Reportar un cambio" (null: no se muestra el botón).
  final VoidCallback? onReportar;

  final PlanificadorViaje planificador;

  /// Scroll del panel: en el celular es el de la hoja deslizable.
  final ScrollController? controladorScroll;

  /// Buscador de lugares en línea; sin él solo se sugieren los paraderos.
  final BuscadorLugares? buscadorLugares;

  /// Si es true, la guía avisa que los paraderos son propuestos.
  final bool esDemostracion;

  @override
  State<PlanificarPanel> createState() => _PlanificarPanelState();
}

class _PlanificarPanelState extends State<PlanificarPanel> {
  final _desde = TextEditingController();
  final _hasta = TextEditingController();
  late final _focoDesde = FocusNode(
    onKeyEvent: (_, evento) => _alPulsarTecla(CampoViaje.desde, evento),
  );
  late final _focoHasta = FocusNode(
    onKeyEvent: (_, evento) => _alPulsarTecla(CampoViaje.hasta, evento),
  );
  late final _sugerencias = SugerenciasLugares(
    locales: _p.sugerencias,
    buscador: widget.buscadorLugares,
  );

  /// Con origen y destino elegidos, los campos se resumen en una barra (como
  /// en Moovit); "Cambiar" los vuelve a mostrar.
  bool _editando = false;

  PlanificadorViaje get _p => widget.planificador;

  @override
  void initState() {
    super.initState();
    _p.addListener(_sincronizarTextos);
    _focoDesde.addListener(() => _alCambiarFoco(_focoDesde, CampoViaje.desde));
    _focoHasta.addListener(() => _alCambiarFoco(_focoHasta, CampoViaje.hasta));
    _sincronizarTextos();
  }

  @override
  void dispose() {
    _p.removeListener(_sincronizarTextos);
    _desde.dispose();
    _hasta.dispose();
    _focoDesde.dispose();
    _focoHasta.dispose();
    _sugerencias.dispose();
    super.dispose();
  }

  /// Muestra en cada campo el lugar fijado (por ejemplo, un punto tocado en
  /// el mapa). Si el campo no tiene lugar, se deja lo que se está escribiendo.
  void _sincronizarTextos() {
    final origen = _p.origen;
    final destino = _p.destino;
    if (origen != null && _desde.text != origen.nombre) {
      _desde.text = origen.nombre;
    }
    if (destino != null && _hasta.text != destino.nombre) {
      _hasta.text = destino.nombre;
    }
  }

  void _alCambiarFoco(FocusNode foco, CampoViaje campo) {
    if (foco.hasFocus) {
      _p.activarCampo(campo);
      _sugerencias.consultar(
        _lugar(campo) == null ? _controlador(campo).text : '',
      );
    }
    setState(() {});
  }

  /// Flechas arriba y abajo recorren las sugerencias; Escape las cierra.
  KeyEventResult _alPulsarTecla(CampoViaje campo, KeyEvent evento) {
    if (evento is KeyUpEvent || !_sugerenciasVisibles(campo)) {
      return KeyEventResult.ignored;
    }
    switch (evento.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _sugerencias.moverResaltado(1);
      case LogicalKeyboardKey.arrowUp:
        _sugerencias.moverResaltado(-1);
      case LogicalKeyboardKey.escape:
        _sugerencias.limpiar();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  TextEditingController _controlador(CampoViaje campo) =>
      campo == CampoViaje.desde ? _desde : _hasta;

  FocusNode _foco(CampoViaje campo) =>
      campo == CampoViaje.desde ? _focoDesde : _focoHasta;

  Lugar? _lugar(CampoViaje campo) =>
      campo == CampoViaje.desde ? _p.origen : _p.destino;

  void _fijar(CampoViaje campo, Lugar? lugar) => campo == CampoViaje.desde
      ? _p.fijarOrigen(lugar)
      : _p.fijarDestino(lugar);

  void _alEscribir(CampoViaje campo, String texto) {
    // Escribir sobre un lugar elegido lo deja sin definir otra vez.
    final lugar = _lugar(campo);
    if (lugar != null && lugar.nombre != texto) _fijar(campo, null);
    _sugerencias.consultar(texto);
  }

  /// Fija el lugar y pasa al campo que falta; con los dos, cierra el teclado.
  bool get _escribiendo => _desde.text.isNotEmpty || _hasta.text.isNotEmpty;

  /// "Ir ahora" de Mi trayecto: llena partida y destino de una vez.
  void _usarMiTrayecto(Lugar partida, Lugar llegada) {
    _sugerencias.limpiar();
    _hasta.text = llegada.nombre;
    _desde.text = partida.nombre;
    _p
      ..fijarDestino(llegada)
      ..fijarOrigen(partida);
    FocusScope.of(context).unfocus();
    setState(() => _editando = false);
  }

  void _elegirLugar(CampoViaje campo, Lugar lugar) {
    _sugerencias.limpiar();
    _controlador(campo).text = lugar.nombre;
    _fijar(campo, lugar);
    if (_p.destino == null) {
      _focoHasta.requestFocus();
    } else if (_p.origen == null) {
      _focoDesde.requestFocus();
    } else {
      FocusScope.of(context).unfocus();
      setState(() => _editando = false);
    }
  }

  /// Enter elige la sugerencia resaltada o, si no hay, la primera.
  void _alEnviar(CampoViaje campo) {
    if (!_sugerenciasVisibles(campo)) return;
    final lugar = _sugerencias.elegirConEnter();
    if (lugar != null) _elegirLugar(campo, lugar);
  }

  bool _sugerenciasVisibles(CampoViaje campo) =>
      _foco(campo).hasFocus &&
      _lugar(campo) == null &&
      (_sugerencias.todas.isNotEmpty || _sugerencias.buscaEnLinea);

  void _intercambiar() {
    final texto = _desde.text;
    _desde.text = _hasta.text;
    _hasta.text = texto;
    _sugerencias.limpiar();
    _p.intercambiar();
  }

  void _limpiar() {
    _desde.clear();
    _hasta.clear();
    _sugerencias.limpiar();
    FocusScope.of(context).unfocus();
    _editando = false;
    _p.limpiar();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_p, _sugerencias]),
      builder: (context, _) {
        return SingleChildScrollView(
          controller: widget.controladorScroll,
          padding: const EdgeInsets.all(24),
          // El banner de "Avísame" se ve arriba en todos los estados.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const BannerAvisame(),
              switch (_p.estado) {
                _ when _p.paso != null => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _GuiaViaje(
                      planificador: _p,
                      esDemostracion: widget.esDemostracion,
                    ),
                    if (widget.buses case final buses?) ...[
                      const SizedBox(height: 12),
                      IndicadorColaboradores(seguidor: buses),
                    ],
                  ],
                ),
                EstadoViaje.cargando => const _Cargando(),
                EstadoViaje.error => _Error(onReintentar: _p.reintentar),
                _ => _formulario(),
              },
            ],
          ),
        );
      },
    );
  }

  Widget _formulario() {
    final origen = _p.origen;
    final destino = _p.destino;
    if (origen != null && destino != null && !_editando) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('PLANIFICAR VIAJE', style: AppText.eyebrow),
          const SizedBox(height: 10),
          _ResumenViaje(
            origen: origen,
            destino: destino,
            onCambiar: () => setState(() => _editando = true),
            onIntercambiar: _intercambiar,
            onLimpiar: _limpiar,
            onGuardar: switch (AlcanceMisLugares.of(context)) {
              final mis? => () => guardarEnMisLugares(context, mis, destino),
              null => null,
            },
          ),
          ..._resultados(),
        ],
      );
    }
    final activo = _p.campoActivo;
    final indicacion = activo == CampoViaje.hasta
        ? 'Toca el mapa para fijar tu destino.'
        : 'Toca el mapa para fijar tu origen.';
    final mostrarFrecuentes =
        _p.frecuentes.isNotEmpty &&
        _lugar(activo) == null &&
        _controlador(activo).text.isEmpty;
    final misLugares = AlcanceMisLugares.of(context);
    final mostrarMisLugares =
        misLugares != null &&
        misLugares.lugares.isNotEmpty &&
        _lugar(activo) == null &&
        _controlador(activo).text.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Titulo(),
        const SizedBox(height: 16),
        // Destino y origen en una tarjeta, unidos por la marca del recorrido.
        Container(
          key: const ValueKey('tarjeta-campos'),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
            boxShadow: sombraTarjeta,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _campo(CampoViaje.hasta),
                    const _MarcaRecorrido(),
                    _campo(CampoViaje.desde),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Intercambiar origen y destino',
                    onPressed: _intercambiar,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.indigoTile,
                      minimumSize: const Size(44, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(
                      Icons.swap_vert_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  IconButton(
                    tooltip: 'Limpiar',
                    onPressed: _limpiar,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.field,
                      minimumSize: const Size(44, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.accentTile,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.touch_app_rounded,
                size: 16,
                color: AppColors.accentText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  indicacion,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentText,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_p.origen == null && _p.destino == null && !_escribiendo) ...[
          const SizedBox(height: 18),
          TarjetaMiTrayecto(onUsar: _usarMiTrayecto),
        ],
        if (mostrarMisLugares) ...[
          const SizedBox(height: 18),
          FilaMisLugares(
            misLugares: misLugares,
            onElegir: (lugar) => _elegirLugar(activo, lugar),
          ),
        ],
        if (mostrarFrecuentes) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Destinos rápidos',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final lugar in _p.frecuentes)
                _Ficha(
                  key: ValueKey('frecuente-${lugar.nombre}'),
                  texto: lugar.nombre,
                  onTap: () => _elegirLugar(activo, lugar),
                ),
            ],
          ),
        ],
        ..._resultados(),
        if (widget.onReportar != null) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: widget.onReportar,
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: const Text('Reportar un cambio'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _campo(CampoViaje campo) {
    final esDesde = campo == CampoViaje.desde;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: ValueKey(esDesde ? 'campo-desde' : 'campo-hasta'),
          controller: _controlador(campo),
          focusNode: _foco(campo),
          textInputAction: TextInputAction.done,
          onChanged: (texto) => _alEscribir(campo, texto),
          onSubmitted: (_) => _alEnviar(campo),
          decoration: appInputDecoration(
            hint: esDesde
                ? 'Escribe el punto de partida…'
                : 'Escribe tu destino…',
            icon: esDesde ? Icons.trip_origin_rounded : Icons.place_rounded,
            iconColor: esDesde ? AppColors.primary : AppColors.accentText,
          ),
        ),
        if (_sugerenciasVisibles(campo))
          // En la web, un clic fuera del campo le quita el foco antes de
          // terminar el clic. La región hace que la lista cuente como parte
          // del campo, para que la sugerencia se elija con un solo clic.
          TextFieldTapRegion(
            child: _Sugerencias(
              sugerencias: _sugerencias,
              onElegir: (lugar) => _elegirLugar(campo, lugar),
            ),
          ),
      ],
    );
  }

  List<Widget> _resultados() {
    final etiquetas = destacadas(_p.opciones);
    return switch (_p.estado) {
      EstadoViaje.conResultados => [
        const SizedBox(height: 24),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Líneas que te sirven',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.text,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${_p.opciones.length} '
              '${_p.opciones.length == 1 ? 'opción' : 'opciones'}',
              style: AppText.small,
            ),
          ],
        ),
        if (widget.buses case final buses?) ...[
          const SizedBox(height: 8),
          IndicadorColaboradores(seguidor: buses),
        ],
        for (final (i, opcion) in _p.opciones.indexed) ...[
          const SizedBox(height: 12),
          OpcionViajeCard(
            destacada: etiquetas[i],
            key: ValueKey(claveDeOpcion(opcion, _p.opciones)),
            opcion: opcion,
            elegida: identical(opcion, _p.elegida),
            onTap: () => _p.elegir(opcion),
            onIniciarViaje: _p.iniciarViaje,
            onAvisame: AlcanceAvisame.of(context) == null
                ? null
                : () => abrirAvisame(context, opcion),
          ),
        ],
      ],
      EstadoViaje.sinResultados => [
        const SizedBox(height: 24),
        if (_p.muyCerca)
          _Aviso(
            texto:
                'Todo el trayecto es caminando '
                '(${distanciaMetros(_p.origen!.posicion, _p.destino!.posicion).round()} m).',
            icono: Icons.directions_walk,
          )
        else
          const _Aviso(
            titulo: 'No encontramos una ruta',
            texto: textoSinResultados,
            icono: Icons.search_off,
          ),
      ],
      _ => const [],
    };
  }
}

/// Barra "Desde → Hasta" con el viaje elegido, como en Moovit: deja espacio
/// a los resultados. "Cambiar" vuelve a mostrar los campos.
class _ResumenViaje extends StatelessWidget {
  const _ResumenViaje({
    required this.origen,
    required this.destino,
    required this.onCambiar,
    required this.onIntercambiar,
    required this.onLimpiar,
    this.onGuardar,
  });

  final Lugar origen;
  final Lugar destino;
  final VoidCallback onCambiar;
  final VoidCallback onIntercambiar;
  final VoidCallback onLimpiar;

  /// Guarda el destino en "Mis lugares". Null: la app no tiene la función.
  final VoidCallback? onGuardar;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('resumen-viaje'),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _LineaResumen(
                      etiqueta: 'Desde',
                      lugar: origen,
                      icono: Icons.trip_origin,
                      color: AppColors.success,
                    ),
                    const SizedBox(height: 8),
                    _LineaResumen(
                      etiqueta: 'Hasta',
                      lugar: destino,
                      icono: Icons.place,
                      color: AppColors.danger,
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onGuardar != null)
                    IconButton(
                      key: const ValueKey('guardar-destino'),
                      tooltip: 'Guardar en Mis lugares',
                      onPressed: onGuardar,
                      icon: const Icon(
                        Icons.star_border_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Intercambiar origen y destino',
                    onPressed: onIntercambiar,
                    icon: const Icon(Icons.swap_vert, color: AppColors.text),
                  ),
                  IconButton(
                    tooltip: 'Limpiar',
                    onPressed: onLimpiar,
                    icon: const Icon(Icons.close, color: AppColors.textMuted),
                  ),
                ],
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onCambiar,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Cambiar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _LineaResumen extends StatelessWidget {
  const _LineaResumen({
    required this.etiqueta,
    required this.lugar,
    required this.icono,
    required this.color,
  });

  final String etiqueta;
  final Lugar lugar;
  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icono, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$etiqueta  ', style: AppText.small),
                TextSpan(
                  text: lugar.nombre,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Puntos entre el destino y el origen, alineados con sus íconos.
class _MarcaRecorrido extends StatelessWidget {
  const _MarcaRecorrido();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey('marca-recorrido'),
      height: 14,
      child: Row(
        children: [
          const SizedBox(width: 22.5),
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  width: 3,
                  height: 3,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 18),
          const Expanded(child: Divider(height: 1, color: AppColors.border)),
        ],
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('PLANIFICAR VIAJE', style: AppText.eyebrow),
        SizedBox(height: 6),
        Text(
          '¿A dónde vas?',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: AppColors.text,
          ),
        ),
      ],
    );
  }
}

/// Ícono de la sugerencia: paradero (pasan líneas), calle, zona o lugar.
IconData _iconoDe(TipoLugar tipo) => switch (tipo) {
  TipoLugar.paradero => Icons.directions_bus_outlined,
  TipoLugar.calle => Icons.signpost_outlined,
  TipoLugar.zona => Icons.holiday_village_outlined,
  TipoLugar.lugar => Icons.place_outlined,
};

/// Lista de sugerencias, como en piuratransporta: hasta 5, primero los
/// paraderos y la base propia de Piura (al instante) y, si faltan, los del
/// buscador en línea, con su atribución.
class _Sugerencias extends StatelessWidget {
  const _Sugerencias({required this.sugerencias, required this.onElegir});

  final SugerenciasLugares sugerencias;
  final ValueChanged<Lugar> onElegir;

  @override
  Widget build(BuildContext context) {
    final s = sugerencias;
    final atribucion = s.atribucion;
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, lugar) in s.todas.indexed)
            _FilaSugerencia(
              lugar: lugar,
              resaltada: s.resaltado == i,
              onTap: () => onElegir(lugar),
            ),
          if (s.buscaEnLinea && s.buscando)
            const _NotaSugerencias(
              'Buscando más lugares…',
              icono: Icons.travel_explore,
            )
          else if (s.buscaEnLinea && s.fallo)
            const _NotaSugerencias(
              'No pudimos buscar más lugares. Revisa tu conexión.',
              icono: Icons.cloud_off_outlined,
            )
          else if (s.todas.isEmpty)
            const _NotaSugerencias('No encontramos lugares con ese nombre.'),
          // Los resultados en línea llevan la atribución del servicio.
          if (s.otros.isNotEmpty && atribucion != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
              child: Text(
                atribucion,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilaSugerencia extends StatelessWidget {
  const _FilaSugerencia({
    required this.lugar,
    required this.resaltada,
    required this.onTap,
  });

  final Lugar lugar;
  final bool resaltada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final detalle = lugar.detalle;
    return Material(
      color: resaltada ? AppColors.primarySoft : Colors.transparent,
      child: InkWell(
        key: ValueKey(
          'sugerencia-${lugar.nombre}${detalle == null ? '' : ' · $detalle'}',
        ),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(
                _iconoDe(lugar.tipo),
                size: 16,
                color: lugar.tipo == TipoLugar.paradero
                    ? AppColors.primary
                    : AppColors.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lugar.nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.text,
                      ),
                    ),
                    if (detalle != null)
                      Text(
                        detalle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.small,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotaSugerencias extends StatelessWidget {
  const _NotaSugerencias(this.texto, {this.icono});

  final String texto;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          if (icono != null) ...[
            Icon(icono, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              texto,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.small,
            ),
          ),
        ],
      ),
    );
  }
}

/// Acceso de un clic a un lugar frecuente.
class _Ficha extends StatelessWidget {
  const _Ficha({super.key, required this.texto, required this.onTap});

  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: Material(
        color: AppColors.surface,
        shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(5, 5, 12, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: AppColors.accentTile,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.place_rounded,
                    size: 14,
                    color: AppColors.accentText,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    texto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.texto, required this.icono, this.titulo});

  final String? titulo;
  final String texto;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.etaBox,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Icon(icono, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (titulo != null)
                  Text(
                    titulo!,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                Text(texto, style: AppText.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Titulo(),
        SizedBox(height: 32),
        Center(child: CircularProgressIndicator()),
      ],
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({required this.onReintentar});

  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Titulo(),
        const SizedBox(height: 24),
        const _Aviso(
          texto: 'No pudimos cargar las rutas.',
          icono: Icons.cloud_off_outlined,
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: onReintentar,
          style: appFilledButtonStyle(),
          child: const Text('Reintentar'),
        ),
      ],
    );
  }
}

/// Guía del viaje. Con GPS avanza sola: "Ya llegué" se marca al llegar a la
/// parada, a la bajada y al destino, y "Ya subí" cuando avanza por la ruta a
/// velocidad de vehículo; sin GPS, el pasajero toca los botones. Al llegar
/// al destino el mapa muestra el modal "Viaje finalizado". La ubicación se
/// usa solo en el teléfono, no se comparte.
class _GuiaViaje extends StatelessWidget {
  const _GuiaViaje({required this.planificador, required this.esDemostracion});

  final PlanificadorViaje planificador;
  final bool esDemostracion;

  @override
  Widget build(BuildContext context) {
    final o = planificador.elegida!;
    final paso = planificador.paso!;
    // Pasos con número ("Llegaste" no cuenta): 4, o 7 con transbordo.
    final totalPasos = planificador.totalPasos;
    final numero = planificador.numeroPaso!;
    final destino = planificador.destino!.nombre;
    final tramo = planificador.tramoEnCurso!;
    final segunda = planificador.indiceTramo == 1;
    final codigo = tramo.ruta.codigo ?? tramo.ruta.nombre;
    final frecuencia = tramo.ruta.frecuenciaMinutos;
    final aviso = planificador.avisoBajada;
    final (tituloABordo, detalleABordo) = textosABordo(
      o,
      planificador.paraderosRestantes,
      aviso,
      tramo: planificador.indiceTramo,
    );
    final (titulo, detalle, boton, icono) = switch (paso) {
      PasoViaje.caminarAlParadero => (
        'Camina a la parada',
        '${o.sube.nombre} · ${o.metrosSubida.round()} m '
            '(${o.minutosSubida} min)',
        'Ya llegué',
        Icons.directions_walk,
      ),
      PasoViaje.esperarBus => (
        segunda ? textoSubirSegundaLinea(o) : 'Espera el bus $codigo',
        [
          if (segunda) tramo.sube.nombre,
          frecuencia == null
              ? tramo.ruta.nombre
              : '${tramo.ruta.nombre} · pasa cada ~$frecuencia min',
        ].join(' · '),
        'Ya subí',
        Icons.directions_bus_outlined,
      ),
      PasoViaje.aBordo => (
        tituloABordo,
        detalleABordo,
        'Ya llegué',
        aviso == null
            ? Icons.event_seat_outlined
            : Icons.notifications_active_outlined,
      ),
      PasoViaje.caminarAlTransbordo => (
        textosTransbordo(o).$1,
        textosTransbordo(o).$2,
        'Ya llegué',
        Icons.transfer_within_a_station,
      ),
      PasoViaje.caminarAlDestino => (
        'Camina a tu destino',
        '$destino · ${o.metrosBajada.round()} m (${o.minutosBajada} min)',
        'Ya llegué',
        Icons.directions_walk,
      ),
      PasoViaje.llegaste => (
        'Llegaste',
        destino,
        '',
        Icons.check_circle_outline,
      ),
    };
    final llegaste = paso == PasoViaje.llegaste;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('EN VIAJE', style: AppText.eyebrow),
        const SizedBox(height: 6),
        Text(
          llegaste ? 'Fin del viaje' : 'Paso $numero de $totalPasos',
          style: AppText.small,
        ),
        const SizedBox(height: 8),
        // Barra de progreso: un tramo por paso, los hechos en color.
        Semantics(
          label: llegaste ? 'Viaje completo' : 'Paso $numero de $totalPasos',
          child: ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < totalPasos; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: AnimatedContainer(
                      duration: AppMotion.de(context, AppMotion.media),
                      curve: AppMotion.cambio,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i < numero
                            ? (llegaste
                                  ? AppColors.success
                                  : i == numero - 1
                                  ? AppColors.primaryDark
                                  : AppColors.primary)
                            : AppColors.track,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Cada paso entra deslizándose desde la derecha.
        AnimatedSwitcher(
          duration: AppMotion.de(context, AppMotion.lenta),
          switchInCurve: AppMotion.entrada,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, animacion) => FadeTransition(
            opacity: animacion,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0.08, 0),
                end: Offset.zero,
              ).animate(animacion),
              child: child,
            ),
          ),
          layoutBuilder: (actual, anteriores) => Stack(
            alignment: Alignment.topCenter,
            children: [...anteriores, ?actual],
          ),
          child: KeyedSubtree(
            key: ValueKey((paso, planificador.indiceTramo)),
            child: Container(
              key: const ValueKey('paso-en-curso'),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: llegaste
                    ? AppColors.greenTile
                    : paso == PasoViaje.aBordo && aviso != null
                    ? AppColors.accentTile
                    : AppColors.indigoTile,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BaldosaIcono(
                    icono: icono,
                    fondo: AppColors.surface,
                    color: llegaste
                        ? AppColors.success
                        : paso == PasoViaje.aBordo && aviso != null
                        ? const Color(0xFF9A5B00)
                        : AppColors.primary,
                    tamano: 48,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          detalle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (paso == PasoViaje.aBordo) ...[
          const SizedBox(height: 12),
          _InterruptorCompartir(planificador: planificador),
        ],
        if (paso == PasoViaje.aBordo && planificador.pareceOtraLinea) ...[
          const SizedBox(height: 12),
          const _AvisoOtraLinea(),
        ],
        if (planificador.agradecerCompartir) ...[
          const SizedBox(height: 12),
          const _AgradecimientoCompartir(),
        ],
        if (!llegaste && AlcanceComparteMiViaje.of(context) != null) ...[
          const SizedBox(height: 12),
          BotonCompartirViaje(planificador: planificador),
        ],
        if (!llegaste) ...[
          const SizedBox(height: 16),
          FilledButton(
            onPressed: planificador.avanzarPaso,
            style: appFilledButtonStyle(),
            child: Text(boton),
          ),
          // Con GPS no hace falta tocarlo: se marca solo al llegar.
          if (boton == 'Ya llegué' && planificador.tieneUbicacion) ...[
            const SizedBox(height: 6),
            const Text(
              'Se marca solo cuando llegues',
              textAlign: TextAlign.center,
              style: AppText.small,
            ),
          ],
        ],
        if (!llegaste) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: planificador.salirDelViaje,
            style: appOutlinedButtonStyle(),
            child: const Text('Salir del viaje'),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          esDemostracion
              ? 'Avanza cada paso tú mismo: tu ubicación no se comparte. Los '
                    'paraderos son propuestos: confirma en la calle dónde para '
                    'la línea.'
              : 'Avanza cada paso tú mismo: tu ubicación no se comparte.',
          style: AppText.small,
        ),
      ],
    );
  }
}

/// Interruptor opt-in para compartir la ubicación (GPS colaborativo) mientras
/// se va a bordo. Apagado por defecto; el texto explica la privacidad. Cuando
/// está encendido muestra el indicador "Compartiendo tu ubicación".
class _InterruptorCompartir extends StatelessWidget {
  const _InterruptorCompartir({required this.planificador});

  final PlanificadorViaje planificador;

  @override
  Widget build(BuildContext context) {
    final compartiendo = planificador.compartiendo;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ayudar a otros: compartir mi ubicación (anónima)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tu ubicación se compartirá de forma anónima con otros '
                      'usuarios solo mientras dure el viaje.',
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                value: compartiendo,
                onChanged: planificador.activarCompartir,
              ),
            ],
          ),
          if (compartiendo)
            Padding(
              padding: const EdgeInsets.only(bottom: 8, top: 2),
              child: Row(
                children: [
                  const Icon(
                    Icons.wifi_tethering,
                    size: 16,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Compartiendo tu ubicación',
                      style: AppText.small.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Agradecimiento al pasajero cuando dejó de compartir (al bajar o llegar).
/// Aviso cuando el backend rechazó varios reportes seguidos (422): el GPS no
/// coincide con el recorrido de la línea elegida.
class _AvisoOtraLinea extends StatelessWidget {
  const _AvisoOtraLinea();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.orangeTile,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.alt_route, size: 18, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Parece que no vas en esta línea. ¿Cambiaste de línea?',
              style: AppText.small.copyWith(color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _AgradecimientoCompartir extends StatelessWidget {
  const _AgradecimientoCompartir();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.greenTile,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.favorite_outline,
            size: 18,
            color: AppColors.success,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Gracias por compartir tu ubicación: ayudaste a otros pasajeros.',
              style: AppText.small.copyWith(color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clave de la tarjeta de [opcion]: "opcion-{línea}" o, con transbordo,
/// "opcion-{línea}›{segunda línea}". Si dos líneas distintas se llaman igual,
/// se agrega su id para que la clave no se repita.
String claveDeOpcion(OpcionViaje opcion, List<OpcionViaje> opciones) {
  String nombre(TramoBus t) {
    final repetido = opciones
        .expand((o) => o.tramos)
        .any(
          (x) =>
              x.ruta.nombre == t.ruta.nombre && x.ruta.idRuta != t.ruta.idRuta,
        );
    return repetido ? '${t.ruta.nombre}#${t.ruta.idRuta}' : t.ruta.nombre;
  }

  return 'opcion-${opcion.tramos.map(nombre).join('›')}';
}
