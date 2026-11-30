import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../api/almacen_sesion.dart';
import '../api/auth_service.dart';
import '../models/lugar.dart';

/// Hasta cuántos lugares guarda cada persona (igual que el backend).
const maxLugaresGuardados = 20;

/// Largo máximo del nombre de un lugar (igual que el backend).
const maxNombreLugar = 40;

/// Tipo de un lugar de "Mis lugares" (TipoLugarGuardado del backend).
enum TipoLugarGuardado {
  casa('CASA', 'Casa'),
  estudio('ESTUDIO', 'Estudio'),
  trabajo('TRABAJO', 'Trabajo'),
  paradero('PARADERO', 'Paradero'),
  otro('OTRO', 'Otro');

  const TipoLugarGuardado(this.api, this.etiqueta);

  final String api;
  final String etiqueta;

  /// Hay una sola casa, un solo estudio y un solo trabajo.
  bool get esUnico => this == casa || this == estudio || this == trabajo;

  static TipoLugarGuardado desde(Object? valor) => TipoLugarGuardado.values
      .firstWhere((t) => t.api == valor, orElse: () => otro);
}

/// Un lugar de "Mis lugares".
class LugarGuardado {
  const LugarGuardado({
    this.id,
    required this.nombre,
    required this.tipo,
    required this.posicion,
  });

  /// Del backend; null si está guardado en el dispositivo.
  final int? id;
  final String nombre;
  final TipoLugarGuardado tipo;
  final LatLng posicion;

  Lugar get comoLugar => throw UnimplementedError();
}

/// Qué pasó al guardar un lugar.
enum ResultadoGuardado { enDispositivo, enCuenta, limite, error }

/// Dónde viven los lugares: el dispositivo o la cuenta.
abstract class AlmacenMisLugares {
  Future<List<LugarGuardado>> listar();

  /// Null si no se pudo; lanza [LimiteLugaresException] si ya hay
  /// [maxLugaresGuardados] y el lugar no reemplaza a otro.
  Future<LugarGuardado?> guardar(LugarGuardado lugar);
  Future<bool> borrar(LugarGuardado lugar);
}

class LimiteLugaresException implements Exception {
  const LimiteLugaresException();
}

/// Los lugares del anónimo, en el dispositivo (mismo almacenamiento cifrado
/// que la sesión: funciona en Android y en la web).
class MisLugaresLocales implements AlmacenMisLugares {
  MisLugaresLocales(this.almacen);

  final AlmacenSesion almacen;

  @override
  Future<List<LugarGuardado>> listar() => throw UnimplementedError();

  @override
  Future<LugarGuardado?> guardar(LugarGuardado lugar) =>
      throw UnimplementedError();

  @override
  Future<bool> borrar(LugarGuardado lugar) => throw UnimplementedError();
}

/// Los lugares del registrado, en su cuenta (`/api/lugares-guardados`).
class MisLugaresEnCuenta implements AlmacenMisLugares {
  MisLugaresEnCuenta({
    http.Client? cliente,
    Uri? baseUrl,
    required this.authService,
  }) : _cliente = cliente ?? http.Client(),
       _baseUrl = baseUrl ?? Uri.parse('http://localhost:8080');

  final http.Client _cliente;
  final Uri _baseUrl;
  final AuthService authService;

  @override
  Future<List<LugarGuardado>> listar() => throw UnimplementedError();

  @override
  Future<LugarGuardado?> guardar(LugarGuardado lugar) =>
      throw UnimplementedError();

  @override
  Future<bool> borrar(LugarGuardado lugar) => throw UnimplementedError();
}

/// "Mis lugares": en el dispositivo para el anónimo y en la cuenta para el
/// registrado. Al iniciar sesión sube los del dispositivo a la cuenta.
class MisLugares extends ChangeNotifier {
  MisLugares({required this.local, this.cuenta, this.authService});

  final AlmacenMisLugares local;
  final AlmacenMisLugares? cuenta;
  final AuthService? authService;

  List<LugarGuardado> get lugares => const [];

  /// Los lugares están (y se guardan) en la cuenta.
  bool get enCuenta => false;

  Future<void> cargar() async {}

  Future<ResultadoGuardado> guardar(
    String nombre,
    TipoLugarGuardado tipo,
    LatLng posicion,
  ) async => ResultadoGuardado.error;

  Future<void> borrar(LugarGuardado lugar) async {}
}
