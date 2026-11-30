import 'package:flutter/material.dart';

import '../../features/map/cabecera_mapa.dart';
import '../../features/shell/app_shell.dart';
import '../../features/shell/navegacion_app.dart';
import 'app_colors.dart';

/// Trazos de rutas de fondo de los encabezados índigo: una línea ámbar con su
/// parada y una punteada blanca.
class TrazosRuta extends CustomPainter {
  const TrazosRuta();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final ambar = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final camino = Path()
      ..moveTo(w * 0.35, h * 1.1)
      ..cubicTo(w * 0.55, h * 0.75, w * 0.6, h * 0.2, w * 0.82, h * 0.3)
      ..cubicTo(w * 0.95, h * 0.36, w * 1.0, h * 0.1, w * 1.05, -h * 0.05);
    canvas.drawPath(camino, ambar);
    canvas.drawCircle(
      Offset(w * 0.82, h * 0.3),
      5,
      Paint()..color = AppColors.accent.withValues(alpha: 0.6),
    );
    final blanca = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var x = w * 0.45; x < w; x += 14) {
      final y = h * 0.95 - (x - w * 0.45) * 0.35 * (h / w).clamp(0.2, 1.0);
      canvas.drawLine(Offset(x, y), Offset(x + 2, y - 0.7), blanca);
    }
  }

  @override
  bool shouldRepaint(covariant TrazosRuta oldDelegate) => false;
}

/// Panel con el que abren las secciones (Líneas, Congestión): el mismo fondo de
/// mapa que la cabecera de Inicio y del Login ([FondoCabecera]), con
/// antetítulo, título, detalle opcional y una acción a la derecha (o debajo,
/// si no cabe).
class BandaEncabezado extends StatelessWidget {
  const BandaEncabezado({
    super.key = const ValueKey('banda-encabezado'),
    required this.antetitulo,
    required this.titulo,
    this.detalle,
    this.accion,
    this.relleno = 16,
    this.anchoMaximo = 880,
    this.mostrarMapa = false,
  });

  final String antetitulo;
  final String titulo;
  final String? detalle;
  final Widget? accion;

  /// Margen lateral del contenido (el mismo que el resto de la pantalla).
  final double relleno;
  final double anchoMaximo;

  /// Si carga las teselas de OpenStreetMap; sin ellas queda el degradado con
  /// la ruta (pruebas, sin conexión).
  final bool mostrarMapa;

  @override
  Widget build(BuildContext context) {
    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          antetitulo,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: AppColors.primarySoft,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            height: 1.15,
            letterSpacing: -0.4,
            color: Colors.white,
          ),
        ),
        if (detalle case final d?) ...[
          const SizedBox(height: 8),
          Text(
            d,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: AppColors.primarySoft,
            ),
          ),
        ],
      ],
    );
    final accion = this.accion;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Stack(
        children: [
          Positioned.fill(
            child: FondoCabecera(
              mostrarTeselas: mostrarMapa,
              animar: mostrarMapa,
              veloSobreRuta: true,
            ),
          ),
          // Atribución de OpenStreetMap: obligatoria, pero plegable.
          Positioned(
            right: 12,
            bottom: 6,
            child: AtribucionOsm(recogerSola: mostrarMapa),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              relleno,
              MediaQuery.paddingOf(context).top + 22,
              relleno,
              30,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BotonVolver(color: Colors.white),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: anchoMaximo),
                      child: LayoutBuilder(
                        builder: (context, area) {
                          if (accion == null) return textos;
                          if (area.maxWidth < 560) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                textos,
                                const SizedBox(height: 16),
                                accion,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(child: textos),
                              const SizedBox(width: 16),
                              accion,
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (AvisoDemostracion.of(context)) ...[
                  const DemoPill(),
                  const SizedBox(width: 8),
                ],
                // La cuenta va encima del panel, como en la cabecera de Inicio.
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const UserAvatar(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
