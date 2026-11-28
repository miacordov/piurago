import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/data/api/auth_service.dart';

void main() {
  group('AuthService', () {
    test('obtiene token anónimo si no hay sesión activa', () async {
      late http.Request pedidoCapturado;

      final cliente = MockClient((request) async {
        pedidoCapturado = request;
        return http.Response(
          jsonEncode({
            'token': 'mock-jwt-token-anonimo',
            'idUsuario': 99,
            'deviceUuid': 'device-test-123',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final auth = AuthService(
        cliente: cliente,
        baseUrl: Uri.parse('http://localhost:8080'),
        deviceUuidInicial: 'device-test-123',
      );

      final token = await auth.obtenerToken();

      expect(token, 'mock-jwt-token-anonimo');
      expect(pedidoCapturado.method, 'POST');
      expect(pedidoCapturado.url.path, '/api/usuarios/anonimo');
      expect(auth.estaAutenticado, isTrue);

      final body = jsonDecode(pedidoCapturado.body) as Map<String, dynamic>;
      expect(body['deviceUuid'], 'device-test-123');
      expect(body['tipoDispositivo'], 'WEB');
    });

    test(
      'reutiliza el token en llamadas sucesivas sin repetir la petición',
      () async {
        int llamadas = 0;

        final cliente = MockClient((request) async {
          llamadas++;
          return http.Response(
            jsonEncode({
              'token': 'mock-jwt-token-1',
              'idUsuario': 1,
              'deviceUuid': 'uuid-1',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final auth = AuthService(
          cliente: cliente,
          baseUrl: Uri.parse('http://localhost:8080'),
        );

        final token1 = await auth.obtenerToken();
        final token2 = await auth.obtenerToken();

        expect(token1, 'mock-jwt-token-1');
        expect(token2, 'mock-jwt-token-1');
        expect(llamadas, 1);
      },
    );

    test('iniciar sesión registrada actualiza el token y el email', () async {
      late http.Request pedidoLogin;

      final cliente = MockClient((request) async {
        pedidoLogin = request;
        return http.Response(
          jsonEncode({
            'token': 'jwt-usuario-registrado',
            'email': 'estudiante@utp.edu.pe',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final auth = AuthService(
        cliente: cliente,
        baseUrl: Uri.parse('http://localhost:8080'),
      );

      final exito = await auth.login('estudiante@utp.edu.pe', 'clave123');

      expect(exito, isTrue);
      expect(pedidoLogin.method, 'POST');
      expect(pedidoLogin.url.path, '/api/auth/login');
      expect(auth.emailActual, 'estudiante@utp.edu.pe');
      expect(await auth.obtenerToken(), 'jwt-usuario-registrado');
    });

    test('cerrar sesión limpia el token y el email', () async {
      final auth = AuthService(
        cliente: MockClient((_) async => http.Response('{}', 200)),
        baseUrl: Uri.parse('http://localhost:8080'),
      );
      auth.establecerTokenManualmente('token-manual', email: 'test@utp.edu.pe');

      expect(auth.estaAutenticado, isTrue);
      expect(auth.emailActual, 'test@utp.edu.pe');

      auth.logout();

      expect(auth.estaAutenticado, isFalse);
      expect(auth.emailActual, isNull);
    });

    test('pedidos simultáneos comparten una sola petición del token', () async {
      var llamadas = 0;
      final auth = AuthService(
        cliente: MockClient((_) async {
          llamadas++;
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return http.Response(jsonEncode({'token': 'jwt-1'}), 200);
        }),
        baseUrl: Uri.parse('http://localhost:8080'),
      );

      final tokens = await Future.wait([
        for (var i = 0; i < 5; i++) auth.obtenerToken(),
      ]);

      expect(tokens, everyElement('jwt-1'));
      expect(llamadas, 1);
    });

    test('si el servidor no responde, espera antes de volver a pedir el '
        'token', () async {
      var llamadas = 0;
      var caido = true;
      var ahora = DateTime(2026, 11, 28, 12);
      final auth = AuthService(
        cliente: MockClient((_) async {
          llamadas++;
          if (caido) throw http.ClientException('Connection refused');
          return http.Response(jsonEncode({'token': 'jwt-1'}), 200);
        }),
        baseUrl: Uri.parse('http://localhost:8080'),
        reloj: () => ahora,
      );

      expect(await auth.obtenerToken(), isNull);
      expect(await auth.obtenerToken(), isNull);
      expect(llamadas, 1);

      caido = false;
      ahora = ahora.add(AuthService.esperaTrasFallo);
      expect(await auth.obtenerToken(), 'jwt-1');
      expect(llamadas, 2);
    });

    test('un error del servidor también espera antes de reintentar', () async {
      var llamadas = 0;
      final auth = AuthService(
        cliente: MockClient((_) async {
          llamadas++;
          return http.Response('', 503);
        }),
        baseUrl: Uri.parse('http://localhost:8080'),
        reloj: () => DateTime(2026, 11, 28, 12),
      );

      await auth.obtenerToken();
      await auth.obtenerToken();

      expect(llamadas, 1);
    });

    test('cerrar sesión reinicia la espera: tras un fallo, vuelve a pedir el '
        'token anónimo enseguida', () async {
      var llamadas = 0;
      var caido = true;
      final ahora = DateTime(2026, 11, 28, 12);
      final auth = AuthService(
        cliente: MockClient((_) async {
          llamadas++;
          if (caido) throw http.ClientException('Connection refused');
          return http.Response(jsonEncode({'token': 'jwt-nuevo'}), 200);
        }),
        baseUrl: Uri.parse('http://localhost:8080'),
        reloj: () => ahora, // el reloj NO avanza
      );

      // El token anónimo falla y queda la espera de 30 s.
      expect(await auth.obtenerToken(), isNull);
      expect(llamadas, 1);

      // Al cerrar sesión, la espera debe reiniciarse.
      await auth.cerrarSesion();

      // El servidor vuelve; sin avanzar el reloj, pide el token enseguida.
      caido = false;
      expect(await auth.obtenerToken(), 'jwt-nuevo');
      expect(llamadas, 2);
    });

    test('iniciar sesión funciona aunque el token anónimo haya fallado '
        'hace poco', () async {
      var caido = true;
      final auth = AuthService(
        cliente: MockClient((request) async {
          if (caido) throw http.ClientException('Connection refused');
          return http.Response(jsonEncode({'token': 'jwt-ana'}), 200);
        }),
        baseUrl: Uri.parse('http://localhost:8080'),
        reloj: () => DateTime(2026, 11, 28, 12),
      );
      expect(await auth.obtenerToken(), isNull);

      caido = false;
      expect(await auth.login('ana@correo.com', 'clave123'), isTrue);
      expect(await auth.obtenerToken(), 'jwt-ana');
    });
  });
}
