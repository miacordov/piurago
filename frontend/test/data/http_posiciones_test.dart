import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/api/http_rutas_repository.dart';
import 'package:piurago/data/models/eta.dart';

HttpRutasRepository repositorio(
  Future<http.Response> Function(http.Request) responder,
) {
  final auth = AuthService(
    cliente: MockClient((_) async => http.Response('{}', 500)),
    baseUrl: Uri.parse('http://localhost:8080'),
  )..establecerTokenManualmente('token');
  return HttpRutasRepository(
    cliente: MockClient(responder),
    baseUrl: Uri.parse('http://localhost:8080'),
    authService: auth,
  );
}

void main() {
  test('pide las posiciones de la línea con el token', () async {
    final repo = repositorio((request) async {
      expect(request.url.path, '/api/rutas/7/posiciones');
      expect(request.headers['Authorization'], 'Bearer token');
      return http.Response(
        jsonEncode({
          'idRuta': 7,
          'ventanaMinutos': 2,
          'colaboradoresActivos': 2,
          'confianza': 'ALTA',
          'posiciones': [
            {
              'latitud': -5.1945,
              'longitud': -80.6328,
              'fechaHora': '2026-11-30T08:00:15',
            },
            {
              'latitud': -5.2001,
              'longitud': -80.6301,
              'fechaHora': '2026-11-30T08:00:05',
            },
          ],
        }),
        200,
      );
    });

    final p = await repo.posiciones(7);

    expect(p!.colaboradoresActivos, 2);
    expect(p.posiciones, hasLength(2));
    expect(p.posiciones.first.latitud, -5.1945);
  });

  test('si el backend falla devuelve null', () async {
    final caido = repositorio((_) async => http.Response('error', 500));
    final sinRed = repositorio((_) async => throw http.ClientException('red'));

    expect(await caido.posiciones(7), isNull);
    expect(await sinRed.posiciones(7), isNull);
  });

  test('el ETA trae cuántos colaboradores lo informan', () {
    final eta = Eta.fromJson({
      'minutosEstimados': 3.2,
      'origen': 'REAL',
      'numeroColaboradores': 2,
      'confianza': 'ALTA',
    });
    expect(eta.numeroColaboradores, 2);
  });
}
