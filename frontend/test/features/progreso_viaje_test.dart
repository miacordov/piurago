import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:piurago/data/models/paradero.dart';
import 'package:piurago/features/map/progreso_viaje.dart';

const _paraderos = [
  Paradero(idParadero: 1, nombre: 'A', latitud: -5.1900, longitud: -80.6300, ordenSecuencial: 1),
  Paradero(idParadero: 2, nombre: 'B', latitud: -5.1950, longitud: -80.6300, ordenSecuencial: 2),
  Paradero(idParadero: 3, nombre: 'C', latitud: -5.2000, longitud: -80.6300, ordenSecuencial: 3),
];

void main() {
  group('ProgresoViaje', () {
    test('sin posición no sabe dónde está', () {
      final progreso = ProgresoViaje(_paraderos);
      expect(progreso.tienePosicion, isFalse);
      expect(progreso.metrosAlSiguiente, isNull);
      expect(progreso.llegoAlFinal, isFalse);
    });

    test('marca el paradero más cercano a la posición real', () {
      final progreso = ProgresoViaje(_paraderos)
        ..actualizar(const LatLng(-5.1948, -80.6300));
      expect(progreso.indiceActual, 1);
      expect(progreso.siguiente?.nombre, 'C');
      expect(progreso.metrosAlSiguiente, closeTo(578, 10));
    });

    test('no retrocede si el GPS salta hacia un paradero anterior', () {
      final progreso = ProgresoViaje(_paraderos)
        ..actualizar(const LatLng(-5.1950, -80.6300))
        ..actualizar(const LatLng(-5.1901, -80.6300));
      expect(progreso.indiceActual, 1);
    });

    test('detecta la llegada al último paradero después de acercarse', () {
      final progreso = ProgresoViaje(_paraderos)
        ..actualizar(const LatLng(-5.1950, -80.6300));
      expect(progreso.llegoAlFinal, isFalse);
      progreso.actualizar(const LatLng(-5.1998, -80.6300));
      expect(progreso.llegoAlFinal, isTrue);
      expect(progreso.paraderosRecorridos, 3);
    });

    test('no da el viaje por terminado si empieza ya en el último paradero', () {
      final progreso = ProgresoViaje(_paraderos)
        ..actualizar(const LatLng(-5.2000, -80.6300));
      expect(progreso.llegoAlFinal, isFalse);
    });

    test('una ruta sin paraderos no falla', () {
      final progreso = ProgresoViaje(const [])
        ..actualizar(const LatLng(-5.19, -80.63));
      expect(progreso.actual, isNull);
      expect(progreso.llegoAlFinal, isFalse);
      expect(progreso.paraderosRecorridos, 0);
    });
  });
}
