import 'package:flutter/material.dart';

import '../../core/guardar_archivo.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/banda_encabezado.dart';

import 'package:latlong2/latlong.dart';

import '../../data/models/lugar.dart';
import '../../data/models/resumen_congestion.dart';
import '../../data/rutas_repository.dart';
import '../auth/invitacion_cuenta.dart';
import '../shell/app_shell.dart';
import '../shell/navegacion_app.dart';
import '../shell/shell_scaffold.dart';

/// Franja horaria del histórico del backend (FranjaHoraria.java).
class _Franja {
  const _Franja(this.clave, this.titulo, this.horas);

  final String clave;
  final String titulo;
  final String horas;
}

const _franjas = [
  _Franja('MANANA_PICO', 'Mañana', '6:00 - 9:59'),
  _Franja('MEDIO_DIA', 'Mediodía', '10:00 - 16:59'),
  _Franja('TARDE_PICO', 'Tarde', '17:00 - 20:59'),
  _Franja('NOCHE', 'Noche', '21:00 - 5:59'),
];

String _tituloFranja(String clave) => _franjas
    .firstWhere(
      (f) => f.clave == clave,
      orElse: () => _Franja(clave, clave, ''),
    )
    .titulo;

const _dias = {
  'LUN': 'lunes',
  'MAR': 'martes',
  'MIE': 'miércoles',
  'JUE': 'jueves',
  'VIE': 'viernes',
  'SAB': 'sábado',
  'DOM': 'domingo',
};

String _etiquetaNivel(NivelCongestion? nivel) => switch (nivel) {
  NivelCongestion.alta => 'Tránsito lento',
  NivelCongestion.media => 'Tránsito moderado',
  NivelCongestion.baja => 'Tránsito fluido',
  null => 'Sin datos',
};

Color _colorNivel(NivelCongestion? nivel) => switch (nivel) {
  NivelCongestion.alta => AppColors.danger,
  NivelCongestion.media => AppColors.warning,
  NivelCongestion.baja => AppColors.success,
  null => AppColors.textMuted,
};

Color _fondoNivel(NivelCongestion? nivel) => switch (nivel) {
  NivelCongestion.alta => AppColors.dangerSoft,
  NivelCongestion.media => AppColors.orangeTile,
  NivelCongestion.baja => AppColors.greenTile,
  null => AppColors.field,
};

/// Franja horaria de [hora], igual que FranjaHoraria.java del backend.
String franjaDe(DateTime hora) => switch (hora.hour) {
  >= 6 && < 10 => 'MANANA_PICO',
  >= 10 && < 17 => 'MEDIO_DIA',
  >= 17 && < 21 => 'TARDE_PICO',
  _ => 'NOCHE',
};

/// Ícono que acompaña al nivel: nunca se distingue solo por el color.
IconData _iconoNivel(NivelCongestion? nivel) => switch (nivel) {
  NivelCongestion.alta => Icons.warning_amber_rounded,
  NivelCongestion.media => Icons.remove_circle_outline,
  NivelCongestion.baja => Icons.check_circle_outline,
  null => Icons.help_outline,
};

String _nivelEnPalabras(NivelCongestion nivel) => switch (nivel) {
  NivelCongestion.alta => 'alta',
  NivelCongestion.media => 'media',
  NivelCongestion.baja => 'baja',
};

/// "Actualizado hace 15 min" (el histórico se recalcula cada hora).
String textoActualizado(DateTime cuando, DateTime ahora) {
  final minutos = ahora.difference(cuando).inMinutes;
  if (minutos < 1) return 'Actualizado hace un momento';
  if (minutos < 60) return 'Actualizado hace $minutos min';
  final horas = minutos ~/ 60;
  return 'Actualizado hace $horas ${horas == 1 ? 'hora' : 'horas'}';
}

/// "Basado en 3 líneas y 120 viajes de los últimos 28 días".
String textoBase(int lineas, int viajes) =>
    'Basado en $lineas ${lineas == 1 ? 'línea' : 'líneas'} y $viajes '
    '${viajes == 1 ? 'viaje' : 'viajes'} de los últimos 28 días';

/// Botones de al menos 44 dp de alto (tocables con el dedo).
ButtonStyle _estiloBoton({bool relleno = false}) => OutlinedButton.styleFrom(
  foregroundColor: relleno ? Colors.white : AppColors.primary,
  backgroundColor: relleno ? AppColors.primary : null,
  side: const BorderSide(color: AppColors.primary),
  minimumSize: const Size(0, 44),
  padding: const EdgeInsets.symmetric(horizontal: 14),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
);

/// Pantalla del Estado del Tránsito y Congestión en Piura (RF-04).
///
/// Los datos salen del histórico del backend, que se arma con los viajes que
/// comparten los pasajeros y se recalcula cada hora. Con pocas líneas con
/// datos el nivel general se presenta como referencial, y cada tramo crítico
/// lleva a "Ver alternativas" en Planificar viaje.
class CongestionPage extends StatefulWidget {
  const CongestionPage({
    super.key,
    this.repository,
    this.guardador,
    this.reloj = DateTime.now,
    this.esRegistrado,
    this.mostrarMapa = false,
  });

  /// Si implementa [FuenteCongestion] (el repositorio del backend), de ahí
  /// sale el resumen; también da las líneas y paraderos de los tramos.
  /// Si el panel de arriba carga las teselas del mapa.
  final bool mostrarMapa;

  final RutasRepository? repository;

  /// Entrega el Excel exportado. Por defecto, [GuardadorPorPlataforma]
  /// (descarga en web, compartir en el celular).
  final GuardadorArchivos? guardador;

  /// Hora actual: marca la franja de ahora y la antigüedad de los datos.
  final DateTime Function() reloj;

  /// Fuerza la sesión (pruebas). Null: la lee de [AlcanceCuenta]; sin
  /// cuenta, es un anónimo.
  final bool? esRegistrado;

  @override
  State<CongestionPage> createState() => _CongestionPageState();
}

class _CongestionPageState extends State<CongestionPage> {
  /// Null: "Ahora" (el backend usa la franja y el día actuales).
  String? _franjaSeleccionada;
  Future<ResumenCongestion?>? _carga;
  bool _exportando = false;

  static const _tipoExcel =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  FuenteCongestion? get _fuente {
    final repo = widget.repository;
    return repo is FuenteCongestion ? repo as FuenteCongestion : null;
  }

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  void _cargar() {
    _carga = _fuente?.resumenCongestion(franjaHoraria: _franjaSeleccionada);
  }

  /// Deslizar hacia abajo: vuelve a pedir el resumen.
  Future<void> _refrescar() async {
    setState(_cargar);
    await _carga;
  }

  /// Congestión con adelanto: sin cuenta se ve la de ahora (y la franja en
  /// curso); las otras franjas y el Excel invitan a crear la cuenta.
  bool get _esRegistrado =>
      widget.esRegistrado ?? AlcanceCuenta.of(context)?.esRegistrado ?? false;

  bool _bloqueada(String franja) =>
      !_esRegistrado && franja != franjaDe(widget.reloj());

  void _seleccionar(String? franja) {
    if (franja != null && _bloqueada(franja)) {
      mostrarInvitacionCuenta(
        context,
        mensaje: 'Crea tu cuenta gratis para ver cómo estará más tarde',
      );
      return;
    }
    if (franja == _franjaSeleccionada) return;
    setState(() {
      _franjaSeleccionada = franja;
      _cargar();
    });
  }

  Future<void> _exportar() async {
    if (!_esRegistrado) {
      await mostrarInvitacionCuenta(
        context,
        mensaje: 'Crea tu cuenta gratis para descargar la congestión en Excel',
      );
      return;
    }
    final fuente = _fuente;
    if (fuente == null || _exportando) return;
    setState(() => _exportando = true);
    final mensajes = ScaffoldMessenger.of(context);

    final hoy = widget.reloj();
    final fecha =
        '${hoy.year}-${hoy.month.toString().padLeft(2, '0')}-${hoy.day.toString().padLeft(2, '0')}';
    final nombre = 'congestion-piura-$fecha.xlsx';

    final String mensaje;
    final bytes = await fuente.exportarCongestionExcel();
    if (bytes == null) {
      mensaje = 'No pudimos generar el Excel. Revisa tu conexión e inténtalo de nuevo.';
    } else {
      final guardado =
          await (widget.guardador ?? const GuardadorPorPlataforma()).guardar(
            nombre: nombre,
            bytes: bytes,
            tipo: _tipoExcel,
          );
      mensaje = guardado
          ? 'Listo: $nombre'
          : 'No pudimos guardar el archivo. Inténtalo de nuevo.';
    }

    if (!mounted) return;
    setState(() => _exportando = false);
    mensajes.showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _verMapa(TramoCritico tramo) async {
    final repo = widget.repository;
    int? idRuta = tramo.idRuta;
    if (idRuta == null && repo != null && tramo.codigoRuta != null) {
      for (final r in await repo.listar()) {
        if (r.codigo == tramo.codigoRuta) {
          idRuta = r.idRuta;
          break;
        }
      }
    }
    if (!mounted) return;
    abrirMapa(context, idRuta: idRuta);
  }

  /// Abre Planificar viaje del paradero "desde" al "hasta" del tramo: el
  /// ranking ya considera la congestión, así que muestra otras líneas.
  Future<void> _verAlternativas(TramoCritico tramo) async {
    final repo = widget.repository;
    final idRuta = tramo.idRuta;
    if (repo == null || idRuta == null) return;
    final paraderos = await repo.paraderos(idRuta);
    Lugar? lugar(int? id) {
      for (final p in paraderos) {
        if (p.idParadero == id) {
          return Lugar(
            p.nombre,
            LatLng(p.latitud, p.longitud),
            tipo: TipoLugar.paradero,
          );
        }
      }
      return null;
    }

    final origen = lugar(tramo.idParaderoDesde);
    final destino = lugar(tramo.idParaderoHasta);
    if (!mounted || origen == null || destino == null) return;
    abrirMapa(
      context,
      viaje: PedidoViaje(origen: origen, destino: destino),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ShellScaffold(
      seccion: SeccionApp.congestion,
      // Sin repositorio la pantalla no tiene de dónde sacar datos reales.
      esDemostracion: widget.repository?.esDemostracion ?? true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final esCelular = constraints.maxWidth < 700;
          final relleno = esCelular ? 16.0 : 36.0;
          return RefreshIndicator(
            onRefresh: _refrescar,
            child: SingleChildScrollView(
              key: const Key('congestion-desplazable'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Encabezado(
                    mostrarMapa: widget.mostrarMapa,
                    relleno: relleno,
                    boton: _fuente == null
                        ? null
                        : _BotonExportar(
                            exportando: _exportando,
                            bloqueado: !_esRegistrado,
                            onPressed: _exportar,
                          ),
                  ),
                  const SizedBox(height: 24),
                  _SelectorFranjas(
                    seleccionada: _franjaSeleccionada,
                    franjaActual: franjaDe(widget.reloj()),
                    relleno: relleno,
                    bloqueada: _bloqueada,
                    onSelect: _seleccionar,
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: relleno),
                    child: _fuente == null
                        ? const _Aviso(
                            icono: Icons.cloud_off_outlined,
                            texto:
                                'La congestión se muestra cuando la app está conectada al servidor. '
                                'En el modo de demostración no hay viajes compartidos.',
                          )
                        : FutureBuilder<ResumenCongestion?>(
                            future: _carga,
                            builder: (context, snapshot) {
                              final cargando =
                                  snapshot.connectionState !=
                                  ConnectionState.done;
                              // Al cambiar de franja no parpadea: queda el
                              // contenido anterior atenuado y una barra fina.
                              final previo = snapshot.data;
                              if (cargando && previo != null) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const LinearProgressIndicator(minHeight: 2),
                                    AnimatedOpacity(
                                      opacity: 0.5,
                                      duration: AppMotion.de(
                                        context,
                                        AppMotion.media,
                                      ),
                                      child: IgnorePointer(
                                        child: _Contenido(
                                          resumen: previo,
                                          esCelular: esCelular,
                                          ahora: widget.reloj(),
                                          onVerMapa: _verMapa,
                                          onVerAlternativas: _verAlternativas,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }
                              if (cargando) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 48),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              final resumen = snapshot.data;
                              if (resumen == null) {
                                return _Aviso(
                                  icono: Icons.wifi_off_rounded,
                                  texto: 'No pudimos cargar la congestión. Revisa tu conexión e inténtalo de nuevo.',
                                  accion: OutlinedButton(
                                    onPressed: () => setState(_cargar),
                                    style: _estiloBoton(),
                                    child: const Text('Reintentar'),
                                  ),
                                );
                              }
                              return EntradaSuave(
                                disparador: resumen,
                                child: _Contenido(
                                  resumen: resumen,
                                  esCelular: esCelular,
                                  ahora: widget.reloj(),
                                  onVerMapa: _verMapa,
                                  onVerAlternativas: _verAlternativas,
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({
    required this.relleno,
    this.boton,
    this.mostrarMapa = false,
  });

  final double relleno;
  final bool mostrarMapa;
  final Widget? boton;

  @override
  Widget build(BuildContext context) {
    return BandaEncabezado(
      antetitulo: 'ESTADO DEL TRÁNSITO',
      titulo: 'Congestión en Piura',
      detalle:
          'Cómo está el tránsito en las líneas donde los pasajeros comparten '
          'su viaje. Se actualiza cada hora.',
      accion: boton,
      relleno: relleno,
      anchoMaximo: double.infinity,
      mostrarMapa: mostrarMapa,
    );
  }
}

class _BotonExportar extends StatelessWidget {
  const _BotonExportar({
    required this.exportando,
    required this.bloqueado,
    required this.onPressed,
  });

  final bool exportando;

  /// Sin cuenta: lleva candado e invita a registrarse.
  final bool bloqueado;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: exportando ? null : onPressed,
      style: _estiloBoton(),
      icon: exportando
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              bloqueado ? Icons.lock_outline : Icons.download_rounded,
              size: 18,
            ),
      label: const Text('Exportar a Excel'),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.resumen,
    required this.esCelular,
    required this.ahora,
    required this.onVerMapa,
    required this.onVerAlternativas,
  });

  final ResumenCongestion resumen;
  final bool esCelular;
  final DateTime ahora;
  final ValueChanged<TramoCritico> onVerMapa;
  final ValueChanged<TramoCritico> onVerAlternativas;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TarjetaNivelGeneral(resumen: resumen, ahora: ahora),
        if (!resumen.tieneDatos) ...[
          const SizedBox(height: 16),
          const _Aviso(
            icono: Icons.info_outline,
            texto:
                'Todavía no hay viajes compartidos en esta franja. Cuando los pasajeros '
                'compartan su ubicación durante el viaje, aquí verás cómo está el tránsito.',
          ),
        ],
        const SizedBox(height: 24),
        _TarjetasMetricas(esCelular: esCelular, resumen: resumen),
        if (resumen.tieneDatos) ...[
          const SizedBox(height: 32),
          const Text(
            'TRAMOS CRÍTICOS',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 14),
          if (resumen.tramosCriticos.isEmpty)
            const Text(
              'No hay tramos lentos en esta franja.',
              style: AppText.body,
            )
          else
            for (final tramo in resumen.tramosCriticos)
              _FilaTramoCritico(
                tramo: tramo,
                esCelular: esCelular,
                onVerMapa: () => onVerMapa(tramo),
                onVerAlternativas:
                    tramo.idRuta != null &&
                        tramo.idParaderoDesde != null &&
                        tramo.idParaderoHasta != null
                    ? () => onVerAlternativas(tramo)
                    : null,
              ),
        ],
      ],
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.texto, this.accion});

  final IconData icono;
  final String texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 22, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(texto, style: AppText.body),
                if (accion != null) ...[const SizedBox(height: 12), accion!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Franjas en una sola fila que se desliza de lado: "Ahora" primero y la
/// franja en curso marcada con "ahora".
class _SelectorFranjas extends StatelessWidget {
  const _SelectorFranjas({
    required this.seleccionada,
    required this.franjaActual,
    required this.relleno,
    required this.bloqueada,
    required this.onSelect,
  });

  final String? seleccionada;
  final String franjaActual;
  final double relleno;
  final bool Function(String franja) bloqueada;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: relleno),
      child: Row(
        children: [
          _BotonFranja(
            key: const Key('pestana-AHORA'),
            titulo: 'Ahora',
            activa: seleccionada == null,
            onTap: () => onSelect(null),
          ),
          for (final f in _franjas) ...[
            const SizedBox(width: 8),
            _BotonFranja(
              key: Key('pestana-${f.clave}'),
              titulo: f.titulo,
              subtitulo: f.horas,
              enCurso: f.clave == franjaActual,
              bloqueada: bloqueada(f.clave),
              activa: seleccionada == f.clave,
              onTap: () => onSelect(f.clave),
            ),
          ],
        ],
      ),
    );
  }
}

class _BotonFranja extends StatelessWidget {
  const _BotonFranja({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.enCurso = false,
    this.bloqueada = false,
    required this.activa,
    required this.onTap,
  });

  final String titulo;
  final String? subtitulo;

  /// Es la franja de este momento.
  final bool enCurso;

  /// Pide cuenta: lleva candado y se anuncia así al lector de pantalla.
  final bool bloqueada;
  final bool activa;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = activa ? AppColors.primary : AppColors.text;
    return Semantics(
      selected: activa,
      button: true,
      label: bloqueada
          ? '$titulo${subtitulo == null ? '' : ' $subtitulo'}, requiere cuenta'
          : null,
      excludeSemantics: bloqueada,
      child: Material(
        color: activa ? AppColors.primarySoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: activa ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: activa ? FontWeight.w700 : FontWeight.w500,
                      color: color,
                    ),
                  ),
                  if (subtitulo != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      subtitulo!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                  if (bloqueada) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.lock_outline,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                  ],
                  if (enCurso) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'ahora',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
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

/// Píldora del nivel: color, ícono y texto.
class _PildoraNivel extends StatelessWidget {
  const _PildoraNivel({required this.nivel});

  final NivelCongestion? nivel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _fondoNivel(nivel),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_iconoNivel(nivel), size: 16, color: _colorNivel(nivel)),
          const SizedBox(width: 6),
          Text(
            _etiquetaNivel(nivel),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaNivelGeneral extends StatelessWidget {
  const _TarjetaNivelGeneral({required this.resumen, required this.ahora});

  final ResumenCongestion resumen;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final porClave = {for (final f in resumen.porFranja) f.franjaHoraria: f};
    final dia = _dias[resumen.diaSemana] ?? resumen.diaSemana;
    final actualizado = resumen.actualizadoEn;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Tránsito en las líneas con datos',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              _PildoraNivel(nivel: resumen.nivelGeneral),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Los $dia · ${_tituloFranja(resumen.franjaHoraria)}',
            style: AppText.small,
          ),
          if (resumen.tieneDatos) ...[
            const SizedBox(height: 4),
            Text(
              textoBase(resumen.rutasConDatos, resumen.viajes),
              style: AppText.small,
            ),
          ],
          if (actualizado != null) ...[
            const SizedBox(height: 4),
            Text(textoActualizado(actualizado, ahora), style: AppText.small),
          ],
          if (resumen.tieneDatos && resumen.esReferencial) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.info_outline, size: 16, color: AppColors.primary),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Referencial: todavía pocas líneas con datos',
                      style: TextStyle(fontSize: 13, color: AppColors.text),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          _GraficoFranjas(porClave: porClave, actual: resumen.franjaHoraria),
        ],
      ),
    );
  }
}

/// Una barra por franja del día. La altura es la velocidad promedio (más
/// alta = más rápido), con líneas de referencia en los umbrales de nivel.
class _GraficoFranjas extends StatelessWidget {
  const _GraficoFranjas({required this.porClave, required this.actual});

  final Map<String, FranjaCongestionResumen> porClave;
  final String actual;

  /// Alto del área de las barras (sin el valor de arriba).
  static const _alto = 120.0;

  @override
  Widget build(BuildContext context) {
    final maxima = porClave.values
        .map((f) => f.velocidadPromedio ?? 0)
        .fold<double>(0, (a, b) => a > b ? a : b);
    // La escala llega al menos a 30 km/h para que los umbrales se vean.
    final escala = maxima < 30 ? 30.0 : maxima * 1.1;
    double alto(double kmh) => _alto * kmh / escala;

    return SizedBox(
      height: _alto + 20 + 70,
      child: Stack(
        children: [
          for (final umbral in [
            umbralCongestionAltaKmh,
            umbralCongestionMediaKmh,
          ])
            Positioned(
              key: Key('referencia-${umbral.round()}'),
              left: 0,
              right: 0,
              top: 20 + _alto - alto(umbral),
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    Text(
                      '${umbral.round()}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Expanded(
                      child: CustomPaint(
                        size: Size(double.infinity, 1),
                        painter: _LineaPunteada(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final f in _franjas)
                  Expanded(
                    child: _BarraFranja(
                      franja: f,
                      datos: porClave[f.clave],
                      actual: f.clave == actual,
                      altoMaximo: _alto,
                      alto: alto,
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

class _BarraFranja extends StatelessWidget {
  const _BarraFranja({
    required this.franja,
    required this.datos,
    required this.actual,
    required this.altoMaximo,
    required this.alto,
  });

  final _Franja franja;
  final FranjaCongestionResumen? datos;
  final bool actual;
  final double altoMaximo;
  final double Function(double kmh) alto;

  @override
  Widget build(BuildContext context) {
    final nivel = datos?.nivel;
    final velocidad = datos?.velocidadPromedio;
    final hayDatos = nivel != null && velocidad != null;
    final etiqueta = hayDatos
        ? '${franja.titulo}: congestión ${_nivelEnPalabras(nivel)}, '
              '${velocidad.round()} km/h'
        : '${franja.titulo}: sin datos';

    return Semantics(
      key: Key('barra-${franja.clave}'),
      label: etiqueta,
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: altoMaximo + 20,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (hayDatos) ...[
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${velocidad.round()} km/h',
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    key: Key('barra-relleno-${franja.clave}'),
                    height: alto(velocidad).clamp(4, altoMaximo),
                    width: 36,
                    decoration: BoxDecoration(
                      color: _colorNivel(nivel),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                      border: actual
                          ? Border.all(color: AppColors.text, width: 2)
                          : null,
                    ),
                  ),
                ] else
                  CustomPaint(
                    key: Key('barra-sin-datos-${franja.clave}'),
                    painter: const _ContornoPunteado(),
                    child: const SizedBox(width: 36, height: 28),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_iconoNivel(nivel), size: 14, color: _colorNivel(nivel)),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  switch (nivel) {
                    NivelCongestion.alta => 'Lento',
                    NivelCongestion.media => 'Moderado',
                    NivelCongestion.baja => 'Fluido',
                    null => 'Sin datos',
                  },
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            franja.titulo,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: actual ? AppColors.text : AppColors.textMuted,
              fontWeight: actual ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Línea horizontal punteada (umbrales de nivel).
class _LineaPunteada extends CustomPainter {
  const _LineaPunteada();

  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()
      ..color = AppColors.textMuted
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), pincel);
    }
  }

  @override
  bool shouldRepaint(_LineaPunteada oldDelegate) => false;
}

/// Contorno punteado de una franja sin datos.
class _ContornoPunteado extends CustomPainter {
  const _ContornoPunteado();

  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()
      ..color = AppColors.textMuted
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    void tramos(Offset a, Offset b) {
      final largo = (b - a).distance;
      final paso = (b - a) / largo;
      for (double d = 0; d < largo; d += 6) {
        final fin = d + 3 > largo ? largo : d + 3;
        canvas.drawLine(a + paso * d, a + paso * fin, pincel);
      }
    }

    final w = size.width;
    final h = size.height;
    tramos(Offset.zero, Offset(w, 0));
    tramos(Offset(w, 0), Offset(w, h));
    tramos(Offset(w, h), Offset(0, h));
    tramos(Offset(0, h), Offset.zero);
  }

  @override
  bool shouldRepaint(_ContornoPunteado oldDelegate) => false;
}

class _TarjetasMetricas extends StatelessWidget {
  const _TarjetasMetricas({required this.esCelular, required this.resumen});

  final bool esCelular;
  final ResumenCongestion resumen;

  @override
  Widget build(BuildContext context) {
    final demora = resumen.demoraPromedio;
    final velocidad = resumen.velocidadPromedio;
    final hayDatos = resumen.tieneDatos;

    final tarjetas = [
      _MetricaCard(
        icono: Icons.timer_outlined,
        titulo: 'Demora promedio',
        valor: hayDatos && demora != null
            ? '+${demora.toStringAsFixed(1)} min/km'
            : '—',
        detalle: 'Frente a ir sin tráfico (25 km/h)',
        colorIcono: AppColors.primary,
      ),
      _MetricaCard(
        icono: Icons.speed_outlined,
        titulo: 'Velocidad promedio',
        valor: hayDatos && velocidad != null
            ? '${velocidad.toStringAsFixed(1)} km/h'
            : '—',
        detalle: hayDatos
            ? 'Promedio de las líneas con datos'
            : 'Combis con pasajeros compartiendo su viaje',
        colorIcono: AppColors.warning,
      ),
      _MetricaCard(
        icono: Icons.warning_amber_rounded,
        titulo: 'Puntos críticos',
        valor: hayDatos ? '${resumen.puntosCriticos}' : '—',
        detalle: 'Tramos recorridos a menos de 10 km/h',
        colorIcono: AppColors.danger,
      ),
    ];

    if (esCelular) {
      return Column(
        children: [
          for (final t in tarjetas) ...[t, const SizedBox(height: 12)],
        ],
      );
    }

    return Row(
      children: [
        for (int i = 0; i < tarjetas.length; i++) ...[
          if (i > 0) const SizedBox(width: 16),
          Expanded(child: tarjetas[i]),
        ],
      ],
    );
  }
}

class _MetricaCard extends StatelessWidget {
  const _MetricaCard({
    required this.icono,
    required this.titulo,
    required this.valor,
    required this.detalle,
    required this.colorIcono,
  });

  final IconData icono;
  final String titulo;
  final String valor;
  final String detalle;
  final Color colorIcono;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: valor == '—' ? '$titulo: sin datos' : '$titulo: $valor',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icono, size: 20, color: colorIcono),
                const SizedBox(width: 8),
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              valor,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(detalle, style: AppText.small),
          ],
        ),
      ),
    );
  }
}

class _FilaTramoCritico extends StatelessWidget {
  const _FilaTramoCritico({
    required this.tramo,
    required this.esCelular,
    required this.onVerMapa,
    this.onVerAlternativas,
  });

  final TramoCritico tramo;
  final bool esCelular;
  final VoidCallback onVerMapa;

  /// Null si el backend no envió los paraderos del tramo.
  final VoidCallback? onVerAlternativas;

  @override
  Widget build(BuildContext context) {
    final nivel = tramo.nivel;
    final esAlta = nivel == NivelCongestion.alta;
    final nombre = tramo.hasta == null
        ? tramo.desde
        : '${tramo.desde} → ${tramo.hasta}';
    final linea = tramo.codigoRuta != null
        ? 'Línea ${tramo.codigoRuta}'
        : (tramo.nombreRuta ?? 'Ruta');
    final zona = '$linea · a ${tramo.velocidadPromedio.round()} km/h';

    final icono = Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _fondoNivel(nivel),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(_iconoNivel(nivel), size: 20, color: _colorNivel(nivel)),
    );

    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          nombre,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 3),
        Text(zona, style: AppText.small),
      ],
    );

    final demora = Semantics(
      label:
          '+${tramo.demoraMinutos} min, '
          '${esAlta ? 'congestión alta' : 'congestión media'}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: esCelular
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          Text(
            '+${tramo.demoraMinutos} min',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            esAlta ? 'Congestión Alta' : 'Congestión Media',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );

    final botones = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (onVerAlternativas case final alternativas?)
          OutlinedButton.icon(
            onPressed: alternativas,
            style: _estiloBoton(relleno: true),
            icon: const Icon(Icons.alt_route, size: 18),
            label: const Text('Ver alternativas'),
          ),
        OutlinedButton(
          onPressed: onVerMapa,
          style: _estiloBoton(),
          child: const Text('Ver mapa'),
        ),
      ],
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: esCelular
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    icono,
                    const SizedBox(width: 12),
                    Expanded(child: textos),
                  ],
                ),
                const SizedBox(height: 12),
                demora,
                const SizedBox(height: 12),
                botones,
              ],
            )
          : Row(
              children: [
                icono,
                const SizedBox(width: 14),
                Expanded(child: textos),
                const SizedBox(width: 12),
                demora,
                const SizedBox(width: 16),
                botones,
              ],
            ),
    );
  }
}
