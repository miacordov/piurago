import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Marco común del inicio de sesión y de la activación de ubicación:
/// panel de color a la izquierda y contenido a la derecha. En pantallas
/// angostas el panel pasa a ser una franja arriba.
class AuthShell extends StatelessWidget {
  const AuthShell({super.key, required this.child});

  final Widget child;

  static const double _anchoMinimoDosColumnas = 760;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= _anchoMinimoDosColumnas) {
            return Row(
              children: [
                const Expanded(flex: 9, child: _Hero(compacto: false)),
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
                                  maxWidth: 440,
                                ),
                                child: child,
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
                  const _Hero(compacto: true),
                  ColoredBox(
                    color: AppColors.primary,
                    child: Container(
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
  const _Hero({required this.compacto});

  final bool compacto;

  @override
  Widget build(BuildContext context) {
    if (compacto) {
      return Container(
        width: double.infinity,
        color: AppColors.primary,
        child: CustomPaint(
          painter: const _TrazoAmbar(),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              MediaQuery.paddingOf(context).top + 32,
              24,
              36,
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Marca(),
                SizedBox(height: 56),
                _Titular(tamano: 28),
                SizedBox(height: 8),
                _Bajada(),
              ],
            ),
          ),
        ),
      );
    }
    return Container(
      width: double.infinity,
      color: AppColors.primary,
      padding: const EdgeInsets.all(64),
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
          // Si la ventana es muy baja, se omite la ilustración.
          if (area.maxHeight < 460) {
            return const SingleChildScrollView(child: textos);
          }
          return const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              textos,
              SizedBox(height: 24),
              Expanded(child: _Ilustracion()),
            ],
          );
        },
      ),
    );
  }
}

class _Titular extends StatelessWidget {
  const _Titular({required this.tamano});

  final double tamano;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: Text(
        'Tu ruta por Piura, más clara y más cerca.',
        style: TextStyle(
          color: Colors.white,
          fontSize: tamano,
          fontWeight: FontWeight.w800,
          height: 1.15,
        ),
      ),
    );
  }
}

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
            color: AppColors.accent,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.directions_bus_rounded,
            color: AppColors.onAccent,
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
      'Rutas, buses en vivo y congestión de Piura y Castilla.',
      style: TextStyle(color: AppColors.primarySoft, fontSize: 15, height: 1.4),
    );
  }
}

/// Trazo de ruta ámbar con su parada, de fondo en el encabezado del celular.
class _TrazoAmbar extends CustomPainter {
  const _TrazoAmbar();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final punteado = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var x = 0.0; x < w; x += 13) {
      final y = h * 0.78 - math.sin(x / w * math.pi * 1.6) * h * 0.12;
      canvas.drawLine(Offset(x, y), Offset(x + 2, y), punteado);
    }
    final ambar = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final camino = Path()
      ..moveTo(-10, h * 0.48)
      ..cubicTo(w * 0.2, h * 0.58, w * 0.42, h * 0.22, w * 0.64, h * 0.34)
      ..cubicTo(w * 0.82, h * 0.44, w * 0.92, h * 0.6, w + 10, h * 0.56);
    canvas.drawPath(camino, ambar);
    final parada = Offset(w * 0.64, h * 0.34);
    canvas.drawCircle(parada, 9, Paint()..color = AppColors.accent);
    canvas.drawCircle(
      parada,
      20,
      Paint()
        ..color = AppColors.accent.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ilustración de la ruta. Se reduce sola para caber en el espacio disponible.
class _Ilustracion extends StatelessWidget {
  const _Ilustracion();

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.topLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 240,
              height: 260,
              child: CustomPaint(painter: _RutaPainter()),
            ),
            SizedBox(width: 16),
            SizedBox(
              width: 110,
              child: Text(
                'Rutas en tiempo real',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dibuja la ruta en forma de S con un círculo en cada extremo. Deja un
/// margen para que el trazo no quede pegado al borde.
class _RutaPainter extends CustomPainter {
  const _RutaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final trazo = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round;
    final radio = w * 0.14;
    final arriba = Offset(w * 0.80, h * 0.16);
    final abajo = Offset(w * 0.17, h * 0.84);

    final camino = Path()
      ..moveTo(arriba.dx - radio, arriba.dy)
      ..lineTo(w * 0.32, arriba.dy)
      ..cubicTo(w * 0.04, arriba.dy, w * 0.04, h * 0.50, w * 0.32, h * 0.50)
      ..lineTo(w * 0.66, h * 0.50)
      ..cubicTo(w * 0.98, h * 0.50, w * 0.98, abajo.dy, w * 0.66, abajo.dy)
      ..lineTo(abajo.dx + radio, abajo.dy);

    canvas.drawPath(camino, trazo);
    canvas.drawCircle(arriba, radio, trazo);
    canvas.drawCircle(abajo, radio, trazo);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
