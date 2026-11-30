import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/lugares/mis_lugares.dart';

const casaPos = LatLng(-5.1945, -80.6328);
const otraPos = LatLng(-5.18, -80.62);

AuthService anonimo() => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('token-anonimo');

/// Una cuenta de mentira: guarda en memoria con las reglas del backend.
class CuentaFalsa implements AlmacenMisLugares {
  final lugares = <LugarGuardado>[];
  var _siguiente = 1;

  @override
  Future<List<LugarGuardado>> listar() async => List.of(lugares);

  @override
  Future<LugarGuardado?> guardar(LugarGuardado lugar) async {
    lugares.removeWhere(
      (l) =>
          l.nombre.toLowerCase() == lugar.nombre.toLowerCase() ||
          (lugar.tipo.esUnico && l.tipo == lugar.tipo),
    );
    final guardado = LugarGuardado(
      id: _siguiente++,
      nombre: lugar.nombre,
      tipo: lugar.tipo,
      posicion: lugar.posicion,
    );
    lugares.add(guardado);
    return guardado;
  }

  @override
  Future<bool> borrar(LugarGuardado lugar) async {
    lugares.removeWhere((l) => l.id == lugar.id);
    return true;
  }
}

List<String> nombres(MisLugares m) => [for (final l in m.lugares) l.nombre];

void main() {
  group('anónimo', () {
    test('guarda en el dispositivo y los recupera al volver a abrir', () async {
      final almacen = AlmacenSesionMemoria();
      final cuenta = CuentaFalsa();
      final mis = MisLugares(
        local: MisLugaresLocales(almacen),
        cuenta: cuenta,
        authService: anonimo(),
      );
      await mis.cargar();

      expect(
        await mis.guardar('Casa', TipoLugarGuardado.casa, casaPos),
        ResultadoGuardado.enDispositivo,
      );
      expect(nombres(mis), ['Casa']);
      expect(mis.enCuenta, isFalse);
      expect(cuenta.lugares, isEmpty);

      final otraVez = MisLugares(local: MisLugaresLocales(almacen));
      await otraVez.cargar();
      expect(nombres(otraVez), ['Casa']);
      expect(otraVez.lugares.single.posicion, casaPos);
      expect(otraVez.lugares.single.tipo, TipoLugarGuardado.casa);
    });

    test('sigue las mismas reglas que la cuenta', () async {
      final mis = MisLugares(local: MisLugaresLocales(AlmacenSesionMemoria()));
      await mis.cargar();

      await mis.guardar('Gimnasio', TipoLugarGuardado.otro, casaPos);
      await mis.guardar('Mi trabajo', TipoLugarGuardado.trabajo, casaPos);
      await mis.guardar('Casa', TipoLugarGuardado.casa, casaPos);
      // Otra casa reemplaza; el mismo nombre (sin mayúsculas) también.
      await mis.guardar('Casa nueva', TipoLugarGuardado.casa, otraPos);
      await mis.guardar('gimnasio', TipoLugarGuardado.otro, otraPos);

      // Casa, Estudio y Trabajo primero.
      expect(nombres(mis), ['Casa nueva', 'Mi trabajo', 'gimnasio']);
      expect(mis.lugares.first.posicion, otraPos);
    });

    test('no pasa de 20 lugares, pero reemplazar sí se puede', () async {
      final mis = MisLugares(local: MisLugaresLocales(AlmacenSesionMemoria()));
      await mis.cargar();
      for (var i = 0; i < maxLugaresGuardados; i++) {
        await mis.guardar('Lugar $i', TipoLugarGuardado.otro, casaPos);
      }

      expect(
        await mis.guardar('Uno más', TipoLugarGuardado.otro, casaPos),
        ResultadoGuardado.limite,
      );
      expect(
        await mis.guardar('Lugar 3', TipoLugarGuardado.otro, otraPos),
        ResultadoGuardado.enDispositivo,
      );
      expect(mis.lugares, hasLength(maxLugaresGuardados));
    });

    test('borra un lugar del dispositivo', () async {
      final almacen = AlmacenSesionMemoria();
      final mis = MisLugares(local: MisLugaresLocales(almacen));
      await mis.cargar();
      await mis.guardar('Casa', TipoLugarGuardado.casa, casaPos);

      await mis.borrar(mis.lugares.single);

      expect(mis.lugares, isEmpty);
      final otraVez = MisLugares(local: MisLugaresLocales(almacen));
      await otraVez.cargar();
      expect(otraVez.lugares, isEmpty);
    });
  });

  group('registrado', () {
    test('guarda en la cuenta, no en el dispositivo', () async {
      final almacen = AlmacenSesionMemoria();
      final cuenta = CuentaFalsa();
      final auth = anonimo()
        ..establecerTokenManualmente('t', email: 'carla@correo.com');
      final mis = MisLugares(
        local: MisLugaresLocales(almacen),
        cuenta: cuenta,
        authService: auth,
      );
      await mis.cargar();

      expect(
        await mis.guardar('UTP', TipoLugarGuardado.estudio, casaPos),
        ResultadoGuardado.enCuenta,
      );
      expect(mis.enCuenta, isTrue);
      expect(cuenta.lugares.single.nombre, 'UTP');
      expect(await MisLugaresLocales(almacen).listar(), isEmpty);
    });

    test('al iniciar sesión sube los del dispositivo a la cuenta', () async {
      final almacen = AlmacenSesionMemoria();
      final cuenta = CuentaFalsa();
      final auth = anonimo();
      final mis = MisLugares(
        local: MisLugaresLocales(almacen),
        cuenta: cuenta,
        authService: auth,
      );
      await mis.cargar();
      await mis.guardar('Gimnasio', TipoLugarGuardado.otro, otraPos);
      await mis.guardar('Casa', TipoLugarGuardado.casa, casaPos);
      var avisos = 0;
      mis.addListener(() => avisos++);

      auth.establecerTokenManualmente('t', email: 'carla@correo.com');
      await pumpEventQueue();

      expect(mis.enCuenta, isTrue);
      expect(
        [for (final l in cuenta.lugares) l.nombre],
        unorderedEquals(['Gimnasio', 'Casa']),
      );
      expect(nombres(mis), ['Casa', 'Gimnasio']);
      expect(await MisLugaresLocales(almacen).listar(), isEmpty);
      expect(avisos, greaterThan(0));
    });

    test('al cerrar sesión deja de mostrar los de la cuenta', () async {
      final cuenta = CuentaFalsa();
      final auth = anonimo()
        ..establecerTokenManualmente('t', email: 'carla@correo.com');
      final mis = MisLugares(
        local: MisLugaresLocales(AlmacenSesionMemoria()),
        cuenta: cuenta,
        authService: auth,
      );
      await mis.cargar();
      await mis.guardar('Casa', TipoLugarGuardado.casa, casaPos);

      await auth.cerrarSesion();
      await pumpEventQueue();

      expect(mis.enCuenta, isFalse);
      expect(mis.lugares, isEmpty);
      expect(cuenta.lugares, hasLength(1));
    });
  });

  group('MisLugaresEnCuenta', () {
    AuthService registrado() => anonimo()
      ..establecerTokenManualmente('token-carla', email: 'carla@correo.com');

    test('lista los lugares de la cuenta con el token', () async {
      late http.Request pedido;
      final cuenta = MisLugaresEnCuenta(
        baseUrl: Uri.parse('http://api.test'),
        authService: registrado(),
        cliente: MockClient((r) async {
          pedido = r;
          return http.Response(
            jsonEncode([
              {
                'idLugarGuardado': 5,
                'nombre': 'Casa',
                'tipo': 'CASA',
                'latitud': -5.1945,
                'longitud': -80.6328,
              },
            ]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final lugares = await cuenta.listar();

      expect(pedido.method, 'GET');
      expect(pedido.url.toString(), 'http://api.test/api/lugares-guardados');
      expect(pedido.headers['Authorization'], 'Bearer token-carla');
      expect(lugares.single.id, 5);
      expect(lugares.single.tipo, TipoLugarGuardado.casa);
      expect(lugares.single.posicion, casaPos);
    });

    test('guarda con POST y borra con DELETE', () async {
      final pedidos = <http.Request>[];
      final cuenta = MisLugaresEnCuenta(
        baseUrl: Uri.parse('http://api.test'),
        authService: registrado(),
        cliente: MockClient((r) async {
          pedidos.add(r);
          if (r.method == 'DELETE') return http.Response('', 204);
          return http.Response(
            jsonEncode({
              'idLugarGuardado': 9,
              'nombre': 'UTP',
              'tipo': 'ESTUDIO',
              'latitud': -5.18,
              'longitud': -80.62,
            }),
            201,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final guardado = await cuenta.guardar(
        const LugarGuardado(
          nombre: 'UTP',
          tipo: TipoLugarGuardado.estudio,
          posicion: otraPos,
        ),
      );
      final borrado = await cuenta.borrar(guardado!);

      expect(pedidos.first.method, 'POST');
      expect(jsonDecode(pedidos.first.body), {
        'nombre': 'UTP',
        'tipo': 'ESTUDIO',
        'latitud': -5.18,
        'longitud': -80.62,
      });
      expect(guardado.id, 9);
      expect(pedidos.last.method, 'DELETE');
      expect(
        pedidos.last.url.toString(),
        'http://api.test/api/lugares-guardados/9',
      );
      expect(borrado, isTrue);
    });

    test('el límite del backend se reconoce; sin conexión, null', () async {
      final llena = MisLugaresEnCuenta(
        authService: registrado(),
        cliente: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error':
                  'Puedes guardar hasta 20 lugares. Borra uno para agregar otro.',
            }),
            400,
          ),
        ),
      );
      const lugar = LugarGuardado(
        nombre: 'X',
        tipo: TipoLugarGuardado.otro,
        posicion: casaPos,
      );
      await expectLater(
        llena.guardar(lugar),
        throwsA(isA<LimiteLugaresException>()),
      );

      final sinRed = MisLugaresEnCuenta(
        authService: registrado(),
        cliente: MockClient((_) async => throw http.ClientException('sin red')),
      );
      expect(await sinRed.guardar(lugar), isNull);
      expect(await sinRed.listar(), isEmpty);
    });
  });
}
