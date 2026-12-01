import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_text.dart';
import '../../data/api/auth_service.dart';
import '../../data/viajes/historial_viajes.dart';
import '../map/cabecera_mapa.dart';
import '../viaje/mis_insignias.dart';
import '../viaje/tu_mes.dart';
import 'navegacion_app.dart';
import 'shell_scaffold.dart';

/// Secciones de la aplicación.
enum SeccionApp {
  inicio('Inicio', Icons.home_rounded),
  rutas('Líneas', Icons.directions_bus_rounded),
  mapa('Mapa', Icons.near_me_rounded),
  congestion('Congestión', Icons.traffic_rounded);

  const SeccionApp(this.nombre, this.icono);

  final String nombre;
  final IconData icono;
}

/// Orden de las secciones en las barras de navegación.
const seccionesEnOrden = [
  SeccionApp.inicio,
  SeccionApp.rutas,
  SeccionApp.mapa,
  SeccionApp.congestion,
];

/// Logo oficial de PiuraGo, sobre la barra superior o la lateral.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.alto = 34});

  /// Alto del logo; el ancho sale de su proporción (905 × 563).
  final double alto;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo_piurago.png',
      key: const ValueKey('logo-piurago'),
      height: alto,
      width: alto * 905 / 563,
      semanticLabel: 'PiuraGo',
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
      color: AppColors.night,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 22, 16, 22),
            child: Center(child: BrandLogo(alto: 56)),
          ),
          Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          const Padding(
            padding: EdgeInsets.fromLTRB(26, 28, 26, 10),
            child: Text(
              'EXPLORAR',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: Color(0xFF8A97AD),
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
    final color = selected ? Colors.white : const Color(0xFFB8C4D6);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      // La píldora de la sección activa cambia de color con una transición.
      child: AnimatedContainer(
        duration: AppMotion.de(context, AppMotion.media),
        curve: AppMotion.cambio,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            hoverColor: Colors.white.withValues(alpha: 0.06),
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
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: color,
                      ),
                    ),
                  ),
                  if (selected)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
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

/// Barra superior de pantallas anchas: ubicación, modo demostración (solo
/// con datos de prueba) y perfil.
class TopBar extends StatelessWidget {
  const TopBar({super.key, this.esDemostracion = false});

  final bool esDemostracion;

  @override
  Widget build(BuildContext context) {
    // Más baja que antes y con el degradado del panel de Inicio (sin mapa).
    return SizedBox(
      height: 60,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DegradadoCabecera(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Row(
              children: [
                const BotonVolver(color: Colors.white),
                const Icon(
                  Icons.location_on_rounded,
                  size: 18,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 8),
                // Con la flecha de volver, en tabletas el lugar cede espacio.
                const Expanded(
                  child: Text(
                    'Piura, Perú',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (esDemostracion) ...[
                  const DemoPill(),
                  const SizedBox(width: 12),
                ],
                const UserAvatar(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Le dice a los paneles de las secciones (sin barra superior) si deben
/// mostrar el aviso "Modo demostración".
class AvisoDemostracion extends InheritedWidget {
  const AvisoDemostracion({
    super.key,
    required this.activo,
    required super.child,
  });

  final bool activo;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AvisoDemostracion>()?.activo ??
      false;

  @override
  bool updateShouldNotify(AvisoDemostracion oldWidget) =>
      activo != oldWidget.activo;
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

/// Lo que guarda la cuenta, además (solo para el registrado).
const textoHistorialDeLaCuenta =
    'Con tu cuenta guardamos un resumen de cada viaje: la línea, el horario '
    'y la partida y la llegada aproximadas (a unos 100 m), sin el recorrido '
    'GPS. Lo usamos para sugerirte cuándo salir y puedes borrarlo cuando '
    'quieras.';

enum _AccionCuenta {
  acceder,
  cerrarSesion,
  borrarHistorial,
  misInsignias,
  tuMes,
}

/// Avatar de la cuenta: pasajero anónimo (ícono) o registrado (iniciales).
/// Abre un menú con el estado de la sesión, el acceso o la salida y qué datos
/// se comparten: desplegable en escritorio, hoja inferior en el celular.
/// Abre el menú de la cuenta (avatar o "Cuenta" de la barra inferior).
Future<void> abrirMenuCuenta(BuildContext context) =>
    const UserAvatar()._abrirMenu(context, AlcanceCuenta.of(context));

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
            // Con letra grande el menú no entra en media pantalla: se desliza.
            isScrollControlled: true,
            builder: (context) => SafeArea(
              child: SingleChildScrollView(
                child: _MenuCuenta(
                  email: email,
                  alElegir: (a) => Navigator.of(context).pop(a),
                ),
              ),
            ),
          )
        : await _menuDesplegable(context, email);
    if (accion == null || !context.mounted) return;
    switch (accion) {
      case _AccionCuenta.acceder:
        unawaited(Navigator.of(context).pushNamed(AppRoutes.login));
      case _AccionCuenta.tuMes:
        await mostrarTuMes(context, esRegistrado: email != null);
      case _AccionCuenta.misInsignias:
        await mostrarMisInsignias(context, esRegistrado: email != null);
      case _AccionCuenta.borrarHistorial:
        await _borrarHistorial(context);
      case _AccionCuenta.cerrarSesion:
        await auth?.cerrarSesion();
        // Al salir se vuelve al login, como al abrir la app.
        if (context.mounted) {
          Navigator.of(context)
              .pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
        }
    }
  }

  /// Pide confirmación y borra el historial de viajes de la cuenta.
  Future<void> _borrarHistorial(BuildContext context) async {
    final historial = AlcanceHistorialViajes.of(context);
    if (historial == null) return;
    final mensajes = ScaffoldMessenger.of(context);
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('¿Borrar tu historial de viajes?'),
        content: const Text(
          'Se borran todos tus viajes guardados. Tus lugares y tu cuenta no '
          'cambian.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    final borrados = await historial.borrar();
    mensajes.showSnackBar(
      SnackBar(
        content: Text(
          borrados == null
              ? 'No pudimos borrar tu historial. Inténtalo de nuevo.'
              : borrados == 1
              ? 'Borramos 1 viaje de tu historial'
              : 'Borramos $borrados viajes de tu historial',
        ),
      ),
    );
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
        backgroundColor: email == null ? AppColors.blueTile : AppColors.ambar,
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
                  fontWeight: FontWeight.w800,
                  color: AppColors.onAmbar,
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
          ListTile(
            leading: Icon(
              registrado
                  ? Icons.workspace_premium_outlined
                  : Icons.lock_outline,
              color: AppColors.primary,
            ),
            title: const Text('Mis insignias'),
            onTap: () => alElegir(_AccionCuenta.misInsignias),
          ),
          ListTile(
            leading: Icon(
              registrado ? Icons.calendar_month_outlined : Icons.lock_outline,
              color: AppColors.primary,
            ),
            title: const Text('Tu mes en PiuraGo'),
            onTap: () => alElegir(_AccionCuenta.tuMes),
          ),
          if (registrado) ...[
            if (AlcanceHistorialViajes.of(context) != null)
              ListTile(
                leading: const Icon(
                  Icons.delete_sweep_outlined,
                  color: AppColors.text,
                ),
                title: const Text('Borrar mi historial de viajes'),
                onTap: () => alElegir(_AccionCuenta.borrarHistorial),
              ),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.text),
              title: const Text('Cerrar sesión'),
              onTap: () => alElegir(_AccionCuenta.cerrarSesion),
            ),
          ] else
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
          if (registrado)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(textoHistorialDeLaCuenta, style: AppText.body),
            ),
          // Crédito obligatorio de los mapas (licencia ODbL), discreto.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Text(
              'Mapas © OpenStreetMap contributors',
              style: AppText.small.copyWith(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
