import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/notificaciones/notificaciones.dart';

import '../../data/models/eta.dart';
import '../../data/models/paradero.dart';
import '../../data/models/ruta.dart';
import '../../data/rutas_repository.dart';

/// En qué está "Avísame cuando llegue mi combi".
enum EstadoAvisame {
  /// No está vigilando ninguna línea.
  inactivo,

  /// Consulta el ETA cada [Avisame.intervalo] hasta que falten
  /// [Avisame.minutosAviso] o menos.
  vigilando,

  /// Ya avisó: "Tu A-01 llega en 4 min a Mercado Chico: sal ya".
  avisado,

  /// Pasó [Avisame.limite] sin que llegara: deja de vigilar.
  vencido,
}

/// "Avísame cuando llegue mi combi" (solo con cuenta): vigila el ETA de una
/// línea hacia el paradero del pasajero y avisa una vez cuando falta lo que
/// tarda en caminar hasta ahí. Funciona con la app abierta o en segundo plano
/// reciente (sin servidor de notificaciones).
class Avisame extends ChangeNotifier {
  Avisame({
    required this.fuente,
    this.avisador,
    this.intervalo = const Duration(seconds: 30),
    this.limite = const Duration(hours: 1),
    this.revisarAlIniciar = true,
    DateTime Function()? reloj,
  }) : _reloj = reloj ?? DateTime.now;

  final FuenteEta fuente;

  /// Vibración, sonido y notificación del sistema al avisar.
  final void Function(String mensaje)? avisador;
  final Duration intervalo;
  final Duration limite;

  /// Consulta el ETA apenas empieza (las pruebas lo apagan para llamar a
  /// [revisar] una por una).
  final bool revisarAlIniciar;
  final DateTime Function() _reloj;

  /// Minutos de aviso si el pasajero no elige otro.
  static const minutosPorDefecto = 5;

  EstadoAvisame _estado = EstadoAvisame.inactivo;
  Ruta? _ruta;
  Paradero? _paradero;
  int _minutosAviso = minutosPorDefecto;
  Eta? _ultimoEta;
  String? _mensaje;
  DateTime? _desde;
  Timer? _temporizador;

  /// Cada vigilancia nueva invalida las respuestas de la anterior.
  int _turno = 0;

  EstadoAvisame get estado => _estado;
  Ruta? get ruta => _ruta;
  Paradero? get paradero => _paradero;
  int get minutosAviso => _minutosAviso;
  Eta? get ultimoEta => _ultimoEta;

  /// El aviso o por qué dejó de vigilar (null mientras vigila).
  String? get mensaje => _mensaje;

  String get _linea => _ruta?.codigo ?? _ruta?.nombre ?? 'combi';

  /// Empieza a vigilar [ruta] hacia [paradero]; reemplaza la vigilancia anterior.
  void iniciar({
    required Ruta ruta,
    required Paradero paradero,
    required int minutos,
  }) {
    _temporizador?.cancel();
    _turno++;
    _ruta = ruta;
    _paradero = paradero;
    _minutosAviso = minutos;
    _ultimoEta = null;
    _mensaje = null;
    _desde = _reloj();
    _estado = EstadoAvisame.vigilando;
    _temporizador = Timer.periodic(intervalo, (_) => revisar());
    notifyListeners();
    if (revisarAlIniciar) unawaited(revisar());
  }

  /// Consulta el ETA una vez (lo llama el temporizador).
  Future<void> revisar() async {
    final ruta = _ruta;
    final paradero = _paradero;
    if (_estado != EstadoAvisame.vigilando ||
        ruta == null ||
        paradero == null) {
      return;
    }
    if (_reloj().difference(_desde!) > limite) {
      _terminar(
        EstadoAvisame.vencido,
        'Dejamos de vigilar tu $_linea: pasó una hora sin que llegue',
      );
      return;
    }
    final turno = _turno;
    Eta? eta;
    try {
      eta = await fuente.eta(ruta.idRuta, idParadero: paradero.idEnElBackend);
    } catch (_) {
      eta = null;
    }
    // Se detuvo o se reemplazó mientras esperaba la respuesta.
    if (turno != _turno || _estado != EstadoAvisame.vigilando) return;
    if (eta == null) return;
    _ultimoEta = eta;
    if (eta.minutos > _minutosAviso) {
      notifyListeners();
      return;
    }
    final texto = eta.minutos <= 0
        ? 'Tu $_linea está llegando a ${paradero.nombre}: sal ya'
        : eta.simulado
        ? 'Tu $_linea llega en unos ${eta.minutos} min a ${paradero.nombre} '
              '(estimado, sin pasajeros compartiendo): sal ya'
        : 'Tu $_linea llega en ${eta.minutos} min a ${paradero.nombre}: sal ya';
    _terminar(EstadoAvisame.avisado, texto);
    avisador?.call(texto);
  }

  void _terminar(EstadoAvisame estado, String mensaje) {
    _temporizador?.cancel();
    _temporizador = null;
    _estado = estado;
    _mensaje = mensaje;
    notifyListeners();
  }

  /// "Dejar de avisar" (o cerrar el aviso).
  void detener() {
    _temporizador?.cancel();
    _temporizador = null;
    _turno++;
    _estado = EstadoAvisame.inactivo;
    _ruta = null;
    _paradero = null;
    _ultimoEta = null;
    _mensaje = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }
}

/// Aviso en el dispositivo: vibra, suena y, en el navegador con permiso,
/// muestra una notificación (se ve aunque la pestaña esté en segundo plano).
void avisarEnElDispositivo(String mensaje) {
  HapticFeedback.heavyImpact();
  SystemSound.play(SystemSoundType.alert);
  notificar('Sal ya: llega tu combi', mensaje);
}

/// Da [Avisame] a la app (se pone en MaterialApp.builder).
class AlcanceAvisame extends InheritedNotifier<Avisame> {
  const AlcanceAvisame({super.key, super.notifier, required super.child});

  static Avisame? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AlcanceAvisame>()?.notifier;
}
