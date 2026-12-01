import 'package:flutter/material.dart';

/// Paleta de PiuraGo, medida sobre el prototipo (ver docs/diseno/guia-visual.md).
class AppColors {
  AppColors._();

  static const primary = Color(0xFF3B5BDB);
  static const primarySoft = Color(0xFFCEE1FC);

  /// Índigo más oscuro, para el toque y los enlaces.
  static const primaryDark = Color(0xFF2B44AE);

  /// Tinte celeste para baldosas de íconos índigo.
  static const indigoTile = Color(0xFFE3E9FC);

  /// Acento: el celeste de los íconos del login, con índigo oscuro encima
  /// (6.6:1). Antes era ámbar; desde el 30/11/2026 el ámbar queda solo en
  /// las cabeceras con mapa ([ambarMapa]).
  static const accent = primarySoft;
  static const onAccent = primaryDark;
  static const accentTile = indigoTile;
  static const accentText = primaryDark;

  /// Ámbar: la ruta de las cabeceras con mapa (Inicio y Login), el avatar
  /// de la cuenta y las insignias. Con texto oscuro encima, nunca blanco.
  static const ambar = Color(0xFFF5A524);
  static const onAmbar = Color(0xFF121B2D);
  static const ambarTile = Color(0xFFFFF1D6);
  static const ambarTexto = Color(0xFF7A4800);

  /// Barra lateral de escritorio: índigo profundo del mismo tono que el
  /// degradado de las cabeceras (232°, unas gotas más morado que el
  /// primario), para que el panel y el contenido se lean como una familia.
  static const panelLateral = Color(0xFF151B47);

  /// Texto e íconos de la barra lateral (10:1 sobre [panelLateral]).
  static const panelLateralTexto = Color(0xFFC4C9E9);

  /// Etiqueta "EXPLORAR" de la barra lateral (5.6:1).
  static const panelLateralEtiqueta = Color(0xFF8E95C2);

  /// Fondo oscuro de tarjetas destacadas (Mi trayecto, viaje en curso).
  static const night = Color(0xFF121B2D);

  /// Verde azulado para líneas secundarias.
  static const teal = Color(0xFF0E7C86);
  static const background = Color(0xFFEFF5FD);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF121B2D);
  static const textMuted = Color(0xFF5D6A78);
  static const border = Color(0xFFCEDDEB);
  static const field = Color(0xFFEAF0F8);
  static const blueTile = indigoTile;
  static const success = Color(0xFF009248);
  static const greenTile = Color(0xFFDEF1E4);
  static const warning = Color(0xFFD49224);
  static const orangeTile = Color(0xFFF8ECDC);
  static const danger = Color(0xFFDF342B);
  static const dangerSoft = Color(0xFFFFE4E0);
  static const dangerStrong = Color(0xFFDD0012);

  /// Recorrido de una línea en el mapa: rojo intenso, para que se vea
  /// sobre las calles de OpenStreetMap.
  static const trazoRuta = Color(0xFFE3001B);
  static const etaBox = Color(0xFFDDF1FF);
  static const track = Color(0xFFCEDBEC);
  static const secondaryBorder = Color(0xFFCFDBEC);

  /// Azul del marcador "Estás aquí" (distinto del primario de las rutas).
  static const ubicacion = Color(0xFF1A73E8);
}
