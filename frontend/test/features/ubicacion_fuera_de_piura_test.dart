import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/ubicacion/servicio_ubicacion.dart';
import 'package:piurago/data/ubicacion/zona_piura.dart';
import 'package:piurago/features/map/ubicacion_usuario.dart';

import 'ubicacion_mapa_test.dart' show abrirMapa, fijarPantalla, marcador;

const _plaza = PosicionUsuario(LatLng(-5.1950, -80.6300), 25);
const _castilla = PosicionUsuario(LatLng(-5.2000, -80.6150), 25);
const _chiclayo = PosicionUsuario(LatLng(-6.7714, -79.8409), 3000);
const _lima = PosicionUsuario(LatLng(-12.0464, -77.0428), 5000);

Future<(FakeServicioUbicacion, UbicacionUsuario)> conPermiso({
  bool esWeb = false,
}) async {
  final fake = FakeServicioUbicacion(
    estadoInicial: EstadoPermisoUbicacion.concedido,
    esWeb: esWeb,
  );
  final ubicacion = UbicacionUsuario(fake, sesion: SesionUbicacion());
  addTearDown(ubicacion.dispose);
  await ubicacion.iniciar();
  await Future<void>.delayed(Duration.zero);
  return (fake, ubicacion);
}

Future<void> llega(FakeServicioUbicacion fake, PosicionUsuario p) async {
  fake.emitir(p);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  test('la zona de Piura incluye Piura y Castilla, no otras ciudades', () {
    expect(estaEnPiura(_plaza.punto), isTrue);
    expect(estaEnPiura(_castilla.punto), isTrue);
    expect(estaEnPiura(_chiclayo.punto), isFalse);
    expect(estaEnPiura(_lima.punto), isFalse);
  });

  test('una ubicación fuera de Piura no se usa y se explica', () async {
    final (fake, ubicacion) = await conPermiso();

    await llega(fake, _chiclayo);

    expect(ubicacion.posicion, isNull);
    expect(ubicacion.tomarCentro(), isNull);
    expect(ubicacion.fueraDePiura, isTrue);
    expect(ubicacion.mostrarAviso, isTrue);
    expect(
      ubicacion.mensajeAviso,
      'Tu ubicación aparece fuera de Piura. PiuraGo funciona en Piura y '
      'Castilla.',
    );
  });

  test('en la computadora explica que el navegador la estima por la red', () async {
    final (fake, ubicacion) = await conPermiso(esWeb: true);

    await llega(fake, _lima);

    expect(
      ubicacion.mensajeAviso,
      'Tu ubicación aparece fuera de Piura. En una computadora el navegador '
      'la calcula por la red y puede equivocarse; en el celular se usa el GPS.',
    );
  });

  test(
    'cuando llega una ubicación en Piura se usa y se quita el aviso',
    () async {
      final (fake, ubicacion) = await conPermiso();
      await llega(fake, _chiclayo);

      await llega(fake, _plaza);

      expect(ubicacion.posicion, _plaza);
      expect(ubicacion.tomarCentro(), _plaza.punto);
      expect(ubicacion.fueraDePiura, isFalse);
      expect(ubicacion.mostrarAviso, isFalse);
    },
  );

  test('una ubicación en Piura sigue igual que antes', () async {
    final (fake, ubicacion) = await conPermiso();

    await llega(fake, _plaza);

    expect(ubicacion.posicion, _plaza);
    expect(ubicacion.mostrarAviso, isFalse);
  });

  testWidgets('en el mapa no aparece el marcador y sale el aviso', (
    tester,
  ) async {
    fijarPantalla(tester, const Size(360, 800));
    final fake = FakeServicioUbicacion(
      estadoInicial: EstadoPermisoUbicacion.concedido,
    );
    await abrirMapa(tester, fake);

    fake.emitir(_chiclayo);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(marcador, findsNothing);
    expect(
      find.text(
        'Tu ubicación aparece fuera de Piura. PiuraGo funciona en Piura y '
        'Castilla.',
      ),
      findsOneWidget,
    );
  });
}
