import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/data/lugares/indice_lugares.dart';
import 'package:piurago/data/lugares/lugares_corregidos.dart';
import 'package:piurago/data/lugares/lugares_piura.dart';

/// Lugares que OpenStreetMap tiene mal escritos o sin la sigla con la que
/// los busca la gente.
void main() {
  final indice = IndiceLugares(lugaresDePiura);
  const utp = 'Universidad Tecnológica del Perú (UTP)';

  for (final consulta in [
    'utp',
    'UTP',
    'universidad tecnologica',
    'tecnológica del perú',
  ]) {
    test('"$consulta" sugiere la UTP de Piura', () {
      final nombres = indice.sugerir(consulta).map((l) => l.nombre).toList();
      expect(nombres.indexOf(utp), inInclusiveRange(0, 2), reason: '$nombres');
    });
  }

  test('la UTP queda en la Av. Andrés Avelino Cáceres (El Trébol)', () {
    final lugar = lugaresDePiura.firstWhere((l) => l.nombre == utp);
    expect(lugar.posicion.latitude, closeTo(-5.18264, 0.0005));
    expect(lugar.posicion.longitude, closeTo(-80.64070, 0.0005));
    expect(lugar.detalle, contains('Andrés Avelino Cáceres'));
  });

  test('conserva toda la base de OpenStreetMap', () {
    expect(
      lugaresDePiura.length,
      lugaresCorregidos.length + lugaresPiura.length,
    );
  });
}
