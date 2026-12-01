import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';
import '../map/cabecera_mapa.dart';

/// Marco común del inicio de sesión y de la activación de ubicación:
/// panel de color a la izquierda y contenido a la derecha. En pantallas
/// angostas el panel pasa a ser una franja arriba.
class AuthShell extends StatelessWidget {
  const AuthShell({super.key, required this.child, this.mostrarMapa = true});

  final Widget child;

  /// false en las pruebas: el mapa del bloque morado va sin teselas ni
  /// movimiento.
  final bool mostrarMapa;

  static const double _anchoMinimoDosColumnas = 760;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= _anchoMinimoDosColumnas) {
            return Row(
              children: [
                Expanded(
                  flex: 9,
                  child: _Hero(compacto: false, mostrarMapa: mostrarMapa),
                ),
                Expanded(
                  flex: 11,
                  child: Container(
                    color: AppColors.background,
                    child: LayoutBuilder(
                      builder: (context, area) {
                        return SingleChildScrollView(
                          padding: const EdgeInsets.all(40),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: math.max(0, area.maxHeight - 80),
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 480,
                                ),
                                // El formulario flota en una tarjeta blanca.
                                child: Container(
                                  key: const ValueKey('tarjeta-acceso'),
                                  padding: const EdgeInsets.fromLTRB(
                                    36,
                                    36,
                                    36,
                                    32,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(28),
                                    boxShadow: sombraFlotante,
                                  ),
                                  child: child,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            );
          }
          // Celular: encabezado índigo y el formulario en un panel blanco
          // redondeado que sube sobre él, como en las apps de viaje.
          return ColoredBox(
            color: AppColors.surface,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _Hero(compacto: true, mostrarMapa: mostrarMapa),
                  // Sin fondo propio: por las esquinas de la curva se ve el
                  // mapa del bloque morado, que baja por detrás.
                  Container(
                    key: const ValueKey('panel-acceso'),
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(22, 28, 22, 40),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(30),
                      ),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: child,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.compacto, required this.mostrarMapa});

  final bool compacto;
  final bool mostrarMapa;

  /// Lo que el mapa baja por detrás de la curva de la hoja blanca (celular).
  static const _bajoHoja = 30.0;

  @override
  Widget build(BuildContext context) {
    // El mismo fondo que la cabecera de Inicio, fijo en Piura (sin pedir la
    // ubicación) y sin gestos.
    // El texto ocupa casi todo el bloque: la ruta va corrida a la derecha
    // y se apaga detrás del texto (velo encima) para que se lea.
    final fondo = FondoCabecera(
      mostrarTeselas: mostrarMapa,
      animar: mostrarMapa,
      corrimientoCamara: compacto ? 0.009 : 0.014,
      veloSobreRuta: true,
    );
    final atribucion = Positioned(
      right: 12,
      bottom: 6,
      child: AtribucionOsm(recogerSola: mostrarMapa),
    );
    if (compacto) {
      return Stack(
        key: const ValueKey('login-cabecera'),
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            bottom: -_bajoHoja,
            child: fondo,
          ),
          atribucion,
          Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              MediaQuery.paddingOf(context).top + 40,
              24,
              72,
            ),
            child: const SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: _Logo(ancho: 150)),
                  SizedBox(height: 20),
                  Center(
                    child: _Titular(
                      tamano: 14,
                      peso: FontWeight.w500,
                      alineacion: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return Stack(
      key: const ValueKey('login-cabecera'),
      fit: StackFit.expand,
      children: [
        fondo,
        atribucion,
        Padding(
          padding: const EdgeInsets.fromLTRB(64, 48, 64, 48),
          child: LayoutBuilder(
            builder: (context, area) {
              const textos = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Marca(),
                  SizedBox(height: 28),
                  _Titular(tamano: 40),
                  SizedBox(height: 10),
                  _Bajada(),
                ],
              );
              // Los beneficios van abajo; si la ventana es baja, todo se
              // desplaza en vez de desbordarse.
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: area.maxHeight),
                  // spaceBetween empuja los beneficios abajo sin medir
                  // alturas intrínsecas (que fallan con texto envuelto).
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      textos,
                      Padding(
                        padding: EdgeInsets.only(top: 28),
                        child: _Beneficios(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Lo que ofrece la app, en tarjetas translúcidas sobre el índigo.
class _Beneficios extends StatelessWidget {
  const _Beneficios();

  @override
  Widget build(BuildContext context) {
    const beneficios = [
      (
        Icons.sensors_rounded,
        'Buses en vivo',
        'Mira por dónde va tu combi, con el GPS que comparten los pasajeros.',
      ),
      (
        Icons.near_me_rounded,
        'La ruta más rápida',
        'Te decimos qué línea tomar, dónde subir y dónde bajar.',
      ),
      (
        Icons.traffic_rounded,
        'Congestión por hora',
        'Evita las horas calientes del tránsito.',
      ),
    ];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Column(
        children: [
          for (final (icono, titulo, detalle) in beneficios)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                // Opaco: el trazo de fondo no cruza el texto.
                color: Color.lerp(AppColors.primary, Colors.white, 0.10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: Row(
                children: [
                  BaldosaIcono(
                    icono: icono,
                    fondo: AppColors.primarySoft,
                    color: AppColors.primary,
                    tamano: 44,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          detalle,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            color: AppColors.primarySoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Titular extends StatelessWidget {
  const _Titular({
    required this.tamano,
    this.peso = FontWeight.w800,
    this.alineacion = TextAlign.start,
  });

  final double tamano;
  final FontWeight peso;
  final TextAlign alineacion;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: Text(
        'Tu ruta por Piura, más clara y más cerca.',
        textAlign: alineacion,
        style: TextStyle(
          color: Colors.white,
          fontSize: tamano,
          fontWeight: peso,
          height: 1.15,
        ),
      ),
    );
  }
}

/// Logo oficial de PiuraGo (la combi con el nombre), en blanco y centrado
/// sobre la cabecera del login en el celular.
class _Logo extends StatelessWidget {
  const _Logo({required this.ancho});

  final double ancho;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo_piurago.png',
      key: const ValueKey('logo-piurago'),
      width: ancho,
      // Alto fijo (proporción del logo, 905 × 563): la cabecera no salta
      // mientras la imagen carga.
      height: ancho * 563 / 905,
      semanticLabel: 'PiuraGo',
      filterQuality: FilterQuality.medium,
    );
  }
}

/// Marca de la cabecera del login en escritorio: ícono de bus y "PiuraGo".
class _Marca extends StatelessWidget {
  const _Marca();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: const ValueKey('marca-piurago'),
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.directions_bus_rounded,
            color: AppColors.primary,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        const Text(
          'PiuraGo',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

/// Bajada del titular.
class _Bajada extends StatelessWidget {
  const _Bajada();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Rutas, buses en vivo y congestión, en un solo lugar.',
      style: TextStyle(color: AppColors.primarySoft, fontSize: 15, height: 1.4),
    );
  }
}
