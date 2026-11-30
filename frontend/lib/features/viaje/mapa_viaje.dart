import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../map/buses_en_vivo.dart';
import '../map/ruta_map.dart';
import '../routes/ruta_card.dart';
import '../map/ubicacion_usuario.dart';
import 'busqueda_viaje.dart';
import 'planificador_viaje.dart';

/// Mapa de Planificar viaje. Sin resultado elegido no dibuja ninguna línea:
/// solo el origen y el destino. Con un resultado elegido dibuja solo el
/// camino del viaje: el tramo de cada línea entre la subida y la bajada, sus
/// paraderos y las caminatas punteadas (no la línea entera).
class MapaViaje extends StatelessWidget {
  const MapaViaje({
    super.key,
    required this.planificador,
    this.esDemostracion = false,
    this.mostrarTeselas = true,
    this.ubicacion,
    this.buses,
  });

  /// Buses en vivo de la línea en curso, si se siguen.
  final SeguidorBuses? buses;

  final PlanificadorViaje planificador;
  final bool esDemostracion;

  /// false en las pruebas (sin internet): el mapa se dibuja sin teselas.
  final bool mostrarTeselas;

  /// Ubicación del usuario (botón "Mi ubicación" y marcador azul).
  final UbicacionUsuario? ubicacion;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: planificador,
      builder: (context, _) {
        final origen = planificador.origen?.posicion;
        final destino = planificador.destino?.posicion;
        final elegida = planificador.elegida;
        final sube = elegida == null ? null : posicionDe(elegida.sube);
        // Donde se baja al final (con transbordo, de la segunda línea).
        final baja = elegida == null ? null : posicionDe(elegida.bajaFinal);
        final segundo = elegida?.segundoTramo;
        final bajaPrimera = segundo == null ? null : posicionDe(elegida!.baja);
        final subeSegunda = segundo == null ? null : posicionDe(segundo.sube);
        final trazadoSegunda = segundo == null
            ? const <LatLng>[]
            : planificador.recorridoDe(segundo);
        final enCurso = planificador.tramoEnCurso;
        // Si comparto a bordo, mi propio bus ya es mi punto azul.
        final propia =
            planificador.compartiendo && planificador.paso == PasoViaje.aBordo
            ? ubicacion?.posicion?.punto
            : null;
        return RutaMap(
          buses: buses,
          colorBuses: enCurso == null
              ? AppColors.primary
              : ColoresDeTono.de(enCurso.ruta.tono).icono,
          omitirBusCercaDe: propia,
          paraderos: elegida == null
              ? const []
              : [
                  for (final t in elegida.tramos) ...[
                    t.sube,
                    ...t.paraderosIntermedios,
                    t.baja,
                  ],
                ],
          trazado: elegida == null
              ? const []
              : planificador.recorridoDe(elegida.primerTramo),
          paraderosDestacados: elegida == null
              ? const []
              : [
                  for (final t in elegida.tramos) ...[t.sube, t.baja],
                ],
          esDemostracion: esDemostracion,
          mostrarTeselas: mostrarTeselas,
          ubicacion: ubicacion,
          alTocar: planificador.fijarPunto,
          encuadre: [
            ?origen,
            ?sube,
            ?bajaPrimera,
            ?subeSegunda,
            ?baja,
            ?destino,
          ],
          lineasExtra: [
            if (origen != null && sube != null) _caminata(origen, sube),
            if (bajaPrimera != null && subeSegunda != null)
              _caminata(bajaPrimera, subeSegunda),
            if (trazadoSegunda.length >= 2)
              Polyline(
                points: trazadoSegunda,
                strokeWidth: 4,
                color: AppColors.primary.withValues(alpha: 0.6),
              ),
            if (baja != null && destino != null) _caminata(baja, destino),
          ],
          marcadoresExtra: [
            if (origen != null)
              _marcador(
                origen,
                'Desde: ${planificador.origen!.nombre}',
                Icons.trip_origin,
                AppColors.success,
              ),
            if (destino != null)
              _marcador(
                destino,
                'Hasta: ${planificador.destino!.nombre}',
                Icons.place,
                AppColors.danger,
              ),
          ],
        );
      },
    );
  }

  static Polyline _caminata(LatLng desde, LatLng hasta) {
    return Polyline(
      points: [desde, hasta],
      strokeWidth: 4,
      color: AppColors.textMuted,
      pattern: const StrokePattern.dotted(),
    );
  }

  static Marker _marcador(
    LatLng punto,
    String ayuda,
    IconData icono,
    Color color,
  ) {
    return Marker(
      point: punto,
      width: 36,
      height: 36,
      child: Tooltip(
        message: ayuda,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surface,
            border: Border.all(color: color, width: 3),
          ),
          child: Icon(icono, size: 18, color: color),
        ),
      ),
    );
  }
}
