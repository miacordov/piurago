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

const cuerpoTrayecto = '''
{"partidaNombre":"Casa","partidaLatitud":-5.194,"partidaLongitud":-80.633,
 "llegadaNombre":"UTP","llegadaLatitud":-5.179,"llegadaLongitud":-80.654,
 "viajes":4,"horaHabitual":"07:15:00","salidaSugerida":"07:10:00",
 "idRutaRecomendada":18,
 "consejo":"A esta hora la RD-10 suele ir lenta. Sal a las 7:10 y toma la I-18: llegas 6 min antes.",
 "lineas":[]}''';

http.Response respuestaTrayecto() => http.Response(
  cuerpoTrayecto,
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('con cuenta trae el trayecto habitual', () async {
    late http.Request pedido;
    final historial = HistorialViajes(
      baseUrl: Uri.parse('http://api.test'),
      authService: sesion(email: 'carla@correo.com'),
      cliente: MockClient((r) async {
        pedido = r;
        return respuestaTrayecto();
      }),
    );

    final t = (await historial.miTrayecto())!;

    expect(pedido.method, 'GET');
    expect(pedido.url.toString(), 'http://api.test/api/viajes/mi-trayecto');
    expect(pedido.headers['Authorization'], 'Bearer token-carla');
    expect(t.partida.nombre, 'Casa');
    expect(t.partida.posicion.latitude, -5.194);
    expect(t.llegada.nombre, 'UTP');
    expect(t.llegada.posicion.longitude, -80.654);
    expect(t.viajes, 4);
    expect(t.horaHabitual, '07:15:00');
    expect(t.salidaSugerida, '07:10:00');
    expect(t.idRutaRecomendada, 18);
    expect(t.consejo, startsWith('A esta hora la RD-10'));
  });

  test('si todavía no lo aprendió (204) da null', () async {
    final historial = HistorialViajes(
      authService: sesion(email: 'carla@correo.com'),
      cliente: MockClient((_) async => http.Response('', 204)),
    );

    expect(await historial.miTrayecto(), isNull);
  });

  test('sin cuenta no pide nada', () async {
    var pedidos = 0;
    final historial = HistorialViajes(
      authService: sesion(),
      cliente: MockClient((_) async {
        pedidos++;
        return respuestaTrayecto();
      }),
    );

    expect(await historial.miTrayecto(), isNull);
    expect(pedidos, 0);
  });
}
