import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/core/theme/app_theme.dart';
import 'package:piurago/data/models/paradero.dart';
import 'package:piurago/data/rutas_repository.dart';
import 'package:piurago/data/ubicacion/servicio_ubicacion.dart';
import 'package:piurago/features/map/map_page.dart';

void fijarPantalla(WidgetTester tester, Size tamano) {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> abrirMapaConRuta(
  WidgetTester tester, {
  required FakeServicioUbicacion gps,
  int idRuta = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MapPage(
        repository: const FakeRutasRepository(),
        idRuta: idRuta,
        mostrarMapa: false,
        servicioUbicacion: gps,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> confirmarAbordaje(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Compartir ruta'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Compartir ruta'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sí, confirmar abordaje'));
  await tester.pumpAndSettle();
}

PosicionUsuario _en(Paradero p, {double desplazamientoLat = 0}) =>
    PosicionUsuario(LatLng(p.latitud + desplazamientoLat, p.longitud), 8);

void main() {
  const escritorio = Size(1366, 768);

  testWidgets('el botón Compartir ruta abre el diálogo de confirmación de abordaje', (
    tester,
  ) async {
    fijarPantalla(tester, escritorio);
    final gps = FakeServicioUbicacion(estadoInicial: EstadoPermisoUbicacion.concedido);
    await abrirMapaConRuta(tester, gps: gps);

    await tester.ensureVisible(find.text('Compartir ruta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compartir ruta'));
    await tester.pumpAndSettle();

    expect(find.textContaining('¿Ya estás a bordo'), findsOneWidget);
    expect(find.textContaining('Tu ubicación se compartirá de forma anónima'), findsOneWidget);
    expect(find.text('Sí, confirmar abordaje'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('¿Ya estás a bordo'), findsNothing);
    expect(find.text('Compartir ruta'), findsOneWidget);
    expect(find.text('EN VIVO'), findsNothing);
  });

  testWidgets('con permiso, el viaje usa la posición real y se puede finalizar', (
    tester,
  ) async {
    fijarPantalla(tester, escritorio);
    final paraderos = await const FakeRutasRepository().paraderos(1);
    final gps = FakeServicioUbicacion(estadoInicial: EstadoPermisoUbicacion.concedido);
    await abrirMapaConRuta(tester, gps: gps);

    await confirmarAbordaje(tester);

    expect(find.text('EN VIAJE'), findsOneWidget);
    expect(find.text('Simular avance'), findsNothing);
    expect(find.textContaining('Buscando tu señal GPS'), findsOneWidget);

    gps.emitir(_en(paraderos[1]));
    await tester.pumpAndSettle();

    expect(find.text('EN VIVO'), findsOneWidget);
    expect(find.textContaining('Compartiendo tu ubicación'), findsOneWidget);
    expect(find.text('Cerca de: ${paraderos[1].nombre}'), findsOneWidget);
    expect(find.text('Siguiente: ${paraderos[2].nombre}'), findsOneWidget);

    await tester.ensureVisible(find.text('Finalizar viaje'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finalizar viaje'));
    await tester.pumpAndSettle();

    expect(find.text('Viaje finalizado'), findsOneWidget);
    expect(find.textContaining('Ya no estás compartiendo tu ubicación'), findsOneWidget);

    await tester.tap(find.text('Volver al mapa'));
    await tester.pumpAndSettle();

    expect(find.text('Compartir ruta'), findsOneWidget);
  });

  testWidgets('sin permiso de ubicación no inicia el viaje y lo explica', (
    tester,
  ) async {
    fijarPantalla(tester, escritorio);
    final gps = FakeServicioUbicacion(
      respuestaSolicitud: EstadoPermisoUbicacion.denegado,
    );
    await abrirMapaConRuta(tester, gps: gps);

    await confirmarAbordaje(tester);

    expect(find.text('No podemos compartir tu ubicación'), findsOneWidget);
    expect(find.textContaining('no se envió ningún dato'), findsOneWidget);
    expect(find.text('EN VIAJE'), findsNothing);

    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();

    expect(find.text('Compartir ruta'), findsOneWidget);
  });

  testWidgets('al llegar al último paradero el viaje termina solo', (tester) async {
    fijarPantalla(tester, escritorio);
    final paraderos = await const FakeRutasRepository().paraderos(1);
    final gps = FakeServicioUbicacion(estadoInicial: EstadoPermisoUbicacion.concedido);
    await abrirMapaConRuta(tester, gps: gps);

    await confirmarAbordaje(tester);
    gps.emitir(_en(paraderos.first));
    await tester.pumpAndSettle();
    gps.emitir(_en(paraderos.last, desplazamientoLat: 0.0002));
    await tester.pumpAndSettle();

    expect(find.text('Viaje finalizado'), findsOneWidget);
    expect(find.textContaining('Ya no estás compartiendo tu ubicación'), findsOneWidget);
  });

  testWidgets('en modo demostración avisa que la ubicación no se envía', (tester) async {
    fijarPantalla(tester, escritorio);
    final gps = FakeServicioUbicacion(estadoInicial: EstadoPermisoUbicacion.concedido);
    await abrirMapaConRuta(tester, gps: gps);

    await confirmarAbordaje(tester);

    expect(find.textContaining('Modo demostración'), findsWidgets);
    expect(find.textContaining('no se envía al servidor'), findsOneWidget);
  });
}
