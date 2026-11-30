import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/paradero.dart';
import '../../data/paraderos_propuestos.dart';
import '../../data/trazados_piuratransporta.dart';
import '../../data/ubicacion/servicio_ubicacion.dart';
import 'ruta_map.dart';

/// Colores del degradado que cubre el mapa: (izquierda, abajo). El de la
/// izquierda va detrás del saludo y el de abajo detrás de la atribución;
/// los dos dan contraste AA al texto blanco sobre cualquier tesela.
const coloresDegradadoCabecera = (Color(0xE6172463), Color(0xD9172463));

/// Línea que se dibuja en la cabecera: su trazado y unos pocos paraderos
/// cercanos al centro del mapa.
class LineaCabecera {
  const LineaCabecera({
    required this.trazado,
    required this.paraderos,
    required this.tramo,
  });

  final List<LatLng> trazado;
  final List<LatLng> paraderos;

  /// Parte del trazado cerca del centro: por ahí avanza el bus.
  final List<LatLng> tramo;
}

const _distancia = Distance();

/// Metros alrededor del centro por donde se mueve el bus.
const _radioTramo = 500.0;

/// La línea de PiuraTransporta que pasa más cerca de [centro]. Usa los datos
/// que la app ya trae (sin consultas al backend).
LineaCabecera lineaCercana(LatLng centro) {
  var mejorId = trazadosPiuraTransporta.keys.first;
  var mejorIndice = 0;
  var mejorDistancia = double.infinity;
  for (final MapEntry(key: id, value: trazado)
      in trazadosPiuraTransporta.entries) {
    for (var i = 0; i < trazado.length; i++) {
      final d = _distancia(trazado[i], centro);
      if (d < mejorDistancia) {
        mejorDistancia = d;
        mejorId = id;
        mejorIndice = i;
      }
    }
  }
  final trazado = trazadosPiuraTransporta[mejorId]!;
  // El bus va y viene por la parte del trazado que se ve: hasta ~500 m del
  // centro (los marcadores fuera de la vista no se dibujan).
  bool visible(int i) => _distancia(trazado[i], centro) < _radioTramo;
  var desde = mejorIndice;
  var hasta = mejorIndice;
  while (desde > 0 && visible(desde - 1)) {
    desde--;
  }
  while (hasta < trazado.length - 1 && visible(hasta + 1)) {
    hasta++;
  }
  if (desde == hasta) {
    if (hasta < trazado.length - 1) {
      hasta++;
    } else if (desde > 0) {
      desde--;
    }
  }
  final tramo = trazado.sublist(desde, hasta + 1);

  final cercanos = <LatLng>[
    for (final Paradero p in paraderosPropuestos[mejorId] ?? const [])
      LatLng(p.latitud, p.longitud),
  ]..sort((a, b) => _distancia(a, centro).compareTo(_distancia(b, centro)));
  var paraderos = cercanos.take(4).toList();
  // Sin paraderos cargados, se marcan puntos del mismo tramo.
  if (paraderos.isEmpty) {
    paraderos = [
      for (var i = 0; i < tramo.length; i += math.max(1, tramo.length ~/ 3))
        tramo[i],
    ].take(4).toList();
  }
  return LineaCabecera(trazado: trazado, paraderos: paraderos, tramo: tramo);
}

/// Punto a una fracción [t] (0 a 1) del recorrido de [puntos].
LatLng puntoEnTramo(List<LatLng> puntos, double t) {
  if (puntos.length < 2) return puntos.first;
  final largos = <double>[];
  var total = 0.0;
  for (var i = 1; i < puntos.length; i++) {
    final d = _distancia(puntos[i - 1], puntos[i]);
    largos.add(d);
    total += d;
  }
  var falta = t.clamp(0.0, 1.0) * total;
  for (var i = 0; i < largos.length; i++) {
    if (falta <= largos[i] || i == largos.length - 1) {
      final f = largos[i] == 0 ? 0.0 : (falta / largos[i]).clamp(0.0, 1.0);
      final a = puntos[i];
      final b = puntos[i + 1];
      return LatLng(
        a.latitude + (b.latitude - a.latitude) * f,
        a.longitude + (b.longitude - a.longitude) * f,
      );
    }
    falta -= largos[i];
  }
  return puntos.last;
}

/// Fondo decorativo de las cabeceras moradas (Inicio y Login): mapa de OpenStreetMap teñido de
/// morado, una línea real en ámbar con sus paraderos y un bus que la recorre.
/// No recibe toques ni lo leen los lectores de pantalla.
///
/// Sin teselas (pruebas, sin conexión) queda el morado con la línea dibujada.
/// El bus y el punto del usuario se mueven solo si [animar] es true y el
/// sistema no pide reducir animaciones; con la sección oculta, el TickerMode
/// del shell los pausa.
class FondoCabecera extends StatefulWidget {
  const FondoCabecera({
    super.key,
    this.mostrarTeselas = true,
    this.animar = true,
    this.ubicacion,
    this.corrimientoCamara = 0.006,
    this.veloSobreRuta = false,
  });

  final bool mostrarTeselas;
  final bool animar;

  /// Grados que la cámara mira al oeste del centro: el centro (y la línea
  /// que pasa por él) queda corrido a la derecha, lejos del texto.
  final double corrimientoCamara;

  /// true cuando el texto ocupa casi todo el bloque (Login): el degradado
  /// de la izquierda va encima de la ruta, que se apaga detrás del texto y
  /// así el blanco mantiene el contraste AA aunque pase la línea ámbar.
  final bool veloSobreRuta;

  /// Si ya hay permiso, el mapa se centra en el usuario. Nunca lo pide.
  final ServicioUbicacion? ubicacion;

  @override
  State<FondoCabecera> createState() => _FondoCabeceraState();
}

class _FondoCabeceraState extends State<FondoCabecera>
    with SingleTickerProviderStateMixin {
  static const _zoom = 14.5;

  late final AnimationController _movimiento = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );
  final _mapa = MapController();
  var _centro = RutaMap.centroPiura;
  LatLng? _usuario;
  late LineaCabecera _linea = lineaCercana(_centro);
  var _mapaListo = false;

  @override
  void initState() {
    super.initState();
    unawaited(_buscarUsuario());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mover = widget.animar && !MediaQuery.disableAnimationsOf(context);
    if (mover && !_movimiento.isAnimating) {
      _movimiento.repeat();
    } else if (!mover && _movimiento.isAnimating) {
      _movimiento.stop();
    }
  }

  /// Solo consulta el permiso: si ya está concedido, toma una posición.
  Future<void> _buscarUsuario() async {
    final servicio = widget.ubicacion;
    if (servicio == null) return;
    try {
      if (await servicio.verificar() != EstadoPermisoUbicacion.concedido) {
        return;
      }
      final posicion = await servicio.posiciones().first.timeout(
        const Duration(seconds: 8),
      );
      if (!mounted) return;
      setState(() {
        _usuario = posicion.punto;
        _centro = posicion.punto;
        _linea = lineaCercana(_centro);
      });
      if (_mapaListo) _mapa.move(_camara(_centro), _zoom);
    } catch (_) {
      // Sin GPS o sin respuesta: se queda en el centro de Piura.
    }
  }

  /// La cámara mira un poco al oeste del centro (ver
  /// [FondoCabecera.corrimientoCamara]).
  LatLng _camara(LatLng centro) =>
      LatLng(centro.latitude, centro.longitude - widget.corrimientoCamara);

  @override
  void dispose() {
    _movimiento.dispose();
    _mapa.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (izquierda, abajo) = coloresDegradadoCabecera;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.primaryDark),
            FlutterMap(
              mapController: _mapa,
              options: MapOptions(
                initialCenter: _camara(_centro),
                initialZoom: _zoom,
                backgroundColor: AppColors.primaryDark,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
                onMapReady: () => _mapaListo = true,
              ),
              children: [
                if (widget.mostrarTeselas)
                  // Teselas teñidas de morado: se conserva la luz de las
                  // calles y toman el tono de la app.
                  ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      AppColors.primary,
                      BlendMode.color,
                    ),
                    child: TileLayer(
                      urlTemplate: RutaMap.urlTeselas,
                      userAgentPackageName: RutaMap.identificadorApp,
                    ),
                  ),
                // Degradados sobre las teselas y debajo de la línea: el
                // saludo y la atribución se leen, y la línea ámbar resalta.
                SizedBox.expand(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DecoratedBox(
                        key: const ValueKey('cabecera-degradado'),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              izquierda,
                              izquierda.withValues(alpha: 0.25),
                            ],
                            stops: const [0.35, 1],
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [abajo.withValues(alpha: 0.10), abajo],
                            stops: const [0.4, 1],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                PolylineLayer(
                  polylines: [
                    // Brillo suave debajo de la línea.
                    Polyline(
                      points: _linea.trazado,
                      strokeWidth: 12,
                      color: AppColors.ambarMapa.withValues(alpha: 0.28),
                      strokeCap: StrokeCap.round,
                      strokeJoin: StrokeJoin.round,
                    ),
                    Polyline(
                      points: _linea.trazado,
                      strokeWidth: 4,
                      color: AppColors.ambarMapa,
                      strokeCap: StrokeCap.round,
                      strokeJoin: StrokeJoin.round,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    for (final p in _linea.paraderos)
                      Marker(
                        point: p,
                        width: 14,
                        height: 14,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.ambarMapa,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                AnimatedBuilder(
                  animation: _movimiento,
                  builder: (context, _) {
                    final t = _movimiento.value;
                    // Ida y vuelta por el tramo, sin saltos.
                    final ida = t < 0.5 ? t * 2 : 2 - t * 2;
                    final pulso = (math.sin(t * math.pi * 40) + 1) / 2;
                    return MarkerLayer(
                      markers: [
                        if (_usuario case final usuario?)
                          Marker(
                            point: usuario,
                            width: 40,
                            height: 40,
                            child: _PuntoUsuario(pulso: pulso),
                          ),
                        Marker(
                          point: puntoEnTramo(_linea.tramo, ida),
                          width: 26,
                          height: 26,
                          child: const _Bus(key: ValueKey('cabecera-bus')),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
            if (widget.veloSobreRuta)
              DecoratedBox(
                key: const ValueKey('cabecera-velo'),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      izquierda,
                      izquierda,
                      izquierda.withValues(alpha: 0),
                    ],
                    stops: const [0, 0.7, 1],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Bus extends StatelessWidget {
  const _Bus({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.ambarMapa,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.ambarMapa.withValues(alpha: 0.6),
            blurRadius: 10,
          ),
        ],
      ),
      child: const Icon(
        Icons.directions_bus_rounded,
        size: 14,
        color: AppColors.onAccent,
      ),
    );
  }
}

class _PuntoUsuario extends StatelessWidget {
  const _PuntoUsuario({required this.pulso});

  /// 0 a 1: tamaño del halo.
  final double pulso;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 16 + 22 * pulso,
          height: 16 + 22 * pulso,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.35 * (1 - pulso)),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 3),
          ),
        ),
      ],
    );
  }
}

/// Atribución de OpenStreetMap, obligatoria al usar sus teselas (ver
/// docs/diseno/mapa-osm.md). Se ve al abrir y, si [recogerSola], a los
/// pocos segundos queda solo un botón ⓘ que la vuelve a mostrar, como el
/// mapa principal (RichAttributionWidget).
class AtribucionOsm extends StatefulWidget {
  const AtribucionOsm({super.key, this.recogerSola = true});

  final bool recogerSola;

  @override
  State<AtribucionOsm> createState() => _AtribucionOsmState();
}

class _AtribucionOsmState extends State<AtribucionOsm> {
  var _abierta = true;
  Timer? _recoger;

  @override
  void initState() {
    super.initState();
    if (widget.recogerSola) {
      _recoger = Timer(const Duration(seconds: 5), () {
        if (mounted) setState(() => _abierta = false);
      });
    }
  }

  @override
  void dispose() {
    _recoger?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fondo = coloresDegradadoCabecera.$2;
    return Tooltip(
      message: 'Datos del mapa: © OpenStreetMap contributors',
      child: Material(
        key: const ValueKey('atribucion-osm'),
        color: fondo,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            _recoger?.cancel();
            setState(() => _abierta = !_abierta);
          },
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: _abierta ? 8 : 4,
              vertical: 4,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: Colors.white,
                ),
                if (_abierta) ...[
                  const SizedBox(width: 4),
                  const Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 10, color: Colors.white),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
