import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/viajes/comparto_mi_viaje.dart';
import 'package:piurago/features/viaje/planificador_viaje.dart';

import '../viaje/planificador_compartir_test.dart' show aBordo;
import '../viaje/repositorio_prueba.dart';

AuthService sesion({String? email}) => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('token-carla', email: email);

const token = 'Ab3_-Ab3_-Ab3_-Ab3_-Ab3_-Ab3_-Ab3_-Ab3_-Ab3';

/// Backend falso: responde a crear, posición y terminar.
class BackendFalso {
  final pedidos = <http.Request>[];
  int estadoPosicion = 204;
  bool fallarAlCrear = false;

  late final cliente = MockClient((r) async {
    pedidos.add(r);
    if (r.method == 'POST') {
      if (fallarAlCrear) return http.Response('{"error":"x"}', 500);
      return http.Response(
        jsonEncode({
          'token': token,
          'ruta': '/v/$token',
          'venceEn': '2026-12-01T10:30:00',
        }),
        201,
      );
    }
    if (r.method == 'PUT') return http.Response('', estadoPosicion);
    return http.Response('', 204);
  });

  Iterable<http.Request> de(String metodo) =>
      pedidos.where((r) => r.method == metodo);
}

void main() {
  late BackendFalso backend;
  late DateTime ahora;

  setUp(() {
    backend = BackendFalso();
    ahora = DateTime(2026, 12, 1, 7, 30);
  });

  ComparteMiViaje comparte({String? email = 'carla@correo.com'}) =>
      ComparteMiViaje(
        cliente: backend.cliente,
        baseUrl: Uri.parse('https://api.test'),
        authService: sesion(email: email),
        reloj: () => ahora,
      );

  test('crea el enlace con el destino y la línea en curso', () async {
    final p = await aBordo(RepositorioConGps(), reloj: () => ahora);
    final c = comparte();
    addTearDown(c.dispose);

    final enlace = await c.empezar(p);

    expect(enlace, 'https://api.test/v/$token');
    expect(c.enlace, enlace);
    expect(c.estado, EstadoComparto.activo);
    final pedido = backend.de('POST').single;
    expect(pedido.url.toString(), 'https://api.test/api/viajes-compartidos');
    expect(pedido.headers['Authorization'], 'Bearer token-carla');
    expect(jsonDecode(pedido.body), {
      'destinoNombre': 'Hospital Sur',
      'idRuta': p.elegida!.ruta.idRuta,
    });
  });

  test('sin cuenta no crea nada', () async {
    final p = await aBordo(RepositorioConGps());
    final c = comparte(email: null);
    addTearDown(c.dispose);

    expect(await c.empezar(p), isNull);
    expect(backend.pedidos, isEmpty);
    expect(c.estado, EstadoComparto.inactivo);
  });

  test('manda la posición con la etapa, como máximo cada 20 s', () async {
    final p = await aBordo(RepositorioConGps(), reloj: () => ahora);
    final c = comparte();
    addTearDown(c.dispose);
    await c.empezar(p);

    c.alMoverse(const LatLng(-5.19449, -80.63282));
    c.alMoverse(const LatLng(-5.19500, -80.63300)); // muy pronto: no se manda
    ahora = ahora.add(const Duration(seconds: 21));
    c.alMoverse(const LatLng(-5.19600, -80.63400));
    await Future<void>.delayed(Duration.zero);

    final puts = backend.de('PUT').toList();
    expect(puts, hasLength(2));
    expect(puts.first.url.path, '/api/viajes-compartidos/$token/posicion');
    final cuerpo = jsonDecode(puts.first.body) as Map<String, dynamic>;
    expect(cuerpo['latitud'], -5.19449);
    expect(cuerpo['longitud'], -80.63282);
    expect(cuerpo['etapa'], 'A_BORDO');
    expect(cuerpo['paraderosRestantes'], p.paraderosRestantes);
    expect(jsonDecode(puts.last.body)['latitud'], -5.196);
  });

  test('sin enlace activo no manda posiciones', () async {
    final c = comparte();
    addTearDown(c.dispose);

    c.alMoverse(const LatLng(-5.19, -80.63));
    await Future<void>.delayed(Duration.zero);

    expect(backend.pedidos, isEmpty);
  });

  test('si el enlace venció (404) se apaga', () async {
    final p = await aBordo(RepositorioConGps(), reloj: () => ahora);
    final c = comparte();
    addTearDown(c.dispose);
    await c.empezar(p);
    backend.estadoPosicion = 404;

    c.alMoverse(const LatLng(-5.19, -80.63));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(c.estado, EstadoComparto.inactivo);
    expect(c.enlace, isNull);
  });

  test('"Dejar de compartir" termina el enlace', () async {
    final p = await aBordo(RepositorioConGps(), reloj: () => ahora);
    final c = comparte();
    addTearDown(c.dispose);
    await c.empezar(p);

    await c.terminar();

    expect(
      backend.de('DELETE').single.url.path,
      '/api/viajes-compartidos/$token',
    );
    expect(c.estado, EstadoComparto.inactivo);
    c.alMoverse(const LatLng(-5.19, -80.63));
    await Future<void>.delayed(Duration.zero);
    expect(backend.de('PUT'), isEmpty);
  });

  test('al llegar o salir de la guía deja de compartir solo', () async {
    final p = await aBordo(RepositorioConGps(), reloj: () => ahora);
    final c = comparte();
    addTearDown(c.dispose);
    await c.empezar(p);

    p.salirDelViaje();
    await Future<void>.delayed(Duration.zero);

    expect(backend.de('DELETE'), hasLength(1));
    expect(c.estado, EstadoComparto.inactivo);
  });

  test('si falla la red al crear no se activa', () async {
    final p = await aBordo(RepositorioConGps());
    final c = ComparteMiViaje(
      cliente: MockClient((_) async => throw http.ClientException('sin red')),
      authService: sesion(email: 'carla@correo.com'),
    );
    addTearDown(c.dispose);

    expect(await c.empezar(p), isNull);
    expect(c.estado, EstadoComparto.inactivo);
  });

  test('las etapas de la guía se traducen para la página', () {
    expect(etapaCompartida(PasoViaje.caminarAlParadero), 'CAMINANDO');
    expect(etapaCompartida(PasoViaje.esperarBus), 'ESPERANDO');
    expect(etapaCompartida(PasoViaje.aBordo), 'A_BORDO');
    expect(etapaCompartida(PasoViaje.caminarAlTransbordo), 'CAMINANDO');
    expect(etapaCompartida(PasoViaje.caminarAlDestino), 'CAMINANDO');
  });
}
