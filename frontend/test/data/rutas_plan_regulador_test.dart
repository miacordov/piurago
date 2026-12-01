import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/data/rutas_repository.dart';

/// La app muestra las mismas líneas que piuratransporta.com/rutas (revisado
/// el 30/11/2026: 20 líneas). Las del Plan Regulador que no publica
/// (RD-07, RD-12, RD-13 de 3W Tours y RD-17) se quitaron: ver
/// docs/datos/rutas-plan-regulador.md. RD-10 (Bolognesi 6C) y RD-19
/// (Corredor Morado) están fuera de servicio y no se muestran.
const lineasPiuraTransporta = {
  'RD-01', 'RD-02', 'RD-03', 'RD-05', 'RD-08', 'RD-09', //
  'RD-11', 'RD-14', 'RD-15', 'RD-16', 'RD-18', 'RD-20', //
  'RD-21', 'RD-22', 'U-03', 'U-04', 'I-18', 'I-19',
};

void main() {
  const repositorio = FakeRutasRepository();

  test('la app tiene las 18 líneas en servicio de piuratransporta', () async {
    final rutas = await repositorio.listar();
    expect(rutas.map((r) => r.codigo).toSet(), lineasPiuraTransporta);
    expect(rutas.map((r) => r.idRuta).toSet(), hasLength(18));
  });

  test('no quedan las líneas que piuratransporta no publica', () async {
    final rutas = await repositorio.listar();
    for (final codigo in ['RD-07', 'RD-12', 'RD-13', 'RD-17']) {
      expect(rutas.where((r) => r.codigo == codigo), isEmpty, reason: codigo);
    }
    expect(rutas.where((r) => r.empresa == '3W Tours'), isEmpty);
  });

  test('cada línea tiene su recorrido de piuratransporta', () async {
    for (final ruta in await repositorio.listar()) {
      expect(
        (await repositorio.trazado(ruta.idRuta)).length,
        greaterThan(10),
        reason: ruta.codigo,
      );
    }
  });
}
