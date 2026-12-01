import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/app_text.dart';
import '../../data/api/almacen_sesion.dart';
import '../../data/lugares/buscador_lugares.dart';
import '../../data/models/lugar.dart';
import '../../data/viajes/comparto_mi_viaje.dart';
import '../../data/viajes/historial_viajes.dart';
import '../../data/models/eta.dart';
import '../../data/models/paradero.dart';
import '../../data/models/ruta.dart';
import '../../data/rutas_repository.dart';
import '../../data/ubicacion/servicio_ubicacion.dart';
import '../routes/ruta_card.dart';
import '../shell/app_shell.dart';
import '../shell/navegacion_app.dart';
import '../shell/shell_scaffold.dart';
import '../viaje/mapa_viaje.dart';
import '../viaje/planificador_viaje.dart';
import '../viaje/planificar_panel.dart';
import 'buses_en_vivo.dart';
import 'ruta_map.dart';
import 'ruta_panel.dart';
import '../reportes/reportar_dialog.dart';
import 'ubicacion_usuario.dart';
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
    this.viaje,
    this.solicitud = 0,
    this.mostrarMapa = true,
    this.servicioUbicacion = const GeolocatorServicioUbicacion(),
    this.sesionUbicacion,
    this.reloj = DateTime.now,
    this.almacen,
  });

  final RutasRepository repository;
  final ServicioUbicacion servicioUbicacion;

  /// Almacenamiento local para recordar la elección de compartir ubicación.
  /// En producción es el cifrado del dispositivo; en pruebas, en memoria.
  final AlmacenSesion? almacen;

  /// Reloj inyectable para el viaje en vivo (duración real y throttle de
  /// reportes GPS). En las pruebas se controla el tiempo.
  final DateTime Function() reloj;

  /// Para pedir el permiso automáticamente solo una vez por sesión, aunque
  /// el mapa se abra varias veces. Sin ella, cada apertura vuelve a pedir.
  final SesionUbicacion? sesionUbicacion;

  /// Buscador de lugares en línea de Planificar viaje (opcional).
  final BuscadorLugares? buscadorLugares;

  /// Base propia de calles y lugares de Piura para las sugerencias.
  final List<Lugar> lugaresConocidos;
  final int? idRuta;

  /// Viaje que Planificar viaje busca al abrirse (sin [idRuta]).
  final PedidoViaje? viaje;

  /// Número del pedido de abrir el mapa (ver NavegacionApp.solicitudMapa): si
  /// cambia, se muestra [idRuta] (o Planificar viaje) aunque sea la misma.
  final int solicitud;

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
      _planificarPedido();
    } else {
      _datos = _cargar();
    }
  }

  /// Si se pidió un viaje (por ejemplo, desde "Ver alternativas"), lo busca.
  void _planificarPedido() {
    final viaje = widget.viaje;
    if (viaje != null) _planificador?.planificar(viaje.origen, viaje.destino);
  }

  @override
  void didUpdateWidget(MapPage anterior) {
    super.didUpdateWidget(anterior);
    if (widget.solicitud == anterior.solicitud) return;
    if (widget.idRuta == null) {
      // "Planificar viaje": si ya hay una búsqueda o un viaje, se conserva,
      // salvo que se pida uno nuevo.
      if (_planificador == null) _iniciarPlanificador();
      _planificarPedido();
    } else {
      _planificador?.dispose();
      _planificador = null;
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
    if (posicion != null) {
      _planificador?.usarUbicacionActual(posicion.punto);
      AlcanceComparteMiViaje.of(context)?.alMoverse(posicion.punto);
    }
  }

  @override
  void dispose() {
    _ubicacion.removeListener(_pasarUbicacionAlPlanificador);
    _planificador?.dispose();
    _ubicacion.dispose();
    super.dispose();
  }

  /// Al bajarse de cada bus, lo guarda en el historial (solo con cuenta;
  /// sin cuenta o sin red no pasa nada y el viaje sigue igual).
  void _registrarTramo(TramoTerminado tramo) {
    if (!mounted) return;
    unawaited(AlcanceHistorialViajes.of(context)?.registrar(tramo));
  }

  void _iniciarPlanificador() {
    _planificador =
        PlanificadorViaje(
            widget.repository,
            lugaresConocidos: widget.lugaresConocidos,
            almacen: widget.almacen,
            reloj: widget.reloj,
          )
          ..alAvisar = _avisarBajada
          ..alTerminarTramo = _registrarTramo
          ..alLlegar = _alLlegarConPlanificador
          ..cargar();
    _pasarUbicacionAlPlanificador();
  }

  /// Al llegar al destino sale solo el modal "Viaje finalizado"; con
  /// "Listo" se cierra la guía y vuelven los resultados.
  void _alLlegarConPlanificador() {
    final planificador = _planificador;
    final opcion = planificador?.elegida;
    if (planificador == null || opcion == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ViajeFinalizadoDialog.mostrar(
        context,
        ruta: opcion.ruta,
        paraderosVisitados: 2 + opcion.paraderosIntermedios.length,
        duracionMinutos: planificador.duracionMinutos ?? 1,
      );
      if (mounted && identical(_planificador, planificador)) {
        planificador.salirDelViaje();
      }
    });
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
      // Sigue los buses en vivo de la línea elegida (o del tramo en curso).
      return ListenableBuilder(
        listenable: planificador,
        builder: (context, _) => SeguimientoBuses(
          fuente: _fuentePosiciones,
          idRuta:
              (planificador.tramoEnCurso ?? planificador.elegida?.primerTramo)
                  ?.ruta
                  .idRuta,
          builder: (context, buses) => _conPlanificador(planificador, buses),
        ),
      );
    }
    return _vistaDeRuta(context);
  }

  FuentePosiciones? get _fuentePosiciones {
    final repo = widget.repository;
    return repo is FuentePosiciones ? repo as FuentePosiciones : null;
  }

  Widget _conPlanificador(
    PlanificadorViaje planificador,
    SeguidorBuses? buses,
  ) {
    return ShellScaffold(
      seccion: SeccionApp.mapa,
      esDemostracion: widget.repository.esDemostracion,
      child: _Disposicion(
        mapa: MapaViaje(
          planificador: planificador,
          esDemostracion: widget.repository.esDemostracion,
          mostrarTeselas: widget.mostrarMapa,
          ubicacion: _ubicacion,
          buses: buses,
        ),
        panel: PlanificarPanel(
          planificador: planificador,
          buscadorLugares: widget.buscadorLugares,
          esDemostracion: widget.repository.esDemostracion,
          onReportar: () => _reportarDesdePlanificador(planificador),
          buses: buses,
        ),
        panelEnHoja: (controlador) => PlanificarPanel(
          planificador: planificador,
          buscadorLugares: widget.buscadorLugares,
          esDemostracion: widget.repository.esDemostracion,
          controladorScroll: controlador,
          onReportar: () => _reportarDesdePlanificador(planificador),
          buses: buses,
        ),
      ),
    );
  }

  Widget _vistaDeRuta(BuildContext context) {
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
            ubicacion: _ubicacion,
            reloj: widget.reloj,
            almacen: widget.almacen,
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
    required this.ubicacion,
    required this.reloj,
    this.almacen,
  });

  final Ruta ruta;
  final List<Paradero> paraderos;
  final List<LatLng> trazado;
  final Eta? eta;
  final bool esDemostracion;
  final bool mostrarMapa;
  final VoidCallback onPlanificarViaje;
  final RutasRepository repository;
  final UbicacionUsuario ubicacion;
  final DateTime Function() reloj;
  final AlmacenSesion? almacen;

  @override
  State<_Contenido> createState() => _ContenidoState();
}

class _ContenidoState extends State<_Contenido> {
  /// Guía de viaje activa cuando el pasajero está a bordo (la misma de
  /// Planificar viaje). Null = se muestra el panel de la ruta.
  PlanificadorViaje? _viaje;
  PasoViaje? _ultimoPaso;

  @override
  void dispose() {
    final viaje = _viaje;
    if (viaje != null) {
      widget.ubicacion.removeListener(_pasarUbicacion);
      viaje.dispose();
    }
    super.dispose();
  }

  /// El GPS compartido del mapa también alimenta la guía a bordo.
  void _pasarUbicacion() {
    final pos = widget.ubicacion.posicion;
    if (pos != null) _viaje?.usarUbicacionActual(pos.punto);
  }

  /// Como en el mapa: el tramo va al historial del registrado.
  void _registrarTramo(TramoTerminado tramo) {
    if (!mounted) return;
    unawaited(AlcanceHistorialViajes.of(context)?.registrar(tramo));
  }

  void _avisarBajada(AvisoBajada _) {
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
  }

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

  /// "Estoy a bordo": pregunta el paradero de bajada y arranca la misma guía
  /// de viaje directamente en el paso a bordo de esta línea.
  Future<void> _estoyABordo() async {
    final bajada = await showDialog<Paradero>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('¿Dónde bajás?'),
        children: [
          for (final p in widget.paraderos)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(p),
              child: Text(p.nombre),
            ),
        ],
      ),
    );
    if (bajada == null || !mounted) return;

    final viaje =
        PlanificadorViaje(
            widget.repository,
            almacen: widget.almacen,
            reloj: widget.reloj,
          )
          ..alAvisar = _avisarBajada
          ..alTerminarTramo = _registrarTramo
          // Al llegar, el modal "Viaje finalizado" sale solo.
          ..alLlegar = () => WidgetsBinding.instance.addPostFrameCallback(
            (_) => _terminarViaje(mostrarResumen: true),
          );
    await viaje.cargar();
    if (!mounted) {
      viaje.dispose();
      return;
    }
    viaje
      ..addListener(_alCambiarViaje)
      ..iniciarABordoDeLinea(widget.ruta, widget.paraderos, bajada: bajada);
    widget.ubicacion.addListener(_pasarUbicacion);
    setState(() {
      _viaje = viaje;
      _ultimoPaso = viaje.paso;
    });
    _pasarUbicacion();
  }

  /// Detecta el fin del viaje (llegó o salió) para cerrar la guía.
  void _alCambiarViaje() {
    final viaje = _viaje;
    if (viaje == null) return;
    final paso = viaje.paso;
    if (paso != null) {
      _ultimoPaso = paso;
      return;
    }
    final llego = _ultimoPaso == PasoViaje.llegaste;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _terminarViaje(mostrarResumen: llego);
    });
  }

  Future<void> _terminarViaje({required bool mostrarResumen}) async {
    final viaje = _viaje;
    if (viaje == null) return;
    final duracion = viaje.duracionMinutos ?? 0;
    final opcion = viaje.elegida;
    final recorridos = opcion == null
        ? widget.paraderos.length
        : 2 + opcion.paraderosIntermedios.length;

    widget.ubicacion.removeListener(_pasarUbicacion);
    viaje.removeListener(_alCambiarViaje);
    viaje.dispose();
    _viaje = null;
    _ultimoPaso = null;

    if (mostrarResumen && mounted) {
      await ViajeFinalizadoDialog.mostrar(
        context,
        ruta: widget.ruta,
        paraderosVisitados: recorridos,
        duracionMinutos: duracion,
      );
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repository;
    return SeguimientoBuses(
      fuente: repo is FuentePosiciones ? repo as FuentePosiciones : null,
      idRuta: widget.ruta.idRuta,
      builder: _conBuses,
    );
  }

  Widget _conBuses(BuildContext context, SeguidorBuses? buses) {
    final viaje = _viaje;
    // Si comparto a bordo, mi propio bus ya es mi punto azul.
    final propia =
        viaje != null && viaje.compartiendo && viaje.paso == PasoViaje.aBordo
        ? widget.ubicacion.posicion?.punto
        : null;
    final Widget mapa = RutaMap(
      key: ValueKey(widget.ruta.idRuta),
      paraderos: widget.paraderos,
      trazado: widget.trazado,
      esDemostracion: widget.esDemostracion,
      mostrarTeselas: widget.mostrarMapa,
      ubicacion: widget.ubicacion,
      buses: buses,
      colorBuses: ColoresDeTono.de(widget.ruta.tono).icono,
      omitirBusCercaDe: propia,
      reloj: widget.reloj,
    );

    final Widget panel = viaje != null
        ? PlanificarPanel(
            planificador: viaje,
            esDemostracion: widget.esDemostracion,
          )
        : RutaPanel(
            ruta: widget.ruta,
            eta: widget.eta,
            paraderos: widget.paraderos,
            onPlanificarViaje: widget.onPlanificarViaje,
            onEstoyABordo: _estoyABordo,
            onReportar: _reportar,
            buses: buses,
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
