import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/data/api/auth_service.dart';

/// El deviceUuid es la credencial del pasajero anónimo: con él, el backend
/// entrega el token de ese usuario. Debe ser imposible de adivinar.
void main() {
  test('tiene 128 bits aleatorios en hexadecimal', () {
    final uuid = AuthService.nuevoDeviceUuid();
    expect(uuid, matches(RegExp(r'^piurago-dev-[0-9a-f]{32}$')));
    expect(
      uuid.length,
      lessThanOrEqualTo(64),
      reason: 'el backend acepta hasta 64',
    );
  });

  test('no depende de la hora: mil seguidos son todos distintos', () {
    final generados = {
      for (var i = 0; i < 1000; i++) AuthService.nuevoDeviceUuid(),
    };
    expect(generados, hasLength(1000));
  });
}
