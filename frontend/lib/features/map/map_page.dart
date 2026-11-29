import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/app_text.dart';
import '../../data/api/http_rutas_repository.dart';
import '../../data/lugares/buscador_lugares.dart';
import '../../data/models/lugar.dart';
import '../../data/models/eta.dart';
import '../../data/models/paradero.dart';
import '../../data/models/ruta.dart';
import '../../data/rutas_repository.dart';
import '../../data/ubicacion/colaboracion_gps.dart';
import '../../data/ubicacion/servicio_ubicacion.dart';
import '../shell/app_shell.dart';
import '../shell/shell_scaffold.dart';
import '../viaje/mapa_viaje.dart';
import '../viaje/planificador_viaje.dart';
import '../viaje/planificar_panel.dart';
import 'confirmar_abordaje_dialog.dart';
import 'ruta_map.dart';
import 'ruta_panel.dart';
import '../reportes/reportar_dialog.dart';
import 'ubicacion_usuario.dart';
import 'viaje_en_vivo_panel.dart';
import 'viaje_finalizado_dialog.dart';

/// Pantalla del mapa, con dos modos de panel:
/// - Planificar viaje ("¿A dónde vas?"), si no se indica una ruta (por
///   ejemplo, al entrar desde "Mapa" en la barra lateral).
/// - Ruta seleccionada, al llegar desde "Ver en mapa". Su panel tiene un
///   botón para pasar a Planificar viaje sin cambiar de pantalla.
class MapPage extends StatefulWidget {
  const MapPage({
    super.key,
    required this.repository,
    this.buscadorLugares,
    this.lugaresConocidos = const [],
    this.idRuta,
    this.mostrarMapa = true,
    this.servicioUbicacion = const GeolocatorServicioUbicacion(),
    this.sesionUbicacion,
  });

  final RutasRepository repository;
  final ServicioUbicacion servicioUbicacion;

  /// Para pedir el permiso automáticamente solo una vez por sesión, aunque
  /// el mapa se abra varias veces. Sin ella, cada apertura vuelve a pedir.
  final SesionUbicacion? sesionUbicacion;

  /// Buscador de lugares en línea de Planificar viaje (opcional).
  final BuscadorLugares? buscadorLugares;

  /// Base propia de calles y lugares de Piura para las sugerencias.
  final List<Lugar> lugaresConocidos;
  final int? idRuta;

  /// false en las pruebas, que no tienen acceso a internet: el mapa se
  /// dibuja sin las teselas de OpenStreetMap.
  final bool mostrarMapa;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _DatosMapa {
  const _DatosMapa(
    this.ruta,
    this.paraderos, [
    this.trazado = const [],
    this.eta,
  ]);

  final Ruta? ruta;
  final List<Paradero> paraderos;
  final List<LatLng> trazado;

  /// Próxima unidad según el backend, si el repositorio la da.
  final Eta? eta;
}

class _MapPageState extends State<MapPage> {
  late Future<_DatosMapa> _datos;
  PlanificadorViaje? _planificador;

  /// Se comparte entre el mapa de la ruta y el de Planificar viaje.
  late final UbicacionUsuario _ubicacion;

  @override
  void initState() {
    super.initState();
    _ubicacion = UbicacionUsuario(
      widget.servicioUbicacion,
      sesion: widget.sesionUbicacion,
    )..iniciar();
    _ubicacion.addListener(_pasarUbicacionAlPlanificador);
    if (widget.idRuta == null) {
      _iniciarPlanificador();
    } else {
      _datos = _cargar();
    }
  }

  void _reportarDesdePlanificador(PlanificadorViaje planificador) {
    mostrarReportarDialog(
      context,
      rutas: planificador.rutas,
      fuente: fuenteReportesDe(widget.repository),
      ubicacion: _ubicacion.posicion?.punto,
    );
  }

  /// Aviso para bajarse: vibra y suena para que no haga falta mirar la
  /// pantalla.
  void _avisarBajada(AvisoBajada _) {
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
  }

  /// El planificador toma la posición del GPS como origen.
  void _pasarUbicacionAlPlanificador() {
    final posicion = _ubicacion.posicion;
    if (posicion != null) _planificador?.usarUbicacionActual(posicion.punto);
  }

  @override
  void dispose() {
    _ubicacion.removeListener(_pasarUbicacionAlPlanificador);
    _planificador?.dispose();
    _ubicacion.dispose();
    super.dispose();
  }

  void _iniciarPlanificador() {
    _planificador =
        PlanificadorViaje(
            widget.repository,
            lugaresConocidos: widget.lugaresConocidos,
          )
          ..alAvisar = _avisarBajada
          ..cargar();
    _pasarUbicacionAlPlanificador();
  }

  void _planificarViaje() {
    setState(_iniciarPlanificador);
  }

  Future<_DatosMapa> _cargar() async {
    final rutas = await widget.repository.listar();
    if (rutas.isEmpty) return const _DatosMapa(null, []);
    final ruta = rutas.firstWhere(
      (r) => r.idRuta == widget.idRuta,
      orElse: () => rutas.first,
    );
    final repo = widget.repository;
    final (paraderos, trazado, eta) = await (
      repo.paraderos(ruta.idRuta),
      repo.trazado(ruta.idRuta),
      repo is FuenteEta
          ? (repo as FuenteEta).eta(ruta.idRuta)
          : Future<Eta?>.value(),
    ).wait;
    return _DatosMapa(ruta, paraderos, trazado, eta);
  }

  void _recargar() {
    setState(() {
      _datos = _cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final planificador = _planificador;
    if (planificador != null) {
      return ShellScaffold(
        seccion: SeccionApp.mapa,
        esDemostracion: widget.repository.esDemostracion,
        child: _Disposicion(
          mapa: MapaViaje(
            planificador: planificador,
            esDemostracion: widget.repository.esDemostracion,
            mostrarTeselas: widget.mostrarMapa,
            ubicacion: _ubicacion,
          ),
          panel: PlanificarPanel(
            planificador: planificador,
            buscadorLugares: widget.buscadorLugares,
            esDemostracion: widget.repository.esDemostracion,
            onReportar: () => _reportarDesdePlanificador(planificador),
          ),
          panelEnHoja: (controlador) => PlanificarPanel(
            planificador: planificador,
            buscadorLugares: widget.buscadorLugares,
            esDemostracion: widget.repository.esDemostracion,
            controladorScroll: controlador,
            onReportar: () => _reportarDesdePlanificador(planificador),
          ),
        ),
      );
    }
    return ShellScaffold(
      seccion: SeccionApp.mapa,
      esDemostracion: widget.repository.esDemostracion,
      child: FutureBuilder<_DatosMapa>(
        future: _datos,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _Aviso(
              titulo: 'No pudimos cargar el mapa',
              detalle: 'Revisa tu conexión e inténtalo de nuevo.',
              accion: FilledButton(
                onPressed: _recargar,
                style: appCompactButtonStyle(),
                child: const Text('Reintentar'),
              ),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final ruta = snapshot.data?.ruta;
          if (ruta == null) {
            return const _Aviso(
              titulo: 'Todavía no hay rutas',
              detalle: 'Cuando se carguen, podrás verlas en el mapa.',
            );
          }
          return _Contenido(
            ruta: ruta,
            paraderos: snapshot.data!.paraderos,
            trazado: snapshot.data!.trazado,
            eta: snapshot.data!.eta,
            esDemostracion: widget.repository.esDemostracion,
            mostrarMapa: widget.mostrarMapa,
            onPlanificarViaje: _planificarViaje,
            repository: widget.repository,
            servicioUbicacion: widget.servicioUbicacion,
            ubicacion: _ubicacion,
          );
        },
      ),
    );
  }
}

class _Contenido extends StatefulWidget {
  const _Contenido({
    required this.ruta,
    required this.paraderos,
    required this.trazado,
    this.eta,
    required this.esDemostracion,
    required this.mostrarMapa,
    required this.onPlanificarViaje,
    required this.repository,
    required this.servicioUbicacion,
    required this.ubicacion,
  });

  final Ruta ruta;
  final List<Paradero> paraderos;
  final List<LatLng> trazado;
  final Eta? eta;
  final bool esDemostracion;
  final bool mostrarMapa;
  final VoidCallback onPlanificarViaje;
  final RutasRepository repository;
  final ServicioUbicacion servicioUbicacion;
  final UbicacionUsuario ubicacion;

  @override
  State<_Contenido> createState() => _ContenidoState();
}

class _ContenidoState extends State<_Contenido> {
  bool _enViaje = false;

  /// Abre "Reportar un cambio" con esta línea ya elegida.
  Future<void> _reportar() async {
    List<Ruta> rutas;
    try {
      rutas = await widget.repository.listar();
    } catch (_) {
      rutas = [widget.ruta];
    }
    if (!mounted) return;
    await mostrarReportarDialog(
      context,
      rutas: rutas,
      fuente: fuenteReportesDe(widget.repository),
      idRuta: widget.ruta.idRuta,
      ubicacion: widget.ubicacion.posicion?.punto,
    );
  }

  /// Viaje en curso: existe solo entre el abordaje y el fin del viaje.
  ColaboracionGps? _colaboracion;
  DateTime? _inicioViaje;
  bool _finalizando = false;

  @override
  void dispose() {
    _colaboracion?.dispose();
    super.dispose();
  }

  /// Flujo del GPS colaborativo: 1) confirmación de abordaje (consentimiento),
  /// 2) permiso del sistema, 3) recién entonces se abre el GPS. Si falta el
  /// permiso no se envía nada y se explica por qué.
  Future<void> _iniciarViaje() async {
    final confirmado = await ConfirmarAbordajeDialog.mostrar(
      context,
      widget.ruta,
    );
    if (confirmado != true || !mounted) return;

    final colaboracion = ColaboracionGps(
      servicio: widget.servicioUbicacion,
      enviar: _enviadorGps(),
    );
    final estado = await colaboracion.iniciar();
    if (!mounted) {
      colaboracion.dispose();
      return;
    }
    if (estado != EstadoPermisoUbicacion.concedido) {
      colaboracion.dispose();
      await _avisarSinPermiso(estado);
      return;
    }
    setState(() {
      _colaboracion = colaboracion;
      _inicioViaje = DateTime.now();
      _finalizando = false;
      _enViaje = true;
    });
  }

  /// Solo el repositorio real envía al backend; en el modo demostración no.
  EnviarPosicion? _enviadorGps() {
    final repo = widget.repository;
    if (repo is! HttpRutasRepository) return null;
    final idRuta = widget.ruta.idRuta;
    return (punto) => repo.reportarGps(
      idRuta: idRuta,
      latitud: punto.latitude,
      longitud: punto.longitude,
    );
  }

  Future<void> _avisarSinPermiso(EstadoPermisoUbicacion estado) {
    final servicio = widget.servicioUbicacion;
    final gpsApagado = estado == EstadoPermisoUbicacion.servicioDesactivado;
    final irAjustes =
        !servicio.esWeb &&
        (gpsApagado || estado == EstadoPermisoUbicacion.denegadoParaSiempre);
    final detalle = gpsApagado
        ? 'El GPS de tu equipo está apagado, así que no se envió ningún dato.'
        : servicio.esWeb
        ? 'No diste permiso de ubicación, así que no se envió ningún dato. '
              'Puedes activarlo desde el candado de la barra de direcciones.'
        : 'No diste permiso de ubicación, así que no se envió ningún dato.';
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('No podemos compartir tu ubicación'),
        content: Text(
          '$detalle\n\nPuedes seguir consultando rutas, paraderos y tiempos '
          'sin compartirla.',
        ),
        actions: [
          if (irAjustes)
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                gpsApagado
                    ? servicio.abrirAjustesUbicacion()
                    : servicio.abrirAjustesApp();
              },
              child: Text(gpsApagado ? 'Activar GPS' : 'Abrir ajustes'),
            ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  /// Lo llama el botón "Finalizar viaje" o la llegada al último paradero.
  /// Primero detiene el GPS y luego muestra el resumen.
  Future<void> _finalizarViaje(int paraderosRecorridos) async {
    if (_finalizando) return;
    _finalizando = true;
    _colaboracion?.detener();
    final inicio = _inicioViaje ?? DateTime.now();
    final duracion = DateTime.now().difference(inicio).inMinutes;

    await ViajeFinalizadoDialog.mostrar(
      context,
      ruta: widget.ruta,
      paraderosVisitados: paraderosRecorridos,
      duracionMinutos: duracion,
    );
    if (!mounted) return;
    final colaboracion = _colaboracion;
    setState(() {
      _enViaje = false;
      _colaboracion = null;
      _inicioViaje = null;
    });
    colaboracion?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget mapa = RutaMap(
      key: ValueKey(widget.ruta.idRuta),
      paraderos: widget.paraderos,
      trazado: widget.trazado,
      esDemostracion: widget.esDemostracion,
      mostrarTeselas: widget.mostrarMapa,
      ubicacion: widget.ubicacion,
    );

    final Widget panel = _enViaje
        ? ViajeEnVivoPanel(
            ruta: widget.ruta,
            paraderos: widget.paraderos,
            colaboracion: _colaboracion!,
            onFinalizarViaje: _finalizarViaje,
          )
        : RutaPanel(
            ruta: widget.ruta,
            eta: widget.eta,
            paraderos: widget.paraderos,
            onPlanificarViaje: widget.onPlanificarViaje,
            onCompartirRuta: _iniciarViaje,
            onReportar: _reportar,
          );

    return _Disposicion(mapa: mapa, panel: panel);
  }
}

/// Mapa y panel: en pantallas de 700 px o más, el panel de 359 px va a la
/// derecha; en las angostas, el mapa arriba (hasta 420 px) y el panel debajo.
class _Disposicion extends StatelessWidget {
  const _Disposicion({
    required this.mapa,
    required this.panel,
    this.panelEnHoja,
  });

  final Widget mapa;
  final Widget panel;

  /// Si se indica, en pantallas angostas el mapa ocupa todo y el panel es
  /// una hoja que se desliza desde abajo (como en Moovit y piuratransporta).
  final Widget Function(ScrollController controlador)? panelEnHoja;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final enHoja = panelEnHoja;
        if (constraints.maxWidth < 700 && enHoja != null) {
          return Stack(
            children: [
              Positioned.fill(child: mapa),
              DraggableScrollableSheet(
                initialChildSize: 0.55,
                minChildSize: 0.2,
                maxChildSize: 0.95,
                snap: true,
                snapSizes: const [0.55],
                builder: (context, controlador) => Material(
                  color: AppColors.surface,
                  elevation: 8,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      enHoja(controlador),
                      // Asa para arrastrar la hoja.
                      Positioned(
                        top: 8,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            width: 36,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.track,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }
        if (constraints.maxWidth >= 700) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: mapa),
              Container(
                width: 359,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(left: BorderSide(color: AppColors.border)),
                ),
                child: panel,
              ),
            ],
          );
        }
        return Column(
          children: [
            SizedBox(
              height: math.min(420, constraints.maxHeight * 0.5),
              child: mapa,
            ),
            Expanded(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: panel,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.titulo, required this.detalle, this.accion});

  final String titulo;
  final String detalle;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            Text(detalle, textAlign: TextAlign.center, style: AppText.body),
            if (accion != null) ...[const SizedBox(height: 16), accion!],
          ],
        ),
      ),
    );
  }
}
