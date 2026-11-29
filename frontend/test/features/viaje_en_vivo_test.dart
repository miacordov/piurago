import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/core/theme/app_theme.dart';
import 'package:piurago/data/models/paradero.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/data/rutas_repository.dart';
import 'package:piurago/data/ubicacion/servicio_ubicacion.dart';
import 'package:piurago/features/map/map_page.dart';

void fijarPantalla(WidgetTester tester, Size tamano) {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> abrirMapaConRuta(WidgetTester tester, {int idRuta = 1}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MapPage(
        repository: const FakeRutasRepository(),
        idRuta: idRuta,
        mostrarMapa: false,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Paraderos de prueba con coordenadas conocidas, para comprobar que nunca se
/// envían como si fueran el GPS del pasajero.
const _paraderosPrueba = <Paradero>[
  Paradero(
    idParadero: 1,
    nombre: 'Paradero A',
    latitud: -5.100,
    longitud: -80.600,
    ordenSecuencial: 1,
  ),
  Paradero(
    idParadero: 2,
    nombre: 'Paradero B',
    latitud: -5.200,
    longitud: -80.700,
    ordenSecuencial: 2,
  ),
  Paradero(
    idParadero: 3,
    nombre: 'Paradero C',
    latitud: -5.300,
    longitud: -80.800,
    ordenSecuencial: 3,
  ),
];

/// Repositorio no-demo que captura los reportes GPS enviados al backend.
class RepoCapturaGps implements RutasRepository, FuenteReportesGps {
  RepoCapturaGps(this._paraderos);

  final List<Paradero> _paraderos;
  final List<({double lat, double lng})> reportados = [];

  @override
  Future<List<Ruta>> listar() async => const [
    Ruta(idRuta: 1, codigo: 'X-1', nombre: 'Ruta de prueba', empresa: 'E'),
  ];

  @override
  Future<List<Paradero>> paraderos(int idRuta) async => _paraderos;

  @override
  Future<List<LatLng>> trazado(int idRuta) async => const [];

  @override
  bool get esDemostracion => false;

  @override
  Future<bool> reportarGps({
    required int idRuta,
    required double latitud,
    required double longitud,
  }) async {
    reportados.add((lat: latitud, lng: longitud));
    return true;
  }

  bool get reportoAlgunParadero => reportados.any(
    (r) => _paraderos.any(
      (p) => (p.latitud - r.lat).abs() < 1e-9 && (p.longitud - r.lng).abs() < 1e-9,
    ),
  );
}

/// Abre el mapa con el repo que captura GPS y el servicio de ubicación falso,
/// y entra al viaje en vivo (confirma el abordaje). Devuelve ambos para
/// emitir posiciones y comprobar lo que se reporta.
Future<void> abrirViajeEnVivo(
  WidgetTester tester, {
  required RutasRepository repository,
  required FakeServicioUbicacion servicioUbicacion,
  required DateTime Function() reloj,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MapPage(
        repository: repository,
        idRuta: 1,
        mostrarMapa: false,
        servicioUbicacion: servicioUbicacion,
        reloj: reloj,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Compartir ruta'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Compartir ruta'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sí, confirmar abordaje'));
  await tester.pumpAndSettle();
}

void main() {
  const escritorio = Size(1366, 768);

  testWidgets('el botón Compartir ruta abre el diálogo de confirmación de abordaje', (
    tester,
  ) async {
    fijarPantalla(tester, escritorio);
    await abrirMapaConRuta(tester);

    expect(find.text('Compartir ruta'), findsOneWidget);
    await tester.ensureVisible(find.text('Compartir ruta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compartir ruta'));
    await tester.pumpAndSettle();

    expect(find.textContaining('¿Ya estás a bordo'), findsOneWidget);
    expect(find.textContaining('Tu ubicación se compartirá de forma anónima'), findsOneWidget);
    expect(find.text('Sí, confirmar abordaje'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);

    // Cancelar cierra el diálogo
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('¿Ya estás a bordo'), findsNothing);
    expect(find.text('Compartir ruta'), findsOneWidget);
  });

  testWidgets('confirmar abordaje activa el panel de viaje en vivo y permite finalizar viaje', (
    tester,
  ) async {
    fijarPantalla(tester, escritorio);
    await abrirMapaConRuta(tester);

    // Abrir confirmación
    await tester.ensureVisible(find.text('Compartir ruta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compartir ruta'));
    await tester.pumpAndSettle();

    // Confirmar
    await tester.tap(find.text('Sí, confirmar abordaje'));
    await tester.pumpAndSettle();

    // Ahora está en vivo
    expect(find.text('EN VIVO'), findsOneWidget);
    expect(find.textContaining('Compartiendo tu ubicación'), findsOneWidget);
    expect(find.text('Finalizar viaje'), findsOneWidget);

    // Finalizar viaje
    await tester.ensureVisible(find.text('Finalizar viaje'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finalizar viaje'));
    await tester.pumpAndSettle();

    // Diálogo de viaje finalizado
    expect(find.text('Viaje finalizado'), findsOneWidget);
    expect(find.textContaining('Ya no estás compartiendo tu ubicación'), findsOneWidget);
    expect(find.text('Volver al mapa'), findsOneWidget);

    // Volver al mapa restaura el panel normal
    await tester.tap(find.text('Volver al mapa'));
    await tester.pumpAndSettle();

    expect(find.text('Compartir ruta'), findsOneWidget);
  });

  group('viaje en vivo con datos reales', () {
    testWidgets('solo reporta las coordenadas GPS emitidas, nunca las de un paradero', (
      tester,
    ) async {
      fijarPantalla(tester, escritorio);
      final repo = RepoCapturaGps(_paraderosPrueba);
      final fake = FakeServicioUbicacion(
        estadoInicial: EstadoPermisoUbicacion.concedido,
      );
      var ahora = DateTime(2026, 11, 29, 12);
      await abrirViajeEnVivo(
        tester,
        repository: repo,
        servicioUbicacion: fake,
        reloj: () => ahora,
      );

      // Al entrar al viaje, antes de recibir GPS, no se reporta nada.
      expect(repo.reportados, isEmpty);

      // Llega una posición real (no coincide con ningún paradero).
      fake.emitir(PosicionUsuario(const LatLng(-5.155, -80.655), 5));
      await tester.pump();

      expect(repo.reportados, isNotEmpty);
      expect(repo.reportoAlgunParadero, isFalse);
      expect(repo.reportados.last.lat, closeTo(-5.155, 1e-9));
      expect(repo.reportados.last.lng, closeTo(-80.655, 1e-9));
    });

    testWidgets('respeta el throttle: no reporta más de una vez cada ~7 s', (
      tester,
    ) async {
      fijarPantalla(tester, escritorio);
      final repo = RepoCapturaGps(_paraderosPrueba);
      final fake = FakeServicioUbicacion(
        estadoInicial: EstadoPermisoUbicacion.concedido,
      );
      var ahora = DateTime(2026, 11, 29, 12);
      await abrirViajeEnVivo(
        tester,
        repository: repo,
        servicioUbicacion: fake,
        reloj: () => ahora,
      );

      fake.emitir(PosicionUsuario(const LatLng(-5.150, -80.650), 5));
      await tester.pump();

      ahora = ahora.add(const Duration(seconds: 3)); // < throttle
      fake.emitir(PosicionUsuario(const LatLng(-5.151, -80.651), 5));
      await tester.pump();

      ahora = ahora.add(const Duration(seconds: 5)); // total 8 s >= throttle
      fake.emitir(PosicionUsuario(const LatLng(-5.152, -80.652), 5));
      await tester.pump();

      expect(repo.reportados.length, 2);
      expect(repo.reportados.first.lat, closeTo(-5.150, 1e-9));
      expect(repo.reportados.last.lat, closeTo(-5.152, 1e-9));
    });

    testWidgets('el progreso sigue a la posición real (paradero más cercano)', (
      tester,
    ) async {
      fijarPantalla(tester, escritorio);
      final repo = RepoCapturaGps(_paraderosPrueba);
      final fake = FakeServicioUbicacion(
        estadoInicial: EstadoPermisoUbicacion.concedido,
      );
      var ahora = DateTime(2026, 11, 29, 12);
      await abrirViajeEnVivo(
        tester,
        repository: repo,
        servicioUbicacion: fake,
        reloj: () => ahora,
      );

      // Sin GPS todavía: estado claro de espera, sin tiempos inventados.
      expect(find.textContaining('Esperando tu ubicación'), findsOneWidget);

      // Posición pegada al Paradero B.
      fake.emitir(PosicionUsuario(const LatLng(-5.201, -80.701), 5));
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('Paradero B'), findsWidgets);
    });

    testWidgets('el resumen final muestra la duración real', (tester) async {
      fijarPantalla(tester, escritorio);
      final repo = RepoCapturaGps(_paraderosPrueba);
      final fake = FakeServicioUbicacion(
        estadoInicial: EstadoPermisoUbicacion.concedido,
      );
      var ahora = DateTime(2026, 11, 29, 12);
      await abrirViajeEnVivo(
        tester,
        repository: repo,
        servicioUbicacion: fake,
        reloj: () => ahora,
      );

      // Pasan 10 minutos reales de viaje.
      ahora = ahora.add(const Duration(minutes: 10));
      await tester.ensureVisible(find.text('Finalizar viaje'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finalizar viaje'));
      await tester.pumpAndSettle();

      expect(find.text('Viaje finalizado'), findsOneWidget);
      expect(find.textContaining('10 min'), findsOneWidget);
      expect(find.textContaining('14 min'), findsNothing);
    });

    testWidgets('"Simular avance" no aparece fuera del modo demostración', (
      tester,
    ) async {
      fijarPantalla(tester, escritorio);
      final repo = RepoCapturaGps(_paraderosPrueba);
      final fake = FakeServicioUbicacion(
        estadoInicial: EstadoPermisoUbicacion.concedido,
      );
      var ahora = DateTime(2026, 11, 29, 12);
      await abrirViajeEnVivo(
        tester,
        repository: repo,
        servicioUbicacion: fake,
        reloj: () => ahora,
      );

      expect(find.text('Simular avance'), findsNothing);
    });
  });
}
