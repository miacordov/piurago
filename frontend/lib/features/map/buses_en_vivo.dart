import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/posicion_bus.dart';
import '../../data/rutas_repository.dart';
import '../viaje/busqueda_viaje.dart';

/// Un bus en vivo a esta distancia o menos de mi GPS es el mío (estoy
/// compartiendo a bordo): no se dibuja dos veces.
const distanciaBusPropioMetros = 25.0;

/// Un dato más nuevo que esto se marca con un pulso.
const datoFrescoSegundos = 20;

/// "hace 15 s" o "hace 2 min".
String textoEdad(int segundos) {
  final s = math.max(0, segundos);
  return s < 60 ? 'hace $s s' : 'hace ${s ~/ 60} min';
}

/// Indicador del panel: cuántos pasajeros comparten su GPS en la línea.
/// Null mientras no se sepa.
String? textoColaboradores(int? colaboradores) => switch (colaboradores) {
  null => null,
  0 => 'Sin colaboradores ahora: tiempo estimado',
  1 => '1 colaborador en vivo en esta línea',
  final n => '$n colaboradores en vivo en esta línea',
};

/// Los buses que se dibujan: todos menos el propio (a
/// [distanciaBusPropioMetros] o menos de [propia], si comparto a bordo).
List<PosicionBus> busesVisibles(List<PosicionBus> buses, {LatLng? propia}) {
  if (propia == null) return buses;
  return [
    for (final b in buses)
      if (distanciaMetros(b.punto, propia) > distanciaBusPropioMetros) b,
  ];
}

/// Consulta los buses en vivo de una línea cada [intervalo] (8 s). Se pausa
/// en segundo plano, se detiene al destruirse y, ante errores, espacia los
/// reintentos (el doble cada vez, hasta [esperaMaxima]).
class SeguidorBuses extends ChangeNotifier {
  SeguidorBuses({
    required this.fuente,
    this.intervalo = const Duration(seconds: 8),
    this.esperaMaxima = const Duration(seconds: 60),
  });

  final FuentePosiciones fuente;
  final Duration intervalo;
  final Duration esperaMaxima;

  int? _idRuta;
  Timer? _timer;
  bool _pausado = false;
  bool _destruido = false;
  int _fallos = 0;

  /// Cada consulta lleva un número: si mientras tanto se cambió de línea, se
  /// pausó o se destruyó, la respuesta vieja se descarta.
  int _generacion = 0;

  List<PosicionBus> _posiciones = const [];
  int? _colaboradores;

  int? get idRuta => _idRuta;
  List<PosicionBus> get posiciones => _posiciones;

  /// Colaboradores activos según la última respuesta; null si todavía no
  /// hubo ninguna.
  int? get colaboradores => _colaboradores;
  bool get pausado => _pausado;

  /// Empieza a seguir [idRuta] (null deja de seguir). Borra los buses de la
  /// línea anterior.
  void seguir(int? idRuta) {
    if (idRuta == _idRuta) return;
    _idRuta = idRuta;
    _timer?.cancel();
    _generacion++;
    _fallos = 0;
    _posiciones = const [];
    _colaboradores = null;
    if (idRuta != null && !_pausado) _consultar();
    notifyListeners();
  }

  /// La app pasó a segundo plano: no consulta.
  void pausar() {
    _pausado = true;
    _timer?.cancel();
    _generacion++;
  }

  /// La app volvió: consulta enseguida.
  void reanudar() {
    if (!_pausado) return;
    _pausado = false;
    _consultar();
  }

  Duration get _espera {
    if (_fallos == 0) return intervalo;
    final ms = intervalo.inMilliseconds * math.pow(2, _fallos);
    return Duration(
      milliseconds: math.min(ms, esperaMaxima.inMilliseconds).toInt(),
    );
  }

  Future<void> _consultar() async {
    final id = _idRuta;
    if (id == null || _pausado || _destruido) return;
    _timer?.cancel();
    final generacion = ++_generacion;
    PosicionesRuta? respuesta;
    try {
      respuesta = await fuente.posiciones(id);
    } catch (_) {
      respuesta = null;
    }
    if (_destruido || generacion != _generacion) return;
    if (respuesta == null) {
      _fallos++;
    } else {
      _fallos = 0;
      _posiciones = respuesta.posiciones;
      _colaboradores = respuesta.colaboradoresActivos;
      notifyListeners();
    }
    _timer = Timer(_espera, _consultar);
  }

  @override
  void dispose() {
    _destruido = true;
    _timer?.cancel();
    super.dispose();
  }
}

/// Dueño de un [SeguidorBuses] para la línea [idRuta]: lo pausa cuando la
/// app pasa a segundo plano y lo detiene al destruirse. Sin [fuente] (el
/// repositorio no da posiciones) el [builder] recibe null.
class SeguimientoBuses extends StatefulWidget {
  const SeguimientoBuses({
    super.key,
    required this.fuente,
    required this.idRuta,
    required this.builder,
  });

  final FuentePosiciones? fuente;
  final int? idRuta;
  final Widget Function(BuildContext context, SeguidorBuses? seguidor) builder;

  @override
  State<SeguimientoBuses> createState() => _SeguimientoBusesState();
}

class _SeguimientoBusesState extends State<SeguimientoBuses> {
  SeguidorBuses? _seguidor;
  AppLifecycleListener? _ciclo;

  @override
  void initState() {
    super.initState();
    final fuente = widget.fuente;
    if (fuente == null) return;
    final seguidor = SeguidorBuses(fuente: fuente)..seguir(widget.idRuta);
    _seguidor = seguidor;
    _ciclo = AppLifecycleListener(
      onHide: () {
        _enSegundoPlano = true;
        _actualizarPausa();
      },
      onShow: () {
        _enSegundoPlano = false;
        _actualizarPausa();
      },
    );
  }

  bool _enSegundoPlano = false;
  bool _oculto = false;

  /// Consulta solo si la app está al frente y la pantalla está visible (en el
  /// shell, una sección oculta tiene TickerMode apagado).
  void _actualizarPausa() {
    final seguidor = _seguidor;
    if (seguidor == null) return;
    if (_enSegundoPlano || _oculto) {
      seguidor.pausar();
    } else {
      seguidor.reanudar();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _oculto = !TickerMode.valuesOf(context).enabled;
    _actualizarPausa();
  }

  @override
  void didUpdateWidget(SeguimientoBuses anterior) {
    super.didUpdateWidget(anterior);
    _seguidor?.seguir(widget.idRuta);
  }

  @override
  void dispose() {
    _ciclo?.dispose();
    _seguidor?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _seguidor);
}

/// "3 colaboradores en vivo en esta línea" o "Sin colaboradores ahora:
/// tiempo estimado". No muestra nada hasta la primera respuesta.
class IndicadorColaboradores extends StatelessWidget {
  const IndicadorColaboradores({super.key, required this.seguidor});

  final SeguidorBuses seguidor;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: seguidor,
      builder: (context, _) {
        final colaboradores = seguidor.colaboradores;
        final texto = textoColaboradores(colaboradores);
        if (texto == null) return const SizedBox.shrink();
        final enVivo = colaboradores! > 0;
        return Row(
          children: [
            Icon(
              enVivo ? Icons.sensors : Icons.schedule,
              size: 18,
              color: enVivo ? AppColors.success : AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                texto,
                style: const TextStyle(fontSize: 13, color: AppColors.text),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Capa del mapa con los buses en vivo: cada uno en el color de la línea,
/// con su edad ("hace 15 s") y un pulso si el dato es de menos de
/// [datoFrescoSegundos]. Al llegar posiciones nuevas, cada bus se desliza
/// desde la anterior más cercana.
class CapaBuses extends StatefulWidget {
  const CapaBuses({
    super.key,
    required this.seguidor,
    required this.color,
    this.omitirCercaDe,
    this.reloj = DateTime.now,
  });

  final SeguidorBuses seguidor;
  final Color color;

  /// Mi GPS si comparto a bordo (ver [busesVisibles]).
  final LatLng? omitirCercaDe;
  final DateTime Function() reloj;

  @override
  State<CapaBuses> createState() => _CapaBusesState();
}

class _CapaBusesState extends State<CapaBuses>
    with SingleTickerProviderStateMixin {
  /// Más lejos que esto, un bus nuevo no se anima desde uno anterior.
  static const _maximoParaAnimarMetros = 300.0;

  late final AnimationController _animacion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  List<(LatLng, LatLng, PosicionBus)> _buses = const [];

  @override
  void initState() {
    super.initState();
    widget.seguidor.addListener(_alLlegar);
    _alLlegar();
  }

  @override
  void didUpdateWidget(CapaBuses anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.seguidor != widget.seguidor) {
      anterior.seguidor.removeListener(_alLlegar);
      widget.seguidor.addListener(_alLlegar);
      _alLlegar();
    }
  }

  @override
  void dispose() {
    widget.seguidor.removeListener(_alLlegar);
    _animacion.dispose();
    super.dispose();
  }

  LatLng _actual((LatLng, LatLng, PosicionBus) b) {
    final t = Curves.easeInOut.transform(_animacion.value);
    final (desde, hasta, _) = b;
    return LatLng(
      desde.latitude + (hasta.latitude - desde.latitude) * t,
      desde.longitude + (hasta.longitude - desde.longitude) * t,
    );
  }

  void _alLlegar() {
    final anteriores = [for (final b in _buses) _actual(b)];
    final nuevos = busesVisibles(
      widget.seguidor.posiciones,
      propia: widget.omitirCercaDe,
    );
    setState(() {
      _buses = [
        for (final b in nuevos)
          (_masCercano(anteriores, b.punto) ?? b.punto, b.punto, b),
      ];
    });
    _animacion.forward(from: 0);
  }

  LatLng? _masCercano(List<LatLng> puntos, LatLng p) {
    LatLng? mejor;
    var distancia = _maximoParaAnimarMetros;
    for (final q in puntos) {
      final d = distanciaMetros(p, q);
      if (d <= distancia) {
        distancia = d;
        mejor = q;
      }
    }
    return mejor;
  }

  @override
  Widget build(BuildContext context) {
    final ahora = widget.reloj();
    return AnimatedBuilder(
      animation: _animacion,
      builder: (context, _) => MarkerLayer(
        markers: [
          for (final b in _buses)
            Marker(
              point: _actual(b),
              width: 72,
              height: 64,
              alignment: Alignment.center,
              child: _MarcadorBus(
                color: widget.color,
                edadSegundos: b.$3.edadSegundos(ahora),
              ),
            ),
        ],
      ),
    );
  }
}

class _MarcadorBus extends StatelessWidget {
  const _MarcadorBus({required this.color, required this.edadSegundos});

  final Color color;
  final int edadSegundos;

  @override
  Widget build(BuildContext context) {
    final edad = textoEdad(edadSegundos);
    return Tooltip(
      message: 'Bus en vivo · $edad',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (edadSegundos < datoFrescoSegundos)
                  _Pulso(key: const ValueKey('pulso-bus'), color: color),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                    border: Border.all(color: AppColors.surface, width: 2),
                  ),
                  child: const Icon(
                    Icons.directions_bus,
                    size: 15,
                    color: AppColors.surface,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              edad,
              style: const TextStyle(fontSize: 10, color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// Anillo que crece y se desvanece: el dato es reciente.
class _Pulso extends StatefulWidget {
  const _Pulso({super.key, required this.color});

  final Color color;

  @override
  State<_Pulso> createState() => _PulsoState();
}

class _PulsoState extends State<_Pulso> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        width: 26 + 8 * _c.value,
        height: 26 + 8 * _c.value,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color.withValues(alpha: 0.35 * (1 - _c.value)),
        ),
      ),
    );
  }
}
