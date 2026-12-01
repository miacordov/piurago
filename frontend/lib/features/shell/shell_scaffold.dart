import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';
import '../map/cabecera_mapa.dart';
import 'app_shell.dart';
import 'navegacion_app.dart';
import '../../core/theme/app_motion.dart';

/// Marco de las pantallas internas: en pantallas anchas, barra lateral y
/// barra superior; en angostas, barra superior (logo y cuenta) y barra de
/// navegación inferior.
class MarcoApp extends StatelessWidget {
  const MarcoApp({
    super.key,
    required this.seccion,
    required this.child,
    this.esDemostracion = false,
  });

  final SeccionApp seccion;
  final Widget child;
  final bool esDemostracion;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= ShellScaffold.anchoMinimoEscritorio) {
          return Scaffold(
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 220, child: SideNav(seccion: seccion)),
                Expanded(
                  child: Column(
                    children: [
                      // Inicio, Líneas y Congestión llevan la cuenta en su
                      // panel de mapa: sin la barra superior.
                      if (!seccionesConPanel.contains(seccion))
                        TopBar(esDemostracion: esDemostracion),
                      Expanded(
                        child: AvisoDemostracion(
                          activo: esDemostracion,
                          child: child,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return Scaffold(
          // Inicio, Líneas y Congestión dibujan su propio panel con la cuenta.
          appBar: seccionesConPanel.contains(seccion)
              ? null
              : AppBar(
                  // El mismo fondo que el panel "Hola" de Inicio.
                  backgroundColor: AppColors.primaryDark,
                  flexibleSpace: const DegradadoCabecera(),
                  foregroundColor: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  systemOverlayStyle: SystemUiOverlayStyle.light,
                  elevation: 0,
                  automaticallyImplyLeading: false,
                  leading:
                      AlcanceNavegacion.maybeOf(context)?.puedeVolver ?? false
                      ? const BotonVolver(color: Colors.white)
                      : null,
                  titleSpacing:
                      AlcanceNavegacion.maybeOf(context)?.puedeVolver ?? false
                      ? 0
                      : null,
                  title: const BrandLogo(),
                  actions: const [
                    Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: UserAvatar(),
                    ),
                  ],
                ),
          body: child,
          bottomNavigationBar: BarraSecciones(seccion: seccion),
        );
      },
    );
  }
}

/// Barra de navegación inferior del celular: flotante y redondeada, con
/// Planificar (el mapa) como botón central destacado y la cuenta al final.
class BarraSecciones extends StatelessWidget {
  const BarraSecciones({super.key, required this.seccion});

  final SeccionApp seccion;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        top: false,
        child: Container(
          height: 68,
          margin: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: sombraFlotante,
          ),
          child: Row(
            children: [
              _ItemBarra(seccion: SeccionApp.inicio, actual: seccion),
              _ItemBarra(seccion: SeccionApp.rutas, actual: seccion),
              Expanded(
                child: Center(
                  child: _BotonPlanificar(activo: seccion == SeccionApp.mapa),
                ),
              ),
              _ItemBarra(seccion: SeccionApp.congestion, actual: seccion),
              Expanded(
                child: _Destino(
                  key: const ValueKey('seccion-Cuenta'),
                  icono: Icons.person_rounded,
                  etiqueta: 'Cuenta',
                  seleccionado: false,
                  onTap: () => abrirMenuCuenta(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemBarra extends StatelessWidget {
  const _ItemBarra({required this.seccion, required this.actual});

  final SeccionApp seccion;
  final SeccionApp actual;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: _Destino(
        key: ValueKey('seccion-${seccion.nombre}'),
        icono: seccion.icono,
        etiqueta: seccion.nombre,
        seleccionado: seccion == actual,
        onTap: () => irASeccion(context, seccion),
      ),
    );
  }
}

class _Destino extends StatelessWidget {
  const _Destino({
    super.key,
    required this.icono,
    required this.etiqueta,
    required this.seleccionado,
    required this.onTap,
  });

  final IconData icono;
  final String etiqueta;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = seleccionado ? AppColors.primary : AppColors.textMuted;
    return Semantics(
      selected: seleccionado,
      button: true,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              decoration: BoxDecoration(
                color: seleccionado ? AppColors.indigoTile : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icono, size: 23, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: seleccionado ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botón central: abre la sección Mapa (Planificar viaje) tal como se dejó.
class _BotonPlanificar extends StatelessWidget {
  const _BotonPlanificar({required this.activo});

  final bool activo;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Mapa: planificar viaje',
      selected: activo,
      button: true,
      excludeSemantics: true,
      child: Material(
        key: const ValueKey('seccion-Mapa'),
        color: AppColors.primary,
        elevation: 8,
        shadowColor: const Color(0x663B5BDB),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: activo
              ? const BorderSide(color: AppColors.accent, width: 3)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => irASeccion(context, SeccionApp.mapa),
          child: const SizedBox(
            width: 54,
            height: 54,
            child: Icon(Icons.near_me_rounded, color: Colors.white, size: 26),
          ),
        ),
      ),
    );
  }
}

/// Las secciones en un solo shell: cambiar de sección muestra la
/// pantalla tal como se dejó (una búsqueda de viaje, el filtro de líneas).
/// Cada pantalla se construye la primera vez que se visita y, mientras está
/// oculta, sus animaciones y consultas periódicas se detienen (TickerMode).
class ShellPrincipal extends StatefulWidget {
  const ShellPrincipal({
    super.key,
    required this.seccionInicial,
    this.idRutaInicial,
    this.viajeInicial,
    this.esDemostracion = false,
    required this.inicio,
    required this.rutas,
    required this.mapa,
    required this.congestion,
  });

  final SeccionApp seccionInicial;
  final int? idRutaInicial;
  final PedidoViaje? viajeInicial;
  final bool esDemostracion;
  final WidgetBuilder inicio;
  final WidgetBuilder rutas;
  final WidgetBuilder congestion;

  /// El mapa recibe la línea o el viaje pedidos y el número de pedido
  /// ([NavegacionApp.solicitudMapa]).
  final Widget Function(
    BuildContext context,
    int? idRuta,
    PedidoViaje? viaje,
    int solicitud,
  )
  mapa;

  @override
  State<ShellPrincipal> createState() => _ShellPrincipalState();
}

class _ShellPrincipalState extends State<ShellPrincipal> {
  late final NavegacionApp _navegacion = NavegacionApp(
    seccion: widget.seccionInicial,
    idRutaMapa: widget.idRutaInicial,
    viajeMapa: widget.viajeInicial,
  )..addListener(_alCambiar);
  late final Set<SeccionApp> _visitadas = {widget.seccionInicial};

  /// Las páginas no se pierden al pasar entre el diseño de celular y el de
  /// escritorio (por ejemplo, al girar la tableta).
  final _llavePaginas = GlobalKey();

  /// Cuántas veces se abrió cada sección: al cambiar, la nueva entra con un
  /// fundido suave sin perder su estado.
  final _aperturas = <SeccionApp, int>{};

  void _alCambiar() => setState(() {
    final s = _navegacion.seccion;
    _visitadas.add(s);
    _aperturas[s] = (_aperturas[s] ?? 0) + 1;
  });

  @override
  void dispose() {
    _navegacion.dispose();
    super.dispose();
  }

  Widget _pagina(SeccionApp s) => switch (s) {
    SeccionApp.inicio => Builder(builder: widget.inicio),
    SeccionApp.rutas => Builder(builder: widget.rutas),
    SeccionApp.mapa => Builder(
      builder: (context) => widget.mapa(
        context,
        _navegacion.idRutaMapa,
        _navegacion.viajeMapa,
        _navegacion.solicitudMapa,
      ),
    ),
    SeccionApp.congestion => Builder(builder: widget.congestion),
  };

  @override
  Widget build(BuildContext context) {
    final actual = _navegacion.seccion;
    return AlcanceNavegacion(
      notifier: _navegacion,
      // El botón atrás del celular también vuelve a la sección anterior;
      // sin anterior, se comporta como siempre.
      child: PopScope(
        canPop: !_navegacion.puedeVolver,
        onPopInvokedWithResult: (salio, _) {
          if (!salio) _navegacion.volver();
        },
        child: MarcoApp(
          seccion: actual,
          esDemostracion: widget.esDemostracion,
          child: IndexedStack(
            key: _llavePaginas,
            index: SeccionApp.values.indexOf(actual),
            sizing: StackFit.expand,
            children: [
              for (final s in SeccionApp.values)
                TickerMode(
                  enabled: s == actual,
                  child: _visitadas.contains(s)
                      ? EntradaSuave(
                          key: ValueKey('entrada-${s.name}'),
                          disparador: _aperturas[s] ?? 0,
                          child: _pagina(s),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Marco de cada pantalla. Dentro de [ShellPrincipal] solo devuelve el
/// contenido (el shell ya dibuja las barras); suelta (en algunas pruebas)
/// dibuja su propio [MarcoApp].
/// Secciones que abren con su propio panel de mapa y la cuenta encima, sin
/// barra superior.
const seccionesConPanel = {
  SeccionApp.inicio,
  SeccionApp.rutas,
  SeccionApp.congestion,
};

class ShellScaffold extends StatelessWidget {
  const ShellScaffold({
    super.key,
    required this.seccion,
    required this.child,
    this.esDemostracion = false,
  });

  final SeccionApp seccion;
  final Widget child;

  /// Los datos de la pantalla son de prueba (sin backend): la barra superior
  /// lo avisa con "Modo demostración".
  final bool esDemostracion;

  static const double anchoMinimoEscritorio = 760;

  @override
  Widget build(BuildContext context) {
    if (AlcanceNavegacion.existe(context)) return child;
    return MarcoApp(
      seccion: seccion,
      esDemostracion: esDemostracion,
      child: child,
    );
  }
}
