import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/viajes/historial_viajes.dart';
import 'package:piurago/data/viajes/mi_mes.dart';

AuthService sesion({String? email}) => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('token-carla', email: email);

const cuerpoMes =
    '{"mes":"2026-11","viajes":18,"minutosABordo":470,"dias":12,"lineas":3,'
    '"lineaFavorita":"RD-10","destinoFavorito":"UTP","viajesCompartidos":9,'
    '"puntos":90,"viajesMesAnterior":12}';

http.Response respuestaMes([String cuerpo = cuerpoMes]) => http.Response(
  cuerpo,
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

const mesVacio = MiMes(
  mes: '2026-11',
  viajes: 0,
  minutosABordo: 0,
  dias: 0,
  lineas: 0,
  viajesCompartidos: 0,
  puntos: 0,
  viajesMesAnterior: 0,
);

void main() {
  test('con cuenta trae el resumen del mes', () async {
    late http.Request pedido;
    final historial = HistorialViajes(
      baseUrl: Uri.parse('http://api.test'),
      authService: sesion(email: 'carla@correo.com'),
      cliente: MockClient((r) async {
        pedido = r;
        return respuestaMes();
      }),
    );

    final m = (await historial.miMes())!;

    expect(pedido.method, 'GET');
    expect(pedido.url.toString(), 'http://api.test/api/viajes/mi-mes');
    expect(pedido.headers['Authorization'], 'Bearer token-carla');
    expect(m.mes, '2026-11');
    expect(m.viajes, 18);
    expect(m.minutosABordo, 470);
    expect(m.dias, 12);
    expect(m.lineas, 3);
    expect(m.lineaFavorita, 'RD-10');
    expect(m.destinoFavorito, 'UTP');
    expect(m.viajesCompartidos, 9);
    expect(m.puntos, 90);
    expect(m.viajesMesAnterior, 12);
  });

  test('sin cuenta no pide nada y si falla da null', () async {
    var pedidos = 0;
    final anonimo = HistorialViajes(
      authService: sesion(),
      cliente: MockClient((_) async {
        pedidos++;
        return respuestaMes();
      }),
    );
    final caido = HistorialViajes(
      authService: sesion(email: 'carla@correo.com'),
      cliente: MockClient((_) async => http.Response('', 500)),
    );

    expect(await anonimo.miMes(), isNull);
    expect(pedidos, 0);
    expect(await caido.miMes(), isNull);
  });

  test('nombres de los meses y duraciones', () {
    expect(nombreDelMes('2026-01'), 'enero');
    expect(nombreDelMes('2026-11'), 'noviembre');
    expect(nombreDelMes('2026-12'), 'diciembre');
    expect(textoDuracion(45), '45 min');
    expect(textoDuracion(60), '1 h');
    expect(textoDuracion(470), '7 h 50 min');
    expect(textoDuracion(0), '0 min');
  });

  test('el texto para compartir no lleva datos personales', () {
    const m = MiMes(
      mes: '2026-11',
      viajes: 18,
      minutosABordo: 470,
      dias: 12,
      lineas: 3,
      lineaFavorita: 'RD-10',
      destinoFavorito: 'UTP',
      viajesCompartidos: 9,
      puntos: 90,
      viajesMesAnterior: 12,
    );

    expect(
      textoParaCompartir(m),
      'Mi noviembre en PiuraGo: 18 viajes y 7 h 50 min en combi. Mi línea: '
      'RD-10. Sumé 90 puntos ayudando a otros pasajeros a saber cuándo llega '
      'su bus.',
    );
    // El destino favorito no se comparte: puede decir dónde vive o estudia.
    expect(textoParaCompartir(m), isNot(contains('UTP')));
    expect(
      textoParaCompartir(
        const MiMes(
          mes: '2026-11',
          viajes: 1,
          minutosABordo: 20,
          dias: 1,
          lineas: 1,
          viajesCompartidos: 0,
          puntos: 0,
          viajesMesAnterior: 0,
        ),
      ),
      'Mi noviembre en PiuraGo: 1 viaje y 20 min en combi.',
    );
    expect(mesVacio.viajes, 0);
  });
}
