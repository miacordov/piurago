import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/rutas_repository.dart';
import 'package:piurago/data/trazados_piuratransporta.dart';

const santaAna = LatLng(-5.18835, -80.64085);
const grauOeste = LatLng(-5.19041, -80.64598);

/// Metros de [p] al tramo más cercano del recorrido.
double masCerca(List<LatLng> trazado, LatLng p) {
  final kx = 111320 * math.cos(p.latitude * math.pi / 180);
  const ky = 110540.0;
  var mejor = double.infinity;
  for (var i = 0; i + 1 < trazado.length; i++) {
    final ax = (trazado[i].longitude - p.longitude) * kx;
    final ay = (trazado[i].latitude - p.latitude) * ky;
    final dx = (trazado[i + 1].longitude - p.longitude) * kx - ax;
    final dy = (trazado[i + 1].latitude - p.latitude) * ky - ay;
    final largo = dx * dx + dy * dy;
    final t = largo == 0 ? 0.0 : (-(ax * dx + ay * dy) / largo).clamp(0.0, 1.0);
    final d = math.sqrt(math.pow(ax + t * dx, 2) + math.pow(ay + t * dy, 2));
    if (d < mejor) mejor = d;
  }
  return mejor;
}

void main() {
  const repo = FakeRutasRepository();

  test('las 20 líneas de PiuraTransporta tienen su recorrido completo', () {
    expect(trazadosPiuraTransporta, hasLength(20));
    for (final t in trazadosPiuraTransporta.values) {
      expect(t.length, greaterThan(40));
    }
  });

  test('la Super Star (RD-02) pasa por Santa Ana y por la Av. Grau', () async {
    final rutas = await repo.listar();
    final rd02 = rutas.firstWhere((r) => r.codigo == 'RD-02');

    final trazado = await repo.trazado(rd02.idRuta);

    expect(masCerca(trazado, santaAna), lessThan(100));
    expect(masCerca(trazado, grauOeste), lessThan(100));
  });

  test(
    'las líneas que no están en PiuraTransporta conservan el oficial',
    () async {
      final rutas = await repo.listar();
      for (final codigo in ['RD-12', 'RD-17']) {
        final r = rutas.firstWhere((r) => r.codigo == codigo);
        expect(await repo.trazado(r.idRuta), isNotEmpty, reason: codigo);
      }
    },
  );
}
