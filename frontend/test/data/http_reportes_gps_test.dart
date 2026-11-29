import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:piurago/data/rutas_repository.dart';

import 'http_rutas_eta_y_codigos_test.dart' show repositorio;

/// POST /api/reportes-gps: el código HTTP se traduce a un resultado tipado
/// para que el reportador sepa si esperar (429), cortar (422) o reintentar.
void main() {
  Future<ResultadoReporteGps> reportarCon(http.Response respuesta) {
    final repo = repositorio((request) async {
      expect(request.url.path, '/api/reportes-gps');
      expect(request.method, 'POST');
      return respuesta;
    });
    return repo.reportarGps(idRuta: 900, latitud: -5.19, longitud: -80.63);
  }

  test('200 es un envío correcto', () async {
    final r = await reportarCon(http.Response('{}', 200));
    expect(r.estado, EstadoReporteGps.enviado);
    expect(r.ok, isTrue);
  });

  test('429 trae el Retry-After del backend', () async {
    final r = await reportarCon(
      http.Response(
        '{"error":"Demasiados reportes"}',
        429,
        headers: {'retry-after': '30'},
      ),
    );
    expect(r.estado, EstadoReporteGps.demasiadoPronto);
    expect(r.reintentarEn, const Duration(seconds: 30));
  });

  test('429 sin Retry-After espera 10 s por defecto', () async {
    final r = await reportarCon(http.Response('{}', 429));
    expect(r.estado, EstadoReporteGps.demasiadoPronto);
    expect(r.reintentarEn, const Duration(seconds: 10));
  });

  test('422 es un reporte implausible', () async {
    final r = await reportarCon(
      http.Response('{"error":"fuera del recorrido"}', 422),
    );
    expect(r.estado, EstadoReporteGps.implausible);
    expect(r.ok, isFalse);
  });

  test('un 500 es una falla que se puede reintentar', () async {
    final r = await reportarCon(http.Response('{}', 500));
    expect(r.estado, EstadoReporteGps.fallo);
  });
}
