import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../../data/models/paradero.dart';

/// Avance de un viaje por los paraderos de la ruta, calculado solo con la
/// posición real del GPS (nada de cuentas regresivas simuladas).
class ProgresoViaje {
  ProgresoViaje(this.paraderos);

  /// Metros al último paradero para dar el viaje por terminado.
  static const distanciaLlegadaMetros = 60.0;

  static const _distancia = Distance();

  final List<Paradero> paraderos;

  LatLng? _posicion;
  int _indiceActual = 0;
  bool _estuvoLejosDelFinal = false;
  bool _llegoAlFinal = false;

  bool get tienePosicion => _posicion != null;

  /// Índice del paradero más cercano alcanzado. Nunca retrocede: un salto del
  /// GPS hacia atrás no deshace el avance.
  int get indiceActual => _indiceActual;

  Paradero? get actual =>
      paraderos.isEmpty || !tienePosicion ? null : paraderos[_indiceActual];

  Paradero? get siguiente =>
      _indiceActual + 1 < paraderos.length ? paraderos[_indiceActual + 1] : null;

  /// Distancia real al siguiente paradero, o null si aún no hay posición.
  double? get metrosAlSiguiente {
    final posicion = _posicion;
    final destino = siguiente;
    if (posicion == null || destino == null) return null;
    return _metros(posicion, destino);
  }

  /// true al llegar a menos de [distanciaLlegadaMetros] del último paradero,
  /// solo si antes estuvo lejos de él (quien sube en el terminal final no
  /// termina el viaje al instante).
  bool get llegoAlFinal => _llegoAlFinal;

  int get paraderosRecorridos =>
      paraderos.isEmpty || !tienePosicion ? 0 : _indiceActual + 1;

  void actualizar(LatLng posicion) {
    _posicion = posicion;
    if (paraderos.isEmpty) return;

    var masCercano = 0;
    var menorDistancia = double.infinity;
    for (var i = 0; i < paraderos.length; i++) {
      final d = _metros(posicion, paraderos[i]);
      if (d < menorDistancia) {
        menorDistancia = d;
        masCercano = i;
      }
    }
    _indiceActual = math.max(_indiceActual, masCercano);

    final alFinal = _metros(posicion, paraderos.last);
    if (alFinal > distanciaLlegadaMetros) {
      _estuvoLejosDelFinal = true;
    } else if (_estuvoLejosDelFinal) {
      _llegoAlFinal = true;
      _indiceActual = paraderos.length - 1;
    }
  }

  static double _metros(LatLng punto, Paradero paradero) =>
      _distancia(punto, LatLng(paradero.latitud, paradero.longitud));
}
