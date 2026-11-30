import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import '../api/auth_service.dart';
import '../models/lugar.dart';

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

  Map<String, Object?> toJson() => throw UnimplementedError();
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

  /// Registra el tramo si hay cuenta; sin cuenta no hace nada y da false.
  Future<bool> registrar(TramoTerminado tramo) async => false;

  /// "Borrar mi historial": cuántos viajes borró, o null si no se pudo.
  Future<int?> borrar() async => null;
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
