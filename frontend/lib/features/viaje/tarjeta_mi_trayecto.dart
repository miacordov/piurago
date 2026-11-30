import 'package:flutter/material.dart';

import '../../data/models/lugar.dart';

/// "Tu trayecto de siempre": sugiere el viaje habitual a esta hora (solo con
/// cuenta y cuando ya lo aprendió). No ocupa lugar si no hay nada que sugerir.
class TarjetaMiTrayecto extends StatefulWidget {
  const TarjetaMiTrayecto({super.key, required this.onUsar});

  /// Llena partida y llegada con el trayecto habitual.
  final void Function(Lugar partida, Lugar llegada) onUsar;

  @override
  State<TarjetaMiTrayecto> createState() => _TarjetaMiTrayectoState();
}

class _TarjetaMiTrayectoState extends State<TarjetaMiTrayecto> {
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
