import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/models/lugar.dart';
import 'package:piurago/data/viajes/historial_viajes.dart';

AuthService sesion({String? email}) => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('token-carla', email: email);

const tramo = TramoTerminado(
  idRuta: 10,
  idParaderoSubida: 101,
  idParaderoBajada: 102,
  partida: Lugar('Casa', LatLng(-5.19449, -80.63282)),
  llegada: Lugar('UTP', LatLng(-5.178912, -80.654321)),
  minutos: 25,
);

void main() {
  test('con cuenta registra el tramo con su partida y llegada', () async {
    late http.Request pedido;
    final historial = HistorialViajes(
      baseUrl: Uri.parse('http://api.test'),
      authService: sesion(email: 'carla@correo.com'),
      cliente: MockClient((r) async {
        pedido = r;
        return http.Response(
          '{"idViaje":3,"compartioGps":true}',
          201,
        );
      }),
    );

    expect(await historial.registrar(tramo), isTrue);
    expect(pedido.method, 'POST');
    expect(pedido.url.toString(), 'http://api.test/api/viajes');
    expect(pedido.headers['Authorization'], 'Bearer token-carla');
    expect(jsonDecode(pedido.body), {
      'idRuta': 10,
      'idParaderoSubida': 101,
      'idParaderoBajada': 102,
      'partidaNombre': 'Casa',
      'partidaLatitud': -5.19449,
      'partidaLongitud': -80.63282,
      'llegadaNombre': 'UTP',
      'llegadaLatitud': -5.178912,
      'llegadaLongitud': -80.654321,
      'minutos': 25,
    });
  });

  test('sin cuenta no envía nada', () async {
    var pedidos = 0;
    final historial = HistorialViajes(
      authService: sesion(),
      cliente: MockClient((_) async {
        pedidos++;
        return http.Response('', 201);
      }),
    );

    expect(await historial.registrar(tramo), isFalse);
    expect(pedidos, 0);
  });

  test('sin partida ni llegada solo manda la línea y los minutos', () async {
    late http.Request pedido;
    final historial = HistorialViajes(
      authService: sesion(email: 'carla@correo.com'),
      cliente: MockClient((r) async {
        pedido = r;
        return http.Response('{}', 201);
      }),
    );

    await historial.registrar(const TramoTerminado(idRuta: 10, minutos: 3));

    expect(jsonDecode(pedido.body), {'idRuta': 10, 'minutos': 3});
  });

  test('si falla la red no rompe nada: da false', () async {
    final historial = HistorialViajes(
      authService: sesion(email: 'carla@correo.com'),
      cliente: MockClient((_) async => throw http.ClientException('sin red')),
    );

    expect(await historial.registrar(tramo), isFalse);
    expect(await historial.borrar(), isNull);
  });

  test('borrar mi historial dice cuántos viajes borró', () async {
    late http.Request pedido;
    final historial = HistorialViajes(
      baseUrl: Uri.parse('http://api.test'),
      authService: sesion(email: 'carla@correo.com'),
      cliente: MockClient((r) async {
        pedido = r;
        return http.Response('{"borrados":12}', 200);
      }),
    );

    expect(await historial.borrar(), 12);
    expect(pedido.method, 'DELETE');
    expect(pedido.url.toString(), 'http://api.test/api/viajes');
  });
}
