import 'dart:async';

import 'package:flutter/widgets.dart';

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
    DateTime Function()? reloj,
  }) : _reloj = reloj ?? DateTime.now;

  final FuenteEta fuente;

  /// Vibración, sonido y notificación del sistema al avisar.
  final void Function(String mensaje)? avisador;
  final Duration intervalo;
  final Duration limite;
  final DateTime Function() _reloj;

  EstadoAvisame get estado => EstadoAvisame.inactivo;
  Ruta? get ruta => null;
  Paradero? get paradero => null;
  int get minutosAviso => 5;
  Eta? get ultimoEta => null;
  String? get mensaje => null;

  /// Empieza a vigilar [ruta] hacia [paradero]; reemplaza la vigilancia anterior.
  void iniciar({
    required Ruta ruta,
    required Paradero paradero,
    required int minutos,
  }) {}

  /// Consulta el ETA una vez (lo llama el temporizador).
  Future<void> revisar() async {}

  /// "Dejar de avisar".
  void detener() {}
}

/// Da [Avisame] a la app (se pone en MaterialApp.builder).
class AlcanceAvisame extends InheritedNotifier<Avisame> {
  const AlcanceAvisame({super.key, super.notifier, required super.child});

  static Avisame? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AlcanceAvisame>()?.notifier;
}
