import 'package:flutter/material.dart';

/// Duraciones y curvas de las animaciones de la app, para que todo se mueva
/// con el mismo ritmo. Con "reducir animaciones" del sistema no se anima.
abstract final class AppMotion {
  /// Respuesta al toque (presionar una tarjeta).
  static const rapida = Duration(milliseconds: 120);

  /// Cambios de contenido y de sección.
  static const media = Duration(milliseconds: 240);

  /// Transiciones entre pantallas.
  static const lenta = Duration(milliseconds: 320);

  /// Para lo que entra: arranca rápido y frena suave.
  static const entrada = Curves.easeOutCubic;

  /// Para lo que cambia de tamaño o de estado.
  static const cambio = Curves.easeInOutCubic;

  /// [duracion], o cero si el sistema pide reducir las animaciones.
  static Duration de(BuildContext context, Duration duracion) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false
      ? Duration.zero
      : duracion;
}

/// Hace entrar a [child] con un fundido y un leve desplazamiento hacia
/// arriba cada vez que cambia [disparador] (y al crearse, si no es 0). No reconstruye ni pierde el
/// estado de [child] (las secciones del shell lo conservan).
class EntradaSuave extends StatefulWidget {
  const EntradaSuave({
    super.key,
    required this.disparador,
    required this.child,
  });

  final Object disparador;
  final Widget child;

  @override
  State<EntradaSuave> createState() => _EntradaSuaveState();
}

class _EntradaSuaveState extends State<EntradaSuave>
    with SingleTickerProviderStateMixin {
  late final _control = AnimationController(
    vsync: this,
    duration: AppMotion.media,
    value: 1,
  );
  late final _curva = CurvedAnimation(
    parent: _control,
    curve: AppMotion.entrada,
  );
  late final _desplazamiento = Tween(
    begin: const Offset(0, 0.015),
    end: Offset.zero,
  ).animate(_curva);

  var _primera = true;

  void _entrar() {
    _control.duration = AppMotion.de(context, AppMotion.media);
    _control.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Una sección que se abre por primera vez también entra suave; la de
    // arranque (disparador 0) aparece directamente.
    if (_primera) {
      _primera = false;
      if (widget.disparador != 0) _entrar();
    }
  }

  @override
  void didUpdateWidget(EntradaSuave anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.disparador != widget.disparador) _entrar();
  }

  @override
  void dispose() {
    _curva.dispose();
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curva,
      child: SlideTransition(position: _desplazamiento, child: widget.child),
    );
  }
}

/// Achica un poco a [child] mientras se presiona, como un botón físico. No
/// toma el toque: el [InkWell] de adentro sigue respondiendo.
class PresionSuave extends StatefulWidget {
  const PresionSuave({super.key, required this.child, this.escala = 0.97});

  final Widget child;
  final double escala;

  @override
  State<PresionSuave> createState() => _PresionSuaveState();
}

class _PresionSuaveState extends State<PresionSuave> {
  var _presionada = false;

  void _cambiar(bool valor) {
    if (_presionada != valor) setState(() => _presionada = valor);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _cambiar(true),
      onPointerUp: (_) => _cambiar(false),
      onPointerCancel: (_) => _cambiar(false),
      child: AnimatedScale(
        scale: _presionada ? widget.escala : 1,
        duration: AppMotion.de(context, AppMotion.rapida),
        curve: AppMotion.cambio,
        child: widget.child,
      ),
    );
  }
}

/// Transición de las pantallas que se abren encima (el login, por ejemplo):
/// fundido con un leve desplazamiento hacia arriba, igual en todas las
/// plataformas.
class TransicionSuave extends PageTransitionsBuilder {
  const TransicionSuave();

  @override
  Duration get transitionDuration => AppMotion.lenta;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final entrada = CurvedAnimation(
      parent: animation,
      curve: AppMotion.entrada,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: entrada,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(entrada),
        child: child,
      ),
    );
  }
}
