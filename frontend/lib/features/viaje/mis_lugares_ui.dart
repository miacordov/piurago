import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/lugares/mis_lugares.dart';
import '../../data/models/lugar.dart';
import '../auth/invitacion_cuenta.dart';

/// Da [MisLugares] a toda la app (se pone en MaterialApp.builder).
class AlcanceMisLugares extends InheritedNotifier<MisLugares> {
  const AlcanceMisLugares({super.key, super.notifier, required super.child});

  static MisLugares? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AlcanceMisLugares>()?.notifier;
}

IconData iconoDe(TipoLugarGuardado tipo) => switch (tipo) {
  TipoLugarGuardado.casa => Icons.home_outlined,
  TipoLugarGuardado.estudio => Icons.school_outlined,
  TipoLugarGuardado.trabajo => Icons.work_outline,
  TipoLugarGuardado.paradero => Icons.directions_bus_outlined,
  TipoLugarGuardado.otro => Icons.star_outline,
};

/// "Mis lugares": un toque lo elige; mantener presionado permite borrarlo.
class FilaMisLugares extends StatelessWidget {
  const FilaMisLugares({
    super.key,
    required this.misLugares,
    required this.onElegir,
  });

  final MisLugares misLugares;
  final ValueChanged<Lugar> onElegir;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Mis lugares', style: AppText.label),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final lugar in misLugares.lugares)
              _FichaMiLugar(
                key: ValueKey('mi-lugar-${lugar.nombre}'),
                lugar: lugar,
                onTap: () => onElegir(lugar.comoLugar),
                onLongPress: () => _confirmarBorrar(context, lugar),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _confirmarBorrar(
    BuildContext context,
    LugarGuardado lugar,
  ) async {
    final borrar = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (hoja) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: AppColors.danger,
              ),
              title: Text('Borrar "${lugar.nombre}"'),
              onTap: () => Navigator.of(hoja).pop(true),
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancelar'),
              onTap: () => Navigator.of(hoja).pop(false),
            ),
          ],
        ),
      ),
    );
    if (borrar ?? false) await misLugares.borrar(lugar);
  }
}

class _FichaMiLugar extends StatelessWidget {
  const _FichaMiLugar({
    super.key,
    required this.lugar,
    required this.onTap,
    required this.onLongPress,
  });

  final LugarGuardado lugar;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      onLongPressHint: 'borrar',
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260, minHeight: 44),
        child: Material(
          color: AppColors.primarySoft,
          shape: const StadiumBorder(
            side: BorderSide(color: AppColors.primary),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(iconoDe(lugar.tipo), size: 18, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      lugar.nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pregunta cómo guardar [destino] y lo guarda; avisa el resultado. Al
/// anónimo le ofrece llevar sus lugares a la cuenta.
Future<void> guardarEnMisLugares(
  BuildContext context,
  MisLugares misLugares,
  Lugar destino,
) async {
  final mensajes = ScaffoldMessenger.of(context);
  final eleccion = await showDialog<(String, TipoLugarGuardado)>(
    context: context,
    builder: (_) => _DialogoGuardarLugar(destino: destino),
  );
  if (eleccion == null) return;
  final (nombre, tipo) = eleccion;
  final resultado = await misLugares.guardar(nombre, tipo, destino.posicion);
  if (!context.mounted) return;
  mensajes.hideCurrentSnackBar();
  mensajes.showSnackBar(switch (resultado) {
    ResultadoGuardado.enCuenta => const SnackBar(
      content: Text('Guardado en tu cuenta'),
    ),
    ResultadoGuardado.enDispositivo => SnackBar(
      content: const Text('Guardado en este dispositivo'),
      duration: const Duration(seconds: 6),
      action: SnackBarAction(
        label: 'Crear cuenta',
        onPressed: () => mostrarInvitacionCuenta(
          context,
          mensaje: 'Crea tu cuenta gratis para tener tus lugares en el celular y en la web',
        ),
      ),
    ),
    ResultadoGuardado.limite => const SnackBar(
      content: Text(
        'Ya tienes $maxLugaresGuardados lugares. Borra uno para guardar otro.',
      ),
    ),
    ResultadoGuardado.error => const SnackBar(
      content: Text('No pudimos guardar el lugar. Inténtalo de nuevo.'),
    ),
  });
}

class _DialogoGuardarLugar extends StatefulWidget {
  const _DialogoGuardarLugar({required this.destino});

  final Lugar destino;

  @override
  State<_DialogoGuardarLugar> createState() => _DialogoGuardarLugarState();
}

class _DialogoGuardarLugarState extends State<_DialogoGuardarLugar> {
  late final bool _esParadero = widget.destino.tipo == TipoLugar.paradero;
  late TipoLugarGuardado? _tipo = _esParadero
      ? TipoLugarGuardado.paradero
      : null;
  late final _nombre = TextEditingController(
    text: widget.destino.nombre.length > maxNombreLugar
        ? widget.destino.nombre.substring(0, maxNombreLugar)
        : widget.destino.nombre,
  );

  /// Casa, Estudio y Trabajo se llaman así; el resto lleva nombre propio.
  bool get _conNombre => _tipo != null && !_tipo!.esUnico;

  String? get _nombreFinal {
    final tipo = _tipo;
    if (tipo == null) return null;
    if (tipo.esUnico) return tipo.etiqueta;
    final texto = _nombre.text.trim();
    return texto.isEmpty ? null : texto;
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tipos = [
      TipoLugarGuardado.casa,
      TipoLugarGuardado.estudio,
      TipoLugarGuardado.trabajo,
      if (_esParadero) TipoLugarGuardado.paradero,
      TipoLugarGuardado.otro,
    ];
    final nombre = _nombreFinal;
    return AlertDialog(
      title: const Text('Guardar en Mis lugares'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.destino.nombre, style: AppText.body),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tipo in tipos)
                  ChoiceChip(
                    avatar: Icon(iconoDe(tipo), size: 18),
                    label: Text(tipo.etiqueta),
                    selected: _tipo == tipo,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => setState(() => _tipo = tipo),
                  ),
              ],
            ),
            if (_conNombre) ...[
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('nombre-lugar'),
                controller: _nombre,
                maxLength: maxNombreLugar,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nombre'),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: nombre == null
              ? null
              : () => Navigator.of(context).pop((nombre, _tipo!)),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
