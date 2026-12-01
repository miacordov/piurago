import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/api/http_rutas_repository.dart';
import 'package:piurago/data/models/resumen_congestion.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/data/rutas_repository.dart';

bool esRetirada(Ruta r) {
  final empresa = (r.empresa ?? '').toLowerCase();
  return empresa.contains('bolognesi 6c') ||
      empresa.contains('corredor morado');
}

void main() {
  test(
    'los datos locales ya no traen Bolognesi 6C ni Corredor Morado',
    () async {
      final rutas = await const FakeRutasRepository().listar();

      expect(rutas, isNotEmpty);
      expect(rutas.where(esRetirada), isEmpty);
    },
  );

  test('si el backend aún las devuelve, la app las oculta', () async {
    final auth = AuthService(
      cliente: MockClient(
        (_) async => http.Response(jsonEncode({'token': 't'}), 200),
      ),
      almacen: AlmacenSesionMemoria(),
    );
    final repo = HttpRutasRepository(
      cliente: MockClient(
        (_) async => http.Response(
          jsonEncode([
            {
              'idRuta': 1,
              'nombre': 'Línea viva',
              'codigo': 'U-04',
              'empresa': 'El Sol de Piura',
              'activa': true,
            },
            {
              'idRuta': 2,
              'nombre': 'UPIS - Mata La Cruz',
              'codigo': 'RD-10',
              'empresa': 'Bolognesi 6C SA',
              'activa': true,
            },
            {
              'idRuta': 3,
              'nombre': 'El Indio - Colectora',
              'codigo': 'RD-19',
              'empresa': 'Corredor Morado SAA',
              'activa': true,
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
      baseUrl: Uri.parse('http://localhost:8080'),
      authService: auth,
    );

    final rutas = await repo.listar();

    expect(rutas.map((r) => r.codigo), ['U-04']);
  });

  test('se reconocen por su código aunque el nombre de la empresa cambie', () {
    for (final codigo in ['RD-10', 'RD-19']) {
      expect(
        lineaRetirada(
          Ruta(idRuta: 1, nombre: 'x', codigo: codigo, empresa: 'Otra SA'),
        ),
        isTrue,
        reason: codigo,
      );
    }
    expect(
      lineaRetirada(
        const Ruta(idRuta: 1, nombre: 'x', codigo: 'RD-11', empresa: 'X'),
      ),
      isFalse,
    );
  });

  test('Congestión no muestra tramos críticos de las líneas retiradas', () {
    Map<String, Object> tramo(String codigo) => {
      'codigoRuta': codigo,
      'nombreRuta': 'Línea $codigo',
      'desde': 'A',
      'hasta': 'B',
      'velocidadPromedio': 6,
      'nivel': 'ALTA',
    };
    final resumen = ResumenCongestion.fromJson({
      'franjaHoraria': 'MANANA_PICO',
      'diaSemana': 'LUNES',
      'tramosCriticos': [tramo('RD-10'), tramo('RD-11'), tramo('RD-19')],
    });

    expect(resumen.tramosCriticos.map((t) => t.codigoRuta), ['RD-11']);
  });
}
