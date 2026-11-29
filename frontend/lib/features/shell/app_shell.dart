import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/api/auth_service.dart';
import 'navegacion_app.dart';
import 'shell_scaffold.dart';

/// Secciones de la aplicación.
enum SeccionApp {
  rutas('Líneas', Icons.directions_bus),
  mapa('Mapa', Icons.map_outlined),
  congestion('Congestión', Icons.traffic);

  const SeccionApp(this.nombre, this.icono);

  final String nombre;
  final IconData icono;
}

/// Orden de las secciones en las barras de navegación.
const seccionesEnOrden = [
  SeccionApp.mapa,
  SeccionApp.rutas,
  SeccionApp.congestion,
];

/// Logo y nombre de la aplicación.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: AppColors.primary,
          child: Icon(
            Icons.directions_bus_outlined,
            size: 18,
            color: Colors.white,
          ),
        ),
        SizedBox(width: 10),
        Flexible(
          child: Text.rich(
            TextSpan(
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
              children: [
                TextSpan(text: 'Piura'),
                TextSpan(
                  text: 'Go',
                  style: TextStyle(color: AppColors.primary),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Barra lateral con las secciones de la aplicación.
class SideNav extends StatelessWidget {
  const SideNav({super.key, required this.seccion});

  final SeccionApp seccion;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 26, 22, 26),
            child: BrandLogo(),
          ),
          const Divider(height: 1, color: AppColors.border),
          const Padding(
            padding: EdgeInsets.fromLTRB(26, 28, 26, 10),
            child: Text(
              'EXPLORAR',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: AppColors.textMuted,
              ),
            ),
          ),
          for (final s in seccionesEnOrden)
            _NavItem(
              key: ValueKey('seccion-${s.nombre}'),
              icon: s.icono,
              label: s.nombre,
              selected: seccion == s,
              onTap: () => irASeccion(context, s),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textMuted;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected ? AppColors.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: selected ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Barra superior de pantallas anchas: ubicación, modo demostración (solo
/// con datos de prueba) y perfil.
class TopBar extends StatelessWidget {
  const TopBar({super.key, this.esDemostracion = false});

  final bool esDemostracion;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 77,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.location_on_outlined,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          const Text(
            'Piura, Perú',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const Spacer(),
          if (esDemostracion) ...[const DemoPill(), const SizedBox(width: 12)],
          const UserAvatar(),
        ],
      ),
    );
  }
}

/// Aviso de que la app muestra datos de prueba.
class DemoPill extends StatelessWidget {
  const DemoPill({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 4, backgroundColor: AppColors.success),
          SizedBox(width: 8),
          Text(
            'Modo demostración',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

/// Iniciales del usuario a partir de su correo: "ana.torres@…" → "AT".
String inicialesDe(String email) {
  final local = email.split('@').first;
  return local
      .split(RegExp(r'[._+-]'))
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((p) => p[0].toUpperCase())
      .join();
}

/// Qué ve el pasajero de su privacidad en el menú de la cuenta.
const textoDatosQueComparto =
    'Tu ubicación solo se comparte si la activas durante un viaje. Otros '
    'pasajeros ven la posición del bus, nunca tu nombre ni tu correo. '
    'Puedes dejar de compartir cuando quieras.';

enum _AccionCuenta { acceder, cerrarSesion }

/// Avatar de la cuenta: pasajero anónimo (ícono) o registrado (iniciales).
/// Abre un menú con el estado de la sesión, el acceso o la salida y qué datos
/// se comparten: desplegable en escritorio, hoja inferior en el celular.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key});

  Future<void> _abrirMenu(BuildContext context, AuthService? auth) async {
    final email = auth != null && auth.esRegistrado ? auth.emailActual : null;
    final angosta =
        MediaQuery.sizeOf(context).width < ShellScaffold.anchoMinimoEscritorio;
    final accion = angosta
        ? await showModalBottomSheet<_AccionCuenta>(
            context: context,
            showDragHandle: true,
            backgroundColor: AppColors.surface,
            builder: (context) => SafeArea(
              child: _MenuCuenta(
                email: email,
                alElegir: (a) => Navigator.of(context).pop(a),
              ),
            ),
          )
        : await _menuDesplegable(context, email);
    if (accion == null || !context.mounted) return;
    switch (accion) {
      case _AccionCuenta.acceder:
        unawaited(Navigator.of(context).pushNamed(AppRoutes.login));
      case _AccionCuenta.cerrarSesion:
        await auth?.cerrarSesion();
        // Vuelve a una sesión anónima (sin esperar: puede no haber red).
        unawaited(auth?.obtenerToken());
        if (context.mounted) abrirMapa(context);
    }
  }

  Future<_AccionCuenta?> _menuDesplegable(BuildContext context, String? email) {
    final caja = context.findRenderObject()! as RenderBox;
    final abajo = caja.localToGlobal(caja.size.bottomRight(Offset.zero));
    final pantalla = MediaQuery.sizeOf(context);
    return showMenu<_AccionCuenta>(
      context: context,
      color: AppColors.surface,
      position: RelativeRect.fromLTRB(
        abajo.dx - 320,
        abajo.dy + 8,
        pantalla.width - abajo.dx,
        0,
      ),
      constraints: const BoxConstraints(minWidth: 320, maxWidth: 320),
      items: [
        _ContenidoMenu(
          child: _MenuCuenta(
            email: email,
            alElegir: (a) => Navigator.of(context).pop(a),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = AlcanceCuenta.of(context);
    final email = auth != null && auth.esRegistrado ? auth.emailActual : null;
    return IconButton(
      key: const ValueKey('avatar-cuenta'),
      tooltip: email == null
          ? 'Tu cuenta: pasajero anónimo'
          : 'Tu cuenta: $email',
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      padding: EdgeInsets.zero,
      onPressed: () => _abrirMenu(context, auth),
      icon: CircleAvatar(
        radius: 17,
        backgroundColor: email == null ? AppColors.blueTile : AppColors.primary,
        child: email == null
            ? const Icon(
                Icons.person_outline,
                size: 18,
                color: AppColors.primary,
              )
            : Text(
                inicialesDe(email),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}

/// Entrada del menú desplegable que muestra un contenido libre (no es una
/// opción que se elige).
class _ContenidoMenu extends PopupMenuEntry<_AccionCuenta> {
  const _ContenidoMenu({required this.child});

  final Widget child;

  @override
  double get height => 200;

  @override
  bool represents(_AccionCuenta? value) => false;

  @override
  State<_ContenidoMenu> createState() => _ContenidoMenuState();
}

class _ContenidoMenuState extends State<_ContenidoMenu> {
  @override
  Widget build(BuildContext context) => widget.child;
}

class _MenuCuenta extends StatelessWidget {
  const _MenuCuenta({required this.email, required this.alElegir});

  /// Correo del usuario registrado; null para el pasajero anónimo.
  final String? email;
  final ValueChanged<_AccionCuenta> alElegir;

  @override
  Widget build(BuildContext context) {
    final registrado = email != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: Icon(
              registrado ? Icons.account_circle : Icons.person_outline,
              color: AppColors.primary,
            ),
            title: Text(
              registrado ? email! : 'Pasajero anónimo',
              style: AppText.label,
            ),
            subtitle: Text(
              registrado ? 'Sesión iniciada' : 'Usas PiuraGo sin cuenta',
              style: AppText.small,
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          if (registrado)
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.text),
              title: const Text('Cerrar sesión'),
              onTap: () => alElegir(_AccionCuenta.cerrarSesion),
            )
          else
            ListTile(
              leading: const Icon(Icons.login, color: AppColors.primary),
              title: const Text('Iniciar sesión / Crear cuenta'),
              onTap: () => alElegir(_AccionCuenta.acceder),
            ),
          const Divider(height: 1, color: AppColors.border),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text('Qué datos comparto', style: AppText.label),
                    ),
                  ],
                ),
                SizedBox(height: 6),
                Text(textoDatosQueComparto, style: AppText.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
