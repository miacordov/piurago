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
  Future<ResultadoReporteGps> reportarGps({
    required int idRuta,
    required double latitud,
    required double longitud,
  }) async {
    reportados.add((lat: latitud, lng: longitud));
    return const ResultadoReporteGps.enviado();
  }

  bool get reportoAlgunParadero => reportados.any(
    (r) => _paraderos.any(
      (p) =>
          (p.latitud - r.lat).abs() < 1e-9 && (p.longitud - r.lng).abs() < 1e-9,
    ),
  );
}

/// Abre el mapa en modo ruta, toca "Estoy a bordo" y elige el paradero de
/// bajada [bajada] en el selector, dejando la guía en el paso a bordo.
Future<void> entrarABordo(
  WidgetTester tester, {
  required RutasRepository repository,
  required FakeServicioUbicacion servicioUbicacion,
  required DateTime Function() reloj,
  String bajada = 'Paradero C',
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
  await tester.ensureVisible(find.text('Estoy a bordo'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Estoy a bordo'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(of: find.byType(SimpleDialog), matching: find.text(bajada)),
  );
  await tester.pumpAndSettle();
}

void main() {
  const escritorio = Size(1366, 768);

  testWidgets('"Estoy a bordo" abre el selector de paradero de bajada', (
    tester,
  ) async {
    fijarPantalla(tester, escritorio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MapPage(
          repository: RepoCapturaGps(_paraderosPrueba),
          idRuta: 1,
          mostrarMapa: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Estoy a bordo'), findsOneWidget);
    await tester.ensureVisible(find.text('Estoy a bordo'));
    await tester.tap(find.text('Estoy a bordo'));
    await tester.pumpAndSettle();

    expect(find.textContaining('bajás'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SimpleDialog),
        matching: find.text('Paradero C'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('al elegir la bajada arranca la misma guía con el interruptor', (
    tester,
  ) async {
    fijarPantalla(tester, escritorio);
    final fake = FakeServicioUbicacion(
      estadoInicial: EstadoPermisoUbicacion.concedido,
    );
    await entrarABordo(
      tester,
      repository: RepoCapturaGps(_paraderosPrueba),
      servicioUbicacion: fake,
      reloj: () => DateTime(2026, 11, 29, 12),
    );

    expect(find.text('EN VIAJE'), findsOneWidget);
    expect(find.textContaining('compartir mi ubicación'), findsOneWidget);
    expect(find.text('Compartiendo tu ubicación'), findsNothing);
    expect(find.text('Estoy a bordo'), findsNothing);
  });

  testWidgets(
    'compartir (opt-in) reporta la posición real, nunca un paradero',
    (tester) async {
      fijarPantalla(tester, escritorio);
      final repo = RepoCapturaGps(_paraderosPrueba);
      final fake = FakeServicioUbicacion(
        estadoInicial: EstadoPermisoUbicacion.concedido,
      );
      await entrarABordo(
        tester,
        repository: repo,
        servicioUbicacion: fake,
        reloj: () => DateTime(2026, 11, 29, 12),
      );

      // Encender el interruptor de compartir (opt-in).
      await tester.ensureVisible(find.byType(Switch));
      await tester.tap(find.byType(Switch));
      await tester.pump();

      // Llega una posición real que no coincide con ningún paradero.
      fake.emitir(PosicionUsuario(const LatLng(-5.155, -80.655), 5));
      await tester.pump();

      expect(repo.reportados, isNotEmpty);
      expect(repo.reportoAlgunParadero, isFalse);
      expect(repo.reportados.last.lat, closeTo(-5.155, 1e-9));
    },
  );

  testWidgets('sin activar el interruptor no se reporta nada', (tester) async {
    fijarPantalla(tester, escritorio);
    final repo = RepoCapturaGps(_paraderosPrueba);
    final fake = FakeServicioUbicacion(
      estadoInicial: EstadoPermisoUbicacion.concedido,
    );
    await entrarABordo(
      tester,
      repository: repo,
      servicioUbicacion: fake,
      reloj: () => DateTime(2026, 11, 29, 12),
    );

    fake.emitir(PosicionUsuario(const LatLng(-5.155, -80.655), 5));
    await tester.pump();

    expect(repo.reportados, isEmpty);
  });

  testWidgets('al llegar, el resumen muestra la duración real', (tester) async {
    fijarPantalla(tester, escritorio);
    final repo = RepoCapturaGps(_paraderosPrueba);
    final fake = FakeServicioUbicacion(
      estadoInicial: EstadoPermisoUbicacion.concedido,
    );
    var ahora = DateTime(2026, 11, 29, 12);
    await entrarABordo(
      tester,
      repository: repo,
      servicioUbicacion: fake,
      reloj: () => ahora,
    );

    ahora = ahora.add(const Duration(minutes: 10));
    await tester.tap(find.text('Ya llegué'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya llegué'));
    await tester.pumpAndSettle();

    // El modal sale solo al llegar, con "Listo".
    expect(find.text('Viaje finalizado'), findsOneWidget);
    expect(find.textContaining('10 min'), findsOneWidget);
    expect(find.textContaining('14 min'), findsNothing);
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
    expect(find.text('Viaje finalizado'), findsNothing);
  });
}
