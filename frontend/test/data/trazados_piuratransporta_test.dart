import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/rutas_repository.dart';
import 'package:piurago/data/trazados_piuratransporta.dart';
import 'package:piurago/features/viaje/busqueda_viaje.dart';

const santaAna = LatLng(-5.18835, -80.64085);
const grauOeste = LatLng(-5.19041, -80.64598);

double masCerca(List<LatLng> trazado, LatLng p) =>
    trazado.map((q) => distanciaMetros(p, q)).reduce((a, b) => a < b ? a : b);

void main() {
  const repo = FakeRutasRepository();

  test('las 20 líneas de PiuraTransporta tienen su recorrido completo', () {
    expect(trazadosPiuraTransporta, hasLength(20));
    for (final t in trazadosPiuraTransporta.values) {
      expect(t.length, greaterThan(100));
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
