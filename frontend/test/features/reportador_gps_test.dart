import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/data/rutas_repository.dart';
import 'package:piurago/features/viaje/reportador_gps.dart';

/// Fuente de reportes GPS falsa que cuenta intentos y puede fallar.
class _FakeFuenteGps implements FuenteReportesGps {
  _FakeFuenteGps({this.fallarPrimera = false, this.fallarSiempre = false});

  bool fallarPrimera;
  bool fallarSiempre;
  int intentos = 0;
  final List<({int idRuta, double lat, double lng})> enviados = [];

  @override
  Future<bool> reportarGps({
    required int idRuta,
    required double latitud,
    required double longitud,
  }) async {
    intentos++;
    if (fallarSiempre) return false;
    if (fallarPrimera && intentos == 1) return false;
    enviados.add((idRuta: idRuta, lat: latitud, lng: longitud));
    return true;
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
  });
}
