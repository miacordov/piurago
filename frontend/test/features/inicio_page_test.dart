import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piurago/app.dart';
import 'package:piurago/features/shell/app_shell.dart';
import 'package:piurago/core/theme/app_colors.dart';
import 'package:piurago/core/theme/app_styles.dart';
import 'package:piurago/data/api/almacen_sesion.dart';
import 'package:piurago/data/api/auth_service.dart';
import 'package:piurago/data/viajes/historial_viajes.dart';

import '../data/aporte_test.dart' show cuerpo;
import '../data/mi_mes_test.dart' show cuerpoMes;
import '../data/mi_trayecto_test.dart' show cuerpoTrayecto;
import '../viaje/repositorio_prueba.dart';

const celular = Size(360, 800);
const escritorio = Size(1366, 768);

AuthService sesion({String? email, String? nombre}) => AuthService(
  cliente: MockClient((_) async => http.Response('{}', 500)),
  almacen: AlmacenSesionMemoria(),
)..establecerTokenManualmente('token', email: email, nombre: nombre);

http.Response _json(String cuerpo) => http.Response(
  cuerpo,
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Future<void> abrir(
  WidgetTester tester, {
  AuthService? auth,
  Size tamano = celular,
  DateTime? hora,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    PiuraGoApp(
      authService: auth,
      rutasRepository: RepositorioPrueba(),
      buscadorLugares: BuscadorFalso(),
      mostrarMapaBase: false,
      reloj: () => hora ?? DateTime(2026, 11, 30, 8),
      historialViajes: auth == null
          ? null
          : HistorialViajes(
              authService: auth,
              cliente: MockClient((r) async {
                final ruta = r.url.path;
                if (ruta.endsWith('/mi-mes')) return _json(cuerpoMes);
                if (ruta.endsWith('/aporte')) return _json(cuerpo);
                if (ruta.endsWith('/mi-trayecto')) {
                  return _json(cuerpoTrayecto);
                }
                return http.Response('', 204);
              }),
            ),
    ),
  );
  await tester.pumpAndSettle();
  await continuarSinCuenta(tester);
}

void main() {
  testWidgets('la app abre en Inicio, no en el mapa', (tester) async {
    await abrir(tester);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('inicio')), findsOneWidget);
    expect(find.text('Buenos días'), findsOneWidget);
    expect(find.text('¿A DÓNDE VAS?'), findsOneWidget);
    expect(find.text('¿A dónde vas?'), findsNothing);
  });

  testWidgets('el saludo cambia con la hora', (tester) async {
    await abrir(tester, hora: DateTime(2026, 11, 30, 20));

    expect(find.text('Buenas noches'), findsOneWidget);
  });

  testWidgets('el buscador de Inicio abre Planificar viaje', (tester) async {
    await abrir(tester);

    await tester.tap(find.byKey(const ValueKey('buscar-destino')));
    await tester.pumpAndSettle();

    expect(find.text('¿A dónde vas?'), findsOneWidget);
  });

  testWidgets('la barra inferior lleva a cada sección y a la cuenta', (
    tester,
  ) async {
    await abrir(tester);

    for (final nombre in ['Inicio', 'Líneas', 'Mapa', 'Congestión', 'Cuenta']) {
      expect(find.byKey(ValueKey('seccion-$nombre')), findsOneWidget);
    }

    await tester.tap(find.byKey(const ValueKey('seccion-Líneas')));
    await tester.pumpAndSettle();
    expect(find.text('Líneas de transporte'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('seccion-Mapa')));
    await tester.pumpAndSettle();
    expect(find.text('¿A dónde vas?'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('seccion-Cuenta')));
    await tester.pumpAndSettle();
    expect(find.text('Pasajero anónimo'), findsOneWidget);
  });

  testWidgets('los accesos rápidos abren Líneas y Congestión', (tester) async {
    await abrir(tester);

    await tester.tap(find.byKey(const ValueKey('acceso-Congestión')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('inicio')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('seccion-Inicio')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('acceso-Líneas')));
    await tester.pumpAndSettle();
    expect(find.text('Líneas de transporte'), findsOneWidget);
  });

  testWidgets('sin cuenta, Inicio invita a crear una', (tester) async {
    await abrir(tester);

    final invitacion = find.byKey(const ValueKey('inicio-crear-cuenta'));
    await tester.scrollUntilVisible(invitacion, 200);
    expect(find.byKey(const ValueKey('inicio-mi-trayecto')), findsNothing);
    expect(find.byKey(const ValueKey('inicio-tu-mes')), findsNothing);
  });

  testWidgets('el saludo usa el nombre con el que se registró, no el correo', (
    tester,
  ) async {
    await abrir(
      tester,
      auth: sesion(email: 'mj.ruiz99@correo.com', nombre: 'maría josé Ruiz'),
    );

    expect(find.text('Hola, María'), findsOneWidget);
    expect(find.text('Hola, Mj'), findsNothing);
  });

  testWidgets('el registrado ve su saludo, su trayecto, su mes e insignias', (
    tester,
  ) async {
    await abrir(tester, auth: sesion(email: 'carla.ruiz@correo.com'));

    expect(tester.takeException(), isNull);
    expect(find.text('Hola, Carla'), findsOneWidget);

    final trayecto = find.byKey(const ValueKey('inicio-mi-trayecto'));
    expect(trayecto, findsOneWidget);
    expect(
      find.descendant(of: trayecto, matching: find.text('Sal a las 7:10')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: trayecto, matching: find.text('Casa → UTP')),
      findsOneWidget,
    );

    final mes = find.byKey(const ValueKey('inicio-tu-mes'));
    await tester.scrollUntilVisible(mes, 200);
    expect(find.descendant(of: mes, matching: find.text('18')), findsOneWidget);
    expect(find.descendant(of: mes, matching: find.text('90')), findsOneWidget);
    expect(
      find.descendant(
        of: mes,
        matching: find.text('6 viajes más que el mes pasado'),
      ),
      findsOneWidget,
    );

    final insignias = find.byKey(const ValueKey('inicio-insignias'));
    await tester.scrollUntilVisible(insignias, 200);
    expect(
      find.descendant(of: insignias, matching: find.text('Guía de la RD-10')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: insignias, matching: find.text('4/10')),
      findsOneWidget,
    );
  });

  testWidgets('Ir ahora abre el viaje de siempre en el planificador', (
    tester,
  ) async {
    await abrir(tester, auth: sesion(email: 'carla@correo.com'));

    await tester.tap(find.byKey(const ValueKey('inicio-ir-ahora')));
    await tester.pumpAndSettle();

    Finder enResumen(String texto) => find.descendant(
      of: find.byKey(const ValueKey('resumen-viaje')),
      matching: find.textContaining(texto, findRichText: true),
    );
    expect(enResumen('Casa'), findsOneWidget);
    expect(enResumen('UTP'), findsOneWidget);
  });

  testWidgets('en escritorio Inicio no tiene la barra larga y la cuenta va '
      'en la cabecera', (tester) async {
    await abrir(tester, tamano: escritorio);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('inicio')), findsOneWidget);
    expect(find.byType(TopBar), findsNothing);
    expect(find.text('Piura, Perú'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cabecera-mapa')),
        matching: find.byKey(const ValueKey('avatar-cuenta')),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('seccion-Cuenta')), findsNothing);
  });

  testWidgets('en escritorio las demás secciones conservan la barra', (
    tester,
  ) async {
    await abrir(tester, tamano: escritorio);
    await tester.tap(find.byKey(const ValueKey('seccion-Mapa')));
    await tester.pumpAndSettle();

    expect(find.byType(TopBar), findsOneWidget);
    expect(find.text('Piura, Perú'), findsOneWidget);
  });

  group('estilo con la paleta índigo y ámbar', () {
    final paleta = <Color>{
      AppColors.primary,
      AppColors.primaryDark,
      AppColors.primarySoft,
      AppColors.ambar,
      AppColors.indigoTile,
      AppColors.night,
      Colors.white,
    };

    for (final tamano in [celular, escritorio]) {
      testWidgets('Para tu viaje es un bento: Planificar grande, Líneas y '
          'Congestión a su lado e Insignias abajo a lo ancho '
          '(${tamano.width.toInt()} px)', (tester) async {
        await abrir(tester, tamano: tamano);

        Rect caja(String nombre) =>
            tester.getRect(find.byKey(ValueKey('acceso-$nombre')));
        final planificar = caja('Planificar');
        final lineas = caja('Líneas');
        final congestion = caja('Congestión');
        final insignias = caja('Insignias');

        expect(tester.takeException(), isNull);
        expect(lineas.left, greaterThan(planificar.right));
        expect(congestion.left, moreOrLessEquals(lineas.left, epsilon: 1));
        expect(congestion.top, greaterThan(lineas.bottom));
        expect(
          planificar.height,
          moreOrLessEquals(congestion.bottom - lineas.top, epsilon: 1),
        );
        expect(insignias.top, greaterThan(planificar.bottom));
        expect(insignias.left, moreOrLessEquals(planificar.left, epsilon: 1));
        expect(insignias.right, moreOrLessEquals(lineas.right, epsilon: 1));
        expect(find.text('Arma tu ruta'), findsOneWidget);
      });
    }

    testWidgets('Para tu viaje no usa el índigo de Tu diciembre: se ven '
        'como bloques distintos', (tester) async {
      await abrir(tester);

      for (final nombre in [
        'Planificar',
        'Líneas',
        'Congestión',
        'Insignias',
      ]) {
        final bloque = tester.widget<Material>(
          find
              .ancestor(
                of: find.byKey(ValueKey('acceso-$nombre')),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(
          bloque.color,
          isNot(anyOf(AppColors.primary, AppColors.primaryDark)),
          reason: nombre,
        );
      }
      final planificar = tester.widget<Material>(
        find
            .ancestor(
              of: find.byKey(const ValueKey('acceso-Planificar')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(planificar.color, AppColors.ambar);
    });

    testWidgets('los íconos de Para tu viaje usan solo colores de la paleta', (
      tester,
    ) async {
      await abrir(tester);

      for (final nombre in [
        'Planificar',
        'Líneas',
        'Congestión',
        'Insignias',
      ]) {
        final baldosa = tester.widget<BaldosaIcono>(
          find.descendant(
            of: find.byKey(ValueKey('acceso-$nombre')),
            matching: find.byType(BaldosaIcono),
          ),
        );
        expect(paleta, contains(baldosa.fondo), reason: nombre);
        expect(paleta, contains(baldosa.color), reason: nombre);
      }
    });

    testWidgets('Líneas y Congestión van en baldosas sólidas, no pálidas', (
      tester,
    ) async {
      await abrir(tester);

      Color fondo(String nombre) => tester
          .widget<BaldosaIcono>(
            find.descendant(
              of: find.byKey(ValueKey('acceso-$nombre')),
              matching: find.byType(BaldosaIcono),
            ),
          )
          .fondo;
      expect(fondo('Líneas'), AppColors.primaryDark);
      expect(fondo('Congestión'), AppColors.accent);
    });

    testWidgets('Tu mes es una tarjeta índigo con los puntos en ámbar', (
      tester,
    ) async {
      await abrir(tester, auth: sesion(email: 'carla.ruiz@correo.com'));
      final mes = find.byKey(const ValueKey('inicio-tu-mes'));
      await tester.scrollUntilVisible(mes, 200);

      final caja = tester.widget<Container>(mes).decoration! as BoxDecoration;
      expect(caja.color ?? caja.gradient?.colors.first, AppColors.primary);
      final puntos = tester.widget<Container>(
        find.byKey(const ValueKey('dato-puntos')),
      );
      expect((puntos.decoration! as BoxDecoration).color, AppColors.ambar);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tus insignias cuenta cuántas ya ganaste', (tester) async {
      await abrir(tester, auth: sesion(email: 'carla.ruiz@correo.com'));
      final insignias = find.byKey(const ValueKey('inicio-insignias'));
      await tester.scrollUntilVisible(insignias, 200);

      expect(
        find.descendant(of: insignias, matching: find.text('1 de 2 ganadas')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
