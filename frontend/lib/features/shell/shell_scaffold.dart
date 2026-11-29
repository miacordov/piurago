import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'app_shell.dart';
import 'navegacion_app.dart';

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
                      TopBar(esDemostracion: esDemostracion),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            automaticallyImplyLeading: false,
            shape: const Border(bottom: BorderSide(color: AppColors.border)),
            title: const BrandLogo(),
            actions: const [
              Padding(padding: EdgeInsets.only(right: 12), child: UserAvatar()),
            ],
          ),
          body: child,
          bottomNavigationBar: BarraSecciones(seccion: seccion),
        );
      },
    );
  }
}

/// Barra de navegación inferior del celular.
class BarraSecciones extends StatelessWidget {
  const BarraSecciones({super.key, required this.seccion});

  final SeccionApp seccion;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: seccionesEnOrden.indexOf(seccion),
      onDestinationSelected: (i) => irASeccion(context, seccionesEnOrden[i]),
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primarySoft,
      height: 64,
      destinations: [
        for (final s in seccionesEnOrden)
          NavigationDestination(
            key: ValueKey('seccion-${s.nombre}'),
            icon: Icon(s.icono, color: AppColors.textMuted),
            selectedIcon: Icon(s.icono, color: AppColors.primary),
            label: s.nombre,
          ),
      ],
    );
  }
}

/// Las tres secciones en un solo shell: cambiar de sección muestra la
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
    required this.rutas,
    required this.mapa,
    required this.congestion,
  });

  final SeccionApp seccionInicial;
  final int? idRutaInicial;
  final PedidoViaje? viajeInicial;
  final bool esDemostracion;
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

  void _alCambiar() => setState(() => _visitadas.add(_navegacion.seccion));

  @override
  void dispose() {
    _navegacion.dispose();
    super.dispose();
  }

  Widget _pagina(SeccionApp s) => switch (s) {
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
                    ? _pagina(s)
                    : const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }
}

/// Marco de cada pantalla. Dentro de [ShellPrincipal] solo devuelve el
/// contenido (el shell ya dibuja las barras); suelta (en algunas pruebas)
/// dibuja su propio [MarcoApp].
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
