import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import '../api/auth_service.dart';
import '../models/lugar.dart';
import 'aporte.dart';
import 'mi_mes.dart';
import 'mi_trayecto.dart';

/// Un tramo en bus que terminó: la app lo registra al bajarse (solo con
/// cuenta). La partida y la llegada son las del viaje completo; el backend
/// las guarda redondeadas a unos 100 m y no guarda el recorrido GPS.
class TramoTerminado {
  const TramoTerminado({
    required this.idRuta,
    this.idParaderoSubida,
    this.idParaderoBajada,
    this.partida,
    this.llegada,
    required this.minutos,
  });

  final int idRuta;
  final int? idParaderoSubida;
  final int? idParaderoBajada;
  final Lugar? partida;
  final Lugar? llegada;

  /// Minutos a bordo (al menos 1).
  final int minutos;

  Map<String, Object?> toJson() => {
    'idRuta': idRuta,
    'idParaderoSubida': ?idParaderoSubida,
    'idParaderoBajada': ?idParaderoBajada,
    if (partida case final p?) ...{
      'partidaNombre': p.nombre,
      'partidaLatitud': p.posicion.latitude,
      'partidaLongitud': p.posicion.longitude,
    },
    if (llegada case final l?) ...{
      'llegadaNombre': l.nombre,
      'llegadaLatitud': l.posicion.latitude,
      'llegadaLongitud': l.posicion.longitude,
    },
    'minutos': minutos,
  };
}

/// Historial de viajes del registrado en el backend (`/api/viajes`).
class HistorialViajes {
  HistorialViajes({
    http.Client? cliente,
    Uri? baseUrl,
    required this.authService,
  }) : cliente = cliente ?? http.Client(),
       baseUrl = baseUrl ?? Uri.parse('http://localhost:8080');

  final http.Client cliente;
  final Uri baseUrl;
  final AuthService authService;

  static const _espera = Duration(seconds: 15);

  Uri get _url => baseUrl.replace(path: '/api/viajes');

  Future<Map<String, String>> _cabeceras() async {
    final token = await authService.obtenerToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Registra el tramo si hay cuenta; sin cuenta no hace nada y da false.
  /// Un fallo de red no interrumpe el viaje: también da false.
  Future<bool> registrar(TramoTerminado tramo) async {
    if (!authService.esRegistrado) return false;
    try {
      final r = await cliente
          .post(
            _url,
            headers: await _cabeceras(),
            body: jsonEncode(tramo.toJson()),
          )
          .timeout(_espera);
      return r.statusCode == 201 || r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Puntos e insignias del registrado; null sin cuenta o si falla.
  Future<Aporte?> aporte() async {
    if (!authService.esRegistrado) return null;
    try {
      final r = await cliente
          .get(
            _url.replace(path: '/api/viajes/aporte'),
            headers: await _cabeceras(),
          )
          .timeout(_espera);
      if (r.statusCode != 200) return null;
      return Aporte.fromJson(
        jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  /// El trayecto habitual a esta hora; null sin cuenta, si todavía no lo
  /// aprendió (204) o si falla.
  Future<MiTrayecto?> miTrayecto() async {
    if (!authService.esRegistrado) return null;
    try {
      final r = await cliente
          .get(
            _url.replace(path: '/api/viajes/mi-trayecto'),
            headers: await _cabeceras(),
          )
          .timeout(_espera);
      if (r.statusCode != 200) return null;
      return MiTrayecto.fromJson(
        jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  /// "Tu mes en PiuraGo" del mes actual; null sin cuenta o si falla.
  Future<MiMes?> miMes() async {
    if (!authService.esRegistrado) return null;
    try {
      final r = await cliente
          .get(
            _url.replace(path: '/api/viajes/mi-mes'),
            headers: await _cabeceras(),
          )
          .timeout(_espera);
      if (r.statusCode != 200) return null;
      return MiMes.fromJson(
        jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  /// "Borrar mi historial": cuántos viajes borró, o null si no se pudo.
  Future<int?> borrar() async {
    try {
      final r = await cliente
          .delete(_url, headers: await _cabeceras())
          .timeout(_espera);
      if (r.statusCode != 200) return null;
      return ((jsonDecode(r.body) as Map<String, dynamic>)['borrados'] as num?)
          ?.toInt();
    } catch (_) {
      return null;
    }
  }
}

/// Da [HistorialViajes] a la app (se pone en MaterialApp.builder).
class AlcanceHistorialViajes extends InheritedWidget {
  const AlcanceHistorialViajes({
    super.key,
    required this.historial,
    required super.child,
  });

  final HistorialViajes? historial;

  static HistorialViajes? of(BuildContext context) => context
      .getInheritedWidgetOfExactType<AlcanceHistorialViajes>()
      ?.historial;

  @override
  bool updateShouldNotify(AlcanceHistorialViajes oldWidget) =>
      historial != oldWidget.historial;
}
