import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/ubicacion/colaboracion_gps.dart';
import 'package:piurago/data/ubicacion/servicio_ubicacion.dart';

const _plaza = LatLng(-5.1945, -80.6328);
const _grau = LatLng(-5.1960, -80.6290);

PosicionUsuario _pos(LatLng punto) => PosicionUsuario(punto, 8);

void main() {
  group('ColaboracionGps', () {
    test('sin permiso no escucha el GPS ni envía nada', () {
      fakeAsync((async) {
        final gps = FakeServicioUbicacion(
          respuestaSolicitud: EstadoPermisoUbicacion.denegado,
        );
        final enviados = <LatLng>[];
        final colaboracion = ColaboracionGps(
          servicio: gps,
          enviar: (p) async {
            enviados.add(p);
            return true;
          },
        );

        EstadoPermisoUbicacion? estado;
        colaboracion.iniciar().then((e) => estado = e);
        async.flushMicrotasks();
        gps.emitir(_pos(_plaza));
        async.elapse(const Duration(minutes: 1));

        expect(estado, EstadoPermisoUbicacion.denegado);
        expect(colaboracion.compartiendo, isFalse);
        expect(enviados, isEmpty);
        expect(gps.ultimoDistanceFilter, isNull, reason: 'no debe abrir el GPS');
      });
    });

    test('con permiso envía la primera posición real y luego cada 8 s', () {
      fakeAsync((async) {
        final gps = FakeServicioUbicacion(
          estadoInicial: EstadoPermisoUbicacion.concedido,
        );
        final enviados = <LatLng>[];
        final colaboracion = ColaboracionGps(
          servicio: gps,
          enviar: (p) async {
            enviados.add(p);
            return true;
          },
        );

        colaboracion.iniciar();
        async.flushMicrotasks();
        expect(colaboracion.compartiendo, isTrue);
        expect(enviados, isEmpty, reason: 'sin posición todavía no hay nada que enviar');

        gps.emitir(_pos(_plaza));
        async.flushMicrotasks();
        expect(enviados, [_plaza]);

        gps.emitir(_pos(_grau));
        async.elapse(const Duration(seconds: 8));
        expect(enviados, [_plaza, _grau]);

        // Detenido en un semáforo: el GPS no da una posición nueva, pero la
        // última sigue siendo reciente y se vuelve a reportar.
        async.elapse(const Duration(seconds: 8));
        expect(enviados, [_plaza, _grau, _grau]);
        expect(colaboracion.enviados, 3);
      });
    });

    test('solo envía coordenadas que entregó el GPS', () {
      fakeAsync((async) {
        final gps = FakeServicioUbicacion(
          estadoInicial: EstadoPermisoUbicacion.concedido,
        );
        final enviados = <LatLng>[];
        final colaboracion = ColaboracionGps(
          servicio: gps,
          enviar: (p) async {
            enviados.add(p);
            return true;
          },
        );

        colaboracion.iniciar();
        async.flushMicrotasks();
        gps.emitir(_pos(_plaza));
        gps.emitir(_pos(_grau));
        async.elapse(const Duration(seconds: 40));

        expect(enviados.toSet(), {_plaza, _grau});
      });
    });

    test('sin posiciones nuevas durante 60 s deja de enviar y avisa sin señal', () {
      fakeAsync((async) {
        final gps = FakeServicioUbicacion(
          estadoInicial: EstadoPermisoUbicacion.concedido,
        );
        var enviados = 0;
        final colaboracion = ColaboracionGps(
          servicio: gps,
          enviar: (_) async {
            enviados++;
            return true;
          },
        );

        colaboracion.iniciar();
        async.flushMicrotasks();
        gps.emitir(_pos(_plaza));
        async.elapse(const Duration(seconds: 70));
        final enviadosAntes = enviados;
        expect(colaboracion.sinSenal, isTrue);

        async.elapse(const Duration(minutes: 2));
        expect(enviados, enviadosAntes, reason: 'no reporta una posición vieja');

        gps.emitir(_pos(_grau));
        async.flushMicrotasks();
        expect(colaboracion.sinSenal, isFalse);
        expect(enviados, enviadosAntes + 1);
      });
    });

    test('detener corta el GPS y los envíos', () {
      fakeAsync((async) {
        final gps = FakeServicioUbicacion(
          estadoInicial: EstadoPermisoUbicacion.concedido,
        );
        var enviados = 0;
        final colaboracion = ColaboracionGps(
          servicio: gps,
          enviar: (_) async {
            enviados++;
            return true;
          },
        );

        colaboracion.iniciar();
        async.flushMicrotasks();
        gps.emitir(_pos(_plaza));
        async.flushMicrotasks();
        colaboracion.detener();
        final enviadosAlDetener = enviados;

        gps.emitir(_pos(_grau));
        async.elapse(const Duration(minutes: 1));

        expect(colaboracion.compartiendo, isFalse);
        expect(enviados, enviadosAlDetener);
      });
    });

    test('cuenta los envíos fallidos sin detenerse', () {
      fakeAsync((async) {
        final gps = FakeServicioUbicacion(
          estadoInicial: EstadoPermisoUbicacion.concedido,
        );
        final colaboracion = ColaboracionGps(
          servicio: gps,
          enviar: (_) async => false,
        );

        colaboracion.iniciar();
        async.flushMicrotasks();
        gps.emitir(_pos(_plaza));
        async.elapse(const Duration(seconds: 16));

        expect(colaboracion.fallidos, 3);
        expect(colaboracion.enviados, 0);
        expect(colaboracion.compartiendo, isTrue);
      });
    });

    test('sin enviador (modo demostración) sigue la posición pero no envía', () {
      fakeAsync((async) {
        final gps = FakeServicioUbicacion(
          estadoInicial: EstadoPermisoUbicacion.concedido,
        );
        final colaboracion = ColaboracionGps(servicio: gps);

        colaboracion.iniciar();
        async.flushMicrotasks();
        gps.emitir(_pos(_plaza));
        async.elapse(const Duration(seconds: 16));

        expect(colaboracion.ultimaPosicion, _plaza);
        expect(colaboracion.enviados, 0);
        expect(colaboracion.puedeEnviar, isFalse);
      });
    });
  });
}
