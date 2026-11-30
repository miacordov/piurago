import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/data/models/paradero.dart';
import 'package:piurago/data/models/eta.dart';
import 'package:piurago/data/rutas_repository.dart';
import 'package:piurago/features/viaje/avisame.dart';

import 'repositorio_prueba.dart';

/// ETA que devuelve los minutos de [minutos] en orden (null: sin respuesta).
class EtaFalso implements FuenteEta {
  EtaFalso(this.minutos, {this.simulado = false});

  final List<int?> minutos;
  final bool simulado;
  final pedidos = <(int, int?)>[];

  @override
  Future<Eta?> eta(int idRuta, {int? idParadero}) async {
    pedidos.add((idRuta, idParadero));
    final m = minutos.isEmpty ? null : minutos.removeAt(0);
    return m == null ? null : Eta(minutos: m, simulado: simulado);
  }
}

void main() {
  final paradero = paraderosPrueba[1]!.first;

  Avisame avisame(
    EtaFalso fuente, {
    List<String>? avisos,
    DateTime Function()? reloj,
  }) => Avisame(
    fuente: fuente,
    avisador: avisos?.add,
    // El temporizador no corre en las pruebas: se llama a revisar().
    intervalo: const Duration(days: 1),
    revisarAlIniciar: false,
    reloj: reloj,
  );

  test('vigila el ETA hacia el paradero y avisa una sola vez', () async {
    final fuente = EtaFalso([9, 6, 4, 2]);
    final avisos = <String>[];
    final a = avisame(fuente, avisos: avisos)
      ..iniciar(ruta: rutasPrueba[0], paradero: paradero, minutos: 5);
    addTearDown(a.dispose);

    expect(a.estado, EstadoAvisame.vigilando);
    expect(a.minutosAviso, 5);
    await a.revisar();
    expect(a.ultimoEta!.minutos, 9);
    await a.revisar();
    expect(avisos, isEmpty);
    expect(a.estado, EstadoAvisame.vigilando);

    await a.revisar(); // 4 min: avisa
    expect(a.estado, EstadoAvisame.avisado);
    final esperado = 'Tu A-01 llega en 4 min a ${paradero.nombre}: sal ya';
    expect(a.mensaje, esperado);
    expect(avisos, [esperado]);

    await a.revisar(); // ya avisó: no repite ni pide más
    expect(avisos, hasLength(1));
    expect(fuente.pedidos, hasLength(3));
    expect(fuente.pedidos.first, (1, paradero.idParadero));
  });

  test('si el bus ya está llegando lo dice así', () async {
    final avisos = <String>[];
    final a = avisame(EtaFalso([0]), avisos: avisos)
      ..iniciar(ruta: rutasPrueba[0], paradero: paradero, minutos: 3);
    addTearDown(a.dispose);

    await a.revisar();

    expect(avisos.single, 'Tu A-01 está llegando a ${paradero.nombre}: sal ya');
  });

  test('con un ETA estimado lo aclara', () async {
    final avisos = <String>[];
    final a = avisame(EtaFalso([5], simulado: true), avisos: avisos)
      ..iniciar(ruta: rutasPrueba[0], paradero: paradero, minutos: 5);
    addTearDown(a.dispose);

    await a.revisar();

    expect(
      avisos.single,
      'Tu A-01 llega en unos 5 min a ${paradero.nombre} (estimado, sin '
      'pasajeros compartiendo): sal ya',
    );
  });

  test('sin respuesta del ETA sigue vigilando', () async {
    final avisos = <String>[];
    final a = avisame(EtaFalso([null]), avisos: avisos)
      ..iniciar(ruta: rutasPrueba[0], paradero: paradero, minutos: 5);
    addTearDown(a.dispose);

    await a.revisar();

    expect(a.estado, EstadoAvisame.vigilando);
    expect(avisos, isEmpty);
  });

  test('pasada una hora deja de vigilar', () async {
    var ahora = DateTime(2026, 12, 1, 7);
    final fuente = EtaFalso([30, 30]);
    final a = avisame(fuente, reloj: () => ahora)
      ..iniciar(ruta: rutasPrueba[0], paradero: paradero, minutos: 5);
    addTearDown(a.dispose);

    ahora = ahora.add(const Duration(hours: 1, minutes: 1));
    await a.revisar();

    expect(a.estado, EstadoAvisame.vencido);
    expect(
      a.mensaje,
      'Dejamos de vigilar tu A-01: pasó una hora sin que llegue',
    );
    expect(fuente.pedidos, isEmpty);
  });

  test('"Dejar de avisar" la apaga', () async {
    final fuente = EtaFalso([2]);
    final a = avisame(fuente)
      ..iniciar(ruta: rutasPrueba[0], paradero: paradero, minutos: 5)
      ..detener();
    addTearDown(a.dispose);

    await a.revisar();

    expect(a.estado, EstadoAvisame.inactivo);
    expect(a.ruta, isNull);
    expect(fuente.pedidos, isEmpty);
  });

  test(
    'con un punto del recorrido pide el ETA de la línea, sin paradero',
    () async {
      final fuente = EtaFalso([9]);
      const punto = Paradero(
        idParadero: -100042,
        nombre: 'la esquina cerca de Open Plaza',
        latitud: -5.18171,
        longitud: -80.62217,
        ordenSecuencial: 42,
        esPuntoDelRecorrido: true,
      );
      final a = avisame(fuente)
        ..iniciar(ruta: rutasPrueba[0], paradero: punto, minutos: 5);
      addTearDown(a.dispose);

      await a.revisar();

      expect(fuente.pedidos, [(rutasPrueba[0].idRuta, null)]);
    },
  );
}
