import 'dart:convert';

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

  /// Como lugar del planificador (origen o destino).
  Lugar get comoLugar => Lugar(nombre, posicion);

  Map<String, Object?> toJson() => {
    'nombre': nombre,
    'tipo': tipo.api,
    'latitud': posicion.latitude,
    'longitud': posicion.longitude,
  };

  factory LugarGuardado.fromJson(Map<String, dynamic> json) => LugarGuardado(
    id: (json['idLugarGuardado'] as num?)?.toInt(),
    nombre: json['nombre'] as String,
    tipo: TipoLugarGuardado.desde(json['tipo']),
    posicion: LatLng(
      (json['latitud'] as num).toDouble(),
      (json['longitud'] as num).toDouble(),
    ),
  );

  /// Lo reemplaza [otro]: el mismo nombre (sin importar mayúsculas) o, para
  /// Casa, Estudio y Trabajo, el mismo tipo.
  bool loReemplaza(LugarGuardado otro) =>
      nombre.toLowerCase() == otro.nombre.toLowerCase() ||
      (otro.tipo.esUnico && tipo == otro.tipo);
}

/// Casa, Estudio y Trabajo primero; el resto, en el orden en que se guardó.
List<LugarGuardado> ordenarLugares(Iterable<LugarGuardado> lugares) {
  int rango(LugarGuardado l) => switch (l.tipo) {
    TipoLugarGuardado.casa => 0,
    TipoLugarGuardado.estudio => 1,
    TipoLugarGuardado.trabajo => 2,
    _ => 3,
  };
  final lista = List.of(lugares);
  // sort no es estable: se desempata por la posición original.
  final orden = {for (var i = 0; i < lista.length; i++) lista[i]: i};
  lista.sort((a, b) {
    final r = rango(a).compareTo(rango(b));
    return r != 0 ? r : orden[a]!.compareTo(orden[b]!);
  });
  return lista;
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
/// que la sesión: funciona en Android y en la web). Sigue las reglas del
/// backend para que al subirlos a la cuenta no cambie nada.
class MisLugaresLocales implements AlmacenMisLugares {
  MisLugaresLocales(this.almacen);

  static const clave = 'mis_lugares';

  final AlmacenSesion almacen;

  @override
  Future<List<LugarGuardado>> listar() async {
    final texto = await almacen.leer(clave);
    if (texto == null) return [];
    try {
      return [
        for (final l in jsonDecode(texto) as List<dynamic>)
          LugarGuardado.fromJson(l as Map<String, dynamic>),
      ];
    } catch (_) {
      return []; // Datos dañados: se empieza de nuevo.
    }
  }

  Future<void> _escribir(List<LugarGuardado> lugares) =>
      almacen.guardar(clave, jsonEncode([for (final l in lugares) l.toJson()]));

  @override
  Future<LugarGuardado?> guardar(LugarGuardado lugar) async {
    final lugares = await listar();
    final i = lugares.indexWhere((l) => l.loReemplaza(lugar));
    if (i >= 0) {
      lugares[i] = lugar; // Conserva su lugar en la lista, como el backend.
    } else if (lugares.length >= maxLugaresGuardados) {
      throw const LimiteLugaresException();
    } else {
      lugares.add(lugar);
    }
    await _escribir(lugares);
    return lugar;
  }

  @override
  Future<bool> borrar(LugarGuardado lugar) async {
    final lugares = await listar();
    lugares.removeWhere(
      (l) => l.nombre.toLowerCase() == lugar.nombre.toLowerCase(),
    );
    await _escribir(lugares);
    return true;
  }
}

/// Los lugares del registrado, en su cuenta (`/api/lugares-guardados`).
class MisLugaresEnCuenta implements AlmacenMisLugares {
  MisLugaresEnCuenta({
    http.Client? cliente,
    Uri? baseUrl,
    required this.authService,
  }) : _cliente = cliente ?? http.Client(),
       _baseUrl = baseUrl ?? Uri.parse('http://localhost:8080');

  static const _espera = Duration(seconds: 15);

  final http.Client _cliente;
  final Uri _baseUrl;
  final AuthService authService;

  Future<Map<String, String>> _cabeceras() async {
    final token = await authService.obtenerToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Uri _url([int? id]) => _baseUrl.replace(
    path: id == null ? '/api/lugares-guardados' : '/api/lugares-guardados/$id',
  );

  @override
  Future<List<LugarGuardado>> listar() async {
    try {
      final r = await _cliente
          .get(_url(), headers: await _cabeceras())
          .timeout(_espera);
      if (r.statusCode != 200) return [];
      return [
        for (final l in jsonDecode(utf8.decode(r.bodyBytes)) as List<dynamic>)
          LugarGuardado.fromJson(l as Map<String, dynamic>),
      ];
    } catch (_) {
      return [];
    }
  }

  @override
  Future<LugarGuardado?> guardar(LugarGuardado lugar) async {
    final http.Response r;
    try {
      r = await _cliente
          .post(
            _url(),
            headers: await _cabeceras(),
            body: jsonEncode(lugar.toJson()),
          )
          .timeout(_espera);
    } catch (_) {
      return null;
    }
    if (r.statusCode == 200 || r.statusCode == 201) {
      return LugarGuardado.fromJson(
        jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>,
      );
    }
    if (r.statusCode == 400 &&
        utf8.decode(r.bodyBytes).contains('Puedes guardar hasta')) {
      throw const LimiteLugaresException();
    }
    return null;
  }

  @override
  Future<bool> borrar(LugarGuardado lugar) async {
    final id = lugar.id;
    if (id == null) return false;
    try {
      final r = await _cliente
          .delete(_url(id), headers: await _cabeceras())
          .timeout(_espera);
      // 404: ya no estaba (por ejemplo, se borró desde otro dispositivo).
      return r.statusCode == 204 || r.statusCode == 404;
    } catch (_) {
      return false;
    }
  }
}

/// "Mis lugares": en el dispositivo para el anónimo y en la cuenta para el
/// registrado. Al iniciar sesión sube los del dispositivo a la cuenta (y los
/// quita del dispositivo); al cerrarla vuelve a los del dispositivo.
class MisLugares extends ChangeNotifier {
  MisLugares({required this.local, this.cuenta, this.authService}) {
    authService?.addListener(_alCambiarSesion);
  }

  final AlmacenMisLugares local;
  final AlmacenMisLugares? cuenta;
  final AuthService? authService;

  List<LugarGuardado> _lugares = const [];
  bool? _cargadoEnCuenta;

  /// Las operaciones van en fila: subir, guardar y recargar no se pisan.
  Future<void> _fila = Future.value();

  List<LugarGuardado> get lugares => _lugares;

  /// Los lugares están (y se guardan) en la cuenta.
  bool get enCuenta => cuenta != null && (authService?.esRegistrado ?? false);

  AlmacenMisLugares get _fuente => enCuenta ? cuenta! : local;

  Future<T> _enFila<T>(Future<T> Function() tarea) {
    final resultado = _fila.then((_) => tarea());
    _fila = resultado.then((_) {}, onError: (_) {});
    return resultado;
  }

  Future<void> cargar() => _enFila(_recargar);

  Future<void> _recargar() async {
    final enCuentaAhora = enCuenta;
    final lugares = await _fuente.listar();
    _cargadoEnCuenta = enCuentaAhora;
    _lugares = ordenarLugares(lugares);
    notifyListeners();
  }

  void _alCambiarSesion() {
    if (_cargadoEnCuenta == null || _cargadoEnCuenta == enCuenta) return;
    _cargadoEnCuenta = enCuenta;
    _enFila(() async {
      if (enCuenta) await _subirLosDelDispositivo();
      await _recargar();
    });
  }

  Future<void> _subirLosDelDispositivo() async {
    for (final lugar in await local.listar()) {
      try {
        if (await cuenta!.guardar(lugar) != null) await local.borrar(lugar);
      } on LimiteLugaresException {
        // La cuenta ya está llena: el lugar queda en el dispositivo.
      }
    }
  }

  Future<ResultadoGuardado> guardar(
    String nombre,
    TipoLugarGuardado tipo,
    LatLng posicion,
  ) => _enFila(() async {
    final texto = nombre.trim();
    if (texto.isEmpty || texto.length > maxNombreLugar) {
      return ResultadoGuardado.error;
    }
    final enCuentaAhora = enCuenta;
    try {
      final guardado = await _fuente.guardar(
        LugarGuardado(nombre: texto, tipo: tipo, posicion: posicion),
      );
      if (guardado == null) return ResultadoGuardado.error;
    } on LimiteLugaresException {
      return ResultadoGuardado.limite;
    }
    await _recargar();
    return enCuentaAhora
        ? ResultadoGuardado.enCuenta
        : ResultadoGuardado.enDispositivo;
  });

  Future<void> borrar(LugarGuardado lugar) => _enFila(() async {
    await _fuente.borrar(lugar);
    await _recargar();
  });

  @override
  void dispose() {
    authService?.removeListener(_alCambiarSesion);
    super.dispose();
  }
}
