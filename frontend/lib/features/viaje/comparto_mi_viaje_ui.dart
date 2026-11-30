import 'package:flutter/material.dart';

import 'planificador_viaje.dart';

/// "Compartir mi viaje" en la guía: crea el enlace y abre el menú de compartir;
/// mientras está activo, muestra "Dejar de compartir".
class BotonCompartirViaje extends StatelessWidget {
  const BotonCompartirViaje({super.key, required this.planificador});

  final PlanificadorViaje planificador;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
