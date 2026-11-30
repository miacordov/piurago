import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/data/rutas_repository.dart';
import 'package:piurago/features/viaje/reportador_gps.dart';

/// Fuente de reportes GPS falsa que cuenta intentos y puede fallar.
class _FakeFuenteGps implements FuenteReportesGps {
  _FakeFuenteGps({
    this.fallarPrimera = false,
    this.fallarSiempre = false,
    List<ResultadoReporteGps>? respuestas,
  }) : respuestas = respuestas ?? [];

  final bool fallarPrimera;
  final bool fallarSiempre;

  /// Respuestas del backend en orden; vacía = envío correcto.
  final List<ResultadoReporteGps> respuestas;
  int intentos = 0;
  final enviados = <({int idRuta, double lat, double lng})>[];

  @override
  Future<ResultadoReporteGps> reportarGps({
    required int idRuta,
    required double latitud,
    required double longitud,
  }) async {
    intentos++;
    if (fallarSiempre) return const ResultadoReporteGps.fallo();
    if (fallarPrimera && intentos == 1) {
      return const ResultadoReporteGps.fallo();
    }
    if (respuestas.isNotEmpty) {
      final r = respuestas.removeAt(0);
      if (!r.ok) return r;
    }
    enviados.add((idRuta: idRuta, lat: latitud, lng: longitud));
    return const ResultadoReporteGps.enviado();
  }
}

void main() {
  group('ReportadorGpsColaborativo', () {
    test('respeta el throttle y envía con el idRuta correcto', () async {
      final fuente = _FakeFuenteGps();
      var ahora = DateTime(2026, 11, 29, 12);
      final reportador = ReportadorGpsColaborativo(
        repositorio: fuente,
        idRuta: 7,
        reloj: () => ahora,
        intervalo: const Duration(seconds: 7),
      );

      expect(await reportador.reportar(-5.1, -80.6), isTrue); // t0: envía

      ahora = ahora.add(const Duration(seconds: 3));
      expect(await reportador.reportar(-5.2, -80.7), isFalse); // < intervalo

      ahora = ahora.add(const Duration(seconds: 5)); // total 8 s
      expect(await reportador.reportar(-5.3, -80.8), isTrue); // envía

      expect(fuente.enviados.length, 2);
      expect(fuente.enviados.every((e) => e.idRuta == 7), isTrue);
      expect(fuente.enviados.first.lat, closeTo(-5.1, 1e-9));
      expect(fuente.enviados.last.lat, closeTo(-5.3, 1e-9));
    });

    test('reintenta en silencio una vez si el backend falla', () async {
      final fuente = _FakeFuenteGps(fallarPrimera: true);
      final reportador = ReportadorGpsColaborativo(
        repositorio: fuente,
        idRuta: 1,
        reloj: () => DateTime(2026, 11, 29, 12),
      );

      expect(await reportador.reportar(-5.1, -80.6), isTrue);
      expect(fuente.intentos, 2); // primer intento falló, reintento ok
      expect(fuente.enviados.length, 1);
    });

    test('devuelve false si falla incluso tras el reintento', () async {
      final fuente = _FakeFuenteGps(fallarSiempre: true);
      final reportador = ReportadorGpsColaborativo(
        repositorio: fuente,
        idRuta: 1,
        reloj: () => DateTime(2026, 11, 29, 12),
      );

      expect(await reportador.reportar(-5.1, -80.6), isFalse);
      expect(fuente.enviados, isEmpty);
    });

    test('detener corta los envíos siguientes', () async {
      final fuente = _FakeFuenteGps();
      var ahora = DateTime(2026, 11, 29, 12);
      final reportador = ReportadorGpsColaborativo(
        repositorio: fuente,
        idRuta: 1,
        reloj: () => ahora,
      );

      expect(await reportador.reportar(-5.1, -80.6), isTrue);
      reportador.detener();

      ahora = ahora.add(const Duration(seconds: 30));
      expect(await reportador.reportar(-5.2, -80.7), isFalse);
      expect(fuente.enviados.length, 1);
    });

    test('ante un 429 espera el Retry-After y no reintenta', () async {
      final fuente = _FakeFuenteGps(
        respuestas: [
          const ResultadoReporteGps.demasiadoPronto(Duration(seconds: 20)),
        ],
      );
      var ahora = DateTime(2026, 11, 29, 12);
      final reportador = ReportadorGpsColaborativo(
        repositorio: fuente,
        idRuta: 1,
        reloj: () => ahora,
      );

      expect(await reportador.reportar(-5.1, -80.6), isFalse);
      expect(fuente.intentos, 1); // sin reintento inmediato

      ahora = ahora.add(
        const Duration(seconds: 8),
      ); // pasó el throttle, no el Retry-After
      expect(await reportador.reportar(-5.1, -80.6), isFalse);
      expect(fuente.intentos, 1);

      ahora = ahora.add(const Duration(seconds: 13)); // 21 s: ya puede
      expect(await reportador.reportar(-5.1, -80.6), isTrue);
      expect(fuente.intentos, 2);
    });

    test('tras 3 rechazos 422 seguidos deja de reportar y avisa', () async {
      final fuente = _FakeFuenteGps(
        respuestas: List.filled(
          3,
          const ResultadoReporteGps.implausible(),
          growable: true,
        ),
      );
      var ahora = DateTime(2026, 11, 29, 12);
      var avisos = 0;
      final reportador = ReportadorGpsColaborativo(
        repositorio: fuente,
        idRuta: 1,
        reloj: () => ahora,
        alParecerOtraLinea: () => avisos++,
      );

      for (var i = 0; i < 3; i++) {
        expect(await reportador.reportar(-5.1, -80.6), isFalse);
        ahora = ahora.add(const Duration(seconds: 8));
      }
      expect(fuente.intentos, 3); // un 422 no se reintenta
      expect(reportador.pareceOtraLinea, isTrue);
      expect(avisos, 1);

      expect(await reportador.reportar(-5.1, -80.6), isFalse);
      expect(fuente.intentos, 3); // ya no envía
    });

    test('un envío correcto reinicia la cuenta de rechazos 422', () async {
      const impl = ResultadoReporteGps.implausible();
      final fuente = _FakeFuenteGps(
        respuestas: [
          impl,
          impl,
          const ResultadoReporteGps.enviado(),
          impl,
          impl,
        ],
      );
      var ahora = DateTime(2026, 11, 29, 12);
      final reportador = ReportadorGpsColaborativo(
        repositorio: fuente,
        idRuta: 1,
        reloj: () => ahora,
      );

      for (var i = 0; i < 5; i++) {
        await reportador.reportar(-5.1, -80.6);
        ahora = ahora.add(const Duration(seconds: 8));
      }
      expect(reportador.pareceOtraLinea, isFalse);
      expect(fuente.intentos, 5);
    });
  });
}
