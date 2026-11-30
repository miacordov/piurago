import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/viajes/historial_viajes.dart';

AuthService sesion({String? email}) => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('token-carla', email: email);

const cuerpo = '''
{"puntos":40,"viajes":6,"viajesCompartidos":4,"insignias":[
 {"codigo":"PRIMER_APORTE","nombre":"Primer aporte","descripcion":"Comparte tu ubicación en un viaje","obtenida":true,"progreso":1,"meta":1},
 {"codigo":"GUIA_DE_LINEA","nombre":"Guía de la RD-10","descripcion":"Comparte 10 viajes en una misma línea","obtenida":false,"progreso":4,"meta":10}
]}''';

void main() {
  test('con cuenta trae los puntos y las insignias', () async {
    late http.Request pedido;
    final historial = HistorialViajes(
      baseUrl: Uri.parse('http://api.test'),
      authService: sesion(email: 'carla@correo.com'),
      cliente: MockClient((r) async {
        pedido = r;
        return http.Response(
          cuerpo,
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final aporte = (await historial.aporte())!;

    expect(pedido.method, 'GET');
    expect(pedido.url.toString(), 'http://api.test/api/viajes/aporte');
    expect(pedido.headers['Authorization'], 'Bearer token-carla');
    expect(aporte.puntos, 40);
    expect(aporte.viajesCompartidos, 4);
    expect(aporte.insignias, hasLength(2));
    expect(aporte.insignias[1].nombre, 'Guía de la RD-10');
    expect(aporte.insignias[1].obtenida, isFalse);
    expect(aporte.insignias[1].progreso, 4);
    expect(aporte.insignias[1].meta, 10);
  });

  test('sin cuenta no pide nada', () async {
    var pedidos = 0;
    final historial = HistorialViajes(
      authService: sesion(),
      cliente: MockClient((_) async {
        pedidos++;
        return http.Response(cuerpo, 200);
      }),
    );

    expect(await historial.aporte(), isNull);
    expect(pedidos, 0);
  });

  test('si falla da null', () async {
    final historial = HistorialViajes(
      authService: sesion(email: 'carla@correo.com'),
      cliente: MockClient((_) async => http.Response('', 500)),
    );

    expect(await historial.aporte(), isNull);
  });
}
