import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/data/models/ruta.dart';
import 'package:piurago/features/viaje/busqueda_viaje.dart';
import 'package:piurago/features/viaje/opcion_viaje_card.dart';

import 'repositorio_prueba.dart';

const celular = Size(360, 800);
const tableta = Size(768, 1024);
const escritorio = Size(1366, 768);
final tamanos = ValueVariant<Size>({celular, tableta, escritorio});

OpcionViaje opcion(String codigo, {double subida = 100, double bajada = 100}) =>
    OpcionViaje(
      ruta: Ruta(idRuta: codigo.hashCode, codigo: codigo, nombre: codigo),
      sube: paraderoPrueba(1, 'Norte', -5.2010),
      baja: paraderoPrueba(9, 'Sur', -5.2190),
      metrosSubida: subida,
      metrosBajada: bajada,
    );

void main() {
  test('la primera es la más rápida y otra puede ser la de menos caminata', () {
    final opciones = [
      opcion('RD-08', subida: 500, bajada: 300),
      opcion('RD-15', subida: 80, bajada: 100),
      opcion('RD-02', subida: 300, bajada: 200),
    ];

    expect(destacadas(opciones), ['Más rápida', 'Menos caminata', null]);
  });

  test('si la más rápida ya es la de menos caminata, lo dice una vez', () {
    final opciones = [
      opcion('RD-15', subida: 80, bajada: 100),
      opcion('RD-08', subida: 500, bajada: 300),
    ];

    expect(destacadas(opciones), ['Más rápida y menos caminata', null]);
  });

  test('una diferencia chica de caminata no cuenta', () {
    final opciones = [
      opcion('RD-08', subida: 200, bajada: 100),
      opcion('RD-15', subida: 150, bajada: 100),
    ];

    expect(destacadas(opciones), ['Más rápida y menos caminata', null]);
  });

  test('con una sola opción no se destaca nada', () {
    expect(destacadas([opcion('RD-02')]), [null]);
  });

  testWidgets('la tarjeta muestra la etiqueta arriba', (tester) async {
    tester.view.physicalSize = tamanos.currentValue!;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: OpcionViajeCard(
              opcion: opcion('RD-02'),
              destacada: 'Más rápida',
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('opcion-destacada')), findsOneWidget);
    expect(find.text('Más rápida'), findsOneWidget);
  }, variant: tamanos);
}
